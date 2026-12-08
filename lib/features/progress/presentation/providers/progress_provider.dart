import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/progress_report.dart';
import '../../data/progress_repository.dart';

final progressReportProvider = FutureProvider<ProgressReport>((ref) {
  return ref.watch(progressRepositoryProvider).getMyProgress();
});
