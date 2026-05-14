import 'package:flutter/material.dart';
import '../theme/app_theme_colors.dart';

class OxAppBar extends StatelessWidget implements PreferredSizeWidget {
  const OxAppBar({
    super.key,
    this.title,
    this.showLogo = false,
    this.actions,
    this.leading,
    this.centerTitle = false,
  });

  final String? title;
  final bool showLogo;
  final List<Widget>? actions;
  final Widget? leading;
  final bool centerTitle;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AppBar(
      backgroundColor: colors.navBackground,
      foregroundColor: colors.textPrimary,
      elevation: 0,
      centerTitle: centerTitle,
      leading: leading,
      title: showLogo
          ? Image.asset('assets/logo.webp', height: 40)
          : title != null
              ? Text(
                  title!,
                  style: TextStyle(
                    color: colors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    fontFamily: 'Inter',
                  ),
                )
              : null,
      actions: actions,
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
