import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../onboarding_motion.dart';
import '../onboarding_page.dart';

class VerifiedPage extends StatelessWidget {
  const VerifiedPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const OnboardingPage(
      eyebrow: 'Trust',
      title: 'Verified tutors only.',
      body:
          'Every tutor is reviewed before their profile goes live, so you always know who you are meeting.',
      centerText: true,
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
    with TickerProviderStateMixin, PageActivityMixin<_VerifiedArt> {
  late final AnimationController _draw;
  late final AnimationController _pulse;

  static const List<_CheckSpec> _checks = <_CheckSpec>[
    _CheckSpec('Identity reviewed', 'Checked before a profile goes live'),
    _CheckSpec('Subjects verified', 'Tutors teach what they know'),
    _CheckSpec('Reviews from real students', 'Feedback you can trust'),
  ];

  @override
  void initState() {
    super.initState();
    _draw = AnimationController(
      vsync: this,
      duration: OnboardingMotion.base,
    );
    _pulse = AnimationController(
      vsync: this,
      duration: OnboardingMotion.pulse,
    );
  }

  @override
  void onPageActivated() {
    if (reduceMotion) {
      _draw.value = 1;
      _pulse.stop();
    } else {
      _draw
        ..reset()
        ..forward();
      _pulse.repeat();
    }
  }

  @override
  void onPageSettledAway() {
    if (!reduceMotion) _pulse.stop();
  }

  @override
  void dispose() {
    _draw.dispose();
    _pulse.dispose();
    super.dispose();
  }

  double _rowEnter(int index) {
    final double start = 0.45 + index * 0.14;
    return ((_draw.value - start) / 0.30).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[_draw, _pulse]),
      builder: (BuildContext context, Widget? child) {
        // Full width so the shield and checklist center on the page rather
        // than shrink-wrapping to the shield and hugging the left edge.
        return SizedBox(
          width: double.infinity,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              SizedBox(
                width: 150,
                height: 150,
                child: CustomPaint(
                  painter: _ShieldPainter(
                    progress: Curves.easeOutCubic.transform(
                      _draw.value.clamp(0.0, 0.45) / 0.45,
                    ),
                    pulse: Curves.easeInOut.transform(_pulse.value),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              // The checklist centers as one group; rows stay left-aligned
              // within the group.
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  for (int i = 0; i < _checks.length; i++)
                    Opacity(
                      opacity: _rowEnter(i),
                      child: Transform.translate(
                        offset: Offset((1 - _rowEnter(i)) * 18, 0),
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Transform.scale(
                                scale:
                                    0.5 +
                                    Curves.elasticOut.transform(_rowEnter(i)) *
                                        0.5,
                                child: Container(
                                  width: 24,
                                  height: 24,
                                  decoration: BoxDecoration(
                                    color: AppColors.forestSoft,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: const Icon(
                                    Icons.check_rounded,
                                    size: 14,
                                    color: AppColors.forest,
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Flexible(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    Text(
                                      _checks[i].title,
                                      style: text.bodyMedium?.copyWith(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.ink,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      _checks[i].subtitle,
                                      style: text.bodySmall?.copyWith(
                                        fontSize: 11,
                                        color: AppColors.muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _CheckSpec {
  const _CheckSpec(this.title, this.subtitle);
  final String title;
  final String subtitle;
}

class _ShieldPainter extends CustomPainter {
  _ShieldPainter({required this.progress, required this.pulse});

  final double progress;
  final double pulse;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    final Path shield = Path()
      ..moveTo(w * .50, h * .06)
      ..cubicTo(w * .78, h * .14, w * .88, h * .20, w * .88, h * .44)
      ..cubicTo(w * .88, h * .70, w * .68, h * .88, w * .50, h * .96)
      ..cubicTo(w * .32, h * .88, w * .12, h * .70, w * .12, h * .44)
      ..cubicTo(w * .12, h * .20, w * .22, h * .14, w * .50, h * .06)
      ..close();

    // Soft expanding ring behind the shield after the check has drawn.
    final double ring = Curves.easeOut.transform(pulse);
    canvas.drawCircle(
      Offset(w / 2, h * .52),
      (w * .42) + ring * w * .16,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = AppColors.forest.withValues(alpha: (1 - ring) * 0.25),
    );

    // Warm glow behind the shield, strongest just after the check lands.
    final double glow = (1 - (progress - 0.85).abs() / 0.15).clamp(0.0, 1.0);
    canvas.drawCircle(
      Offset(w / 2, h * .52),
      w * .46,
      Paint()
        ..color = AppColors.ochre.withValues(alpha: glow * 0.16)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
    );

    canvas.drawPath(shield, Paint()..color = AppColors.card);
    canvas.drawPath(
      shield,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = AppColors.border,
    );

    final Path check = Path()
      ..moveTo(w * .33, h * .52)
      ..lineTo(w * .46, h * .65)
      ..lineTo(w * .70, h * .37);

    final PathMetric metric = check.computeMetrics().first;
    final Path drawn = metric.extractPath(
      0,
      metric.length * progress.clamp(0.0, 1.0),
    );
    canvas.drawPath(
      drawn,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = AppColors.forest,
    );
  }

  @override
  bool shouldRepaint(_ShieldPainter oldDelegate) => true;
}
