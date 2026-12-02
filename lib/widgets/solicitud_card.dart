import 'package:flutter/material.dart';

import '../models/solicitud_model.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'estado_chip.dart';
import 'shipment_status.dart';

class SolicitudCard extends StatelessWidget {
  final SolicitudModel solicitud;

  const SolicitudCard({super.key, required this.solicitud});

  @override
  Widget build(BuildContext context) {
    final statusColor = ShipmentStatus.color(solicitud.estado);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.of(context).surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.of(context).border),
        boxShadow: [
          BoxShadow(
            color: statusColor.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
          BoxShadow(
            color: AppColors.primaryBlueDark.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(left: BorderSide(color: statusColor, width: 4.5)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              ShipmentStatus.icon(solicitud.estado),
                              size: 14,
                              color: AppColors.primaryBlue,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              solicitud.destinatario,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: AppTextStyles.bodySize,
                                color: AppColors.of(context).primaryBlueDark,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    EstadoChip(estado: solicitud.estado),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.of(context).surfaceSecondary,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.of(context).border),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.flight_takeoff,
                        color: AppColors.primaryBlue,
                        size: 15,
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          'Origen: ${solicitud.origen}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AppColors.of(context).textPrimary,
                            fontSize: AppTextStyles.captionSize,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 6),
                        child: Icon(
                          Icons.arrow_forward_rounded,
                          size: 14,
                          color: AppColors.of(context).textMuted,
                        ),
                      ),
                      const Icon(
                        Icons.flight_land,
                        color: AppColors.primaryBlue,
                        size: 15,
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          'Destino: ${solicitud.destino}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AppColors.of(context).textPrimary,
                            fontSize: AppTextStyles.captionSize,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (solicitud.descripcionPaquete.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    '“${solicitud.descripcionPaquete}”',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.of(context).textSecondary,
                      fontSize: AppTextStyles.captionSize,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(
                      Icons.schedule_rounded,
                      size: 13,
                      color: AppColors.of(context).textMuted,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Creado: ${solicitud.fechaCreacion.toLocal().toString().split('.').first}',
                      style: TextStyle(
                        fontSize: AppTextStyles.captionSize,
                        color: AppColors.of(context).textMuted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
