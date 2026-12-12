import 'package:flutter/material.dart';

import 'app_colors.dart';

abstract final class AppTheme {
  static const displayFont = 'Fraunces';
  static const uiFont = 'NunitoSans';

  static ThemeData light() {
    final scheme = ColorScheme.light(
      primary: AppColors.forest,
      onPrimary: AppColors.onForest,
      primaryContainer: AppColors.forestTint,
      onPrimaryContainer: AppColors.forestDeep,
      secondary: AppColors.terra,
      onSecondary: AppColors.onForest,
      secondaryContainer: AppColors.terraTint,
      onSecondaryContainer: AppColors.terraInk,
      surface: AppColors.surface,
      onSurface: AppColors.ink,
      surfaceContainerHighest: AppColors.forestTint,
      onSurfaceVariant: AppColors.muted,
      outline: AppColors.lineStrong,
      outlineVariant: AppColors.line,
      error: AppColors.deadlyBg,
      onError: Colors.white,
      scrim: AppColors.forestDeep,
    );

    final baseText = ThemeData(
      colorScheme: scheme,
      useMaterial3: true,
      fontFamily: uiFont,
      scaffoldBackgroundColor: AppColors.bg,
    ).textTheme;

    final textTheme = baseText
        .apply(
          bodyColor: AppColors.ink,
          displayColor: AppColors.ink,
          fontFamily: uiFont,
        )
        .copyWith(
          displaySmall: TextStyle(
            fontFamily: displayFont,
            fontSize: 34,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
            height: 1.1,
          ),
          displayLarge: TextStyle(
            fontFamily: displayFont,
            fontSize: 40,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
            height: 1.05,
          ),
          headlineMedium: TextStyle(
            fontFamily: displayFont,
            fontSize: 26,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
            height: 1.15,
          ),
          headlineSmall: TextStyle(
            fontFamily: displayFont,
            fontSize: 23,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
            height: 1.2,
          ),
          titleLarge: TextStyle(
            fontFamily: displayFont,
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
          titleMedium: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
          ),
          bodyMedium: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: AppColors.ink,
            height: 1.45,
          ),
          bodySmall: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: AppColors.muted,
            height: 1.4,
          ),
          labelLarge: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
          ),
          labelMedium: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
          labelSmall: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.muted,
          ),
        );

    return ThemeData(
      colorScheme: scheme,
      useMaterial3: true,
      fontFamily: uiFont,
      scaffoldBackgroundColor: AppColors.bg,
      textTheme: textTheme,
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: AppColors.forestTint,
        height: 74,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? AppColors.forest
                : AppColors.muted,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontFamily: uiFont,
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: states.contains(WidgetState.selected)
                ? AppColors.forest
                : AppColors.muted,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.forest,
          foregroundColor: AppColors.onForest,
          textStyle: const TextStyle(
            fontFamily: uiFont,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
          minimumSize: const Size.fromHeight(56),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.forest,
          side: const BorderSide(color: AppColors.lineStrong, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.forest,
          textStyle: const TextStyle(
            fontFamily: uiFont,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: const BorderSide(color: AppColors.line),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        hintStyle: const TextStyle(
          color: AppColors.muted,
          fontWeight: FontWeight.w600,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: AppColors.lineStrong),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: AppColors.lineStrong),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: AppColors.forest, width: 1.5),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surface,
        selectedColor: AppColors.forestTint,
        side: const BorderSide(color: AppColors.forestLine),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        labelStyle: const TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w800,
          color: AppColors.forestDeep,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
      ),
      dividerTheme: const DividerThemeData(color: AppColors.line, thickness: 1),
      switchTheme: SwitchThemeData(
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.forest
              : AppColors.lineStrong,
        ),
        thumbColor: const WidgetStatePropertyAll(AppColors.surface),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.forestDeep,
        contentTextStyle: const TextStyle(
          fontFamily: uiFont,
          color: AppColors.onForest,
          fontWeight: FontWeight.w700,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: AppColors.lineStrong,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.xl),
          ),
        ),
      ),
    );
  }
}
