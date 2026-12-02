import '../widgets/client_page_layout.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/solicitud_model.dart';
import '../providers/cliente_panel_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/view_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../theme/app_spacing.dart';
import '../widgets/shipment_status.dart';
import '../widgets/banner_card.dart';
import '../widgets/dashboard_status.dart';
import '../widgets/flow_distribution_chart.dart';
import '../widgets/quick_tip_card.dart';
import '../widgets/dashboard_stat_card.dart';
import '../widgets/empty_state_widget.dart';
import '../widgets/error_state_widget.dart';
import '../widgets/loading_skeleton.dart';
import 'solicitud_detail_screen.dart';

class PanelScreen extends ConsumerStatefulWidget {
  final VoidCallback? onCreateRequest;

  const PanelScreen({super.key, this.onCreateRequest});

  @override
  ConsumerState<PanelScreen> createState() => PanelScreenState();
}

class PanelScreenState extends ConsumerState<PanelScreen> {
  final _trackingController = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _trackingController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _showFilteredSolicitudesSheet(
    DashboardStatus status,
    List<SolicitudModel> allSolicitudes,
  ) {
    final filterLabel = status.label;
    final filtered = allSolicitudes
        .where((s) => status.matches(s.estado))
        .toList();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.of(context).surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.35,
        maxChildSize: 0.88,
        expand: false,
        builder: (context, scrollCtrl) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.of(
                      context,
                    ).borderDark.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Envíos: $filterLabel (${filtered.length})',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: AppTextStyles.titleSize,
                        fontWeight: FontWeight.w800,
                        color: AppColors.of(context).primaryBlueDark,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: 'Cerrar envíos',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(sheetContext).pop(),
                  ),
                ],
              ),
              Divider(color: AppColors.of(context).border),
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Text(
                          'No hay solicitudes con este estado.',
                          style: TextStyle(
                            color: AppColors.of(context).textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      )
                    : ListView.separated(
                        controller: scrollCtrl,
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final item = filtered[index];
                          final itemStatusColor = ShipmentStatus.color(
                            item.estado,
                          );
                          return InkWell(
                            onTap: () {
                              Navigator.of(sheetContext).pop();
                              _openSolicitud(item);
                            },
                            borderRadius: BorderRadius.circular(16),
                            child: Container(
                              decoration: BoxDecoration(
                                color: AppColors.of(context).surfaceSecondary,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: AppColors.of(context).border,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: itemStatusColor.withValues(
                                      alpha: 0.08,
                                    ),
                                    blurRadius: 12,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    border: Border(
                                      left: BorderSide(
                                        color: itemStatusColor,
                                        width: 4,
                                      ),
                                    ),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(8),
                                          decoration: BoxDecoration(
                                            color: itemStatusColor.withValues(
                                              alpha: 0.12,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                          ),
                                          child: Icon(
                                            ShipmentStatus.icon(item.estado),
                                            color: AppColors.primaryBlue,
                                            size: 20,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                item.codigoSolicitud.isNotEmpty
                                                    ? item.codigoSolicitud
                                                    : 'BO-${item.id}',
                                                style: TextStyle(
                                                  fontWeight: FontWeight.w800,
                                                  fontSize: AppTextStyles.bodySize,
                                                  color: AppColors.of(
                                                    context,
                                                  ).primaryBlueDark,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                'Destino: ${item.destinoNombre}',
                                                style: TextStyle(
                                                  fontSize: AppTextStyles.captionSize,
                                                  color: AppColors.of(
                                                    context,
                                                  ).textSecondary,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3.5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: itemStatusColor.withValues(
                                              alpha: 0.12,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                          ),
                                          child: Text(
                                            ShipmentStatus.label(item.estado),
                                            style: TextStyle(
                                              color: itemStatusColor,
                                              fontSize: AppTextStyles.captionSize,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Icon(
                                          Icons.arrow_forward_ios_rounded,
                                          size: 13,
                                          color: AppColors.of(
                                            context,
                                          ).textMuted,
                                        ),
                                      ],
                                    ),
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
    );
  }

  void _openSolicitud(SolicitudModel solicitud) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SolicitudDetailScreen(solicitud: solicitud),
      ),
    );
  }

  void _searchSolicitud(String query, List<SolicitudModel> solicitudes) {
    if (query.isEmpty) return;
    final normalizedQuery = query.toLowerCase();
    final solicitud = solicitudes.cast<SolicitudModel?>().firstWhere(
      (item) =>
          item!.codigoSolicitud.toLowerCase() == normalizedQuery ||
          item.id.toString() == query ||
          item.barcode.toLowerCase() == normalizedQuery,
      orElse: () => null,
    );
    if (solicitud != null) {
      _openSolicitud(solicitud);
      return;
    }
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('No se encontró ese envío.')));
  }

  void _showTrackingDialog(List<SolicitudModel> solicitudes) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Rastrear envío'),
        content: TextField(
          autofocus: true,
          controller: _trackingController,
          decoration: const InputDecoration(
            labelText: 'Código de seguimiento',
            hintText: 'Ej: CB-2026-98412',
          ),
          onSubmitted: (value) {
            Navigator.of(dialogContext).pop();
            _searchSolicitud(value.trim(), solicitudes);
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              final query = _trackingController.text.trim();
              Navigator.of(dialogContext).pop();
              _searchSolicitud(query, solicitudes);
            },
            child: const Text('Buscar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final clientePanelState = ref.watch(clientePanelProvider);
    final clienteId = ref.watch(authProvider).user?.id.toString() ?? '';

    return LayoutBuilder(
      builder: (context, constraints) => RefreshIndicator(
        onRefresh: () =>
            ref.read(clientePanelProvider.notifier).cargarDatos(clienteId),
        backgroundColor: AppColors.of(context).background,
        child: Builder(
          builder: (context) {
            final viewState = clientePanelState.viewState;
            if (viewState is ViewStateLoading<ClientePanelData>) {
              return const PanelLoadingSkeleton();
            }
            if (viewState is ViewStateError<ClientePanelData>) {
              return ErrorStateWidget(
                message: viewState.message,
                errorType: viewState.errorType,
                onRetry: () => ref
                    .read(clientePanelProvider.notifier)
                    .cargarDatos(clienteId),
              );
            }
            if (viewState is ViewStateEmpty<ClientePanelData>) {
              return const EmptyStateWidget(
                icon: Icons.insights_outlined,
                message: 'Aún no tienes actividad registrada',
              );
            }
            if (viewState is ViewStateSuccess<ClientePanelData>) {
              final cliente = viewState.data.cliente;
              final resumen = viewState.data.resumen;
              final solicitudes = viewState.data.historial;
              final isMobile = constraints.maxWidth < AppBreakpoints.mobile;
              final statColumns = isMobile ? 2 : 3;
              final totalEnviosCalc =
                  resumen.activas +
                  resumen.entregadas +
                  resumen.canceladas +
                  resumen.otros;

              final detailCards = DashboardStatus.values.map((status) {
                return DashboardStatCard(
                  status: status,
                  value: '${status.count(resumen)}',
                  onTap: () =>
                      _showFilteredSolicitudesSheet(status, solicitudes),
                );
              }).toList();

              final summary = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Center(
                          child: Text(
                            'Resumen de Solicitudes',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.primaryBlue,
                              fontSize: AppTextStyles.headingSize,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Center(
                          child: Text(
                            'Estado de tus trámites y envíos postales activos',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.primaryBlue,
                              fontSize: AppTextStyles.bodySize,
                              height: 1.4,
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        if (viewState.data.resumenError != null)
                          _PanelSectionError(
                            message: viewState.data.resumenError!,
                          ),
                        GridView.count(
                          padding: EdgeInsets.zero,
                          crossAxisCount: statColumns,
                          crossAxisSpacing: 14,
                          mainAxisSpacing: 14,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          mainAxisExtent:
                              154 *
                              MediaQuery.textScalerOf(
                                context,
                              ).scale(1).clamp(1.0, 2.0),
                          children: detailCards,
                        ),
                      ],
                    ),
                  ),
                  // Distribución circular con la paleta de las tarjetas.
                  if (totalEnviosCalc > 0) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primaryBlueDark.withValues(
                              alpha: 0.04,
                            ),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: FlowDistributionChart(resumen: resumen),
                    ),
                  ],
                ],
              );
              return ListView(
                controller: _scrollController,
                padding:
                    EdgeInsets.all(
                      isMobile ? AppSpacing.md : AppSpacing.lg,
                    ).copyWith(
                      top:
                          ClientPageLayout.topInsetOf(context) +
                          (isMobile ? AppSpacing.md : AppSpacing.lg),
                    ),
                children: [
                  BannerCard(
                    userName: cliente.nombreCompleto,
                    onNewRequest: widget.onCreateRequest,
                    onTrackShipment: () => _showTrackingDialog(solicitudes),
                  ),
                  if (clientePanelState.lastVerificationAt != null) ...[
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        'Última verificación: ${_formatLastVerification(clientePanelState.lastVerificationAt!)}',
                        style: TextStyle(
                          color: AppColors.of(context).textSecondary,
                          fontSize: AppTextStyles.captionSize,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  summary,
                  const SizedBox(height: 16),
                  const QuickTipCard(
                    showMascot: false,
                    title: 'Consejo rápido',
                    description:
                        'Puedes crear una nueva solicitud desde la pestaña Crear Solicitud en cualquier momento.',
                  ),
                  if (viewState.data.historialError != null) ...[
                    const SizedBox(height: 12),
                    _PanelSectionError(message: viewState.data.historialError!),
                  ],
                ],
              );
            }
            return ErrorStateWidget(
              message: 'Toca para cargar el panel.',
              onRetry: () => ref
                  .read(clientePanelProvider.notifier)
                  .cargarDatos(clienteId),
            );
          },
        ),
      ),
    );
  }
}

class _PanelSectionError extends StatelessWidget {
  final String message;

  const _PanelSectionError({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.of(context).surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.amber.withValues(alpha: 0.4)),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryBlueDark.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline, color: AppColors.amber, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: AppColors.of(context).textPrimary,
                fontSize: AppTextStyles.captionSize,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _formatLastVerification(DateTime date) {
  final elapsed = DateTime.now().difference(date);
  if (elapsed.inSeconds < 60) return 'ahora';
  if (elapsed.inMinutes == 1) return 'hace 1 minuto';
  return 'hace ${elapsed.inMinutes} minutos';
}
