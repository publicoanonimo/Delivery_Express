import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';

class CourierDashboardScreen extends StatefulWidget {
  final String userName;
  final String userEmail;
  final Future<void> Function()? onLogout;

  const CourierDashboardScreen({
    super.key,
    this.userName = 'Cartero',
    this.userEmail = '',
    this.onLogout,
  });

  @override
  State<CourierDashboardScreen> createState() => _CourierDashboardScreenState();
}

class _CourierDashboardScreenState extends State<CourierDashboardScreen> {
  int _selectedSection = 0;
  final _scrollController = ScrollController();

  static const _sections = [
    (Icons.dashboard_rounded, 'Resumen'),
    (Icons.route_rounded, 'Mi ruta'),
    (Icons.inventory_2_outlined, 'Paquetes'),
    (Icons.history_rounded, 'Historial'),
    (Icons.person_outline_rounded, 'Mi perfil'),
  ];

  void _requiresApi(String action) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$action no está disponible en esta demostración.'),
      ),
    );
  }

  void _selectSection(int index) {
    setState(() => _selectedSection = index);
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  List<Widget> _sectionContent(double width) => switch (_selectedSection) {
    1 => [_routeAndNextStop(width)],
    2 => [_assignedPackages()],
    3 => [_routePanel(history: true)],
    4 => [_profilePanel()],
    _ => [
      _shiftPanel(width),
      const SizedBox(height: AppSpacing.lg),
      _metrics(width),
      const SizedBox(height: AppSpacing.lg),
      _routeAndNextStop(width),
      const SizedBox(height: AppSpacing.lg),
      _assignedPackages(),
    ],
  };

  Widget _profilePanel() {
    return _CourierPanel(
      title: 'Mi perfil',
      subtitle: 'Información de tu sesión',
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.of(context).surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.of(context).border),
          boxShadow: [
            BoxShadow(
              color: AppColors.primaryBlueDark.withValues(alpha: 0.04),
              blurRadius: 12,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: AppColors.blueGradient,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primaryBlue.withValues(alpha: 0.28),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    widget.userName.isEmpty
                        ? 'C'
                        : widget.userName[0].toUpperCase(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: AppTextStyles.sectionSize,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.userName, style: AppTextStyles.sectionTitle),
                      const SizedBox(height: 3),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.institutionalYellow.withValues(
                            alpha: 0.22,
                          ),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: AppColors.institutionalYellow,
                            width: 1.2,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.local_shipping_outlined,
                              size: 14,
                              color: AppColors.primaryBlueDark,
                            ),
                            SizedBox(width: 5),
                            Text(
                              'Cartero Oficial',
                              style: TextStyle(
                                color: AppColors.of(context).primaryBlueDark,
                                fontSize: AppTextStyles.captionSize,
                                fontWeight: FontWeight.w800,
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
            if (widget.userEmail.isNotEmpty) ...[
              const SizedBox(height: 18),
              Divider(height: 1, color: AppColors.of(context).border),
              const SizedBox(height: 16),
              Text(
                'CORREO ELECTRÓNICO',
                style: TextStyle(
                  color: AppColors.of(context).textMuted,
                  fontSize: AppTextStyles.captionSize,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 4),
              SelectableText(
                widget.userEmail,
                style: AppTextStyles.bodySecondary.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.of(context).textPrimary,
                ),
              ),
            ],
            const SizedBox(height: 18),
            const Chip(
              avatar: Icon(Icons.local_shipping_outlined, size: 18),
              label: Text('Cartero'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= AppBreakpoints.tablet;
        final contentWidth = constraints.maxWidth - (wide ? 232 : 0);
        return Scaffold(
          backgroundColor: AppColors.of(context).background,
          drawer: wide
              ? null
              : Drawer(
                  backgroundColor: AppColors.primaryBlueDark,
                  child: SafeArea(child: _navigation(closeDrawer: true)),
                ),
          body: Container(
            decoration: BoxDecoration(
              gradient: AppColors.of(context).bgGradient,
            ),
            child: Stack(
              children: [
                Positioned(
                  top: -90,
                  right: -70,
                  child: IgnorePointer(
                    child: Container(
                      width: 280,
                      height: 280,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            Colors.white.withValues(alpha: 0.40),
                            Colors.white.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  bottom: -60,
                  right: -80,
                  child: IgnorePointer(
                    child: Container(
                      width: 300,
                      height: 300,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            AppColors.of(
                              context,
                            ).backgroundLight.withValues(alpha: 0.60),
                            AppColors.of(
                              context,
                            ).backgroundLight.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Row(
                  children: [
                    if (wide)
                      SizedBox(
                        width: 232,
                        child: _navigation(closeDrawer: false),
                      ),
                    Expanded(
                      child: SafeArea(
                        child: Column(
                          children: [
                            _header(wide),
                            Expanded(
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 320),
                                switchInCurve: Curves.easeOutCubic,
                                switchOutCurve: Curves.easeInCubic,
                                transitionBuilder: (child, animation) {
                                  return FadeTransition(
                                    opacity: animation,
                                    child: SlideTransition(
                                      position: Tween<Offset>(
                                        begin: const Offset(0, 0.03),
                                        end: Offset.zero,
                                      ).animate(animation),
                                      child: child,
                                    ),
                                  );
                                },
                                child: CustomScrollView(
                                  key: ValueKey<int>(_selectedSection),
                                  controller: _scrollController,
                                  slivers: [
                                    SliverPadding(
                                      padding: EdgeInsets.fromLTRB(
                                        AppBreakpoints.pageHorizontal(
                                          contentWidth,
                                        ),
                                        AppSpacing.lg,
                                        AppBreakpoints.pageHorizontal(
                                          contentWidth,
                                        ),
                                        AppSpacing.xl + 16,
                                      ),
                                      sliver: SliverList.list(
                                        children: _sectionContent(contentWidth),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _navigation({required bool closeDrawer}) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.primaryBlueDark,
        boxShadow: [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 16,
            offset: Offset(4, 0),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 22, 18, 28),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppColors.of(context).surface,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.15),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Image.asset('assets/AGBClogo1.png'),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'DELIVERY',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: AppTextStyles.bodyLargeSize,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.5,
                        ),
                      ),
                      Text(
                        'RUTA DE ENTREGA',
                        style: TextStyle(
                          color: AppColors.institutionalYellow,
                          fontSize: AppTextStyles.captionSize,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.1,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          for (var index = 0; index < _sections.length; index++)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
              child: _CourierNavItem(
                icon: _sections[index].$1,
                label: _sections[index].$2,
                selected: _selectedSection == index,
                onTap: () {
                  if (closeDrawer) Navigator.of(context).pop();
                  _selectSection(index);
                },
              ),
            ),
          const Spacer(),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 18),
            child: Divider(color: Color(0xFF31577E)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 18),
            child: _CourierNavItem(
              icon: Icons.logout_rounded,
              label: 'Cerrar sesión',
              onTap: widget.onLogout == null
                  ? null
                  : () async => widget.onLogout!(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _header(bool wide) {
    final compact = MediaQuery.sizeOf(context).width < 360;
    return Container(
      height: 72,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? AppSpacing.sm : AppSpacing.lg,
      ),
      decoration: BoxDecoration(
        color: AppColors.of(context).surface,
        border: Border(bottom: BorderSide(color: AppColors.of(context).border)),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryBlueDark.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          if (!wide) ...[
            Builder(
              builder: (context) => IconButton(
                tooltip: 'Abrir menú',
                onPressed: () => Scaffold.of(context).openDrawer(),
                icon: const Icon(
                  Icons.menu_rounded,
                  color: AppColors.primaryBlueDark,
                  size: 26,
                ),
              ),
            ),
            const SizedBox(width: 6),
          ],
          Expanded(
            child: Text(
              _selectedSection == 0
                  ? 'Mi jornada'
                  : _sections[_selectedSection].$2,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: AppColors.of(context).primaryBlueDark,
                fontSize: AppTextStyles.titleSize,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.amberLight.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: AppColors.institutionalYellow,
                width: 1.2,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.amber,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.amber.withValues(alpha: 0.5),
                        blurRadius: 4,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  'DATOS DEMO',
                  style: TextStyle(
                    color: AppColors.of(context).primaryBlueDark,
                    fontSize: AppTextStyles.captionSize,
                    fontWeight: FontWeight.w900,
                    letterSpacing: .8,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.primaryBlue,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.primaryBlue.withValues(alpha: 0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: Text(
              widget.userName.isEmpty ? 'C' : widget.userName[0].toUpperCase(),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: AppTextStyles.bodySize,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _shiftPanel(double width) {
    final compact = width < 700;
    final copy = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.of(context).surface.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.wb_sunny_outlined,
                size: 13,
                color: AppColors.institutionalYellow,
              ),
              SizedBox(width: 5),
              Text(
                'TURNO EN CURSO',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: AppTextStyles.captionSize,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Buen día, ${widget.userName}',
          style: const TextStyle(
            color: Colors.white,
            fontSize: AppTextStyles.pageTitleSize,
            height: 1.15,
            fontWeight: FontWeight.w900,
            letterSpacing: -.4,
          ),
        ),
        const SizedBox(height: 7),
        const Text(
          'Ruta La Paz · Centro — turno mañana',
          style: TextStyle(
            color: Color(0xFFD9E9FA),
            fontSize: AppTextStyles.bodySize,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
    final progress = ConstrainedBox(
      constraints: BoxConstraints(maxWidth: compact ? double.infinity : 320),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0.0, end: 0.31),
            duration: const Duration(milliseconds: 800),
            curve: Curves.easeOutCubic,
            builder: (context, val, child) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Text(
                          '5 de 16 entregas',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: AppTextStyles.bodySize,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        '${(val * 100).round()}%',
                        style: const TextStyle(
                          color: AppColors.institutionalYellow,
                          fontSize: AppTextStyles.bodySize,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: val,
                      minHeight: 10,
                      color: AppColors.institutionalYellow,
                      backgroundColor: const Color(0xFF4D73A0),
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () => _selectSection(1),
            icon: const Icon(Icons.navigation_rounded, size: 18),
            label: const Text('Continuar recorrido'),
            style: ElevatedButton.styleFrom(
              foregroundColor: AppColors.primaryBlueDark,
              backgroundColor: AppColors.institutionalYellow,
              elevation: 4,
              shadowColor: AppColors.institutionalYellow.withValues(
                alpha: 0.45,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              textStyle: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: AppTextStyles.bodySize,
              ),
            ),
          ),
        ],
      ),
    );
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        gradient: AppColors.blueGradient,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryBlueDark.withValues(alpha: .22),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: compact
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [copy, const SizedBox(height: 22), progress],
            )
          : Row(
              children: [
                Expanded(child: copy),
                const SizedBox(width: 28),
                Expanded(child: progress),
              ],
            ),
    );
  }

  Widget _metrics(double width) {
    final columns = width >= 1180
        ? 4
        : width >= 620
        ? 2
        : 1;
    const gap = 14.0;
    final available = width - AppBreakpoints.pageHorizontal(width) * 2;
    final itemWidth = (available - gap * (columns - 1)) / columns;
    const items = [
      (
        '16',
        'Asignadas',
        'Jornada de hoy',
        Icons.inventory_2_rounded,
        AppColors.primaryBlue,
      ),
      (
        '5',
        'Entregadas',
        '31% completado',
        Icons.task_alt_rounded,
        AppColors.success,
      ),
      (
        '9',
        'Pendientes',
        'Siguiente a 6 min',
        Icons.schedule_rounded,
        AppColors.amber,
      ),
      (
        '2',
        'Incidencias',
        'Requieren revisión',
        Icons.report_problem_outlined,
        AppColors.danger,
      ),
    ];
    return Wrap(
      spacing: gap,
      runSpacing: gap,
      children: [
        for (final item in items)
          SizedBox(
            width: itemWidth,
            child: _CourierMetric(
              value: item.$1,
              label: item.$2,
              detail: item.$3,
              icon: item.$4,
              color: item.$5,
            ),
          ),
      ],
    );
  }

  Widget _routeAndNextStop(double width) {
    final compact = width < 950;
    final route = _routePanel();
    final next = _nextStopPanel();
    if (compact) {
      return Column(
        children: [
          route,
          const SizedBox(height: AppSpacing.lg),
          next,
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 3, child: route),
        const SizedBox(width: AppSpacing.lg),
        Expanded(flex: 2, child: next),
      ],
    );
  }

  Widget _routePanel({bool history = false}) {
    final routeStops = [
      ('08:32', 'Calle Murillo 824', 'Entregado', AppColors.success, true),
      ('08:51', 'Av. Camacho 1380', 'Entregado', AppColors.success, true),
      ('Ahora', 'Calle Loayza 455', 'Próxima entrega', AppColors.amber, false),
      (
        '09:24',
        'Av. Arce 2177',
        'Pendiente',
        AppColors.of(context).textMuted,
        false,
      ),
    ];
    final stops = history
        ? routeStops.where((stop) => stop.$5).toList()
        : routeStops;
    return _CourierPanel(
      title: history ? 'Historial de entregas' : 'Hoja de ruta',
      subtitle: history
          ? 'Últimas entregas de ejemplo'
          : 'Secuencia sugerida para reducir traslados',
      child: Column(
        children: [
          for (var index = 0; index < stops.length; index++)
            _RouteStop(
              time: stops[index].$1,
              address: stops[index].$2,
              status: stops[index].$3,
              color: stops[index].$4,
              completed: stops[index].$5,
              last: index == stops.length - 1,
            ),
        ],
      ),
    );
  }

  Widget _nextStopPanel() {
    return _CourierPanel(
      title: 'Próxima entrega',
      subtitle: 'Parada 6 de 16',
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.primaryBlue.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          'EN RUTA',
          style: TextStyle(
            color: AppColors.of(context).primaryBlue,
            fontSize: AppTextStyles.captionSize,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.6,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.amberLight.withValues(alpha: .24),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.borderYellow, width: 1.3),
              boxShadow: [
                BoxShadow(
                  color: AppColors.amber.withValues(alpha: 0.08),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primaryBlue.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'DE-02481',
                        style: TextStyle(
                          color: AppColors.of(context).primaryBlue,
                          fontSize: AppTextStyles.captionSize,
                          fontWeight: FontWeight.w900,
                          letterSpacing: .7,
                        ),
                      ),
                    ),
                    const Row(
                      children: [
                        Icon(
                          Icons.access_time_rounded,
                          size: 14,
                          color: AppColors.amber,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Estimado: 6 min',
                          style: TextStyle(
                            color: AppColors.amber,
                            fontSize: AppTextStyles.captionSize,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'María Flores',
                  style: TextStyle(
                    color: AppColors.of(context).primaryBlueDark,
                    fontSize: AppTextStyles.headingSize,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.location_on_outlined,
                      size: 16,
                      color: AppColors.primaryBlue,
                    ),
                    SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Calle Loayza 455, Edif. Central · Piso 3',
                        style: TextStyle(
                          color: AppColors.of(context).textSecondary,
                          fontSize: AppTextStyles.bodySize,
                          height: 1.35,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () => _requiresApi('Marcar entrega'),
            icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
            label: const Text('Confirmar entrega'),
            style: ElevatedButton.styleFrom(
              foregroundColor: Colors.white,
              backgroundColor: AppColors.primaryBlue,
              elevation: 3,
              shadowColor: AppColors.primaryBlue.withValues(alpha: 0.35),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              textStyle: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: AppTextStyles.bodySize,
              ),
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => _requiresApi('Reportar incidencia'),
            icon: const Icon(Icons.report_problem_outlined, size: 18),
            label: const Text('Reportar incidencia'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.danger,
              side: const BorderSide(color: Color(0xFFFCA5A5)),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              textStyle: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: AppTextStyles.bodySize,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _assignedPackages() {
    const packages = [
      (
        'DE-02481',
        'María Flores',
        'Calle Loayza 455',
        'Siguiente',
        AppColors.amber,
      ),
      (
        'DE-02482',
        'José Mamani',
        'Av. Arce 2177',
        'Pendiente',
        AppColors.primaryBlue,
      ),
      (
        'DE-02483',
        'Lucía Vega',
        'Calle Belisario 91',
        'Pendiente',
        AppColors.primaryBlue,
      ),
      (
        'DE-02484',
        'Miguel Choque',
        'Av. 6 de Agosto 540',
        'Incidencia',
        AppColors.danger,
      ),
    ];
    return _CourierPanel(
      title: 'Paquetes asignados',
      subtitle: 'Próximas entregas de la jornada',
      trailing: _selectedSection == 2
          ? null
          : TextButton.icon(
              onPressed: () => _selectSection(2),
              icon: const Icon(Icons.arrow_forward_rounded, size: 14),
              label: const Text('Ver todos'),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primaryBlue,
                textStyle: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: AppTextStyles.bodySize,
                ),
              ),
            ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.of(context).border),
        ),
        clipBehavior: Clip.antiAlias,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            headingRowColor: WidgetStateProperty.all(
              AppColors.of(context).surfaceSecondary,
            ),
            headingTextStyle: TextStyle(
              color: AppColors.of(context).primaryBlueDark,
              fontSize: AppTextStyles.captionSize,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
            ),
            dataTextStyle: TextStyle(
              color: AppColors.of(context).textPrimary,
              fontSize: AppTextStyles.bodySize,
              fontWeight: FontWeight.w600,
            ),
            columns: const [
              DataColumn(label: Text('CÓDIGO')),
              DataColumn(label: Text('DESTINATARIO')),
              DataColumn(label: Text('DIRECCIÓN')),
              DataColumn(label: Text('ESTADO')),
            ],
            rows: [
              for (final package in packages)
                DataRow(
                  cells: [
                    DataCell(
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryBlue.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          package.$1,
                          softWrap: false,
                          style: TextStyle(
                            color: AppColors.of(context).primaryBlue,
                            fontWeight: FontWeight.w800,
                            fontSize: AppTextStyles.captionSize,
                          ),
                        ),
                      ),
                    ),
                    DataCell(Text(package.$2)),
                    DataCell(Text(package.$3)),
                    DataCell(
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: package.$5.withValues(alpha: .12),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: package.$5.withValues(alpha: .3),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: package.$5,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              package.$4,
                              softWrap: false,
                              style: TextStyle(
                                color: package.$5,
                                fontSize: AppTextStyles.captionSize,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CourierNavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback? onTap;

  const _CourierNavItem({
    required this.icon,
    required this.label,
    this.selected = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        color: selected ? AppColors.institutionalYellow : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        boxShadow: selected
            ? [
                BoxShadow(
                  color: AppColors.institutionalYellow.withValues(alpha: 0.35),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Icon(
                  icon,
                  color: selected
                      ? AppColors.primaryBlueDark
                      : const Color(0xFFC7DBEF),
                  size: 21,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      color: selected
                          ? AppColors.of(context).primaryBlueDark
                          : Colors.white,
                      fontSize: AppTextStyles.bodySize,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    ),
                  ),
                ),
                if (selected)
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: AppColors.primaryBlueDark,
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CourierMetric extends StatelessWidget {
  final String value;
  final String label;
  final String detail;
  final IconData icon;
  final Color color;

  const _CourierMetric({
    required this.value,
    required this.label,
    required this.detail,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final double? numVal = double.tryParse(value);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.of(context).surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.of(context).border),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.08),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
          BoxShadow(
            color: AppColors.primaryBlueDark.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: color.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: color.withValues(alpha: 0.20),
                width: 1.2,
              ),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                numVal != null
                    ? TweenAnimationBuilder<double>(
                        tween: Tween<double>(begin: 0.0, end: numVal),
                        duration: const Duration(milliseconds: 800),
                        curve: Curves.easeOutCubic,
                        builder: (context, val, child) {
                          return Text(
                            '${val.round()}',
                            style: AppTextStyles.statValue.copyWith(
                              fontSize: AppTextStyles.pageTitleSize,
                              fontWeight: FontWeight.w900,
                              color: AppColors.primaryBlueDark,
                            ),
                          );
                        },
                      )
                    : Text(
                        value,
                        style: AppTextStyles.statValue.copyWith(
                          fontSize: AppTextStyles.pageTitleSize,
                          fontWeight: FontWeight.w900,
                          color: AppColors.primaryBlueDark,
                        ),
                      ),
                const SizedBox(height: 1),
                Text(
                  label,
                  style: TextStyle(
                    color: AppColors.of(context).textPrimary,
                    fontSize: AppTextStyles.bodySize,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: .09),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    detail,
                    style: TextStyle(
                      color: color,
                      fontSize: AppTextStyles.captionSize,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CourierPanel extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget child;
  final Widget? trailing;

  const _CourierPanel({
    required this.title,
    required this.subtitle,
    required this.child,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.of(context).surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.of(context).border),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryBlueDark.withValues(alpha: 0.05),
            blurRadius: 18,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTextStyles.sectionTitle.copyWith(fontSize: AppTextStyles.titleSize),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: AppTextStyles.bodySecondary.copyWith(fontSize: AppTextStyles.bodySize),
                    ),
                  ],
                ),
              ),
              if (trailing != null) ...[const SizedBox(width: 8), trailing!],
            ],
          ),
          const SizedBox(height: 20),
          child,
        ],
      ),
    );
  }
}

class _RouteStop extends StatelessWidget {
  final String time;
  final String address;
  final String status;
  final Color color;
  final bool completed;
  final bool last;

  const _RouteStop({
    required this.time,
    required this.address,
    required this.status,
    required this.color,
    required this.completed,
    required this.last,
  });

  @override
  Widget build(BuildContext context) {
    final isCurrent = !completed && status == 'Próxima entrega';

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 48,
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                time,
                style: TextStyle(
                  color: isCurrent ? AppColors.amber : color,
                  fontSize: AppTextStyles.captionSize,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
          Column(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: completed
                      ? color
                      : isCurrent
                      ? AppColors.amberLight
                      : Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isCurrent ? AppColors.amber : color,
                    width: 2.2,
                  ),
                  boxShadow: isCurrent
                      ? [
                          BoxShadow(
                            color: AppColors.amber.withValues(alpha: 0.4),
                            blurRadius: 8,
                            spreadRadius: 1,
                          ),
                        ]
                      : null,
                ),
                child: completed
                    ? const Icon(
                        Icons.check_rounded,
                        size: 14,
                        color: Colors.white,
                      )
                    : isCurrent
                    ? Center(
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppColors.amber,
                            shape: BoxShape.circle,
                          ),
                        ),
                      )
                    : null,
              ),
              if (!last)
                Expanded(
                  child: Container(
                    width: 2,
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    color: completed
                        ? AppColors.success.withValues(alpha: 0.35)
                        : AppColors.of(context).border,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: last ? 0 : 20),
              child: Container(
                padding: isCurrent
                    ? const EdgeInsets.symmetric(horizontal: 14, vertical: 10)
                    : EdgeInsets.zero,
                decoration: isCurrent
                    ? BoxDecoration(
                        color: AppColors.amberLight.withValues(alpha: .24),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.borderYellow,
                          width: 1.2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.amber.withValues(alpha: 0.08),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      )
                    : null,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      address,
                      style: TextStyle(
                        color: AppColors.of(context).textPrimary,
                        fontSize: AppTextStyles.bodySize,
                        fontWeight: isCurrent
                            ? FontWeight.w900
                            : FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        if (isCurrent) ...[
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: AppColors.amber,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                        ],
                        Text(
                          status,
                          style: TextStyle(
                            color: color,
                            fontSize: AppTextStyles.captionSize,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
