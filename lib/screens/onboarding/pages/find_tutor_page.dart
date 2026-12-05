import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../widgets/clouds.dart';
import '../onboarding_page.dart';

class FindTutorPage extends StatelessWidget {
  const FindTutorPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const OnboardingPage(
      eyebrow: 'Welcome to TutorTap',
      title: 'Find a tutor who shows up.',
      body:
          'Pick a time that works, meet online, and keep every session, '
          'assignment and note in one calm place.',
      art: _FindTutorArt(),
    );
  }
}

class _FindTutorArt extends StatefulWidget {
  const _FindTutorArt();

  @override
  State<_FindTutorArt> createState() => _FindTutorArtState();
}

class _FindTutorArtState extends State<_FindTutorArt>
    with TickerProviderStateMixin {
  late final AnimationController _entrance;
  late final AnimationController _float;
  bool? _reduced;

  @override
  void initState() {
    super.initState();
    _entrance = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _float = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool reduced = MediaQuery.of(context).disableAnimations;
    if (reduced == _reduced) return;
    _reduced = reduced;
    if (reduced) {
      _entrance.value = 1;
      _float.stop();
    } else {
      _entrance.forward();
      _float.repeat();
    }
  }

  @override
  void dispose() {
    _entrance.dispose();
    _float.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[AppColors.forestSoft, AppColors.page],
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            const Clouds(height: 300, opacity: .9),
            Center(
              child: AnimatedBuilder(
                animation: Listenable.merge(<Listenable>[_entrance, _float]),
                builder: (BuildContext context, Widget? child) {
                  final double enter = Curves.easeOutCubic.transform(
                    _entrance.value,
                  );
                  final double bob = math.sin(_float.value * math.pi * 2) * 6;
                  return Opacity(
                    opacity: enter.clamp(0.0, 1.0),
                    child: Transform.translate(
                      offset: Offset(0, (1 - enter) * 22 + bob),
                      child: child,
                    ),
                  );
                },
                child: const _TutorPreviewCard(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TutorPreviewCard extends StatelessWidget {
  const _TutorPreviewCard();

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Container(
      width: 244,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: AppColors.borderSoft,
            blurRadius: 28,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.cardAlt,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  'AR',
                  style: text.labelLarge?.copyWith(
                    color: AppColors.forest,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Ana Reyes',
                      style: text.titleMedium?.copyWith(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Algebra Â· â˜… 4.9',
                      style: text.bodySmall?.copyWith(color: AppColors.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: <Widget>[
              Text(
                'â‚±450 / hour',
                style: text.titleMedium?.copyWith(
                  color: AppColors.forest,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.cardAlt,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Text(
                  'Open slot',
                  style: text.labelSmall?.copyWith(color: AppColors.forest),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

