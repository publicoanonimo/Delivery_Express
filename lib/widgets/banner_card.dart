import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'press_scale_animation.dart';

class BannerCard extends StatelessWidget {
  final String userName;
  final VoidCallback? onNewRequest;
  final VoidCallback? onTrackShipment;

  const BannerCard({
    super.key,
    required this.userName,
    this.onNewRequest,
    this.onTrackShipment,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, bounds) => SizedBox(
        height: (bounds.maxWidth * 9 / 16).clamp(0.0, 260.0),
        child: Container(
          decoration: BoxDecoration(
            gradient: AppColors.blueGradient,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.28),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryBlueDark.withValues(alpha: 0.24),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Stack(
              children: [
                Positioned.fill(
                  child: IgnorePointer(
                    child: RepaintBoundary(
                      child: Image.asset(
                        MediaQuery.disableAnimationsOf(context)
                            ? 'assets/MONITO.png'
                            : 'assets/bienvenida.gif',
                        fit: BoxFit.contain,
                        alignment: Alignment.centerRight,
                        excludeFromSemantics: true,
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(18),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final actionStyle = ElevatedButton.styleFrom(
                        backgroundColor: AppColors.institutionalYellow,
                        foregroundColor: AppColors.primaryBlueDark,
                        elevation: 3,
                        shadowColor: AppColors.primaryBlueDark.withValues(
                          alpha: 0.25,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        padding: const EdgeInsets.symmetric(
                          vertical: 11,
                          horizontal: 8,
                        ),
                        textStyle: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: AppTextStyles.captionSize,
                        ),
                      );
                      final actions = Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          PressScaleAnimation(
                            child: ElevatedButton.icon(
                              onPressed: onNewRequest,
                              style: actionStyle,
                              icon: const Icon(
                                Icons.add_circle_rounded,
                                size: 17,
                              ),
                              label: const Text('Nueva Solicitud'),
                            ),
                          ),
                          const SizedBox(height: 10),
                          PressScaleAnimation(
                            child: ElevatedButton.icon(
                              onPressed: onTrackShipment,
                              style: actionStyle,
                              icon: const Icon(Icons.search_rounded, size: 17),
                              label: const Text('Rastrear Envío'),
                            ),
                          ),
                        ],
                      );

                      final compact = constraints.maxWidth < 400;
                      return Align(
                        alignment: Alignment.centerLeft,
                        child: SizedBox(
                          width: constraints.maxWidth * (compact ? 0.54 : 0.52),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: SizedBox(
                              width:
                                  constraints.maxWidth *
                                  (compact ? 0.54 : 0.52),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '¡Hola, $userName!',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: compact
                                          ? AppTextStyles.sectionSize
                                          : AppTextStyles.pageTitleSize,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: -0.4,
                                    ),
                                  ),
                                  const SizedBox(height: 20),
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        maxWidth: 250,
                                      ),
                                      child: actions,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
