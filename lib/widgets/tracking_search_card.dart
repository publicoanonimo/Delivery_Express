import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'press_scale_animation.dart';

class TrackingSearchCard extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String>? onSearch;

  const TrackingSearchCard({
    super.key,
    required this.controller,
    this.onSearch,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.of(context).surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.of(context).border),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryBlueDark.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primaryBlue.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.search_rounded,
              color: AppColors.primaryBlue,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: controller,
              style: TextStyle(
                color: AppColors.of(context).textPrimary,
                fontSize: AppTextStyles.bodySize,
                fontWeight: FontWeight.w600,
              ),
              decoration: InputDecoration(
                border: InputBorder.none,
                filled: false,
                isDense: true,
                contentPadding: EdgeInsets.symmetric(vertical: 8),
                hintText: 'Ej: CB-2026-98412 o SL00000...',
                hintStyle: TextStyle(
                  color: AppColors.of(context).textMuted,
                  fontSize: AppTextStyles.bodySize,
                  fontWeight: FontWeight.w400,
                ),
              ),
              onSubmitted: (value) => onSearch?.call(value.trim()),
            ),
          ),
          const SizedBox(width: 8),
          PressScaleAnimation(
            child: ElevatedButton(
              onPressed: () => onSearch?.call(controller.text.trim()),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
                foregroundColor: Colors.white,
                elevation: 2,
                shadowColor: AppColors.primaryBlue.withValues(alpha: 0.35),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 10,
                ),
                minimumSize: const Size(40, 40),
              ),
              child: const Text(
                'Buscar',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: AppTextStyles.bodySize),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
