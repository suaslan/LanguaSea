import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_provider.dart';

class AssessmentRepository {
  AssessmentRepository(this._apiClient);

  final ApiClient _apiClient;

  // Yeni seviye belirleme oturumu başlatır.
  Future<Map<String, dynamic>> startAssessment() async {
    final response = await _apiClient.post('/assessments');

    return Map<String, dynamic>.from(response as Map);
  }

  // Oturuma ait soruları getirir.
  Future<Map<String, dynamic>> getQuestions(String sessionId) async {
    final response = await _apiClient.get(
      '/assessments/$sessionId/questions',
    );

    return Map<String, dynamic>.from(response as Map);
  }

  // Kullanıcının cevaplarını kaydeder.
  Future<Map<String, dynamic>> saveAnswers(
    String sessionId,
    List<Map<String, dynamic>> answers,
  ) async {
    final response = await _apiClient.post(
      '/assessments/$sessionId/answers',
      body: {
        'answers': answers,
      },
    );

    return Map<String, dynamic>.from(response as Map);
  }

  // Testi tamamlar ve değerlendirmeyi başlatır.
  Future<Map<String, dynamic>> finishAssessment(
    String sessionId,
  ) async {
    final response = await _apiClient.post(
      '/assessments/$sessionId/finish',
    );

    return Map<String, dynamic>.from(response as Map);
  }

  // Tamamlanan testin sonuçlarını getirir.
  Future<Map<String, dynamic>> getResult(String sessionId) async {
    final response = await _apiClient.get(
      '/assessments/$sessionId/result',
    );

    return Map<String, dynamic>.from(response as Map);
  }
}

final assessmentRepositoryProvider =
    Provider<AssessmentRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);

  return AssessmentRepository(apiClient);
});