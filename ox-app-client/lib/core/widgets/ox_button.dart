import 'package:flutter/material.dart';
import '../theme/app_gradients.dart';
import '../theme/app_theme_colors.dart';

enum OxButtonVariant { primary, secondary, danger }

class OxButton extends StatelessWidget {
  const OxButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = OxButtonVariant.primary,
    this.isLoading = false,
    this.icon,
    this.fullWidth = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final OxButtonVariant variant;
  final bool isLoading;
  final IconData? icon;
  final bool fullWidth;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final disabled = onPressed == null || isLoading;
    final textColor = _textColor(colors);

    Widget child = Row(
      mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (isLoading)
          SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: textColor,
            ),
          )
        else ...[
          if (icon != null) ...[
            Icon(icon, size: 18, color: textColor),
            const SizedBox(width: 8),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              fontFamily: 'Inter',
              color: textColor,
            ),
          ),
        ],
      ],
    );

    if (variant == OxButtonVariant.primary) {
      return Opacity(
        opacity: disabled ? 0.45 : 1.0,
        child: Container(
          width: fullWidth ? double.infinity : null,
          height: 54,
          decoration: BoxDecoration(
            gradient: disabled ? null : AppGradients.primaryButton,
            color: disabled ? colors.primary : null,
            borderRadius: BorderRadius.circular(14),
            boxShadow: disabled
                ? null
                : [
                    BoxShadow(
                      color: colors.primaryGlow,
                      blurRadius: 20,
                      offset: const Offset(0, 6),
                    ),
                  ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: disabled ? null : onPressed,
              borderRadius: BorderRadius.circular(14),
              splashColor: Colors.white12,
              highlightColor: Colors.white10,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: child,
              ),
            ),
          ),
        ),
      );
    }

    if (variant == OxButtonVariant.danger) {
      return SizedBox(
        width: fullWidth ? double.infinity : null,
        height: 54,
        child: OutlinedButton(
          onPressed: disabled ? null : onPressed,
          style: OutlinedButton.styleFrom(
            foregroundColor: colors.error,
            side: BorderSide(color: colors.error, width: 1.5),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          child: child,
        ),
      );
    }

    // secondary
    return SizedBox(
      width: fullWidth ? double.infinity : null,
      height: 54,
      child: OutlinedButton(
        onPressed: disabled ? null : onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: colors.primary,
          side: BorderSide(color: colors.primary, width: 1.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        child: child,
      ),
    );
  }

  Color _textColor(AppThemeColors colors) {
    switch (variant) {
      case OxButtonVariant.primary:
        return Colors.white;
      case OxButtonVariant.danger:
        return colors.error;
      case OxButtonVariant.secondary:
        return colors.primary;
    }
  }
}
