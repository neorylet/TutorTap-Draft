import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  const CustomAppBar({
    super.key,
    required this.title,
    this.subtitle,
    this.showBack = true,
    this.actions,
  });

  final String title;
  final String? subtitle;
  final bool showBack;
  final List<Widget>? actions;

  @override
  Size get preferredSize => const Size.fromHeight(56);

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return AppBar(
      automaticallyImplyLeading: false,
      backgroundColor: AppColors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      leading: showBack
          ? Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Center(
                child: _CircleAction(
                  icon: Icons.arrow_back_ios_new,
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ),
            )
          : null,
      leadingWidth: showBack ? 48 : 0,
      title: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Text(
            title,
            textAlign: TextAlign.center,
            style: text.titleLarge?.copyWith(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
          if (subtitle != null)
            Text(
              subtitle!,
              textAlign: TextAlign.center,
              style: text.bodySmall?.copyWith(
                fontSize: 10.5,
                color: AppColors.muted,
              ),
            ),
        ],
      ),
      actions: actions == null
          ? null
          : <Widget>[
              for (final Widget action in actions!)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Center(child: _wrapAction(action)),
                ),
            ],
    );
  }

  Widget _wrapAction(Widget action) {
    if (action is IconButton) {
      final Icon iconWidget = action.icon as Icon;
      return _CircleAction(
        icon: iconWidget.icon ?? Icons.circle,
        onPressed: action.onPressed,
      );
    }
    return action;
  }
}

class _CircleAction extends StatelessWidget {
  const _CircleAction({required this.icon, this.onPressed});

  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 32,
      height: 32,
      child: Material(
        color: AppColors.card,
        shape: CircleBorder(
          side: const BorderSide(color: AppColors.border),
        ),
        child: InkWell(
          onTap: onPressed,
          customBorder: const CircleBorder(),
          child: Icon(icon, size: 16, color: AppColors.ink),
        ),
      ),
    );
  }
}
