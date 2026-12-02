import 'package:flutter/material.dart';

import 'shipment_status.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

class EstadoChip extends StatefulWidget {
  final String estado;
  final bool showLivePulse;

  const EstadoChip({
    super.key,
    required this.estado,
    this.showLivePulse = true,
  });

  @override
  State<EstadoChip> createState() => _EstadoChipState();
}

class _EstadoChipState extends State<EstadoChip>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _pulseAnimation = Tween<double>(begin: 0.45, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    if (ShipmentStatus.isLive(widget.estado)) {
      _pulseController.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant EstadoChip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.estado != oldWidget.estado) {
      if (ShipmentStatus.isLive(widget.estado)) {
        if (!_pulseController.isAnimating) {
          _pulseController.repeat(reverse: true);
        }
      } else {
        _pulseController.stop();
      }
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = ShipmentStatus.color(widget.estado);
    final isLive = ShipmentStatus.isLive(widget.estado) && widget.showLivePulse;
    final label = ShipmentStatus.label(widget.estado);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.32), width: 1.1),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.12),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isLive)
            AnimatedBuilder(
              animation: _pulseAnimation,
              builder: (context, child) {
                return Container(
                  width: 7,
                  height: 7,
                  margin: const EdgeInsets.only(right: 6),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: color.withValues(alpha: _pulseAnimation.value),
                    boxShadow: [
                      BoxShadow(
                        color: color.withValues(
                          alpha: _pulseAnimation.value * 0.6,
                        ),
                        blurRadius: 5,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                );
              },
            )
          else ...[
            Icon(
              ShipmentStatus.icon(widget.estado),
              color: AppColors.primaryBlue,
              size: 13.5,
            ),
            const SizedBox(width: 5.5),
          ],
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w800,
              fontSize: AppTextStyles.captionSize,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}
