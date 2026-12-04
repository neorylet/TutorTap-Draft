import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../onboarding_page.dart';

class BookingPage extends StatelessWidget {
  const BookingPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const OnboardingPage(
      eyebrow: 'Booking',
      title: 'Book in seconds.',
      body:
          'Choose a slot, confirm, and it is yours. No calls, no '
          'back-and-forth.',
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
    with SingleTickerProviderStateMixin {
  late final AnimationController _cycle;
  bool? _reduced;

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
      duration: const Duration(milliseconds: 3600),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool reduced = MediaQuery.of(context).disableAnimations;
    if (reduced == _reduced) return;
    _reduced = reduced;
    if (reduced) {
      _cycle.stop();
      _cycle.value = .99;
    } else {
      _cycle.repeat();
    }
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
        final int step = (_cycle.value * 3).floor().clamp(0, 2);
        final double local = ((_cycle.value * 3) % 1).clamp(0.0, 1.0);
        final bool booked = step == 2;

        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                for (int i = 0; i < _days.length; i++)
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                    decoration: BoxDecoration(
                      color: i == 2 ? AppColors.sage : AppColors.white,
                      border: Border.all(color: AppColors.border),
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: Text(
                      _days[i],
                      style: text.labelMedium?.copyWith(
                        color: i == 2 ? AppColors.forest : AppColors.muted,
                        fontWeight: i == 2 ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: <Widget>[
                for (int i = 0; i < _slots.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOut,
                    width: 96,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: i <= step ? AppColors.emerald : AppColors.white,
                      border: Border.all(
                        color: i <= step ? AppColors.emerald : AppColors.border,
                      ),
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: Text(
                      _slots[i],
                      style: text.labelMedium?.copyWith(
                        color: i <= step ? AppColors.white : AppColors.ink,
                        fontWeight: FontWeight.w600,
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
                      color: AppColors.pistachio,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const Icon(
                          Icons.check_rounded,
                          size: 14,
                          color: AppColors.forest,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Booked · ${_slots[step]}',
                          style: text.labelMedium?.copyWith(
                            color: AppColors.forest,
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
}
