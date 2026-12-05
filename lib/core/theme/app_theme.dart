import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

class AppTheme {
  const AppTheme._();

  static ThemeData get light {
    final TextStyle bodyType = GoogleFonts.dmSans();
    final TextStyle displayType = GoogleFonts.fraunces();

    final ColorScheme scheme = ColorScheme.fromSeed(
      seedColor: AppColors.forest,
      brightness: Brightness.light,
    ).copyWith(
      primary: AppColors.forest,
      onPrimary: AppColors.onForest,
      primaryContainer: AppColors.forestSoft,
      onPrimaryContainer: AppColors.forest,
      secondary: AppColors.ochre,
      onSecondary: AppColors.onForest,
      surface: AppColors.card,
      onSurface: AppColors.ink,
      surfaceContainerHighest: AppColors.cardAlt,
      outline: AppColors.border,
      error: AppColors.danger,
      onError: AppColors.onForest,
    );

    final TextTheme textTheme = TextTheme(
      displayLarge: displayType.copyWith(
        fontSize: 32,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.5,
        color: AppColors.ink,
      ),
      headlineLarge: bodyType.copyWith(
        fontSize: 26,
        fontWeight: FontWeight.w600,
        color: AppColors.ink,
      ),
      headlineMedium: bodyType.copyWith(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: AppColors.ink,
      ),
      headlineSmall: bodyType.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: AppColors.ink,
      ),
      titleLarge: bodyType.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: AppColors.ink,
      ),
      titleMedium: bodyType.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: AppColors.ink,
      ),
      bodyLarge: bodyType.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.45,
        color: AppColors.ink,
      ),
      bodyMedium: bodyType.copyWith(
        fontSize: 13,
        fontWeight: FontWeight.w400,
        height: 1.45,
        color: AppColors.ink,
      ),
      bodySmall: bodyType.copyWith(
        fontSize: 11,
        fontWeight: FontWeight.w400,
        height: 1.4,
        color: AppColors.muted,
      ),
      labelLarge: bodyType.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: AppColors.forest,
      ),
      labelMedium: bodyType.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: AppColors.forest,
      ),
      labelSmall: bodyType.copyWith(
        fontSize: 11,
        fontWeight: FontWeight.w400,
        color: AppColors.muted,
      ),
    );

    final BorderSide hairline = const BorderSide(color: AppColors.border);

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.page,
      textTheme: textTheme,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.transparent,
        foregroundColor: AppColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: AppColors.transparent,
          statusBarIconBrightness: Brightness.dark,
          statusBarBrightness: Brightness.light,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.forest,
          foregroundColor: AppColors.onForest,
          minimumSize: const Size(0, 46),
          shape: const StadiumBorder(),
          elevation: 0,
          textStyle: bodyType.copyWith(fontSize: 14, fontWeight: FontWeight.w600),
          padding: const EdgeInsets.symmetric(horizontal: 20),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.forest,
          foregroundColor: AppColors.onForest,
          minimumSize: const Size.fromHeight(46),
          shape: const StadiumBorder(),
          textStyle: bodyType.copyWith(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.forest,
          side: const BorderSide(color: AppColors.border),
          minimumSize: const Size.fromHeight(46),
          shape: const StadiumBorder(),
          textStyle: bodyType.copyWith(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.forest,
          textStyle: bodyType.copyWith(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.card,
        selectedColor: AppColors.forest,
        side: hairline,
        shape: const StadiumBorder(),
        labelStyle: bodyType.copyWith(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppColors.ink,
        ),
        secondaryLabelStyle: bodyType.copyWith(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppColors.onForest,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.card,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: hairline,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: hairline,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: AppColors.forest, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: AppColors.danger),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: AppColors.danger, width: 1.5),
        ),
        hintStyle: bodyType.copyWith(
          fontSize: 14,
          fontWeight: FontWeight.w400,
          color: AppColors.faint,
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.card,
        surfaceTintColor: AppColors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.card,
        surfaceTintColor: AppColors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        titleTextStyle: bodyType.copyWith(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: AppColors.ink,
        ),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: AppColors.card,
        headerBackgroundColor: AppColors.forest,
        headerForegroundColor: AppColors.onForest,
        dayForegroundColor: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
          if (states.contains(WidgetState.selected)) return AppColors.onForest;
          return AppColors.ink;
        }),
        todayForegroundColor: WidgetStateProperty.all(AppColors.forest),
      ),
      timePickerTheme: const TimePickerThemeData(
        backgroundColor: AppColors.card,
        dialHandColor: AppColors.forest,
        dialBackgroundColor: AppColors.cardAlt,
        hourMinuteColor: AppColors.forestSoft,
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.border,
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.ink,
        contentTextStyle: bodyType.copyWith(
          fontSize: 13,
          fontWeight: FontWeight.w400,
          color: AppColors.card,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.forest,
        refreshBackgroundColor: AppColors.card,
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: AppColors.card,
        selectedItemColor: AppColors.forest,
        unselectedItemColor: AppColors.muted,
        selectedLabelStyle: bodyType.copyWith(fontSize: 10, fontWeight: FontWeight.w600),
        unselectedLabelStyle: bodyType.copyWith(fontSize: 10, fontWeight: FontWeight.w400),
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
    );
  }
}
