
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:frontend/features/onboarding/presentation/onboarding_screen.dart';

void main() {
  group('OnboardingScreen', () {
    late GoRouter router;

    Future<void> openOnboarding(WidgetTester tester) async {
      router = GoRouter(
        initialLocation: '/onboarding',
        routes: [
          GoRoute(
            path: '/onboarding',
            builder: (context, state) => const OnboardingScreen(),
          ),
          GoRoute(
            path: '/assessment',
            builder: (context, state) => const Scaffold(
              body: Center(child: Text('Assessment ekranı')),
            ),
          ),
          GoRoute(
            path: '/home',
            builder: (context, state) => const Scaffold(
              body: Center(child: Text('Ana Sayfa')),
            ),
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp.router(routerConfig: router),
      );

      await tester.pumpAndSettle();

      addTearDown(router.dispose);
    }

    Future<void> goToGoalSelection(WidgetTester tester) async {
      await tester.tap(find.text('Keşfe başla'));
      await tester.pumpAndSettle();

      expect(
        find.text('Hangi dili öğrenmek istiyorsun?'),
        findsOneWidget,
      );

      await tester.tap(find.text('Devam et'));
      await tester.pumpAndSettle();

      expect(
        find.text('İngilizce öğrenme amacın ne?'),
        findsOneWidget,
      );
    }

    Future<void> goToLevelSelection(WidgetTester tester) async {
      await goToGoalSelection(tester);

      await tester.tap(find.text('Genel dil gelişimi'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Devam et'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('15-20 dakika'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Devam et'));
      await tester.pumpAndSettle();

      expect(
        find.text('İngilizce seviyeni nasıl tanımlarsın?'),
        findsOneWidget,
      );
    }

    testWidgets('hoş geldin ekranını gösterir', (tester) async {
      await openOnboarding(tester);

      expect(find.text('LanguaSea'), findsOneWidget);
      expect(find.text('Keşfe başla'), findsOneWidget);
    });

    testWidgets('hedef dil olarak İngilizce gösterilir', (tester) async {
      await openOnboarding(tester);

      await tester.tap(find.text('Keşfe başla'));
      await tester.pumpAndSettle();

      expect(
        find.text('Hangi dili öğrenmek istiyorsun?'),
        findsOneWidget,
      );

      expect(find.text('İngilizce'), findsOneWidget);
    });

    testWidgets('öğrenme amacı seçilebilir', (tester) async {
      await openOnboarding(tester);
      await goToGoalSelection(tester);

      await tester.tap(find.text('Genel dil gelişimi'));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.check_circle), findsOneWidget);
    });

    testWidgets('günlük çalışma süresi seçilebilir', (tester) async {
      await openOnboarding(tester);
      await goToGoalSelection(tester);

      await tester.tap(find.text('Genel dil gelişimi'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Devam et'));
      await tester.pumpAndSettle();

      expect(
        find.text('Günde ne kadar zaman ayırabilirsin?'),
        findsOneWidget,
      );

      await tester.tap(find.text('15-20 dakika'));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.check_circle), findsOneWidget);
    });

    testWidgets('altı CEFR seviyesi gösterilir', (tester) async {
  await openOnboarding(tester);
  await goToLevelSelection(tester);

  final levels = [
    'A1 - Başlangıç',
    'A2 - Temel',
    'B1 - Orta',
    'B2 - Orta üstü',
    'C1 - İleri',
    'C2 - Yetkin',
  ];

  for (final level in levels) {
    await tester.scrollUntilVisible(
      find.text(level),
      200,
      scrollable: find.byType(Scrollable).last,
    );

    expect(find.text(level), findsOneWidget);
  }
});

    testWidgets('kullanıcı İngilizce seviyesini seçebilir', (tester) async {
      await openOnboarding(tester);
      await goToLevelSelection(tester);

      await tester.ensureVisible(find.text('B1 - Orta'));
      await tester.tap(find.text('B1 - Orta'));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.check_circle), findsOneWidget);
    });

    testWidgets('seviyesini bilmeyen kullanıcı assessment ekranına gider',
    (tester) async {
  await openOnboarding(tester);
  await goToLevelSelection(tester);

  await tester.scrollUntilVisible(
    find.text('Seviyemi bilmiyorum'),
    200,
    scrollable: find.byType(Scrollable).last,
  );

  await tester.tap(find.text('Seviyemi bilmiyorum'));
  await tester.pumpAndSettle();

  expect(find.text('Assessment ekranı'), findsOneWidget);
});
    testWidgets('seviye seçmeden onboarding tamamlanabilir',
        (tester) async {
      await openOnboarding(tester);
      await goToLevelSelection(tester);

      await tester.tap(find.text('Onboarding’i tamamla'));
      await tester.pumpAndSettle();

      expect(find.text('Ana Sayfa'), findsOneWidget);
    });
  });
}
