import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_provider.dart';
import 'profile.dart';

class ProfileRepository {
  const ProfileRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<Profile> getMyProfile() async {
    final response = await _apiClient.get('/profiles/me');
    return Profile.fromJson(Map<String, dynamic>.from(response as Map));
  }

  Future<Profile> saveOnboarding({
    required List<String> learningGoals,
    required int dailyMinutes,
    required String preferredLanguage,
    required String? selfAssessedLevel,
  }) async {
    final response = await _apiClient.put(
      '/profiles/me',
      body: {
        'learning_goals': learningGoals,
        'daily_minutes': dailyMinutes,
        'preferred_language': preferredLanguage,
        'self_assessed_level': selfAssessedLevel,
      },
    );
    return Profile.fromJson(Map<String, dynamic>.from(response as Map));
  }

  Future<void> setAiWritingConsent(bool allowed) async {
    await _apiClient.put(
      '/profiles/me/ai-writing-consent',
      body: {'allow_ai_writing_evaluation': allowed},
    );
  }
}

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  return ProfileRepository(ref.watch(apiClientProvider));
});

final myProfileProvider = FutureProvider<Profile>((ref) {
  return ref.watch(profileRepositoryProvider).getMyProfile();
});
