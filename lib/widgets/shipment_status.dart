import 'package:flutter/material.dart';

import '../models/solicitud_model.dart';
import '../theme/app_colors.dart';
import 'dashboard_status.dart';

class ShipmentStatus {
  static Color color(String status) {
    switch (SolicitudEstadoMapping.categoria(status)) {
      case EstadoSolicitud.transito:
      case EstadoSolicitud.almacen:
        return AppColors.info;
      case EstadoSolicitud.recibido:
        return AppColors.info;
      case EstadoSolicitud.entregado:
        return AppColors.success.withValues(alpha: 0.75);
      case EstadoSolicitud.cartero:
      case EstadoSolicitud.ventanilla:
        return AppColors.amber;
      case EstadoSolicitud.cancelado:
      case EstadoSolicitud.devolucion:
        return AppColors.danger;
      case EstadoSolicitud.solicitudEnviada:
        return AppColors.primaryBlueLight;
      case EstadoSolicitud.desconocido:
        return AppColors.textSecondary;
    }
  }

  static IconData icon(String status) {
    final label = status.trim().toLowerCase();
    for (final group in DashboardStatus.values) {
      if (label == group.label.toLowerCase()) return group.icon;
    }
    if (label == 'pendiente') return DashboardStatus.pendientes.icon;

    switch (SolicitudEstadoMapping.categoria(status)) {
      case EstadoSolicitud.transito:
        return DashboardStatus.transito.icon;
      case EstadoSolicitud.almacen:
        return DashboardStatus.activas.icon;
      case EstadoSolicitud.recibido:
        return DashboardStatus.transito.icon;
      case EstadoSolicitud.entregado:
        return DashboardStatus.entregadas.icon;
      case EstadoSolicitud.cartero:
        return DashboardStatus.reparto.icon;
      case EstadoSolicitud.ventanilla:
        return DashboardStatus.reparto.icon;
      case EstadoSolicitud.cancelado:
        return DashboardStatus.canceladas.icon;
      case EstadoSolicitud.devolucion:
        return DashboardStatus.canceladas.icon;
      case EstadoSolicitud.solicitudEnviada:
        return DashboardStatus.pendientes.icon;
      case EstadoSolicitud.desconocido:
        return Icons.help_outline;
    }
  }

  static String label(String status) {
    switch (SolicitudEstadoMapping.categoria(status)) {
      case EstadoSolicitud.transito:
        return 'En tránsito';
      case EstadoSolicitud.almacen:
        return 'Almacén';
      case EstadoSolicitud.recibido:
        return 'Recibido';
      case EstadoSolicitud.entregado:
        return 'Entregado';
      case EstadoSolicitud.cartero:
        return 'Cartero';
      case EstadoSolicitud.ventanilla:
        return 'Ventanilla';
      case EstadoSolicitud.cancelado:
        return 'Cancelado';
      case EstadoSolicitud.devolucion:
        return 'Devolución';
      case EstadoSolicitud.solicitudEnviada:
        return 'Pendiente';
      case EstadoSolicitud.desconocido:
        return status.trim().isEmpty ? 'Desconocido' : status.trim();
    }
  }

  static Color backgroundColor(String status) {
    return color(status).withValues(alpha: 0.10);
  }

  static Color glowColor(String status) {
    return color(status).withValues(alpha: 0.25);
  }

  static bool isLive(String status) {
    switch (SolicitudEstadoMapping.categoria(status)) {
      case EstadoSolicitud.transito:
      case EstadoSolicitud.cartero:
      case EstadoSolicitud.almacen:
      case EstadoSolicitud.ventanilla:
      case EstadoSolicitud.solicitudEnviada:
      case EstadoSolicitud.recibido:
        return true;
      case EstadoSolicitud.entregado:
      case EstadoSolicitud.cancelado:
      case EstadoSolicitud.devolucion:
      case EstadoSolicitud.desconocido:
        return false;
    }
  }

  static LinearGradient gradient(String status) {
    switch (SolicitudEstadoMapping.categoria(status)) {
      case EstadoSolicitud.entregado:
        return AppColors.successGradient;
      case EstadoSolicitud.recibido:
      case EstadoSolicitud.transito:
      case EstadoSolicitud.almacen:
      case EstadoSolicitud.solicitudEnviada:
        return AppColors.transitGradient;
      case EstadoSolicitud.cartero:
      case EstadoSolicitud.ventanilla:
        return AppColors.amberGradient;
      case EstadoSolicitud.cancelado:
      case EstadoSolicitud.devolucion:
        return AppColors.dangerGradient;
      case EstadoSolicitud.desconocido:
        return LinearGradient(
          colors: [AppColors.textSecondary, AppColors.textMuted],
        );
    }
  }
}
