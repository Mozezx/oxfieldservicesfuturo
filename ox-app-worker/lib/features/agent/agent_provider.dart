import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http_parser/http_parser.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_endpoints.dart';
import 'agent_models.dart';
import 'screen_registry.dart';

/// Estado do assistente de campo (conversa atual + lista de conversas).
class AgentState {
  const AgentState({
    this.convo = const [],
    this.threadId,
    this.pending,
    this.loading = false,
    this.error,
    this.threads = const [],
    this.threadsLoading = false,
  });

  final List<AgentRawMessage> convo;
  final String? threadId;
  final AgentPendingAction? pending;
  final bool loading;
  final String? error;
  final List<AgentThreadSummary> threads;
  final bool threadsLoading;

  List<AgentViewMessage> get messages => agentMessagesToView(convo);
  bool get hasConversation => convo.isNotEmpty;

  AgentState copyWith({
    List<AgentRawMessage>? convo,
    Object? threadId = _noChange,
    Object? pending = _noChange,
    bool? loading,
    Object? error = _noChange,
    List<AgentThreadSummary>? threads,
    bool? threadsLoading,
  }) {
    return AgentState(
      convo: convo ?? this.convo,
      threadId: threadId == _noChange ? this.threadId : threadId as String?,
      pending:
          pending == _noChange ? this.pending : pending as AgentPendingAction?,
      loading: loading ?? this.loading,
      error: error == _noChange ? this.error : error as String?,
      threads: threads ?? this.threads,
      threadsLoading: threadsLoading ?? this.threadsLoading,
    );
  }
}

const Object _noChange = Object();

final agentControllerProvider =
    StateNotifierProvider<AgentController, AgentState>((ref) {
  return AgentController(ref.read(apiClientProvider).dio);
});

class AgentController extends StateNotifier<AgentState> {
  AgentController(this._dio) : super(const AgentState());

  final Dio _dio;

  String _errorOf(Object e, String fallback) {
    if (e is DioException) {
      final data = e.response?.data;
      if (data is Map && data['message'] != null) {
        final msg = data['message'];
        if (msg is List) return msg.join(', ');
        return msg.toString();
      }
    }
    return fallback;
  }

  // ── Conversas (histórico) ──────────────────────────────────────────────

  Future<void> loadThreads() async {
    state = state.copyWith(threadsLoading: true);
    try {
      final res = await _dio.get(ApiEndpoints.workerAgentThreads);
      final rows = (res.data as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(AgentThreadSummary.fromJson)
          .toList();
      state = state.copyWith(threads: rows, threadsLoading: false);
    } catch (_) {
      state = state.copyWith(threadsLoading: false);
    }
  }

  void _apply(AgentResponse res) {
    state = state.copyWith(
      convo: res.messages,
      threadId: res.threadId,
      pending: res.status == 'awaiting_confirmation' ? res.pendingAction : null,
    );
    // Atualiza a lista de conversas (título/ordem podem ter mudado).
    loadThreads();
  }

  Future<void> _post({
    String? threadId,
    required List<AgentRawMessage> messages,
    String? confirmToolCallId,
  }) async {
    state = state.copyWith(loading: true, error: null);
    try {
      final res = await _dio.post(
        ApiEndpoints.workerAgentChat,
        data: {
          if (threadId != null) 'threadId': threadId,
          'messages': messages.map((m) => m.toJson()).toList(),
          if (confirmToolCallId != null)
            'confirm': {'toolCallId': confirmToolCallId},
        },
        options: Options(receiveTimeout: const Duration(seconds: 90)),
      );
      _apply(AgentResponse.fromJson(res.data as Map<String, dynamic>));
    } catch (e) {
      state = state.copyWith(
        error: _errorOf(e, 'Falha ao contactar o assistente.'),
      );
    } finally {
      state = state.copyWith(loading: false);
    }
  }

  /// Envia uma mensagem do trabalhador (texto + imagens opcionais por URL).
  Future<void> send(String text, {List<String> images = const []}) async {
    final trimmed = text.trim();
    if ((trimmed.isEmpty && images.isEmpty) || state.loading) return;

    dynamic content;
    if (images.isNotEmpty) {
      final parts = <Map<String, dynamic>>[];
      if (trimmed.isNotEmpty) parts.add({'type': 'text', 'text': trimmed});
      for (final url in images) {
        parts.add({
          'type': 'image_url',
          'image_url': {'url': url},
        });
      }
      content = parts;
    } else {
      content = trimmed;
    }

    final next = [
      ...state.convo,
      AgentRawMessage(role: 'user', content: content),
    ];
    state = state.copyWith(convo: next); // otimista
    await _post(threadId: state.threadId, messages: next);
  }

  /// Sobe uma imagem ao Storage (via backend) e devolve a URL pública.
  Future<String> uploadImage(String filePath) async {
    final form = FormData.fromMap({
      'file': await MultipartFile.fromFile(filePath),
    });
    final res = await _dio.post(
      ApiEndpoints.workerAgentUpload,
      data: form,
      options: Options(sendTimeout: const Duration(seconds: 60), receiveTimeout: const Duration(seconds: 60)),
    );
    return (res.data as Map<String, dynamic>)['url'] as String;
  }

  /// Transcreve um clip de áudio gravado (voz → texto).
  Future<String> transcribe(String filePath) async {
    final form = FormData.fromMap({
      'file': await MultipartFile.fromFile(
        filePath,
        filename: 'audio.m4a',
        contentType: MediaType('audio', 'm4a'),
      ),
    });
    final res = await _dio.post(
      ApiEndpoints.workerAgentTranscribe,
      data: form,
      options: Options(receiveTimeout: const Duration(seconds: 120)),
    );
    return ((res.data as Map<String, dynamic>)['text'] as String?)?.trim() ?? '';
  }

  Future<void> confirm() async {
    final pending = state.pending;
    if (pending == null || state.loading) return;
    await _post(
      threadId: state.threadId,
      messages: state.convo,
      confirmToolCallId: pending.toolCallId,
    );
  }

  void cancel() {
    final pending = state.pending;
    if (pending == null) return;
    // Remove o tool_call órfão para o próximo turno ficar consistente.
    final filtered = state.convo.where((m) {
      if (m.role == 'assistant' && m.toolCalls is List) {
        final hit = (m.toolCalls as List).any(
          (c) => c is Map && c['id'] == pending.toolCallId,
        );
        return !hit;
      }
      return true;
    }).toList();
    state = state.copyWith(convo: filtered, pending: null);
  }

  /// Começa uma conversa nova (a persistência cria a thread no 1.º envio).
  void newThread() {
    state = state.copyWith(
      convo: const [],
      threadId: null,
      pending: null,
      error: null,
    );
  }

  Future<void> openThread(String id) async {
    state = state.copyWith(loading: true, error: null);
    try {
      final res = await _dio.get(ApiEndpoints.workerAgentThreadById(id));
      final data = res.data as Map<String, dynamic>;
      final msgs = (data['messages'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(AgentRawMessage.fromJson)
          .toList();
      state = state.copyWith(
        convo: msgs,
        threadId: data['id'] as String?,
        pending: null,
      );
    } catch (e) {
      state = state.copyWith(error: _errorOf(e, 'Falha ao abrir a conversa.'));
    } finally {
      state = state.copyWith(loading: false);
    }
  }

  Future<void> deleteThread(String id) async {
    try {
      await _dio.delete(ApiEndpoints.workerAgentThreadById(id));
      if (id == state.threadId) newThread();
      await loadThreads();
    } catch (e) {
      state = state.copyWith(error: _errorOf(e, 'Falha ao apagar a conversa.'));
    }
  }

  void clearError() {
    if (state.error != null) state = state.copyWith(error: null);
  }

  /// Envia feedback de UI (print composto + desenho opcionais) → quadro do admin.
  Future<void> submitFeedback({
    required String note,
    String? theme,
    String? pageUrl,
    Uint8List? screenshot,
    Uint8List? annotation,
  }) async {
    // Resolve a tela em código (widget + ficheiro) a partir da rota, para o
    // feedback dizer ao admin/IA exatamente onde olhar no repositório.
    final screen = screenForRoute(pageUrl);
    final form = FormData.fromMap({
      'note': note,
      if (theme != null && theme.trim().isNotEmpty) 'theme': theme.trim(),
      if (pageUrl != null && pageUrl.isNotEmpty) 'pageUrl': pageUrl,
      if (screen != null) ...{
        'elementLabel': screen.widget,
        'elementSelector': screen.file,
      },
      if (screenshot != null)
        'screenshot': MultipartFile.fromBytes(
          screenshot,
          filename: 'feedback.png',
          contentType: MediaType('image', 'png'),
        ),
      if (annotation != null)
        'annotation': MultipartFile.fromBytes(
          annotation,
          filename: 'annotation.png',
          contentType: MediaType('image', 'png'),
        ),
    });
    await _dio.post(
      ApiEndpoints.workerFeedback,
      data: form,
      options: Options(sendTimeout: const Duration(seconds: 60), receiveTimeout: const Duration(seconds: 60)),
    );
  }
}
