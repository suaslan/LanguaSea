import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_provider.dart';
import 'progress_report.dart';

// Backend: GET /progress/me (docs/API_REHBERI.md, bölüm 5).
// Backend puanları 1–5 arasıdır; ekranlar 0–100 gösterdiği için 20 ile çarpılır.
class ProgressRepository {
  const ProgressRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<ProgressReport> getMyProgress() async {
    final response = Map<String, dynamic>.from(
      await _apiClient.get('/progress/me') as Map,
    );
    return ProgressReport.fromJson(toScreenJson(response));
  }

  // Backend cevabını ekranların beklediği biçime çevirir.
  static Map<String, dynamic> toScreenJson(Map<String, dynamic> response) {
    final writing = Map<String, dynamic>.from(response['writing'] as Map);
    final averages = writing['average_scores_30_days'] is Map
        ? Map<String, dynamic>.from(writing['average_scores_30_days'] as Map)
        : const <String, dynamic>{};
    final recent = (writing['recent'] as List<dynamic>? ?? const [])
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
    final vocabulary = Map<String, dynamic>.from(response['vocabulary'] as Map);
    final recall = vocabulary['recall_rate_7_days'] as num?;

    return {
      'writing': {
        'total_submissions': writing['total'],
        'submissions_last_7_days': writing['last_7_days'],
        'evaluations_last_30_days': writing['last_30_days'],
        'corrections_last_30_days': writing['errors_last_30_days'],
        'grammar_average': toPercent(averages['grammar']),
        'vocabulary_average': toPercent(averages['vocabulary']),
        'spelling_punctuation_average': toPercent(averages['mechanics']),
        'sentence_structure_average': toPercent(averages['sentence_structure']),
        'coherence_average': toPercent(averages['coherence']),
        'task_completion_average': toPercent(averages['task_completion']),
      },
      'writing_chart_last_7_days': _chart(
        writing['daily_last_7_days'] as List<dynamic>? ?? const [],
      ),
      'recent_writings': [
        for (final item in recent)
          {
            'id': item['id'].toString(),
            'task_id': item['task_id'],
            'title': item['task_title'] ?? 'Serbest yazı',
            'level': item['level'],
            'word_count': item['word_count'],
            // Backend yazıyı gönderildiği anda değerlendirir.
            'status': 'evaluated',
            'updated_at': item['created_at'],
          },
      ],
      'vocabulary': {
        ...vocabulary,
        'recall_rate_last_7_days': recall == null ? null : recall * 100,
      },
      'topic_masteries': response['topics'] ?? const [],
    };
  }

  // 1–5 puanı 0–100'e çevirir; puan yoksa null kalır ("Henüz yeterli veri yok").
  static double? toPercent(Object? score) =>
      score is num ? score.toDouble() * 20 : null;

  // Backend her gün için (Türkiye saatiyle) yazı sayısı ve ortalama puanı verir;
  // yazı olmayan günde ortalama null (grafikte boşluk).
  static List<Map<String, dynamic>> _chart(List<dynamic> days) => [
    for (final day in days.whereType<Map>())
      {
        'date': day['day'],
        // Grafik bu alanların ortalamasını çizer; günlük genel ortalama tek alanda verilir.
        'grammar_average': toPercent(day['average_score']),
      },
  ];
}

final progressRepositoryProvider = Provider<ProgressRepository>((ref) {
  return ProgressRepository(ref.watch(apiClientProvider));
});
