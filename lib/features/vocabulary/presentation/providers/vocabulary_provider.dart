import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/vocabulary_repository.dart';
import '../../data/vocabulary_word.dart';

final vocabularyPoolProvider =
    FutureProvider.family<List<VocabularyWord>, String?>((ref, level) {
      return ref.watch(vocabularyRepositoryProvider).getPool(level: level);
    });

final myVocabularyProvider =
    FutureProvider.family<
      List<VocabularyWord>,
      ({String? level, String? status})
    >((ref, filters) {
      return ref
          .watch(vocabularyRepositoryProvider)
          .getMine(level: filters.level, status: filters.status);
    });

final vocabularyStatsProvider = FutureProvider<VocabularyStats>((ref) {
  return ref.watch(vocabularyRepositoryProvider).getStats();
});

final vocabularyStudySessionProvider = FutureProvider<VocabularyStudySession>(
  (ref) => ref.watch(vocabularyRepositoryProvider).getStudySession(),
);

final vocabularyReviewHistoryProvider = FutureProvider<List<VocabularyReview>>(
  (ref) => ref.watch(vocabularyRepositoryProvider).getReviewHistory(),
);
