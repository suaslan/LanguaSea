import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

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
}
