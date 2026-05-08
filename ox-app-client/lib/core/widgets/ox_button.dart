import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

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
    final disabled = onPressed == null || isLoading;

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
              color: _textColor,
            ),
          )
        else ...[
          if (icon != null) ...[
            Icon(icon, size: 18, color: _textColor),
            const SizedBox(width: 8),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              fontFamily: 'Inter',
              color: _textColor,
            ),
          ),
        ],
      ],
    );

    if (variant == OxButtonVariant.primary) {
      return Opacity(
        opacity: disabled ? 0.4 : 1.0,
        child: Container(
          width: fullWidth ? double.infinity : null,
          height: 52,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(12),
            boxShadow: disabled
                ? null
                : const [
                    BoxShadow(
                      color: Color(0x280F4C81),
                      blurRadius: 16,
                      offset: Offset(0, 4),
                    ),
                  ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: disabled ? null : onPressed,
              borderRadius: BorderRadius.circular(12),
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
        height: 52,
        child: OutlinedButton(
          onPressed: disabled ? null : onPressed,
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.error,
            side: const BorderSide(color: AppColors.error, width: 1.5),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: child,
        ),
      );
    }

    // secondary
    return SizedBox(
      width: fullWidth ? double.infinity : null,
      height: 52,
      child: OutlinedButton(
        onPressed: disabled ? null : onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          side: const BorderSide(color: AppColors.primary, width: 1.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: child,
      ),
    );
  }

  Color get _textColor {
    switch (variant) {
      case OxButtonVariant.primary:
        return Colors.white;
      case OxButtonVariant.danger:
        return AppColors.error;
      case OxButtonVariant.secondary:
        return AppColors.primary;
    }
  }
}
