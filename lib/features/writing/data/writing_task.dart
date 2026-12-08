class WritingTask {
  const WritingTask({
    required this.id,
    required this.title,
    this.description,
    required this.level,
    this.topic,
    required this.instructions,
    this.exampleText,
    required this.minimumWords,
    required this.maximumWords,
    this.estimatedMinutes,
    this.isFreeWrite = false,
  });

  final int id;
  final String title;
  final String? description;
  final String level;
  final String? topic;
  final String instructions;
  final String? exampleText;
  final int minimumWords;
  final int maximumWords;
  final int? estimatedMinutes;
  final bool isFreeWrite;

  factory WritingTask.fromJson(Map<String, dynamic> json) => WritingTask(
    id: (json['id'] as num).toInt(),
    title: json['title'] as String,
    description: json['description'] as String?,
    level: json['level'] as String,
    topic: json['topic'] as String?,
    instructions: json['instructions'] as String,
    exampleText: json['example_text'] as String?,
    minimumWords: (json['minimum_words'] as num).toInt(),
    maximumWords: (json['maximum_words'] as num).toInt(),
    estimatedMinutes: (json['estimated_minutes'] as num?)?.toInt(),
    isFreeWrite: json['is_free_write'] as bool? ?? false,
  );
}
