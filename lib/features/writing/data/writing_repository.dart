import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_provider.dart';
import 'writing_submission.dart';
import 'writing_task.dart';

class WritingRepository {
  const WritingRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<List<WritingTask>> getTasks({String? level}) async {
    final response = await _apiClient.get(
      '/writing/tasks${level == null ? '' : '?level=$level'}',
    ) as List<dynamic>;
    return response
        .map(
          (item) =>
              WritingTask.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();
  }

  Future<WritingTask> getTask(int taskId) async {
    final response = await _apiClient.get('/writing/tasks/$taskId');
    return WritingTask.fromJson(Map<String, dynamic>.from(response as Map));
  }

  Future<WritingTask> getFreeWritingTask(String level) async {
    final response = await _apiClient.get('/writing/tasks/free?level=$level');
    return WritingTask.fromJson(Map<String, dynamic>.from(response as Map));
  }

  Future<List<WritingSubmission>> getSubmissions() async {
    final response =
        await _apiClient.get('/writing/submissions') as List<dynamic>;
    return response
        .map(
          (item) => WritingSubmission.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .toList();
  }

  Future<WritingSubmission> getSubmission(String submissionId) async {
    final response = await _apiClient.get('/writing/submissions/$submissionId');
    return WritingSubmission.fromJson(
      Map<String, dynamic>.from(response as Map),
    );
  }

  Future<WritingSubmission> saveSubmission({
    required int taskId,
    required String content,
    required bool isDraft,
    String? submissionId,
  }) async {
    final response = submissionId == null
        ? await _apiClient.post(
            '/writing/submissions',
            body: {'task_id': taskId, 'content': content, 'is_draft': isDraft},
          )
        : await _apiClient.put(
            '/writing/submissions/$submissionId',
            body: {'content': content, 'is_draft': isDraft},
          );
    return WritingSubmission.fromJson(
      Map<String, dynamic>.from(response as Map),
    );
  }

  Future<WritingSubmission> evaluateSubmission(String submissionId) async {
    final response = await _apiClient.post(
      '/writing/submissions/$submissionId/evaluate',
    );
    return WritingSubmission.fromJson(
      Map<String, dynamic>.from(response as Map),
    );
  }
}

final writingRepositoryProvider = Provider<WritingRepository>((ref) {
  return WritingRepository(ref.watch(apiClientProvider));
});
