import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/router/app_router.dart' show routerProvider;
import '../../core/router/main_shell.dart' show kMainShellBottomChrome;
import '../../core/theme/app_colors.dart';
import '../../l10n/app_localizations.dart';
import 'agent_chat_sheet.dart';
import 'feedback_composer.dart';
import 'feedback_overlay.dart';

const double _kLauncherSize = 56;

/// Host do assistente de campo: bota­o flutuante (arrastável), painel de chat,
/// modo feedback e composer. Montado por cima do conteúdo das tabs (MainShell).
class AgentHost extends ConsumerStatefulWidget {
  const AgentHost({super.key, required this.pageBoundaryKey});

  /// Chave do RepaintBoundary que envolve a página (para o print do feedback).
  final GlobalKey pageBoundaryKey;

  @override
  ConsumerState<AgentHost> createState() => _AgentHostState();
}

class _AgentHostState extends ConsumerState<AgentHost> {
  bool _open = false;
  bool _feedback = false;
  FeedbackDraft? _draft;
  Offset? _pos; // canto superior-esquerdo do launcher

  String get _currentPageUrl {
    // Tenta via context (funciona quando AgentHost está dentro do Navigator).
    try {
      return GoRouter.of(context)
          .routerDelegate
          .currentConfiguration
          .uri
          .toString();
    } catch (_) {}
    // Fallback via Riverpod (funciona quando AgentHost está no MaterialApp.builder,
    // acima do Navigator, onde GoRouter.of(context) não está disponível).
    try {
      return ref
          .read(routerProvider)
          .routerDelegate
          .currentConfiguration
          .uri
          .toString();
    } catch (_) {
      return '';
    }
  }

  void _startFeedback() {
    setState(() {
      _open = false;
      _feedback = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Não mostra o agente em telas não autenticadas (login, splash, etc.).
    if (Supabase.instance.client.auth.currentSession == null) {
      return const SizedBox.shrink();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        final pad = MediaQuery.of(context).padding;
        // Posição inicial: canto inferior-direito, acima da barra de navegação.
        _pos ??= Offset(
          size.width - _kLauncherSize - 16,
          size.height -
              _kLauncherSize -
              kMainShellBottomChrome -
              pad.bottom -
              8,
        );

        return Stack(
          children: [
            // Painel de chat (ecrã inteiro).
            if (_open && !_feedback)
              Positioned.fill(
                child: _AnimatedPanel(
                  child: AgentChatSheet(
                    onClose: () => setState(() => _open = false),
                    onStartFeedback: _startFeedback,
                  ),
                ),
              ),

            // Modo feedback (desenhar sobre o ecrã + capturar).
            if (_feedback)
              Positioned.fill(
                child: FeedbackOverlay(
                  pageBoundaryKey: widget.pageBoundaryKey,
                  pageUrl: _currentPageUrl,
                  labels: FeedbackOverlayLabels(
                    drawHint: AppLocalizations.of(context)!.feedbackDrawHint,
                    undo: AppLocalizations.of(context)!.feedbackUndo,
                    clear: AppLocalizations.of(context)!.feedbackClear,
                    cancel: AppLocalizations.of(context)!.feedbackCancel,
                    done: AppLocalizations.of(context)!.feedbackDone,
                  ),
                  onCancel: () => setState(() => _feedback = false),
                  onComplete: (d) => setState(() {
                    _feedback = false;
                    _draft = d;
                  }),
                ),
              ),

            // Composer do feedback.
            if (_draft != null)
              Positioned.fill(
                child: FeedbackComposer(
                  draft: _draft!,
                  onClose: () => setState(() => _draft = null),
                ),
              ),

            // Launcher arrastável.
            if (!_open && _draft == null && !_feedback)
              Positioned(
                left: _pos!.dx,
                top: _pos!.dy,
                child: _DraggableLauncher(
                  onTap: () => setState(() => _open = true),
                  onDrag: (delta) {
                    setState(() {
                      final nx = (_pos!.dx + delta.dx).clamp(
                          8.0, size.width - _kLauncherSize - 8);
                      final ny = (_pos!.dy + delta.dy).clamp(
                          pad.top + 8,
                          size.height - _kLauncherSize - pad.bottom - 8);
                      _pos = Offset(nx, ny);
                    });
                  },
                  onDragEnd: () {
                    // Encosta ao bordo mais próximo (esquerda/direita).
                    setState(() {
                      final toRight =
                          _pos!.dx + _kLauncherSize / 2 > size.width / 2;
                      _pos = Offset(
                        toRight ? size.width - _kLauncherSize - 16 : 16,
                        _pos!.dy,
                      );
                    });
                  },
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Botão flutuante arrastável com anel pulsante (espelha o launcher do admin).
class _DraggableLauncher extends StatefulWidget {
  const _DraggableLauncher({
    required this.onTap,
    required this.onDrag,
    required this.onDragEnd,
  });

  final VoidCallback onTap;
  final ValueChanged<Offset> onDrag;
  final VoidCallback onDragEnd;

  @override
  State<_DraggableLauncher> createState() => _DraggableLauncherState();
}

class _DraggableLauncherState extends State<_DraggableLauncher>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2500),
  )..repeat();
  bool _dragging = false;

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      onPanStart: (_) => setState(() => _dragging = true),
      onPanUpdate: (d) => widget.onDrag(d.delta),
      onPanEnd: (_) {
        setState(() => _dragging = false);
        widget.onDragEnd();
      },
      child: SizedBox(
        width: _kLauncherSize,
        height: _kLauncherSize,
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (!_dragging)
              AnimatedBuilder(
                animation: _pulse,
                builder: (_, __) {
                  final scale = 1.0 + (_pulse.value * 0.35);
                  final opacity = (1.0 - _pulse.value) * 0.45;
                  return Transform.scale(
                    scale: scale,
                    child: Container(
                      width: _kLauncherSize,
                      height: _kLauncherSize,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.primary.withValues(alpha: opacity),
                      ),
                    ),
                  );
                },
              ),
            AnimatedScale(
              scale: _dragging ? 1.08 : 1.0,
              duration: const Duration(milliseconds: 150),
              child: Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.45),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: const Icon(LucideIcons.sparkles,
                    color: Colors.white, size: 24),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Entrada suave (slide de baixo + fade) do painel de chat.
class _AnimatedPanel extends StatefulWidget {
  const _AnimatedPanel({required this.child});
  final Widget child;

  @override
  State<_AnimatedPanel> createState() => _AnimatedPanelState();
}

class _AnimatedPanelState extends State<_AnimatedPanel>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 280),
  )..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curve = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: curve,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.06),
          end: Offset.zero,
        ).animate(curve),
        child: widget.child,
      ),
    );
  }
}
