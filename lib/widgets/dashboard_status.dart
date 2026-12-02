import 'package:flutter/material.dart';

import '../models/resumen_solicitudes_model.dart';
import '../theme/app_colors.dart';
import '../models/solicitud_model.dart';

/// Identidad visual compartida por las métricas y su gráfico.
enum DashboardStatus {
  activas('Activas', Icons.folder_open_rounded, Color(0xFF456889)),
  transito('En tránsito', Icons.local_shipping_rounded, Color(0xFF7295A8)),
  pendientes('Pendientes', Icons.access_time_filled_rounded, Color(0xFF9B8350)),
  reparto('En reparto', Icons.location_on_rounded, Color(0xFF9A8D55)),
  entregadas('Entregadas', Icons.check_rounded, Color(0xFF56836E)),
  canceladas('Canceladas', Icons.close_rounded, Color(0xFFA56468));

  final String label;
  final IconData icon;
  final Color color;
  const DashboardStatus(this.label, this.icon, this.color);

  Color get cardAccent => switch (this) {
    activas => AppColors.primaryBlue,
    transito => const Color(0xFF168BEE),
    pendientes => const Color(0xFFFF9800),
    reparto => const Color(0xFF8B6BC7),
    entregadas => const Color(0xFF13B75A),
    canceladas => const Color(0xFFEF3340),
  };

  bool matches(String estado) {
    final category = SolicitudEstadoMapping.categoria(estado);
    return switch (this) {
      activas =>
        pendientes.matches(estado) ||
            transito.matches(estado) ||
            reparto.matches(estado),
      pendientes => category == EstadoSolicitud.solicitudEnviada,
      transito =>
        category == EstadoSolicitud.almacen ||
            category == EstadoSolicitud.transito ||
            category == EstadoSolicitud.recibido,
      reparto =>
        category == EstadoSolicitud.cartero ||
            category == EstadoSolicitud.ventanilla,
      canceladas =>
        category == EstadoSolicitud.cancelado ||
            category == EstadoSolicitud.devolucion,
      entregadas => category == EstadoSolicitud.entregado,
    };
  }

  int count(ResumenSolicitudesModel resumen) => switch (this) {
    activas => resumen.activas,
    pendientes => resumen.pendientes,
    transito => resumen.enTransito,
    entregadas => resumen.entregadas,
    reparto => resumen.enReparto,
    canceladas => resumen.canceladas,
  };
}

class DashboardStatusIcon extends StatelessWidget {
  final DashboardStatus status;
  final double size;
  final bool inverted;

  const DashboardStatusIcon({
    super.key,
    required this.status,
    this.size = 38,
    this.inverted = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.32),
        color: inverted
            ? AppColors.primaryBlue
            : AppColors.primaryBlue.withValues(alpha: 0.12),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryBlue.withValues(alpha: 0.12),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Icon(
        status.icon,
        size: size * 0.58,
        color: inverted ? AppColors.institutionalYellow : AppColors.primaryBlue,
      ),
    );
  }
}
