import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_provider.dart';
import 'daily_plan.dart';

// Backend: GET /plan/today (docs/API_REHBERI.md, bölüm 8). Profil yoksa 404 (ApiException).
class DailyPlanRepository {
  const DailyPlanRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<DailyPlan> getTodayPlan() async {
    final response = Map<String, dynamic>.from(
      await _apiClient.get('/plan/today') as Map,
    );
    return DailyPlan.fromJson(response);
  }
}

final dailyPlanRepositoryProvider = Provider<DailyPlanRepository>((ref) {
  return DailyPlanRepository(ref.watch(apiClientProvider));
});
