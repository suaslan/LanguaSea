import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/weekly_progress.dart';
import '../../data/weekly_progress_repository.dart';

/// Haftalık hedef, seri ve rozetler.
final weeklyProgressProvider = FutureProvider<WeeklyProgress>((ref) {
  return ref.watch(weeklyProgressRepositoryProvider).getWeeklyProgress();
});
