import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:finora/features/auth/presentation/screens/register_screen.dart';
import 'package:finora/features/auth/presentation/screens/login_screen.dart' as auth_login;
import '../../core/network/api_client.dart';
import '../../features/auth/presentation/providers/auth_providers.dart';
import '../../features/expenses/presentation/screens/share_expense_screen.dart';
import '../../features/notifications/presentation/screens/notifications_screen.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';
import '../shell/finora_shell_screen.dart';

const _publicRoutes = <String>{
  '/login',
  '/register',
  '/otp',
};

final appRouterProvider = Provider<GoRouter>((ref) {
  final authRefresh = ValueNotifier<int>(0);

  ref.listen<AuthState>(authControllerProvider, (previous, next) {
    if (previous?.status != next.status) {
      authRefresh.value++;
    }
  });

  ref.onDispose(authRefresh.dispose);

  return GoRouter(
    initialLocation: '/home',
    refreshListenable: authRefresh,
    redirect: (BuildContext context, GoRouterState state) {
      final authState = ref.read(authControllerProvider);
      final location = state.matchedLocation;

      if (authState.status == AuthStatus.unknown) {
        return null;
      }

      final isPublic = _publicRoutes.contains(location);
      if (authState.status == AuthStatus.unauthenticated && !isPublic) {
        return '/login';
      }

      if (authState.status == AuthStatus.authenticated && isPublic) {
        return '/home';
      }

      return null;
    },
    routes: <RouteBase>[
      GoRoute(
        path: '/home',
        builder: (context, state) {
          final tabParam = int.tryParse(state.uri.queryParameters['tab'] ?? '');
          return FinoraShellScreen(initialIndex: tabParam ?? 0);
        },
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const auth_login.LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/otp',
        builder: (context, state) => Scaffold(appBar: AppBar(title: const Text('Verify OTP')), body: const Center(child: Text('OTP screen pending wiring'))),
      ),
      GoRoute(
        path: '/notifications',
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/share-expense',
        builder: (context, state) => const ShareExpenseScreen(),
      ),
      GoRoute(
        path: '/profile',
        builder: (context, state) => const ProfileScreen(),
      ),
    ],
  );
});

final sessionExpiredCallbackProvider = Provider<VoidCallback>((ref) {
  return () {
    ref.read(authControllerProvider.notifier).forceSessionExpired();
  };
});

final wiredApiClientProvider = Provider<ApiClient>((ref) {
  return ref.watch(apiClientProvider);
});
