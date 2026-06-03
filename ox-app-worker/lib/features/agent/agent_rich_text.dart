import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

/// Render mínimo do texto do assistente: **negrito**, links [texto](href) e
/// quebras de linha. Sem dependência de markdown (espelha o RichText do admin).
class AgentRichText extends StatefulWidget {
  const AgentRichText({
    super.key,
    required this.text,
    required this.color,
    this.onNavigate,
  });

  final String text;
  final Color color;
  final VoidCallback? onNavigate;

  @override
  State<AgentRichText> createState() => _AgentRichTextState();
}

class _AgentRichTextState extends State<AgentRichText> {
  final List<TapGestureRecognizer> _recognizers = [];

  static final _token = RegExp(r'(\*\*[^*]+\*\*|\[[^\]]+\]\([^)]+\))');
  static final _link = RegExp(r'^\[([^\]]+)\]\(([^)]+)\)$');

  @override
  void dispose() {
    for (final r in _recognizers) {
      r.dispose();
    }
    super.dispose();
  }

  void _openLink(String href) {
    if (href.startsWith('/')) {
      widget.onNavigate?.call();
      try {
        GoRouter.of(context).go(href);
      } catch (_) {}
    } else {
      launchUrl(Uri.parse(href), mode: LaunchMode.externalApplication)
          .ignore();
    }
  }

  @override
  Widget build(BuildContext context) {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();

    final lines = widget.text.split('\n');
    final children = <TextSpan>[];

    for (var li = 0; li < lines.length; li++) {
      final parts = lines[li].split(_token);
      for (final p in parts) {
        if (p.isEmpty) continue;
        if (p.startsWith('**') && p.endsWith('**')) {
          children.add(TextSpan(
            text: p.substring(2, p.length - 2),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ));
          continue;
        }
        final m = _link.firstMatch(p);
        if (m != null) {
          final label = m.group(1)!;
          final href = m.group(2)!;
          final rec = TapGestureRecognizer()..onTap = () => _openLink(href);
          _recognizers.add(rec);
          children.add(TextSpan(
            text: label,
            recognizer: rec,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              decoration: TextDecoration.underline,
              color: widget.color,
            ),
          ));
          continue;
        }
        children.add(TextSpan(text: p));
      }
      if (li < lines.length - 1) children.add(const TextSpan(text: '\n'));
    }

    return Text.rich(
      TextSpan(children: children),
      style: TextStyle(
        color: widget.color,
        fontSize: 14,
        height: 1.45,
        fontFamily: 'Inter',
      ),
    );
  }
}
