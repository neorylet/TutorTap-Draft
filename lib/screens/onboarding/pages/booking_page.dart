import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../onboarding_motion.dart';
import '../onboarding_page.dart';

class BookingPage extends StatelessWidget {
  const BookingPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const OnboardingPage(
      eyebrow: 'Booking',
      title: 'Book in seconds.',
      body: 'Choose a slot, confirm, and it is yours. No calls, no back-and-forth.',
      art: _BookingArt(),
    );
  }
}

class _BookingArt extends StatefulWidget {
  const _BookingArt();

  @override
  State<_BookingArt> createState() => _BookingArtState();
}

class _BookingArtState extends State<_BookingArt>
    with SingleTickerProviderStateMixin, PageActivityMixin<_BookingArt> {
  late final AnimationController _cycle;

  static const List<String> _days = <String>['Mon 24', 'Tue 25', 'Wed 26'];
  static const List<String> _slots = <String>[
    '9:00 AM',
    '11:00 AM',
    '2:00 PM',
    '4:00 PM',
    '6:00 PM',
    '7:30 PM',
  ];

  @override
  void initState() {
    super.initState();
    _cycle = AnimationController(
      vsync: this,
      duration: OnboardingMotion.bookingCycle,
    );
  }

  @override
  void onPageActivated() {
    if (reduceMotion) {
      _cycle.stop();
      _cycle.value = .99;
    } else {
      _cycle
        ..reset()
        ..forward();
    }
  }

  @override
  void onPageSettledAway() {
    if (!reduceMotion) _cycle.stop();
  }

  @override
  void dispose() {
    _cycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return AnimatedBuilder(
      animation: _cycle,
      builder: (BuildContext context, Widget? child) {
        final double t = _cycle.value;
        final int totalMs = OnboardingMotion.bookingCycle.inMilliseconds;
        final double cycleT =
            ((t * totalMs - OnboardingMotion.bookingIntro.inMilliseconds) /
                    (totalMs - OnboardingMotion.bookingIntro.inMilliseconds))
                .clamp(0.0, 1.0);

        final int step = (cycleT * 3).floor().clamp(0, 2);
        final double local = ((cycleT * 3) % 1).clamp(0.0, 1.0);
        final bool booked = step == 2;

        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            // Days rise in one after another.
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                for (int i = 0; i < _days.length; i++)
                  _rise(
                    OnboardingMotion.stage(t, 80 + i * 120, 360, totalMs),
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm,
                      ),
                      decoration: BoxDecoration(
                        color: i == 2 ? AppColors.forestSoft : AppColors.card,
                        border: Border.all(color: AppColors.border),
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                      child: Text(
                        _days[i],
                        style: text.labelMedium?.copyWith(
                          color: i == 2 ? AppColors.forest : AppColors.muted,
                          fontWeight: i == 2
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            // Slots cascade in, then the booking cycle takes over.
            Wrap(
              alignment: WrapAlignment.center,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: <Widget>[
                for (int i = 0; i < _slots.length; i++)
                  _rise(
                    OnboardingMotion.stage(t, 260 + i * 70, 360, totalMs),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOut,
                      width: 96,
                      height: 40,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: i <= step ? AppColors.forest : AppColors.card,
                        border: Border.all(
                          color: i <= step
                              ? AppColors.forest
                              : AppColors.border,
                        ),
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                      child: Text(
                        _slots[i],
                        style: text.labelMedium?.copyWith(
                          color: i <= step ? AppColors.onForest : AppColors.ink,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            SizedBox(
              height: 32,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 180),
                opacity: booked ? 1 : 0,
                child: Transform.scale(
                  scale: booked ? Curves.elasticOut.transform(local) : 0.0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.ochreSoft,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const Icon(
                          Icons.check_rounded,
                          size: 14,
                          color: AppColors.ochre,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Booked · ${_slots[step]}',
                          style: text.labelMedium?.copyWith(
                            color: AppColors.ochre,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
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
