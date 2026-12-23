import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:go_router/go_router.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:frontend/features/onboarding/data/profile.dart';
import 'package:frontend/features/onboarding/data/profile_repository.dart';
import 'package:frontend/features/writing/data/writing_repository.dart';
import 'package:frontend/features/writing/data/writing_submission.dart';
import 'package:frontend/features/writing/data/writing_task.dart';
import 'package:frontend/features/writing/presentation/writing_result_screen.dart';
import 'package:frontend/features/writing/presentation/writing_grammar_rule_screen.dart';
import 'package:frontend/features/writing/presentation/writing_screen.dart';
import 'package:frontend/features/writing/presentation/writing_task_detail_screen.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets(
    'autosaves a local draft and restores it when the task is reopened',
    (tester) async {
      final repository = FakeWritingRepository();
      final router = _router(initialLocation: '/writing/tasks/7');
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            myProfileProvider.overrideWith((ref) async => _profile()),
            writingRepositoryProvider.overrideWithValue(repository),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      const draft = 'A draft that should survive closing the app';
      await tester.enterText(find.byType(TextField), draft);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      final preferences = await SharedPreferences.getInstance();
      expect(preferences.getString('writing_draft_7'), draft);

      router.go('/writing');
      await tester.pumpAndSettle();
      await tester.tap(find.text('The Importance of Technology'));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsOneWidget);
      expect(
        (find.byType(TextField).evaluate().single.widget as TextField)
            .controller
            ?.text,
        draft,
      );

      await tester.pumpWidget(const SizedBox());
      await preferences.clear();
    },
  );

  testWidgets('prefers a server submission over the local draft', (tester) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString('writing_draft_7', 'local text');
    final repository = FakeWritingRepository()
      ..latest = _submission(status: 'draft', content: 'server text');
    final router = _router(initialLocation: '/writing/tasks/7');
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [writingRepositoryProvider.overrideWithValue(repository)],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      (find.byType(TextField).evaluate().single.widget as TextField)
          .controller
          ?.text,
      'server text',
    );
    expect(preferences.containsKey('writing_draft_7'), isFalse);
  });

  testWidgets(
    'lists tasks, saves a short draft, counts words and shows feedback',
    (tester) async {
      final repository = FakeWritingRepository();
      final router = _router();
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            myProfileProvider.overrideWith((ref) async => _profile()),
            writingRepositoryProvider.overrideWithValue(repository),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Görev seviyesi filtresi'), findsOneWidget);
      expect(
        find.textContaining('yalnızca başlangıç önerisidir'),
        findsOneWidget,
      );
      expect(find.text('The Importance of Technology'), findsOneWidget);

      await tester.tap(find.text('The Importance of Technology'));
      await tester.pumpAndSettle();
      expect(find.byType(WritingTaskDetailScreen), findsOneWidget);
      expect(find.text('Yönerge'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);

      await tester.drag(find.byType(ListView).last, const Offset(0, -700));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Gönder ve değerlendir'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gönder ve değerlendir'));
      await tester.pumpAndSettle();
      expect(find.text('Göndermeden önce bir metin yaz.'), findsOneWidget);
      expect(repository.saveCalls, isEmpty);

      await tester.enterText(find.byType(TextField), 'A small draft');
      await tester.pump();
      expect(find.text('3 kelime'), findsOneWidget);
      await tester.drag(find.byType(ListView).last, const Offset(0, -300));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Taslağı kaydet'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Taslağı kaydet'));
      await tester.pumpAndSettle();
      expect(repository.saveCalls.single.isDraft, isTrue);

      await tester.enterText(
        find.byType(TextField),
        'Technology helps people learn, communicate, and solve everyday problems.',
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('9 kelime'), findsOneWidget);
      await tester.drag(find.byType(ListView).last, const Offset(0, -300));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Gönder ve değerlendir'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gönder ve değerlendir'));
      await tester.pumpAndSettle();
      await _approveConsentIfShown(tester);

      expect(find.byType(WritingResultScreen), findsOneWidget);
      expect(find.text('Your ideas are easy to follow.'), findsOneWidget);
      expect(find.text('İyi'), findsWidgets);
      expect(find.text('I went to school.'), findsNWidgets(2));
      expect(repository.evaluationCalls, ['new:1']);
      final preferences = await SharedPreferences.getInstance();
      expect(preferences.containsKey('writing_draft_7'), isFalse);
    },
  );

  testWidgets('opens the feedback grammar rule from its correction', (
    tester,
  ) async {
    final repository = FakeWritingRepository()
      ..latest = _submission(status: 'evaluated', content: 'I goed to school.');
    final router = _router(initialLocation: '/writing/submissions/new:1');
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          myProfileProvider.overrideWith(
            (ref) async => _profile(preferredLanguage: 'tr'),
          ),
          writingRepositoryProvider.overrideWithValue(repository),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    await tester.drag(find.byType(ListView).first, const Offset(0, -450));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('İlgili kuralı gör'));
    await tester.tap(find.text('İlgili kuralı gör'));
    await tester.pumpAndSettle();

    expect(find.text('Dil bilgisi kuralı'), findsOneWidget);
    expect(find.text('Kural'), findsOneWidget);
    expect(find.text('Örnekler'), findsOneWidget);
    expect(find.text('Yaygın hata'), findsOneWidget);
    expect(find.text('Yazındaki düzeltme'), findsOneWidget);
    expect(
      router.routerDelegate.currentConfiguration.matches.last.matchedLocation,
      '/writing/submissions/new:1/rules/0',
    );
  });

  testWidgets('localizes the grammar rule page in English', (tester) async {
    final repository = FakeWritingRepository()
      ..latest = _submission(status: 'evaluated', content: 'I goed to school.');
    final router = _router(
      initialLocation: '/writing/submissions/new:1/rules/0',
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          myProfileProvider.overrideWith(
            (ref) async => _profile(preferredLanguage: 'en'),
          ),
          writingRepositoryProvider.overrideWithValue(repository),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Grammar rule'), findsOneWidget);
    expect(find.text('Rule'), findsOneWidget);
    expect(find.text('Examples'), findsOneWidget);
    expect(find.text('Common mistake'), findsOneWidget);
    expect(
      find.text('The past simple describes completed actions.'),
      findsOneWidget,
    );
  });

  testWidgets('opens a free-writing editor at the selected CEFR level', (
    tester,
  ) async {
    final repository = FakeWritingRepository();
    final router = _router();
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          myProfileProvider.overrideWith((ref) async => _profile()),
          writingRepositoryProvider.overrideWithValue(repository),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Serbest yazı'));
    await tester.pumpAndSettle();

    expect(repository.freeWritingLevels, ['B1']);
    expect(find.byType(WritingTaskDetailScreen), findsOneWidget);
    expect(find.text('Serbest yazı B1'), findsOneWidget);
  });

  testWidgets('uses assessed Writing level instead of self-assessed level', (
    tester,
  ) async {
    final repository = FakeWritingRepository();
    final router = _router();
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          myProfileProvider.overrideWith(
            (ref) async => _profile(
              selfAssessedLevel: 'A1',
              skillLevels: const [
                ProfileSkillLevel(
                  skill: 'writing',
                  currentLevel: 'B2',
                  source: 'assessment',
                ),
              ],
            ),
          ),
          writingRepositoryProvider.overrideWithValue(repository),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('B2'), findsNWidgets(2));
    expect(find.textContaining('yalnızca başlangıç önerisidir'), findsNothing);
    expect(repository.requestedLevels, ['B2']);
  });

  testWidgets('allows filtering tasks after an assessed level is available', (
    tester,
  ) async {
    final repository = FakeWritingRepository();
    final router = _router();
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          myProfileProvider.overrideWith(
            (ref) async => _profile(
              skillLevels: const [
                ProfileSkillLevel(
                  skill: 'writing',
                  currentLevel: 'B2',
                  source: 'assessment',
                ),
              ],
            ),
          ),
          writingRepositoryProvider.overrideWithValue(repository),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(DropdownButton<String>), findsOneWidget);
    expect(repository.requestedLevels, ['B2']);
    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('A1').last);
    await tester.pumpAndSettle();

    expect(repository.requestedLevels, ['B2', 'A1']);
  });

  testWidgets('reopens the saved task draft instead of creating a new one', (
    tester,
  ) async {
    final repository = FakeWritingRepository();
    final router = _router();
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          myProfileProvider.overrideWith((ref) async => _profile()),
          writingRepositoryProvider.overrideWithValue(repository),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('The Importance of Technology'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Only three words');
    await tester.drag(find.byType(ListView).last, const Offset(0, -700));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byType(FilledButton));
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(find.textContaining('en az 8 kelime'), findsOneWidget);
    expect(repository.saveCalls, isEmpty);

    final longText = List.filled(41, 'word').join(' ');
    await tester.enterText(find.byType(TextField), longText);
    await tester.pump();
    await tester.ensureVisible(find.byType(FilledButton));
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(find.textContaining('en fazla 40 kelime'), findsOneWidget);
    expect(repository.saveCalls, isEmpty);

    const draft = 'Technology helps people solve many everyday problems.';
    await tester.enterText(find.byType(TextField), draft);
    await tester.pump();
    await tester.drag(find.byType(ListView).last, const Offset(0, -700));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byType(OutlinedButton));
    await tester.tap(find.byType(OutlinedButton));
    await tester.pumpAndSettle();
    expect(repository.saveCalls, hasLength(1));
    expect(repository.saveCalls.single.isDraft, isTrue);

    router.pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('The Importance of Technology').first);
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
    expect(
      (tester.widget(find.byType(TextField)) as TextField).controller!.text,
      draft,
    );
    expect(repository.saveCalls, hasLength(1));
  });

  testWidgets(
    'keeps writing after evaluation fails and retries without resaving',
    (tester) async {
      final repository = FakeWritingRepository(
        evaluationError: StateError('Temporary evaluation failure'),
      );
      final router = _router();
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            myProfileProvider.overrideWith((ref) async => _profile()),
            writingRepositoryProvider.overrideWithValue(repository),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('The Importance of Technology').first);
      await tester.pumpAndSettle();

      const content =
          'Technology helps people learn and solve everyday problems.';
      await tester.enterText(find.byType(TextField), content);
      await tester.pump();
      await tester.drag(find.byType(ListView).last, const Offset(0, -700));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byType(FilledButton));
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();

      await _approveConsentIfShown(tester);
      expect(
        find.textContaining('Bir sorun oluştu. Lütfen tekrar dene.'),
        findsOneWidget,
      );
      expect(
        (tester.widget(find.byType(TextField)) as TextField).controller!.text,
        content,
      );
      expect(repository.saveCalls, hasLength(1));
      expect(repository.evaluationCalls, ['new:1']);

      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();
      expect(repository.saveCalls, hasLength(1));
      expect(repository.evaluationCalls, ['new:1', 'new:1']);
      expect(
        (tester.widget(find.byType(TextField)) as TextField).controller!.text,
        content,
      );
    },
  );

  testWidgets('shows the empty state when no writing tasks are available', (
    tester,
  ) async {
    final repository = FakeWritingRepository(tasks: const []);
    final router = _router();
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          myProfileProvider.overrideWith((ref) async => _profile()),
          writingRepositoryProvider.overrideWithValue(repository),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Bu seviyede henüz görev bulunmuyor.'), findsOneWidget);
    expect(find.text('The Importance of Technology'), findsNothing);
  });

  testWidgets('asks permission before sending writing to AI', (tester) async {
    final repository = FakeWritingRepository();
    final router = _router();
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          myProfileProvider.overrideWith((ref) async => _profile()),
          writingRepositoryProvider.overrideWithValue(repository),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('The Importance of Technology').first);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextField),
      'Technology helps people learn and solve everyday problems.',
    );
    await tester.pump();
    await tester.drag(find.byType(ListView).last, const Offset(0, -700));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    expect(find.text('Bilgilendirme'), findsOneWidget);
    expect(repository.saveCalls, isEmpty);
    expect(repository.evaluationCalls, isEmpty);

    await tester.tap(find.textContaining('Geri'));
    await tester.pumpAndSettle();
    expect(find.byType(WritingTaskDetailScreen), findsOneWidget);
    expect(repository.saveCalls, isEmpty);

    await tester.ensureVisible(find.byType(FilledButton));
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Anlad'));
    await tester.pumpAndSettle();

    expect(find.byType(WritingResultScreen), findsOneWidget);
    expect(repository.saveCalls, hasLength(1));
    expect(repository.evaluationCalls, ['new:1']);
  });

  testWidgets('does not submit when persistent AI consent is unavailable', (
    tester,
  ) async {
    final repository = FakeWritingRepository();
    final router = _router();
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          myProfileProvider.overrideWith(
            (ref) async => _profile(aiConsentAvailable: false),
          ),
          writingRepositoryProvider.overrideWithValue(repository),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('The Importance of Technology').first);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextField),
      'Technology helps people learn and solve everyday problems.',
    );
    await tester.pump();
    await tester.drag(find.byType(ListView).last, const Offset(0, -700));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Kalıcı AI izni henüz sunucuda etkin değil.'),
      findsOneWidget,
    );
    expect(repository.saveCalls, isEmpty);
    expect(repository.evaluationCalls, isEmpty);
  });

  testWidgets('shows an evaluation state while the AI request is pending', (
    tester,
  ) async {
    final pendingEvaluation = Completer<WritingSubmission>();
    final repository = FakeWritingRepository(
      evaluationCompleter: pendingEvaluation,
    );
    final router = _router();
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          myProfileProvider.overrideWith((ref) async => _profile()),
          writingRepositoryProvider.overrideWithValue(repository),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('The Importance of Technology').first);
    await tester.pumpAndSettle();
    const content =
        'Technology helps people learn and solve everyday problems.';
    await tester.enterText(find.byType(TextField), content);
    await tester.pump();
    await tester.drag(find.byType(ListView).last, const Offset(0, -700));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Anlad'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Yazın inceleniyor...'), findsOneWidget);
    expect(find.byType(WritingTaskDetailScreen), findsOneWidget);
    expect(repository.evaluationCalls, ['new:1']);

    pendingEvaluation.complete(
      _submission(status: 'evaluated', content: content),
    );
    await tester.pumpAndSettle();
    expect(find.byType(WritingResultScreen), findsOneWidget);
  });
}

Future<void> _approveConsentIfShown(WidgetTester tester) async {
  if (find.text('Bilgilendirme').evaluate().isEmpty) return;
  await tester.tap(find.textContaining('Anlad'));
  await tester.pumpAndSettle();
}

GoRouter _router({String initialLocation = '/writing'}) => GoRouter(
  initialLocation: initialLocation,
  routes: [
    GoRoute(
      path: '/writing',
      builder: (context, state) => const WritingScreen(),
    ),
    GoRoute(
      path: '/writing/tasks/:taskId',
      builder: (context, state) => WritingTaskDetailScreen(
        taskId: int.parse(state.pathParameters['taskId']!),
        submissionId: state.uri.queryParameters['draftId'],
      ),
    ),
    GoRoute(
      path: '/writing/submissions/:submissionId',
      builder: (context, state) => WritingResultScreen(
        submissionId: state.pathParameters['submissionId']!,
      ),
    ),
    GoRoute(
      path: '/writing/submissions/:submissionId/rules/:correctionIndex',
      builder: (context, state) => WritingGrammarRuleScreen(
        submissionId: state.pathParameters['submissionId']!,
        correctionIndex: int.parse(state.pathParameters['correctionIndex']!),
      ),
    ),
  ],
);

Profile _profile({
  String? selfAssessedLevel = 'B1',
  List<ProfileSkillLevel> skillLevels = const [],
  String preferredLanguage = 'en',
  bool aiConsentAvailable = true,
  bool? aiConsent = true,
}) => Profile(
  learningGoals: ['general'],
  dailyMinutes: 15,
  preferredLanguage: preferredLanguage,
  selfAssessedLevel: selfAssessedLevel,
  onboardingCompleted: true,
  assessmentCompleted: true,
  aiWritingConsentAvailable: aiConsentAvailable,
  allowAiWritingEvaluation: aiConsent,
  skillLevels: skillLevels,
);

final _task = WritingTask(
  id: 7,
  title: 'The Importance of Technology',
  description: 'Explain how technology affects everyday life.',
  level: 'B1',
  topic: 'Technology',
  instructions: 'Give two examples and explain one benefit.',
  exampleText: 'Technology helps people find information quickly.',
  minimumWords: 8,
  maximumWords: 40,
  estimatedMinutes: 20,
);

class FakeWritingRepository extends WritingRepository {
  FakeWritingRepository({
    this.tasks,
    this.evaluationError,
    this.evaluationCompleter,
  }) : super(
         ApiClient(client: MockClient((_) async => http.Response('{}', 200))),
       );

  final List<({String content, bool isDraft})> saveCalls = [];
  final List<String> evaluationCalls = [];
  final List<String?> requestedLevels = [];
  final List<String> freeWritingLevels = [];
  final List<WritingTask>? tasks;
  final Object? evaluationError;
  final Completer<WritingSubmission>? evaluationCompleter;
  WritingSubmission? latest;
  WritingTask? freeTask;

  @override
  Future<List<WritingTask>> getTasks({String? level}) async {
    requestedLevels.add(level);
    return tasks ??
        [
          WritingTask(
            id: _task.id,
            title: _task.title,
            description: _task.description,
            level: level ?? _task.level,
            topic: _task.topic,
            instructions: _task.instructions,
            exampleText: _task.exampleText,
            minimumWords: _task.minimumWords,
            maximumWords: _task.maximumWords,
            estimatedMinutes: _task.estimatedMinutes,
          ),
        ];
  }

  @override
  Future<WritingTask> getTask(int taskId) async =>
      taskId == freeTask?.id ? freeTask! : _task;

  @override
  Future<WritingTask> getFreeWritingTask(String level) async {
    freeWritingLevels.add(level);
    freeTask = WritingTask(
      id: 99,
      title: 'Serbest yazı $level',
      description: 'Kendi konunu seç.',
      level: level,
      topic: 'Free writing',
      instructions: 'Choose any subject.',
      exampleText: '',
      minimumWords: 8,
      maximumWords: 60,
      estimatedMinutes: 10,
      isFreeWrite: true,
    );
    return freeTask!;
  }

  @override
  Future<List<WritingSubmission>> getSubmissions() async =>
      latest == null ? [] : [latest!];

  @override
  Future<WritingSubmission> getSubmission(String submissionId) async =>
      latest ?? _submission(status: 'draft', content: '');

  @override
  Future<WritingSubmission> saveSubmission({
    required int taskId,
    required String content,
    required bool isDraft,
    String? submissionId,
  }) async {
    saveCalls.add((content: content, isDraft: isDraft));
    latest = _submission(
      status: isDraft ? 'draft' : 'submitted',
      content: content,
    );
    return latest!;
  }

  @override
  Future<WritingSubmission> evaluateSubmission(String submissionId) async {
    evaluationCalls.add(submissionId);
    if (evaluationError case final error?) throw error;
    if (evaluationCompleter != null) return evaluationCompleter!.future;
    latest = _submission(status: 'evaluated', content: latest!.content);
    return latest!;
  }
}

WritingSubmission _submission({
  required String status,
  required String content,
}) => WritingSubmission(
  id: 'new:1',
  taskId: _task.id,
  userId: 'user-1',
  content: content,
  wordCount: content.trim().isEmpty
      ? 0
      : content.trim().split(RegExp(r'\s+')).length,
  status: status,
  createdAt: DateTime.utc(2026, 12, 7),
  updatedAt: DateTime.utc(2026, 12, 7),
  task: _task,
  feedback: status == 'evaluated'
      ? const WritingFeedback(
          overallFeedback: 'Your ideas are easy to follow.',
          grammarScore: 80,
          vocabularyScore: 75,
          coherenceScore: 85,
          taskCompletionScore: 90,
          corrections: [
            WritingCorrection(
              originalText: 'I goed to school.',
              correctedText: 'I went to school.',
              explanation: 'The past tense of go is went.',
              naturalAlternative: 'I attended school.',
              ruleTitle: 'Irregular past tense',
              ruleExplanation: 'Use went for a completed action in the past.',
              grammarTopic: 'Past simple',
              grammarExplanation: {
                'topic': 'Past simple',
                'level': 'A1',
                'title': 'Past simple',
                'rule': 'The past simple describes completed actions.',
                'examples': ['I walked home.', 'They went to school.'],
                'common_mistake':
                    'Using the present form for completed actions.',
              },
            ),
          ],
          improvedVersion: 'I went to school.',
          strengths: ['Clear sentence structure'],
          improvementAreas: ['Past tense usage'],
        )
      : null,
);
