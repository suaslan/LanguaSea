import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:frontend/app/router/app_router.dart' as app_router;
import 'package:frontend/features/assessment/presentation/assessment_screen.dart';
import 'package:frontend/features/auth/presentation/login_screen.dart';
import 'package:frontend/features/home/presentation/home_screen.dart';
import 'package:frontend/features/onboarding/data/profile.dart';
import 'package:frontend/features/onboarding/data/profile_repository.dart';
import 'package:frontend/features/onboarding/presentation/onboarding_screen.dart';
import 'package:frontend/features/splash/presentation/splash_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../auth/support/fake_supabase.dart';

void main() {
  setUpAll(() async {
    await FakeSupabaseAuth.initialize();
    FakeSupabaseAuth.signInStatus = 200;
    await Supabase.instance.client.auth.signInWithPassword(
      email: 'learner@example.com',
      password: 'secret123',
    );
  });

  Future<void> openSplash(WidgetTester tester, Profile profile) async {
    final repository = FakeProfileRepository(profile);
    final router = GoRouter(
      initialLocation: '/splash',
      routes: [
        GoRoute(
          path: '/splash',
          builder: (context, state) => const SplashScreen(),
        ),
        GoRoute(
          path: '/login',
          builder: (context, state) => const LoginScreen(),
        ),
        GoRoute(
          path: '/onboarding',
          builder: (context, state) => const OnboardingScreen(),
        ),
        GoRoute(
          path: '/assessment',
          builder: (context, state) => const AssessmentScreen(),
        ),
        GoRoute(path: '/home', builder: (context, state) => const HomeScreen()),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [profileRepositoryProvider.overrideWithValue(repository)],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('incomplete onboarding resumes at onboarding after restart', (
    tester,
  ) async {
    await openSplash(tester, _profile(onboardingCompleted: false));

    expect(find.text('İngilizce öğrenme amacın ne?'), findsOneWidget);
  });

  testWidgets('self-assessment does not skip the actual placement test', (
    tester,
  ) async {
    await openSplash(
      tester,
      _profile(selfAssessedLevel: 'B2', assessmentCompleted: false),
    );

    expect(find.text('İngilizce Seviyeni Keşfet'), findsOneWidget);
  });

  testWidgets('completed assessment resumes at home without a retake action', (
    tester,
  ) async {
    await openSplash(
      tester,
      _profile(selfAssessedLevel: null, assessmentCompleted: true),
    );

    expect(find.text('Merhaba!'), findsOneWidget);
    expect(find.text('Seviye testi tamamlandı'), findsOneWidget);
    expect(find.text('Seviye Testine Başla'), findsNothing);
  });

  testWidgets('signed-out deep links to assessment questions return to login', (
    tester,
  ) async {
    await Supabase.instance.client.auth.signOut();
    final router = app_router.appRouter;
    router.go('/assessment/questions/session-1');

    await tester.pumpWidget(
      ProviderScope(child: MaterialApp.router(routerConfig: router)),
    );
    await tester.pumpAndSettle();

    expect(
      router.routerDelegate.currentConfiguration.matches.last.matchedLocation,
      '/login',
    );
  });
}

Profile _profile({
  bool onboardingCompleted = true,
  String? selfAssessedLevel = 'B1',
  bool assessmentCompleted = false,
}) => Profile(
  learningGoals: const ['general'],
  dailyMinutes: 15,
  preferredLanguage: 'tr',
  selfAssessedLevel: selfAssessedLevel,
  onboardingCompleted: onboardingCompleted,
  assessmentCompleted: assessmentCompleted,
);

class FakeProfileRepository implements ProfileRepository {
  FakeProfileRepository(this.profile);

  final Profile profile;

  @override
  Future<void> setAiWritingConsent(bool allowed) => throw UnimplementedError();

  @override
  Future<void> deleteMyData() => throw UnimplementedError();

  @override
  Future<Profile> getMyProfile() async => profile;

  @override
  Future<Profile> saveOnboarding({
    required List<String> learningGoals,
    required int dailyMinutes,
    required String preferredLanguage,
    required String? selfAssessedLevel,
  }) => throw UnimplementedError();
}
