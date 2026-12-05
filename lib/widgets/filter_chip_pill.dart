import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

class FilterChipPill extends StatelessWidget {
  const FilterChipPill({
    super.key,
    required this.label,
    required this.selected,
    this.onTap,
    this.icon,
    this.tint,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;
  final SubjectTint? tint;

  @override
  Widget build(BuildContext context) {
    final SubjectTint colors = tint ??
        const SubjectTint(bg: AppColors.card, fg: AppColors.inkSoft);
    final Color background = selected ? AppColors.forest : colors.bg;
    final Color foreground = selected ? AppColors.onForest : colors.fg;
    final Color border = selected ? AppColors.forest : AppColors.border;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11),
        constraints: const BoxConstraints(minHeight: 34),
        decoration: BoxDecoration(
          color: background,
          border: Border.all(color: border),
          borderRadius: BorderRadius.circular(99),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (icon != null) ...<Widget>[
              Icon(icon, size: 13, color: foreground),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: foreground,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
