import 'package:material_ui/material_ui.dart';

enum Skill {
  grammar('Grammar', 'Dil bilgisi', Icons.account_tree_outlined),
  vocabulary('Vocabulary', 'Kelime bilgisi', Icons.auto_stories_outlined),
  reading('Reading', 'Okuma', Icons.menu_book_outlined),
  listening('Listening', 'Dinleme', Icons.headphones_outlined),
  writing('Writing', 'Yazma', Icons.edit_note_outlined),
  speaking('Speaking', 'Konuşma', Icons.record_voice_over_outlined);

  const Skill(this.label, this.localizedLabel, this.icon);

  final String label;
  final String localizedLabel;
  final IconData icon;
}

enum CefrLevel {
  a1('A1', Color(0xFFDDEFF1), Color(0xFF0E2A33)),
  a2('A2', Color(0xFFBFE0E4), Color(0xFF0E2A33)),
  b1('B1', Color(0xFF8FC8D0), Color(0xFF0E2A33)),
  b2('B2', Color(0xFF4FA5B1), Color(0xFF0A1A20)),
  c1('C1', Color(0xFF1F7886), Color(0xFFFFFFFF)),
  c2('C2', Color(0xFF0E2A33), Color(0xFFE8F1F2));

  const CefrLevel(this.label, this.color, this.onColor);

  final String label;
  final Color color;
  final Color onColor;
}

class SkillLevelProfile {
  const SkillLevelProfile({
    required this.grammar,
    required this.vocabulary,
    required this.reading,
    required this.listening,
    required this.writing,
    required this.speaking,
  });

  final CefrLevel grammar;
  final CefrLevel vocabulary;
  final CefrLevel reading;
  final CefrLevel listening;
  final CefrLevel writing;
  final CefrLevel speaking;

  CefrLevel levelFor(Skill skill) => switch (skill) {
    Skill.grammar => grammar,
    Skill.vocabulary => vocabulary,
    Skill.reading => reading,
    Skill.listening => listening,
    Skill.writing => writing,
    Skill.speaking => speaking,
  };
}
