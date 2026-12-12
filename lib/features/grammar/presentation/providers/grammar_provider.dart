import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/grammar_coach.dart';
import '../../data/grammar_repository.dart';

final grammarCoachProvider = FutureProvider.family<GrammarCoach, String?>((
  ref,
  topic,
) {
  return ref.watch(grammarRepositoryProvider).getCoach(topic: topic);
});
