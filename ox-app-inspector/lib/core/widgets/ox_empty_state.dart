import 'package:flutter/material.dart';
import '../theme/app_theme_colors.dart';

class OxEmptyState extends StatelessWidget {
  const OxEmptyState({
    super.key,
    required this.message,
    required this.icon,
    this.action,
  });

  final String message;
  final IconData icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: context.ox.surface,
                shape: BoxShape.circle,
                border: Border.all(color: context.ox.divider),
              ),
              child: Icon(icon, size: 32, color: context.ox.textMuted),
            ),
            const SizedBox(height: 16),
            Text(
              message,
              style: TextStyle(
                color: context.ox.textMuted,
                fontSize: 14,
                fontFamily: 'Inter',
              ),
              textAlign: TextAlign.center,
            ),
            if (action != null) ...[
              const SizedBox(height: 20),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}
