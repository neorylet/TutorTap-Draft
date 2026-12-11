import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_tokens.dart';
import '../routing/app_routes.dart';
import '../widgets/clouds.dart';
import '../widgets/pill_button.dart';
import 'onboarding/onboarding_motion.dart';
import 'onboarding/pages/booking_page.dart';
import 'onboarding/pages/everything_page.dart';
import 'onboarding/pages/find_tutor_page.dart';
import 'onboarding/pages/verified_page.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();
  final ValueNotifier<double> _position = ValueNotifier<double>(0);
  int _index = 0;

  static const List<Widget> _pages = <Widget>[
    FindTutorPage(),
    VerifiedPage(),
    BookingPage(),
    EverythingPage(),
  ];

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onScroll);
  }

  // Only the cloud painter and the dots listen to this value, so scrolling
  // does not rebuild the screen.
  void _onScroll() {
    final double? page = _controller.hasClients ? _controller.page : null;
    if (page != null) _position.value = page;
  }

  @override
  void dispose() {
    _controller.removeListener(_onScroll);
    _controller.dispose();
    _position.dispose();
    super.dispose();
  }

  void _goToAuth() {
    Navigator.of(context).pushNamed(AppRoutes.auth);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.page,
      body: Stack(
        children: <Widget>[
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(gradient: OnboardingStyle.page),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(child: Clouds(pageListenable: _position)),
          ),
          SafeArea(
            child: Column(
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xl,
                    AppSpacing.sm,
                    AppSpacing.xl,
                    0,
                  ),
                  child: SizedBox(
                    height: 44,
                    child: Row(
                      children: <Widget>[
                        const Spacer(),
                        TextButton(
                          onPressed: _goToAuth,
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.muted,
                            minimumSize: const Size(44, 44),
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                            ),
                            textStyle: Theme.of(context).textTheme.labelMedium
                                ?.copyWith(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.muted,
                                ),
                          ),
                          child: const Text('Skip'),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: PageView(
                    controller: _controller,
                    onPageChanged: (int value) =>
                        setState(() => _index = value),
                    children: <Widget>[
                      for (int i = 0; i < _pages.length; i++)
                        TickerMode(enabled: i == _index, child: _pages[i]),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xl,
                    AppSpacing.sm,
                    AppSpacing.xl,
                    AppSpacing.lg + AppSpacing.xs,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      _OnboardingDots(
                        count: _pages.length,
                        index: _index,
                        position: _position,
                      ),
                      const SizedBox(height: AppSpacing.lg + AppSpacing.xs),
                      PillButton(
                        label: 'Get started',
                        minHeight: 48,
                        onPressed: _goToAuth,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OnboardingDots extends StatelessWidget {
  const _OnboardingDots({
    required this.count,
    required this.index,
    required this.position,
  });

  final int count;
  final int index;
  final ValueListenable<double> position;

  Widget _row(double pos) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List<Widget>.generate(count, (int i) {
        // 1 when this dot is the current page, 0 when a page or more away.
        final double a = (1 - (pos - i).abs()).clamp(0.0, 1.0);
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          width: 6 + 16 * a,
          height: 6,
          decoration: BoxDecoration(
            color: Color.lerp(AppColors.border, AppColors.forest, a),
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool reduced = MediaQuery.disableAnimationsOf(context);
    if (reduced) return _row(index.toDouble());
    return ValueListenableBuilder<double>(
      valueListenable: position,
      builder: (BuildContext context, double pos, Widget? child) => _row(pos),
    );
  }
}
