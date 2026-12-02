import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';
import 'app_text_styles.dart';

abstract final class AppTheme {
  static const systemOverlayStyle = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarDividerColor: Colors.transparent,
    systemNavigationBarIconBrightness: Brightness.dark,
    systemNavigationBarContrastEnforced: false,
  );

  static final darkSystemOverlayStyle = systemOverlayStyle.copyWith(
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarIconBrightness: Brightness.light,
  );

  static ThemeData theme() => light();

  static ThemeData dark() {
    final base = light();
    const scheme = ColorScheme.dark(
      primary: Color(0xFF8BBEFF),
      secondary: Color(0xFF8BBEFF),
      surface: Color(0xFF182638),
      onSurface: Color(0xFFE7EEF8),
      onPrimary: Color(0xFF102A4A),
      error: Color(0xFFFF8A8A),
    );
    final text = base.textTheme.apply(
      bodyColor: scheme.onSurface,
      displayColor: scheme.onSurface,
    );
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: Color(0xFF35485E)),
    );
    return base.copyWith(
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: const Color(0xFF0D1724),
      canvasColor: scheme.surface,
      cardColor: scheme.surface,
      dividerColor: const Color(0xFF35485E),
      textTheme: text,
      iconTheme: IconThemeData(color: scheme.primary),
      appBarTheme: base.appBarTheme.copyWith(
        backgroundColor: const Color(0xFF0D1724),
        foregroundColor: scheme.onSurface,
        iconTheme: IconThemeData(color: scheme.onSurface),
        titleTextStyle: base.appBarTheme.titleTextStyle?.copyWith(
          color: scheme.onSurface,
        ),
        systemOverlayStyle: darkSystemOverlayStyle,
      ),
      cardTheme: base.cardTheme.copyWith(
        color: scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Color(0xFF35485E)),
        ),
      ),
      dialogTheme: DialogThemeData(backgroundColor: scheme.surface),
      bottomSheetTheme: BottomSheetThemeData(backgroundColor: scheme.surface),
      drawerTheme: DrawerThemeData(backgroundColor: scheme.surface),
      inputDecorationTheme: base.inputDecorationTheme.copyWith(
        fillColor: scheme.surface,
        hintStyle: TextStyle(color: scheme.onSurface.withValues(alpha: 0.6)),
        labelStyle: TextStyle(color: scheme.primary),
        enabledBorder: border,
        border: border,
        focusedBorder: border.copyWith(
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: scheme.primary,
          side: BorderSide(color: scheme.primary),
        ),
      ),
      bottomNavigationBarTheme: base.bottomNavigationBarTheme.copyWith(
        backgroundColor: scheme.surface,
        selectedItemColor: scheme.primary,
        unselectedItemColor: const Color(0xFFA9BCD3),
      ),
    );
  }

  static ThemeData light() {
    final textTheme = TextTheme(
      displayLarge: const TextStyle(fontSize: AppTextStyles.displaySize),
      displayMedium: const TextStyle(fontSize: AppTextStyles.metricSize),
      displaySmall: const TextStyle(fontSize: AppTextStyles.pageTitleSize),
      headlineLarge: const TextStyle(fontSize: AppTextStyles.metricSize),
      headlineMedium: const TextStyle(fontSize: AppTextStyles.pageTitleSize),
      headlineSmall: AppTextStyles.sectionTitle,
      titleLarge: const TextStyle(fontSize: AppTextStyles.headingSize),
      titleMedium: const TextStyle(fontSize: AppTextStyles.bodyLargeSize),
      titleSmall: const TextStyle(fontSize: AppTextStyles.bodySize),
      bodyLarge: AppTextStyles.body,
      bodyMedium: AppTextStyles.body.copyWith(fontSize: AppTextStyles.bodySize),
      bodySmall: const TextStyle(fontSize: AppTextStyles.captionSize),
      labelLarge: AppTextStyles.button,
      labelMedium: AppTextStyles.label,
      labelSmall: const TextStyle(fontSize: AppTextStyles.captionSize),
    );
    final outline = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppColors.border, width: 1.2),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.linux: FadeUpwardsPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.windows: FadeUpwardsPageTransitionsBuilder(),
          TargetPlatform.fuchsia: FadeUpwardsPageTransitionsBuilder(),
        },
      ),
      fontFamily: AppTextStyles.fontFamily,
      colorScheme: const ColorScheme.light(
        primary: AppColors.primaryBlue,
        secondary: AppColors.primaryBlueLight,
        surface: AppColors.surface,
        error: AppColors.danger,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: AppColors.textPrimary,
      ),
      scaffoldBackgroundColor: AppColors.background,
      canvasColor: AppColors.background,
      cardColor: AppColors.surface,
      dividerColor: AppColors.border,
      textTheme: textTheme,
      appBarTheme: const AppBarTheme(
        systemOverlayStyle: systemOverlayStyle,
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.primaryBlueDark,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: AppColors.primaryBlueDark),
        titleTextStyle: TextStyle(
          color: AppColors.primaryBlueDark,
          fontFamily: AppTextStyles.fontFamily,
          fontSize: AppTextStyles.titleSize,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 3,
        shadowColor: AppColors.primaryBlueDark.withValues(alpha: 0.08),
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.border, width: 1.2),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        floatingLabelBehavior: FloatingLabelBehavior.always,
        fillColor: AppColors.surface,
        hintStyle: AppTextStyles.bodySecondary.copyWith(
          color: AppColors.textMuted,
        ),
        labelStyle: AppTextStyles.label.copyWith(color: AppColors.primaryBlue),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
        enabledBorder: outline,
        border: outline,
        focusedBorder: outline.copyWith(
          borderSide: const BorderSide(color: AppColors.primaryBlue, width: 2),
        ),
        errorBorder: outline.copyWith(
          borderSide: const BorderSide(color: AppColors.danger, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style:
            ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryBlue,
              foregroundColor: Colors.white,
              elevation: 2,
              shadowColor: AppColors.primaryBlue.withValues(alpha: 0.28),
              minimumSize: const Size(44, 48),
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
              textStyle: AppTextStyles.button,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ).copyWith(
              overlayColor: WidgetStatePropertyAll(
                Colors.white.withValues(alpha: 0.12),
              ),
            ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primaryBlue,
          minimumSize: const Size(44, 44),
          textStyle: AppTextStyles.button.copyWith(
            color: AppColors.primaryBlue,
          ),
          side: const BorderSide(color: AppColors.primaryBlue, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: AppColors.surface,
        selectedItemColor: AppColors.primaryBlue,
        unselectedItemColor: AppColors.textSecondary,
        showUnselectedLabels: true,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
        selectedLabelStyle: const TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: AppTextStyles.captionSize,
        ),
        unselectedLabelStyle: const TextStyle(
          fontWeight: FontWeight.w500,
          fontSize: AppTextStyles.captionSize,
        ),
      ),
    );
  }
}
