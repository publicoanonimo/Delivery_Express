import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:proyco/config/app_router.dart';
import 'package:proyco/main.dart';
import 'package:proyco/providers/auth_provider.dart';
import 'package:proyco/theme/app_colors.dart';
import 'package:proyco/widgets/app_launch_screen.dart';

class _PendingAuth extends AuthNotifier {
  _PendingAuth(super.ref);
  @override
  Future<void> restoreSession() async {}
  void complete() => state = const AuthState(isInitialized: true);
}

void main() {
  testWidgets('Branding stays during session restore and then opens the app', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) =>
              const Scaffold(body: Text('Pantalla principal')),
        ),
      ],
    );
    final container = ProviderContainer(
      overrides: [
        authProvider.overrideWith(_PendingAuth.new),
        appRouterProvider.overrideWithValue(router),
      ],
    );
    addTearDown(container.dispose);
    addTearDown(router.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const MyApp()),
    );
    await tester.pumpAndSettle();
    final splash = find.byType(AppLaunchScreen);
    expect(splash, findsOneWidget);
    expect(find.bySemanticsLabel('Delivery Express'), findsOneWidget);
    final logo = find.descendant(of: splash, matching: find.byType(Image));
    expect(
      (tester.widget<Image>(logo).image as AssetImage).assetName,
      'assets/delivery_express_blue.png',
    );
    final background = find.descendant(
      of: splash,
      matching: find.byType(ColoredBox),
    );
    expect(
      tester.widget<ColoredBox>(background).color,
      AppColors.institutionalYellow,
    );
    expect(find.text('Pantalla principal'), findsNothing);
    (container.read(authProvider.notifier) as _PendingAuth).complete();
    await tester.pumpAndSettle();
    expect(find.byType(AppLaunchScreen), findsNothing);
    expect(find.text('Pantalla principal'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
