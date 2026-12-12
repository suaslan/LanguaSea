import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/features/skills/domain/skill_level.dart';

void main() {
  group('CefrLevel', () {
    test('maps every CEFR level to the established palette', () {
      expect(CefrLevel.a1.color.toARGB32(), 0xFFDDEFF1);
      expect(CefrLevel.a2.color.toARGB32(), 0xFFBFE0E4);
      expect(CefrLevel.b1.color.toARGB32(), 0xFF8FC8D0);
      expect(CefrLevel.b2.color.toARGB32(), 0xFF4FA5B1);
      expect(CefrLevel.c1.color.toARGB32(), 0xFF1F7886);
      expect(CefrLevel.c2.color.toARGB32(), 0xFF0E2A33);
    });
  });

  test('resolves each skill from its own independent CEFR result', () {
    const profile = SkillLevelProfile(
      grammar: CefrLevel.b1,
      vocabulary: CefrLevel.b2,
      reading: CefrLevel.c1,
      listening: CefrLevel.a2,
      writing: CefrLevel.a1,
      speaking: CefrLevel.c2,
    );

    expect(profile.levelFor(Skill.grammar), CefrLevel.b1);
    expect(profile.levelFor(Skill.vocabulary), CefrLevel.b2);
    expect(profile.levelFor(Skill.reading), CefrLevel.c1);
    expect(profile.levelFor(Skill.listening), CefrLevel.a2);
    expect(profile.levelFor(Skill.writing), CefrLevel.a1);
    expect(profile.levelFor(Skill.speaking), CefrLevel.c2);
  });

  group('Skill', () {
    test('keeps all six learning skills independently addressable', () {
      expect(Skill.values.map((skill) => skill.name).toSet(), {
        'grammar',
        'vocabulary',
        'reading',
        'listening',
        'writing',
        'speaking',
      });
    });
  });
}
