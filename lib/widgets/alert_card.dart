import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'press_scale_animation.dart';

class AlertCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String code;
  final String destination;
  final String dateTime;
  final String status;
  final Color statusColor;
  final VoidCallback? onViewDetails;

  Color _withAlpha(Color color, double alpha) {
    return color.withAlpha((alpha * 255).round());
  }

  const AlertCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.code,
    required this.destination,
    required this.dateTime,
    required this.status,
    required this.statusColor,
    this.onViewDetails,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.of(context).surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.of(context).border),
        boxShadow: [
          BoxShadow(
            color: _withAlpha(statusColor, 0.10),
            blurRadius: 18,
            offset: const Offset(0, 5),
          ),
          BoxShadow(
            color: _withAlpha(AppColors.primaryBlueDark, 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(left: BorderSide(color: statusColor, width: 4.5)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        color: _withAlpha(statusColor, 0.12),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: _withAlpha(statusColor, 0.35),
                        ),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4.5,
                      ),
                      child: Text(
                        status,
                        style: TextStyle(
                          color: statusColor,
                          fontWeight: FontWeight.w800,
                          fontSize: AppTextStyles.captionSize,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          color: AppColors.of(context).primaryBlueDark,
                          fontWeight: FontWeight.w800,
                          fontSize: AppTextStyles.bodySize,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: AppColors.of(context).textSecondary,
                    fontSize: AppTextStyles.bodySize,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.of(context).surfaceSecondary,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.of(context).border),
                  ),
                  child: Row(
                    children: [
                      _buildInfo(context, 'Código', code),
                      const SizedBox(width: 12),
                      _buildInfo(context, 'Destino', destination),
                      const SizedBox(width: 12),
                      _buildInfo(context, 'Fecha reporte', dateTime),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                PressScaleAnimation(
                  child: ElevatedButton(
                    onPressed: onViewDetails,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryBlue,
                      foregroundColor: Colors.white,
                      elevation: 2,
                      shadowColor: _withAlpha(AppColors.primaryBlue, 0.3),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 11,
                      ),
                    ),
                    child: const Text(
                      'Ver Detalles',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfo(BuildContext context, String label, String value) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: AppColors.of(context).textSecondary,
              fontSize: AppTextStyles.captionSize,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: AppColors.of(context).textPrimary,
              fontWeight: FontWeight.w800,
              fontSize: AppTextStyles.captionSize,
            ),
          ),
        ],
      ),
    );
  }
}
