import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyco/widgets/client_top_bar.dart';
import 'package:proyco/theme/app_colors.dart';
import 'package:proyco/widgets/client_page_layout.dart';

void main() {
  testWidgets(
    'Header fills the width and paints behind the mobile status bar',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MediaQuery(
              data: const MediaQueryData(
                padding: EdgeInsets.only(top: 24),
                viewPadding: EdgeInsets.only(top: 24),
              ),
              child: ClientPageLayout(
                header: ClientTopBar(
                  displayName: 'Prueba',
                  notificationCount: 0,
                  onOpenDrawer: () {},
                  onOpenClientDataCard: () {},
                  onShowNotifications: () {},
                ),
                child: Builder(
                  builder: (context) => ListView(
                    padding: EdgeInsets.only(
                      top: ClientPageLayout.topInsetOf(context),
                    ),
                    children: const [
                      SizedBox(key: ValueKey('content'), height: 200),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      final background = tester.widget<Container>(
        find
            .descendant(
              of: find.byType(ClientTopBar),
              matching: find.byType(Container),
            )
            .first,
      );
      final rect = tester.getRect(find.byWidget(background));
      expect(rect.left, 0);
      expect(
        rect.right,
        tester.view.physicalSize.width / tester.view.devicePixelRatio,
      );
      expect(rect.top, 0);
      expect(background.constraints?.maxHeight, 96);
      expect(
        (background.decoration as BoxDecoration).gradient,
        AppColors.yellowAccentGradient,
      );
      expect(tester.getTopLeft(find.byKey(const ValueKey('content'))).dy, 108);
      final overlay = tester.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
        find.descendant(
          of: find.byType(ClientTopBar),
          matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
        ),
      );
      expect(overlay.value.statusBarIconBrightness, Brightness.dark);
      expect(
        tester.getTopLeft(find.byTooltip('Abrir menú')).dy,
        greaterThanOrEqualTo(24),
      );
      expect(tester.takeException(), isNull);
    },
  );

  for (final dark in [false, true]) {
    for (final width in [320.0, 390.0, 1024.0]) {
      testWidgets('Logo and actions at width $width, dark: $dark', (
        tester,
      ) async {
        tester.view.physicalSize = Size(width, 600);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        var menu = 0;
        var profile = 0;
        var notifications = 0;
        await tester.pumpWidget(
          MaterialApp(
            theme: dark ? ThemeData.dark() : ThemeData.light(),
            home: Scaffold(
              body: Column(
                children: [
                  ClientTopBar(
                    displayName: 'Prueba',
                    notificationCount: 120,
                    onOpenDrawer: () => menu++,
                    onOpenClientDataCard: () => profile++,
                    onShowNotifications: () => notifications++,
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final logo = find.byType(Image);
        expect(tester.widget<Image>(logo).color, AppColors.primaryBlueDark);
        expect(tester.getCenter(logo).dx, closeTo(width / 2, 0.01));
        final profileButton = find.byTooltip('Datos del cliente');
        expect(
          tester.getRect(logo).right,
          lessThanOrEqualTo(tester.getRect(profileButton).left),
        );
        expect(find.text('99+'), findsOneWidget);
        final initial = tester.widget<Text>(find.text('P'));
        expect(initial.style?.color, AppColors.primaryBlueDark);
        expect(
          tester
              .widget<IconButton>(
                find.byWidgetPredicate(
                  (widget) =>
                      widget is IconButton && widget.tooltip == 'Abrir menú',
                ),
              )
              .color,
          AppColors.primaryBlueDark,
        );
        await tester.tap(find.byTooltip('Abrir menú'));
        await tester.tap(profileButton);
        await tester.tap(find.byTooltip('Notificaciones, 120 sin leer'));
        expect([menu, profile, notifications], [1, 1, 1]);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
