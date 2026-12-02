import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyco/models/solicitud_model.dart';
import 'package:proyco/providers/auth_provider.dart';
import 'package:proyco/providers/historial_provider.dart';
import 'package:proyco/providers/view_state.dart';
import 'package:proyco/screens/historial_screen.dart';
import 'package:proyco/theme/app_text_styles.dart';
import 'package:proyco/theme/app_theme.dart';
import 'package:proyco/widgets/press_scale_animation.dart';

class _TestAuth extends AuthNotifier {
  _TestAuth(super.ref);

  @override
  Future<void> restoreSession() async {}
}

class _TestHistorial extends HistorialNotifier {
  _TestHistorial(super.ref) {
    state = HistorialState(
      viewState: ViewStateSuccess([
        for (final id in [197, 198])
          SolicitudModel(
            id: id,
            origen: 'LA PAZ',
            destino: 'ORURO',
            destinatario: 'PRUEBA DE ENVÍO',
            descripcionPaquete: 'grande frágil',
            peso: 1,
          ),
      ]),
    );
  }
}

void main() {
  testWidgets(
    'Cada tarjeta muestra tres acciones negras en una pantalla angosta',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 1100);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWith(_TestAuth.new),
            historialProvider.overrideWith(_TestHistorial.new),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const MediaQuery(
              data: MediaQueryData(
                size: Size(320, 1100),
                textScaler: TextScaler.linear(1.3),
              ),
              child: Scaffold(body: HistorialScreen()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      const actions = {
        'Seguimiento': Icons.route_rounded,
        'Descargar': Icons.file_download_rounded,
        'Compartir': Icons.reply_rounded,
      };
      final historyScroll = find.byWidgetPredicate(
        (widget) =>
            widget is Scrollable && widget.axisDirection == AxisDirection.down,
      );
      for (final id in [197, 198]) {
        final code = find.text('BO-$id');
        await tester.scrollUntilVisible(code, 220, scrollable: historyScroll);
        await tester.pumpAndSettle();
        final card = find.ancestor(
          of: code,
          matching: find.byType(PressScaleAnimation),
        );
        for (final action in actions.entries) {
          final label = find.descendant(
            of: card,
            matching: find.text(action.key),
          );
          expect(label, findsOneWidget);
          final button = find.ancestor(
            of: label,
            matching: find.byType(TextButton),
          );
          final icon = find.descendant(
            of: button,
            matching: find.byIcon(action.value),
          );
          final richText = find.descendant(
            of: label,
            matching: find.byType(RichText),
          );
          expect(
            tester.getTopLeft(label).dy,
            greaterThan(tester.getBottomLeft(icon).dy),
          );
          expect(tester.widget<TextButton>(button).onPressed, isNotNull);
          expect(
            tester.widget<RichText>(richText).text.style?.color,
            Colors.black,
          );
          expect(
            tester.widget<RichText>(richText).text.style?.fontFamily,
            AppTextStyles.fontFamily,
          );
        }
      }
      expect(tester.takeException(), isNull);
    },
  );
}
