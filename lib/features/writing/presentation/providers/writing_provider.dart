import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/writing_repository.dart';
import '../../data/writing_submission.dart';
import '../../data/writing_task.dart';

final writingTasksProvider = FutureProvider.family<List<WritingTask>, String?>((
  ref,
  level,
) {
  return ref.watch(writingRepositoryProvider).getTasks(level: level);
});

final writingTaskDetailProvider = FutureProvider.family<WritingTask, int>((
  ref,
  taskId,
) {
  return ref.watch(writingRepositoryProvider).getTask(taskId);
});

final writingSubmissionsProvider = FutureProvider<List<WritingSubmission>>((
  ref,
) {
  return ref.watch(writingRepositoryProvider).getSubmissions();
});

final writingSubmissionProvider =
    FutureProvider.family<WritingSubmission, String>((ref, submissionId) {
      return ref.watch(writingRepositoryProvider).getSubmission(submissionId);
    });
