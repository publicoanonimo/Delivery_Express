import 'package:flutter/material.dart';

import 'app_colors.dart';

abstract final class AppTextStyles {
  static const fontFamily = 'Inter';

  static const double captionSize = 12;
  static const double bodySize = 14;
  static const double bodyLargeSize = 16;
  static const double titleSize = 18;
  static const double headingSize = 20;
  static const double sectionSize = 24;
  static const double pageTitleSize = 28;
  static const double metricSize = 32;
  static const double displaySize = 40;

  static const sectionTitle = TextStyle(
    fontSize: sectionSize,
    height: 1.25,
    fontWeight: FontWeight.w800,
    color: AppColors.primaryBlueDark,
    letterSpacing: -0.2,
  );
  static const brandHeading = TextStyle(
    fontSize: sectionSize,
    height: 1.2,
    fontWeight: FontWeight.w800,
    color: AppColors.primaryBlue,
  );
  static const statValue = TextStyle(
    fontSize: metricSize,
    height: 1.1,
    fontWeight: FontWeight.w800,
    color: AppColors.primaryBlueDark,
  );
  static const body = TextStyle(
    fontSize: bodyLargeSize,
    height: 1.45,
    fontWeight: FontWeight.w500,
    color: AppColors.textPrimary,
  );
  static const bodySecondary = TextStyle(
    fontSize: bodySize,
    height: 1.4,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
  );
  static const label = TextStyle(
    fontSize: bodySize,
    height: 1.35,
    fontWeight: FontWeight.w700,
    color: AppColors.primaryBlue,
  );
  static const button = TextStyle(
    fontSize: bodyLargeSize,
    height: 1.2,
    fontWeight: FontWeight.w700,
    letterSpacing: .3,
    color: Colors.white,
  );
}
