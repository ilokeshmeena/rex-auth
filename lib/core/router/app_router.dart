import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/providers/auth_providers.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/signup_screen.dart';
import '../../features/home/presentation/screens/home_screen.dart';
import '../../features/navigation/presentation/screens/navigation_shell_screen.dart';
import '../../features/onboarding/presentation/screens/onboarding_screen.dart';
import '../../features/otp/presentation/screens/otp_scanner_screen.dart';
import '../../features/settings/presentation/screens/privacy_policy_screen.dart';
import '../../features/settings/presentation/screens/settings_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final authRouterNotifier = ref.watch(authRouterNotifierProvider);

  return GoRouter(
    initialLocation: OnboardingScreen.routePath,
    refreshListenable: authRouterNotifier,
    redirect: (context, state) {
      final isAuthenticated = authRouterNotifier.currentUser != null;
      final location = state.uri.path;

      final isAuthRoute =
          location == OnboardingScreen.routePath ||
          location == LoginScreen.routePath ||
          location == SignupScreen.routePath;
      final isProtectedRoute =
          location == HomeScreen.routePath ||
          location == OtpScannerScreen.routePath;

      if (!isAuthenticated && isProtectedRoute) {
        return OnboardingScreen.routePath;
      }

      if (isAuthenticated && isAuthRoute) {
        return HomeScreen.routePath;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: OnboardingScreen.routePath,
        name: OnboardingScreen.routeName,
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: LoginScreen.routePath,
        name: LoginScreen.routeName,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: SignupScreen.routePath,
        name: SignupScreen.routeName,
        builder: (context, state) => const SignupScreen(),
      ),
      GoRoute(
        path: OtpScannerScreen.routePath,
        name: OtpScannerScreen.routeName,
        builder: (context, state) => const OtpScannerScreen(),
      ),
      GoRoute(
        path: PrivacyPolicyScreen.routePath,
        name: PrivacyPolicyScreen.routeName,
        builder: (context, state) => const PrivacyPolicyScreen(),
      ),
      ShellRoute(
        builder: (context, state, child) {
          return NavigationShellScreen(child: child);
        },
        routes: [
          GoRoute(
            path: HomeScreen.routePath,
            name: HomeScreen.routeName,
            builder: (context, state) => const HomeScreen(),
          ),
          GoRoute(
            path: SettingsScreen.routePath,
            name: SettingsScreen.routeName,
            builder: (context, state) => const SettingsScreen(),
          ),
        ],
      ),
    ],
  );
});
