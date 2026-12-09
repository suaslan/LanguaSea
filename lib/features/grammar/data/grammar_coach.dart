// Grammar Coach modelleri (docs/API_REHBERI.md, bölüm 7; README 6.3).
// Backend: GET /grammar/coach ve POST /grammar/practice.

List<String> _strings(Object? value) => (value as List<dynamic>? ?? const [])
    .map((item) => item.toString())
    .toList();

List<Map<String, dynamic>> _maps(Object? value) =>
    (value as List<dynamic>? ?? const [])
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();

/// GET /grammar/coach cevabı.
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

  /// Seçilen konu. Veri azsa null olur; o durumda [topics] listesinden konu seçtirilir.
  final String? topic;

  /// 'weak_topic' (sistem seçti), 'chosen' (kullanıcı seçti) ya da 'not_enough_data'.
  final String reason;

  /// Gösterilecek bilgi metni (ör. konu anlatımı yoksa). Yoksa null.
  final String? message;
  final List<String> weakTopics;
  final List<String> topics;

  /// Doğrulanmış konu anlatımı. Null ise [message] gösterilir (kural uydurulmaz).
  final GrammarExplanation? explanation;

  /// Konu ustalığı. Null ya da enoughData false ise "Henüz yeterli veri yok".
  final TopicMastery? mastery;

  /// Alıştırma soruları (en fazla 5). Doğru cevap gelmez; "Bilmiyorum" şıkkını ekran ekler.
  final List<PracticeQuestion> questions;

  /// "Şimdi bu konuyu bir yazıda kullan" için önerilen yazma görevi.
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

  /// GET /grammar/coach cevabında konu ayrıca yazılmaz; o zaman null.
  final String? topic;

  /// 0–1 arası ustalık. Ekranda yüzde: (mastery * 100).round()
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

  /// 4 şık. Seçilen şıkkın sırası (0–3) PracticeAnswer.selectedOption olarak gönderilir.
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

  /// WritingRepository'deki görev kimliğiyle aynı; yazma görevi sayfasına bununla gidilir.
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

/// POST /grammar/practice için tek cevap.
class PracticeAnswer {
  const PracticeAnswer({
    required this.questionId,
    required this.selectedOption,
    this.responseTimeMs,
  });

  final int questionId;

  /// Seçilen şıkkın sırası (0–3). "Bilmiyorum" = null (yanlış sayılır).
  final int? selectedOption;

  /// Soruyu cevaplama süresi (milisaniye). Bilinmiyorsa null.
  final int? responseTimeMs;

  Map<String, dynamic> toJson() => {
    'question_id': questionId,
    'selected_option': selectedOption,
    'response_time_ms': responseTimeMs,
  };
}

/// POST /grammar/practice cevabı.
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

  /// Cevaplanan konuların güncel ustalığı.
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

  /// Doğru şıkkın sırası; cevap gönderildikten SONRA gelir.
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
