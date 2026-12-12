import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_provider.dart';
import 'grammar_coach.dart';

class GrammarRepository {
  const GrammarRepository(this._apiClient);

  final ApiClient _apiClient;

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
