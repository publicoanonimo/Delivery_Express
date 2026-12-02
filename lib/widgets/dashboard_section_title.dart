import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

class DashboardSectionTitle extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool onBlue;

  const DashboardSectionTitle({
    super.key,
    required this.title,
    required this.subtitle,
    this.onBlue = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: onBlue
                ? Colors.white
                : AppColors.of(context).primaryBlueDark,
            fontSize: AppTextStyles.headingSize,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.2,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: TextStyle(
            color: onBlue
                ? Colors.white70
                : AppColors.of(context).textSecondary,
            fontSize: AppTextStyles.bodySize,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
