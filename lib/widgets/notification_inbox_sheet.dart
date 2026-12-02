import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/notification_provider.dart';
import '../services/notification_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'press_scale_animation.dart';
import 'shipment_status.dart';

Future<void> showNotificationInbox({
  required BuildContext context,
  required WidgetRef ref,
  required String clienteId,
  required VoidCallback onOpenTracking,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    elevation: 0,
    builder: (context) => NotificationInboxSheet(
      clienteId: clienteId,
      onOpenTracking: onOpenTracking,
    ),
  );
  ref.invalidate(notificationHistoryProvider(clienteId));
}

class NotificationInboxSheet extends ConsumerStatefulWidget {
  final String clienteId;
  final VoidCallback onOpenTracking;

  const NotificationInboxSheet({
    super.key,
    required this.clienteId,
    required this.onOpenTracking,
  });

  @override
  ConsumerState<NotificationInboxSheet> createState() =>
      _NotificationInboxSheetState();
}

class _NotificationInboxSheetState
    extends ConsumerState<NotificationInboxSheet> {
  String _selectedFilter =
      'todas'; // 'todas', 'no_leidas', 'en_camino', 'entregadas'

  void _copyPackageCode(String code) {
    if (code.isEmpty) return;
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

  Future<void> _confirmClearHistory() async {
    HapticFeedback.heavyImpact();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(Icons.delete_sweep_rounded, color: AppColors.danger, size: 24),
            SizedBox(width: 10),
            Text(
              'Limpiar historial',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: AppTextStyles.titleSize,
                color: AppColors.of(context).primaryBlueDark,
              ),
            ),
          ],
        ),
        content: Text(
          '¿Estás seguro de que deseas eliminar todas las notificaciones? Esta acción no se puede deshacer.',
          style: TextStyle(
            color: AppColors.of(context).textSecondary,
            fontSize: AppTextStyles.bodySize,
            height: 1.4,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Eliminar todo'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await ref
          .read(notificationServiceProvider)
          .clearHistory(widget.clienteId);
      ref.invalidate(notificationHistoryProvider(widget.clienteId));
      HapticFeedback.mediumImpact();
    }
  }

  List<PackageNotification> _filterItems(List<PackageNotification> items) {
    switch (_selectedFilter) {
      case 'no_leidas':
        return items.where((item) => !item.isRead).toList();
      case 'en_camino':
        return items.where((item) {
          final lower = '${item.title} ${item.message}'.toLowerCase();
          return lower.contains('camino') ||
              lower.contains('tránsito') ||
              lower.contains('transito') ||
              lower.contains('almacén') ||
              lower.contains('almacen') ||
              lower.contains('cartero') ||
              lower.contains('ventanilla');
        }).toList();
      case 'entregadas':
        return items.where((item) {
          final lower = '${item.title} ${item.message}'.toLowerCase();
          return lower.contains('recibido') ||
              lower.contains('entregad') ||
              lower.contains('destino');
        }).toList();
      default:
        return items;
    }
  }

  @override
  Widget build(BuildContext context) {
    final history = ref.watch(notificationHistoryProvider(widget.clienteId));
    final unreadCount = history.maybeWhen(
      data: (items) => items.where((item) => !item.isRead).length,
      orElse: () => 0,
    );

    return Container(
      height: MediaQuery.sizeOf(context).height * 0.82,
      decoration: BoxDecoration(
        color: AppColors.of(context).surfaceSecondary,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Asa de arrastre estilizada
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 10, bottom: 4),
                width: 44,
                height: 4.5,
                decoration: BoxDecoration(
                  color: AppColors.of(
                    context,
                  ).borderDark.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),

            // Encabezado de la bandeja
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 12, 12),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppColors.primaryBlue.withValues(alpha: 0.14),
                          AppColors.primaryBlueLight.withValues(alpha: 0.08),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.notifications_active_rounded,
                      color: AppColors.primaryBlue,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Notificaciones',
                          style: TextStyle(
                            color: AppColors.of(context).primaryBlueDark,
                            fontSize: AppTextStyles.headingSize,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          unreadCount == 0
                              ? 'Historial de tus paquetes'
                              : '$unreadCount sin leer',
                          style: TextStyle(
                            color: unreadCount > 0
                                ? AppColors.of(context).primaryBlue
                                : AppColors.of(context).textSecondary,
                            fontSize: AppTextStyles.captionSize,
                            fontWeight: unreadCount > 0
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (unreadCount > 0)
                    IconButton(
                      tooltip: 'Marcar todas como leídas',
                      onPressed: () async {
                        HapticFeedback.mediumImpact();
                        await ref
                            .read(notificationServiceProvider)
                            .markAllRead(widget.clienteId);
                        ref.invalidate(
                          notificationHistoryProvider(widget.clienteId),
                        );
                      },
                      icon: const Icon(Icons.done_all_rounded),
                      color: AppColors.primaryBlue,
                    ),
                  history.maybeWhen(
                    data: (items) => items.isNotEmpty
                        ? IconButton(
                            tooltip: 'Limpiar historial',
                            onPressed: _confirmClearHistory,
                            icon: const Icon(
                              Icons.delete_sweep_outlined,
                              size: 21,
                            ),
                            color: AppColors.of(context).textSecondary,
                          )
                        : const SizedBox.shrink(),
                    orElse: () => const SizedBox.shrink(),
                  ),
                  IconButton(
                    tooltip: 'Cerrar',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                    color: AppColors.of(context).textSecondary,
                  ),
                ],
              ),
            ),

            // Barra de Filtros interactiva
            history.maybeWhen(
              data: (items) {
                if (items.isEmpty) return const SizedBox.shrink();
                final unreadInFilter = items.where((i) => !i.isRead).length;
                return Container(
                  height: 44,
                  margin: const EdgeInsets.only(bottom: 6),
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      _buildFilterChip('Todas', 'todas', items.length),
                      const SizedBox(width: 8),
                      _buildFilterChip(
                        'Sin leer',
                        'no_leidas',
                        unreadInFilter,
                        highlight: unreadInFilter > 0,
                        customColor: AppColors.amber,
                      ),
                      const SizedBox(width: 8),
                      _buildFilterChip(
                        'En camino',
                        'en_camino',
                        null,
                        customColor: ShipmentStatus.color('TRÁNSITO'),
                      ),
                      const SizedBox(width: 8),
                      _buildFilterChip(
                        'Entregadas',
                        'entregadas',
                        null,
                        customColor: ShipmentStatus.color('RECIBIDO'),
                      ),
                    ],
                  ),
                );
              },
              orElse: () => const SizedBox.shrink(),
            ),

            Divider(height: 1, color: AppColors.of(context).border),

            // Contenido de la lista
            Expanded(
              child: history.when(
                loading: () => Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(
                        color: AppColors.primaryBlue,
                        strokeWidth: 2.5,
                      ),
                      SizedBox(height: 12),
                      Text(
                        'Cargando historial...',
                        style: TextStyle(
                          color: AppColors.of(context).textSecondary,
                          fontSize: AppTextStyles.captionSize,
                        ),
                      ),
                    ],
                  ),
                ),
                error: (error, stackTrace) => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.error_outline_rounded,
                          color: AppColors.danger,
                          size: 38,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'No se pudo cargar el historial.',
                          style: TextStyle(
                            color: AppColors.of(context).primaryBlueDark,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextButton.icon(
                          onPressed: () => ref.invalidate(
                            notificationHistoryProvider(widget.clienteId),
                          ),
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text('Reintentar'),
                        ),
                      ],
                    ),
                  ),
                ),
                data: (items) {
                  if (items.isEmpty) {
                    return const _EmptyNotificationHistory();
                  }

                  final filtered = _filterItems(items);

                  if (filtered.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: AppColors.of(context).surface,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.of(context).border,
                                ),
                              ),
                              child: Icon(
                                Icons.filter_alt_off_rounded,
                                size: 36,
                                color: AppColors.of(context).textMuted,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              'Sin notificaciones en esta sección',
                              style: TextStyle(
                                color: AppColors.of(context).primaryBlueDark,
                                fontWeight: FontWeight.w700,
                                fontSize: AppTextStyles.bodySize,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Cambia el filtro para ver tus otras notificaciones.',
                              style: TextStyle(
                                color: AppColors.of(context).textSecondary,
                                fontSize: AppTextStyles.captionSize,
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextButton(
                              onPressed: () =>
                                  setState(() => _selectedFilter = 'todas'),
                              child: const Text('Ver todas'),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(
                      vertical: 10,
                      horizontal: 14,
                    ),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final item = filtered[index];
                      return _AnimatedNotificationCard(
                        key: ValueKey(item.id),
                        item: item,
                        index: index,
                        onTap: () async {
                          HapticFeedback.lightImpact();
                          await ref
                              .read(notificationServiceProvider)
                              .markRead(widget.clienteId, item.id);
                          ref.invalidate(
                            notificationHistoryProvider(widget.clienteId),
                          );
                          if (!context.mounted) return;
                          Navigator.of(context).pop();
                          widget.onOpenTracking();
                        },
                        onCopyCode: () => _copyPackageCode(item.packageCode),
                        onDelete: () async {
                          HapticFeedback.mediumImpact();
                          await ref
                              .read(notificationServiceProvider)
                              .deleteNotification(widget.clienteId, item.id);
                          ref.invalidate(
                            notificationHistoryProvider(widget.clienteId),
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(
    String label,
    String key,
    int? count, {
    bool highlight = false,
    Color? customColor,
  }) {
    final isSelected = _selectedFilter == key;
    final color = customColor ?? AppColors.primaryBlue;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _selectedFilter = key);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected
              ? color
              : (highlight
                    ? const Color(0xFFFEF3C7)
                    : color.withValues(alpha: 0.06)),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? color
                : (highlight
                      ? const Color(0xFFF59E0B)
                      : color.withValues(alpha: 0.28)),
            width: 1.1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: color.withValues(alpha: 0.25),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                color: isSelected
                    ? Colors.white
                    : (highlight
                          ? const Color(0xFFB45309)
                          : AppColors.of(context).textPrimary),
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                fontSize: AppTextStyles.captionSize,
              ),
            ),
            if (count != null && count > 0) ...[
              const SizedBox(width: 5),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 1.5,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? Colors.white.withValues(alpha: 0.25)
                      : (highlight
                            ? const Color(0xFFF59E0B)
                            : AppColors.primaryBlue.withValues(alpha: 0.1)),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(
                    color: isSelected
                        ? Colors.white
                        : (highlight
                              ? Colors.white
                              : AppColors.of(context).primaryBlue),
                    fontWeight: FontWeight.w800,
                    fontSize: AppTextStyles.captionSize,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AnimatedNotificationCard extends StatelessWidget {
  final PackageNotification item;
  final int index;
  final VoidCallback onTap;
  final VoidCallback onCopyCode;
  final VoidCallback onDelete;

  const _AnimatedNotificationCard({
    super.key,
    required this.item,
    required this.index,
    required this.onTap,
    required this.onCopyCode,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final style = _NotificationStyle.from(item.title, item.message);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 240 + (index * 45).clamp(0, 450)),
      curve: Curves.easeOutCubic,
      builder: (context, val, child) {
        return Transform.translate(
          offset: Offset(0, 16 * (1 - val)),
          child: Opacity(opacity: val, child: child),
        );
      },
      child: Dismissible(
        key: ValueKey(item.id),
        direction: DismissDirection.endToStart,
        background: Container(
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
            color: AppColors.danger,
            borderRadius: BorderRadius.circular(16),
          ),
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 20),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.delete_outline_rounded, color: Colors.white, size: 22),
              SizedBox(width: 6),
              Text(
                'Eliminar',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: AppTextStyles.bodySize,
                ),
              ),
            ],
          ),
        ),
        onDismissed: (_) => onDelete(),
        child: PressScaleAnimation(
          minScale: 0.98,
          child: GestureDetector(
            onTap: onTap,
            child: Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: item.isRead
                    ? Colors.white
                    : AppColors.primaryBlue.withValues(alpha: 0.038),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: item.isRead
                      ? AppColors.of(context).border
                      : AppColors.primaryBlue.withValues(alpha: 0.28),
                  width: item.isRead ? 1.0 : 1.3,
                ),
                boxShadow: [
                  BoxShadow(
                    color: item.isRead
                        ? Colors.black.withValues(alpha: 0.025)
                        : AppColors.primaryBlue.withValues(alpha: 0.06),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Barra vertical indicadora de lectura
                      if (!item.isRead)
                        Container(width: 4, color: AppColors.primaryBlue),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Fila de Encabezado: Icono, Título y Tiempo
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: style.backgroundColor,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(
                                      style.icon,
                                      color: AppColors.primaryBlue,
                                      size: 19,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                item.title,
                                                style: TextStyle(
                                                  color: AppColors.of(
                                                    context,
                                                  ).primaryBlueDark,
                                                  fontWeight: item.isRead
                                                      ? FontWeight.w700
                                                      : FontWeight.w800,
                                                  fontSize: AppTextStyles.bodySize,
                                                  letterSpacing: -0.2,
                                                ),
                                              ),
                                            ),
                                            if (!item.isRead)
                                              Container(
                                                width: 8,
                                                height: 8,
                                                margin: const EdgeInsets.only(
                                                  left: 6,
                                                ),
                                                decoration: const BoxDecoration(
                                                  color: AppColors.primaryBlue,
                                                  shape: BoxShape.circle,
                                                ),
                                              ),
                                          ],
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          _formatRelativeTime(item.createdAt),
                                          style: TextStyle(
                                            color: AppColors.of(
                                              context,
                                            ).textMuted,
                                            fontSize: AppTextStyles.captionSize,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 10),

                              // Mensaje descriptivo
                              Text(
                                item.message,
                                style: TextStyle(
                                  color: item.isRead
                                      ? AppColors.of(context).textSecondary
                                      : AppColors.of(context).textPrimary,
                                  fontSize: AppTextStyles.captionSize,
                                  height: 1.35,
                                  fontWeight: item.isRead
                                      ? FontWeight.normal
                                      : FontWeight.w500,
                                ),
                              ),

                              const SizedBox(height: 12),

                              // Fila inferior: Chip de código y Botón de Seguimiento
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  if (item.packageCode.isNotEmpty)
                                    GestureDetector(
                                      onTap: onCopyCode,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.of(
                                            context,
                                          ).background,
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          border: Border.all(
                                            color: AppColors.of(context).border,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(
                                              Icons.qr_code_rounded,
                                              size: 13,
                                              color: AppColors.primaryBlue,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              item.packageCode,
                                              style: TextStyle(
                                                color: AppColors.of(
                                                  context,
                                                ).primaryBlueDark,
                                                fontWeight: FontWeight.w700,
                                                fontSize: AppTextStyles.captionSize,
                                                letterSpacing: 0.2,
                                              ),
                                            ),
                                            const SizedBox(width: 4),
                                            Icon(
                                              Icons.copy_rounded,
                                              size: 11,
                                              color: AppColors.of(
                                                context,
                                              ).textMuted,
                                            ),
                                          ],
                                        ),
                                      ),
                                    )
                                  else
                                    const SizedBox.shrink(),

                                  // Acción Rastrear
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        'Rastrear',
                                        style: TextStyle(
                                          color: item.isRead
                                              ? AppColors.of(
                                                  context,
                                                ).primaryBlue
                                              : AppColors.of(
                                                  context,
                                                ).primaryBlueDark,
                                          fontWeight: FontWeight.w800,
                                          fontSize: AppTextStyles.captionSize,
                                        ),
                                      ),
                                      const SizedBox(width: 3),
                                      Icon(
                                        Icons.arrow_forward_rounded,
                                        size: 13,
                                        color: item.isRead
                                            ? AppColors.primaryBlue
                                            : AppColors.primaryBlueDark,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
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
  }
}

class _NotificationStyle {
  final IconData icon;
  final Color color;
  final Color backgroundColor;

  const _NotificationStyle({
    required this.icon,
    required this.color,
    required this.backgroundColor,
  });

  factory _NotificationStyle.from(String title, String message) {
    final lower = '$title $message'.toLowerCase();
    if (lower.contains('cartero') || lower.contains('reparto')) {
      final c = ShipmentStatus.color('CARTERO');
      return _NotificationStyle(
        icon: ShipmentStatus.icon('CARTERO'),
        color: c,
        backgroundColor: c.withValues(alpha: 0.12),
      );
    }
    if (lower.contains('almacén') || lower.contains('almacen')) {
      final c = ShipmentStatus.color('ALMACÉN');
      return _NotificationStyle(
        icon: ShipmentStatus.icon('ALMACÉN'),
        color: c,
        backgroundColor: c.withValues(alpha: 0.12),
      );
    }
    if (lower.contains('camino') ||
        lower.contains('tránsito') ||
        lower.contains('transito')) {
      final c = ShipmentStatus.color('TRÁNSITO');
      return _NotificationStyle(
        icon: ShipmentStatus.icon('TRÁNSITO'),
        color: c,
        backgroundColor: c.withValues(alpha: 0.12),
      );
    }
    if (lower.contains('destino') ||
        lower.contains('recibido') ||
        lower.contains('entregad')) {
      final c = ShipmentStatus.color('RECIBIDO');
      return _NotificationStyle(
        icon: ShipmentStatus.icon('RECIBIDO'),
        color: c,
        backgroundColor: c.withValues(alpha: 0.12),
      );
    }
    if (lower.contains('ventanilla') || lower.contains('recoger')) {
      final c = ShipmentStatus.color('VENTANILLA');
      return _NotificationStyle(
        icon: ShipmentStatus.icon('VENTANILLA'),
        color: c,
        backgroundColor: c.withValues(alpha: 0.12),
      );
    }
    if (lower.contains('cancelad') ||
        lower.contains('devuelt') ||
        lower.contains('devolución')) {
      final c = ShipmentStatus.color('CANCELADO');
      return _NotificationStyle(
        icon: ShipmentStatus.icon('CANCELADO'),
        color: c,
        backgroundColor: c.withValues(alpha: 0.12),
      );
    }
    final c = ShipmentStatus.color('SOLICITUD ENVIADA');
    return _NotificationStyle(
      icon: ShipmentStatus.icon('SOLICITUD ENVIADA'),
      color: c,
      backgroundColor: c.withValues(alpha: 0.12),
    );
  }
}

class _EmptyNotificationHistory extends StatefulWidget {
  const _EmptyNotificationHistory();

  @override
  State<_EmptyNotificationHistory> createState() =>
      _EmptyNotificationHistoryState();
}

class _EmptyNotificationHistoryState extends State<_EmptyNotificationHistory>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 2),
  )..repeat(reverse: true);

  late final Animation<double> _pulse = Tween<double>(
    begin: 0.95,
    end: 1.05,
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedBuilder(
              animation: _pulse,
              builder: (context, child) {
                return Transform.scale(
                  scale: _pulse.value,
                  child: Container(
                    width: 90,
                    height: 90,
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlue.withValues(alpha: 0.06),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Container(
                        width: 66,
                        height: 66,
                        decoration: BoxDecoration(
                          color: AppColors.primaryBlue.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.notifications_none_rounded,
                          size: 36,
                          color: AppColors.primaryBlue,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 20),
            Text(
              'Todavía no tienes notificaciones',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.of(context).primaryBlueDark,
                fontSize: AppTextStyles.bodyLargeSize,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Aquí aparecerán los cambios de estado de tus paquetes.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.of(context).textSecondary,
                fontSize: AppTextStyles.bodySize,
                height: 1.35,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _formatRelativeTime(DateTime date) {
  final now = DateTime.now();
  final difference = now.difference(date);

  if (difference.inSeconds < 60) {
    return 'Hace un momento';
  } else if (difference.inMinutes < 60) {
    final mins = difference.inMinutes;
    return 'Hace $mins ${mins == 1 ? "min" : "min"}';
  } else if (difference.inHours < 24 && date.day == now.day) {
    final hours = difference.inHours;
    return 'Hace $hours ${hours == 1 ? "h" : "h"}';
  } else if (difference.inDays == 1 ||
      (difference.inHours < 48 &&
          date.day == now.subtract(const Duration(days: 1)).day)) {
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return 'Ayer, $hour:$minute';
  } else {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '$day/$month/${date.year} $hour:$minute';
  }
}
