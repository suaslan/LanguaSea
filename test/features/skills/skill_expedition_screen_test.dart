
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:frontend/features/skills/domain/skill_level.dart';
import 'package:frontend/features/skills/presentation/skill_expedition_screen.dart';

void main() {
  group('SkillExpeditionScreen', () {
    testWidgets(
      'Grammar becerisini ve kendi CEFR seviyesini gösterir',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: SkillExpeditionScreen(
              skill: Skill.grammar,
              level: CefrLevel.b1,
            ),
          ),
        );

        expect(
          find.text('Grammar · B1'),
          findsOneWidget,
        );

        expect(
          find.text('Grammar'),
          findsOneWidget,
        );

        expect(
          find.text('Dalış rotası'),
          findsOneWidget,
        );

        expect(
          find.text('Dil bilgisi becerinde B1 seviyesindesin. '
              'Keşfine kaldığın yerden devam et.'),
          findsOneWidget,
        );

        expect(
          find.text('Keşfe devam et'),
          findsOneWidget,
        );

        expect(
          find.byType(FilledButton),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Vocabulary becerisini A2 seviyesiyle gösterebilir',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: SkillExpeditionScreen(
              skill: Skill.vocabulary,
              level: CefrLevel.a2,
            ),
          ),
        );

        expect(
          find.text('Vocabulary · A2'),
          findsOneWidget,
        );

        expect(
          find.text('Vocabulary'),
          findsOneWidget,
        );

        expect(
          find.text('Kelime bilgisi becerinde A2 seviyesindesin. '
              'Keşfine kaldığın yerden devam et.'),
          findsOneWidget,
        );

        expect(
          find.text('Keşfe devam et'),
          findsOneWidget,
        );
      },
    );
  });
}
