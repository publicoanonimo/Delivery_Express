import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'dashboard_status.dart';
import 'press_scale_animation.dart';

class DashboardStatCard extends StatelessWidget {
  final DashboardStatus status;
  final String value;
  String get label => status.label;
  final VoidCallback? onTap;
  final bool isSelected;

  const DashboardStatCard({
    super.key,
    required this.status,
    required this.value,
    this.onTap,
    this.isSelected = false,
  });

  @override
  Widget build(BuildContext context) {
    final accent = status.cardAccent;
    final outlined = isSelected;
    final radius = BorderRadius.circular(24);
    return Semantics(
      button: onTap != null,
      selected: isSelected,
      child: PressScaleAnimation(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: radius,
            border: Border.all(
              color: outlined ? accent : accent.withValues(alpha: 0.12),
              width: outlined ? 2 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryBlueDark.withValues(alpha: 0.10),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: radius,
                onTap: onTap == null
                    ? null
                    : () {
                        HapticFeedback.lightImpact();
                        onTap!();
                      },
                child: Stack(
                  children: [
                    Positioned(
                      top: -22,
                      right: -18,
                      child: IgnorePointer(
                        child: Container(
                          width: 112,
                          height: 88,
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.065),
                            borderRadius: const BorderRadius.only(
                              bottomLeft: Radius.circular(60),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  label,
                                  style: const TextStyle(
                                    fontSize: AppTextStyles.bodySize,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primaryBlue,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: accent.withValues(alpha: 0.07),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: accent.withValues(alpha: 0.16),
                                  ),
                                ),
                                child: Icon(
                                  status.icon,
                                  size: 22,
                                  color: accent,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Expanded(
                            child: Center(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  value,
                                  style: const TextStyle(
                                    fontSize: AppTextStyles.displaySize,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primaryBlueDark,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
