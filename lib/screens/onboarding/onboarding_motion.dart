import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Durations and curves shared by every onboarding animation.
abstract final class OnboardingMotion {
  static const Duration fast = Duration(milliseconds: 240);
  static const Duration base = Duration(milliseconds: 420);
  static const Duration headline = Duration(milliseconds: 900);
  static const Duration pulse = Duration(milliseconds: 1600);
  static const Duration fanIntro = Duration(milliseconds: 3400);
  static const Duration bookingIntro = Duration(milliseconds: 700);
  static const Duration bookingCycle = Duration(milliseconds: 4200);
  static const Duration listIntro = Duration(milliseconds: 1000);
  static const Duration floatSlow = Duration(milliseconds: 6800);
  static const Duration floatFan = Duration(milliseconds: 3600);
  static const Duration settleAway = Duration(milliseconds: 450);

  static const Curve enter = Curves.easeOutCubic;
  static const double riseDistance = 14;

  /// Eased 0..1 progress of a step that starts at [startMs] and lasts
  /// [durationMs] inside a controller whose full length is [totalMs].
  static double stage(double t, int startMs, int durationMs, int totalMs) {
    final double raw = (t * totalMs - startMs) / durationMs;
    return enter.transform(raw.clamp(0.0, 1.0));
  }
}

/// Shadows and gradients built only from AppColors.
abstract final class OnboardingStyle {
  static final List<BoxShadow> soft = <BoxShadow>[
    BoxShadow(
      color: AppColors.ink.withValues(alpha: 0.06),
      blurRadius: 16,
      offset: const Offset(0, 6),
    ),
  ];

  static final List<BoxShadow> lifted = <BoxShadow>[
    BoxShadow(
      color: AppColors.ink.withValues(alpha: 0.12),
      blurRadius: 28,
      offset: const Offset(0, 12),
    ),
  ];

  static const LinearGradient page = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: <Color>[AppColors.page, AppColors.cardAlt],
  );
}

/// Tells a page's State when it becomes the current page.
///
/// The host wraps every page in TickerMode(enabled: isCurrentPage). This mixin
/// listens to that, so entrances replay each time the page becomes current and
/// nothing plays on pages that are not.
mixin PageActivityMixin<T extends StatefulWidget> on State<T> {
  ValueListenable<TickerModeData>? _tickerMode;
  bool _active = false;
  bool? _reduced;
  Timer? _settleTimer;

  bool get isPageActive => _active;
  bool get reduceMotion => _reduced ?? false;

  @protected
  void onPageActivated();

  /// Called shortly after the page has fully left the screen.
  @protected
  void onPageSettledAway() {}

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool reduced = MediaQuery.disableAnimationsOf(context);
    final bool preferenceChanged = _reduced != null && _reduced != reduced;
    _reduced = reduced;

    final ValueListenable<TickerModeData> mode = TickerMode.getValuesNotifier(
      context,
    );
    if (!identical(mode, _tickerMode)) {
      _tickerMode?.removeListener(_syncActivity);
      _tickerMode = mode;
      mode.addListener(_syncActivity);
    }
    _syncActivity();
    if (preferenceChanged && _active) _scheduleActivation();
  }

  void _syncActivity() {
    final bool active = _tickerMode?.value.enabled ?? false;
    if (active == _active) return;
    _active = active;
    _settleTimer?.cancel();
    if (active) {
      _scheduleActivation();
    } else {
      _settleTimer = Timer(OnboardingMotion.settleAway, () {
        if (mounted && !_active) onPageSettledAway();
      });
    }
  }

  void _scheduleActivation() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _active) onPageActivated();
    });
  }

  @override
  void dispose() {
    _tickerMode?.removeListener(_syncActivity);
    _settleTimer?.cancel();
    super.dispose();
  }
}
