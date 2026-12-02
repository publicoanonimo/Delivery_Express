import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/solicitud_model.dart';
import '../services/comprobante_pdf_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/press_scale_animation.dart';
import '../widgets/shipment_status.dart';
import '../widgets/dashboard_status.dart';

class SolicitudDetailScreen extends StatelessWidget {
  final SolicitudModel solicitud;

  const SolicitudDetailScreen({super.key, required this.solicitud});

  int get _currentStep {
    switch (SolicitudEstadoMapping.categoria(solicitud.estado)) {
      case EstadoSolicitud.solicitudEnviada:
        return 1;
      case EstadoSolicitud.almacen:
        return 2;
      case EstadoSolicitud.transito:
      case EstadoSolicitud.recibido:
        return 3;
      case EstadoSolicitud.cartero:
      case EstadoSolicitud.ventanilla:
        return 4;
      case EstadoSolicitud.entregado:
        return 5;
      default:
        return 1;
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = ShipmentStatus.label(solicitud.estado);
    final code = solicitud.codigoSolicitud.isNotEmpty
        ? solicitud.codigoSolicitud
        : 'BO-${solicitud.id}';
    final destination = solicitud.destinoNombre.isNotEmpty
        ? solicitud.destinoNombre
        : (solicitud.ciudad.isNotEmpty ? solicitud.ciudad : 'No especificado');

    return Scaffold(
      backgroundColor: AppColors.of(context).backgroundDark,
      appBar: AppBar(
        title: const Text(
          'Detalle de Seguimiento',
          style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -0.3),
        ),
        backgroundColor: AppColors.of(context).backgroundDark,
        foregroundColor: AppColors.primaryBlueDark,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Copiar resumen',
            onPressed: () => _copySummary(context, code, status),
            icon: const Icon(Icons.share_outlined),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _ShipmentHeader(
              code: code,
              status: status,
              id: solicitud.id,
              onCopy: () async {
                await Clipboard.setData(ClipboardData(text: code));
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Código copiado.')),
                  );
                }
              },
            ),
            const SizedBox(height: 16),
            _ProgressCard(currentStep: _currentStep),
            const SizedBox(height: 16),
            _RouteCard(
              origin: solicitud.origen.isNotEmpty
                  ? solicitud.origen
                  : 'No especificado',
              originAddress: solicitud.direccionRecojo,
              destination: destination,
              destinationAddress: solicitud.direccion,
            ),
            const SizedBox(height: 16),
            PressScaleAnimation(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryBlue.withValues(alpha: 0.28),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () async {
                      try {
                        await ComprobantePdfService.descargar(solicitud);
                      } catch (error) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'No se pudo generar el comprobante PDF: $error',
                              ),
                            ),
                          );
                        }
                      }
                    },
                    icon: const Icon(Icons.download_rounded),
                    label: const Text(
                      'Descargar comprobante',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primaryBlue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 0,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            _DetailSection(
              title: 'Datos del Envío',
              icon: Icons.local_shipping_outlined,
              rows: [
                _DetailRow(
                  'Contenido / Descripción',
                  solicitud.contenido.isNotEmpty
                      ? solicitud.contenido
                      : 'No especificado',
                ),
                _DetailRow('Cantidad de paquetes', '${solicitud.cantidad}'),
                _DetailRow(
                  'Precio estimado',
                  '${solicitud.precio > 0 ? solicitud.precio : 20} Bs.',
                ),
              ],
            ),
            const SizedBox(height: 14),
            _DetailSection(
              title: 'Datos del Destinatario',
              icon: Icons.contact_page_outlined,
              rows: [
                _DetailRow(
                  'Nombre completo',
                  solicitud.nombreDestinatario.isNotEmpty
                      ? solicitud.nombreDestinatario
                      : 'No especificado',
                ),
                _DetailRow(
                  'Teléfono de contacto',
                  _orNotSpecified(solicitud.telefonoDestinatario),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _DetailSection(
              title: 'Datos del Remitente',
              icon: Icons.person_outline,
              rows: [
                _DetailRow(
                  'Nombre completo',
                  _orNotSpecified(solicitud.nombreRemitente),
                ),
                _DetailRow('Carnet (CI)', _orNotSpecified(solicitud.carnet)),
                _DetailRow(
                  'Teléfono',
                  _orNotSpecified(solicitud.telefonoRemitente),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _DetailSection(
              title: 'Registro y Opciones',
              icon: Icons.info_outline,
              rows: [
                _DetailRow(
                  'Fecha de creación',
                  _formatDate(solicitud.createdAt),
                ),
                _DetailRow(
                  'Pago en destino',
                  solicitud.pagoDestinatario ? 'Sí' : 'No',
                ),
                _DetailRow(
                  'Paquete muy grande',
                  solicitud.paqueteMuyGrande ? 'Sí' : 'No',
                ),
                if (solicitud.barcode.isNotEmpty)
                  _DetailRow('Código de barras', solicitud.barcode),
                if (solicitud.observacion?.isNotEmpty == true)
                  _DetailRow('Observación', solicitud.observacion!),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _copySummary(
    BuildContext context,
    String code,
    String status,
  ) async {
    await Clipboard.setData(
      ClipboardData(
        text:
            'Envío $code\nEstado: $status\nDestino: ${solicitud.destinoNombre}',
      ),
    );
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Resumen copiado.')));
    }
  }
}

class _ShipmentHeader extends StatelessWidget {
  final String code;
  final String status;
  final int id;
  final VoidCallback onCopy;

  const _ShipmentHeader({
    required this.code,
    required this.status,
    required this.id,
    required this.onCopy,
  });

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      gradient: AppColors.blueGradient,
      borderRadius: BorderRadius.circular(24),
      boxShadow: [
        BoxShadow(
          color: AppColors.primaryBlueDark.withValues(alpha: 0.28),
          blurRadius: 22,
          offset: const Offset(0, 8),
        ),
      ],
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Stack(
        children: [
          // Ambient light orb 1 (top-right yellow glow)
          Positioned(
            top: -30,
            right: -30,
            child: Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.institutionalYellow.withValues(alpha: 0.22),
                    AppColors.institutionalYellow.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
          // Ambient light orb 2 (bottom-left blue light)
          Positioned(
            bottom: -35,
            left: -35,
            child: Container(
              width: 130,
              height: 130,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.primaryBlueLight.withValues(alpha: 0.35),
                    AppColors.primaryBlueLight.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.of(
                          context,
                        ).surface.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.2),
                          width: 1,
                        ),
                      ),
                      child: const Icon(
                        Icons.inventory_2_outlined,
                        color: AppColors.institutionalYellow,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'CÓDIGO DE ENVÍO',
                            style: TextStyle(
                              color: Color(0xFFB8CEE4),
                              fontSize: AppTextStyles.captionSize,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            code,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: AppTextStyles.headingSize,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Copiar código',
                      onPressed: onCopy,
                      icon: const Icon(Icons.content_copy, color: Colors.white),
                    ),
                  ],
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Divider(color: Colors.white24, height: 1),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.of(
                          context,
                        ).surface.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.25),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.description_outlined,
                            color: AppColors.institutionalYellow,
                            size: 17,
                          ),
                          const SizedBox(width: 7),
                          Text(
                            status,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      'ID #$id',
                      style: const TextStyle(
                        color: Color(0xFFD7E4F1),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _ProgressCard extends StatelessWidget {
  final int currentStep;

  const _ProgressCard({required this.currentStep});

  static const _steps = [
    (
      'Solicitud Creada',
      'La solicitud fue registrada en el sistema de Delivery Express.',
    ),
    (
      'En Almacén Central',
      'Paquete recibido y clasificado para su despacho postal.',
    ),
    (
      'En Tránsito',
      'El envío se encuentra en ruta hacia la ciudad de destino.',
    ),
    ('En Reparto a Domicilio', 'Cartero asignado para la entrega final.'),
    (
      'Entregado con Éxito',
      'El paquete fue recibido conforme por el destinatario.',
    ),
  ];

  @override
  Widget build(BuildContext context) => _DetailCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.route_outlined, color: AppColors.primaryBlue),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Progreso del Envío',
                style: TextStyle(
                  color: AppColors.of(context).primaryBlueDark,
                  fontSize: AppTextStyles.titleSize,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.of(context).surfaceSecondary,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Text(
                'Paso $currentStep de 5',
                style: TextStyle(
                  color: AppColors.of(context).textSecondary,
                  fontSize: AppTextStyles.captionSize,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        ...List.generate(_steps.length, (index) {
          final step = index + 1;
          final complete = step < currentStep;
          final active = step == currentStep;
          final color = complete || active
              ? AppColors.primaryBlue
              : const Color(0xFFE3EAF1);
          return _ProgressStep(
            title: _steps[index].$1,
            icon: [
              DashboardStatus.pendientes,
              DashboardStatus.activas,
              DashboardStatus.transito,
              DashboardStatus.reparto,
              DashboardStatus.entregadas,
            ][index].icon,
            description: _steps[index].$2,
            isLast: index == _steps.length - 1,
            active: active,
            complete: complete,
            color: color,
          );
        }),
      ],
    ),
  );
}

class _ProgressStep extends StatelessWidget {
  final String title;
  final IconData icon;
  final String description;
  final bool isLast;
  final bool active;
  final bool complete;
  final Color color;

  const _ProgressStep({
    required this.title,
    required this.icon,
    required this.description,
    required this.isLast,
    required this.active,
    required this.complete,
    required this.color,
  });

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 42,
          child: Column(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: active
                      ? color
                      : (complete
                            ? AppColors.primaryBlue
                            : const Color(0xFFE7EEF5)),
                  shape: BoxShape.circle,
                  border: active
                      ? Border.all(color: Colors.white, width: 2.5)
                      : null,
                  boxShadow: active
                      ? [
                          BoxShadow(
                            color: color.withValues(alpha: 0.42),
                            blurRadius: 10,
                            spreadRadius: 2,
                          ),
                        ]
                      : complete
                      ? [
                          BoxShadow(
                            color: AppColors.primaryBlue.withValues(
                              alpha: 0.25,
                            ),
                            blurRadius: 6,
                          ),
                        ]
                      : null,
                ),
                child: Icon(
                  icon,
                  color: complete || active
                      ? Colors.white
                      : AppColors.primaryBlue,
                  size: 19,
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    color: stepLineColor(context, active, complete),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 3, bottom: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: active || complete
                        ? AppColors.of(context).primaryBlueDark
                        : AppColors.of(context).textMuted,
                    fontWeight: FontWeight.w700,
                    fontSize: AppTextStyles.bodySize,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: TextStyle(
                    color: active || complete
                        ? AppColors.of(context).textSecondary
                        : AppColors.of(context).textMuted,
                    height: 1.4,
                    fontSize: AppTextStyles.bodySize,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  Color stepLineColor(BuildContext context, bool active, bool complete) =>
      active || complete
      ? AppColors.of(context).borderDark
      : const Color(0xFFE3EAF1);
}

class _RouteCard extends StatelessWidget {
  final String origin;
  final String originAddress;
  final String destination;
  final String destinationAddress;

  const _RouteCard({
    required this.origin,
    required this.originAddress,
    required this.destination,
    required this.destinationAddress,
  });

  @override
  Widget build(BuildContext context) => _DetailCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle(
          title: 'Ruta del Trayecto',
          icon: Icons.map_outlined,
        ),
        const SizedBox(height: 20),
        _RouteStop(
          label: 'ORIGEN / REMITENTE',
          value: origin,
          address: originAddress,
          icon: Icons.radio_button_checked,
          color: AppColors.primaryBlue,
        ),
        const SizedBox(height: 12),
        _RouteStop(
          label: 'DESTINO / ENTREGA',
          value: destination,
          address: destinationAddress,
          icon: Icons.location_on,
          color: AppColors.danger,
        ),
      ],
    ),
  );
}

class _RouteStop extends StatelessWidget {
  final String label;
  final String value;
  final String address;
  final IconData icon;
  final Color color;

  const _RouteStop({
    required this.label,
    required this.value,
    required this.address,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: AppColors.of(context).surfaceSecondary,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppColors.of(context).border),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: AppColors.of(context).textMuted,
                  fontSize: AppTextStyles.captionSize,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                value,
                style: TextStyle(
                  color: AppColors.of(context).textPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: AppTextStyles.bodySize,
                ),
              ),
              if (address.trim().isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  address,
                  style: TextStyle(
                    color: AppColors.of(context).textSecondary,
                    height: 1.35,
                    fontSize: AppTextStyles.captionSize,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    ),
  );
}

class _DetailSection extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<_DetailRow> rows;

  const _DetailSection({
    required this.title,
    required this.icon,
    required this.rows,
  });

  @override
  Widget build(BuildContext context) => _DetailCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(title: title, icon: icon),
        const Divider(height: 25),
        ...rows.map(
          (row) => Padding(
            padding: const EdgeInsets.only(bottom: 13),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 2,
                  child: Text(
                    row.label,
                    style: TextStyle(
                      color: AppColors.of(context).textSecondary,
                      fontSize: AppTextStyles.bodySize,
                      height: 1.4,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 3,
                  child: Text(
                    row.value,
                    style: TextStyle(
                      color: AppColors.of(context).textPrimary,
                      fontSize: AppTextStyles.bodySize,
                      fontWeight: FontWeight.w600,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

class _DetailCard extends StatelessWidget {
  final Widget child;

  const _DetailCard({required this.child});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: AppColors.of(context).surface,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: AppColors.of(context).border, width: 1.1),
      boxShadow: [
        BoxShadow(
          color: AppColors.primaryBlueDark.withValues(alpha: 0.05),
          blurRadius: 16,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: child,
  );
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final IconData icon;

  const _SectionTitle({required this.title, required this.icon});

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        padding: const EdgeInsets.all(9),
        decoration: BoxDecoration(
          color: AppColors.of(context).surfaceSecondary,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: AppColors.primaryBlue, size: 21),
      ),
      const SizedBox(width: 10),
      Text(
        title,
        style: TextStyle(
          color: AppColors.of(context).primaryBlueDark,
          fontWeight: FontWeight.w700,
          fontSize: AppTextStyles.bodyLargeSize,
        ),
      ),
    ],
  );
}

class _DetailRow {
  final String label;
  final String value;

  const _DetailRow(this.label, this.value);
}

String _orNotSpecified(String value) =>
    value.trim().isEmpty ? 'No especificado' : value;

String _formatDate(DateTime value) {
  final local = value.toLocal();
  final date =
      '${local.day.toString().padLeft(2, '0')}/${local.month.toString().padLeft(2, '0')}/${local.year}';
  final time =
      '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
  return '$date $time';
}
