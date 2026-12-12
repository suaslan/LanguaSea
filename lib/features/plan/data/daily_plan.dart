class DailyPlan {
  const DailyPlan({
    required this.dailyMinutes,
    required this.plannedMinutes,
    required this.completedCount,
    required this.tasks,
  });

  final int dailyMinutes;
  final int plannedMinutes;
  final int completedCount;

  final List<PlanTask> tasks;

  bool get allDone => tasks.isNotEmpty && completedCount == tasks.length;

  factory DailyPlan.fromJson(Map<String, dynamic> json) => DailyPlan(
    dailyMinutes: (json['daily_minutes'] as num).toInt(),
    plannedMinutes: (json['planned_minutes'] as num).toInt(),
    completedCount: (json['completed_count'] as num).toInt(),
    tasks: (json['tasks'] as List<dynamic>? ?? const [])
        .map(
          (item) => PlanTask.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList(),
  );
}

enum PlanTaskType { vocabulary, grammar, writing }

class PlanTask {
  const PlanTask({
    required this.type,
    required this.minutes,
    required this.title,
    required this.done,
    required this.doneCount,
    required this.target,
    this.topic,
  });

  final PlanTaskType type;
  final int minutes;
  final String title;
  final bool done;

  final int doneCount;
  final int target;

  final String? topic;

  double get progress => target <= 0
      ? (done ? 1 : 0)
      : (doneCount / target).clamp(0, 1).toDouble();

  factory PlanTask.fromJson(Map<String, dynamic> json) => PlanTask(
    type: PlanTaskType.values.byName(json['type'] as String),
    minutes: (json['minutes'] as num).toInt(),
    title: json['title'] as String,
    done: json['done'] as bool,
    doneCount: (json['done_count'] as num).toInt(),
    target: (json['target'] as num).toInt(),
    topic: json['topic'] as String?,
  );
}
