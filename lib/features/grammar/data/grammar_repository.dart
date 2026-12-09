import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_provider.dart';
import 'grammar_coach.dart';

// Backend: GET /grammar/coach ve POST /grammar/practice (docs/API_REHBERI.md, bölüm 7).
class GrammarRepository {
  const GrammarRepository(this._apiClient);

  final ApiClient _apiClient;

  /// [topic] verilmezse backend en zayıf konuyu seçer.
  /// Konu adlarında boşluk olduğu için adres kodlanır (ör. "past simple").
  Future<GrammarCoach> getCoach({String? topic}) async {
    final path = topic == null
        ? '/grammar/coach'
        : '/grammar/coach?topic=${Uri.encodeQueryComponent(topic)}';
    final response = Map<String, dynamic>.from(
      await _apiClient.get(path) as Map,
    );
    return GrammarCoach.fromJson(response);
  }

  Future<PracticeResult> submitPractice(List<PracticeAnswer> answers) async {
    final response = Map<String, dynamic>.from(
      await _apiClient.post(
        '/grammar/practice',
        body: {'answers': answers.map((answer) => answer.toJson()).toList()},
      ) as Map,
    );
    return PracticeResult.fromJson(response);
  }
}

final grammarRepositoryProvider = Provider<GrammarRepository>((ref) {
  return GrammarRepository(ref.watch(apiClientProvider));
});
