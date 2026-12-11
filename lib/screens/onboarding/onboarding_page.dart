import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import 'onboarding_motion.dart';

/// Shared layout for every onboarding page: eyebrow, headline, body and an
/// [art] area that fills the remaining space.
///
/// The headline and body rise in once per visit, in step with the page's art.
/// With reduced motion they simply appear.
class OnboardingPage extends StatefulWidget {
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
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage>
    with TickerProviderStateMixin, PageActivityMixin<OnboardingPage> {
  late final AnimationController _intro;

  @override
  void initState() {
    super.initState();
    _intro = AnimationController(
      vsync: this,
      duration: OnboardingMotion.headline,
    );
  }

  @override
  void onPageActivated() {
    if (reduceMotion) {
      _intro.value = 1;
    } else {
      _intro
        ..reset()
        ..forward();
    }
  }

  @override
  void dispose() {
    _intro.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final TextAlign align = widget.centerText
        ? TextAlign.center
        : TextAlign.start;

    return AnimatedBuilder(
      animation: _intro,
      builder: (BuildContext context, Widget? child) {
        final double t = _intro.value;
        final double eyebrowT = OnboardingMotion.stage(t, 0, 240, 900);
        final double titleT = OnboardingMotion.stage(t, 120, 420, 900);
        final double bodyT = OnboardingMotion.stage(t, 260, 420, 900);

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
          child: Column(
            crossAxisAlignment: widget.centerText
                ? CrossAxisAlignment.center
                : CrossAxisAlignment.start,
            children: <Widget>[
              const SizedBox(height: AppSpacing.lg),
              _rise(
                eyebrowT,
                Text(
                  widget.eyebrow.toUpperCase(),
                  textAlign: align,
                  style: text.labelSmall?.copyWith(
                    color: AppColors.forest,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              _rise(
                titleT,
                Text(
                  widget.title,
                  textAlign: align,
                  style: text.displayLarge?.copyWith(
                    color: AppColors.ink,
                    fontSize: 32,
                    height: 1.1,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              _rise(
                bodyT,
                Text(
                  widget.body,
                  textAlign: align,
                  style: text.bodyLarge?.copyWith(
                    color: AppColors.muted,
                    height: 1.5,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Expanded(child: widget.art),
              const SizedBox(height: AppSpacing.lg),
            ],
          ),
        );
      },
    );
  }

  Widget _rise(double t, Widget child) {
    return Opacity(
      opacity: t,
      child: Transform.translate(
        offset: Offset(0, (1 - t) * OnboardingMotion.riseDistance),
        child: child,
      ),
    );
  }
}
