import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/resumen_solicitudes_model.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'dashboard_status.dart';

class FlowDistributionChart extends StatelessWidget {
  final ResumenSolicitudesModel resumen;

  const FlowDistributionChart({super.key, required this.resumen});

  @override
  Widget build(BuildContext context) {
    // Activas is a subtotal of pending, transit, and delivery requests.
    // Only mutually exclusive groups form slices of the total.
    final slices = [
      for (final status in DashboardStatus.values)
        if (status != DashboardStatus.activas)
          _DonutSlice(status.label, status.count(resumen), status.cardAccent),
      if (resumen.otros > 0)
        _DonutSlice('Otros', resumen.otros, AppColors.textMuted),
    ];
    final total = slices.fold<int>(0, (sum, slice) => sum + slice.count);
    return LayoutBuilder(
      builder: (context, constraints) {
        final diameter = math.min(constraints.maxWidth * 0.88, 280.0);
        return Center(
          child: Semantics(
            label:
                '$total Solicitudes. ${slices.map((s) => '${s.label}: ${s.count} (${_percentage(s.count, total)})').join('. ')}',
            excludeSemantics: true,
            child: SizedBox.square(
              dimension: diameter,
              child: CustomPaint(
                painter: _DonutPainter(slices),
                child: Center(
                  child: SizedBox(
                    width: diameter * 0.50,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '$total',
                            style: const TextStyle(
                              color: AppColors.primaryBlueDark,
                              fontSize: AppTextStyles.displaySize,
                              fontWeight: FontWeight.w800,
                              height: 1.05,
                            ),
                          ),
                          const Text(
                            'Solicitudes',
                            style: TextStyle(
                              color: AppColors.primaryBlueDark,
                              fontSize: AppTextStyles.headingSize,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DonutSlice {
  final String label;
  final int count;
  final Color color;
  const _DonutSlice(this.label, this.count, this.color);
}

String _percentage(int count, int total) {
  final percent = total == 0 ? 0.0 : 100 * count / total;
  return '${percent.toStringAsFixed(percent > 0 && percent < 10 ? 1 : 0)}%';
}

class _DonutPainter extends CustomPainter {
  final List<_DonutSlice> slices;
  const _DonutPainter(this.slices);

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.shortestSide * 0.215;
    final rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: (size.shortestSide - width) / 2,
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.butt;
    final total = slices.fold<int>(0, (sum, slice) => sum + slice.count);
    if (total == 0) {
      paint.color = AppColors.infoLight;
      canvas.drawArc(rect, 0, math.pi * 2, false, paint);
      return;
    }
    var start = -math.pi / 2;
    for (final slice in slices) {
      if (slice.count <= 0) continue;
      final sweep = math.pi * 2 * slice.count / total;
      paint.color = Color.lerp(Colors.white, slice.color, 0.48)!;
      canvas.drawArc(rect, start, sweep, false, paint);
      final angle = start + sweep / 2;
      final label = TextPainter(
        text: TextSpan(
          text: _percentage(slice.count, total),
          style: const TextStyle(
            color: AppColors.primaryBlueDark,
            fontFamily: AppTextStyles.fontFamily,
            fontSize: AppTextStyles.captionSize,
            fontWeight: FontWeight.w800,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final position =
          rect.center +
          Offset(math.cos(angle), math.sin(angle)) * (rect.width / 2);
      final available = math.max(8.0, sweep * rect.width / 2 - 4);
      final scale = math.min(1.0, available / label.width);
      canvas.save();
      canvas.translate(position.dx, position.dy);
      canvas.scale(scale);
      label.paint(canvas, Offset(-label.width / 2, -label.height / 2));
      canvas.restore();
      label.dispose();
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) {
    if (oldDelegate.slices.length != slices.length) return true;
    for (var i = 0; i < slices.length; i++) {
      if (oldDelegate.slices[i].count != slices[i].count ||
          oldDelegate.slices[i].color != slices[i].color) {
        return true;
      }
    }
    return false;
  }
}
