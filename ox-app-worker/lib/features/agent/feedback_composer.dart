import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_flutter/lucide_flutter.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme_colors.dart';
import '../../l10n/app_localizations.dart';
import 'agent_provider.dart';
import 'feedback_overlay.dart';

/// Composer do feedback: mostra o print capturado + desenho e recolhe a nota e
/// o tema (sugerido por IA quando vazio). Submete ao quadro de feedback (admin).
class FeedbackComposer extends ConsumerStatefulWidget {
  const FeedbackComposer({
    super.key,
    required this.draft,
    required this.onClose,
  });

  final FeedbackDraft draft;
  final VoidCallback onClose;

  @override
  ConsumerState<FeedbackComposer> createState() => _FeedbackComposerState();
}

class _FeedbackComposerState extends ConsumerState<FeedbackComposer> {
  final _noteCtrl = TextEditingController();
  final _themeCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  bool _submitting = false;
  bool _done = false;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    // Com autofocus, o teclado abre logo — garante scroll após o layout.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollFocusedFieldIntoView();
    });
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    _themeCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _scrollFocusedFieldIntoView() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollCtrl.hasClients) return;
      _scrollCtrl.animateTo(
        _scrollCtrl.position.maxScrollExtent,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _submit() async {
    final note = _noteCtrl.text.trim();
    if (note.isEmpty || _submitting) return;
    setState(() {
      _submitting = true;
      _error = false;
    });
    try {
      await ref.read(agentControllerProvider.notifier).submitFeedback(
            note: note,
            theme: _themeCtrl.text,
            pageUrl: widget.draft.pageUrl,
            screenshot: widget.draft.screenshot,
            annotation: widget.draft.annotation,
          );
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _done = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final ox = context.ox;
    final shot = widget.draft.screenshot;
    final mq = MediaQuery.of(context);
    final viewInsets = mq.viewInsets;
    final safe = mq.padding;
    final keyboardOpen = viewInsets.bottom > 0;
    final maxDialogHeight = (mq.size.height -
            viewInsets.bottom -
            safe.top -
            safe.bottom -
            32)
        .clamp(220.0, mq.size.height);

    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            onTap: _submitting ? null : widget.onClose,
            child: Container(color: Colors.black.withValues(alpha: 0.45)),
          ),
        ),
        Positioned.fill(
          child: AnimatedPadding(
            duration: const Duration(milliseconds: 120),
            curve: Curves.easeOut,
            padding: EdgeInsets.fromLTRB(
              16,
              safe.top + 12,
              16,
              viewInsets.bottom + safe.bottom + 12,
            ),
            child: Align(
              alignment:
                  keyboardOpen ? Alignment.bottomCenter : Alignment.center,
              child: Material(
                color: ox.surface,
                borderRadius: BorderRadius.circular(20),
                clipBehavior: Clip.antiAlias,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: 420,
                    maxHeight: maxDialogHeight,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                    // Cabeçalho
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 16, 12, 14),
                      child: Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(LucideIcons.messageSquare,
                                size: 17, color: AppColors.primary),
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Text(
                              t.feedbackComposerTitle,
                              style: TextStyle(
                                color: ox.textStrong,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                fontFamily: 'Inter',
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: _submitting ? null : widget.onClose,
                            icon: Icon(LucideIcons.x,
                                size: 18, color: ox.textMuted),
                          ),
                        ],
                      ),
                    ),
                    Divider(height: 1, color: ox.divider),

                    if (_done)
                      _SuccessBody(onClose: widget.onClose)
                    else
                      Flexible(
                        child: SingleChildScrollView(
                          controller: _scrollCtrl,
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (shot != null)
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(14),
                                  child: Container(
                                    constraints:
                                        const BoxConstraints(maxHeight: 220),
                                    decoration: BoxDecoration(
                                      border: Border.all(color: ox.divider),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Image.memory(shot,
                                        fit: BoxFit.contain),
                                  ),
                                )
                              else
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: ox.surface2,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(LucideIcons.circleAlert,
                                          size: 16, color: ox.textMuted),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(t.feedbackNoShot,
                                            style: TextStyle(
                                                color: ox.textMuted,
                                                fontSize: 12.5,
                                                fontFamily: 'Inter')),
                                      ),
                                    ],
                                  ),
                                ),
                              const SizedBox(height: 16),
                              _Label(text: t.feedbackNoteLabel),
                              const SizedBox(height: 6),
                              TextField(
                                controller: _noteCtrl,
                                minLines: 3,
                                maxLines: 6,
                                autofocus: true,
                                textInputAction: TextInputAction.newline,
                                onChanged: (_) => setState(() {}),
                                onTap: _scrollFocusedFieldIntoView,
                                decoration: InputDecoration(
                                  hintText: t.feedbackNotePlaceholder,
                                ),
                              ),
                              const SizedBox(height: 14),
                              _Label(text: t.feedbackThemeLabel),
                              const SizedBox(height: 6),
                              TextField(
                                controller: _themeCtrl,
                                onTap: _scrollFocusedFieldIntoView,
                                decoration: InputDecoration(
                                  hintText: t.feedbackThemePlaceholder,
                                  prefixIcon: const Icon(LucideIcons.sparkles,
                                      size: 16, color: AppColors.primary),
                                ),
                              ),
                              if (_error) ...[
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    const Icon(LucideIcons.circleAlert,
                                        size: 16, color: AppColors.error),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(t.feedbackSubmitError,
                                          style: const TextStyle(
                                              color: AppColors.error,
                                              fontSize: 12.5,
                                              fontFamily: 'Inter')),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),

                    if (!_done) ...[
                      Divider(height: 1, color: ox.divider),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
                        child: Row(
                          children: [
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: _noteCtrl.text.trim().isEmpty ||
                                        _submitting
                                    ? null
                                    : _submit,
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: Colors.white,
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 14),
                                ),
                                icon: _submitting
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white),
                                      )
                                    : const Icon(LucideIcons.check, size: 16),
                                label: Text(t.feedbackSubmit),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SuccessBody extends StatelessWidget {
  const _SuccessBody({required this.onClose});
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final ox = context.ox;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppColors.success.withValues(alpha: 0.16),
              shape: BoxShape.circle,
            ),
            child: const Icon(LucideIcons.check,
                size: 28, color: AppColors.success),
          ),
          const SizedBox(height: 14),
          Text(t.feedbackSavedTitle,
              style: TextStyle(
                  color: ox.textStrong,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'Inter')),
          const SizedBox(height: 6),
          Text(t.feedbackSavedHint,
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: ox.textMuted, fontSize: 13, fontFamily: 'Inter')),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: onClose,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(48),
            ),
            child: Text(t.feedbackClose),
          ),
        ],
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label({required this.text});
  final String text;
  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        color: context.ox.textMuted,
        fontSize: 12,
        fontWeight: FontWeight.w600,
        fontFamily: 'Inter',
      ),
    );
  }
}
