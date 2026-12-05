import 'package:flutter/material.dart';

class SubjectTint {
  const SubjectTint({required this.bg, required this.fg});

  final Color bg;
  final Color fg;
}

abstract final class AppColors {
  // Surfaces
  static const Color page = Color(0xFFEFEADB);
  static const Color card = Color(0xFFFFFDF8);
  static const Color cardAlt = Color(0xFFF5F1E4);
  static const Color border = Color(0xFFE4DDC9);
  static const Color borderSoft = Color(0xFFE9E3D1);

  // Ink
  static const Color ink = Color(0xFF1B2118);
  static const Color inkSoft = Color(0xFF4A5244);
  static const Color muted = Color(0xFF6B7263);
  static const Color faint = Color(0xFF8A9184);

  // Brand
  static const Color forest = Color(0xFF24553A);
  static const Color onForest = Color(0xFFFFFDF8);
  static const Color forestSoft = Color(0xFFE6EFE9);

  // Second accent
  static const Color ochre = Color(0xFF8A5A14);
  static const Color ochreSoft = Color(0xFFF7EDD9);

  // Feedback
  static const Color danger = Color(0xFF9B3B2A);
  static const Color dangerSoft = Color(0xFFFBE7E3);
  static const Color success = forest;
  static const Color successSoft = forestSoft;
  static const Color warning = ochre;
  static const Color warningSoft = ochreSoft;

  static const Color transparent = Colors.transparent;

  static const SubjectTint _neutralTint = SubjectTint(bg: cardAlt, fg: inkSoft);

  static SubjectTint subjectTint(String subject) {
    final String value = subject.toLowerCase();
    if (value.contains('math')) {
      return const SubjectTint(bg: Color(0xFFE9EEF6), fg: Color(0xFF2E4C73));
    }
    if (value.contains('science')) {
      return const SubjectTint(bg: Color(0xFFE6EFE9), fg: Color(0xFF1F5F49));
    }
    if (value.contains('english')) {
      return const SubjectTint(bg: Color(0xFFF7EAE4), fg: Color(0xFF8C4526));
    }
    if (value.contains('coding') ||
        value.contains('programming') ||
        value.contains('computer')) {
      return const SubjectTint(bg: Color(0xFFEEE7F3), fg: Color(0xFF4E3768));
    }
    if (value.contains('exam') ||
        value.contains('review') ||
        value.contains('test')) {
      return const SubjectTint(bg: Color(0xFFF7EDD9), fg: Color(0xFF8A5A14));
    }
    return _neutralTint;
  }

  // TODO(commit 7): delete aliases
  @Deprecated('Use AppColors.page')
  static const Color paper = page;
  @Deprecated('Use AppColors.card')
  static const Color white = card;
  @Deprecated('Use AppColors.forest')
  static const Color emerald = forest;
  @Deprecated('Use AppColors.onForest')
  static const Color onAccent = onForest;
  @Deprecated('Use AppColors.ochre')
  static const Color amber = ochre;
  @Deprecated('Use AppColors.danger')
  static const Color brick = danger;
  @Deprecated('Use AppColors.forestSoft')
  static const Color sage = forestSoft;
  @Deprecated('Use AppColors.cardAlt')
  static const Color mint = cardAlt;
  @Deprecated('Use AppColors.ochreSoft')
  static const Color pistachio = ochreSoft;
  @Deprecated('Use AppColors.warningSoft')
  static const Color amberBg = ochreSoft;
  @Deprecated('Use AppColors.dangerSoft')
  static const Color brickBg = dangerSoft;
}
