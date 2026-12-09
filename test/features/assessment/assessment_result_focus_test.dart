// Seviye testi sonucunda "öncelikli gelişim alanları" gösterilir (README 4.5).
// Backend sonuç cevabındaki "focus" alanı: en düşük seviyedeki beceriler + zayıf konular.

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/features/assessment/presentation/assessment_result_screen.dart';
import 'package:material_ui/material_ui.dart';

Widget _screen(Map<String, dynamic> result) =>
    MaterialApp(home: AssessmentResultScreen(result: result));

const _results = [
  {
    'skill': 'grammar',
    'estimated_level': 'B1',
    'correct_count': 5,
    'total_count': 9,
  },
  {
    'skill': 'reading',
    'estimated_level': 'A2',
    'correct_count': 3,
    'total_count': 9,
  },
];

void main() {
  testWidgets('öncelikli beceri ve zayıf konular gösterilir', (tester) async {
    await tester.pumpWidget(
      _screen({
        'results': _results,
        'focus': {
          'skills': ['reading'],
          'weak_topics': ['past simple', 'verb be'],
        },
      }),
    );

    expect(find.text('Öncelikli gelişim alanların'), findsOneWidget);
    expect(find.text('Beceri: READING'), findsOneWidget);
    expect(find.text('Konu: past simple, verb be'), findsOneWidget);
  });

  testWidgets('focus boşsa ya da yoksa kutu gösterilmez', (tester) async {
    await tester.pumpWidget(
      _screen({
        'results': _results,
        'focus': {'skills': <String>[], 'weak_topics': <String>[]},
      }),
    );
    expect(find.text('Öncelikli gelişim alanların'), findsNothing);

    await tester.pumpWidget(_screen({'results': _results}));
    expect(find.text('Öncelikli gelişim alanların'), findsNothing);
  });
}
