import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_provider.dart';
import 'profile.dart';

// Backend adresleri (docs/API_REHBERI.md):
//   GET /profile/me          → profil (yoksa 404: açılış ekranı onboarding'e yönlendirir)
//   GET /profile/me/levels   → beceri seviyeleri
//   PUT /profile/me          → onboarding / profil düzenleme
//   PUT /profile/me/ai-writing-consent → kalıcı AI izni (README 10.3)
//   DELETE /profile/me/data?confirm=true → bütün öğrenme verisini siler (README 10.1, 10.2)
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
    // Kaydettikten sonra güncel profil (test durumu ve seviyelerle) yeniden okunur.
    return getMyProfile();
  }

  Future<void> setAiWritingConsent(bool allowed) async {
    await _apiClient.put(
      '/profile/me/ai-writing-consent',
      body: {'allow_ai_writing_evaluation': allowed},
    );
  }

  // "Verilerimi sil": profil, test sonuçları, yazılar, kelime listesi ve alıştırma cevapları kalıcı
  // olarak silinir. Geri alınamaz; giriş hesabı (e-posta) kalır.
  Future<void> deleteMyData() async {
    await _apiClient.delete('/profile/me/data?confirm=true');
  }

  // Profil cevabına seviyeleri ve ekranların beklediği durum alanlarını ekler.
  Future<Profile> _withLevels(Map<String, dynamic> profile) async {
    final response = await _apiClient.get('/profile/me/levels') as Map;
    final levels = (response['levels'] as List<dynamic>? ?? const [])
        .whereType<Map>()
        .map((level) => Map<String, dynamic>.from(level))
        .toList();
    return Profile.fromJson({
      ...profile,
      // Profil varsa onboarding tamamlanmıştır.
      'onboarding_completed': true,
      // Backend, tamamlanmış test oturumuna bakarak söyler.
      'assessment_completed': profile['assessment_completed'] == true,
      // Kalıcı AI izni backend'de etkin.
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
