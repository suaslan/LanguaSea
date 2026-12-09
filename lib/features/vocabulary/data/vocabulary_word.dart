class VocabularyWord {
  const VocabularyWord({
    required this.id,
    required this.word,
    required this.cefrLevel,
    this.meaning,
    this.phonetic,
    this.partOfSpeech,
    this.exampleSentence,
    this.exampleTranslation,
    this.savedStatus,
  });

  final int id;
  final String word;
  final String cefrLevel;
  final String? meaning;
  final String? phonetic;
  final String? partOfSpeech;
  final String? exampleSentence;
  final String? exampleTranslation;
  final String? savedStatus;

  factory VocabularyWord.fromJson(Map<String, dynamic> json) => VocabularyWord(
    id: (json['id'] as num).toInt(),
    word: json['word'] as String,
    cefrLevel: json['cefr_level'] as String,
    meaning: json['meaning'] as String?,
    phonetic: json['phonetic'] as String?,
    partOfSpeech: json['part_of_speech'] as String?,
    exampleSentence: json['example_sentence'] as String?,
    exampleTranslation: json['example_translation'] as String?,
    savedStatus: json['saved_status'] as String?,
  );

  static const _typeNames = {
    'noun': 'isim',
    'verb': 'fiil',
    'adjective': 'sıfat',
    'adverb': 'zarf',
    'phrase': 'kalıp',
    'preposition': 'edat',
    'conjunction': 'bağlaç',
  };

  /// Kelime türü, ör. "isim (noun)" (README 6.4). Tür bilinmiyorsa null.
  String? get typeLabel {
    final type = partOfSpeech;
    if (type == null || type.isEmpty) return null;
    final turkish = _typeNames[type];
    return turkish == null ? type : '$turkish ($type)';
  }

  /// Kartta telaffuzun yanında gösterilen satır: "/rɪˈməʊt/ · sıfat (adjective)".
  String? get pronunciationLine {
    final parts = [phonetic, typeLabel].whereType<String>().toList();
    return parts.isEmpty ? null : parts.join('  ·  ');
  }
}

class VocabularyStats {
  const VocabularyStats({
    required this.total,
    required this.learning,
    required this.newWords,
    required this.strengthened,
    required this.reviewNeeded,
    required this.due,
  });

  final int total;
  final int learning;
  final int newWords;
  final int strengthened;
  final int reviewNeeded;
  final int due;

  factory VocabularyStats.fromJson(Map<String, dynamic> json) =>
      VocabularyStats(
        total: (json['total'] as num).toInt(),
        learning: (json['learning'] as num).toInt(),
        newWords: (json['new'] as num).toInt(),
        strengthened: (json['strengthened'] as num).toInt(),
        reviewNeeded: (json['review_needed'] as num).toInt(),
        due: (json['due'] as num).toInt(),
      );
}

class VocabularyStudySession {
  const VocabularyStudySession({required this.cards});

  final List<VocabularyWord> cards;

  factory VocabularyStudySession.fromJson(Map<String, dynamic> json) =>
      VocabularyStudySession(
        cards: (json['cards'] as List<dynamic>)
            .map(
              (item) => VocabularyWord.fromJson(
                Map<String, dynamic>.from(item as Map),
              ),
            )
            .toList(),
      );
}

class VocabularyReview {
  const VocabularyReview({
    required this.id,
    required this.itemId,
    required this.word,
    required this.result,
    required this.stepBefore,
    required this.stepAfter,
    required this.reviewedAt,
    this.responseTimeMs,
  });

  final int id;
  final int itemId;
  final String word;
  final String result;
  final int stepBefore;
  final int stepAfter;
  final DateTime reviewedAt;
  final int? responseTimeMs;

  factory VocabularyReview.fromJson(Map<String, dynamic> json) =>
      VocabularyReview(
        id: (json['id'] as num).toInt(),
        itemId: (json['item_id'] as num).toInt(),
        word: json['word'] as String,
        result: json['result'] as String,
        stepBefore: (json['step_before'] as num).toInt(),
        stepAfter: (json['step_after'] as num).toInt(),
        responseTimeMs: (json['response_time_ms'] as num?)?.toInt(),
        reviewedAt: DateTime.parse(json['reviewed_at'] as String),
      );
}
