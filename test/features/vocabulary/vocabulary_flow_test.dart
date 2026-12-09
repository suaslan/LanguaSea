import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:frontend/features/home/presentation/home_screen.dart';
import 'package:frontend/features/onboarding/data/profile.dart';
import 'package:frontend/features/onboarding/data/profile_repository.dart';
import 'package:frontend/features/vocabulary/data/vocabulary_repository.dart';
import 'package:frontend/features/vocabulary/data/vocabulary_word.dart';
import 'package:frontend/features/vocabulary/presentation/vocabulary_history_screen.dart';
import 'package:frontend/features/vocabulary/presentation/vocabulary_review_screen.dart';
import 'package:frontend/features/vocabulary/presentation/vocabulary_screen.dart';

void main() {
  testWidgets('pool saves a word to the real personal list state', (
    tester,
  ) async {
    final repository = FakeVocabularyRepository();
    final router = _router();
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [vocabularyRepositoryProvider.overrideWithValue(repository)],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    final word = find.text('arrive', skipOffstage: false);
    await tester.ensureVisible(word);
    await tester.pumpAndSettle();
    expect(find.text('arrive'), findsOneWidget);

    final saveButton = find.byTooltip(
      'Kişisel listeye ekle',
      skipOffstage: false,
    );
    await tester.ensureVisible(saveButton.first);
    await tester.pumpAndSettle();
    await tester.tap(saveButton.first);
    await tester.pumpAndSettle();

    expect(repository.savedWordIds, [1]);
    expect(find.text('“arrive” kişisel listene eklendi.'), findsOneWidget);
  });

  testWidgets('home Words tab opens the vocabulary module', (tester) async {
    final repository = FakeVocabularyRepository();
    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        GoRoute(path: '/home', builder: (context, state) => const HomeScreen()),
        GoRoute(
          path: '/vocabulary',
          builder: (context, state) => const HomeScreen(initialTab: 2),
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
          vocabularyRepositoryProvider.overrideWithValue(repository),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.bookmark_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Kelime keşfi'), findsOneWidget);
  });

  testWidgets('review reveals meaning and records each learner rating', (
    tester,
  ) async {
    final repository = FakeVocabularyRepository();
    final router = _router(initialLocation: '/vocabulary/review');
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [vocabularyRepositoryProvider.overrideWithValue(repository)],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('arrive'), findsOneWidget);
    expect(find.text('varmak'), findsNothing);
    await tester.tap(find.text('Anlamı göster'));
    await tester.pumpAndSettle();
    expect(find.text('varmak'), findsOneWidget);

    await tester.tap(find.text('Kolay'));
    await tester.pumpAndSettle();
    expect(repository.reviewAnswers, [(1, 'easy')]);
    expect(find.text('borrow'), findsOneWidget);
    await tester.tap(find.text('Anlamı göster'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Zorlandım'));
    await tester.pumpAndSettle();
    expect(repository.reviewAnswers, [(1, 'easy'), (2, 'hard')]);
    expect(find.text('Tekrar tamamlandı'), findsOneWidget);
  });

  testWidgets('personal words filter by status and can be removed', (
    tester,
  ) async {
    final repository = FakeVocabularyRepository()..savedWordIds.add(1);
    final router = _router(initialLocation: '/vocabulary/mine');
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [vocabularyRepositoryProvider.overrideWithValue(repository)],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('arrive'), findsOneWidget);
    await tester.tap(find.text('Güçlendirildi'));
    await tester.pumpAndSettle();
    expect(
      find.text('Bu filtrelerde kayıtlı kelime bulunmuyor.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Tüm durumlar'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Kişisel listeden çıkar'));
    await tester.pumpAndSettle();
    expect(repository.savedWordIds, isEmpty);
  });

  testWidgets('review history displays persisted legacy review fields', (
    tester,
  ) async {
    final repository = FakeVocabularyRepository();
    final router = _router(initialLocation: '/vocabulary/history');
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [vocabularyRepositoryProvider.overrideWithValue(repository)],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(VocabularyHistoryScreen), findsOneWidget);
    expect(find.text('arrive'), findsOneWidget);
    expect(find.text('Zorlandım · Adım 0 → 0'), findsOneWidget);
  });
}

GoRouter _router({String initialLocation = '/vocabulary'}) => GoRouter(
  initialLocation: initialLocation,
  routes: [
    GoRoute(
      path: '/vocabulary',
      builder: (context, state) => const VocabularyScreen(),
    ),
    GoRoute(
      path: '/vocabulary/review',
      builder: (context, state) => const VocabularyReviewScreen(),
    ),
    GoRoute(
      path: '/vocabulary/mine',
      builder: (context, state) => const VocabularyListScreen(),
    ),
    GoRoute(
      path: '/vocabulary/history',
      builder: (context, state) => const VocabularyHistoryScreen(),
    ),
  ],
);

class FakeVocabularyRepository extends VocabularyRepository {
  FakeVocabularyRepository()
    : super(
        ApiClient(client: MockClient((_) async => http.Response('{}', 200))),
      );

  final Set<int> savedWordIds = {};
  final List<(int, String)> reviewAnswers = [];
  final List<VocabularyReview> reviewHistory = [
    VocabularyReview(
      id: 1,
      itemId: 1,
      word: 'arrive',
      result: 'hard',
      stepBefore: 0,
      stepAfter: 0,
      reviewedAt: DateTime.utc(2026, 12, 8, 12),
      responseTimeMs: 850,
    ),
  ];

  @override
  Future<List<VocabularyWord>> getPool({String? level}) async => _words
      .where((word) => level == null || word.cefrLevel == level)
      .map((word) {
        return VocabularyWord(
          id: word.id,
          word: word.word,
          cefrLevel: word.cefrLevel,
          meaning: word.meaning,
          phonetic: word.phonetic,
          exampleSentence: word.exampleSentence,
          exampleTranslation: word.exampleTranslation,
          savedStatus: savedWordIds.contains(word.id) ? 'learning' : null,
        );
      })
      .toList();

  @override
  Future<VocabularyStats> getStats() async => VocabularyStats(
    total: savedWordIds.length,
    learning: savedWordIds.length,
    newWords: 0,
    strengthened: 0,
    reviewNeeded: 0,
    due: _words.length - reviewAnswers.length,
  );

  @override
  Future<void> save(int wordId) async {
    savedWordIds.add(wordId);
  }

  @override
  Future<void> remove(int wordId) async {
    savedWordIds.remove(wordId);
  }

  @override
  Future<List<VocabularyWord>> getMine({String? level, String? status}) async =>
      (await getPool(level: level))
          .where(
            (word) =>
                word.savedStatus != null &&
                (status == null || word.savedStatus == status),
          )
          .toList();

  @override
  Future<VocabularyStudySession> getStudySession() async =>
      VocabularyStudySession(cards: _words);

  @override
  Future<List<VocabularyReview>> getReviewHistory({int limit = 50}) async =>
      reviewHistory.take(limit).toList();

  @override
  Future<void> review(int wordId, String rating) async {
    reviewAnswers.add((wordId, rating));
  }
}

const _words = [
  VocabularyWord(
    id: 1,
    word: 'arrive',
    cefrLevel: 'A1',
    meaning: 'varmak',
    phonetic: '/əˈraɪv/',
    exampleSentence: 'We arrive at school at eight.',
    exampleTranslation: 'Okula sekizde varırız.',
  ),
  VocabularyWord(
    id: 2,
    word: 'borrow',
    cefrLevel: 'A1',
    meaning: 'ödünç almak',
    phonetic: '/ˈbɒrəʊ/',
    exampleSentence: 'Can I borrow your pencil?',
    exampleTranslation: 'Kalemini ödünç alabilir miyim?',
  ),
];
