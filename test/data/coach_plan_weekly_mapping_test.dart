// Grammar Coach, günlük plan ve haftalık özet repository'lerinin backend cevaplarını
// modellere doğru çevirdiğini test eder. Gerçek sunucuya bağlanmaz.
// Cevap biçimleri docs/API_REHBERI.md bölüm 7–9 ile aynıdır.

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:frontend/features/grammar/data/grammar_coach.dart';
import 'package:frontend/features/grammar/data/grammar_repository.dart';
import 'package:frontend/features/plan/data/daily_plan.dart';
import 'package:frontend/features/plan/data/daily_plan_repository.dart';
import 'package:frontend/features/progress/data/weekly_progress_repository.dart';

class FakeApiClient extends ApiClient {
  FakeApiClient(this.responses);

  // 'GET /adres' → cevap
  final Map<String, Object?> responses;
  final List<(String, Map<String, dynamic>?)> calls = [];

  Object? _answer(String method, String path, Map<String, dynamic>? body) {
    calls.add(('$method $path', body));
    final key = '$method $path';
    if (!responses.containsKey(key)) throw ApiException(404, 'yok: $key');
    return responses[key];
  }

  @override
  Future<dynamic> get(String path) async => _answer('GET', path, null);

  @override
  Future<dynamic> post(String path, {Map<String, dynamic>? body}) async =>
      _answer('POST', path, body);
}

const _coach = {
  'topic': 'past simple',
  'reason': 'weak_topic',
  'message': null,
  'weak_topics': ['past simple', 'present perfect'],
  'topics': ['verb be', 'present simple', 'past simple'],
  'explanation': {
    'topic': 'past simple',
    'title': 'Geçmiş zaman (past simple)',
    'rule': 'Bitmiş eylemler için fiilin ikinci hali kullanılır.',
    'examples': ['I visited my grandmother yesterday.'],
    'common_mistake': 'I go yesterday → I went yesterday',
    'source': 'LanguaSea ekibi',
  },
  'mastery': {'mastery': 0.4, 'observations': 6, 'enough_data': true},
  'questions': [
    {
      'id': 201,
      'level': 'A2',
      'topic': 'past simple',
      'prompt': 'I ___ my grandmother yesterday.',
      'options': ['visit', 'visited', 'visiting', 'have visit'],
    },
  ],
  'suggested_task': {
    'id': 5,
    'level': 'B1',
    'title': 'Geçen hafta sonu',
    'min_words': 80,
    'max_words': 150,
  },
};

void main() {
  group('GrammarRepository', () {
    test('koç cevabını modele çevirir', () async {
      final api = FakeApiClient({'GET /grammar/coach': _coach});
      final coach = await GrammarRepository(api).getCoach();

      expect(coach.topic, 'past simple');
      expect(coach.hasEnoughData, isTrue);
      expect(coach.explanation!.examples, hasLength(1));
      expect(coach.mastery!.mastery, 0.4);
      expect(coach.mastery!.enoughData, isTrue);
      expect(coach.questions.single.options[1], 'visited');
      expect(coach.suggestedTask!.minWords, 80);
    });

    test('veri azsa konu null ve konu listesi gelir', () async {
      final api = FakeApiClient({
        'GET /grammar/coach': {
          'topic': null,
          'reason': 'not_enough_data',
          'message': 'Henüz zayıf bir konu belirlenecek kadar veri yok.',
          'weak_topics': <String>[],
          'topics': ['verb be', 'past simple'],
        },
      });
      final coach = await GrammarRepository(api).getCoach();

      expect(coach.topic, isNull);
      expect(coach.hasEnoughData, isFalse);
      expect(coach.topics, hasLength(2));
      expect(coach.explanation, isNull);
      expect(coach.questions, isEmpty);
      expect(coach.suggestedTask, isNull);
    });

    test('seçilen konu adresi kodlanarak gönderilir', () async {
      final api = FakeApiClient({
        'GET /grammar/coach?topic=past+simple': {..._coach, 'reason': 'chosen'},
      });
      final coach = await GrammarRepository(api).getCoach(topic: 'past simple');

      expect(coach.reason, 'chosen');
    });

    test('alıştırma cevapları gönderilir, "Bilmiyorum" null olur', () async {
      final api = FakeApiClient({
        'POST /grammar/practice': {
          'correct_count': 1,
          'total_count': 2,
          'results': [
            {
              'question_id': 201,
              'is_correct': true,
              'correct_option': 1,
              'explanation': 'yesterday → past simple',
            },
            {
              'question_id': 202,
              'is_correct': false,
              'correct_option': 0,
              'explanation': null,
            },
          ],
          'mastery': [
            {
              'topic': 'past simple',
              'mastery': 0.45,
              'observations': 8,
              'enough_data': true,
            },
          ],
        },
      });
      final result = await GrammarRepository(api).submitPractice(const [
        PracticeAnswer(
          questionId: 201,
          selectedOption: 1,
          responseTimeMs: 3000,
        ),
        PracticeAnswer(questionId: 202, selectedOption: null),
      ]);

      final sent = api.calls.single.$2!['answers'] as List;
      expect(sent[0], {
        'question_id': 201,
        'selected_option': 1,
        'response_time_ms': 3000,
      });
      expect(sent[1]['selected_option'], isNull);
      expect(result.correctCount, 1);
      expect(result.results[1].isCorrect, isFalse);
      expect(result.results[1].correctOption, 0);
      expect(result.mastery.single.topic, 'past simple');
    });
  });

  group('DailyPlanRepository', () {
    test('planı ve görev ilerlemesini modele çevirir', () async {
      final api = FakeApiClient({
        'GET /plan/today': {
          'daily_minutes': 30,
          'planned_minutes': 30,
          'completed_count': 1,
          'tasks': [
            {
              'type': 'vocabulary',
              'minutes': 8,
              'title': 'Kelime tekrarı',
              'done': true,
              'done_count': 8,
              'target': 8,
            },
            {
              'type': 'grammar',
              'minutes': 8,
              'topic': 'past simple',
              'title': 'Grammar alıştırması',
              'done': false,
              'done_count': 1,
              'target': 3,
            },
            {
              'type': 'writing',
              'minutes': 14,
              'title': 'Yazma pratiği',
              'done': false,
              'done_count': 0,
              'target': 1,
            },
          ],
        },
      });
      final plan = await DailyPlanRepository(api).getTodayPlan();

      expect(plan.dailyMinutes, 30);
      expect(plan.allDone, isFalse);
      expect(plan.tasks.map((task) => task.type), [
        PlanTaskType.vocabulary,
        PlanTaskType.grammar,
        PlanTaskType.writing,
      ]);
      expect(plan.tasks[0].progress, 1.0);
      expect(plan.tasks[1].topic, 'past simple');
      expect(plan.tasks[1].progress, closeTo(1 / 3, 0.001));
      expect(plan.tasks[2].topic, isNull);
    });
  });

  group('WeeklyProgressRepository', () {
    test('haftalık hedef, seri ve rozetleri modele çevirir', () async {
      final api = FakeApiClient({
        'GET /progress/weekly': {
          'today': '2026-12-09',
          'week_start': '2026-12-07',
          'weekly_goal_days': 5,
          'active_days_this_week': 2,
          'active_dates_this_week': ['2026-12-07', '2026-12-09'],
          'goal_met': false,
          'this_week': {
            'writings': 2,
            'vocabulary_reviews': 10,
            'practice_answers': 6,
          },
          'streak': {'current': 1, 'longest': 5},
          'badges': [
            {
              'id': 'first_writing',
              'title': 'İlk yazı',
              'description': 'İlk yazını değerlendirt',
              'earned': true,
              'progress': 1,
              'threshold': 1,
            },
            {
              'id': 'writer_10',
              'title': 'Kalem ustası',
              'description': '10 yazı değerlendirt',
              'earned': false,
              'progress': 2,
              'threshold': 10,
            },
          ],
        },
      });
      final weekly = await WeeklyProgressRepository(api).getWeeklyProgress();

      expect(weekly.weekStart, DateTime(2026, 12, 7));
      expect(weekly.activeDaysThisWeek, 2);
      // Pazartesi ve Çarşamba çalışıldı.
      expect(weekly.weekDots, [true, false, true, false, false, false, false]);
      expect(weekly.writingsThisWeek, 2);
      expect(weekly.currentStreak, 1);
      expect(weekly.longestStreak, 5);
      expect(weekly.badges.first.earned, isTrue);
      expect(weekly.badges.last.progress, 2);
      expect(weekly.badges.last.threshold, 10);
    });
  });
}
