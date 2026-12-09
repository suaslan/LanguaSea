import 'writing_task.dart';

class WritingCorrection {
  const WritingCorrection({
    required this.originalText,
    required this.correctedText,
    required this.explanation,
    this.naturalAlternative = '',
    this.ruleTitle = '',
    this.ruleExplanation = '',
    this.grammarTopic,
    this.grammarExplanation,
  });

  final String originalText;
  final String correctedText;
  final String explanation;
  final String naturalAlternative;
  final String ruleTitle;
  final String ruleExplanation;
  final String? grammarTopic;
  final Map<String, dynamic>? grammarExplanation;

  bool get hasCatalogRule => grammarExplanation != null;

  factory WritingCorrection.fromJson(Map<String, dynamic> json) =>
      WritingCorrection(
        originalText: json['original_text'] as String,
        correctedText: json['corrected_text'] as String,
        explanation: json['explanation'] as String,
        naturalAlternative: json['natural_alternative'] as String? ?? '',
        ruleTitle: json['rule_title'] as String? ?? '',
        ruleExplanation: json['rule_explanation'] as String? ?? '',
        grammarTopic: json['grammar_topic'] as String?,
        grammarExplanation: json['grammar_explanation'] is Map
            ? Map<String, dynamic>.from(json['grammar_explanation'] as Map)
            : null,
      );
}

class WritingFeedback {
  const WritingFeedback({
    required this.overallFeedback,
    required this.grammarScore,
    required this.vocabularyScore,
    this.spellingPunctuationScore,
    this.sentenceStructureScore,
    required this.coherenceScore,
    this.taskCompletionScore,
    required this.corrections,
    required this.improvedVersion,
    required this.strengths,
    required this.improvementAreas,
  });

  final String overallFeedback;
  final int grammarScore;
  final int vocabularyScore;
  final int? spellingPunctuationScore;
  final int? sentenceStructureScore;
  final int coherenceScore;
  // Serbest yazıda görev olmadığı için puan yoktur (null).
  final int? taskCompletionScore;
  final List<WritingCorrection> corrections;
  final String improvedVersion;
  final List<String> strengths;
  final List<String> improvementAreas;

  factory WritingFeedback.fromJson(Map<String, dynamic> json) =>
      WritingFeedback(
        overallFeedback: json['overall_feedback'] as String,
        grammarScore: (json['grammar_score'] as num).toInt(),
        vocabularyScore: (json['vocabulary_score'] as num).toInt(),
        spellingPunctuationScore: (json['spelling_punctuation_score'] as num?)
            ?.toInt(),
        sentenceStructureScore: (json['sentence_structure_score'] as num?)
            ?.toInt(),
        coherenceScore: (json['coherence_score'] as num).toInt(),
        taskCompletionScore: (json['task_completion_score'] as num?)?.toInt(),
        corrections: (json['corrections'] as List<dynamic>)
            .map(
              (item) => WritingCorrection.fromJson(
                Map<String, dynamic>.from(item as Map),
              ),
            )
            .toList(),
        improvedVersion: json['improved_version'] as String,
        strengths: (json['strengths'] as List<dynamic>)
            .map((item) => item as String)
            .toList(),
        improvementAreas: (json['improvement_areas'] as List<dynamic>)
            .map((item) => item as String)
            .toList(),
      );
}

class WritingSubmission {
  const WritingSubmission({
    required this.id,
    required this.taskId,
    required this.userId,
    required this.content,
    required this.wordCount,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    required this.task,
    this.feedback,
    this.legacyFeedback,
    this.legacyErrors = const [],
  });

  final String id;
  final int? taskId;
  final String userId;
  final String content;
  final int wordCount;
  final String? status;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final WritingTask? task;
  final WritingFeedback? feedback;
  final Map<String, dynamic>? legacyFeedback;
  final List<WritingError> legacyErrors;

  bool get isDraft => status == 'draft';
  bool get isEvaluated => status == 'evaluated';
  bool get isLegacy => id.startsWith('legacy:');

  factory WritingSubmission.fromJson(Map<String, dynamic> json) {
    final feedbackJson = json['feedback'];
    final taskJson = json['task'];
    final legacyFeedbackJson = json['legacy_feedback'];
    final legacyErrorsJson =
        json['legacy_errors'] as List<dynamic>? ?? const [];
    return WritingSubmission(
      id: json['id'] as String,
      taskId: (json['task_id'] as num?)?.toInt(),
      userId: json['user_id'] as String,
      content: json['content'] as String,
      wordCount: (json['word_count'] as num).toInt(),
      status: json['status'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: json['updated_at'] == null
          ? null
          : DateTime.parse(json['updated_at'] as String),
      task: taskJson is Map
          ? WritingTask.fromJson(Map<String, dynamic>.from(taskJson))
          : null,
      feedback: feedbackJson == null
          ? null
          : WritingFeedback.fromJson(
              Map<String, dynamic>.from(feedbackJson as Map),
            ),
      legacyFeedback: legacyFeedbackJson is Map
          ? Map<String, dynamic>.from(legacyFeedbackJson)
          : null,
      legacyErrors: legacyErrorsJson
          .map(
            (item) =>
                WritingError.fromJson(Map<String, dynamic>.from(item as Map)),
          )
          .toList(),
    );
  }
}

class WritingError {
  const WritingError({
    required this.criterion,
    required this.topic,
    required this.original,
    required this.correction,
    required this.explanation,
    required this.alternative,
    this.grammarExplanation,
  });

  final String? criterion;
  final String? topic;
  final String original;
  final String correction;
  final String explanation;
  final String? alternative;
  final Map<String, dynamic>? grammarExplanation;

  factory WritingError.fromJson(Map<String, dynamic> json) => WritingError(
    criterion: json['criterion'] as String?,
    topic: json['topic'] as String?,
    original: json['original'] as String? ?? '',
    correction: json['correction'] as String? ?? '',
    explanation: json['explanation'] as String? ?? '',
    alternative: json['alternative'] as String?,
    grammarExplanation: json['grammar_explanation'] is Map
        ? Map<String, dynamic>.from(json['grammar_explanation'] as Map)
        : null,
  );
}
