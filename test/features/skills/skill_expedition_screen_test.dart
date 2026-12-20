import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:frontend/features/skills/domain/skill_level.dart';
import 'package:frontend/features/skills/presentation/skill_expedition_screen.dart';

void main() {
  testWidgets('shows the assessed level without invented route progress', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: SkillExpeditionScreen(skill: Skill.grammar, level: 'B1'),
      ),
    );

    expect(find.text('Grammar'), findsOneWidget);
    expect(find.text('Mevcut seviye: B1'), findsOneWidget);
    expect(
      find.textContaining('Bu beceri için henüz kayıtlı konu'),
      findsOneWidget,
    );
    expect(find.text('318'), findsNothing);
    expect(find.textContaining('% tamamlandı'), findsNothing);
    expect(find.byType(FilledButton), findsNothing);
  });

  testWidgets('does not guess a level and exposes the available Writing flow', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: SkillExpeditionScreen(skill: Skill.writing)),
    );

    expect(find.text('Writing'), findsOneWidget);
    expect(find.text('Henüz değerlendirilmedi'), findsOneWidget);
    expect(find.text('Mevcut seviye: A1'), findsNothing);
    expect(find.text('Writing görevlerini aç'), findsOneWidget);
  });

  Future<String?> openedTopicPage(
    WidgetTester tester,
    Skill skill,
    String topic, {
    String? tapOn,
  }) async {
    String? opened;
    Widget page(BuildContext context, GoRouterState state) {
      opened = '${state.uri.path}|${state.uri.queryParameters['topic']}';
      return const Scaffold();
    }

    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => SkillExpeditionScreen(
            skill: skill,
            topicMasteries: [
              {'skill': skill.name, 'topic': topic, 'observations': 1},
            ],
          ),
        ),
        GoRoute(path: '/grammar-coach', builder: page),
        GoRoute(path: '/vocabulary', builder: page),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.tap(find.text(tapOn ?? topic));
    await tester.pumpAndSettle();
    return opened;
  }

  testWidgets('grammar topic opens Grammar Coach with that topic', (
    tester,
  ) async {
    expect(
      await openedTopicPage(tester, Skill.grammar, 'past simple'),
      '/grammar-coach|past simple',
    );
  });

  testWidgets('vocabulary topic opens the vocabulary page', (tester) async {
    expect(
      await openedTopicPage(tester, Skill.vocabulary, 'travel'),
      '/vocabulary|null',
    );
  });

  testWidgets('vocabulary button opens the vocabulary page', (tester) async {
    expect(
      await openedTopicPage(
        tester,
        Skill.vocabulary,
        'travel',
        tapOn: 'Kelime çalışmasını aç',
      ),
      '/vocabulary|null',
    );
  });

  testWidgets('reading topic is not tappable until its screen exists', (
    tester,
  ) async {
    expect(await openedTopicPage(tester, Skill.reading, 'detail'), isNull);
    expect(find.byIcon(Icons.chevron_right_rounded), findsNothing);
  });
}
