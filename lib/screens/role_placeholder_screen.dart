import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/monito_widget.dart';
import '../widgets/press_scale_animation.dart';

class RolePlaceholderScreen extends StatelessWidget {
  final String role;
  final Future<void> Function() onLogout;

  const RolePlaceholderScreen({
    super.key,
    required this.role,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(gradient: AppColors.of(context).bgGradient),
        child: Stack(
          children: [
            Positioned(
              top: -30,
              right: -30,
              child: IgnorePointer(
                child: Container(
                  width: 200,
                  height: 200,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        AppColors.institutionalYellow.withValues(alpha: 0.22),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: -40,
              left: -40,
              child: IgnorePointer(
                child: Container(
                  width: 220,
                  height: 220,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        AppColors.primaryBlueLight.withValues(alpha: 0.22),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Container(
                      padding: const EdgeInsets.all(28),
                      decoration: BoxDecoration(
                        color: AppColors.of(context).surface,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.8),
                          width: 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primaryBlueDark.withValues(
                              alpha: 0.16,
                            ),
                            blurRadius: 30,
                            offset: const Offset(0, 12),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const MonitoWidget(height: 140, showShadow: true),
                          const SizedBox(height: 16),
                          Text(
                            'interfaz cartero',
                            style: TextStyle(
                              color: AppColors.of(context).primaryBlueDark,
                              fontSize: AppTextStyles.sectionSize,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.institutionalYellow.withValues(
                                alpha: 0.18,
                              ),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: AppColors.institutionalYellow,
                              ),
                            ),
                            child: Text(
                              'Rol activo: $role',
                              style: TextStyle(
                                color: AppColors.of(context).primaryBlueDark,
                                fontSize: AppTextStyles.bodySize,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'Esta sección operativa para carteros y mensajería se encuentra en preparación.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.of(context).textSecondary,
                              fontSize: AppTextStyles.bodySize,
                              height: 1.45,
                            ),
                          ),
                          const SizedBox(height: 26),
                          PressScaleAnimation(
                            child: SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: onLogout,
                                icon: const Icon(Icons.logout_rounded),
                                label: const Text('Salir'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.primaryBlueDark,
                                  side: const BorderSide(
                                    color: AppColors.primaryBlue,
                                    width: 1.5,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
