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
    this.bottom,
  });

  final String? title;
  final bool showLogo;
  final List<Widget>? actions;
  final Widget? leading;
  final bool centerTitle;
  final PreferredSizeWidget? bottom;

  @override
  Widget build(BuildContext context) {
    final ox = context.ox;
    return AppBar(
      backgroundColor: ox.navBg,
      foregroundColor: ox.textStrong,
      elevation: 0,
      centerTitle: centerTitle,
      leading: leading,
      bottom: bottom,
      title: showLogo
          ? Image.asset('assets/logo.webp', height: 40)
          : title != null
              ? Text(
                  title!,
                  style: TextStyle(
                    color: ox.textStrong,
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
  Size get preferredSize => Size.fromHeight(
        kToolbarHeight + (bottom?.preferredSize.height ?? 0),
      );
}
