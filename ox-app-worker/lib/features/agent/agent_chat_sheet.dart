import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme_colors.dart';
import '../../l10n/app_localizations.dart';
import 'agent_models.dart';
import 'agent_provider.dart';
import 'agent_rich_text.dart';

const int _kMaxAttachments = 4;

class _Attachment {
  _Attachment({required this.id, required this.path});
  final String id;
  final String path;
  String? url;
  String status = 'uploading'; // uploading | done | error
}

/// Painel do assistente de campo: conversa, sugestões, anexos (imagem), voz,
/// histórico de conversas e (raro) cartão de confirmação. Espelha o admin.
class AgentChatSheet extends ConsumerStatefulWidget {
  const AgentChatSheet({
    super.key,
    required this.onClose,
    required this.onStartFeedback,
  });

  final VoidCallback onClose;
  final VoidCallback onStartFeedback;

  @override
  ConsumerState<AgentChatSheet> createState() => _AgentChatSheetState();
}

class _AgentChatSheetState extends ConsumerState<AgentChatSheet> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _picker = ImagePicker();
  final _recorder = AudioRecorder();
  final List<_Attachment> _attachments = [];

  bool _showHistory = false;
  bool _recording = false;
  bool _transcribing = false;
  String? _recordPath;
  String? _mediaError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(agentControllerProvider.notifier).loadThreads();
    });
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    unawaited(_recorder.dispose());
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOut,
        );
      }
    });
  }

  bool get _uploading => _attachments.any((a) => a.status == 'uploading');

  Future<void> _pickImages() async {
    final room = _kMaxAttachments - _attachments.length;
    if (room <= 0) return;
    final List<XFile> picked = await _picker.pickMultiImage(limit: room);
    if (picked.isEmpty) return;
    setState(() => _mediaError = null);
    for (final x in picked.take(room)) {
      final att = _Attachment(
        id: '${DateTime.now().microsecondsSinceEpoch}-${x.name}',
        path: x.path,
      );
      setState(() => _attachments.add(att));
      // Upload assíncrono; atualiza o anexo quando terminar.
      ref
          .read(agentControllerProvider.notifier)
          .uploadImage(x.path)
          .then((url) {
        if (!mounted) return;
        setState(() {
          att.url = url;
          att.status = 'done';
        });
      }).catchError((_) {
        if (!mounted) return;
        setState(() {
          att.status = 'error';
          _mediaError = AppLocalizations.of(context)!.agentAttachError;
        });
      });
    }
  }

  void _removeAttachment(String id) {
    setState(() => _attachments.removeWhere((a) => a.id == id));
  }

  Future<void> _toggleRecording() async {
    if (_transcribing) return;
    final t = AppLocalizations.of(context)!;
    if (_recording) {
      setState(() => _recording = false);
      final outPath = await _recorder.stop();
      final path = outPath ?? _recordPath;
      if (path == null) return;
      setState(() => _transcribing = true);
      try {
        final text =
            await ref.read(agentControllerProvider.notifier).transcribe(path);
        if (text.isNotEmpty) {
          _input.text =
              _input.text.isEmpty ? text : '${_input.text} $text';
          _input.selection =
              TextSelection.collapsed(offset: _input.text.length);
        }
      } catch (_) {
        if (mounted) setState(() => _mediaError = t.agentMicError);
      } finally {
        if (mounted) setState(() => _transcribing = false);
      }
      return;
    }

    final status = await Permission.microphone.request();
    if (!status.isGranted) {
      if (mounted) setState(() => _mediaError = t.agentMicDenied);
      return;
    }
    if (!await _recorder.hasPermission()) {
      if (mounted) setState(() => _mediaError = t.agentMicDenied);
      return;
    }
    final dir = await getTemporaryDirectory();
    _recordPath =
        '${dir.path}/agent_voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
    await _recorder.start(const RecordConfig(encoder: AudioEncoder.aacLc),
        path: _recordPath!);
    if (mounted) {
      setState(() {
        _recording = true;
        _mediaError = null;
      });
    }
  }

  void _send() {
    final state = ref.read(agentControllerProvider);
    if (state.loading || state.pending != null || _uploading) return;
    final text = _input.text.trim();
    final images = _attachments
        .where((a) => a.status == 'done' && a.url != null)
        .map((a) => a.url!)
        .toList();
    if (text.isEmpty && images.isEmpty) return;
    ref.read(agentControllerProvider.notifier).send(text, images: images);
    _input.clear();
    setState(() => _attachments.clear());
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final ox = context.ox;
    final state = ref.watch(agentControllerProvider);

    ref.listen(agentControllerProvider, (prev, next) {
      if (prev == null) return;
      if (next.messages.length != prev.messages.length || next.loading) {
        _scrollToBottom();
      }
    });

    return Material(
      color: ox.scaffold,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _header(context, t, ox, state),
            Expanded(
              child: _showHistory
                  ? _historyPanel(context, t, ox, state)
                  : _chatBody(context, t, ox, state),
            ),
            if (!_showHistory) ...[
              if (state.error != null || _mediaError != null)
                _errorBanner(ox, state.error ?? _mediaError!),
              if (state.pending != null) _pendingCard(t, ox, state),
              _inputBar(context, t, ox, state),
            ],
          ],
        ),
      ),
    );
  }

  // ── Header ───────────────────────────────────────────────────────────────
  Widget _header(BuildContext context, AppLocalizations t, AppThemeColors ox,
      AgentState state) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 8, 12),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: ox.divider)),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(11),
            ),
            child: const Icon(LucideIcons.sparkles,
                size: 20, color: AppColors.primary),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(t.agentTitle,
                    style: TextStyle(
                        color: ox.textStrong,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Inter')),
                Text(t.agentSubtitle,
                    style: TextStyle(
                        color: ox.textMuted,
                        fontSize: 10.5,
                        letterSpacing: 1.4,
                        fontWeight: FontWeight.w600,
                        fontFamily: 'Inter')),
              ],
            ),
          ),
          _headerBtn(LucideIcons.plus, t.agentNewChat, () {
            ref.read(agentControllerProvider.notifier).newThread();
            setState(() => _showHistory = false);
          }, ox),
          _headerBtn(LucideIcons.history, t.agentHistory, () {
            setState(() => _showHistory = !_showHistory);
          }, ox, active: _showHistory),
          _headerBtn(LucideIcons.x, t.agentClose, widget.onClose, ox),
        ],
      ),
    );
  }

  Widget _headerBtn(IconData icon, String tip, VoidCallback onTap,
      AppThemeColors ox,
      {bool active = false}) {
    return IconButton(
      tooltip: tip,
      onPressed: onTap,
      icon: Icon(icon, size: 18),
      color: active ? AppColors.primary : ox.textMuted,
      visualDensity: VisualDensity.compact,
    );
  }

  // ── Chat body ──────────────────────────────────────────────────────────────
  Widget _chatBody(BuildContext context, AppLocalizations t, AppThemeColors ox,
      AgentState state) {
    if (!state.hasConversation) {
      return _emptyState(t, ox);
    }
    final msgs = state.messages;
    return ListView.separated(
      controller: _scroll,
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
      itemCount: msgs.length + (state.loading ? 1 : 0),
      separatorBuilder: (_, __) => const SizedBox(height: 14),
      itemBuilder: (context, i) {
        if (i >= msgs.length) return _thinkingBubble(t, ox);
        return _messageBubble(t, ox, msgs[i]);
      },
    );
  }

  Widget _emptyState(AppLocalizations t, AppThemeColors ox) {
    final suggestions = [
      t.agentSuggestion1,
      t.agentSuggestion2,
      t.agentSuggestion3,
    ];
    return SingleChildScrollView(
      controller: _scroll,
      padding: const EdgeInsets.fromLTRB(20, 36, 20, 20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(LucideIcons.sparkles,
                size: 28, color: AppColors.primary),
          ),
          const SizedBox(height: 14),
          Text(t.agentEmptyTitle,
              style: TextStyle(
                  color: ox.textStrong,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'Inter')),
          const SizedBox(height: 6),
          Text(t.agentEmptyHint,
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: ox.textMuted, fontSize: 13, fontFamily: 'Inter')),
          const SizedBox(height: 22),
          for (final s in suggestions)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _suggestionChip(s, ox),
            ),
        ],
      ),
    );
  }

  Widget _suggestionChip(String s, AppThemeColors ox) {
    return InkWell(
      onTap: () {
        ref.read(agentControllerProvider.notifier).send(s);
        _scrollToBottom();
      },
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: ox.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: ox.divider),
        ),
        child: Text(s,
            style: TextStyle(
                color: ox.textStrong, fontSize: 13.5, fontFamily: 'Inter')),
      ),
    );
  }

  Widget _messageBubble(
      AppLocalizations t, AppThemeColors ox, AgentViewMessage m) {
    if (m.toolName != null && m.toolName!.isNotEmpty) {
      return Row(
        children: [
          Icon(LucideIcons.wrench, size: 14, color: ox.textMuted),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              t.agentUsingTool(m.toolName!),
              style: TextStyle(
                  color: ox.textMuted,
                  fontSize: 11.5,
                  fontFamily: 'Inter'),
            ),
          ),
        ],
      );
    }

    final isUser = m.role == 'user';
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.82),
        child: Container(
          padding: m.images.isNotEmpty
              ? const EdgeInsets.all(6)
              : const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: isUser ? AppColors.primary : ox.surface,
            borderRadius: BorderRadius.circular(16),
            border: isUser ? null : Border.all(color: ox.divider),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (m.images.isNotEmpty)
                Padding(
                  padding: EdgeInsets.only(bottom: m.text.isNotEmpty ? 8 : 0),
                  child: _imageGrid(m.images),
                ),
              if (m.text.isNotEmpty)
                Padding(
                  padding: m.images.isNotEmpty
                      ? const EdgeInsets.symmetric(horizontal: 6, vertical: 2)
                      : EdgeInsets.zero,
                  child: AgentRichText(
                    text: m.text,
                    color: isUser ? Colors.white : ox.textStrong,
                    onNavigate: m.role == 'assistant' ? widget.onClose : null,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _imageGrid(List<String> images) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(11),
      child: Wrap(
        spacing: 4,
        runSpacing: 4,
        children: [
          for (final src in images)
            ClipRRect(
              borderRadius: BorderRadius.circular(9),
              child: Image.network(
                src,
                width: images.length > 1 ? 120 : 200,
                height: images.length > 1 ? 120 : 150,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  width: 120,
                  height: 120,
                  color: Colors.black12,
                  child: const Icon(LucideIcons.imagePlus, color: Colors.white54),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _thinkingBubble(AppLocalizations t, AppThemeColors ox) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: ox.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: ox.divider),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 15,
              height: 15,
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: AppColors.primary),
            ),
            const SizedBox(width: 9),
            Text(t.agentThinking,
                style: TextStyle(
                    color: ox.textMuted, fontSize: 12.5, fontFamily: 'Inter')),
          ],
        ),
      ),
    );
  }

  // ── History ────────────────────────────────────────────────────────────────
  Widget _historyPanel(BuildContext context, AppLocalizations t,
      AppThemeColors ox, AgentState state) {
    if (state.threadsLoading && state.threads.isEmpty) {
      return Center(
        child: Text(t.agentLoadingThreads,
            style: TextStyle(color: ox.textMuted, fontFamily: 'Inter')),
      );
    }
    if (state.threads.isEmpty) {
      return Center(
        child: Text(t.agentNoThreads,
            style: TextStyle(color: ox.textMuted, fontFamily: 'Inter')),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      itemCount: state.threads.length,
      separatorBuilder: (_, __) => const SizedBox(height: 4),
      itemBuilder: (context, i) {
        final th = state.threads[i];
        final active = th.id == state.threadId;
        return Material(
          color: active ? ox.surface2 : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () {
              ref.read(agentControllerProvider.notifier).openThread(th.id);
              setState(() => _showHistory = false);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
              child: Row(
                children: [
                  Icon(LucideIcons.messageSquare, size: 16, color: ox.textMuted),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Text(
                      th.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: ox.textStrong,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                          fontFamily: 'Inter'),
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: () => ref
                        .read(agentControllerProvider.notifier)
                        .deleteThread(th.id),
                    icon: const Icon(LucideIcons.trash2, size: 15),
                    color: ox.textMuted,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // ── Error + pending ──────────────────────────────────────────────────────
  Widget _errorBanner(AppThemeColors ox, String message) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(LucideIcons.circleAlert, size: 16, color: AppColors.error),
          const SizedBox(width: 8),
          Expanded(
            child: Text(message,
                style: const TextStyle(
                    color: AppColors.error, fontSize: 12.5, fontFamily: 'Inter')),
          ),
        ],
      ),
    );
  }

  Widget _pendingCard(AppLocalizations t, AppThemeColors ox, AgentState state) {
    final p = state.pending!;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      decoration: BoxDecoration(
        color: ox.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ox.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            decoration: const BoxDecoration(
              border: Border(
                  left: BorderSide(color: AppColors.primary, width: 2)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t.agentConfirmLabel.toUpperCase(),
                    style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 10,
                        letterSpacing: 1.5,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Inter')),
                const SizedBox(height: 5),
                AgentRichText(
                    text: p.summary.isNotEmpty ? p.summary : t.agentConfirmGeneric,
                    color: ox.textStrong),
              ],
            ),
          ),
          Divider(height: 1, color: ox.divider),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: state.loading
                        ? null
                        : () =>
                            ref.read(agentControllerProvider.notifier).confirm(),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(LucideIcons.check, size: 16),
                    label: Text(t.agentConfirm),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: state.loading
                        ? null
                        : () =>
                            ref.read(agentControllerProvider.notifier).cancel(),
                    child: Text(t.agentCancel),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Input bar ──────────────────────────────────────────────────────────────
  Widget _inputBar(BuildContext context, AppLocalizations t, AppThemeColors ox,
      AgentState state) {
    final disabled = state.pending != null;
    final canSend = (!disabled) &&
        !state.loading &&
        !_uploading &&
        (_input.text.trim().isNotEmpty ||
            _attachments.any((a) => a.status == 'done'));

    return Container(
      padding: EdgeInsets.fromLTRB(
          12, 8, 12, 10 + MediaQuery.of(context).padding.bottom),
      decoration: BoxDecoration(
        color: ox.scaffold,
        border: Border(top: BorderSide(color: ox.divider)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_attachments.isNotEmpty)
            SizedBox(
              height: 66,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.only(bottom: 8),
                itemCount: _attachments.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, i) => _attachmentThumb(_attachments[i], ox),
              ),
            ),
          Container(
            decoration: BoxDecoration(
              color: ox.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: ox.divider),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                _inputIcon(
                  LucideIcons.squareDashedMousePointer,
                  t.agentFeedbackTooltip,
                  disabled ? null : widget.onStartFeedback,
                  ox,
                ),
                _inputIcon(
                  LucideIcons.imagePlus,
                  t.agentAttach,
                  (disabled || _attachments.length >= _kMaxAttachments)
                      ? null
                      : _pickImages,
                  ox,
                ),
                _inputIcon(
                  _transcribing
                      ? null
                      : (_recording ? LucideIcons.square : LucideIcons.mic),
                  _recording ? t.agentMicStop : t.agentMicStart,
                  disabled ? null : _toggleRecording,
                  ox,
                  loading: _transcribing,
                  active: _recording,
                ),
                Expanded(
                  child: TextField(
                    controller: _input,
                    minLines: 1,
                    maxLines: 5,
                    enabled: !disabled,
                    onChanged: (_) => setState(() {}),
                    textInputAction: TextInputAction.newline,
                    style: TextStyle(
                        color: ox.textStrong, fontSize: 14, fontFamily: 'Inter'),
                    decoration: InputDecoration(
                      isDense: true,
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding:
                          const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                      hintText: disabled
                          ? t.agentPlaceholderPending
                          : (_recording
                              ? t.agentMicRecording
                              : t.agentPlaceholder),
                      hintStyle:
                          TextStyle(color: ox.textMuted, fontSize: 14),
                    ),
                  ),
                ),
                const SizedBox(width: 2),
                _sendButton(canSend),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _inputIcon(IconData? icon, String tip, VoidCallback? onTap,
      AppThemeColors ox,
      {bool loading = false, bool active = false}) {
    return IconButton(
      tooltip: tip,
      onPressed: onTap,
      visualDensity: VisualDensity.compact,
      icon: loading
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: AppColors.primary),
            )
          : Icon(icon, size: 18),
      color: active ? AppColors.error : ox.textMuted,
    );
  }

  Widget _sendButton(bool canSend) {
    return GestureDetector(
      onTap: canSend ? _send : null,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: canSend
              ? AppColors.primary
              : AppColors.primary.withValues(alpha: 0.35),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(LucideIcons.send, size: 17, color: Colors.white),
      ),
    );
  }

  Widget _attachmentThumb(_Attachment a, AppThemeColors ox) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.file(File(a.path),
              width: 58, height: 58, fit: BoxFit.cover),
        ),
        if (a.status == 'uploading')
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Center(
                child: SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white),
                ),
              ),
            ),
          ),
        if (a.status == 'error')
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(LucideIcons.circleAlert,
                  size: 16, color: Colors.white),
            ),
          ),
        Positioned(
          top: -6,
          right: -6,
          child: IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: () => _removeAttachment(a.id),
            icon: const Icon(LucideIcons.x, size: 13),
            color: Colors.white,
            style: IconButton.styleFrom(
              backgroundColor: Colors.black54,
              minimumSize: const Size(22, 22),
              padding: EdgeInsets.zero,
            ),
          ),
        ),
      ],
    );
  }
}
