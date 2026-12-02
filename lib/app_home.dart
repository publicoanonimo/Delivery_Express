import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'models/cliente_model.dart';
import 'providers/auth_provider.dart';
import 'providers/cliente_panel_provider.dart';
import 'providers/historial_provider.dart';
import 'providers/notification_provider.dart';
import 'screens/crear_solicitud_screen.dart';
import 'screens/historial_screen.dart';
import 'screens/login_screen.dart';
import 'screens/panel_screen.dart';
import 'screens/seguimiento_screen.dart';
import 'theme/app_colors.dart';
import 'theme/app_text_styles.dart';
import 'widgets/notification_inbox_sheet.dart';
import 'widgets/client_profile_menu.dart';
import 'widgets/client_top_bar.dart';
import 'widgets/client_page_layout.dart';

class AppHome extends ConsumerStatefulWidget {
  final int initialTab;

  const AppHome({super.key, this.initialTab = 0});

  @override
  ConsumerState<AppHome> createState() => _AppHomeState();
}

class _AppHomeState extends ConsumerState<AppHome> with WidgetsBindingObserver {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  late final PageController _pageController;
  late final List<Widget> _screens;
  late int _currentIndex;
  ProviderSubscription<AuthState>? _authSubscription;
  Timer? _statusCheckTimer;
  bool _isCheckingStatuses = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _statusCheckTimer = Timer.periodic(
      const Duration(minutes: 15),
      (_) => _verifyPackageStatuses(),
    );
    _currentIndex = widget.initialTab.clamp(0, 3);
    _pageController = PageController(initialPage: _currentIndex);
    _screens = [
      PanelScreen(onCreateRequest: () => _goToPage(1)),
      CrearSolicitudScreen(onViewHistory: () => _goToPage(2)),
      HistorialScreen(onCreateRequest: () => _goToPage(1)),
      const SeguimientoScreen(),
    ];
    _authSubscription = ref.listenManual<AuthState>(authProvider, (
      previous,
      next,
    ) {
      if (previous?.user?.id != next.user?.id && next.user != null) {
        _loadUserData(next.user!.id.toString());
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final user = ref.read(authProvider).user;
      if (user != null) _loadUserData(user.id.toString());
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _statusCheckTimer?.cancel();
    _authSubscription?.close();
    _pageController.dispose();
    super.dispose();
  }

  void _loadUserData(String userId) {
    ref.read(clientePanelProvider.notifier).cargarDatos(userId);
    ref.read(historialProvider.notifier).loadHistorial(userId);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _verifyPackageStatuses();
    }
  }

  Future<void> _verifyPackageStatuses() async {
    if (_isCheckingStatuses) return;
    if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return;
    }
    final userId = ref.read(authProvider).user?.id.toString() ?? '';
    if (userId.isEmpty) return;

    _isCheckingStatuses = true;
    try {
      await ref
          .read(clientePanelProvider.notifier)
          .verificarEstadosPaquetes(userId);
    } catch (_) {
      // La tarea programada volverá a intentar los fallos en segundo plano.
    } finally {
      _isCheckingStatuses = false;
    }
  }

  void _goToPage(int index) {
    FocusManager.instance.primaryFocus?.unfocus();
    if (index == _currentIndex) return;
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
    );
    setState(() => _currentIndex = index);
  }

  void _openClientDataCard(ClienteModel? cliente) {
    showClientProfilePopup(context);
  }

  void _showNotifications() {
    if (!mounted) return;
    final clienteId = ref.read(authProvider).user?.id.toString() ?? '';
    if (clienteId.isEmpty) return;
    unawaited(
      showNotificationInbox(
        context: context,
        ref: ref,
        clienteId: clienteId,
        onOpenTracking: () => _goToPage(3),
      ),
    );
  }

  void _closeDrawerIfNeeded() {
    final drawerState = _scaffoldKey.currentState;
    if (drawerState != null && drawerState.isDrawerOpen) {
      drawerState.closeDrawer();
    }
  }

  Future<void> _logout() async {
    ref.read(clientePanelProvider.notifier).reset();
    ref.read(historialProvider.notifier).reset();
    await ref.read(authProvider.notifier).logout();
    if (mounted) context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final user = authState.user;

    if (!authState.isInitialized) {
      return const Scaffold(body: Center(child: Text('Cargando sesión...')));
    }
    if (user == null) return const LoginScreen();
    final notificationHistory = ref.watch(
      notificationHistoryProvider(user.id.toString()),
    );
    final unreadNotificationCount = notificationHistory.maybeWhen(
      data: (items) => items.where((item) => !item.isRead).length,
      orElse: () => 0,
    );

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppColors.of(context).surface,
      drawer: _AppHomeDrawer(
        userName: user.name,
        userEmail: user.email,
        cliente: ref.read(authProvider).cliente,
        onOpenClientDataCard: _openClientDataCard,
        onLogout: _logout,
        onCloseDrawer: _closeDrawerIfNeeded,
      ),
      body: SafeArea(
        top: false,
        left: false,
        right: false,
        child: ClientPageLayout(
          header: ClientTopBar(
            displayName: _getDisplayName(),
            onOpenClientDataCard: () => _openClientDataCard(null),
            notificationCount: unreadNotificationCount,
            onOpenDrawer: () => _scaffoldKey.currentState?.openDrawer(),
            onShowNotifications: _showNotifications,
          ),
          child: PageView(
            controller: _pageController,
            onPageChanged: (index) => setState(() => _currentIndex = index),
            children: _screens,
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomNavigationBar(),
    );
  }

  String _getDisplayName() {
    final cliente = ref.read(authProvider).cliente;
    final user = ref.read(authProvider).user;
    return cliente?.nombreCompleto.isNotEmpty == true
        ? cliente!.nombreCompleto
        : user?.name ?? 'Usuario';
  }

  Widget _buildBottomNavigationBar() {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.of(context).surface,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(30),
          topRight: Radius.circular(30),
          bottomLeft: Radius.zero,
          bottomRight: Radius.zero,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryBlueDark.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: BottomNavigationBar(
          backgroundColor: AppColors.of(context).surface,
          elevation: 0,
          currentIndex: _currentIndex,
          selectedItemColor: Theme.of(context).colorScheme.primary,
          unselectedItemColor: AppColors.of(context).textSecondary,
          selectedFontSize: 12,
          unselectedFontSize: 11,
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w800),
          unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600),
          onTap: _goToPage,
          type: BottomNavigationBarType.fixed,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.dashboard_outlined),
              activeIcon: _SelectedTabIcon(Icons.dashboard_rounded),
              label: 'Panel',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.add_circle_outline_rounded),
              activeIcon: _SelectedTabIcon(Icons.add_circle_rounded),
              label: 'Crear',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.receipt_long_outlined),
              activeIcon: _SelectedTabIcon(Icons.receipt_long_rounded),
              label: 'Historial',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.local_shipping_outlined),
              activeIcon: _SelectedTabIcon(Icons.local_shipping_rounded),
              label: 'Seguimiento',
            ),
          ],
        ),
      ),
    );
  }
}

class _AppHomeDrawer extends StatelessWidget {
  final String userName;
  final String userEmail;
  final ClienteModel? cliente;
  final void Function(ClienteModel?) onOpenClientDataCard;
  final VoidCallback onLogout;
  final VoidCallback onCloseDrawer;

  const _AppHomeDrawer({
    required this.userName,
    required this.userEmail,
    required this.cliente,
    required this.onOpenClientDataCard,
    required this.onLogout,
    required this.onCloseDrawer,
  });

  @override
  Widget build(BuildContext context) {
    void openProfile() {
      onCloseDrawer();
      onOpenClientDataCard(cliente);
    }

    void openPage(String route) {
      HapticFeedback.lightImpact();
      onCloseDrawer();
      context.push(route);
    }

    final topInset = MediaQuery.paddingOf(context).top;
    return Drawer(
      clipBehavior: Clip.antiAlias,
      backgroundColor: AppColors.of(context).surfaceSecondary,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  Container(
                    padding: EdgeInsets.fromLTRB(20, topInset + 12, 12, 24),
                    decoration: const BoxDecoration(
                      gradient: AppColors.yellowAccentGradient,
                      borderRadius: BorderRadius.only(
                        bottomRight: Radius.circular(28),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'MI CUENTA',
                                style: TextStyle(
                                  color: AppColors.primaryBlueDark,
                                  fontSize: AppTextStyles.captionSize,
                                  letterSpacing: 1.6,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Cerrar menú',
                              onPressed: onCloseDrawer,
                              icon: const Icon(
                                Icons.close_rounded,
                                color: AppColors.primaryBlueDark,
                                size: 22,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: openProfile,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Row(
                                children: [
                                  Container(
                                    width: 56,
                                    height: 56,
                                    decoration: BoxDecoration(
                                      color: AppColors.of(context).surface,
                                      borderRadius: BorderRadius.circular(18),
                                      border: Border.all(
                                        color: AppColors.borderYellow,
                                        width: 2,
                                      ),
                                    ),
                                    child: const Icon(
                                      Icons.person_outline_rounded,
                                      color: AppColors.primaryBlue,
                                      size: 30,
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                userName,
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  color:
                                                      AppColors.primaryBlueDark,
                                                  fontSize: AppTextStyles.titleSize,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        if (userEmail.isNotEmpty) ...[
                                          const SizedBox(height: 5),
                                          Text(
                                            userEmail,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: AppColors.primaryBlueDark,
                                              fontSize: AppTextStyles.captionSize,
                                              height: 1.4,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(22, 28, 22, 12),
                    child: Text(
                      'Cuenta y asistencia',
                      style: TextStyle(
                        color: AppColors.of(context).textMuted,
                        fontSize: AppTextStyles.captionSize,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  _DrawerMenuItem(
                    icon: Icons.person_outline_rounded,
                    title: 'Mi Perfil',
                    subtitle: 'Consulta y edita tus datos',
                    onTap: openProfile,
                  ),
                  _DrawerMenuItem(
                    icon: Icons.policy_outlined,
                    title: 'Términos y condiciones',
                    subtitle: 'Información del servicio',
                    onTap: () => openPage('/terms'),
                  ),
                  _DrawerMenuItem(
                    icon: Icons.support_agent_rounded,
                    title: 'Ayuda y Soporte',
                    subtitle: 'Encuentra respuestas y asistencia',
                    onTap: () => openPage('/help'),
                  ),
                  _DrawerMenuItem(
                    icon: Icons.assignment_late_outlined,
                    title: 'Reclamos e Incidencias',
                    subtitle: 'Reporta un problema con tu envío',
                    onTap: () => openPage('/claims'),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
              decoration: BoxDecoration(
                color: AppColors.of(context).surface,
                border: Border(
                  top: BorderSide(color: AppColors.of(context).border),
                ),
              ),
              child: OutlinedButton.icon(
                onPressed: onLogout,
                icon: const Icon(Icons.logout_rounded, size: 20),
                label: const Text('Cerrar sesión'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFA56468),
                  minimumSize: const Size.fromHeight(48),
                  side: const BorderSide(color: Color(0xFFE9DADC)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerMenuItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _DrawerMenuItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Material(
        color: AppColors.of(context).surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: AppColors.of(context).border),
        ),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 6,
          ),
          leading: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.infoLight,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppColors.primaryBlue, size: 21),
          ),
          title: Text(
            title,
            style: TextStyle(
              color: AppColors.of(context).textPrimary,
              fontSize: AppTextStyles.bodySize,
              fontWeight: FontWeight.w600,
            ),
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              subtitle,
              style: TextStyle(
                color: AppColors.of(context).textSecondary,
                fontSize: AppTextStyles.captionSize,
                height: 1.4,
              ),
            ),
          ),
          trailing: Icon(
            Icons.chevron_right_rounded,
            color: AppColors.of(context).textMuted,
            size: 18,
          ),
          onTap: onTap,
        ),
      ),
    );
  }
}

class _SelectedTabIcon extends StatelessWidget {
  final IconData icon;
  const _SelectedTabIcon(this.icon);

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const ShapeDecoration(
        color: AppColors.institutionalYellow,
        shape: StadiumBorder(),
      ),
      child: SizedBox(
        width: 54,
        height: 32,
        child: Icon(icon, color: AppColors.primaryBlueDark),
      ),
    );
  }
}
