
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../features/assessment/presentation/assessment_screen.dart';
import '../../features/assessment/presentation/assessment_result_screen.dart';
import '../../features/auth/presentation/forgot_password_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/register_screen.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/splash/presentation/splash_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import 'app_routes.dart';

class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    _subscription = stream.listen((_) {
      notifyListeners();
    });
  }

  late final StreamSubscription<dynamic> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

Stream<dynamic> _authStateChanges() {
  try {
    return Supabase.instance.client.auth.onAuthStateChange;
  } on AssertionError {
    // Keep widget tests and pre-initialization route construction safe.
    return const Stream<dynamic>.empty();
  }
}

bool _hasActiveSession() {
  try {
    return Supabase.instance.client.auth.currentSession != null;
  } on AssertionError {
    return false;
  }
}

final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.splash,

  refreshListenable: GoRouterRefreshStream(
    _authStateChanges(),
  ),

  redirect: (context, state) {
    final isLoggedIn = _hasActiveSession();

    final currentPath = state.matchedLocation;

    final isAuthRoute = currentPath == AppRoutes.login ||
        currentPath == AppRoutes.register ||
        currentPath == AppRoutes.forgotPassword;

    final isProtectedRoute = currentPath == AppRoutes.home ||
        currentPath == AppRoutes.profile ||
        currentPath == AppRoutes.onboarding ||
        currentPath == AppRoutes.assessment ||
        currentPath == AppRoutes.assessmentResult;

    if (!isLoggedIn && isProtectedRoute) {
      return AppRoutes.login;
    }

    if (isLoggedIn && isAuthRoute) {
      return AppRoutes.splash;
    }

    return null;
  },

  routes: [
    GoRoute(
      path: AppRoutes.splash,
      builder: (context, state) => const SplashScreen(),
    ),
    GoRoute(
      path: AppRoutes.login,
      builder: (context, state) => const LoginScreen(),
    ),
    GoRoute(
      path: AppRoutes.register,
      builder: (context, state) => const RegisterScreen(),
    ),
    GoRoute(
      path: AppRoutes.forgotPassword,
      builder: (context, state) => const ForgotPasswordScreen(),
    ),
    GoRoute(
      path: AppRoutes.assessment,
      builder: (context, state) => const AssessmentScreen(),
    ),
    GoRoute(
      path: AppRoutes.assessmentResult,
      builder: (context, state) => AssessmentResultScreen(
        result: state.extra is Map<String, dynamic>
            ? state.extra! as Map<String, dynamic>
            : const {},
      ),
    ),
    GoRoute(
      path: AppRoutes.onboarding,
      builder: (context, state) => const OnboardingScreen(),
    ),
    GoRoute(
      path: AppRoutes.home,
      pageBuilder: (context, state) => CustomTransitionPage<void>(
        key: state.pageKey,
        child: const HomeScreen(),
        transitionDuration: const Duration(milliseconds: 300),
        reverseTransitionDuration: const Duration(milliseconds: 300),
        transitionsBuilder: (
          context,
          animation,
          secondaryAnimation,
          child,
        ) {
          return FadeTransition(
            opacity: animation,
            child: child,
          );
        },
      ),
    ),
    GoRoute(
      path: AppRoutes.profile,
      builder: (context, state) =>
          const PlaceholderScreen(title: 'Profil'),
    ),
  ],
);

class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen({
    super.key,
    required this.title,
  });

  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Text(title),
      ),
    );
  }
}
