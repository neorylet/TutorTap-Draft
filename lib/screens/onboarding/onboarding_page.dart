import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

class OnboardingPage extends StatelessWidget {
  const OnboardingPage({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.body,
    required this.art,
    this.centerText = false,
  });

  final String eyebrow;
  final String title;
  final String body;
  final Widget art;
  final bool centerText;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final TextAlign align = centerText ? TextAlign.center : TextAlign.left;
    final CrossAxisAlignment cross =
        centerText ? CrossAxisAlignment.center : CrossAxisAlignment.start;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
      child: Column(
        crossAxisAlignment: cross,
        children: <Widget>[
          Expanded(child: art),
          const SizedBox(height: 24),
          Text(
            eyebrow.toUpperCase(),
            style: text.labelSmall?.copyWith(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: AppColors.muted,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            textAlign: align,
            style: text.headlineLarge?.copyWith(
              fontSize: 26,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            body,
            textAlign: align,
            style: text.bodyMedium?.copyWith(
              fontSize: 13,
              height: 1.5,
              color: AppColors.inkSoft,
            ),
          ),
        ],
      ),
    );
  }
}

