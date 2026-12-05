import 'package:flutter/material.dart';

class OnboardingPage extends StatelessWidget {
  const OnboardingPage({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.body,
    required this.art,
  });

  final String eyebrow;
  final String title;
  final String body;
  final Widget art;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(child: art),
          const SizedBox(height: 24),
          Text(eyebrow, style: text.labelMedium),
          const SizedBox(height: 8),
          Text(title, style: text.headlineLarge),
          const SizedBox(height: 10),
          Text(body, style: text.bodyLarge),
        ],
      ),
    );
  }
}
