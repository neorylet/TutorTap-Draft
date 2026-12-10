import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

enum PillButtonVariant { primary, secondary, text, amber, danger }

class PillButton extends StatelessWidget {
  const PillButton({
    super.key,
    required this.label,
    this.onPressed,
    this.variant = PillButtonVariant.primary,
    this.icon,
    this.expanded = true,
    this.minHeight = 46,
  });

  final String label;
  final VoidCallback? onPressed;
  final PillButtonVariant variant;
  final IconData? icon;
  final bool expanded;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    final (Color background, Color foreground, BorderSide side) = switch (variant) {
      PillButtonVariant.primary => (
        AppColors.forest,
        AppColors.onForest,
        BorderSide.none,
      ),
      PillButtonVariant.secondary => (
        AppColors.card,
        AppColors.forest,
        const BorderSide(color: AppColors.border),
      ),
      PillButtonVariant.text => (
        AppColors.transparent,
        AppColors.forest,
        BorderSide.none,
      ),
      PillButtonVariant.amber => (
        AppColors.ochreSoft,
        AppColors.ochre,
        const BorderSide(color: AppColors.ochre),
      ),
      PillButtonVariant.danger => (
        AppColors.danger,
        AppColors.onForest,
        BorderSide.none,
      ),
    };

    return SizedBox(
      width: expanded ? double.infinity : null,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: background,
          foregroundColor: foreground,
          disabledBackgroundColor: AppColors.cardAlt,
          disabledForegroundColor: AppColors.muted,
          elevation: 0,
          side: side,
          minimumSize: Size(0, minHeight),
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 18),
          textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w600,
                color: foreground,
              ),
        ),
        child: Row(
          mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            if (icon != null) ...<Widget>[
              Icon(icon, size: 18),
              const SizedBox(width: 8),
            ],
            Text(label),
          ],
        ),
      ),
    );
  }
}
