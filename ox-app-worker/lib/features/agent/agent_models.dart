// Modelos do assistente de campo (espelham o contrato do agente do admin /
// backend `/worker/agent`). As mensagens "raw" seguem o formato OpenAI Chat e são
// tratadas como opacas pelo cliente (reenviadas tal como recebidas).

/// Mensagem no formato OpenAI Chat. `content` é String, Lista de partes
/// multimodais (texto / image_url) ou null (mensagens só com tool_calls).
class AgentRawMessage {
  AgentRawMessage({
    required this.role,
    this.content,
    this.toolCalls,
    this.toolCallId,
  });

  final String role;
  final dynamic content; // String | List<dynamic> | null
  final dynamic toolCalls; // opaco
  final String? toolCallId;

  factory AgentRawMessage.fromJson(Map<String, dynamic> j) => AgentRawMessage(
        role: j['role'] as String,
        content: j['content'],
        toolCalls: j['tool_calls'],
        toolCallId: j['tool_call_id'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'role': role,
        if (content != null) 'content': content,
        if (toolCalls != null) 'tool_calls': toolCalls,
        if (toolCallId != null) 'tool_call_id': toolCallId,
      };
}

/// Ação proposta à espera de confirmação humana (raro no worker — só leitura —
/// mas mantido para paridade com o contrato do agente do admin).
class AgentPendingAction {
  AgentPendingAction({
    required this.toolCallId,
    required this.tool,
    required this.summary,
  });

  final String toolCallId;
  final String tool;
  final String summary;

  factory AgentPendingAction.fromJson(Map<String, dynamic> j) =>
      AgentPendingAction(
        toolCallId: j['toolCallId'] as String? ?? '',
        tool: j['tool'] as String? ?? '',
        summary: j['summary'] as String? ?? '',
      );
}

/// Resumo de uma conversa (sem o corpo das mensagens).
class AgentThreadSummary {
  AgentThreadSummary({
    required this.id,
    required this.title,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final DateTime updatedAt;

  factory AgentThreadSummary.fromJson(Map<String, dynamic> j) =>
      AgentThreadSummary(
        id: j['id'] as String,
        title: (j['title'] as String?)?.trim().isNotEmpty == true
            ? j['title'] as String
            : 'Conversa',
        updatedAt:
            DateTime.tryParse(j['updatedAt'] as String? ?? '') ?? DateTime.now(),
      );
}

/// Resposta de `/worker/agent/chat`.
class AgentResponse {
  AgentResponse({
    required this.status,
    required this.messages,
    required this.threadId,
    required this.title,
    this.reply,
    this.pendingAction,
  });

  final String status; // 'completed' | 'awaiting_confirmation'
  final List<AgentRawMessage> messages;
  final String threadId;
  final String title;
  final String? reply;
  final AgentPendingAction? pendingAction;

  factory AgentResponse.fromJson(Map<String, dynamic> j) => AgentResponse(
        status: j['status'] as String? ?? 'completed',
        reply: j['reply'] as String?,
        threadId: j['threadId'] as String? ?? '',
        title: j['title'] as String? ?? '',
        pendingAction: j['pendingAction'] is Map<String, dynamic>
            ? AgentPendingAction.fromJson(
                j['pendingAction'] as Map<String, dynamic>)
            : null,
        messages: (j['messages'] as List<dynamic>? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(AgentRawMessage.fromJson)
            .toList(),
      );
}

/// Item já pronto para render no chat (derivado do array opaco).
class AgentViewMessage {
  AgentViewMessage({
    required this.id,
    required this.role, // 'user' | 'assistant'
    required this.text,
    this.images = const [],
    this.toolName,
  });

  final String id;
  final String role;
  final String text;
  final List<String> images;
  final String? toolName;
}

class _SplitContent {
  _SplitContent(this.text, this.images);
  final String text;
  final List<String> images;
}

_SplitContent _splitContent(dynamic content) {
  if (content is String) return _SplitContent(content, const []);
  if (content is List) {
    final texts = <String>[];
    final images = <String>[];
    for (final p in content) {
      if (p is Map) {
        if (p['type'] == 'text' && p['text'] is String) {
          texts.add(p['text'] as String);
        } else if (p['type'] == 'image_url') {
          final url = (p['image_url'] is Map) ? p['image_url']['url'] : null;
          if (url is String && url.isNotEmpty) images.add(url);
        }
      }
    }
    return _SplitContent(texts.join('\n'), images);
  }
  return _SplitContent('', const []);
}

/// Converte o array opaco de mensagens nas bolhas a mostrar no chat.
List<AgentViewMessage> agentMessagesToView(List<AgentRawMessage> messages) {
  final out = <AgentViewMessage>[];
  for (var i = 0; i < messages.length; i++) {
    final m = messages[i];
    if (m.role == 'user' && m.content != null) {
      final s = _splitContent(m.content);
      if (s.text.isNotEmpty || s.images.isNotEmpty) {
        out.add(AgentViewMessage(
          id: 'u-$i',
          role: 'user',
          text: s.text,
          images: s.images,
        ));
      }
    } else if (m.role == 'assistant') {
      final text = _splitContent(m.content).text.trim();
      if (text.isNotEmpty) {
        out.add(AgentViewMessage(id: 'a-$i', role: 'assistant', text: text));
      } else if (m.toolCalls is List && (m.toolCalls as List).isNotEmpty) {
        final names = (m.toolCalls as List)
            .map((c) =>
                (c is Map && c['function'] is Map) ? c['function']['name'] : null)
            .whereType<String>()
            .join(', ');
        out.add(AgentViewMessage(
          id: 't-$i',
          role: 'assistant',
          text: '',
          toolName: names,
        ));
      }
    }
  }
  return out;
}
