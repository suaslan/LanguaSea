import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:frontend/features/progress/data/progress_report.dart';
import 'package:frontend/features/progress/presentation/progress_activity_sections.dart';

void main() {
  testWidgets('empty activity reports that there is not enough real data', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ProgressActivitySections(
              report: ProgressReport(
                writing: {
                  'total_submissions': 0,
                  'submissions_last_7_days': 0,
                  'evaluations_last_30_days': 0,
                  'corrections_last_30_days': 0,
                },
                chart: [],
                recentWritings: [],
                vocabulary: {'total': 0},
                topicMasteries: [],
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.text('Henüz yeterli veri yok.'), findsAtLeastNWidgets(3));
  });

  testWidgets('real progress metrics and recent writing navigation render', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: '/progress',
      routes: [
        GoRoute(
          path: '/progress',
          builder: (context, state) => Scaffold(
            body: SingleChildScrollView(
              child: ProgressActivitySections(
                report: ProgressReport(
                  writing: {
                    'total_submissions': 3,
                    'submissions_last_7_days': 2,
                    'evaluations_last_30_days': 1,
                    'corrections_last_30_days': 4,
                    'grammar_average': 80,
                    'vocabulary_average': 75,
                    'spelling_punctuation_average': null,
                    'sentence_structure_average': null,
                    'coherence_average': 85,
                    'task_completion_average': 90,
                  },
                  chart: [
                    {
                      'day': '2026-12-08',
                      'grammar_average': 80,
                      'vocabulary_average': 75,
                      'coherence_average': 85,
                      'task_completion_average': 90,
                    },
                  ],
                  recentWritings: [
                    {
                      'id': 'new:4',
                      'task_id': 9,
                      'title': 'A real saved writing',
                      'level': 'B1',
                      'status': 'evaluated',
                      'word_count': 32,
                      'updated_at': '2026-12-08T09:00:00Z',
                    },
                  ],
                  vocabulary: {
                    'total': 5,
                    'new': 0,
                    'learning': 2,
                    'strengthened': 2,
                    'review_needed': 1,
                    'recall_rate_last_7_days': 75,
                  },
                  topicMasteries: [
                    {
                      'skill': 'grammar',
                      'topic': 'Past simple',
                      'mastery': 0.6,
                      'observations': 3,
                      'enough_data': true,
                    },
                  ],
                ),
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/writing/submissions/:id',
          builder: (context, state) =>
              Text('submission ${state.pathParameters['id']}'),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    expect(find.text('80 / 100'), findsOneWidget);
    expect(find.text('Son 7 gün hatırlama oranı: 75%'), findsOneWidget);
    expect(find.text('Past simple'), findsOneWidget);
    expect(find.text('%60'), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        'Son 7 gün gerçek Writing puan ortalamalarının grafiği',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('A real saved writing'));
    await tester.pumpAndSettle();
    expect(find.text('submission new:4'), findsOneWidget);
  });
}
