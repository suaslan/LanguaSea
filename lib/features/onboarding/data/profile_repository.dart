import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_provider.dart';
import 'profile.dart';

class ProfileRepository {
  const ProfileRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<Profile> getMyProfile() async {
    final profile = Map<String, dynamic>.from(
      await _apiClient.get('/profile/me') as Map,
    );
    return _withLevels(profile);
  }

  Future<Profile> saveOnboarding({
    required List<String> learningGoals,
    required int dailyMinutes,
    required String preferredLanguage,
    required String? selfAssessedLevel,
  }) async {
    await _apiClient.put(
      '/profile/me',
      body: {
        'learning_goals': learningGoals,
        'daily_minutes': dailyMinutes,
        'preferred_language': preferredLanguage,
        'self_assessed_level': selfAssessedLevel,
      },
    );
    return getMyProfile();
  }

  Future<void> setAiWritingConsent(bool allowed) async {
    await _apiClient.put(
      '/profile/me/ai-writing-consent',
      body: {'allow_ai_writing_evaluation': allowed},
    );
  }

  Future<void> deleteMyData() async {
    await _apiClient.delete('/profile/me/data?confirm=true');
  }

  Future<Profile> _withLevels(Map<String, dynamic> profile) async {
    final response = await _apiClient.get('/profile/me/levels') as Map;
    final levels = (response['levels'] as List<dynamic>? ?? const [])
        .whereType<Map>()
        .map((level) => Map<String, dynamic>.from(level))
        .toList();
    return Profile.fromJson({
      ...profile,
      'onboarding_completed': true,
      'assessment_completed': profile['assessment_completed'] == true,
      'ai_writing_consent_available': true,
      'skill_levels': levels,
    });
  }
}

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  return ProfileRepository(ref.watch(apiClientProvider));
});

final myProfileProvider = FutureProvider<Profile>((ref) {
  return ref.watch(profileRepositoryProvider).getMyProfile();
});
