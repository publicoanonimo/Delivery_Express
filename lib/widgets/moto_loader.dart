import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Loader animado oficial de Correos de Bolivia.
///
/// Muestra al cartero en su motocicleta (moto.png) avanzando lentamente a lo
/// largo de una pista de entrega mientras se cargan los datos de la pantalla.
class MotoLoader extends StatefulWidget {
  final String message;
  final String? subtitle;
  final bool compact;
  final double? roadWidth;
  final bool showCard;
  final Duration duration;

  const MotoLoader({
    super.key,
    this.message = 'Cargando...',
    this.subtitle,
    this.compact = false,
    this.roadWidth,
    this.showCard = true,
    this.duration = const Duration(milliseconds: 3200),
  });

  @override
  State<MotoLoader> createState() => _MotoLoaderState();
}

class _MotoLoaderState extends State<MotoLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration)
      ..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final effectiveRoadWidth =
        widget.roadWidth ?? (widget.compact ? 210.0 : 280.0);
    final motoWidth = widget.compact ? 56.0 : 76.0;
    final motoHeight = widget.compact ? 42.0 : 57.0;

    Widget content = AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final progress = _controller.value;

        // Pequeño rebote vertical simulando la amortiguación sobre el asfalto
        final bounce =
            math.sin(progress * 14 * math.pi) * (widget.compact ? 0.9 : 1.6);

        // Desplazamiento horizontal desde el origen hasta el destino
        final maxTravel = effectiveRoadWidth - motoWidth;
        final currentX = progress * maxTravel;

        // Suavizado de opacidad al inicio y fin del ciclo para un bucle continuo y limpio
        double cycleOpacity = 1.0;
        if (progress < 0.06) {
          cycleOpacity = (progress / 0.06).clamp(0.0, 1.0);
        } else if (progress > 0.94) {
          cycleOpacity = ((1.0 - progress) / 0.06).clamp(0.0, 1.0);
        }

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Pista y moto en movimiento
            SizedBox(
              width: effectiveRoadWidth,
              height: motoHeight + 24,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.bottomCenter,
                children: [
                  // Carretera base con marcas de asfalto
                  Positioned(
                    bottom: 6,
                    left: 0,
                    right: 0,
                    child: Container(
                      height: 9,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE2E8F0),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: Stack(
                          children: [
                            // Línea de progreso que se va iluminando detrás de la moto
                            FractionallySizedBox(
                              alignment: Alignment.centerLeft,
                              widthFactor: (progress + 0.05).clamp(0.0, 1.0),
                              child: Container(
                                decoration: const BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      AppColors.primaryBlue,
                                      AppColors.institutionalYellow,
                                    ],
                                  ),
                                ),
                              ),
                            ),

                            // Líneas discontinuas de la carretera en desplazamiento
                            Positioned.fill(
                              child: CustomPaint(
                                painter: _RoadDashPainter(
                                  dashOffset: progress * 40.0,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // Marcador de Inicio (Agencia / Origen postal)
                  Positioned(
                    left: -2,
                    bottom: 2.5,
                    child: Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        color: AppColors.primaryBlue,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primaryBlue.withValues(
                              alpha: 0.35,
                            ),
                            blurRadius: 4,
                          ),
                        ],
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.inventory_2_rounded,
                          size: 8,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),

                  // Marcador de Destino (Llegada / Entrega)
                  Positioned(
                    right: -2,
                    bottom: 2.5,
                    child: Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        color: AppColors.danger,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.danger.withValues(alpha: 0.35),
                            blurRadius: 4,
                          ),
                        ],
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.location_on_rounded,
                          size: 9,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),

                  // Sombra proyectada bajo la moto
                  Positioned(
                    left: currentX + (motoWidth * 0.18),
                    bottom: 4,
                    child: Opacity(
                      opacity: cycleOpacity,
                      child: Container(
                        width: motoWidth * 0.65,
                        height: 3.5,
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),

                  // Partículas de humo/polvo detrás de la rueda trasera
                  Positioned(
                    left: math.max(0.0, currentX - 9),
                    bottom: 8 + bounce.abs(),
                    child: Opacity(
                      opacity:
                          (cycleOpacity *
                                  (0.35 +
                                      0.45 * math.sin(progress * 12 * math.pi)))
                              .clamp(0.0, 0.8),
                      child: Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: Colors.grey.withValues(alpha: 0.4),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),

                  // La moto avanzando suavemente
                  Positioned(
                    left: currentX,
                    bottom: 6 + bounce,
                    child: Opacity(
                      opacity: cycleOpacity,
                      child: Image.asset(
                        'assets/moto.png',
                        width: motoWidth,
                        height: motoHeight,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) {
                          return Icon(
                            Icons.delivery_dining_rounded,
                            size: motoHeight,
                            color: AppColors.institutionalYellow,
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // Mensaje de carga principal con indicador animado
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    widget.message,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.of(context).primaryBlueDark,
                      fontWeight: FontWeight.w800,
                      fontSize: widget.compact
                          ? AppTextStyles.captionSize
                          : AppTextStyles.bodySize,
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                _AnimatedLoadingDots(controller: _controller),
              ],
            ),

            if (widget.subtitle != null || !widget.compact) ...[
              const SizedBox(height: 4),
              Text(
                widget.subtitle ?? 'Correos de Bolivia • En camino...',
                style: TextStyle(
                  color: AppColors.of(context).textMuted,
                  fontSize: AppTextStyles.captionSize,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ],
        );
      },
    );

    if (!widget.showCard) {
      return Center(child: content);
    }

    return Center(
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: widget.compact ? 20 : 28,
          vertical: widget.compact ? 16 : 24,
        ),
        decoration: BoxDecoration(
          color: AppColors.of(context).surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: AppColors.of(context).border.withValues(alpha: 0.8),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.primaryBlue.withValues(alpha: 0.08),
              blurRadius: 28,
              offset: const Offset(0, 10),
            ),
            BoxShadow(
              color: AppColors.institutionalYellow.withValues(alpha: 0.12),
              blurRadius: 18,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: content,
      ),
    );
  }
}

/// Dibuja líneas discontinuas sobre la pista que se desplazan para dar sensación de movimiento
class _RoadDashPainter extends CustomPainter {
  final double dashOffset;

  const _RoadDashPainter({required this.dashOffset});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.55)
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;

    const dashWidth = 8.0;
    const dashSpace = 8.0;
    final totalWidth = size.width;
    final centerY = size.height / 2;

    double startX = -(dashOffset % (dashWidth + dashSpace));
    while (startX < totalWidth) {
      if (startX + dashWidth > 0 && startX < totalWidth) {
        final drawStart = math.max(0.0, startX);
        final drawEnd = math.min(totalWidth, startX + dashWidth);
        canvas.drawLine(
          Offset(drawStart, centerY),
          Offset(drawEnd, centerY),
          paint,
        );
      }
      startX += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant _RoadDashPainter oldDelegate) {
    return oldDelegate.dashOffset != dashOffset;
  }
}

/// Tres puntos suspensivos que pulsan secuencialmente en el mensaje de carga
class _AnimatedLoadingDots extends StatelessWidget {
  final AnimationController controller;

  const _AnimatedLoadingDots({required this.controller});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final value = (controller.value * 3).floor() % 3;
        final dots = '.' * (value + 1);
        return SizedBox(
          width: 18,
          child: Text(
            dots,
            style: TextStyle(
              color: AppColors.of(context).primaryBlue,
              fontWeight: FontWeight.w900,
              fontSize: AppTextStyles.bodySize,
            ),
          ),
        );
      },
    );
  }
}
