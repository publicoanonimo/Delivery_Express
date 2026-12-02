import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Widget de la mascota oficial "MONITO" de Correos de Bolivia.
///
/// Muestra al simpático personaje cartero con su gorra y chaleco amarillos
/// señalando hacia arriba, transmitiendo cercanía, calidez y asistencia al usuario.
class MonitoWidget extends StatefulWidget {
  final double height;
  final bool animate;
  final String? speechBubble;
  final bool showShadow;

  const MonitoWidget({
    super.key,
    this.height = 140,
    this.animate = true,
    this.speechBubble,
    this.showShadow = true,
  });

  @override
  State<MonitoWidget> createState() => _MonitoWidgetState();
}

class _MonitoWidgetState extends State<MonitoWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3600),
  );

  void _syncAnimation() {
    final enabled =
        widget.animate &&
        !MediaQuery.disableAnimationsOf(context) &&
        TickerMode.valuesOf(context).enabled;
    if (enabled && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!enabled) {
      _controller.stop();
      _controller.value = 0;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimation();
  }

  @override
  void didUpdateWidget(covariant MonitoWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncAnimation();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final height = widget.height;
    final width = height * (1024.0 / 1536.0); // Proporción exacta 2:3

    Widget mascot = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(
          'assets/MONITO.png',
          height: height,
          width: width,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) {
            return Container(
              height: height,
              width: width,
              decoration: BoxDecoration(
                color: AppColors.institutionalYellow.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.emoji_people_rounded,
                size: height * 0.55,
                color: AppColors.primaryBlue,
              ),
            );
          },
        ),
        if (widget.showShadow) ...[
          const SizedBox(height: 2),
          Container(
            width: width * 0.62,
            height: 4.5,
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(4),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 4,
                  spreadRadius: 1,
                ),
              ],
            ),
          ),
        ],
      ],
    );

    mascot = RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        child: mascot,
        builder: (context, child) {
          final phase = _controller.value * math.pi * 2;
          return Transform.translate(
            offset: Offset(0, -3 * (1 - math.cos(phase))),
            child: Transform.rotate(
              angle: math.sin(phase) * 0.025,
              alignment: Alignment.bottomCenter,
              child: child,
            ),
          );
        },
      ),
    );

    if (widget.speechBubble == null) {
      return mascot;
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          margin: const EdgeInsets.only(bottom: 6),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.of(context).surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppColors.primaryBlue.withValues(alpha: 0.2),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryBlueDark.withValues(alpha: 0.08),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Text(
            widget.speechBubble!,
            style: TextStyle(
              color: AppColors.of(context).primaryBlueDark,
              fontSize: AppTextStyles.captionSize,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        mascot,
      ],
    );
  }
}
