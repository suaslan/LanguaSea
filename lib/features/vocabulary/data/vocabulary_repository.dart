import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_provider.dart';
import 'vocabulary_word.dart';

class VocabularyRepository {
  const VocabularyRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<List<VocabularyWord>> getPool({String? level}) async {
    final response = await _apiClient.get(
      '/vocabulary/words${level == null ? '' : '?level=$level'}',
    ) as List<dynamic>;
    return response
        .map(
          (item) =>
              VocabularyWord.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();
  }

  Future<List<VocabularyWord>> getMine({String? level, String? status}) async {
    final query = <String, String>{};
    if (level != null) query['level'] = level;
    if (status != null) query['status'] = status;
    final suffix = query.isEmpty
        ? ''
        : '?${query.entries.map((entry) => '${entry.key}=${entry.value}').join('&')}';
    final response =
        await _apiClient.get('/vocabulary/mine$suffix') as List<dynamic>;
    return response
        .map(
          (item) =>
              VocabularyWord.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();
  }

  Future<VocabularyStats> getStats() async {
    final response = await _apiClient.get('/vocabulary/stats');
    return VocabularyStats.fromJson(Map<String, dynamic>.from(response as Map));
  }

  Future<VocabularyStudySession> getStudySession() async {
    final response = await _apiClient.get('/vocabulary/study-session');
    return VocabularyStudySession.fromJson(
      Map<String, dynamic>.from(response as Map),
    );
  }

  Future<List<VocabularyReview>> getReviewHistory({int limit = 50}) async {
    final response = await _apiClient.get(
      '/vocabulary/reviews?limit=$limit',
    ) as List<dynamic>;
    return response
        .map(
          (item) =>
              VocabularyReview.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();
  }

  Future<void> save(int wordId) async {
    await _apiClient.post('/vocabulary/words/$wordId');
  }

  Future<void> remove(int wordId) async {
    await _apiClient.delete('/vocabulary/words/$wordId');
  }

  Future<void> review(int wordId, String rating) async {
    await _apiClient.post(
      '/vocabulary/words/$wordId/review',
      body: {'rating': rating},
    );
  }
}

final vocabularyRepositoryProvider = Provider<VocabularyRepository>((ref) {
  return VocabularyRepository(ref.watch(apiClientProvider));
});
