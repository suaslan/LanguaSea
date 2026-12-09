// Günlük plan modeli (docs/API_REHBERI.md, bölüm 8; README 5.6, 8.1).
// Backend: GET /plan/today. Plan her istekte yeniden hesaplanır.

class DailyPlan {
  const DailyPlan({
    required this.dailyMinutes,
    required this.plannedMinutes,
    required this.completedCount,
    required this.tasks,
  });

  /// Kullanıcının onboarding'de seçtiği günlük süre.
  final int dailyMinutes;
  final int plannedMinutes;
  final int completedCount;

  /// Süre yetmeyen görev plana konmaz; liste 1–3 görev içerir.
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

enum PlanTaskType {
  /// Kelime kartları sayfası.
  vocabulary,

  /// Grammar Coach sayfası (topic varsa o konu).
  grammar,

  /// Yazma görevleri sayfası.
  writing,
}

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

  /// İlerleme çubuğu: doneCount / target
  final int doneCount;
  final int target;

  /// Sadece grammar görevinde: çalışılacak konu (veri azsa null).
  final String? topic;

  /// 0–1 arası ilerleme (ilerleme çubuğu için).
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
