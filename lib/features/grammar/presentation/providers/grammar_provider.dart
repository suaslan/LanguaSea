import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/grammar_coach.dart';
import '../../data/grammar_repository.dart';

/// Grammar Coach sayfası. Konu null ise backend en zayıf konuyu seçer.
/// Kullanım: ref.watch(grammarCoachProvider(null)) ya da ref.watch(grammarCoachProvider('past simple'))
final grammarCoachProvider = FutureProvider.family<GrammarCoach, String?>((
  ref,
  topic,
) {
  return ref.watch(grammarRepositoryProvider).getCoach(topic: topic);
});
