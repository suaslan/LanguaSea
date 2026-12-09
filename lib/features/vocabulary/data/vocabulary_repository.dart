import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_provider.dart';
import 'vocabulary_word.dart';

// Backend adresleri (docs/API_REHBERI.md, bölüm 6):
//   GET    /vocabulary/items?level=   → kelime havuzu
//   GET    /vocabulary/me             → kişisel liste ve durum sayıları
//   GET    /vocabulary/review         → bugünkü kartlar (zamanı gelenler + yeni kelimeler)
//   POST   /vocabulary/reviews        → kart cevabı (easy / hard / forgot)
//   POST   /vocabulary/{id}/add       → listeye ekle
//   DELETE /vocabulary/{id}           → listeden çıkar
//   GET    /vocabulary/history        → son tekrarlar
class VocabularyRepository {
  const VocabularyRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<List<VocabularyWord>> getPool({String? level}) async {
    final response = await _apiClient.get(
      '/vocabulary/items${level == null ? '' : '?level=$level'}',
    ) as Map;
    return _words(response['items'], statusKey: 'my_status');
  }

  Future<List<VocabularyWord>> getMine({String? level, String? status}) async {
    final words = await _myWords();
    return _words(
      words.where(
        (word) =>
            (level == null || word['level'] == level) &&
            (status == null || word['status'] == status),
      ),
    );
  }

  Future<VocabularyStats> getStats() async {
    final words = await _myWords();
    int count(String status) =>
        words.where((word) => word['status'] == status).length;
    final now = DateTime.now();
    return VocabularyStats(
      total: words.length,
      newWords: count('new'),
      learning: count('learning'),
      strengthened: count('strengthened'),
      reviewNeeded: count('review_needed'),
      due: words.where((word) {
        final next = DateTime.tryParse('${word['next_review_at']}');
        return next != null && !next.isAfter(now);
      }).length,
    );
  }

  Future<VocabularyStudySession> getStudySession() async {
    final response = await _apiClient.get('/vocabulary/review') as Map;
    return VocabularyStudySession(
      cards: [..._words(response['due']), ..._words(response['new'])],
    );
  }

  Future<List<VocabularyReview>> getReviewHistory({int limit = 50}) async {
    final response =
        await _apiClient.get('/vocabulary/history?limit=$limit') as Map;
    return (response['reviews'] as List<dynamic>? ?? const [])
        .map(
          (item) =>
              VocabularyReview.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();
  }

  Future<void> save(int wordId) async {
    await _apiClient.post('/vocabulary/$wordId/add');
  }

  Future<void> remove(int wordId) async {
    await _apiClient.delete('/vocabulary/$wordId');
  }

  Future<void> review(int wordId, String rating) async {
    // rating: 'easy' (Kolay), 'hard' (Zorlandım), 'forgot' (Hatırlamadım)
    await _apiClient.post(
      '/vocabulary/reviews',
      body: {'item_id': wordId, 'result': rating},
    );
  }

  Future<List<Map<String, dynamic>>> _myWords() async {
    final response = await _apiClient.get('/vocabulary/me') as Map;
    return (response['words'] as List<dynamic>? ?? const [])
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  // Backend kelimesini ekranların kullandığı VocabularyWord modeline çevirir.
  static List<VocabularyWord> _words(
    Object? items, {
    String statusKey = 'status',
  }) {
    final list = items is Iterable ? items : const [];
    return list
        .map((item) => Map<String, dynamic>.from(item as Map))
        .map(
          (item) => VocabularyWord.fromJson({
            'id': item['id'],
            'word': item['word'],
            'cefr_level': item['level'],
            'meaning': item['meaning_tr'],
            'phonetic': item['pronunciation'],
            'part_of_speech': item['part_of_speech'],
            'example_sentence': item['example'],
            'example_translation': null,
            'saved_status': item[statusKey],
          }),
        )
        .toList();
  }
}

final vocabularyRepositoryProvider = Provider<VocabularyRepository>((ref) {
  return VocabularyRepository(ref.watch(apiClientProvider));
});
