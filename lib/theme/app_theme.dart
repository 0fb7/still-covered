import 'package:flutter/material.dart';

import '../models/warranty.dart';

/// Light and dark themes. Screens read every colour from the colour scheme.
///
/// Three colours carry a meaning: teal for covered, amber for ending soon
/// and red for expired. See [coverageColor].
class AppTheme {
  AppTheme._();

  static const Color _seedColor = Color(0xFF0E5A60);
  static const Color _amberOnLight = Color(0xFF8A5200);
  static const Color _amberOnDark = Color(0xFFF5BC63);

  static ThemeData get light => _buildTheme(
    ColorScheme.fromSeed(
      seedColor: _seedColor,
      dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
    ).copyWith(
      tertiary: _amberOnLight,
      surface: const Color(0xFFF4F7F6),
      surfaceContainerLowest: Colors.white,
    ),
  );

  static ThemeData get dark => _buildTheme(
    ColorScheme.fromSeed(
      seedColor: _seedColor,
      brightness: Brightness.dark,
    ).copyWith(tertiary: _amberOnDark),
  );

  static Color coverageColor(CoverageStatus status, ColorScheme colorScheme) {
    return switch (status) {
      CoverageStatus.active => colorScheme.primary,
      CoverageStatus.endingSoon => colorScheme.tertiary,
      CoverageStatus.expired => colorScheme.error,
    };
  }

  static ThemeData _buildTheme(ColorScheme colorScheme) {
    final baseTheme = ThemeData(
      colorScheme: colorScheme,
      fontFamily: 'Poppins',
    );
    final textTheme = baseTheme.textTheme;
    final cardColor = colorScheme.brightness == Brightness.light
        ? colorScheme.surfaceContainerLowest
        : colorScheme.surfaceContainer;
    final controlShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(10),
    );
    final buttonTextStyle = textTheme.labelLarge?.copyWith(
      fontWeight: FontWeight.w600,
    );

    return baseTheme.copyWith(
      scaffoldBackgroundColor: colorScheme.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w600,
          color: colorScheme.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardColor,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cardColor,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        errorMaxLines: 2,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 50),
          shape: controlShape,
          textStyle: buttonTextStyle,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 50),
          shape: controlShape,
          textStyle: buttonTextStyle,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
        extendedTextStyle: buttonTextStyle,
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
