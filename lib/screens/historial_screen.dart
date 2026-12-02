import '../widgets/client_page_layout.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/solicitud_model.dart';
import '../providers/auth_provider.dart';
import '../providers/historial_provider.dart';
import '../providers/view_state.dart';
import '../services/comprobante_pdf_service.dart';
import '../services/history_filter.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/empty_state_widget.dart';
import '../widgets/error_state_widget.dart';
import '../widgets/loading_skeleton.dart';
import '../widgets/press_scale_animation.dart';
import '../widgets/shipment_status.dart';
import '../widgets/status_filter_bar.dart';
import 'solicitud_detail_screen.dart';

class HistorialScreen extends ConsumerStatefulWidget {
  final VoidCallback? onCreateRequest;

  const HistorialScreen({super.key, this.onCreateRequest});

  @override
  ConsumerState<HistorialScreen> createState() => _HistorialScreenState();
}

class _HistorialScreenState extends ConsumerState<HistorialScreen> {
  final _searchController = TextEditingController();
  String _selectedFilter = 'Todos';
  String _selectedDepartment = 'Todos';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<SolicitudModel> _filteredSolicitudes(List<SolicitudModel> solicitudes) {
    return filterHistory(
      solicitudes,
      query: _searchController.text,
      statusFilter: _selectedFilter,
      departmentFilter: _selectedDepartment,
    );
  }

  @override
  Widget build(BuildContext context) {
    final historialState = ref.watch(historialProvider);
    final clienteId = ref.watch(authProvider).user?.id.toString() ?? '';
    final viewState = historialState.viewState;
    final solicitudes = viewState is ViewStateSuccess<List<SolicitudModel>>
        ? _filteredSolicitudes(viewState.data)
        : const <SolicitudModel>[];

    return RefreshIndicator(
      backgroundColor: AppColors.of(context).background,
      onRefresh: () =>
          ref.read(historialProvider.notifier).loadHistorial(clienteId),
      child: _buildContent(historialState, solicitudes, clienteId),
    );
  }

  Widget _buildContent(
    HistorialState historialState,
    List<SolicitudModel> solicitudes,
    String clienteId,
  ) {
    final viewState = historialState.viewState;
    if (viewState is ViewStateLoading<List<SolicitudModel>>) {
      return const HistoryLoadingSkeleton();
    }

    if (viewState is ViewStateError<List<SolicitudModel>>) {
      return ErrorStateWidget(
        message: viewState.message,
        errorType: viewState.errorType,
        onRetry: () =>
            ref.read(historialProvider.notifier).loadHistorial(clienteId),
      );
    }

    if (viewState is ViewStateEmpty<List<SolicitudModel>>) {
      return EmptyStateWidget(
        icon: Icons.inventory_2_outlined,
        message: 'Aún no tienes solicitudes registradas',
        actionLabel: 'Crear tu primera solicitud',
        onAction: widget.onCreateRequest,
      );
    }

    if (viewState is! ViewStateSuccess<List<SolicitudModel>>) {
      return ErrorStateWidget(
        message: 'Toca para cargar el historial.',
        onRetry: () =>
            ref.read(historialProvider.notifier).loadHistorial(clienteId),
      );
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        14,
        12 + ClientPageLayout.topInsetOf(context),
        14,
        24,
      ),
      children: [
        _buildFiltersCard(viewState.data.length),
        const SizedBox(height: 12),
        _HistorySearchField(
          searchController: _searchController,
          onSearchChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 14),
        if (historialState.isOfflineCache &&
            historialState.cacheUpdatedAt != null) ...[
          _OfflineCacheBanner(updatedAt: historialState.cacheUpdatedAt!),
          const SizedBox(height: 12),
        ],
        const SizedBox(height: 10),
        Container(
          height: 38,
          decoration: BoxDecoration(
            color: AppColors.of(context).surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.of(context).border),
          ),
          child: Center(
            child: Text(
              '${solicitudes.length} ${solicitudes.length == 1 ? 'registro encontrado' : 'registros encontrados'}',
              style: TextStyle(
                color: AppColors.of(context).textSecondary,
                fontSize: AppTextStyles.captionSize,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        if (solicitudes.isEmpty)
          Padding(
            padding: EdgeInsets.only(top: 34),
            child: Center(
              child: Text(
                'No hay envíos que coincidan con la búsqueda.',
                style: TextStyle(
                  color: AppColors.of(context).primaryBlueDark,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          )
        else
          ...solicitudes.asMap().entries.map(
            (entry) => TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.0, end: 1.0),
              duration: Duration(
                milliseconds: 240 + (entry.key * 30).clamp(0, 300),
              ),
              curve: Curves.easeOutCubic,
              builder: (context, value, child) => Opacity(
                opacity: value,
                child: Transform.translate(
                  offset: Offset(0, (1 - value) * 14),
                  child: child,
                ),
              ),
              child: _ShipmentCard(solicitud: entry.value),
            ),
          ),
        if (historialState.hasNextPage)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: PressScaleAnimation(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryBlue.withValues(alpha: 0.3),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ElevatedButton.icon(
                  onPressed: historialState.isLoadingMore
                      ? null
                      : () => ref
                            .read(historialProvider.notifier)
                            .loadMore(clienteId),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: historialState.isLoadingMore
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.expand_more),
                  label: Text(
                    historialState.isLoadingMore ? 'Cargando...' : 'Cargar más',
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildHeader(int count) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Historial de Envíos',
                style: TextStyle(
                  color: AppColors.primaryBlueDark,
                  fontSize: AppTextStyles.headingSize,
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(height: 2),
              Text(
                'Consulta y rastrea todos tus registros',
                style: TextStyle(
                  color: AppColors.primaryBlueDark,
                  fontSize: AppTextStyles.captionSize,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.44),
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: AppColors.borderYellow.withValues(alpha: 0.20),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Text(
            '$count registros',
            style: const TextStyle(
              color: AppColors.primaryBlueDark,
              fontSize: AppTextStyles.captionSize,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFiltersCard(int count) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppColors.yellowAccentGradient,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: AppColors.borderYellow.withValues(alpha: 0.20),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeader(count),
          const SizedBox(height: 18),
          _HistoryToolbar(
            selectedFilter: _selectedFilter,
            selectedDepartment: _selectedDepartment,
            onFilterChanged: (filter) =>
                setState(() => _selectedFilter = filter),
            onDepartmentChanged: (department) =>
                setState(() => _selectedDepartment = department),
          ),
        ],
      ),
    );
  }
}

class _HistorySearchField extends StatelessWidget {
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  const _HistorySearchField({
    required this.searchController,
    required this.onSearchChanged,
  });
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.of(context).surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.of(context).border, width: 1.1),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryBlueDark.withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: TextField(
        controller: searchController,
        onChanged: onSearchChanged,
        style: TextStyle(
          color: AppColors.of(context).textPrimary,
          fontSize: AppTextStyles.bodySize,
        ),
        decoration: InputDecoration(
          hintText: 'Buscar por guía o destinatario...',
          hintStyle: TextStyle(
            color: AppColors.of(context).textMuted,
            fontSize: AppTextStyles.bodySize,
          ),
          prefixIcon: Icon(
            Icons.search,
            color: AppColors.primaryBlue,
            size: 20,
          ),
          border: InputBorder.none,
          filled: false,
          contentPadding: EdgeInsets.symmetric(vertical: 13, horizontal: 14),
        ),
      ),
    );
  }
}

class _HistoryToolbar extends StatelessWidget {
  final String selectedFilter;
  final String selectedDepartment;
  final ValueChanged<String> onFilterChanged;
  final ValueChanged<String> onDepartmentChanged;

  const _HistoryToolbar({
    required this.selectedFilter,
    required this.selectedDepartment,
    required this.onFilterChanged,
    required this.onDepartmentChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'Departamento',
            style: TextStyle(
              color: AppColors.primaryBlueDark,
              fontSize: AppTextStyles.captionSize,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: selectedDepartment,
          isExpanded: true,
          items: historyDepartmentFilters
              .map(
                (department) => DropdownMenuItem<String>(
                  value: department,
                  child: Text(
                    department,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              )
              .toList(growable: false),
          selectedItemBuilder: (context) => historyDepartmentFilters
              .map(
                (department) => Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    department,
                    style: TextStyle(
                      color: AppColors.of(context).primaryBlue,
                      fontSize: AppTextStyles.bodySize,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              )
              .toList(growable: false),
          dropdownColor: AppColors.primaryBlue,
          decoration: InputDecoration(
            filled: true,
            fillColor: AppColors.of(context).surface,
            prefixIcon: const Icon(
              Icons.location_on_outlined,
              color: AppColors.primaryBlue,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColors.of(context).border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColors.of(context).border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: AppColors.primaryBlue,
                width: 2,
              ),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
          ),
          onChanged: (value) {
            if (value != null) onDepartmentChanged(value);
          },
          style: TextStyle(
            color: AppColors.of(context).textPrimary,
            fontSize: AppTextStyles.bodySize,
          ),
        ),
        const SizedBox(height: 10),
        StatusFilterBar(
          selectedKey: selectedFilter,
          onChanged: onFilterChanged,
          options: [
            for (final filter in historyStatusFilters)
              StatusFilterOption(
                value: filter,
                label: filter,
                icon: filter == 'Todos'
                    ? Icons.all_inbox_rounded
                    : ShipmentStatus.icon(filter),
                color: filter == 'Todos'
                    ? AppColors.primaryBlue
                    : ShipmentStatus.color(filter),
              ),
          ],
        ),
      ],
    );
  }
}

class _OfflineCacheBanner extends StatelessWidget {
  final DateTime updatedAt;

  const _OfflineCacheBanner({required this.updatedAt});

  @override
  Widget build(BuildContext context) {
    final local = updatedAt.toLocal();
    final date =
        '${local.day.toString().padLeft(2, '0')}/${local.month.toString().padLeft(2, '0')}/${local.year} '
        '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.of(context).surface,
        borderRadius: BorderRadius.circular(12),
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
          const Icon(Icons.cloud_off_outlined, color: AppColors.amber),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Mostrando datos guardados del $date. Desliza para actualizar.',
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

class _ShipmentAction extends StatelessWidget {
  final String label;
  final String tooltip;
  final Color color;
  final Color foreground;
  final Widget icon;
  final VoidCallback? onPressed;

  const _ShipmentAction({
    required this.label,
    required this.tooltip,
    required this.color,
    this.foreground = Colors.white,
    required this.icon,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final disabledColor = Theme.of(context).colorScheme.onSurface;
    return Tooltip(
      message: tooltip,
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 48,
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: onPressed == null
                    ? disabledColor.withValues(alpha: 0.12)
                    : color,
                shape: BoxShape.circle,
              ),
              child: IconTheme(
                data: IconThemeData(
                  size: 21,
                  color: onPressed == null
                      ? disabledColor.withValues(alpha: 0.38)
                      : foreground,
                ),
                child: icon,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.black,
                fontSize: AppTextStyles.captionSize,
                fontWeight: FontWeight.w600,
                height: 1.25,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShipmentCard extends StatefulWidget {
  final SolicitudModel solicitud;

  const _ShipmentCard({required this.solicitud});

  @override
  State<_ShipmentCard> createState() => _ShipmentCardState();
}

class _ShipmentCardState extends State<_ShipmentCard> {
  bool _sharingReceipt = false;

  Future<void> _shareReceipt(BuildContext buttonContext) async {
    if (_sharingReceipt) return;
    setState(() => _sharingReceipt = true);

    try {
      final renderObject = buttonContext.findRenderObject();
      final sharePositionOrigin = renderObject is RenderBox
          ? renderObject.localToGlobal(Offset.zero) & renderObject.size
          : null;
      await ComprobantePdfService.compartir(
        widget.solicitud,
        sharePositionOrigin: sharePositionOrigin,
      );
    } on Exception catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se pudo compartir el comprobante: $error'),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _sharingReceipt = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final solicitud = widget.solicitud;
    final statusColor = ShipmentStatus.color(solicitud.estado);
    return PressScaleAnimation(
      minScale: 0.985,
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: AppColors.of(context).surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.of(context).border),
          boxShadow: [
            BoxShadow(
              color: statusColor.withValues(alpha: 0.10),
              blurRadius: 18,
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
          child: Stack(
            children: [
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          SolicitudDetailScreen(solicitud: solicitud),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(7),
                              decoration: BoxDecoration(
                                color: statusColor.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(
                                ShipmentStatus.icon(solicitud.estado),
                                color: AppColors.primaryBlue,
                                size: 16,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'BO-${solicitud.id}',
                                style: TextStyle(
                                  color: AppColors.of(context).primaryBlueDark,
                                  fontSize: AppTextStyles.bodySize,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            _StatusBadge(
                              label: ShipmentStatus.label(solicitud.estado),
                              color: statusColor,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Padding(
                          padding: const EdgeInsets.only(left: 36),
                          child: Text(
                            _formatDate(solicitud.fechaCreacion),
                            style: TextStyle(
                              color: AppColors.of(context).textMuted,
                              fontSize: AppTextStyles.captionSize,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.of(context).surfaceSecondary,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: AppColors.of(context).border,
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.location_on,
                                color: AppColors.primaryBlue,
                                size: 15,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: _RouteText(text: solicitud.origen),
                              ),
                              const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 4),
                                child: Icon(
                                  Icons.arrow_forward,
                                  color: AppColors.primaryBlueLight,
                                  size: 14,
                                ),
                              ),
                              const Icon(
                                Icons.flight_takeoff,
                                color: AppColors.primaryBlue,
                                size: 15,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: _RouteText(
                                  text: solicitud.destino,
                                  end: true,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        _InfoLine(
                          icon: Icons.person_outline,
                          label: 'Destinatario:',
                          value: solicitud.destinatario,
                        ),
                        const SizedBox(height: 5),
                        if (solicitud.descripcionPaquete.isNotEmpty) ...[
                          const SizedBox(height: 8),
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
                        const SizedBox(height: 12),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: _ShipmentAction(
                                label: 'Seguimiento',
                                tooltip: 'Ver detalle y seguimiento',
                                color: AppColors.primaryBlue,
                                icon: const Icon(Icons.route_rounded),
                                onPressed: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => SolicitudDetailScreen(
                                      solicitud: solicitud,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: _ShipmentAction(
                                label: 'Descargar',
                                tooltip: 'Descargar comprobante PDF',
                                color: AppColors.institutionalYellow,
                                foreground: AppColors.primaryBlueDark,
                                icon: const Icon(Icons.file_download_rounded),
                                onPressed: () async {
                                  try {
                                    await ComprobantePdfService.descargar(
                                      solicitud,
                                    );
                                  } catch (_) {
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'No se pudo generar el comprobante PDF.',
                                          ),
                                        ),
                                      );
                                    }
                                  }
                                },
                              ),
                            ),
                            Expanded(
                              child: Builder(
                                builder: (buttonContext) => _ShipmentAction(
                                  label: 'Compartir',
                                  tooltip: _sharingReceipt
                                      ? 'Preparando comprobante...'
                                      : 'Compartir comprobante',
                                  color: const Color(0xFF16804A),
                                  icon: _sharingReceipt
                                      ? const SizedBox.square(
                                          dimension: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : Transform.flip(
                                          flipX: true,
                                          child: const Icon(
                                            Icons.reply_rounded,
                                          ),
                                        ),
                                  onPressed: _sharingReceipt
                                      ? null
                                      : () => _shareReceipt(buttonContext),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                child: SizedBox(
                  width: 4.5,
                  child: ColoredBox(color: statusColor),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RouteText extends StatelessWidget {
  final String text;
  final bool end;

  const _RouteText({required this.text, this.end = false});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: end ? TextAlign.right : TextAlign.left,
      style: TextStyle(
        color: AppColors.of(context).textPrimary,
        fontSize: AppTextStyles.captionSize,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoLine({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: AppColors.primaryBlue, size: 14),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            color: AppColors.of(context).textSecondary,
            fontSize: AppTextStyles.captionSize,
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: AppColors.of(context).textPrimary,
              fontSize: AppTextStyles.captionSize,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String label;
  final Color color;

  const _StatusBadge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    final isLive = ShipmentStatus.isLive(label);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.35), width: 1.1),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.15),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isLive)
            Container(
              width: 6,
              height: 6,
              margin: const EdgeInsets.only(right: 5),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color,
                boxShadow: [
                  BoxShadow(
                    color: color.withValues(alpha: 0.6),
                    blurRadius: 4,
                    spreadRadius: 0.5,
                  ),
                ],
              ),
            )
          else ...[
            Icon(
              ShipmentStatus.icon(label),
              color: AppColors.primaryBlue,
              size: 12,
            ),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: AppTextStyles.captionSize,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}

String _formatDate(DateTime date) {
  final local = date.toLocal();
  const months = [
    'ene',
    'feb',
    'mar',
    'abr',
    'may',
    'jun',
    'jul',
    'ago',
    'sep',
    'oct',
    'nov',
    'dic',
  ];
  final hour = local.hour == 0
      ? 12
      : (local.hour > 12 ? local.hour - 12 : local.hour);
  final minute = local.minute.toString().padLeft(2, '0');
  final period = local.hour >= 12 ? 'p. m.' : 'a. m.';
  return '${local.day} ${months[local.month - 1]} ${local.year}, $hour:$minute $period';
}
