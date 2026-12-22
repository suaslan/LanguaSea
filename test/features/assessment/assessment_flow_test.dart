import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:frontend/features/assessment/data/assessment_repository.dart';
import 'package:frontend/features/assessment/presentation/assessment_questions_screen.dart';
import 'package:frontend/features/assessment/presentation/assessment_result_screen.dart';
import 'package:frontend/features/assessment/presentation/assessment_screen.dart';
import 'package:frontend/features/home/presentation/home_screen.dart';
import 'package:frontend/features/onboarding/data/profile.dart';
import 'package:frontend/features/onboarding/data/profile_repository.dart';

void main() {
  testWidgets('saves answers immediately and retries a failed save on finish', (
    tester,
  ) async {
    final profileRepository = FakeProfileRepository();
    final repository = FakeAssessmentRepository(profileRepository);
    final router = _questionsRouter(repository);
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [assessmentRepositoryProvider.overrideWithValue(repository)],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Option A'));
    await tester.pumpAndSettle();
    expect(repository.savedAnswers, hasLength(1));
    expect(repository.savedAnswers.single.single['selected_option'], 0);

    repository.failNextSave = true;
    await tester.tap(find.text('Option B'));
    await tester.pumpAndSettle();
    expect(repository.savedAnswers, hasLength(2));
    expect(repository.savedAnswers.last.single['selected_option'], 1);

    await tester.tap(find.text('Testi tamamla'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Testi bitir'));
    await tester.pumpAndSettle();

    expect(repository.savedAnswers, hasLength(3));
    expect(repository.savedAnswers.last.single['selected_option'], 1);
    expect(repository.finishCalls, 1);
  });

  testWidgets(
    'assessment results navigate to home without leaving quiz routes',
    (tester) async {
      final profileRepository = FakeProfileRepository();
      final repository = FakeAssessmentRepository(profileRepository);
      final router = GoRouter(
        initialLocation: '/home',
        routes: [
          GoRoute(
            path: '/assessment',
            builder: (context, state) => const AssessmentScreen(),
          ),
          GoRoute(
            path: '/assessment/questions/:sessionId',
            builder: (context, state) => AssessmentQuestionsScreen(
              sessionId: state.pathParameters['sessionId']!,
            ),
          ),
          GoRoute(
            path: '/assessment-result',
            builder: (context, state) => AssessmentResultScreen(
              result: state.extra! as Map<String, dynamic>,
            ),
          ),
          GoRoute(
            path: '/home',
            builder: (context, state) => const HomeScreen(),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            assessmentRepositoryProvider.overrideWithValue(repository),
            profileRepositoryProvider.overrideWithValue(profileRepository),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Seviye testine başla'), findsOneWidget);
      await tester.ensureVisible(find.text('Seviye testine başla'));
      await tester.tap(find.text('Seviye testine başla'));
      await tester.pumpAndSettle();

      expect(find.text('İngilizce Seviyeni Keşfet'), findsOneWidget);
      await tester.ensureVisible(find.text('Teste Başla'));
      await tester.tap(find.text('Teste Başla'));
      await tester.pumpAndSettle();
      expect(find.text('Soru 1'), findsOneWidget);
      expect(
        router.routerDelegate.currentConfiguration.matches.last.matchedLocation,
        '/assessment/questions/session-1',
      );

      await tester.tap(find.text('Testi tamamla'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Testi bitir'));
      await tester.pumpAndSettle();

      expect(find.text('Seviye testin tamamlandı'), findsOneWidget);
      await tester.tap(find.text('Ana sayfaya geç'));
      await tester.pumpAndSettle();

      expect(find.text('Merhaba!'), findsOneWidget);
      expect(find.text('Soru 1'), findsNothing);
      expect(find.text('İngilizce Seviyeni Keşfet'), findsNothing);
      expect(find.text('Seviye testi tamamlandı'), findsOneWidget);
      expect(find.text('Seviye Testine Başla'), findsNothing);
      expect(repository.finishCalls, 1);
      expect(repository.resultCalls, 0);
    },
  );
}

class FakeProfileRepository implements ProfileRepository {
  bool assessmentCompleted = false;

  @override
  Future<void> setAiWritingConsent(bool allowed) => throw UnimplementedError();

  @override
  Future<void> deleteMyData() => throw UnimplementedError();

  @override
  Future<Profile> getMyProfile() async => Profile(
    learningGoals: ['general'],
    dailyMinutes: 15,
    preferredLanguage: 'en',
    selfAssessedLevel: 'B1',
    onboardingCompleted: true,
    assessmentCompleted: assessmentCompleted,
  );

  @override
  Future<Profile> saveOnboarding({
    required List<String> learningGoals,
    required int dailyMinutes,
    required String preferredLanguage,
    required String? selfAssessedLevel,
  }) => throw UnimplementedError();
}

class FakeAssessmentRepository implements AssessmentRepository {
  FakeAssessmentRepository(this.profileRepository);

  final FakeProfileRepository profileRepository;
  int finishCalls = 0;
  int resultCalls = 0;
  bool failNextSave = false;
  final List<List<Map<String, dynamic>>> savedAnswers = [];

  @override
  Future<Map<String, dynamic>> startAssessment() async => {
    'session_id': 'session-1',
    'status': 'in_progress',
  };

  @override
  Future<Map<String, dynamic>> getQuestions(String sessionId) async => {
    'session_id': sessionId,
    'passages': <Map<String, dynamic>>[],
    'questions': [
      {
        'id': 1,
        'skill': 'grammar',
        'prompt': 'Choose the correct answer.',
        'options': ['Option A', 'Option B', 'Option C', 'Option D'],
      },
    ],
  };

  @override
  Future<Map<String, dynamic>> saveAnswers(
    String sessionId,
    List<Map<String, dynamic>> answers,
  ) async {
    savedAnswers.add(answers);
    if (failNextSave) {
      failNextSave = false;
      throw Exception('temporary save failure');
    }
    return {'session_id': sessionId, 'saved': answers.length};
  }

  @override
  Future<Map<String, dynamic>> finishAssessment(String sessionId) async {
    finishCalls++;
    profileRepository.assessmentCompleted = true;
    return {
      'session_id': sessionId,
      'status': 'completed',
      'results': [
        {
          'skill': 'grammar',
          'estimated_level': 'A1',
          'correct_count': 1,
          'total_count': 1,
        },
      ],
    };
  }

  @override
  Future<Map<String, dynamic>> getResult(String sessionId) async {
    resultCalls++;
    return {
      'session_id': sessionId,
      'results': [
        {
          'skill': 'grammar',
          'estimated_level': 'A1',
          'correct_count': 1,
          'total_count': 1,
        },
      ],
      'note': 'Tahmini sonuç',
    };
  }
}

GoRouter _questionsRouter(FakeAssessmentRepository repository) => GoRouter(
  initialLocation: '/assessment/questions/session-1',
  routes: [
    GoRoute(
      path: '/assessment/questions/:sessionId',
      builder: (context, state) => AssessmentQuestionsScreen(
        sessionId: state.pathParameters['sessionId']!,
      ),
    ),
    GoRoute(
      path: '/assessment-result',
      builder: (context, state) =>
          AssessmentResultScreen(result: state.extra! as Map<String, dynamic>),
    ),
  ],
);
