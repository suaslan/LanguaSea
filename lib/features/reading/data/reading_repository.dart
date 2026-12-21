import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_provider.dart';
import '../../grammar/data/grammar_coach.dart';

class ReadingPractice {
  const ReadingPractice({
    required this.title,
    required this.body,
    required this.questions,
    required this.message,
  });

  final String? title;
  final String? body;
  final List<PracticeQuestion> questions;
  final String? message;

  factory ReadingPractice.fromJson(Map<String, dynamic> json) {
    final passage = json['passage'] as Map?;
    return ReadingPractice(
      title: passage?['title'] as String?,
      body: passage?['body'] as String?,
      questions: (json['questions'] as List<dynamic>? ?? const [])
          .map(
            (item) => PracticeQuestion.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(),
      message: json['message'] as String?,
    );
  }
}

class ReadingRepository {
  const ReadingRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<ReadingPractice> getPractice() async => ReadingPractice.fromJson(
    Map<String, dynamic>.from(await _apiClient.get('/reading/practice') as Map),
  );

  Future<(PracticeResult, String?)> submit(List<PracticeAnswer> answers) async {
    final response = Map<String, dynamic>.from(
      await _apiClient.post(
        '/reading/practice',
        body: {'answers': answers.map((a) => a.toJson()).toList()},
      ) as Map,
    );
    final change = response['level_change'] as Map?;
    return (PracticeResult.fromJson(response), change?['to'] as String?);
  }
}

final readingRepositoryProvider = Provider<ReadingRepository>(
  (ref) => ReadingRepository(ref.watch(apiClientProvider)),
);

final readingPracticeProvider = FutureProvider.autoDispose<ReadingPractice>(
  (ref) => ref.watch(readingRepositoryProvider).getPractice(),
);
