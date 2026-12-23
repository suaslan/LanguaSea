import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:frontend/features/home/presentation/home_screen.dart';
import 'package:frontend/features/onboarding/data/profile.dart';
import 'package:frontend/features/onboarding/data/profile_repository.dart';
import 'package:frontend/features/progress/data/progress_report.dart';
import 'package:frontend/features/progress/presentation/providers/progress_provider.dart';
import 'package:frontend/features/skills/domain/skill_level.dart';
import 'package:frontend/features/skills/presentation/skill_detail_screen.dart';
import 'package:frontend/features/profile/presentation/profile_screen.dart';
import 'package:frontend/features/progress/presentation/progress_screen.dart';
import 'package:frontend/features/skills/presentation/skill_expedition_screen.dart';

void main() {
  testWidgets('all home skill cards open their profile-backed detail', (
    tester,
  ) async {
    final profile = Profile(
      learningGoals: const [],
      dailyMinutes: 15,
      preferredLanguage: 'tr',
      selfAssessedLevel: 'A1',
      onboardingCompleted: true,
      assessmentCompleted: true,
      skillLevels: [
        for (final skill in Skill.values.take(3))
          ProfileSkillLevel(
            skill: skill.name,
            currentLevel: 'A1',
            source: 'assessment',
            updatedAt: '2026-12-07T10:00:00Z',
          ),
      ],
    );

    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        GoRoute(path: '/home', builder: (context, state) => const HomeScreen()),
        GoRoute(
          path: '/skills/:skill',
          builder: (context, state) => SkillDetailRouteScreen(
            skill: Skill.values.byName(state.pathParameters['skill']!),
          ),
        ),
        GoRoute(
          path: '/skills/:skill/expedition',
          builder: (context, state) => SkillExpeditionRouteScreen(
            skill: Skill.values.byName(state.pathParameters['skill']!),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          myProfileProvider.overrideWith((ref) async => profile),
          progressReportProvider.overrideWith(
            (ref) async => const ProgressReport(
              writing: {},
              chart: [],
              recentWritings: [],
              vocabulary: {},
              topicMasteries: [
                {
                  'skill': 'grammar',
                  'topic': 'Past simple',
                  'mastery': 0.6,
                  'observations': 3,
                  'enough_data': true,
                },
              ],
            ),
          ),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Past simple'), findsOneWidget);

    for (final skill in Skill.values) {
      final cardLabel = find.text(skill.label).last;
      await tester.ensureVisible(cardLabel);
      await tester.pumpAndSettle();
      await tester.tap(cardLabel);
      await tester.pumpAndSettle();

      expect(find.byType(SkillDetailScreen), findsOneWidget);
      expect(find.text(skill.localizedLabel), findsOneWidget);

      if (profile.skillLevels.any((item) => item.skill == skill.name)) {
        expect(find.text('A1'), findsOneWidget);
      } else {
        expect(
          find.text(
            skill == Skill.listening || skill == Skill.speaking
                ? 'Yakında'
                : 'Henüz değerlendirilmedi',
          ),
          findsOneWidget,
        );
        expect(find.text('A1'), findsNothing);
      }

      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();
      expect(find.byType(SkillDetailScreen), findsNothing);
    }
  });

  testWidgets('the profile bottom tab opens the real profile screen', (
    tester,
  ) async {
    final profile = Profile(
      learningGoals: const ['daily'],
      dailyMinutes: 15,
      preferredLanguage: 'tr',
      selfAssessedLevel: null,
      onboardingCompleted: true,
      assessmentCompleted: true,
      skillLevels: const [],
    );
    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        GoRoute(path: '/home', builder: (context, state) => const HomeScreen()),
        GoRoute(
          path: '/profile',
          builder: (context, state) => const HomeScreen(initialTab: 4),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          myProfileProvider.overrideWith((ref) async => profile),
          progressReportProvider.overrideWith(
            (ref) async => const ProgressReport(
              writing: {},
              chart: [],
              recentWritings: [],
              vocabulary: {},
              topicMasteries: [
                {
                  'skill': 'writing',
                  'topic': 'Sentence composition',
                  'mastery': 0.6,
                  'observations': 3,
                  'enough_data': true,
                },
              ],
            ),
          ),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profil').last);
    await tester.pumpAndSettle();

    expect(find.byType(ProfileScreen), findsOneWidget);
    expect(find.text('Profilim'), findsOneWidget);
  });

  testWidgets('the bottom navigation updates the current route', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        GoRoute(path: '/home', builder: (context, state) => const HomeScreen()),
        GoRoute(
          path: '/progress',
          builder: (context, state) => const Scaffold(body: Text('Progress')),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          myProfileProvider.overrideWith(
            (ref) async => Profile(
              learningGoals: const ['general'],
              dailyMinutes: 15,
              preferredLanguage: 'en',
              selfAssessedLevel: null,
              onboardingCompleted: true,
              assessmentCompleted: true,
              skillLevels: const [],
            ),
          ),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gelişim').last);
    await tester.pumpAndSettle();

    expect(router.routeInformationProvider.value.uri.path, '/progress');
  });

  testWidgets('skill expedition shows real level and no invented progress', (
    tester,
  ) async {
    final profile = Profile(
      learningGoals: const ['general'],
      dailyMinutes: 15,
      preferredLanguage: 'tr',
      selfAssessedLevel: null,
      onboardingCompleted: true,
      assessmentCompleted: true,
      skillLevels: const [
        ProfileSkillLevel(
          skill: 'writing',
          currentLevel: 'B2',
          source: 'assessment',
        ),
      ],
    );
    final router = GoRouter(
      initialLocation: '/skills/writing/expedition',
      routes: [
        GoRoute(
          path: '/skills/:skill/expedition',
          builder: (context, state) => SkillExpeditionRouteScreen(
            skill: Skill.values.byName(state.pathParameters['skill']!),
          ),
        ),
        GoRoute(
          path: '/writing',
          builder: (context, state) =>
              const Scaffold(body: Text('Writing screen')),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          myProfileProvider.overrideWith((ref) async => profile),
          progressReportProvider.overrideWith(
            (ref) async => const ProgressReport(
              writing: {},
              chart: [],
              recentWritings: [],
              vocabulary: {},
              topicMasteries: [
                {
                  'skill': 'writing',
                  'topic': 'Sentence composition',
                  'mastery': 0.6,
                  'observations': 3,
                  'enough_data': true,
                },
              ],
            ),
          ),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Mevcut seviye: B2'), findsOneWidget);
    expect(find.text('318'), findsNothing);
    expect(find.textContaining('% tamamlandÄ±'), findsNothing);
    expect(find.text('Sentence composition'), findsOneWidget);
    expect(find.text('%60'), findsOneWidget);

    await tester.tap(find.text('Writing görevlerini aç'));
    await tester.pumpAndSettle();
    expect(find.text('Writing screen'), findsOneWidget);
  });

  testWidgets('progress skill cards use the GoRouter detail route', (
    tester,
  ) async {
    final profile = Profile(
      learningGoals: const ['general'],
      dailyMinutes: 15,
      preferredLanguage: 'tr',
      selfAssessedLevel: null,
      onboardingCompleted: true,
      assessmentCompleted: true,
      skillLevels: const [
        ProfileSkillLevel(
          skill: 'grammar',
          currentLevel: 'A1',
          source: 'assessment',
        ),
      ],
    );
    final router = GoRouter(
      initialLocation: '/progress',
      routes: [
        GoRoute(
          path: '/progress',
          builder: (context, state) => const ProgressScreen(),
        ),
        GoRoute(
          path: '/skills/:skill',
          builder: (context, state) => SkillDetailRouteScreen(
            skill: Skill.values.byName(state.pathParameters['skill']!),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [myProfileProvider.overrideWith((ref) async => profile)],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dil Bilgisi').first);
    await tester.pumpAndSettle();

    expect(find.byType(SkillDetailScreen), findsOneWidget);
    expect(find.text('A1'), findsOneWidget);
  });
}
