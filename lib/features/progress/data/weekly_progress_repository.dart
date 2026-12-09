import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_provider.dart';
import 'weekly_progress.dart';

// Backend: GET /progress/weekly (docs/API_REHBERI.md, bölüm 9).
class WeeklyProgressRepository {
  const WeeklyProgressRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<WeeklyProgress> getWeeklyProgress() async {
    final response = Map<String, dynamic>.from(
      await _apiClient.get('/progress/weekly') as Map,
    );
    return WeeklyProgress.fromJson(response);
  }
}

final weeklyProgressRepositoryProvider = Provider<WeeklyProgressRepository>((
  ref,
) {
  return WeeklyProgressRepository(ref.watch(apiClientProvider));
});
