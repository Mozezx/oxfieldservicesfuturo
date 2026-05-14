import 'package:flutter/material.dart';
import '../../core/theme/app_theme_colors.dart';
import 'ox_cached_network_image.dart';

/// Avatar circular: foto de rede ou inicial do nome/email.
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    required this.radius,
    this.imageUrl,
    this.label,
    this.onTap,
    this.emphasizeBorder = false,
  });

  final double radius;
  final String? imageUrl;
  final String? label;
  final VoidCallback? onTap;
  final bool emphasizeBorder;

  String get _initial {
    final t = (label ?? '').trim();
    if (t.isEmpty) return '?';
    return t.substring(0, 1).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final url = imageUrl?.trim();
    final child = url != null && url.isNotEmpty
        ? ClipOval(
            child: OxCachedNetworkImage(
              imageUrl: url,
              width: radius * 2,
              height: radius * 2,
              fit: BoxFit.cover,
              placeholderBorderRadius: radius,
              errorWidget: (_, __, ___) => _fallback(colors),
            ),
          )
        : _fallback(colors);

    final decorated = emphasizeBorder
        ? Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: colors.accent, width: 2),
            ),
            child: child,
          )
        : child;

    if (onTap == null) return decorated;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: decorated,
      ),
    );
  }

  Widget _fallback(AppThemeColors colors) {
    return CircleAvatar(
      radius: emphasizeBorder ? radius - 2 : radius,
      backgroundColor: colors.accent.withValues(alpha: 0.15),
      child: Text(
        _initial,
        style: TextStyle(
          color: colors.accent,
          fontWeight: FontWeight.w700,
          fontSize: radius * 0.75,
          fontFamily: 'Inter',
        ),
      ),
    );
  }
}
