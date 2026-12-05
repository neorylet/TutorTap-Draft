import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../onboarding_page.dart';

class EverythingPage extends StatelessWidget {
  const EverythingPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const OnboardingPage(
      eyebrow: 'Your workspace',
      title: 'Everything in one place.',
      body:
          'Assignments, quizzes and flashcards attach to the sessions you '
          'book, so nothing gets lost between lessons.',
      art: _EverythingArt(),
    );
  }
}

class _EverythingArt extends StatefulWidget {
  const _EverythingArt();

  @override
  State<_EverythingArt> createState() => _EverythingArtState();
}

class _EverythingArtState extends State<_EverythingArt>
    with TickerProviderStateMixin {
  late final AnimationController _entrance;
  late final AnimationController _float;
  bool? _reduced;

  static const List<_MiniCardSpec> _cards = <_MiniCardSpec>[
    _MiniCardSpec(
      icon: Icons.assignment_outlined,
      title: 'Assignments',
      meta: '2 due this week',
      tint: AppColors.cardAlt,
    ),
    _MiniCardSpec(
      icon: Icons.quiz_outlined,
      title: 'Quizzes',
      meta: '3 ready to take',
      tint: AppColors.forestSoft,
    ),
    _MiniCardSpec(
      icon: Icons.style_outlined,
      title: 'Flashcards',
      meta: '12 cards to review',
      tint: AppColors.ochreSoft,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _entrance = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _float = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4600),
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
      _entrance
        ..reset()
        ..forward();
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
    return AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[_entrance, _float]),
      builder: (BuildContext context, Widget? child) {
        return Stack(
          children: <Widget>[
            for (int i = 0; i < _cards.length; i++)
              Positioned(
                left: 0,
                right: 0,
                top: 44.0 + i * 76,
                child: Center(child: _card(i)),
              ),
          ],
        );
      },
    );
  }

  Widget _card(int index) {
    final double start = 0.15 + index * 0.12;
    final double enter = ((_entrance.value - start) / 0.55).clamp(0.0, 1.0);
    final double eased = Curves.easeOutCubic.transform(enter);
    final double bob =
        math.sin((_float.value + index * 0.18) * math.pi * 2) * 4;

    return Opacity(
      opacity: eased,
      child: Transform.translate(
        offset: Offset((1 - eased) * 28, (1 - eased) * 26 + bob),
        child: Transform.rotate(
          angle: -0.02 + index * 0.02,
          child: _MiniCard(spec: _cards[index]),
        ),
      ),
    );
  }
}

class _MiniCard extends StatelessWidget {
  const _MiniCard({required this.spec});

  final _MiniCardSpec spec;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Container(
      width: 286,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: AppColors.borderSoft,
            blurRadius: 20,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: spec.tint,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Icon(spec.icon, size: 20, color: AppColors.forest),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  spec.title,
                  style: text.titleMedium?.copyWith(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  spec.meta,
                  style: text.bodySmall?.copyWith(color: AppColors.muted),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.chevron_right_rounded,
            size: 18,
            color: AppColors.muted,
          ),
        ],
      ),
    );
  }
}

class _MiniCardSpec {
  const _MiniCardSpec({
    required this.icon,
    required this.title,
    required this.meta,
    required this.tint,
  });

  final IconData icon;
  final String title;
  final String meta;
  final Color tint;
}

