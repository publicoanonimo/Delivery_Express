import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyco/providers/theme_mode_provider.dart';
import 'package:proyco/theme/app_colors.dart';
import 'package:proyco/theme/app_theme.dart';
import 'package:proyco/widgets/dashboard_stat_card.dart';
import 'package:proyco/widgets/dashboard_status.dart';

void main() {
  testWidgets(
    'Theme mode updates surfaces and preserves white dashboard cards',
    (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      late BuildContext pageContext;
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: Consumer(
            builder: (context, ref, _) {
              return MaterialApp(
                theme: AppTheme.light(),
                darkTheme: AppTheme.dark(),
                themeMode: ref.watch(themeModeProvider),
                home: Builder(
                  builder: (context) {
                    pageContext = context;
                    return const Scaffold(
                      body: SizedBox(
                        width: 220,
                        child: DashboardStatCard(
                          status: DashboardStatus.activas,
                          value: '12',
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(Theme.of(pageContext).brightness, Brightness.light);
      final lightSurface = AppColors.of(pageContext).surface;
      final lightText = AppColors.of(pageContext).textPrimary;

      container.read(themeModeProvider.notifier).state = ThemeMode.dark;
      await tester.pumpAndSettle();
      expect(Theme.of(pageContext).brightness, Brightness.dark);
      final palette = AppColors.of(pageContext);
      expect(palette.surface, isNot(lightSurface));
      expect(palette.textPrimary, isNot(lightText));
      expect(
        palette.textPrimary.computeLuminance(),
        greaterThan(palette.surface.computeLuminance()),
      );
      final card = tester.widget<AnimatedContainer>(
        find.byType(AnimatedContainer),
      );
      expect((card.decoration as BoxDecoration).color, Colors.white);
      expect(
        tester.widget<Text>(find.text('Activas')).style?.color,
        AppColors.primaryBlue,
      );

      container.read(themeModeProvider.notifier).state = ThemeMode.light;
      await tester.pumpAndSettle();
      expect(Theme.of(pageContext).brightness, Brightness.light);
      expect(AppColors.of(pageContext).surface, lightSurface);
      expect(tester.takeException(), isNull);
    },
  );
}
