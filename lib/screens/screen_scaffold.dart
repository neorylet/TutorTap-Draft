import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../widgets/custom_app_bar.dart';

class ScreenScaffold extends StatelessWidget {
  const ScreenScaffold({
    super.key,
    required this.body,
    this.title,
    this.subtitle,
    this.actions,
    this.floatingActionButton,
    this.showBack = true,
    this.showAppBar = true,
  });

  final String? title;
  final Widget body;
  final String? subtitle;
  final List<Widget>? actions;
  final Widget? floatingActionButton;
  final bool showBack;
  final bool showAppBar;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.page,
      appBar: showAppBar && title != null
          ? CustomAppBar(
              title: title!,
              subtitle: subtitle,
              actions: actions,
              showBack: showBack,
            )
          : null,
      body: SafeArea(
        child: Padding(padding: const EdgeInsets.all(16), child: body),
      ),
      floatingActionButton: floatingActionButton,
    );
  }
}

class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 11, vertical: 12),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.card,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(16),
      ),
      child: child,
    );
  }
}

class CardRow extends StatelessWidget {
  const CardRow({
    super.key,
    required this.label,
    this.value,
    this.trailing,
    this.showDivider = true,
  });

  final String label;
  final String? value;
  final Widget? trailing;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: showDivider
            ? const Border(bottom: BorderSide(color: AppColors.borderSoft))
            : null,
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              label,
              style: text.bodySmall?.copyWith(color: AppColors.muted),
            ),
          ),
          if (value != null)
            Text(
              value!,
              style: text.bodyMedium?.copyWith(
                color: AppColors.ink,
                fontWeight: FontWeight.w600,
              ),
            ),
          ?trailing,
        ],
      ),
    );
  }
}

class EmptyHint extends StatelessWidget {
  const EmptyHint({
    super.key,
    required this.message,
    this.icon = Icons.inbox_outlined,
    this.title,
    this.subtitle,
    this.center = false,
  });

  final String message;
  final IconData icon;
  final String? title;
  final String? subtitle;
  final bool center;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final Widget content = Padding(
      padding: const EdgeInsets.symmetric(vertical: 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              color: AppColors.cardAlt,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 26, color: AppColors.inkSoft),
          ),
          const SizedBox(height: 12),
          if (title != null) ...<Widget>[
            Text(
              title!,
              textAlign: TextAlign.center,
              style: text.titleMedium?.copyWith(color: AppColors.ink),
            ),
            const SizedBox(height: 4),
          ],
          Text(
            message,
            textAlign: TextAlign.center,
            style: text.bodySmall?.copyWith(color: AppColors.muted),
          ),
          if (subtitle != null) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              subtitle!,
              textAlign: TextAlign.center,
              style: text.bodySmall?.copyWith(color: AppColors.muted),
            ),
          ],
        ],
      ),
    );
    if (center) {
      return Center(child: content);
    }
    return content;
  }
}
