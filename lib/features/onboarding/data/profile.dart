class Profile {
  const Profile({
    required this.learningGoals,
    required this.dailyMinutes,
    required this.preferredLanguage,
    required this.selfAssessedLevel,
    required this.onboardingCompleted,
    required this.assessmentCompleted,
  });

  final List<String> learningGoals;
  final int dailyMinutes;
  final String preferredLanguage;
  final String? selfAssessedLevel;
  final bool onboardingCompleted;
  final bool assessmentCompleted;

  bool get needsAssessment =>
      onboardingCompleted && selfAssessedLevel == null && !assessmentCompleted;

  factory Profile.fromJson(Map<String, dynamic> json) => Profile(
        learningGoals: (json['learning_goals'] as List<dynamic>? ?? [])
            .map((value) => value.toString())
            .toList(),
        dailyMinutes: (json['daily_minutes'] as num?)?.toInt() ?? 15,
        preferredLanguage: json['preferred_language']?.toString() ?? 'tr',
        selfAssessedLevel: json['self_assessed_level']?.toString(),
        onboardingCompleted: json['onboarding_completed'] == true,
        assessmentCompleted: json['assessment_completed'] == true,
      );
}
