class ProfileSkillLevel {
  const ProfileSkillLevel({
    required this.skill,
    required this.currentLevel,
    required this.source,
    this.updatedAt,
  });

  final String skill;
  final String currentLevel;
  final String source;
  final String? updatedAt;

  factory ProfileSkillLevel.fromJson(Map<String, dynamic> json) {
    return ProfileSkillLevel(
      skill: json['skill']?.toString() ?? '',
      currentLevel: json['current_level']?.toString() ?? '',
      source: json['source']?.toString() ?? '',
      updatedAt: json['updated_at']?.toString(),
    );
  }
}

class Profile {
  const Profile({
    required this.learningGoals,
    required this.dailyMinutes,
    required this.preferredLanguage,
    required this.selfAssessedLevel,
    required this.onboardingCompleted,
    required this.assessmentCompleted,
    this.aiWritingConsentAvailable = false,
    this.allowAiWritingEvaluation,
    this.skillLevels = const [],
  });

  final List<String> learningGoals;
  final int dailyMinutes;
  final String preferredLanguage;
  final String? selfAssessedLevel;
  final bool onboardingCompleted;
  final bool assessmentCompleted;
  final bool aiWritingConsentAvailable;
  final bool? allowAiWritingEvaluation;
  final List<ProfileSkillLevel> skillLevels;

  bool get needsAssessment => onboardingCompleted && !assessmentCompleted;

  factory Profile.fromJson(Map<String, dynamic> json) => Profile(
    learningGoals: (json['learning_goals'] as List<dynamic>? ?? [])
        .map((value) => value.toString())
        .toList(),
    dailyMinutes: (json['daily_minutes'] as num?)?.toInt() ?? 15,
    preferredLanguage: json['preferred_language']?.toString() ?? 'tr',
    selfAssessedLevel: json['self_assessed_level']?.toString(),
    onboardingCompleted: json['onboarding_completed'] == true,
    assessmentCompleted: json['assessment_completed'] == true,
    aiWritingConsentAvailable: json['ai_writing_consent_available'] == true,
    allowAiWritingEvaluation: json['allow_ai_writing_evaluation'] as bool?,
    skillLevels: (json['skill_levels'] as List<dynamic>? ?? [])
        .whereType<Map>()
        .map(
          (value) =>
              ProfileSkillLevel.fromJson(Map<String, dynamic>.from(value)),
        )
        .toList(),
  );
}
