import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'config/app_router.dart';
import 'theme/app_theme.dart';
import 'providers/auth_provider.dart';
import 'widgets/app_launch_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(AppTheme.systemOverlayStyle);
  await dotenv.load(isOptional: true);

  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final sessionReady = ref.watch(
      authProvider.select((state) => state.isInitialized),
    );

    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      title: 'Correos de Bolivia',
      theme: AppTheme.light(),
      themeMode: ThemeMode.light,
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: AppTheme.systemOverlayStyle,
        child: sessionReady
            ? child ?? const SizedBox.shrink()
            : const AppLaunchScreen(),
      ),
      routerConfig: router,
    );
  }
}
