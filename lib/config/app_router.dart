import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../app_home.dart';
import '../providers/auth_provider.dart';
import '../screens/complete_profile_screen.dart';
import '../screens/forgot_password_screens.dart';
import '../screens/login_screen.dart';
import '../screens/register_screen.dart';
import '../screens/support_screens.dart';
import '../screens/verify_code_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  late final GoRouter router;

  router = GoRouter(
    initialLocation: '/login',
    redirect: (context, state) {
      final authState = ref.read(authProvider);
      if (!authState.isInitialized) return null;

      final isLoggedIn = authState.user != null;
      final location = state.matchedLocation;
      final protectedRoutes = [
        '/panel',
        '/crear-solicitud',
        '/historial',
        '/seguimiento',
        '/terms',
        '/help',
        '/claims',
      ];
      final isProtected = protectedRoutes.any(
        (route) => location == route || location.startsWith(route),
      );

      if (!isLoggedIn && isProtected) {
        return '/login';
      }

      if (isLoggedIn && location == '/login') {
        return '/panel';
      }

      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/verify-code',
        builder: (context, state) => const VerifyCodeScreen(),
      ),
      GoRoute(
        path: '/complete-profile',
        builder: (context, state) => const CompleteProfileScreen(),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (context, state) => const ForgotPasswordEmailScreen(),
      ),
      GoRoute(
        path: '/forgot-password/verify',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>? ?? const {};
          return ForgotPasswordCodeScreen(
            email: (extra['email'] ?? '').toString(),
            clienteId: (extra['clienteId'] ?? '').toString(),
          );
        },
      ),
      GoRoute(
        path: '/forgot-password/reset',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>? ?? const {};
          return ForgotPasswordResetScreen(
            email: (extra['email'] ?? '').toString(),
            clienteId: (extra['clienteId'] ?? '').toString(),
          );
        },
      ),
      GoRoute(
        path: '/panel',
        builder: (context, state) => const AppHome(initialTab: 0),
      ),
      GoRoute(
        path: '/crear-solicitud',
        builder: (context, state) => const AppHome(initialTab: 1),
      ),
      GoRoute(
        path: '/historial',
        builder: (context, state) => const AppHome(initialTab: 2),
      ),
      GoRoute(
        path: '/seguimiento',
        builder: (context, state) => const AppHome(initialTab: 3),
      ),
      GoRoute(
        path: '/terms',
        builder: (context, state) => const TermsScreen(),
      ),
      GoRoute(
        path: '/help',
        builder: (context, state) => const HelpScreen(),
      ),
      GoRoute(
        path: '/claims',
        builder: (context, state) => const ClaimsScreen(),
      ),
    ],
  );

  ref.listen(authProvider, (previous, next) => router.refresh());
  ref.onDispose(router.dispose);
  return router;
});
