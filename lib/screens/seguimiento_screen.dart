import '../widgets/client_page_layout.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../exceptions/app_exception.dart';
import '../models/paquete_evento_model.dart';
import '../models/solicitud_model.dart';
import '../providers/auth_provider.dart';
import '../providers/paquete_eventos_repository_provider.dart';
import '../providers/solicitud_repository_provider.dart';
import '../repositories/solicitud_repository.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/empty_state_widget.dart';
import '../widgets/moto_loader.dart';
import '../widgets/press_scale_animation.dart';
import '../widgets/shipment_status.dart';
import '../widgets/status_filter_bar.dart';
import '../widgets/dashboard_status.dart';
import 'solicitud_detail_screen.dart';

class SeguimientoScreen extends ConsumerStatefulWidget {
  const SeguimientoScreen({super.key});

  @override
  ConsumerState<SeguimientoScreen> createState() => _SeguimientoScreenState();
}

class _SeguimientoScreenState extends ConsumerState<SeguimientoScreen> {
  final TextEditingController _searchController = TextEditingController();
  bool _loading = true;
  String? _eventsUnavailableMessage;
  String? _error;
  List<_PaqueteSeguimiento> _paquetes = const [];
  String _selectedFilter =
      'todos'; // todos, transito, reparto, entregado, pendiente

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() => setState(() {}));
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final clienteId = ref.read(authProvider).user?.id.toString() ?? '';
    if (clienteId.isEmpty) {
      setState(() {
        _loading = false;
        _error = 'No se pudo identificar al cliente.';
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
      _eventsUnavailableMessage = null;
    });

    try {
      final solicitudes = await ref
          .read(solicitudRepositoryProvider)
          .obtenerTodasSolicitudesCliente(clienteId);
      if (!mounted) return;
      setState(() {
        _paquetes = solicitudes
            .map(
              (solicitud) =>
                  _PaqueteSeguimiento(solicitud: solicitud, eventos: const []),
            )
            .toList(growable: false);
        _loading = false;
      });

      try {
        final eventos = await ref
            .read(paqueteEventosRepositoryProvider)
            .obtenerEventos();
        final paquetes = solicitudes
            .map((solicitud) {
              final eventosPropios = eventos
                  .where((evento) => evento.perteneceASolicitud(solicitud))
                  .toList();
              eventosPropios.sort(_compareEventsNewestFirst);
              return _PaqueteSeguimiento(
                solicitud: solicitud,
                eventos: eventosPropios,
              );
            })
            .toList(growable: false);

        if (!mounted) return;
        setState(() => _paquetes = paquetes);
      } catch (error) {
        if (!mounted) return;
        setState(() => _eventsUnavailableMessage = mapException(error).message);
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = mapException(error).message;
        _loading = false;
      });
    }
  }

  int _compareEventsNewestFirst(
    PaqueteEventoModel first,
    PaqueteEventoModel second,
  ) {
    final firstDate = first.fecha ?? DateTime.fromMillisecondsSinceEpoch(0);
    final secondDate = second.fecha ?? DateTime.fromMillisecondsSinceEpoch(0);
    return secondDate.compareTo(firstDate);
  }

  List<_PaqueteSeguimiento> get _filteredPaquetes {
    final query = _searchController.text.trim().toLowerCase();
    return _paquetes.where((item) {
      final solicitud = item.solicitud;
      final matchesQuery =
          query.isEmpty ||
          solicitud.codigoSolicitud.toLowerCase().contains(query) ||
          solicitud.barcode.toLowerCase().contains(query) ||
          solicitud.id.toString().contains(query) ||
          solicitud.nombreDestinatario.toLowerCase().contains(query) ||
          solicitud.destinoNombre.toLowerCase().contains(query);

      if (!matchesQuery) return false;

      final cat = SolicitudEstadoMapping.categoria(item.estadoActual);
      switch (_selectedFilter) {
        case 'transito':
          return cat == EstadoSolicitud.transito ||
              cat == EstadoSolicitud.almacen ||
              cat == EstadoSolicitud.recibido;
        case 'reparto':
          return cat == EstadoSolicitud.cartero ||
              cat == EstadoSolicitud.ventanilla;
        case 'entregado':
          return cat == EstadoSolicitud.entregado;
        case 'pendiente':
          return cat == EstadoSolicitud.solicitudEnviada;
        default:
          return true;
      }
    }).toList();
  }

  void _copyToClipboard(String code) {
    Clipboard.setData(ClipboardData(text: code));
    HapticFeedback.lightImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(
              Icons.check_circle_rounded,
              color: Colors.white,
              size: 18,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Código "$code" copiado al portapapeles',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        backgroundColor: AppColors.primaryBlueDark,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(
        child: MotoLoader(
          message: 'Cargando envíos y eventos',
          subtitle: 'Rastreando paquetes en tiempo real...',
        ),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.dangerLight,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.cloud_off_rounded,
                  color: AppColors.danger,
                  size: 38,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.of(context).primaryBlueDark,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 16),
              PressScaleAnimation(
                child: ElevatedButton.icon(
                  onPressed: _load,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Reintentar'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final filteredList = _filteredPaquetes;
    final inTransitCount = _paquetes.where((p) {
      final c = SolicitudEstadoMapping.categoria(p.estadoActual);
      return c == EstadoSolicitud.transito ||
          c == EstadoSolicitud.almacen ||
          c == EstadoSolicitud.recibido;
    }).length;
    final outForDeliveryCount = _paquetes.where((p) {
      final c = SolicitudEstadoMapping.categoria(p.estadoActual);
      return c == EstadoSolicitud.cartero || c == EstadoSolicitud.ventanilla;
    }).length;
    final deliveredCount = _paquetes.where((p) {
      return SolicitudEstadoMapping.categoria(p.estadoActual) ==
          EstadoSolicitud.entregado;
    }).length;
    final pendingCount = _paquetes.where((p) {
      return SolicitudEstadoMapping.categoria(p.estadoActual) ==
          EstadoSolicitud.solicitudEnviada;
    }).length;

    return RefreshIndicator(
      backgroundColor: AppColors.of(context).background,
      color: AppColors.primaryBlue,
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          16,
          16 + ClientPageLayout.topInsetOf(context),
          16,
          32,
        ),
        children: [
          if (_eventsUnavailableMessage != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.institutionalYellow.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.institutionalYellow.withValues(alpha: 0.55),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    color: AppColors.primaryBlueDark,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'No se pudo cargar el historial de eventos: $_eventsUnavailableMessage. Se muestran los estados disponibles de tus envíos.',
                      style: TextStyle(
                        color: AppColors.of(context).primaryBlueDark,
                        fontSize: AppTextStyles.captionSize,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Reintentar',
                    onPressed: _load,
                    icon: const Icon(
                      Icons.refresh_rounded,
                      color: AppColors.primaryBlueDark,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          // Banner animado de estado del flujo de seguimiento
          Container(
            decoration: BoxDecoration(
              gradient: AppColors.yellowAccentGradient,
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: AppColors.borderYellow.withValues(alpha: 0.23),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: Stack(
                children: [
                  // Luz suave en la esquina inferior del degradado.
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
                            Colors.white.withValues(alpha: 0.22),
                            Colors.white.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 20,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: AppColors.of(
                                        context,
                                      ).surface.withValues(alpha: 0.16),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: Colors.white.withValues(
                                          alpha: 0.2,
                                        ),
                                        width: 1,
                                      ),
                                    ),
                                    child: const Icon(
                                      Icons.radar_rounded,
                                      color: AppColors.primaryBlueDark,
                                      size: 22,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  const Expanded(
                                    child: Text(
                                      'Rastreo en Tiempo Real',
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: AppColors.primaryBlueDark,
                                        fontSize: AppTextStyles.titleSize,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -0.3,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton(
                              tooltip: 'Actualizar',
                              onPressed: () {
                                HapticFeedback.lightImpact();
                                _load();
                              },
                              icon: const Icon(
                                Icons.refresh_rounded,
                                color: AppColors.primaryBlueDark,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Monitorea el trayecto de cada paquete desde el origen hasta su entrega.',
                          style: TextStyle(
                            color: AppColors.primaryBlueDark,
                            fontSize: AppTextStyles.captionSize,
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: 18),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final filters = [
                              (
                                'Todos',
                                'todos',
                                '${_paquetes.length}',
                                DashboardStatus.activas.icon,
                                DashboardStatus.activas.cardAccent,
                              ),
                              (
                                'Pendientes',
                                'pendiente',
                                '$pendingCount',
                                DashboardStatus.pendientes.icon,
                                DashboardStatus.pendientes.cardAccent,
                              ),
                              (
                                'En ruta',
                                'transito',
                                '$inTransitCount',
                                DashboardStatus.transito.icon,
                                DashboardStatus.transito.cardAccent,
                              ),
                              (
                                'En reparto',
                                'reparto',
                                '$outForDeliveryCount',
                                DashboardStatus.reparto.icon,
                                DashboardStatus.reparto.cardAccent,
                              ),
                              (
                                'Entregados',
                                'entregado',
                                '$deliveredCount',
                                DashboardStatus.entregadas.icon,
                                DashboardStatus.entregadas.cardAccent,
                              ),
                            ];
                            return StatusFilterBar(
                              selectedKey: _selectedFilter,
                              onChanged: (value) =>
                                  setState(() => _selectedFilter = value),
                              options: [
                                for (final filter in filters)
                                  StatusFilterOption(
                                    label: filter.$1,
                                    value: filter.$2,
                                    count: filter.$3,
                                    icon: filter.$4,
                                    color: filter.$5,
                                  ),
                              ],
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 18),

          // Barra de búsqueda interactiva
          Container(
            decoration: BoxDecoration(
              color: AppColors.of(context).surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.of(context).border,
                width: 1.1,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primaryBlueDark.withValues(alpha: 0.05),
                  blurRadius: 14,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                border: InputBorder.none,
                filled: false,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                hintText: 'Buscar por código, destino o destinatario...',
                hintStyle: TextStyle(
                  color: AppColors.of(context).textMuted,
                  fontSize: AppTextStyles.bodySize,
                ),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: AppColors.primaryBlue,
                ),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: Icon(
                          Icons.clear_rounded,
                          size: 18,
                          color: AppColors.of(context).textMuted,
                        ),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                        },
                      )
                    : null,
              ),
            ),
          ),

          const SizedBox(height: 18),

          if (filteredList.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 24),
              child: EmptyStateWidget(
                icon: Icons.search_off_rounded,
                message: _searchController.text.isNotEmpty
                    ? 'No se encontraron envíos que coincidan con tu búsqueda.'
                    : 'No tienes envíos registrados en esta categoría.',
              ),
            )
          else
            ...filteredList.asMap().entries.map((entry) {
              final index = entry.key;
              final paquete = entry.value;
              final delayMs = (index * 45).clamp(0, 300);
              return TweenAnimationBuilder<double>(
                key: ValueKey('tracking_anim_${paquete.solicitud.id}'),
                tween: Tween<double>(begin: 0.0, end: 1.0),
                duration: Duration(milliseconds: 300 + delayMs),
                curve: Curves.easeOutCubic,
                builder: (context, value, child) {
                  return Opacity(
                    opacity: value,
                    child: Transform.translate(
                      offset: Offset(0, 16 * (1 - value)),
                      child: child,
                    ),
                  );
                },
                child: _PaqueteSeguimientoCard(
                  key: ValueKey(paquete.solicitud.id),
                  paquete: paquete,
                  onCopyCode: _copyToClipboard,
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _PaqueteSeguimiento {
  final SolicitudModel solicitud;
  final List<PaqueteEventoModel> eventos;

  const _PaqueteSeguimiento({required this.solicitud, required this.eventos});

  String get estadoActual {
    if (solicitud.estado.trim().isNotEmpty &&
        SolicitudEstadoMapping.categoria(solicitud.estado) !=
            EstadoSolicitud.desconocido) {
      return solicitud.estado;
    }
    if (eventos.isNotEmpty) {
      final evName = eventos.first.nombre.trim();
      if (evName.isNotEmpty &&
          SolicitudEstadoMapping.categoria(evName) !=
              EstadoSolicitud.desconocido) {
        return evName;
      }
    }
    return solicitud.estado.isNotEmpty ? solicitud.estado : 'En proceso';
  }
}

/// Tarjeta compacta de seguimiento con el estado y la ruta del envío.
class _PaqueteSeguimientoCard extends StatefulWidget {
  final _PaqueteSeguimiento paquete;
  final ValueChanged<String> onCopyCode;

  const _PaqueteSeguimientoCard({
    super.key,
    required this.paquete,
    required this.onCopyCode,
  });

  @override
  State<_PaqueteSeguimientoCard> createState() =>
      _PaqueteSeguimientoCardState();
}

class _PaqueteSeguimientoCardState extends State<_PaqueteSeguimientoCard> {
  bool _expanded = false;

  int _calculateStep(String status) {
    switch (SolicitudEstadoMapping.categoria(status)) {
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
        return 2;
    }
  }

  @override
  Widget build(BuildContext context) {
    final solicitud = widget.paquete.solicitud;
    final estado = widget.paquete.estadoActual;
    final statusColor = ShipmentStatus.color(estado);
    final codigo = solicitud.codigoSolicitud.isNotEmpty
        ? solicitud.codigoSolicitud
        : 'BO-${solicitud.id}';
    final currentStep = _calculateStep(estado);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: AppColors.of(context).surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.of(context).border, width: 1.1),
        boxShadow: [
          BoxShadow(
            color: statusColor.withValues(alpha: 0.12),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
          BoxShadow(
            color: AppColors.primaryBlueDark.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(left: BorderSide(color: statusColor, width: 4.5)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Barra superior de estado
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.06),
                  border: Border(
                    bottom: BorderSide(
                      color: statusColor.withValues(alpha: 0.15),
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        ShipmentStatus.icon(estado),
                        color: AppColors.primaryBlue,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  codigo,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: AppColors.of(
                                      context,
                                    ).primaryBlueDark,
                                    fontSize: AppTextStyles.bodySize,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              PressScaleAnimation(
                                minScale: 0.88,
                                child: IconButton(
                                  icon: const Icon(
                                    Icons.copy_rounded,
                                    size: 15,
                                    color: AppColors.primaryBlue,
                                  ),
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                  tooltip: 'Copiar código',
                                  onPressed: () => widget.onCopyCode(codigo),
                                ),
                              ),
                            ],
                          ),
                          Text(
                            solicitud.descripcionPaquete.isNotEmpty
                                ? solicitud.descripcionPaquete
                                : 'Paquete postal express',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppColors.of(context).textSecondary,
                              fontSize: AppTextStyles.captionSize,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 120),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: statusColor,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: statusColor.withValues(alpha: 0.35),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Text(
                          ShipmentStatus.label(estado),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: AppTextStyles.captionSize,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Stepper visual animado de 5 etapas
                    _CompactTrackingStepper(
                      currentStep: currentStep,
                      accentColor: statusColor,
                    ),

                    const SizedBox(height: 16),

                    // Trayectoria Origen -> Destino
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.of(context).surfaceSecondary,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.of(context).border),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.radio_button_checked_rounded,
                                  color: AppColors.primaryBlue,
                                  size: 16,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'ORIGEN',
                                        style: TextStyle(
                                          fontSize: AppTextStyles.captionSize,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.of(
                                            context,
                                          ).textMuted,
                                        ),
                                      ),
                                      Text(
                                        solicitud.origen.isNotEmpty
                                            ? solicitud.origen
                                            : 'Remitente',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: AppTextStyles.captionSize,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.of(
                                            context,
                                          ).textPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 8),
                            child: Icon(
                              Icons.arrow_forward_rounded,
                              color: AppColors.primaryBlueLight,
                              size: 18,
                            ),
                          ),
                          Expanded(
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.location_on_rounded,
                                  color: AppColors.danger,
                                  size: 16,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'DESTINO',
                                        style: TextStyle(
                                          fontSize: AppTextStyles.captionSize,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.of(
                                            context,
                                          ).textMuted,
                                        ),
                                      ),
                                      Text(
                                        solicitud.destinoNombre.isNotEmpty
                                            ? solicitud.destinoNombre
                                            : (solicitud.destino.isNotEmpty
                                                  ? solicitud.destino
                                                  : 'Destinatario'),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: AppTextStyles.captionSize,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.of(
                                            context,
                                          ).textPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Última actualización registrada
                    if (widget.paquete.eventos.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.infoLight.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.info.withValues(alpha: 0.15),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.update_rounded,
                              size: 16,
                              color: AppColors.primaryBlue,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    widget
                                            .paquete
                                            .eventos
                                            .first
                                            .nombre
                                            .isNotEmpty
                                        ? widget.paquete.eventos.first.nombre
                                        : 'Última actualización',
                                    style: TextStyle(
                                      fontSize: AppTextStyles.captionSize,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.of(
                                        context,
                                      ).primaryBlueDark,
                                    ),
                                  ),
                                  if (widget.paquete.eventos.first.fecha !=
                                      null)
                                    Text(
                                      _formatDate(
                                        widget.paquete.eventos.first.fecha!,
                                      ),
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
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 14),

                    // Acciones: Desplegar timeline completo y ver detalle
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      runSpacing: 8,
                      children: [
                        if (widget.paquete.eventos.isNotEmpty)
                          PressScaleAnimation(
                            minScale: 0.95,
                            child: TextButton.icon(
                              onPressed: () {
                                HapticFeedback.selectionClick();
                                setState(() => _expanded = !_expanded);
                              },
                              icon: AnimatedRotation(
                                turns: _expanded ? 0.5 : 0.0,
                                duration: const Duration(milliseconds: 180),
                                child: const Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  size: 18,
                                ),
                              ),
                              label: Text(
                                _expanded
                                    ? 'Ocultar historial'
                                    : 'Historial (${widget.paquete.eventos.length})',
                                style: const TextStyle(
                                  fontSize: AppTextStyles.captionSize,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          )
                        else
                          const SizedBox.shrink(),
                        PressScaleAnimation(
                          child: ElevatedButton.icon(
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => SolicitudDetailScreen(
                                    solicitud: solicitud,
                                  ),
                                ),
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.institutionalYellow,
                              foregroundColor: AppColors.primaryBlueDark,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 9,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              elevation: 1,
                            ),
                            icon: const Icon(
                              Icons.arrow_forward_rounded,
                              size: 15,
                            ),
                            label: const Text(
                              'Ver Detalle',
                              style: TextStyle(
                                fontSize: AppTextStyles.captionSize,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),

                    // Timeline expandible animado
                    AnimatedCrossFade(
                      firstChild: const SizedBox.shrink(),
                      secondChild: widget.paquete.eventos.isEmpty
                          ? const SizedBox.shrink()
                          : Container(
                              margin: const EdgeInsets.only(top: 12),
                              padding: const EdgeInsets.only(top: 12),
                              decoration: BoxDecoration(
                                border: Border(
                                  top: BorderSide(
                                    color: AppColors.of(context).border,
                                    width: 1,
                                  ),
                                ),
                              ),
                              child: Column(
                                children: widget.paquete.eventos
                                    .asMap()
                                    .entries
                                    .map(
                                      (entry) => _EventoTimelineRow(
                                        evento: entry.value,
                                        isLast:
                                            entry.key ==
                                            widget.paquete.eventos.length - 1,
                                      ),
                                    )
                                    .toList(),
                              ),
                            ),
                      crossFadeState: _expanded
                          ? CrossFadeState.showSecond
                          : CrossFadeState.showFirst,
                      duration: const Duration(milliseconds: 180),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Stepper horizontal compacto con indicador de avance
class _CompactTrackingStepper extends StatelessWidget {
  final int currentStep; // 1 a 5
  final Color accentColor;

  const _CompactTrackingStepper({
    required this.currentStep,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    const steps = ['Registro', 'Almacén', 'Tránsito', 'Reparto', 'Entrega'];

    return Column(
      children: [
        Row(
          children: List.generate(5, (index) {
            final stepNum = index + 1;
            final isCompleted = stepNum < currentStep;
            final isCurrent = stepNum == currentStep;

            return Expanded(
              child: Row(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: isCompleted
                          ? AppColors.success
                          : (isCurrent ? accentColor : const Color(0xFFE2EAF4)),
                      shape: BoxShape.circle,
                      border: isCurrent
                          ? Border.all(color: Colors.white, width: 2)
                          : null,
                      boxShadow: isCurrent
                          ? [
                              BoxShadow(
                                color: accentColor.withValues(alpha: 0.42),
                                blurRadius: 8,
                                spreadRadius: 1.5,
                              ),
                            ]
                          : isCompleted
                          ? [
                              BoxShadow(
                                color: AppColors.success.withValues(
                                  alpha: 0.28,
                                ),
                                blurRadius: 6,
                              ),
                            ]
                          : null,
                    ),
                    child: Center(
                      child: isCompleted
                          ? const Icon(
                              Icons.check_rounded,
                              size: 14,
                              color: Colors.white,
                            )
                          : Text(
                              '$stepNum',
                              style: TextStyle(
                                fontSize: AppTextStyles.captionSize,
                                fontWeight: FontWeight.w800,
                                color: isCurrent
                                    ? Colors.white
                                    : AppColors.of(context).textMuted,
                              ),
                            ),
                    ),
                  ),
                  if (index < 4)
                    Expanded(
                      child: Container(
                        height: 3.5,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: BoxDecoration(
                          color: stepNum < currentStep
                              ? AppColors.success
                              : (stepNum == currentStep
                                    ? accentColor.withValues(alpha: 0.45)
                                    : const Color(0xFFE2EAF4)),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                ],
              ),
            );
          }),
        ),
        const SizedBox(height: 7),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(5, (index) {
            final isCurrent = index + 1 == currentStep;
            return Expanded(
              child: Text(
                steps[index],
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: AppTextStyles.captionSize,
                  fontWeight: isCurrent ? FontWeight.w800 : FontWeight.w600,
                  color: isCurrent
                      ? AppColors.of(context).primaryBlueDark
                      : AppColors.of(context).textMuted,
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}

class _EventoTimelineRow extends StatelessWidget {
  final PaqueteEventoModel evento;
  final bool isLast;

  const _EventoTimelineRow({required this.evento, required this.isLast});

  @override
  Widget build(BuildContext context) {
    final title = evento.nombre.isNotEmpty ? evento.nombre : 'Actualización';
    final detail = evento.detalle == title ? '' : evento.detalle;
    final eventColor = ShipmentStatus.color(evento.nombre);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 24,
            child: Column(
              children: [
                Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: eventColor,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: eventColor.withValues(alpha: 0.45),
                        blurRadius: 7,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: AppColors.of(
                        context,
                      ).borderDark.withValues(alpha: 0.35),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: TextStyle(
                            color: AppColors.of(context).textPrimary,
                            fontSize: AppTextStyles.bodySize,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: eventColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          ShipmentStatus.label(evento.nombre),
                          style: TextStyle(
                            color: eventColor,
                            fontSize: AppTextStyles.captionSize,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (detail.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      detail,
                      style: TextStyle(
                        color: AppColors.of(context).textSecondary,
                        fontSize: AppTextStyles.captionSize,
                        height: 1.3,
                      ),
                    ),
                  ],
                  if (evento.fecha != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      _formatDate(evento.fecha!),
                      style: TextStyle(
                        color: AppColors.of(context).textMuted,
                        fontSize: AppTextStyles.captionSize,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _formatDate(DateTime date) {
  final local = date.toLocal();
  return '${local.day.toString().padLeft(2, '0')}/${local.month.toString().padLeft(2, '0')}/${local.year} ${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
}
