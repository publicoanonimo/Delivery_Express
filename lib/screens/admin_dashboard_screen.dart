import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../models/solicitud_model.dart';
import '../repositories/admin_solicitudes_repository.dart';
import '../services/admin_report_pdf_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';

class AdminDashboardScreen extends StatefulWidget {
  final String userName;
  final String accessRole;
  final String region;
  final bool regionalScope;
  final Future<void> Function()? onLogout;
  final AdminSolicitudesRepository? solicitudesRepository;

  const AdminDashboardScreen({
    super.key,
    this.userName = 'Administrador',
    this.accessRole = 'gestor',
    this.region = '',
    this.regionalScope = false,
    this.onLogout,
    this.solicitudesRepository,
  });

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen>
    with TickerProviderStateMixin {
  int _selectedSection = 0;
  int _refreshKey = 0;
  String? _selectedStatus;
  static final List<SolicitudModel> _defaultDemoSolicitudes = [
    SolicitudModel(
      id: 101,
      codigoSolicitud: 'DE-02481',
      origen: 'La Paz',
      destino: 'La Paz · Centro',
      ciudad: 'La Paz',
      nombreDestinatario: 'María Flores',
      nombreRemitente: 'Importadora Andina S.R.L.',
      precio: 35.0,
      peso: 1.5,
      estado: 'EN TRANSITO',
      createdAt: DateTime.now().subtract(const Duration(hours: 2)),
    ),
    SolicitudModel(
      id: 102,
      codigoSolicitud: 'DE-02480',
      origen: 'El Alto',
      destino: 'El Alto · Norte',
      ciudad: 'El Alto',
      nombreDestinatario: 'Carlos Rojas',
      nombreRemitente: 'Droguería San José',
      precio: 25.0,
      peso: 0.8,
      estado: 'VENTANILLA',
      createdAt: DateTime.now().subtract(const Duration(hours: 4)),
    ),
    SolicitudModel(
      id: 103,
      codigoSolicitud: 'DE-02479',
      origen: 'La Paz',
      destino: 'La Paz · Sur',
      ciudad: 'La Paz',
      nombreDestinatario: 'Ana Mendoza',
      nombreRemitente: 'Consultora Jurídica La Paz',
      precio: 45.0,
      peso: 2.2,
      estado: 'ENTREGADO',
      createdAt: DateTime.now().subtract(const Duration(hours: 6)),
    ),
    SolicitudModel(
      id: 104,
      codigoSolicitud: 'DE-02478',
      origen: 'El Alto',
      destino: 'El Alto · Sur',
      ciudad: 'El Alto',
      nombreDestinatario: 'Luis Quispe',
      nombreRemitente: 'Editorial Los Andes',
      precio: 20.0,
      peso: 0.5,
      estado: 'DEVOLUCION',
      createdAt: DateTime.now().subtract(const Duration(hours: 8)),
    ),
  ];

  List<SolicitudModel> _allAdminSolicitudes = _defaultDemoSolicitudes;
  List<SolicitudModel> _adminSolicitudes = _defaultDemoSolicitudes;
  bool _isLoadingSolicitudes = false;
  String? _solicitudesError;
  String _searchQuery = '';
  String _selectedZone = 'Todas';
  String _selectedDateFilter = 'Toda la jornada';

  late final AnimationController _entranceController;
  late final AnimationController _refreshController;

  static const _sections = [
    (Icons.dashboard_rounded, 'Resumen'),
    (Icons.inventory_2_outlined, 'Envíos'),
    (Icons.local_shipping_outlined, 'Carteros'),
    (Icons.people_outline_rounded, 'Clientes'),
    (Icons.analytics_outlined, 'Reportes'),
    (Icons.warning_amber_rounded, 'Alertas'),
    (Icons.fact_check_outlined, 'Auditoría'),
  ];

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..forward();

    _refreshController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    _loadSolicitudes();
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _refreshController.dispose();
    super.dispose();
  }

  void _selectSection(int index) {
    if (_selectedSection != index) {
      setState(() => _selectedSection = index);
      _entranceController.forward(from: 0.0);
    }
  }

  bool get _isRegionalAdmin =>
      widget.regionalScope ||
      widget.accessRole.trim().toLowerCase() == 'encargado_ems';

  List<SolicitudModel> _scopeSolicitudes(List<SolicitudModel> source) {
    if (!_isRegionalAdmin) return source;

    final normalizedRegion = _normalizeRegion(widget.region);
    if (normalizedRegion.isEmpty) return const [];

    return source.where((solicitud) {
      final searchableRegion = _normalizeRegion(
        [solicitud.ciudad, solicitud.destino].join(' '),
      );
      return searchableRegion.contains(normalizedRegion);
    }).toList();
  }

  String _normalizeRegion(String value) {
    return value
        .trim()
        .toLowerCase()
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ü', 'u');
  }

  Future<void> _handleRefresh() async {
    if (_refreshController.isAnimating) return;
    await _refreshController.forward(from: 0.0);
    await _loadSolicitudes();
    setState(() => _refreshKey++);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Métricas y datos operativos sincronizados.'),
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _loadSolicitudes() async {
    final repository = widget.solicitudesRepository;
    if (repository == null) {
      final scopedDemo = _scopeSolicitudes(_defaultDemoSolicitudes);
      setState(() {
        _allAdminSolicitudes = scopedDemo;
        _adminSolicitudes = _filteredSolicitudes(scopedDemo);
        _isLoadingSolicitudes = false;
      });
      return;
    }
    setState(() {
      _isLoadingSolicitudes = true;
      _solicitudesError = null;
    });
    try {
      final solicitudes = <SolicitudModel>[];
      var pageNumber = 1;
      var hasNextPage = true;
      while (hasNextPage) {
        final page = await repository.obtenerSolicitudes(
          page: pageNumber,
          perPage: 100,
        );
        solicitudes.addAll(page.solicitudes);
        hasNextPage = page.hasNextPage && page.solicitudes.isNotEmpty;
        pageNumber++;
      }
      if (!mounted) return;
      final scopedSolicitudes = _scopeSolicitudes(solicitudes);
      setState(() {
        _allAdminSolicitudes = scopedSolicitudes;
        _adminSolicitudes = _filteredSolicitudes(scopedSolicitudes);
        _isLoadingSolicitudes = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoadingSolicitudes = false;
        _solicitudesError = error.toString();
      });
    }
  }

  List<SolicitudModel> _filteredSolicitudes(List<SolicitudModel> source) {
    return source.where(_matchesSelectedStatus).toList();
  }

  bool _matchesSelectedStatus(SolicitudModel solicitud) {
    final category = SolicitudEstadoMapping.categoria(solicitud.estado);
    switch (_selectedStatus) {
      case 'EN_REPARTO':
        return category == EstadoSolicitud.transito ||
            category == EstadoSolicitud.cartero;
      case null:
      case 'TODOS':
        return true;
      default:
        return category.name.toUpperCase() == _selectedStatus;
    }
  }

  List<SolicitudModel> _filteredShipmentResults() {
    final query = _searchQuery.trim().toLowerCase();
    final zone = _selectedZone.toLowerCase();

    return _allAdminSolicitudes.where((solicitud) {
      final searchable = [
        solicitud.codigoSolicitud,
        solicitud.nombreDestinatario,
        solicitud.destino,
        solicitud.ciudad,
        solicitud.estado,
        solicitud.origen,
      ].join(' ').toLowerCase();

      final matchesText = query.isEmpty || searchable.contains(query);
      final matchesZone =
          zone == 'todas' ||
          _zoneForSolicitud(solicitud).toLowerCase() == zone ||
          (solicitud.destino.isNotEmpty &&
              solicitud.destino.toLowerCase().contains(zone)) ||
          (solicitud.ciudad.isNotEmpty &&
              solicitud.ciudad.toLowerCase().contains(zone));
      final matchesDate = _matchesDateFilter(solicitud);
      final matchesStatus = _matchesSelectedStatus(solicitud);

      return matchesText && matchesZone && matchesDate && matchesStatus;
    }).toList();
  }

  String _zoneForSolicitud(SolicitudModel solicitud) {
    final destino =
        (solicitud.destino.isEmpty ? solicitud.ciudad : solicitud.destino)
            .toLowerCase();
    if (destino.contains('norte')) {
      return 'Norte';
    }
    if (destino.contains('sur')) {
      return 'Sur';
    }
    if (destino.contains('centro') || destino.contains('lapaz')) {
      return 'Centro';
    }
    return 'Nacional';
  }

  bool _matchesDateFilter(SolicitudModel solicitud) {
    switch (_selectedDateFilter) {
      case 'Hoy':
        return solicitud.createdAt.day == DateTime.now().day &&
            solicitud.createdAt.month == DateTime.now().month &&
            solicitud.createdAt.year == DateTime.now().year;
      case 'Últimos 7 días':
        final difference = DateTime.now()
            .difference(solicitud.createdAt)
            .inDays;
        return difference >= 0 && difference <= 7;
      case 'Últimos 30 días':
        final difference = DateTime.now()
            .difference(solicitud.createdAt)
            .inDays;
        return difference >= 0 && difference <= 30;
      default:
        return true;
    }
  }

  Color _statusColor(String estado) {
    switch (estado.toUpperCase()) {
      case 'TRANSITO':
      case 'EN TRANSITO':
      case 'EN_TRANSITO':
        return AppColors.amber;
      case 'RECIBIDO':
      case 'ENTREGADO':
        return AppColors.success;
      case 'VENTANILLA':
      case 'ALMACEN':
      case 'CLASIFICADO':
        return AppColors.primaryBlue;
      case 'DEVOLUCION':
      case 'CANCELADO':
        return AppColors.danger;
      default:
        return AppColors.of(context).textSecondary;
    }
  }

  int _countByCategory(EstadoSolicitud category) => _allAdminSolicitudes
      .where((s) => SolicitudEstadoMapping.categoria(s.estado) == category)
      .length;

  Widget _buildAnimatedSection({
    required Widget child,
    required Interval interval,
  }) {
    final animation = CurvedAnimation(
      parent: _entranceController,
      curve: interval,
    );
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final value = animation.value;
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 24 * (1 - value)),
            child: child,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= AppBreakpoints.tablet;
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
                // Difuminaciones decorativas de ambientación y profundidad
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
                  top: 340,
                  left: -110,
                  child: IgnorePointer(
                    child: Container(
                      width: 320,
                      height: 320,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            AppColors.primaryBlue.withValues(alpha: 0.14),
                            AppColors.primaryBlue.withValues(alpha: 0.0),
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
                // Contenido principal
                Row(
                  children: [
                    if (wide)
                      SizedBox(
                        width: 250,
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
                                        begin: const Offset(0, 0.04),
                                        end: Offset.zero,
                                      ).animate(animation),
                                      child: child,
                                    ),
                                  );
                                },
                                child: CustomScrollView(
                                  key: ValueKey<int>(_selectedSection),
                                  slivers: [
                                    SliverPadding(
                                      padding: EdgeInsets.fromLTRB(
                                        AppBreakpoints.pageHorizontal(
                                          constraints.maxWidth,
                                        ),
                                        AppSpacing.lg,
                                        AppBreakpoints.pageHorizontal(
                                          constraints.maxWidth,
                                        ),
                                        AppSpacing.xl + 20,
                                      ),
                                      sliver: SliverList.list(
                                        children: _adminContentForSection(
                                          width:
                                              constraints.maxWidth -
                                              (wide ? 250 : 0),
                                        ),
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

  List<Widget> _adminContentForSection({required double width}) {
    if (_selectedSection == 1) {
      return [
        _buildAnimatedSection(
          child: _shipmentsSection(width),
          interval: const Interval(0.0, 0.8, curve: Curves.easeOutCubic),
        ),
      ];
    }
    if (_selectedSection == 2) {
      return [
        _buildAnimatedSection(
          child: _couriersSection(),
          interval: const Interval(0.0, 0.8, curve: Curves.easeOutCubic),
        ),
      ];
    }
    if (_selectedSection == 3) {
      return [
        _buildAnimatedSection(
          child: _clientsSection(),
          interval: const Interval(0.0, 0.8, curve: Curves.easeOutCubic),
        ),
      ];
    }
    if (_selectedSection == 4) {
      return [
        _buildAnimatedSection(
          child: _reportsSection(),
          interval: const Interval(0.0, 0.8, curve: Curves.easeOutCubic),
        ),
      ];
    }
    if (_selectedSection == 5) {
      return [
        _buildAnimatedSection(
          child: _alertsSection(),
          interval: const Interval(0.0, 0.8, curve: Curves.easeOutCubic),
        ),
      ];
    }
    if (_selectedSection == 6) {
      return [
        _buildAnimatedSection(
          child: _auditSection(),
          interval: const Interval(0.0, 0.8, curve: Curves.easeOutCubic),
        ),
      ];
    }

    return [
      _buildAnimatedSection(
        child: _welcomePanel(),
        interval: const Interval(0.0, 0.45, curve: Curves.easeOutCubic),
      ),
      const SizedBox(height: AppSpacing.lg),
      _buildAnimatedSection(
        child: _metrics(width),
        interval: const Interval(0.20, 0.65, curve: Curves.easeOutCubic),
      ),
      const SizedBox(height: AppSpacing.lg),
      _buildAnimatedSection(
        child: _operations(width),
        interval: const Interval(0.40, 0.85, curve: Curves.easeOutCubic),
      ),
      const SizedBox(height: AppSpacing.lg),
      _buildAnimatedSection(
        child: _activity(),
        interval: const Interval(0.55, 1.0, curve: Curves.easeOutCubic),
      ),
    ];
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
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 26),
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
                        'CENTRO OPERATIVO',
                        style: TextStyle(
                          color: AppColors.institutionalYellow,
                          fontSize: AppTextStyles.captionSize,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.2,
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
              child: _NavItem(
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
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Divider(color: Color(0xFF31577E)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 18),
            child: _NavItem(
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
    final statusText = widget.solicitudesRepository == null
        ? 'SIN CONEXIÓN'
        : _isLoadingSolicitudes
        ? 'SINCRONIZANDO'
        : _solicitudesError == null
        ? 'DATOS ACTUALIZADOS'
        : 'ERROR DE API';

    return Container(
      height: 72,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.of(context).surface,
        border: Border(bottom: BorderSide(color: AppColors.of(context).border)),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryBlueDark.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 3),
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
            const SizedBox(width: 8),
          ],
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                'Administración',
                maxLines: 1,
                style: TextStyle(
                  color: AppColors.of(context).primaryBlueDark,
                  fontSize: AppTextStyles.headingSize,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.3,
                ),
              ),
            ),
          ),
          // Badge interactivo de estado de datos
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.institutionalYellow.withValues(alpha: 0.22),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: AppColors.institutionalYellow,
                width: 1.3,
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
                    color: _solicitudesError != null
                        ? AppColors.danger
                        : const Color(0xFF16A34A),
                    boxShadow: [
                      BoxShadow(
                        color:
                            (_solicitudesError != null
                                    ? AppColors.danger
                                    : const Color(0xFF16A34A))
                                .withValues(alpha: 0.55),
                        blurRadius: 5,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 7),
                Text(
                  statusText,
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
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: AppColors.blueGradient,
              boxShadow: [
                BoxShadow(
                  color: AppColors.primaryBlueDark.withValues(alpha: 0.25),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Center(
              child: Text(
                widget.userName.isEmpty
                    ? 'A'
                    : widget.userName[0].toUpperCase(),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: AppTextStyles.bodyLargeSize,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _welcomePanel() {
    return Container(
      decoration: BoxDecoration(
        gradient: AppColors.blueGradient,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryBlueDark.withValues(alpha: 0.32),
            blurRadius: 26,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          children: [
            // Difuminado interior en el banner azul
            Positioned(
              right: -30,
              top: -30,
              child: Container(
                width: 190,
                height: 190,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      Colors.white.withValues(alpha: 0.16),
                      Colors.white.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              right: 80,
              bottom: -40,
              child: Container(
                width: 160,
                height: 160,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppColors.institutionalYellow.withValues(alpha: 0.14),
                      AppColors.institutionalYellow.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Wrap(
                spacing: 24,
                runSpacing: 20,
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 600),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Buen día, ${widget.userName}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: AppTextStyles.pageTitleSize,
                            height: 1.15,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -.5,
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'La operación avanza estable. Revisa el pulso de cada etapa y atiende las incidencias prioritarias.',
                          style: TextStyle(
                            color: Color(0xFFE2EDFB),
                            fontSize: AppTextStyles.bodySize,
                            height: 1.45,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: _handleRefresh,
                    icon: AnimatedBuilder(
                      animation: _refreshController,
                      builder: (context, child) {
                        return Transform.rotate(
                          angle: _refreshController.value * 2 * math.pi,
                          child: child,
                        );
                      },
                      child: const Icon(
                        Icons.refresh_rounded,
                        color: AppColors.primaryBlueDark,
                        size: 20,
                      ),
                    ),
                    label: const Text('Actualizar datos'),
                    style: ElevatedButton.styleFrom(
                      foregroundColor: AppColors.primaryBlueDark,
                      backgroundColor: AppColors.institutionalYellow,
                      elevation: 3,
                      shadowColor: Colors.black.withValues(alpha: 0.25),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 13,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
                      ),
                      textStyle: const TextStyle(
                        fontSize: AppTextStyles.bodySize,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _metrics(double width) {
    final columns = width >= 1100 ? 4 : 2;
    const gap = 14.0;
    final available = width - AppBreakpoints.pageHorizontal(width) * 2;
    final itemWidth = (available - gap * (columns - 1)) / columns;

    final total = _allAdminSolicitudes.length;
    final transit =
        _countByCategory(EstadoSolicitud.transito) +
        _countByCategory(EstadoSolicitud.cartero);
    final delivered = _countByCategory(EstadoSolicitud.entregado);
    final pending = _countByCategory(EstadoSolicitud.ventanilla);

    final items = [
      (
        total > 0 ? '$total' : '248',
        'Solicitudes hoy',
        '+12% vs. ayer',
        Icons.inventory_2_rounded,
        AppColors.primaryBlue,
      ),
      (
        transit > 0 ? '$transit' : '72',
        'En tránsito',
        '18 carteros activos',
        Icons.local_shipping_rounded,
        AppColors.amber,
      ),
      (
        delivered > 0 ? '$delivered' : '151',
        'Entregadas',
        '61% de la jornada',
        Icons.task_alt_rounded,
        AppColors.success,
      ),
      (
        pending > 0 ? '$pending' : '25',
        'Ventanilla',
        'Pendientes en ventanilla',
        Icons.storefront_rounded,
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
            child: _MetricCard(
              key: ValueKey('metric_${item.$1}_$_refreshKey'),
              value: item.$1,
              label: item.$2,
              detail: item.$3,
              icon: item.$4,
              color: item.$5,
              onTap: () {
                setState(() {
                  _selectedStatus = switch (item.$2) {
                    'En tránsito' => 'EN_REPARTO',
                    'Entregadas' => 'RECIBIDO',
                    'Ventanilla' => 'VENTANILLA',
                    _ => null,
                  };
                  _searchQuery = '';
                  _selectedZone = 'Todas';
                  _selectedDateFilter = 'Toda la jornada';
                  _selectedSection = 1;
                });
              },
            ),
          ),
      ],
    );
  }

  Widget _operations(double width) {
    final compact = width < 1050;
    final pulse = _pulseCard();
    final routes = _routesCard();
    if (compact) {
      return Column(
        children: [
          pulse,
          const SizedBox(height: AppSpacing.lg),
          routes,
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 3, child: pulse),
        const SizedBox(width: AppSpacing.lg),
        Expanded(flex: 2, child: routes),
      ],
    );
  }

  Widget _pulseCard() {
    final total = _allAdminSolicitudes.length;
    final transit = _countByCategory(EstadoSolicitud.transito);
    final delivered = _countByCategory(EstadoSolicitud.entregado);

    final stages = [
      ('Recibidas', total > 0 ? total : 248, 1.0, AppColors.primaryBlue),
      (
        'Clasificadas',
        total > 0 ? (total * 0.86).round() : 214,
        .86,
        AppColors.primaryBlueLight,
      ),
      (
        'En tránsito',
        transit > 0 ? transit : 72,
        total > 0 ? (transit / total).clamp(0.0, 1.0) : .29,
        AppColors.amber,
      ),
      (
        'Entregadas',
        delivered > 0 ? delivered : 151,
        total > 0 ? (delivered / total).clamp(0.0, 1.0) : .61,
        AppColors.success,
      ),
    ];

    return _Panel(
      title: 'Pulso operativo',
      subtitle: 'Movimiento de solicitudes durante la jornada',
      child: Column(
        children: [
          for (var index = 0; index < stages.length; index++) ...[
            _StageRow(
              key: ValueKey('stage_${stages[index].$1}_$_refreshKey'),
              label: stages[index].$1,
              value: stages[index].$2,
              progress: stages[index].$3,
              color: stages[index].$4,
            ),
            if (index < stages.length - 1) const SizedBox(height: 18),
          ],
        ],
      ),
    );
  }

  List<(String label, String stops, String time, Color color)> _routeSummary() {
    final grouped = <String, int>{};
    for (final solicitud in _allAdminSolicitudes) {
      final label = ((solicitud.destino.trim().isNotEmpty)
          ? solicitud.destino
          : solicitud.ciudad.trim().isNotEmpty
          ? solicitud.ciudad
          : widget.region.trim().isNotEmpty
          ? widget.region
          : 'Operativo');
      grouped[label] = (grouped[label] ?? 0) + 1;
    }

    final entries = grouped.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    if (entries.isEmpty) {
      final regionLabel = widget.region.trim().isNotEmpty
          ? widget.region
          : 'Operativo';
      return [
        (
          '$regionLabel · Central',
          'Sin entregas programadas',
          '--:--',
          AppColors.primaryBlue,
        ),
      ];
    }

    final colors = <Color>[
      AppColors.success,
      AppColors.primaryBlue,
      AppColors.amber,
      AppColors.of(context).textMuted,
      AppColors.primaryBlueLight,
    ];
    final times = <String>['08:30', '09:10', '09:40', '10:20', '11:00'];

    return entries.take(4).map((entry) {
      final index = entries.indexOf(entry);
      return (
        entry.key,
        '${entry.value} ${entry.value == 1 ? 'parada' : 'paradas'}',
        times[index.clamp(0, times.length - 1)],
        colors[index.clamp(0, colors.length - 1)],
      );
    }).toList();
  }

  Widget _routesCard() {
    final routes = _routeSummary();
    return _Panel(
      title: 'Salidas programadas',
      subtitle: _isRegionalAdmin
          ? 'Actividad operativa de ${widget.region.trim().isNotEmpty ? widget.region : 'la región'}'
          : 'Próximas rutas del centro operativo',
      child: Column(
        children: [
          for (var index = 0; index < routes.length; index++) ...[
            Row(
              children: [
                Container(
                  width: 10,
                  height: 42,
                  decoration: BoxDecoration(
                    color: routes[index].$4,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: [
                      BoxShadow(
                        color: routes[index].$4.withValues(alpha: 0.35),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        routes[index].$1,
                        style: TextStyle(
                          color: AppColors.of(context).textPrimary,
                          fontSize: AppTextStyles.bodySize,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        routes[index].$2,
                        style: AppTextStyles.bodySecondary.copyWith(
                          fontSize: AppTextStyles.captionSize,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlue.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    routes[index].$3,
                    style: TextStyle(
                      color: AppColors.of(context).primaryBlue,
                      fontWeight: FontWeight.w900,
                      fontSize: AppTextStyles.bodySize,
                    ),
                  ),
                ),
              ],
            ),
            if (index < routes.length - 1)
              Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Divider(height: 1, color: AppColors.of(context).border),
              ),
          ],
        ],
      ),
    );
  }

  Widget _activity() {
    final rows = _adminSolicitudes.isNotEmpty
        ? _adminSolicitudes
              .take(6)
              .map(
                (solicitud) => (
                  solicitud.codigoSolicitud.isEmpty
                      ? 'SOL-${solicitud.id}'
                      : solicitud.codigoSolicitud,
                  solicitud.nombreDestinatario.isEmpty
                      ? 'Sin destinatario'
                      : solicitud.nombreDestinatario,
                  solicitud.destino.isEmpty
                      ? solicitud.ciudad
                      : solicitud.destino,
                  solicitud.estado,
                  _statusColor(solicitud.estado),
                ),
              )
              .toList()
        : const [
            (
              'DE-02481',
              'María Flores',
              'La Paz · Centro',
              'En tránsito',
              AppColors.amber,
            ),
            (
              'DE-02480',
              'Carlos Rojas',
              'El Alto · Norte',
              'Clasificado',
              AppColors.primaryBlue,
            ),
            (
              'DE-02479',
              'Ana Mendoza',
              'La Paz · Sur',
              'Entregado',
              AppColors.success,
            ),
            (
              'DE-02478',
              'Luis Quispe',
              'El Alto · Sur',
              'Incidencia',
              AppColors.danger,
            ),
          ];

    return _Panel(
      title: 'Actividad reciente',
      subtitle: 'Últimos movimientos registrados',
      trailing: TextButton.icon(
        onPressed: () => _selectSection(1), // Ir a Envíos
        icon: const Icon(Icons.arrow_forward_rounded, size: 16),
        label: const Text('Ver envíos'),
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primaryBlue,
          textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: AppTextStyles.bodySize),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_solicitudesError != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                'Nota: Mostrando datos de respaldo ($_solicitudesError)',
                style: const TextStyle(color: AppColors.danger, fontSize: AppTextStyles.captionSize),
              ),
            ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              headingTextStyle: TextStyle(
                color: AppColors.of(context).textSecondary,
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
                DataColumn(label: Text('RUTA')),
                DataColumn(label: Text('ESTADO')),
              ],
              rows: [
                for (final row in rows)
                  DataRow(
                    cells: [
                      DataCell(
                        Text(
                          row.$1,
                          style: TextStyle(
                            color: AppColors.of(context).primaryBlue,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      DataCell(Text(row.$2)),
                      DataCell(Text(row.$3)),
                      DataCell(
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: row.$5.withValues(alpha: .12),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: row.$5.withValues(alpha: .28),
                              width: 1,
                            ),
                          ),
                          child: Text(
                            row.$4,
                            style: TextStyle(
                              color: row.$5,
                              fontSize: AppTextStyles.captionSize,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // SECCIÓN 1: ENVÍOS
  // ==========================================
  Widget _shipmentsSection(double width) {
    final statusCards = [
      (
        'Ventanilla',
        '${_countByCategory(EstadoSolicitud.ventanilla)}',
        'Pendientes en ventanilla',
        AppColors.danger,
        Icons.storefront_rounded,
      ),
      (
        'En tránsito',
        '${_countByCategory(EstadoSolicitud.transito) + _countByCategory(EstadoSolicitud.cartero)}',
        'Movilidad activa',
        AppColors.amber,
        Icons.local_shipping_rounded,
      ),
      (
        'Entregadas',
        '${_countByCategory(EstadoSolicitud.entregado)}',
        'Cierre operativo',
        AppColors.success,
        Icons.check_circle_outline_rounded,
      ),
      (
        'Incidencias',
        '${_countByCategory(EstadoSolicitud.devolucion) + _countByCategory(EstadoSolicitud.cancelado)}',
        'Revisión requerida',
        AppColors.primaryBlue,
        Icons.assignment_late_outlined,
      ),
    ];

    final visibleShipments = _filteredShipmentResults();

    return Column(
      children: [
        _Panel(
          title: 'Gestión central de envíos',
          subtitle:
              'Búsqueda, filtros y trazabilidad de paquetes en tiempo real',
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.institutionalYellow.withValues(alpha: 0.22),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: AppColors.institutionalYellow,
                width: 1.2,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.inventory_2_rounded,
                  size: 13,
                  color: AppColors.primaryBlueDark,
                ),
                const SizedBox(width: 5),
                Text(
                  '${visibleShipments.length} ENVÍOS',
                  style: TextStyle(
                    color: AppColors.of(context).primaryBlueDark,
                    fontSize: AppTextStyles.captionSize,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.4,
                  ),
                ),
              ],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Buscador blanco y limpio
              Container(
                decoration: BoxDecoration(
                  color: AppColors.of(context).surface,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryBlueDark.withValues(alpha: 0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: TextField(
                  onChanged: (value) => setState(() => _searchQuery = value),
                  decoration: InputDecoration(
                    hintText: 'Buscar envíos',
                    hintStyle: TextStyle(
                      color: AppColors.of(context).textMuted,
                      fontSize: AppTextStyles.bodySize,
                    ),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: AppColors.primaryBlue,
                    ),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded, size: 18),
                            color: AppColors.of(context).textMuted,
                            onPressed: () => setState(() => _searchQuery = ''),
                          )
                        : null,
                    filled: true,
                    fillColor: AppColors.of(context).surface,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: AppColors.of(context).border,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: AppColors.of(context).border,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(
                        color: AppColors.primaryBlue,
                        width: 1.8,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              // Filtros en tarjetas blancas
              Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 48,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: AppColors.of(context).surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.of(context).border),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primaryBlueDark.withValues(
                              alpha: 0.03,
                            ),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _selectedZone,
                          isExpanded: true,
                          dropdownColor: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          style: TextStyle(
                            color: AppColors.of(context).primaryBlueDark,
                            fontSize: AppTextStyles.bodySize,
                            fontWeight: FontWeight.w700,
                          ),
                          icon: const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: AppColors.primaryBlue,
                          ),
                          items: [
                            DropdownMenuItem(
                              value: 'Todas',
                              child: Text(
                                'Zona: Todas',
                                style: TextStyle(
                                  color: AppColors.of(context).primaryBlueDark,
                                  fontWeight: FontWeight.w700,
                                  fontSize: AppTextStyles.bodySize,
                                ),
                              ),
                            ),
                            DropdownMenuItem(
                              value: 'Norte',
                              child: Text(
                                'Zona: Norte',
                                style: TextStyle(
                                  color: AppColors.of(context).primaryBlueDark,
                                  fontWeight: FontWeight.w700,
                                  fontSize: AppTextStyles.bodySize,
                                ),
                              ),
                            ),
                            DropdownMenuItem(
                              value: 'Centro',
                              child: Text(
                                'Zona: Centro',
                                style: TextStyle(
                                  color: AppColors.of(context).primaryBlueDark,
                                  fontWeight: FontWeight.w700,
                                  fontSize: AppTextStyles.bodySize,
                                ),
                              ),
                            ),
                            DropdownMenuItem(
                              value: 'Sur',
                              child: Text(
                                'Zona: Sur',
                                style: TextStyle(
                                  color: AppColors.of(context).primaryBlueDark,
                                  fontWeight: FontWeight.w700,
                                  fontSize: AppTextStyles.bodySize,
                                ),
                              ),
                            ),
                          ],
                          onChanged: (value) {
                            if (value != null) {
                              setState(() => _selectedZone = value);
                            }
                          },
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Container(
                      height: 48,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: AppColors.of(context).surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.of(context).border),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primaryBlueDark.withValues(
                              alpha: 0.03,
                            ),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _selectedDateFilter,
                          isExpanded: true,
                          dropdownColor: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          style: TextStyle(
                            color: AppColors.of(context).primaryBlueDark,
                            fontSize: AppTextStyles.bodySize,
                            fontWeight: FontWeight.w700,
                          ),
                          icon: const Icon(
                            Icons.calendar_today_rounded,
                            color: AppColors.primaryBlue,
                            size: 18,
                          ),
                          items: [
                            DropdownMenuItem(
                              value: 'Toda la jornada',
                              child: Text(
                                'Toda la jornada',
                                style: TextStyle(
                                  color: AppColors.of(context).primaryBlueDark,
                                  fontWeight: FontWeight.w700,
                                  fontSize: AppTextStyles.bodySize,
                                ),
                              ),
                            ),
                            DropdownMenuItem(
                              value: 'Hoy',
                              child: Text(
                                'Hoy',
                                style: TextStyle(
                                  color: AppColors.of(context).primaryBlueDark,
                                  fontWeight: FontWeight.w700,
                                  fontSize: AppTextStyles.bodySize,
                                ),
                              ),
                            ),
                            DropdownMenuItem(
                              value: 'Últimos 7 días',
                              child: Text(
                                'Últimos 7 días',
                                style: TextStyle(
                                  color: AppColors.of(context).primaryBlueDark,
                                  fontWeight: FontWeight.w700,
                                  fontSize: AppTextStyles.bodySize,
                                ),
                              ),
                            ),
                            DropdownMenuItem(
                              value: 'Últimos 30 días',
                              child: Text(
                                'Últimos 30 días',
                                style: TextStyle(
                                  color: AppColors.of(context).primaryBlueDark,
                                  fontWeight: FontWeight.w700,
                                  fontSize: AppTextStyles.bodySize,
                                ),
                              ),
                            ),
                          ],
                          onChanged: (value) {
                            if (value != null) {
                              setState(() => _selectedDateFilter = value);
                            }
                          },
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              // Pills de filtro rápido por estado
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _filterChip(
                      label: 'Todos',
                      count: _allAdminSolicitudes.length,
                      selected: _selectedStatus == null,
                      onTap: () => setState(() => _selectedStatus = null),
                      color: AppColors.primaryBlue,
                    ),
                    const SizedBox(width: 8),
                    _filterChip(
                      label: 'Ventanilla',
                      count: _countByCategory(EstadoSolicitud.ventanilla),
                      selected: _selectedStatus == 'VENTANILLA',
                      onTap: () => setState(
                        () => _selectedStatus = _selectedStatus == 'VENTANILLA'
                            ? null
                            : 'VENTANILLA',
                      ),
                      color: AppColors.danger,
                    ),
                    const SizedBox(width: 8),
                    _filterChip(
                      label: 'En tránsito',
                      count:
                          _countByCategory(EstadoSolicitud.transito) +
                          _countByCategory(EstadoSolicitud.cartero),
                      selected: _selectedStatus == 'EN_REPARTO',
                      onTap: () => setState(
                        () => _selectedStatus == 'EN_REPARTO'
                            ? null
                            : 'EN_REPARTO',
                      ),
                      color: AppColors.amber,
                    ),
                    const SizedBox(width: 8),
                    _filterChip(
                      label: 'Entregadas',
                      count: _countByCategory(EstadoSolicitud.entregado),
                      selected: _selectedStatus == 'RECIBIDO',
                      onTap: () => setState(
                        () => _selectedStatus = _selectedStatus == 'RECIBIDO'
                            ? null
                            : 'RECIBIDO',
                      ),
                      color: AppColors.success,
                    ),
                    const SizedBox(width: 8),
                    _filterChip(
                      label: 'Incidencias',
                      count:
                          _countByCategory(EstadoSolicitud.devolucion) +
                          _countByCategory(EstadoSolicitud.cancelado),
                      selected: _selectedStatus == 'DEVOLUCION',
                      onTap: () => setState(
                        () => _selectedStatus = _selectedStatus == 'DEVOLUCION'
                            ? null
                            : 'DEVOLUCION',
                      ),
                      color: AppColors.primaryBlue,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // Tarjetas KPI de métricas en cuadrícula adaptativa (2 columnas móvil, 4 escritorio)
              LayoutBuilder(
                builder: (context, constraints) {
                  final availableWidth = constraints.maxWidth;
                  final crossAxisCount = availableWidth >= 720 ? 4 : 2;
                  const spacing = 10.0;
                  final cardWidth =
                      (availableWidth - (spacing * (crossAxisCount - 1))) /
                      crossAxisCount;

                  return Wrap(
                    runSpacing: spacing,
                    children: [
                      for (var i = 0; i < statusCards.length; i++)
                        () {
                          final item = statusCards[i];
                          final statusKey = i == 0
                              ? 'VENTANILLA'
                              : i == 1
                              ? 'EN_REPARTO'
                              : i == 2
                              ? 'RECIBIDO'
                              : 'DEVOLUCION';
                          final isSelected = _selectedStatus == statusKey;

                          return Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: () {
                                setState(() {
                                  _selectedStatus = isSelected
                                      ? null
                                      : statusKey;
                                });
                              },
                              borderRadius: BorderRadius.circular(14),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 220),
                                curve: Curves.easeOutCubic,
                                width: cardWidth,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 13,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? item.$4.withValues(alpha: 0.08)
                                      : Colors.white,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: isSelected
                                        ? item.$4
                                        : AppColors.of(
                                            context,
                                          ).border.withValues(alpha: 0.75),
                                    width: isSelected ? 1.8 : 1,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: isSelected
                                          ? item.$4.withValues(alpha: 0.16)
                                          : AppColors.primaryBlueDark
                                                .withValues(alpha: 0.03),
                                      blurRadius: isSelected ? 10 : 5,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Container(
                                          width: 32,
                                          height: 32,
                                          decoration: BoxDecoration(
                                            color: item.$4.withValues(
                                              alpha: 0.12,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                          ),
                                          child: Icon(
                                            item.$5,
                                            color: item.$4,
                                            size: 16,
                                          ),
                                        ),
                                        AnimatedContainer(
                                          duration: const Duration(
                                            milliseconds: 200,
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: isSelected
                                                ? item.$4
                                                : item.$4.withValues(
                                                    alpha: 0.10,
                                                  ),
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                          ),
                                          child: Text(
                                            isSelected ? 'ACTIVO' : 'FILTRAR',
                                            style: TextStyle(
                                              color: isSelected
                                                  ? Colors.white
                                                  : item.$4,
                                              fontSize: AppTextStyles.captionSize,
                                              fontWeight: FontWeight.w900,
                                              letterSpacing: 0.4,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    TweenAnimationBuilder<double>(
                                      tween: Tween<double>(
                                        begin: 0.0,
                                        end: double.tryParse(item.$2) ?? 0.0,
                                      ),
                                      duration: const Duration(
                                        milliseconds: 600,
                                      ),
                                      curve: Curves.easeOutCubic,
                                      builder: (context, val, child) {
                                        return Text(
                                          '${val.round()}',
                                          style: TextStyle(
                                            color: isSelected
                                                ? item.$4
                                                : AppColors.of(
                                                    context,
                                                  ).primaryBlueDark,
                                            fontSize: AppTextStyles.sectionSize,
                                            fontWeight: FontWeight.w900,
                                            height: 1.1,
                                          ),
                                        );
                                      },
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      item.$1,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: isSelected
                                            ? item.$4
                                            : AppColors.of(
                                                context,
                                              ).primaryBlueDark,
                                        fontSize: AppTextStyles.captionSize,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 1),
                                    Text(
                                      item.$3,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: AppTextStyles.captionSize,
                                        color: AppColors.of(context).textMuted,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }(),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        _Panel(
          title: 'Listado de envíos',
          subtitle: '${visibleShipments.length} paquetes encontrados',
          trailing:
              (_searchQuery.isNotEmpty ||
                  _selectedZone != 'Todas' ||
                  _selectedStatus != null)
              ? TextButton.icon(
                  onPressed: () {
                    setState(() {
                      _searchQuery = '';
                      _selectedZone = 'Todas';
                      _selectedDateFilter = 'Toda la jornada';
                      _selectedStatus = null;
                    });
                  },
                  icon: const Icon(Icons.filter_alt_off_rounded, size: 16),
                  label: const Text('Limpiar filtros'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primaryBlue,
                    textStyle: const TextStyle(
                      fontSize: AppTextStyles.captionSize,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                )
              : null,
          child: Column(
            children: [
              if (visibleShipments.isEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 40,
                    horizontal: 20,
                  ),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.of(context).surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.of(context).border),
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 68,
                        height: 68,
                        decoration: BoxDecoration(
                          color: AppColors.primaryBlue.withValues(alpha: 0.08),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.inventory_2_outlined,
                          size: 34,
                          color: AppColors.primaryBlue,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No se encontraron envíos para el filtro aplicado.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.of(context).primaryBlueDark,
                          fontSize: AppTextStyles.bodySize,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Intenta ajustar la búsqueda o cambiar los filtros de zona y estado.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.of(context).textSecondary,
                          fontSize: AppTextStyles.bodySize,
                        ),
                      ),
                      const SizedBox(height: 18),
                      ElevatedButton.icon(
                        onPressed: () {
                          setState(() {
                            _searchQuery = '';
                            _selectedZone = 'Todas';
                            _selectedDateFilter = 'Toda la jornada';
                            _selectedStatus = null;
                          });
                        },
                        icon: const Icon(Icons.refresh_rounded, size: 16),
                        label: const Text('Restablecer filtros'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryBlue,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 10,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else
                for (final solicitud in visibleShipments.take(20)) ...[
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: AppColors.of(context).surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.of(context).border),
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
                    child: Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(16),
                      child: InkWell(
                        onTap: () => _showShipmentDetail(solicitud),
                        borderRadius: BorderRadius.circular(16),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Cabecera: Código, Tarifa y Estado
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Flexible(
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Flexible(
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppColors.primaryBlue
                                                  .withValues(alpha: 0.09),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              border: Border.all(
                                                color: AppColors.primaryBlue
                                                    .withValues(alpha: 0.25),
                                              ),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                const Icon(
                                                  Icons.qr_code_rounded,
                                                  size: 14,
                                                  color: AppColors.primaryBlue,
                                                ),
                                                const SizedBox(width: 5),
                                                Flexible(
                                                  child: Text(
                                                    solicitud
                                                            .codigoSolicitud
                                                            .isEmpty
                                                        ? 'SOL-${solicitud.id}'
                                                        : solicitud
                                                              .codigoSolicitud,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      color: AppColors
                                                          .primaryBlueDark,
                                                      fontSize: AppTextStyles.captionSize,
                                                      fontWeight:
                                                          FontWeight.w900,
                                                      letterSpacing: 0.2,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 7,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.institutionalYellow
                                                .withValues(alpha: 0.22),
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                          ),
                                          child: Text(
                                            '${solicitud.precio.toStringAsFixed(0)} Bs.',
                                            style: TextStyle(
                                              color: AppColors.of(
                                                context,
                                              ).primaryBlueDark,
                                              fontSize: AppTextStyles.captionSize,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  // Badge de estado
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _statusColor(
                                        solicitud.estado,
                                      ).withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: _statusColor(
                                          solicitud.estado,
                                        ).withValues(alpha: 0.3),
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
                                            color: _statusColor(
                                              solicitud.estado,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 5),
                                        Text(
                                          solicitud.estado,
                                          style: TextStyle(
                                            color: _statusColor(
                                              solicitud.estado,
                                            ),
                                            fontSize: AppTextStyles.captionSize,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Divider(
                                height: 1,
                                color: AppColors.of(context).border,
                              ),
                              const SizedBox(height: 12),
                              // Cuerpo: Destinatario, Ruta y Botón Detalle
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: _statusColor(
                                        solicitud.estado,
                                      ).withValues(alpha: 0.10),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(
                                      Icons.local_shipping_outlined,
                                      color: _statusColor(solicitud.estado),
                                      size: 22,
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          solicitud.nombreDestinatario.isEmpty
                                              ? 'Destinatario no especificado'
                                              : solicitud.nombreDestinatario,
                                          style: TextStyle(
                                            color: AppColors.of(
                                              context,
                                            ).primaryBlueDark,
                                            fontSize: AppTextStyles.bodySize,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Row(
                                          children: [
                                            Icon(
                                              Icons.location_on_outlined,
                                              size: 14,
                                              color: AppColors.of(
                                                context,
                                              ).textMuted,
                                            ),
                                            const SizedBox(width: 4),
                                            Expanded(
                                              child: Text(
                                                'Ruta: ${solicitud.origen.isEmpty ? "La Paz" : solicitud.origen} → ${solicitud.destino.isEmpty ? solicitud.ciudad : solicitud.destino}',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: AppTextStyles
                                                    .bodySecondary
                                                    .copyWith(fontSize: AppTextStyles.captionSize),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  // Botón Detalle visible y estilizado
                                  OutlinedButton.icon(
                                    onPressed: () =>
                                        _showShipmentDetail(solicitud),
                                    icon: const Icon(
                                      Icons.visibility_outlined,
                                      size: 15,
                                    ),
                                    label: const Text('Detalle'),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: AppColors.primaryBlue,
                                      side: const BorderSide(
                                        color: AppColors.primaryBlue,
                                        width: 1.2,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 10,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      textStyle: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: AppTextStyles.bodySize,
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
                  ),
                ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _filterChip({
    required String label,
    required int count,
    required bool selected,
    required VoidCallback onTap,
    required Color color,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: selected ? color : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? color : AppColors.of(context).border,
              width: selected ? 1.5 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: selected
                    ? color.withValues(alpha: 0.25)
                    : Colors.black.withValues(alpha: 0.03),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: selected
                      ? Colors.white
                      : AppColors.of(context).primaryBlueDark,
                  fontSize: AppTextStyles.captionSize,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: selected
                      ? Colors.white.withValues(alpha: 0.25)
                      : AppColors.primaryBlue.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(
                    color: selected
                        ? Colors.white
                        : AppColors.of(context).primaryBlue,
                    fontSize: AppTextStyles.captionSize,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================
  // SECCIÓN 2: CARTEROS
  // ==========================================
  Widget _couriersSection() {
    final couriers = [
      (
        'Cartero Norte · Juan Pérez',
        _countByCategory(EstadoSolicitud.transito) ~/ 2 + 12,
        0.83,
        '83% cumplimiento',
        AppColors.amber,
        'Zona Norte & El Alto',
      ),
      (
        'Cartero Centro · Marco Morales',
        _countByCategory(EstadoSolicitud.ventanilla) ~/ 2 + 16,
        0.72,
        '72% atención',
        AppColors.primaryBlue,
        'Casco Urbano & Miraflores',
      ),
      (
        'Cartero Sur · David Choque',
        _countByCategory(EstadoSolicitud.entregado) ~/ 2 + 20,
        0.91,
        '91% efectividad',
        AppColors.success,
        'Calacoto & San Miguel',
      ),
      (
        'Cartero Enlace · Rodrigo Silva',
        8,
        0.95,
        '95% entregas rápidas',
        AppColors.primaryBlueLight,
        'Rutas interdepartamentales',
      ),
    ];

    return _Panel(
      title: 'Rendimiento de carteros',
      subtitle: 'Control de carga horaria, zonas operativas y efectividad',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.of(context).surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.of(context).border),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.filter_alt_outlined,
                  color: AppColors.primaryBlue,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  'Filtrar por zona',
                  style: TextStyle(
                    color: AppColors.of(context).primaryBlueDark,
                    fontWeight: FontWeight.w700,
                    fontSize: AppTextStyles.bodySize,
                  ),
                ),
                const Spacer(),
                DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedZone,
                    items: const [
                      DropdownMenuItem(
                        value: 'Todas',
                        child: Text('Todas las zonas'),
                      ),
                      DropdownMenuItem(
                        value: 'Norte',
                        child: Text('Zona Norte'),
                      ),
                      DropdownMenuItem(
                        value: 'Centro',
                        child: Text('Zona Centro'),
                      ),
                      DropdownMenuItem(value: 'Sur', child: Text('Zona Sur')),
                    ],
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedZone = val);
                    },
                  ),
                ),
              ],
            ),
          ),
          for (final courier in couriers)
            Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.of(context).surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.of(context).border),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primaryBlueDark.withValues(alpha: 0.04),
                    blurRadius: 10,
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
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              courier.$5.withValues(alpha: 0.20),
                              courier.$5.withValues(alpha: 0.06),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: courier.$5.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Icon(
                          Icons.local_shipping_rounded,
                          color: courier.$5,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              courier.$1,
                              style: TextStyle(
                                color: AppColors.of(context).primaryBlueDark,
                                fontSize: AppTextStyles.bodySize,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              courier.$6,
                              style: TextStyle(
                                color: AppColors.of(context).textSecondary,
                                fontSize: AppTextStyles.captionSize,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryBlue.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${courier.$2} envíos',
                          style: TextStyle(
                            color: AppColors.of(context).primaryBlue,
                            fontSize: AppTextStyles.bodySize,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: TweenAnimationBuilder<double>(
                            tween: Tween<double>(begin: 0.0, end: courier.$3),
                            duration: const Duration(milliseconds: 900),
                            curve: Curves.easeOutCubic,
                            builder: (context, val, child) {
                              return LinearProgressIndicator(
                                value: val,
                                minHeight: 8,
                                color: courier.$5,
                                backgroundColor: AppColors.of(context).border,
                              );
                            },
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        courier.$4,
                        style: TextStyle(
                          color: courier.$5,
                          fontSize: AppTextStyles.captionSize,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Align(
                    alignment: Alignment.centerRight,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Asignando envíos a ${courier.$1}...',
                            ),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                      icon: const Icon(Icons.assignment_ind_outlined, size: 16),
                      label: const Text('Asignar a cartero'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryBlue,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 9,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        textStyle: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: AppTextStyles.captionSize,
                        ),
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

  // ==========================================
  // SECCIÓN 3: CLIENTES
  // ==========================================
  Widget _clientsSection() {
    final names = <String, int>{};
    for (final solicitud in _allAdminSolicitudes) {
      final client = solicitud.nombreDestinatario.isEmpty
          ? 'Destinatario General'
          : solicitud.nombreDestinatario;
      names.update(client, (value) => value + 1, ifAbsent: () => 1);
    }

    final topClients = names.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final displayClients = topClients.isNotEmpty
        ? topClients.take(6).toList()
        : [
            const MapEntry('Importadora Andina S.R.L.', 18),
            const MapEntry('Droguería San José', 14),
            const MapEntry('Consultora Jurídica La Paz', 11),
            const MapEntry('Editorial Los Andes', 9),
            const MapEntry('Textiles del Valle', 7),
          ];

    return _Panel(
      title: 'Destinatarios y clientes recurrentes',
      subtitle: 'Cuentas con mayor volumen de solicitudes en el sistema',
      child: Column(
        children: [
          for (var i = 0; i < displayClients.length; i++) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.of(context).surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.of(context).border),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primaryBlueDark.withValues(alpha: 0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: i == 0
                          ? AppColors.institutionalYellow
                          : AppColors.primaryBlue.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        '#${i + 1}',
                        style: TextStyle(
                          color: i == 0
                              ? AppColors.of(context).primaryBlueDark
                              : AppColors.of(context).primaryBlue,
                          fontWeight: FontWeight.w900,
                          fontSize: AppTextStyles.bodySize,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          displayClients[i].key,
                          style: TextStyle(
                            color: AppColors.of(context).primaryBlueDark,
                            fontSize: AppTextStyles.bodySize,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Cliente corporativo verificado',
                          style: TextStyle(
                            color: AppColors.of(context).textSecondary,
                            fontSize: AppTextStyles.captionSize,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlue.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${displayClients[i].value} envíos',
                      style: TextStyle(
                        color: AppColors.of(context).primaryBlue,
                        fontSize: AppTextStyles.captionSize,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ==========================================
  // SECCIÓN 4: REPORTES
  // ==========================================
  Widget _reportsSection() {
    final total = _allAdminSolicitudes.length;
    final ventanilla = _countByCategory(EstadoSolicitud.ventanilla);
    final transito = _countByCategory(EstadoSolicitud.transito);
    final entregadas = _countByCategory(EstadoSolicitud.entregado);
    final incidencias =
        _countByCategory(EstadoSolicitud.devolucion) +
        _countByCategory(EstadoSolicitud.cancelado);

    final states = [
      ('Ventanilla', ventanilla > 0 ? ventanilla : 24, AppColors.danger),
      ('Tránsito', transito > 0 ? transito : 72, AppColors.amber),
      ('Entregadas', entregadas > 0 ? entregadas : 151, AppColors.success),
      ('Incidencias', incidencias > 0 ? incidencias : 6, AppColors.primaryBlue),
    ];

    final grandTotal = total > 0 ? total : 253;

    return _Panel(
      title: 'Informes e indicadores operativos',
      subtitle: 'Resumen consolidado y exportación oficial en PDF',
      trailing: ElevatedButton.icon(
        onPressed: () async {
          final estados = <String, int>{
            'Ventanilla': ventanilla,
            'Transito': transito,
            'Entregadas': entregadas,
            'Incidencias': incidencias,
          };
          try {
            await AdminReportPdfService.descargar(
              solicitudes: _allAdminSolicitudes,
              estados: estados,
              zona: _selectedZone,
              periodo: _selectedDateFilter,
            );
          } catch (error) {
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('No se pudo generar el reporte: $error'),
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        },
        icon: const Icon(Icons.picture_as_pdf_rounded, size: 18),
        label: const Text('Exportar reporte'),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryBlue,
          foregroundColor: Colors.white,
          elevation: 2,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: AppTextStyles.bodySize),
        ),
      ),
      child: Column(
        children: [
          for (final state in states)
            Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        state.$1,
                        style: TextStyle(
                          color: AppColors.of(context).textPrimary,
                          fontSize: AppTextStyles.bodySize,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${state.$2} (${((state.$2 / grandTotal) * 100).toStringAsFixed(1)}%)',
                        style: TextStyle(
                          color: state.$3,
                          fontSize: AppTextStyles.bodySize,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(
                        begin: 0.0,
                        end: (state.$2 / grandTotal).clamp(0.0, 1.0),
                      ),
                      duration: const Duration(milliseconds: 900),
                      curve: Curves.easeOutCubic,
                      builder: (context, val, child) {
                        return LinearProgressIndicator(
                          minHeight: 11,
                          value: val,
                          color: state.$3,
                          backgroundColor: AppColors.of(context).border,
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  // ==========================================
  // SECCIÓN 5: ALERTAS
  // ==========================================
  Widget _alertsSection() {
    final ventanilla = _countByCategory(EstadoSolicitud.ventanilla);
    final devolucion = _countByCategory(EstadoSolicitud.devolucion);

    final alerts = [
      (
        'Solicitudes en ventanilla',
        ventanilla > 0
            ? 'Existen $ventanilla paquetes esperando atención y despacho en ventanilla central.'
            : 'Atención al día: No se registran cuellos de botella en ventanilla.',
        ventanilla > 0 ? AppColors.danger : AppColors.success,
        Icons.storefront_rounded,
      ),
      (
        'Seguimiento de devoluciones',
        devolucion > 0
            ? 'Se registran $devolucion devoluciones pendientes de auditoría e inspección.'
            : 'Devoluciones bajo control: Todas las incidencias previas fueron resueltas.',
        devolucion > 0 ? AppColors.amber : AppColors.success,
        Icons.assignment_return_outlined,
      ),
      (
        'Sincronización operativa',
        _solicitudesError == null
            ? 'La conexión con el servidor central opera con latencia óptima.'
            : 'Advertencia: La última sincronización reportó latencia o error de red.',
        _solicitudesError == null ? AppColors.success : AppColors.danger,
        Icons.cloud_sync_rounded,
      ),
    ];

    return _Panel(
      title: 'Alertas operativas',
      subtitle: 'Notificaciones críticas para supervisión en tiempo real',
      child: Column(
        children: [
          for (final alert in alerts)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.of(context).surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.of(context).border),
                boxShadow: [
                  BoxShadow(
                    color: alert.$3.withValues(alpha: 0.06),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: alert.$3.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(alert.$4, color: alert.$3, size: 22),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          alert.$1,
                          style: TextStyle(
                            color: AppColors.of(context).primaryBlueDark,
                            fontSize: AppTextStyles.bodySize,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          alert.$2,
                          style: AppTextStyles.bodySecondary.copyWith(
                            fontSize: AppTextStyles.bodySize,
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
    );
  }

  // ==========================================
  // SECCIÓN 6: AUDITORÍA
  // ==========================================
  Widget _auditSection() {
    final auditLogs = [
      (
        'DE-02481',
        'Cambio a estado En tránsito',
        'Operador Ventanilla 2',
        '10:14 AM',
        AppColors.amber,
      ),
      (
        'DE-02480',
        'Clasificación a ruta Norte',
        'Supervisor Centro',
        '09:52 AM',
        AppColors.primaryBlue,
      ),
      (
        'DE-02479',
        'Confirmación de entrega con firma',
        'Cartero David Choque',
        '09:30 AM',
        AppColors.success,
      ),
      (
        'DE-02478',
        'Registro de incidencia en dirección',
        'Cartero Juan Pérez',
        '08:45 AM',
        AppColors.danger,
      ),
      (
        'DE-02477',
        'Recepción en almacén central',
        'Operador Almacén',
        '08:10 AM',
        AppColors.primaryBlueDark,
      ),
    ];

    return _Panel(
      title: 'Trazabilidad y auditoría de eventos',
      subtitle:
          'Registro cronológico inmutable de cambios de estado y acciones',
      child: Column(
        children: [
          for (final log in auditLogs)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.of(context).surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.of(context).border),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primaryBlueDark.withValues(alpha: 0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: log.$5.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.history_toggle_off,
                      color: log.$5,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              log.$1,
                              style: TextStyle(
                                color: AppColors.of(context).primaryBlue,
                                fontSize: AppTextStyles.bodySize,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '· ${log.$4}',
                              style: TextStyle(
                                color: AppColors.of(context).textMuted,
                                fontSize: AppTextStyles.captionSize,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          log.$2,
                          style: TextStyle(
                            color: AppColors.of(context).textPrimary,
                            fontSize: AppTextStyles.bodySize,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Responsable: ${log.$3}',
                          style: AppTextStyles.bodySecondary.copyWith(
                            fontSize: AppTextStyles.captionSize,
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
    );
  }

  // ==========================================
  // MODAL DETALLE DE ENVÍO
  // ==========================================
  void _showShipmentDetail(SolicitudModel solicitud) {
    final code = solicitud.codigoSolicitud.isEmpty
        ? 'SOL-${solicitud.id}'
        : solicitud.codigoSolicitud;
    final statusColor = _statusColor(solicitud.estado);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => SafeArea(
        child: Container(
          margin: const EdgeInsets.only(top: 40),
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
          decoration: BoxDecoration(
            color: AppColors.of(context).surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            boxShadow: [
              BoxShadow(
                color: Color(0x29000000),
                blurRadius: 24,
                offset: Offset(0, -6),
              ),
            ],
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 5,
                    margin: const EdgeInsets.only(top: 4, bottom: 12),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        gradient: AppColors.blueGradient,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.inventory_2_outlined,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            code,
                            style: TextStyle(
                              color: AppColors.of(context).primaryBlueDark,
                              fontSize: AppTextStyles.titleSize,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          Text(
                            'Detalle completo del paquete',
                            style: TextStyle(
                              color: AppColors.of(context).textSecondary,
                              fontSize: AppTextStyles.captionSize,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Cerrar',
                      onPressed: () => Navigator.of(sheetContext).pop(),
                      icon: Icon(
                        Icons.close_rounded,
                        color: AppColors.of(context).textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: statusColor.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: statusColor,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Estado actual: ${solicitud.estado}',
                        style: TextStyle(
                          color: statusColor,
                          fontSize: AppTextStyles.bodySize,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                _detailTile(
                  icon: Icons.person_outline_rounded,
                  label: 'Destinatario',
                  value: solicitud.nombreDestinatario.isEmpty
                      ? 'Sin destinatario registrado'
                      : solicitud.nombreDestinatario,
                ),
                _detailTile(
                  icon: Icons.map_outlined,
                  label: 'Ruta y Destino',
                  value:
                      '${solicitud.origen.isEmpty ? "Origen no def." : solicitud.origen} → ${solicitud.destino.isEmpty ? solicitud.ciudad : solicitud.destino}',
                ),
                _detailTile(
                  icon: Icons.location_on_outlined,
                  label: 'Dirección de entrega',
                  value: solicitud.direccion.isEmpty
                      ? 'Sin dirección registrada'
                      : solicitud.direccion,
                ),
                _detailTile(
                  icon: Icons.payments_outlined,
                  label: 'Tarifa del servicio',
                  value: '${solicitud.precio.toStringAsFixed(2)} Bs.',
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryBlue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      textStyle: const TextStyle(
                        fontSize: AppTextStyles.bodySize,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    child: const Text('Entendido'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _detailTile({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: AppColors.primaryBlue.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: AppColors.primaryBlue, size: 17),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: AppColors.of(context).textSecondary,
                    fontSize: AppTextStyles.captionSize,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    color: AppColors.of(context).textPrimary,
                    fontSize: AppTextStyles.bodySize,
                    fontWeight: FontWeight.w700,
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

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback? onTap;

  const _NavItem({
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
        color: selected ? AppColors.primaryBlue : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        boxShadow: selected
            ? [
                BoxShadow(
                  color: AppColors.primaryBlue.withValues(alpha: 0.35),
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
                  color: selected ? Colors.white : const Color(0xFFC7DBEF),
                  size: 21,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      color: Colors.white,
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
                      color: AppColors.institutionalYellow,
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

class _MetricCard extends StatelessWidget {
  final String value;
  final String label;
  final String detail;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  const _MetricCard({
    super.key,
    required this.value,
    required this.label,
    required this.detail,
    required this.icon,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final intTarget = int.tryParse(value) ?? 0;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          constraints: const BoxConstraints(minHeight: 150),
          decoration: BoxDecoration(
            color: AppColors.of(context).surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppColors.of(context).border.withValues(alpha: 0.8),
            ),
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(icon, color: color, size: 18),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'FILTRAR',
                      style: TextStyle(
                        color: color,
                        fontSize: AppTextStyles.captionSize,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 9),
              TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0.0, end: intTarget.toDouble()),
                duration: const Duration(milliseconds: 900),
                curve: Curves.easeOutCubic,
                builder: (context, animVal, child) {
                  return Text(
                    '${animVal.round()}',
                    style: AppTextStyles.statValue.copyWith(
                      fontSize: AppTextStyles.sectionSize,
                      fontWeight: FontWeight.w900,
                    ),
                  );
                },
              ),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.of(context).textPrimary,
                  fontSize: AppTextStyles.bodySize,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                detail,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.of(context).textMuted,
                  fontSize: AppTextStyles.captionSize,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget child;
  final Widget? trailing;

  const _Panel({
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
            color: AppColors.primaryBlueDark.withValues(alpha: 0.06),
            blurRadius: 18,
            offset: const Offset(0, 6),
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
                      style: AppTextStyles.sectionTitle.copyWith(fontSize: AppTextStyles.headingSize),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: AppTextStyles.bodySecondary.copyWith(fontSize: AppTextStyles.bodySize),
                    ),
                  ],
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 22),
          child,
        ],
      ),
    );
  }
}

class _StageRow extends StatelessWidget {
  final String label;
  final int value;
  final double progress;
  final Color color;

  const _StageRow({
    super.key,
    required this.label,
    required this.value,
    required this.progress,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 95,
          child: Text(
            label,
            style: TextStyle(
              color: AppColors.of(context).textSecondary,
              fontSize: AppTextStyles.bodySize,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Expanded(
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0.0, end: progress),
            duration: const Duration(milliseconds: 1000),
            curve: Curves.easeOutCubic,
            builder: (context, animProgress, child) {
              return ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: animProgress,
                  minHeight: 10,
                  color: color,
                  backgroundColor: AppColors.of(context).border,
                ),
              );
            },
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 38,
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0.0, end: value.toDouble()),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (context, animVal, child) {
              return Text(
                '${animVal.round()}',
                textAlign: TextAlign.right,
                style: TextStyle(
                  color: AppColors.of(context).primaryBlueDark,
                  fontSize: AppTextStyles.bodySize,
                  fontWeight: FontWeight.w900,
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
