import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../onboarding_page.dart';

class VerifiedPage extends StatelessWidget {
  const VerifiedPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const OnboardingPage(
      eyebrow: 'Trust',
      title: 'Verified tutors only.',
      body:
          'Every tutor is reviewed before their profile goes live, so you '
          'always know who you are meeting.',
      art: _VerifiedArt(),
    );
  }
}

class _VerifiedArt extends StatefulWidget {
  const _VerifiedArt();

  @override
  State<_VerifiedArt> createState() => _VerifiedArtState();
}

class _VerifiedArtState extends State<_VerifiedArt>
    with SingleTickerProviderStateMixin {
  late final AnimationController _draw;
  bool? _reduced;

  static const List<String> _checks = <String>[
    'Identity reviewed',
    'Subjects verified',
    'Reviews from real students',
  ];

  @override
  void initState() {
    super.initState();
    _draw = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool reduced = MediaQuery.of(context).disableAnimations;
    if (reduced == _reduced) return;
    _reduced = reduced;
    if (reduced) {
      _draw.value = 1;
    } else {
      _draw
        ..reset()
        ..forward();
    }
  }

  @override
  void dispose() {
    _draw.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return AnimatedBuilder(
      animation: _draw,
      builder: (BuildContext context, Widget? child) {
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            SizedBox(
              width: 132,
              height: 148,
              child: CustomPaint(
                painter: _ShieldPainter(
                  progress: Curves.easeOutCubic.transform(
                    _draw.value.clamp(0.0, 1.0),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            for (int i = 0; i < _checks.length; i++)
              Opacity(
                opacity: _step(i),
                child: Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const Icon(
                        Icons.check_circle_rounded,
                        size: 16,
                        color: AppColors.emerald,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        _checks[i],
                        style: text.bodyMedium?.copyWith(color: AppColors.ink),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  double _step(int index) {
    final double start = 0.45 + index * 0.15;
    final double end = start + 0.30;
    return ((_draw.value - start) / (end - start)).clamp(0.0, 1.0);
  }
}

class _ShieldPainter extends CustomPainter {
  _ShieldPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    final Path shield = Path()
      ..moveTo(w * .50, h * .04)
      ..cubicTo(w * .78, h * .12, w * .88, h * .18, w * .88, h * .42)
      ..cubicTo(w * .88, h * .68, w * .68, h * .86, w * .50, h * .96)
      ..cubicTo(w * .32, h * .86, w * .12, h * .68, w * .12, h * .42)
      ..cubicTo(w * .12, h * .18, w * .22, h * .12, w * .50, h * .04)
      ..close();

    canvas.drawPath(shield, Paint()..color = AppColors.white);
    canvas.drawPath(
      shield,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = AppColors.border,
    );

    final Path check = Path()
      ..moveTo(w * .33, h * .50)
      ..lineTo(w * .46, h * .63)
      ..lineTo(w * .70, h * .35);

    final PathMetric metric = check.computeMetrics().first;
    final Path drawn = metric.extractPath(0, metric.length * progress);
    canvas.drawPath(
      drawn,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = AppColors.emerald,
    );
  }

  @override
  bool shouldRepaint(_ShieldPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
