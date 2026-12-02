import 'package:flutter/material.dart';

abstract final class AppColors {
  static AdaptiveAppColors of(BuildContext context) =>
      AdaptiveAppColors(context);
  // Fondo principal de todos los módulos: Blanco puro (#FFFFFF)
  static const background = Color(0xFFFFFFFF);
  static const backgroundLight = Color(0xFFFFFFFF);
  static const backgroundDark = Color(0xFFF8FAFC);
  static const institutionalYellow = Color(0xFFFECA34);

  // Azul institucional exacto (#1A559A / rgb(26, 85, 154) / hsl(212,71%,35%))
  static const primaryBlue = Color(0xFF1A559A);
  static const primaryBlueDark = Color(0xFF0F3B6E);
  static const primaryBlueLight = Color(0xFF2C74C5);

  // Superficies y tarjetas (blanco puro y suaves)
  static const surface = Color(0xFFFFFFFF);
  static const surfaceSecondary = Color(0xFFF8FAFC);
  static const surfaceDark = Color(0xFF102A4A);
  static const surfaceStrong = Color(0xFFFFFFFF);

  // Bordes sutiles y limpios
  static const border = Color(0xFFE2EAF4);
  static const borderDark = Color(0xFFA0B5CC);
  static const borderYellow = Color(0xFFE5B018);
  static const borderBlue = Color(0xFF1A559A);

  // Textos y tipografía (con azul institucional #1A559A y tonalidades de alto contraste)
  static const textPrimary = Color(0xFF102A4A);
  static const textBrand = Color(0xFF1A559A);
  static const textSecondary = Color(0xFF385E8A);
  static const textMuted = Color(0xFF6787A9);
  static const textOnBlue = Color(0xFFFFFFFF);
  static const textOnYellow = Color(0xFF1A559A);

  // Colores semánticos y de estado
  static const amber = Color(0xFFD98200);
  static const amberLight = Color(0xFFFECA34);
  static const success = Color(0xFF16A34A);
  static const successLight = Color(0xFFDCFCE7);
  static const info = Color(0xFF1A559A);
  static const infoLight = Color(0xFFE0EDFA);
  static const danger = Color(0xFFDC2626);
  static const dangerLight = Color(0xFFFEE2E2);

  // Degradados y difuminaciones elegantes (Formal & Amigable)
  static const LinearGradient bgGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFFFFFFF), Color(0xFFFFFFFF)],
  );

  static const LinearGradient blueGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF1A559A), Color(0xFF12437D), Color(0xFF0F3B6E)],
  );

  static const LinearGradient blueAccentGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF2C74C5), Color(0xFF1A559A)],
  );

  static const LinearGradient yellowAccentGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFDF74), Color(0xFFFECA34), Color(0xFFE5B018)],
  );

  static const LinearGradient whiteCardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFFFFF), Color(0xFFF9FBFE)],
  );

  // Degradados para estados
  static const LinearGradient successGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF22C55E), Color(0xFF16A34A)],
  );

  static const LinearGradient transitGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF2C74C5), Color(0xFF1A559A)],
  );

  static const LinearGradient amberGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFF59E0B), Color(0xFFD98200)],
  );

  static const LinearGradient dangerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFEF4444), Color(0xFFDC2626)],
  );

  // Sombras difusas y elegantes
  static List<BoxShadow> softShadow({
    Color? color,
    double blur = 14,
    double offsetY = 4,
    double alpha = 0.08,
  }) => [
    BoxShadow(
      color: (color ?? primaryBlueDark).withValues(alpha: alpha),
      blurRadius: blur,
      offset: Offset(0, offsetY),
    ),
  ];

  static List<BoxShadow> glowShadow(
    Color color, {
    double blur = 16,
    double spread = 0,
    double alpha = 0.28,
  }) => [
    BoxShadow(
      color: color.withValues(alpha: alpha),
      blurRadius: blur,
      spreadRadius: spread,
      offset: const Offset(0, 4),
    ),
  ];
}

/// Semantic colors that follow the application's selected theme.
class AdaptiveAppColors {
  final BuildContext context;
  const AdaptiveAppColors(this.context);
  bool get isDark => Theme.of(context).brightness == Brightness.dark;
  Color get primaryBlue =>
      isDark ? Theme.of(context).colorScheme.primary : AppColors.primaryBlue;
  Color get primaryBlueDark =>
      isDark ? const Color(0xFFE7EEF8) : AppColors.primaryBlueDark;
  Color get background =>
      isDark ? Theme.of(context).scaffoldBackgroundColor : AppColors.background;
  Color get backgroundLight => background;
  Color get backgroundDark => surfaceSecondary;
  Color get surface =>
      isDark ? Theme.of(context).colorScheme.surface : AppColors.surface;
  Color get surfaceSecondary =>
      isDark ? const Color(0xFF122031) : AppColors.surfaceSecondary;
  Color get surfaceStrong => surface;
  Color get textPrimary =>
      isDark ? const Color(0xFFE7EEF8) : AppColors.textPrimary;
  Color get textSecondary =>
      isDark ? const Color(0xFFA9BCD3) : AppColors.textSecondary;
  Color get textMuted => isDark ? const Color(0xFF91A8C3) : AppColors.textMuted;
  Color get border => isDark ? const Color(0xFF35485E) : AppColors.border;
  Color get borderDark =>
      isDark ? const Color(0xFF5D7694) : AppColors.borderDark;
  LinearGradient get bgGradient =>
      LinearGradient(colors: [background, background]);
  LinearGradient get whiteCardGradient =>
      LinearGradient(colors: [surface, surfaceSecondary]);
}
