import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyco/models/cliente_model.dart';
import 'package:proyco/models/panel_model.dart';
import 'package:proyco/models/solicitud_model.dart';
import 'package:proyco/models/resumen_solicitudes_model.dart';
import 'package:proyco/providers/cliente_panel_provider.dart';
import 'package:proyco/providers/view_state.dart';
import 'package:proyco/widgets/banner_card.dart';
import 'package:proyco/widgets/client_profile_menu.dart';
import 'package:proyco/widgets/dashboard_stat_card.dart';
import 'package:proyco/widgets/dashboard_status.dart';
import 'package:proyco/widgets/flow_distribution_chart.dart';
import 'package:proyco/providers/auth_provider.dart';
import 'package:proyco/providers/request_state.dart';
import 'package:proyco/models/user_model.dart';
import 'package:proyco/screens/panel_screen.dart';
import 'package:proyco/widgets/shipment_status.dart';
import 'package:proyco/theme/app_colors.dart';

class _LoadedPanel extends ClientePanelNotifier {
  _LoadedPanel(super.ref) {
    state = const ClientePanelState(
      viewState: ViewStateSuccess(
        ClientePanelData(
          cliente: ClienteModel(
            nombreCompleto: 'Prueba',
            correo: 'prueba@example.com',
            telefono: '70000000',
            ci: '1234567',
            ciudad: 'La Paz',
            direccion: 'Mi casa',
          ),
          resumen: ResumenSolicitudesModel(
            activas: 0,
            pendientes: 0,
            enTransito: 0,
            entregadas: 0,
            canceladas: 0,
            eficiencia: 0,
          ),
          historial: [],
        ),
      ),
    );
  }
  @override
  Future<void> cargarDatos(String clienteId) async {
    final data = (state.viewState as ViewStateSuccess<ClientePanelData>).data;
    state = ClientePanelState(
      viewState: ViewStateSuccess(
        ClientePanelData(
          cliente: ref.read(authProvider).cliente ?? data.cliente,
          resumen: data.resumen,
          historial: data.historial,
        ),
      ),
    );
  }
}

class _TestAuth extends AuthNotifier {
  _TestAuth(super.ref);

  @override
  Future<void> restoreSession() async {
    state = const AuthState(
      isInitialized: true,
      user: AuthUser(id: 1, name: 'Prueba', email: 'prueba@example.com'),
    );
  }

  @override
  Future<void> actualizarPerfilCliente({
    required String name,
    required String numeroCarnet,
    required String telefono,
    required String direccion,
  }) async {
    state = state.copyWith(
      status: RequestState.success,
      cliente: ClienteModel(
        nombreCompleto: name,
        correo: 'prueba@example.com',
        telefono: telefono,
        ci: numeroCarnet,
        ciudad: 'La Paz',
        direccion: direccion,
      ),
    );
  }
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    binding.platformDispatcher.accessibilityFeaturesTestValue =
        FakeAccessibilityFeatures(disableAnimations: true);
  });
  tearDown(() {
    binding.platformDispatcher.clearAccessibilityFeaturesTestValue();
  });

  test('Las agrupaciones coinciden con las cantidades del panel', () {
    final groups = {
      DashboardStatus.pendientes: ['SOLICITUD ENVIADA'],
      DashboardStatus.transito: ['ALMACEN', 'TRANSITO', 'RECIBIDO'],
      DashboardStatus.reparto: ['CARTERO', 'VENTANILLA'],
      DashboardStatus.canceladas: ['CANCELADO', 'DEVOLUCION'],
      DashboardStatus.entregadas: ['ENTREGADO', 'ENTREGADA'],
    };
    for (final entry in groups.entries) {
      for (final status in entry.value) {
        expect(entry.key.matches(status), isTrue);
        expect(
          DashboardStatus.activas.matches(status),
          entry.key != DashboardStatus.canceladas &&
              entry.key != DashboardStatus.entregadas,
        );
        for (final other in groups.keys.where((s) => s != entry.key)) {
          expect(other.matches(status), isFalse);
        }
      }
    }
    expect(DashboardStatus.entregadas.matches('RECIBIDO'), isFalse);
    expect(DashboardStatus.activas.matches('DESCONOCIDO'), isFalse);
  });

  test('Resumen y filtro distinguen entrega final de llegada a destino', () {
    final solicitudes = ['ENTREGADO', 'entregada', 'RECIBIDO', 'CARTERO']
        .map(
          (estado) => SolicitudModel(origen: 'La Paz', peso: 1, estado: estado),
        )
        .toList();
    final resumen = PanelData.fromSolicitudList(solicitudes);
    expect(resumen.entregadas, 2);
    expect(resumen.solicitudesActivas, 2);
    expect(
      solicitudes
          .where((s) => DashboardStatus.entregadas.matches(s.estado))
          .length,
      resumen.entregadas,
    );
    expect(ShipmentStatus.label('ENTREGADA'), 'Entregado');
    expect(ShipmentStatus.label('RECIBIDO'), 'Recibido');
    expect(ShipmentStatus.isLive('ENTREGADO'), isFalse);
    expect(ShipmentStatus.isLive('RECIBIDO'), isTrue);
  });

  test('Las vistas reutilizan los iconos del panel', () {
    expect(
      ShipmentStatus.icon('SOLICITUD ENVIADA'),
      DashboardStatus.pendientes.icon,
    );
    expect(ShipmentStatus.icon('ALMACEN'), DashboardStatus.activas.icon);
    expect(ShipmentStatus.icon('TRANSITO'), DashboardStatus.transito.icon);
    expect(ShipmentStatus.icon('RECIBIDO'), DashboardStatus.transito.icon);
    expect(ShipmentStatus.icon('ENTREGADO'), DashboardStatus.entregadas.icon);
    expect(ShipmentStatus.icon('CARTERO'), DashboardStatus.reparto.icon);
    expect(ShipmentStatus.icon('VENTANILLA'), DashboardStatus.reparto.icon);
    expect(ShipmentStatus.icon('CANCELADO'), DashboardStatus.canceladas.icon);
    expect(ShipmentStatus.icon('DEVOLUCION'), DashboardStatus.canceladas.icon);
  });

  testWidgets('Los iconos de tarjetas usan amarillo sobre fondo azul', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Row(
          children: [
            for (final status in DashboardStatus.values)
              DashboardStatusIcon(status: status, inverted: true),
          ],
        ),
      ),
    );
    for (final element
        in find
            .descendant(
              of: find.byType(DashboardStatusIcon),
              matching: find.byType(Container),
            )
            .evaluate()) {
      final decoration =
          (element.widget as Container).decoration as BoxDecoration;
      expect(decoration.color, AppColors.primaryBlue);
      final icon = tester.widget<Icon>(
        find.descendant(
          of: find.byWidget(element.widget),
          matching: find.byType(Icon),
        ),
      );
      expect(icon.color, AppColors.institutionalYellow);
    }
  });

  testWidgets(
    'Cada tarjeta abre directamente sus envíos sin filtro intermedio',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            clientePanelProvider.overrideWith(_LoadedPanel.new),
            authProvider.overrideWith(_TestAuth.new),
          ],
          child: const MaterialApp(home: Scaffold(body: PanelScreen())),
        ),
      );
      await tester.pumpAndSettle();
      for (final status in DashboardStatus.values) {
        final card = find.byWidgetPredicate(
          (w) => w is DashboardStatCard && w.status == status,
        );
        await tester.ensureVisible(card);
        await tester.pumpAndSettle();
        await tester.tap(card);
        await tester.pumpAndSettle();
        expect(find.text('Envíos: ${status.label} (0)'), findsOneWidget);
        expect(
          find.text('No hay solicitudes con este estado.'),
          findsOneWidget,
        );
        expect(find.text('FILTRO ACTIVO'), findsNothing);
        expect(find.text('Ver envíos'), findsNothing);
        expect(
          find.descendant(
            of: find.byType(BottomSheet),
            matching: find.text('Consejo rápido'),
          ),
          findsNothing,
        );
        expect(find.text('Última actualización'), findsNothing);
        await tester.tap(find.byTooltip('Cerrar envíos'));
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('El perfil abre un popup y se cierra con botón o fuera', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [clientePanelProvider.overrideWith(_LoadedPanel.new)],
        child: MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topRight,
              child: ClientProfileMenu(displayName: 'Prueba'),
            ),
          ),
        ),
      ),
    );
    expect(find.text('Datos del Cliente'), findsNothing);
    await tester.tap(find.byTooltip('Datos del cliente'));
    await tester.pumpAndSettle();
    expect(find.text('Datos del Cliente'), findsOneWidget);
    expect(find.text('prueba@example.com'), findsOneWidget);
    expect(find.text('Editar perfil'), findsOneWidget);
    expect(find.byType(Dialog), findsOneWidget);
    await tester.tap(find.byTooltip('Cerrar'));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
    await tester.tap(find.byTooltip('Datos del cliente'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(20, 580));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Editar y guardar conserva el mismo popup', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          clientePanelProvider.overrideWith(_LoadedPanel.new),
          authProvider.overrideWith(_TestAuth.new),
        ],
        child: const MaterialApp(
          home: Scaffold(body: ClientProfileMenu(displayName: 'Prueba')),
        ),
      ),
    );
    await tester.tap(find.byTooltip('Datos del cliente'));
    await tester.pumpAndSettle();
    final dialog = tester.element(find.byType(Dialog));
    await tester.tap(find.text('Editar perfil'));
    await tester.pumpAndSettle();
    expect(tester.element(find.byType(Dialog)), same(dialog));
    expect(find.byType(Scaffold), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(4));
    await tester.tap(find.byTooltip('Volver a mis datos'));
    await tester.pumpAndSettle();
    expect(find.text('Datos del Cliente'), findsOneWidget);
    await tester.tap(find.text('Editar perfil'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Ana Pérez');
    await tester.ensureVisible(find.text('GUARDAR CAMBIOS'));
    await tester.tap(find.text('GUARDAR CAMBIOS'));
    await tester.pumpAndSettle();
    expect(tester.element(find.byType(Dialog)), same(dialog));
    expect(find.text('Ana Pérez'), findsOneWidget);
    expect(find.text('Datos del Cliente'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final width in [250.0, 600.0]) {
    for (final count in [0, 4]) {
      testWidgets('Dona suma cada solicitud una sola vez: $width / $count', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: width,
                child: FlowDistributionChart(
                  resumen: ResumenSolicitudesModel(
                    activas: count,
                    pendientes: count,
                    enTransito: 0,
                    entregadas: 0,
                    canceladas: 0,
                    eficiencia: 0,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('$count'), findsOneWidget);
        expect(find.text('Solicitudes'), findsOneWidget);
        expect(find.byType(Icon), findsNothing);
        expect(find.byType(LinearProgressIndicator), findsNothing);
        expect(
          find.bySemanticsLabel(
            RegExp('$count Solicitudes.*Pendientes: $count'),
          ),
          findsOneWidget,
        );
        expect(
          find.bySemanticsLabel(
            RegExp('Pendientes: $count \\(${count == 0 ? '0' : '100'}%\\)'),
          ),
          findsOneWidget,
        );
        semantics.dispose();
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets(
    'Dona incluye reparto, entregas, cancelaciones y otros en el total',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 280,
              child: FlowDistributionChart(
                resumen: ResumenSolicitudesModel(
                  activas: 16,
                  pendientes: 2,
                  enTransito: 11,
                  enReparto: 3,
                  entregadas: 7,
                  canceladas: 3,
                  otros: 1,
                  eficiencia: 0,
                ),
              ),
            ),
          ),
        ),
      );
      expect(find.text('27'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Tarjeta pastel con cifra centrada e icono de su estado', (
    tester,
  ) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 160,
            height: 154,
            child: DashboardStatCard(
              status: DashboardStatus.pendientes,
              value: '4',
              isSelected: true,
              onTap: () => tapped = true,
            ),
          ),
        ),
      ),
    );
    expect(
      tester.widget<Text>(find.text('Pendientes')).style?.color,
      AppColors.primaryBlue,
    );
    expect(
      tester.widget<Text>(find.text('4')).style?.color,
      AppColors.primaryBlueDark,
    );
    expect(tester.widget<Text>(find.text('4')).style?.fontSize, 40);
    final surface = tester.widget<AnimatedContainer>(
      find
          .descendant(
            of: find.byType(DashboardStatCard),
            matching: find.byType(AnimatedContainer),
          )
          .first,
    );
    expect((surface.decoration as BoxDecoration).color, Colors.white);
    expect((surface.decoration as BoxDecoration).gradient, isNull);
    expect(
      ((surface.decoration as BoxDecoration).border as Border).top.color,
      DashboardStatus.pendientes.cardAccent,
    );
    expect(find.byIcon(DashboardStatus.pendientes.icon), findsOneWidget);
    expect(
      tester.widget<Icon>(find.byIcon(DashboardStatus.pendientes.icon)).color,
      DashboardStatus.pendientes.cardAccent,
    );
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(
      tester.getCenter(find.text('4')).dx,
      closeTo(tester.getCenter(find.byType(DashboardStatCard)).dx, 0.01),
    );
    await tester.tap(find.text('Pendientes'));
    expect(tapped, isTrue);
    expect(tester.takeException(), isNull);
  });

  for (final width in [320.0, 390.0, 650.0, 1200.0]) {
    testWidgets('Bienvenida y acciones a la izquierda en ancho $width', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(() => tester.view.resetPhysicalSize());
      var created = false;
      var tracked = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: BannerCard(
                userName: 'María del Carmen Pérez',
                onNewRequest: () => created = true,
                onTrackShipment: () => tracked = true,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('¡Hola, María del Carmen Pérez!'), findsOneWidget);
      expect(find.text('Delivery Express'), findsNothing);
      final background = find.descendant(
        of: find.byType(BannerCard),
        matching: find.byType(Image),
      );
      expect(background, findsOneWidget);
      final bannerSize = tester.getSize(find.byType(BannerCard));
      expect(
        bannerSize.height,
        closeTo((bannerSize.width * 9 / 16).clamp(0.0, 260.0), 0.01),
      );
      for (final label in ['Nueva Solicitud', 'Rastrear Envío']) {
        expect(
          tester.getRect(find.text(label)).right,
          lessThan(tester.getRect(find.byType(BannerCard)).center.dx + 55),
        );
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }
      expect(created, isTrue);
      expect(tracked, isTrue);
      expect(tester.takeException(), isNull);
    });
  }
}
