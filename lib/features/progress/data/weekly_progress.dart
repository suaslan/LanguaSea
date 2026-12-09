// Haftalık hedef, seri ve rozet modeli (docs/API_REHBERI.md, bölüm 9; README 8.3).
// Backend: GET /progress/weekly. Hafta Pazartesi başlar (Türkiye saati).
// Cezalandırıcı olmayan tasarım: seri gün bitmeden kaybolmaz, kazanılan rozet geri alınmaz.

DateTime _date(Object? value) => DateTime.parse(value as String);

class WeeklyProgress {
  const WeeklyProgress({
    required this.today,
    required this.weekStart,
    required this.weeklyGoalDays,
    required this.activeDaysThisWeek,
    required this.activeDatesThisWeek,
    required this.goalMet,
    required this.writingsThisWeek,
    required this.vocabularyReviewsThisWeek,
    required this.practiceAnswersThisWeek,
    required this.currentStreak,
    required this.longestStreak,
    required this.badges,
  });

  final DateTime today;

  /// Bu haftanın Pazartesi'si.
  final DateTime weekStart;

  /// "Bu hafta 3 / 5 gün": activeDaysThisWeek / weeklyGoalDays
  final int weeklyGoalDays;
  final int activeDaysThisWeek;
  final List<DateTime> activeDatesThisWeek;
  final bool goalMet;

  final int writingsThisWeek;
  final int vocabularyReviewsThisWeek;
  final int practiceAnswersThisWeek;

  final int currentStreak;
  final int longestStreak;
  final List<LearningBadge> badges;

  /// 7 günlük nokta dizisi (Pazartesi → Pazar): o gün çalışıldı mı?
  List<bool> get weekDots => [
    for (var i = 0; i < 7; i++)
      activeDatesThisWeek.any(
        (day) => _sameDay(day, weekStart.add(Duration(days: i))),
      ),
  ];

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  factory WeeklyProgress.fromJson(Map<String, dynamic> json) {
    final thisWeek = Map<String, dynamic>.from(json['this_week'] as Map);
    final streak = Map<String, dynamic>.from(json['streak'] as Map);
    return WeeklyProgress(
      today: _date(json['today']),
      weekStart: _date(json['week_start']),
      weeklyGoalDays: (json['weekly_goal_days'] as num).toInt(),
      activeDaysThisWeek: (json['active_days_this_week'] as num).toInt(),
      activeDatesThisWeek:
          (json['active_dates_this_week'] as List<dynamic>? ?? const [])
              .map(_date)
              .toList(),
      goalMet: json['goal_met'] as bool,
      writingsThisWeek: (thisWeek['writings'] as num).toInt(),
      vocabularyReviewsThisWeek: (thisWeek['vocabulary_reviews'] as num)
          .toInt(),
      practiceAnswersThisWeek: (thisWeek['practice_answers'] as num).toInt(),
      currentStreak: (streak['current'] as num).toInt(),
      longestStreak: (streak['longest'] as num).toInt(),
      badges: (json['badges'] as List<dynamic>? ?? const [])
          .map(
            (item) =>
                LearningBadge.fromJson(Map<String, dynamic>.from(item as Map)),
          )
          .toList(),
    );
  }
}

class LearningBadge {
  const LearningBadge({
    required this.id,
    required this.title,
    required this.description,
    required this.earned,
    required this.progress,
    required this.threshold,
  });

  /// first_dive, first_writing, writer_10, word_hunter, grammar_explorer, streak_7
  final String id;
  final String title;
  final String description;

  /// Kazanılmamış rozet gri gösterilir + "progress / threshold" (ör. "3 / 10").
  final bool earned;
  final int progress;
  final int threshold;

  factory LearningBadge.fromJson(Map<String, dynamic> json) => LearningBadge(
    id: json['id'] as String,
    title: json['title'] as String,
    description: json['description'] as String,
    earned: json['earned'] as bool,
    progress: (json['progress'] as num).toInt(),
    threshold: (json['threshold'] as num).toInt(),
  );
}
