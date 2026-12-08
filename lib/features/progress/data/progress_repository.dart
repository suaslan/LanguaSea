import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_provider.dart';
import 'progress_report.dart';

class ProgressRepository {
  const ProgressRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<ProgressReport> getMyProgress() async {
    final response = await _apiClient.get('/progress/me');
    return ProgressReport.fromJson(Map<String, dynamic>.from(response as Map));
  }
}

final progressRepositoryProvider = Provider<ProgressRepository>((ref) {
  return ProgressRepository(ref.watch(apiClientProvider));
});
