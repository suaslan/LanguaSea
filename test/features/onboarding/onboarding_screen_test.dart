import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:frontend/features/onboarding/data/profile.dart';
import 'package:frontend/features/onboarding/data/profile_repository.dart';
import 'package:frontend/features/onboarding/presentation/onboarding_screen.dart';

void main() {
  group('OnboardingScreen', () {
    late GoRouter router;
    late FakeProfileRepository profileRepository;

    Future<void> openOnboarding(WidgetTester tester) async {
      profileRepository = FakeProfileRepository();
      router = GoRouter(
        initialLocation: '/onboarding',
        routes: [
          GoRoute(
            path: '/onboarding',
            builder: (context, state) => const OnboardingScreen(),
          ),
          GoRoute(
            path: '/assessment',
            builder: (context, state) =>
                const Scaffold(body: Center(child: Text('Assessment ekranı'))),
          ),
          GoRoute(
            path: '/home',
            builder: (context, state) =>
                const Scaffold(body: Center(child: Text('Ana Sayfa'))),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            profileRepositoryProvider.overrideWithValue(profileRepository),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();
      addTearDown(router.dispose);
    }

    Future<void> continueStep(WidgetTester tester) async {
      await tester.tap(find.text('Devam et'));
      await tester.pumpAndSettle();
    }

    Future<void> goToLanguageSelection(WidgetTester tester) async {
      await tester.tap(find.text('Genel gelişim'));
      await tester.pumpAndSettle();
      await continueStep(tester);

      expect(find.text('Günde ne kadar çalışmak istersin?'), findsOneWidget);
      await continueStep(tester);

      expect(
        find.text('Açıklamaları hangi dilde görmek istersin?'),
        findsOneWidget,
      );
    }

    Future<void> goToLevelSelection(WidgetTester tester) async {
      await goToLanguageSelection(tester);
      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();
      await continueStep(tester);

      expect(find.text('İngilizce seviyen hangisi?'), findsOneWidget);
    }

    Future<void> saveOnboarding(WidgetTester tester) async {
      await tester.tap(find.text('Kaydet ve devam et'));
      await tester.pumpAndSettle();
    }

    testWidgets('onboarding doğrudan İngilizce öğrenme hedefiyle başlar', (
      tester,
    ) async {
      await openOnboarding(tester);

      expect(find.text('İngilizce öğrenme amacın ne?'), findsOneWidget);
      expect(find.text('Genel gelişim'), findsOneWidget);
    });

    testWidgets('açıklama dili İngilizce olarak seçilebilir', (tester) async {
      await openOnboarding(tester);
      await goToLanguageSelection(tester);

      expect(find.text('Türkçe'), findsOneWidget);
      expect(find.text('English'), findsOneWidget);

      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.check_circle), findsOneWidget);
    });

    testWidgets('öğrenme amacı seçilebilir', (tester) async {
      await openOnboarding(tester);

      await tester.tap(find.text('Genel gelişim'));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.check_circle), findsOneWidget);
    });

    testWidgets('günlük çalışma süresi seçilebilir', (tester) async {
      await openOnboarding(tester);
      await tester.tap(find.text('Genel gelişim'));
      await tester.pumpAndSettle();
      await continueStep(tester);

      expect(find.text('Günde ne kadar çalışmak istersin?'), findsOneWidget);
      expect(find.text('10 dakika'), findsOneWidget);
      expect(find.text('15 dakika'), findsOneWidget);
      expect(find.text('30 dakika'), findsOneWidget);
      expect(find.text('60 dakika'), findsOneWidget);

      await tester.tap(find.text('30 dakika'));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.check_circle), findsOneWidget);
    });

    testWidgets('altı CEFR seviyesi gösterilir', (tester) async {
      await openOnboarding(tester);
      await goToLevelSelection(tester);

      for (final level in ['A1', 'A2', 'B1', 'B2', 'C1', 'C2']) {
        await tester.scrollUntilVisible(
          find.text(level),
          200,
          scrollable: find.byType(Scrollable).last,
        );
        expect(find.text(level), findsOneWidget);
      }
      expect(find.text('Seviyemi bilmiyorum'), findsOneWidget);
    });

    testWidgets('kullanıcı İngilizce seviyesini seçebilir', (tester) async {
      await openOnboarding(tester);
      await goToLevelSelection(tester);

      await tester.ensureVisible(find.text('B1'));
      await tester.tap(find.text('B1'));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.check_circle), findsOneWidget);
    });

    testWidgets('seviyesini bilmeyen kullanıcı assessment ekranına gider', (
      tester,
    ) async {
      await openOnboarding(tester);
      await goToLevelSelection(tester);

      await tester.drag(find.byType(ListView), const Offset(0, -250));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Seviyemi bilmiyorum'));
      await tester.pumpAndSettle();
      await saveOnboarding(tester);

      expect(find.text('Assessment ekranı'), findsOneWidget);
      expect(profileRepository.saveCalls, 1);
      expect(profileRepository.savedLearningGoals, ['general']);
      expect(profileRepository.savedDailyMinutes, 15);
      expect(profileRepository.savedPreferredLanguage, 'en');
      expect(profileRepository.savedSelfAssessedLevel, isNull);
    });

    testWidgets('seviye seçmeden onboarding kaydedilebilir', (tester) async {
      await openOnboarding(tester);
      await goToLevelSelection(tester);
      await saveOnboarding(tester);

      expect(find.text('Assessment ekranı'), findsOneWidget);
      expect(profileRepository.saveCalls, 1);
      expect(profileRepository.savedSelfAssessedLevel, isNull);
    });
  });
}

class FakeProfileRepository implements ProfileRepository {
  int saveCalls = 0;
  List<String>? savedLearningGoals;
  int? savedDailyMinutes;
  String? savedPreferredLanguage;
  String? savedSelfAssessedLevel;

  @override
  Future<void> setAiWritingConsent(bool allowed) => throw UnimplementedError();

  @override
  Future<void> deleteMyData() => throw UnimplementedError();

  @override
  Future<Profile> getMyProfile() async => _profile();

  @override
  Future<Profile> saveOnboarding({
    required List<String> learningGoals,
    required int dailyMinutes,
    required String preferredLanguage,
    required String? selfAssessedLevel,
  }) async {
    saveCalls++;
    savedLearningGoals = List.of(learningGoals);
    savedDailyMinutes = dailyMinutes;
    savedPreferredLanguage = preferredLanguage;
    savedSelfAssessedLevel = selfAssessedLevel;
    return _profile(
      learningGoals: learningGoals,
      dailyMinutes: dailyMinutes,
      preferredLanguage: preferredLanguage,
      selfAssessedLevel: selfAssessedLevel,
    );
  }

  Profile _profile({
    List<String> learningGoals = const [],
    int dailyMinutes = 15,
    String preferredLanguage = 'tr',
    String? selfAssessedLevel,
  }) => Profile(
    learningGoals: learningGoals,
    dailyMinutes: dailyMinutes,
    preferredLanguage: preferredLanguage,
    selfAssessedLevel: selfAssessedLevel,
    onboardingCompleted: true,
    assessmentCompleted: false,
  );
}
