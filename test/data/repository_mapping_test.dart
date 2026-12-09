// Repository'lerin backend cevaplarını ekran modellerine doğru çevirdiğini test eder.
// Gerçek sunucuya bağlanmaz: ApiClient yerine, istenen adrese hazır cevap veren sahte kullanılır.
// Cevap biçimleri docs/API_REHBERI.md ile aynıdır.

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:frontend/features/onboarding/data/profile_repository.dart';
import 'package:frontend/features/progress/data/progress_repository.dart';
import 'package:frontend/features/vocabulary/data/vocabulary_repository.dart';
import 'package:frontend/features/writing/data/writing_repository.dart';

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

  @override
  Future<dynamic> put(
    String path, {
    required Map<String, dynamic> body,
  }) async => _answer('PUT', path, body);

  @override
  Future<dynamic> delete(String path) async => _answer('DELETE', path, null);
}

const _note = {
  'topic': 'present simple',
  'title': 'Geniş zaman',
  'rule': 'Çoğul özneyle fiile -s eklenmez.',
  'examples': ['They work.'],
  'common_mistake': 'They works.',
  'source': 'ekip',
};

Map<String, dynamic> _evaluation({Object? taskCompletion}) => {
  'submission_id': 12,
  'created_at': '2026-12-08T10:00:00Z',
  'level': 'B2',
  'word_count': 5,
  'scores': {
    'grammar': 2,
    'vocabulary': 3,
    'mechanics': 4,
    'sentence_structure': 3,
    'coherence': 4,
    'task_completion': taskCompletion,
  },
  'errors': [
    {
      'criterion': 'grammar',
      'topic': 'present simple',
      'original': 'companies lets',
      'correction': 'companies let',
      'explanation': 'Çoğul özne.',
      'alternative': null,
      'grammar_note': _note,
    },
  ],
  'summary': 'Genel yorum',
  'remaining_today': 19,
  'level_change': null,
};

void main() {
  group('Profil', () {
    test('profil + seviyeler: test tamamlandı ve AI izni okunur', () async {
      final api = FakeApiClient({
        'GET /profile/me': {
          'learning_goals': ['daily'],
          'daily_minutes': 30,
          'preferred_language': 'tr',
          'self_assessed_level': null,
          'allow_ai_writing_evaluation': true,
          'assessment_completed': true,
        },
        'GET /profile/me/levels': {
          'levels': [
            {'skill': 'grammar', 'current_level': 'B1', 'source': 'assessment'},
          ],
        },
      });
      final profile = await ProfileRepository(api).getMyProfile();
      expect(profile.onboardingCompleted, isTrue);
      expect(profile.assessmentCompleted, isTrue);
      expect(profile.aiWritingConsentAvailable, isTrue);
      expect(profile.allowAiWritingEvaluation, isTrue);
      expect(profile.skillLevels.single.currentLevel, 'B1');
    });

    test('backend test tamamlandı demezse test ekranı açılır', () async {
      final api = FakeApiClient({
        'GET /profile/me': {
          'learning_goals': ['daily'],
          'daily_minutes': 15,
        },
        'GET /profile/me/levels': {'levels': []},
      });
      final profile = await ProfileRepository(api).getMyProfile();
      expect(profile.needsAssessment, isTrue);
    });

    test('AI izni doğru adrese gönderilir', () async {
      final api = FakeApiClient({'PUT /profile/me/ai-writing-consent': {}});
      await ProfileRepository(api).setAiWritingConsent(false);
      expect(api.calls.single.$2, {'allow_ai_writing_evaluation': false});
    });

    test('"Verilerimi sil" onay parametresiyle doğru adrese gider', () async {
      final api = FakeApiClient({'DELETE /profile/me/data?confirm=true': null});
      await ProfileRepository(api).deleteMyData();
      expect(api.calls.single.$1, 'DELETE /profile/me/data?confirm=true');
    });
  });

  group('Yazma', () {
    test('görevler backend alan adlarından çevrilir', () async {
      final api = FakeApiClient({
        'GET /writing/tasks?level=B2': {
          'level': 'B2',
          'tasks': [
            {
              'id': 7,
              'level': 'B2',
              'title': 'Uzaktan çalışma',
              'instructions': 'Discuss...',
              'min_words': 120,
              'max_words': 220,
            },
          ],
        },
      });
      final task = (await WritingRepository(api).getTasks(level: 'B2')).single;
      expect(task.minimumWords, 120);
      expect(task.maximumWords, 220);
    });

    test('taslak telefonda kalır, değerlendirme backend\'e gider', () async {
      final api = FakeApiClient({
        'POST /writing/submissions': _evaluation(taskCompletion: 4),
      });
      final repository = WritingRepository(api);
      final draft = await repository.saveSubmission(
        taskId: 7,
        content: 'Many companies lets workers.',
        isDraft: true,
      );
      expect(draft.isDraft, isTrue);
      expect(api.calls, isEmpty); // taslak backend'e gitmez

      final result = await repository.evaluateSubmission(draft.id);
      expect(api.calls.single.$2, {
        'task_id': 7,
        'body': 'Many companies lets workers.',
      });
      final feedback = result.feedback!;
      expect(result.id, '12');
      expect(feedback.grammarScore, 40); // 2 / 5 → 40 / 100
      expect(feedback.taskCompletionScore, 80);
      expect(feedback.corrections.single.correctedText, 'companies let');
      expect(
        feedback.corrections.single.grammarExplanation!['title'],
        'Geniş zaman',
      );
    });

    test(
      'serbest yazı task_id: null gönderir ve görev puanı gösterilmez',
      () async {
        final api = FakeApiClient({'POST /writing/submissions': _evaluation()});
        final repository = WritingRepository(api);
        final task = await repository.getFreeWritingTask('B1');
        expect(task.isFreeWrite, isTrue);
        expect((await repository.getTask(task.id)).level, 'B1');

        final saved = await repository.saveSubmission(
          taskId: task.id,
          content: 'I like the sea.',
          isDraft: false,
        );
        final result = await repository.evaluateSubmission(saved.id);
        expect(api.calls.single.$2!['task_id'], isNull);
        expect(result.feedback!.taskCompletionScore, isNull);
      },
    );

    test('önceki yazılar ve ayrıntı backend\'den gelir', () async {
      final api = FakeApiClient({
        'GET /writing/submissions': {
          'submissions': [
            {
              'id': 12,
              'task_id': null,
              'task_title': null,
              'level': 'B1',
              'word_count': 5,
              'created_at': '2026-12-08T10:00:00Z',
              'average_score': 3.2,
              'error_count': 1,
            },
          ],
        },
        'GET /writing/submissions/12': {
          ..._evaluation(),
          'task_id': null,
          'task_title': null,
          'body': 'I like the sea.',
        },
      });
      final repository = WritingRepository(api);
      final list = await repository.getSubmissions();
      expect(list.single.isEvaluated, isTrue);
      expect(list.single.task!.title, 'Serbest yazı');
      final detail = await repository.getSubmission('12');
      expect(detail.content, 'I like the sea.');
      expect(detail.feedback!.overallFeedback, 'Genel yorum');
    });
  });

  group('Kelimeler', () {
    final word = {
      'id': 31,
      'word': 'remote',
      'meaning_tr': 'uzaktan',
      'part_of_speech': 'adjective',
      'pronunciation': '/rɪˈməʊt/',
      'example': 'Remote work is common.',
      'level': 'B2',
      'context': 'business',
    };

    test('bugünkü kartlar = zamanı gelenler + yeniler', () async {
      final api = FakeApiClient({
        'GET /vocabulary/review': {
          'level': 'B2',
          'due': [
            {...word, 'status': 'learning'},
          ],
          'new': [
            {...word, 'id': 32, 'word': 'negotiate', 'status': 'new'},
          ],
        },
      });
      final cards = (await VocabularyRepository(api).getStudySession()).cards;
      expect(cards.map((card) => card.word), ['remote', 'negotiate']);
      expect(cards.first.meaning, 'uzaktan');
      expect(cards.first.phonetic, '/rɪˈməʊt/');
    });

    test(
      'kelime türü kartta Türkçe etiketle gösterilir (README 6.4)',
      () async {
        final api = FakeApiClient({
          'GET /vocabulary/review': {
            'level': 'B2',
            'due': [
              {...word, 'status': 'learning'},
            ],
            'new': [
              {
                ...word,
                'id': 32,
                'part_of_speech': 'phrase',
                'pronunciation': null,
              },
              {
                ...word,
                'id': 33,
                'part_of_speech': null,
                'pronunciation': null,
              },
            ],
          },
        });
        final cards = (await VocabularyRepository(api).getStudySession()).cards;
        expect(cards[0].partOfSpeech, 'adjective');
        expect(cards[0].typeLabel, 'sıfat (adjective)');
        expect(cards[0].pronunciationLine, '/rɪˈməʊt/  ·  sıfat (adjective)');
        expect(
          cards[1].pronunciationLine,
          'kalıp (phrase)',
        ); // telaffuz yoksa sadece tür
        expect(
          cards[2].pronunciationLine,
          isNull,
        ); // ikisi de yoksa satır gösterilmez
      },
    );

    test('cevap ve listeye ekleme/çıkarma doğru adreslere gider', () async {
      final api = FakeApiClient({
        'POST /vocabulary/reviews': {},
        'POST /vocabulary/31/add': {},
        'DELETE /vocabulary/31': null,
      });
      final repository = VocabularyRepository(api);
      await repository.review(31, 'hard');
      await repository.save(31);
      await repository.remove(31);
      expect(api.calls.first.$2, {'item_id': 31, 'result': 'hard'});
      expect(api.calls.map((call) => call.$1), [
        'POST /vocabulary/reviews',
        'POST /vocabulary/31/add',
        'DELETE /vocabulary/31',
      ]);
    });

    test('istatistikler kişisel listeden hesaplanır', () async {
      final api = FakeApiClient({
        'GET /vocabulary/me': {
          'counts': {},
          'words': [
            {
              ...word,
              'status': 'learning',
              'next_review_at': '2020-01-01T00:00:00Z',
            },
            {
              ...word,
              'id': 32,
              'status': 'strengthened',
              'next_review_at': '2999-01-01T00:00:00Z',
            },
          ],
        },
      });
      final stats = await VocabularyRepository(api).getStats();
      expect(stats.total, 2);
      expect(stats.learning, 1);
      expect(stats.strengthened, 1);
      expect(stats.due, 1);
    });
  });

  test('Gelişim: puanlar ve hatırlama oranı yüzdeye çevrilir', () {
    final json = ProgressRepository.toScreenJson({
      'topics': [
        {
          'skill': 'grammar',
          'topic': 'past simple',
          'mastery': 0.4,
          'observations': 6,
        },
      ],
      'writing': {
        'total': 3,
        'last_7_days': 2,
        'last_30_days': 3,
        'errors_last_30_days': 8,
        'average_scores_30_days': {
          'grammar': 3.5,
          'vocabulary': 4.0,
          'mechanics': 4.0,
          'sentence_structure': 3.0,
          'coherence': 4.0,
          'task_completion': null,
        },
        'daily_last_7_days': [
          for (var day = 2; day <= 8; day++)
            {
              'day': '2026-12-0$day',
              'count': day == 8 ? 1 : 0,
              'average_score': day == 8 ? 3.0 : null,
            },
        ],
        'recent': [],
      },
      'vocabulary': {'total': 4, 'learning': 2, 'recall_rate_7_days': 0.75},
    });
    final writing = json['writing'] as Map;
    expect(writing['grammar_average'], 70);
    expect(writing['task_completion_average'], isNull);
    expect(writing['corrections_last_30_days'], 8);
    expect((json['vocabulary'] as Map)['recall_rate_last_7_days'], 75);
    final chart = json['writing_chart_last_7_days'] as List;
    expect(chart.length, 7);
    expect((chart.first as Map)['grammar_average'], isNull);
    expect((chart.last as Map)['grammar_average'], 60);
  });
}
