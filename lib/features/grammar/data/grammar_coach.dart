List<String> _strings(Object? value) => (value as List<dynamic>? ?? const [])
    .map((item) => item.toString())
    .toList();

List<Map<String, dynamic>> _maps(Object? value) =>
    (value as List<dynamic>? ?? const [])
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();

class GrammarCoach {
  const GrammarCoach({
    required this.topic,
    required this.reason,
    required this.message,
    required this.weakTopics,
    required this.topics,
    required this.explanation,
    required this.mastery,
    required this.questions,
    required this.suggestedTask,
  });

  final String? topic;

  final String reason;

  final String? message;
  final List<String> weakTopics;
  final List<String> topics;

  final GrammarExplanation? explanation;

  final TopicMastery? mastery;

  final List<PracticeQuestion> questions;

  final SuggestedTask? suggestedTask;

  bool get hasEnoughData => reason != 'not_enough_data';

  factory GrammarCoach.fromJson(Map<String, dynamic> json) => GrammarCoach(
    topic: json['topic'] as String?,
    reason: json['reason'] as String,
    message: json['message'] as String?,
    weakTopics: _strings(json['weak_topics']),
    topics: _strings(json['topics']),
    explanation: json['explanation'] is Map
        ? GrammarExplanation.fromJson(
            Map<String, dynamic>.from(json['explanation'] as Map),
          )
        : null,
    mastery: json['mastery'] is Map
        ? TopicMastery.fromJson(
            Map<String, dynamic>.from(json['mastery'] as Map),
          )
        : null,
    questions: _maps(json['questions']).map(PracticeQuestion.fromJson).toList(),
    suggestedTask: json['suggested_task'] is Map
        ? SuggestedTask.fromJson(
            Map<String, dynamic>.from(json['suggested_task'] as Map),
          )
        : null,
  );
}

class GrammarExplanation {
  const GrammarExplanation({
    required this.topic,
    required this.title,
    required this.rule,
    required this.examples,
    required this.commonMistake,
    required this.source,
  });

  final String topic;
  final String title;
  final String rule;
  final List<String> examples;
  final String commonMistake;
  final String? source;

  factory GrammarExplanation.fromJson(Map<String, dynamic> json) =>
      GrammarExplanation(
        topic: json['topic'] as String,
        title: json['title'] as String,
        rule: json['rule'] as String,
        examples: _strings(json['examples']),
        commonMistake: json['common_mistake'] as String,
        source: json['source'] as String?,
      );
}

class TopicMastery {
  const TopicMastery({
    required this.topic,
    required this.mastery,
    required this.observations,
    required this.enoughData,
  });

  final String? topic;

  final double mastery;
  final int observations;
  final bool enoughData;

  factory TopicMastery.fromJson(Map<String, dynamic> json) => TopicMastery(
    topic: json['topic'] as String?,
    mastery: (json['mastery'] as num).toDouble(),
    observations: (json['observations'] as num).toInt(),
    enoughData: json['enough_data'] as bool,
  );
}

class PracticeQuestion {
  const PracticeQuestion({
    required this.id,
    required this.level,
    required this.topic,
    required this.prompt,
    required this.options,
  });

  final int id;
  final String level;
  final String topic;
  final String prompt;

  final List<String> options;

  factory PracticeQuestion.fromJson(Map<String, dynamic> json) =>
      PracticeQuestion(
        id: (json['id'] as num).toInt(),
        level: json['level'] as String,
        topic: json['topic'] as String,
        prompt: json['prompt'] as String,
        options: _strings(json['options']),
      );
}

class SuggestedTask {
  const SuggestedTask({
    required this.id,
    required this.level,
    required this.title,
    required this.minWords,
    required this.maxWords,
  });

  final int id;
  final String level;
  final String title;
  final int minWords;
  final int maxWords;

  factory SuggestedTask.fromJson(Map<String, dynamic> json) => SuggestedTask(
    id: (json['id'] as num).toInt(),
    level: json['level'] as String,
    title: json['title'] as String,
    minWords: (json['min_words'] as num).toInt(),
    maxWords: (json['max_words'] as num).toInt(),
  );
}

class PracticeAnswer {
  const PracticeAnswer({
    required this.questionId,
    required this.selectedOption,
    this.responseTimeMs,
  });

  final int questionId;

  final int? selectedOption;

  final int? responseTimeMs;

  Map<String, dynamic> toJson() => {
    'question_id': questionId,
    'selected_option': selectedOption,
    'response_time_ms': responseTimeMs,
  };
}

class PracticeResult {
  const PracticeResult({
    required this.correctCount,
    required this.totalCount,
    required this.results,
    required this.mastery,
  });

  final int correctCount;
  final int totalCount;
  final List<PracticeQuestionResult> results;

  final List<TopicMastery> mastery;

  factory PracticeResult.fromJson(Map<String, dynamic> json) => PracticeResult(
    correctCount: (json['correct_count'] as num).toInt(),
    totalCount: (json['total_count'] as num).toInt(),
    results: _maps(json['results'])
        .map(PracticeQuestionResult.fromJson)
        .toList(),
    mastery: _maps(json['mastery']).map(TopicMastery.fromJson).toList(),
  );
}

class PracticeQuestionResult {
  const PracticeQuestionResult({
    required this.questionId,
    required this.isCorrect,
    required this.correctOption,
    required this.explanation,
  });

  final int questionId;
  final bool isCorrect;

  final int correctOption;
  final String? explanation;

  factory PracticeQuestionResult.fromJson(Map<String, dynamic> json) =>
      PracticeQuestionResult(
        questionId: (json['question_id'] as num).toInt(),
        isCorrect: json['is_correct'] as bool,
        correctOption: (json['correct_option'] as num).toInt(),
        explanation: json['explanation'] as String?,
      );
}
