import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../theme/app_colors.dart';
import 'moto_loader.dart';

class LoadingSkeleton extends StatelessWidget {
  final double width;
  final double height;
  final double radius;

  const LoadingSkeleton({
    super.key,
    this.width = double.infinity,
    required this.height,
    this.radius = 14,
  });

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: const Color(0xFFE8EEF5),
      highlightColor: const Color(0xFFF8FAFC),
      period: const Duration(milliseconds: 1400),
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: AppColors.of(context).surface,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(
            color: AppColors.of(context).border.withValues(alpha: 0.5),
          ),
        ),
      ),
    );
  }
}

class PanelLoadingSkeleton extends StatelessWidget {
  const PanelLoadingSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: MotoLoader(
          message: 'Cargando panel principal',
          subtitle: 'Actualizando envíos y métricas...',
        ),
      ),
    );
  }
}

class HistoryLoadingSkeleton extends StatelessWidget {
  const HistoryLoadingSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: MotoLoader(
          message: 'Cargando historial de envíos',
          subtitle: 'Obteniendo tus paquetes y encomiendas...',
        ),
      ),
    );
  }
}
