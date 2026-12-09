import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/daily_plan.dart';
import '../../data/daily_plan_repository.dart';

/// Ana sayfadaki "Bugünün planı" kartı.
/// Bir görev bitince güncellemek için: ref.invalidate(dailyPlanProvider)
final dailyPlanProvider = FutureProvider<DailyPlan>((ref) {
  return ref.watch(dailyPlanRepositoryProvider).getTodayPlan();
});
