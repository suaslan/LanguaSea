import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_provider.dart';
import 'writing_submission.dart';
import 'writing_task.dart';

// Taslaklar backend'e gönderilmez, uygulama açıkken telefonun hafızasında tutulur
// (backend yazıyı gönderildiği anda değerlendirir). Uygulama kapanınca taslaklar silinir.
// Backend puanları 1–5 arasıdır; ekranlar 0–100 gösterdiği için 20 ile çarpılır.
class WritingRepository {
  WritingRepository(this._apiClient);

  final ApiClient _apiClient;

  final Map<String, _LocalDraft> _drafts = {};
  int _nextDraftNumber = 1;

  static const levels = ['A1', 'A2', 'B1', 'B2', 'C1', 'C2'];
  static const _freeWritingMaxWords = 400;

  static bool isFreeWritingId(int taskId) => taskId < 0;

  Future<List<WritingTask>> getTasks({String? level}) async {
    final response = await _apiClient.get(
      '/writing/tasks${level == null ? '' : '?level=$level'}',
    ) as Map;
    return (response['tasks'] as List<dynamic>? ?? const [])
        .map((item) => _task(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  Future<WritingTask> getTask(int taskId) async {
    if (isFreeWritingId(taskId)) return _freeWritingTask(levels[-taskId - 1]);
    final response = await _apiClient.get('/writing/tasks/$taskId');
    return _task(Map<String, dynamic>.from(response as Map));
  }

  Future<WritingTask> getFreeWritingTask(String level) async {
    return _freeWritingTask(level);
  }

  Future<List<WritingSubmission>> getSubmissions() async {
    final response = await _apiClient.get('/writing/submissions') as Map;
    final saved = (response['submissions'] as List<dynamic>? ?? const [])
        .map((item) => Map<String, dynamic>.from(item as Map))
        .map(
          (item) => WritingSubmission(
            id: item['id'].toString(),
            taskId: (item['task_id'] as num?)?.toInt(),
            userId: '',
            content: '',
            wordCount: (item['word_count'] as num).toInt(),
            status: 'evaluated',
            createdAt: DateTime.parse(item['created_at'] as String),
            updatedAt: null,
            task: _summaryTask(item),
          ),
        );
    final drafts = _drafts.entries.map(
      (entry) => entry.value.toSubmission(entry.key),
    );
    return [...drafts, ...saved];
  }

  Future<WritingSubmission> getSubmission(String submissionId) async {
    final draft = _drafts[submissionId];
    if (draft != null) return draft.toSubmission(submissionId);
    final response = await _apiClient.get('/writing/submissions/$submissionId');
    return _evaluated(Map<String, dynamic>.from(response as Map));
  }

  Future<WritingSubmission> saveSubmission({
    required int taskId,
    required String content,
    required bool isDraft,
    String? submissionId,
  }) async {
    final id = submissionId != null && _drafts.containsKey(submissionId)
        ? submissionId
        : 'local:${_nextDraftNumber++}';
    final now = DateTime.now();
    final draft = _LocalDraft(
      taskId: taskId,
      content: content,
      status: isDraft ? 'draft' : 'submitted',
      createdAt: _drafts[id]?.createdAt ?? now,
      updatedAt: now,
    );
    _drafts[id] = draft;
    return draft.toSubmission(id);
  }

  Future<WritingSubmission> evaluateSubmission(String submissionId) async {
    final draft = _drafts[submissionId];
    if (draft == null) {
      throw const ApiException(404, 'Yazı bulunamadı. Lütfen tekrar gönder.');
    }
    final response = await _apiClient.post(
      '/writing/submissions',
      body: {
        'task_id': isFreeWritingId(draft.taskId) ? null : draft.taskId,
        'body': draft.content,
      },
    );
    _drafts.remove(submissionId);
    return _evaluated({
      ...Map<String, dynamic>.from(response as Map),
      'task_id': isFreeWritingId(draft.taskId) ? null : draft.taskId,
      'body': draft.content.trim(),
    });
  }

  static WritingTask _task(Map<String, dynamic> item) => WritingTask.fromJson({
    'id': item['id'],
    'title': item['title'],
    'level': item['level'],
    'instructions': item['instructions'],
    'minimum_words': item['min_words'],
    'maximum_words': item['max_words'],
  });

  static WritingTask _freeWritingTask(String level) => WritingTask(
    id: -(levels.indexOf(level) + 1),
    title: 'Serbest yazı',
    description: 'Kendi konunu seç ve İngilizce yaz.',
    level: level,
    instructions: 'Write freely about a topic you choose.',
    minimumWords: 1,
    maximumWords: _freeWritingMaxWords,
    isFreeWrite: true,
  );

  static WritingTask _summaryTask(Map<String, dynamic> item) => WritingTask(
    id: (item['task_id'] as num?)?.toInt() ?? 0,
    title: item['task_title'] as String? ?? 'Serbest yazı',
    level: item['level'] as String? ?? '',
    instructions: '',
    minimumWords: 1,
    maximumWords: _freeWritingMaxWords,
    isFreeWrite: item['task_id'] == null,
  );

  static int? _percent(Object? score) =>
      score is num ? (score * 20).round() : null;

  static WritingSubmission _evaluated(Map<String, dynamic> item) {
    final scores = Map<String, dynamic>.from(item['scores'] as Map);
    final errors = (item['errors'] as List<dynamic>? ?? const [])
        .map((error) => Map<String, dynamic>.from(error as Map))
        .toList();
    final createdAt = DateTime.parse(item['created_at'] as String);
    return WritingSubmission(
      id: item['submission_id'].toString(),
      taskId: (item['task_id'] as num?)?.toInt(),
      userId: '',
      content: item['body'] as String? ?? '',
      wordCount: (item['word_count'] as num).toInt(),
      status: 'evaluated',
      createdAt: createdAt,
      updatedAt: null,
      task: _summaryTask(item),
      feedback: WritingFeedback(
        overallFeedback: item['summary'] as String? ?? '',
        grammarScore: _percent(scores['grammar']) ?? 0,
        vocabularyScore: _percent(scores['vocabulary']) ?? 0,
        spellingPunctuationScore: _percent(scores['mechanics']),
        sentenceStructureScore: _percent(scores['sentence_structure']),
        coherenceScore: _percent(scores['coherence']) ?? 0,
        taskCompletionScore: _percent(scores['task_completion']),
        corrections: [
          for (final error in errors)
            WritingCorrection(
              originalText: error['original'] as String,
              correctedText: error['correction'] as String,
              explanation: error['explanation'] as String,
              naturalAlternative: error['alternative'] as String? ?? '',
              ruleTitle:
                  (error['grammar_note'] as Map?)?['title'] as String? ?? '',
              ruleExplanation:
                  (error['grammar_note'] as Map?)?['rule'] as String? ?? '',
              grammarTopic: error['topic'] as String?,
              grammarExplanation: error['grammar_note'] is Map
                  ? Map<String, dynamic>.from(error['grammar_note'] as Map)
                  : null,
            ),
        ],
        improvedVersion: '',
        strengths: const [],
        improvementAreas: const [],
      ),
    );
  }
}

class _LocalDraft {
  const _LocalDraft({
    required this.taskId,
    required this.content,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
  });

  final int taskId;
  final String content;
  final String status;
  final DateTime createdAt;
  final DateTime updatedAt;

  WritingSubmission toSubmission(String id) => WritingSubmission(
    id: id,
    taskId: taskId,
    userId: '',
    content: content,
    wordCount: content.trim().isEmpty
        ? 0
        : content.trim().split(RegExp(r'\s+')).length,
    status: status,
    createdAt: createdAt,
    updatedAt: updatedAt,
    task: WritingRepository.isFreeWritingId(taskId)
        ? WritingRepository._freeWritingTask(
            WritingRepository.levels[-taskId - 1],
          )
        : null,
  );
}

final writingRepositoryProvider = Provider<WritingRepository>((ref) {
  return WritingRepository(ref.watch(apiClientProvider));
});
