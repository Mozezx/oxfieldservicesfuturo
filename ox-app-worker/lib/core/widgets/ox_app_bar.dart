import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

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
    return AppBar(
      backgroundColor: AppColors.navBackground,
      foregroundColor: AppColors.textPrimary,
      elevation: 0,
      centerTitle: centerTitle,
      leading: leading,
      bottom: bottom,
      title: showLogo
          ? Image.asset('assets/logo.webp', height: 40)
          : title != null
              ? Text(
                  title!,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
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
