import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'providers/vocabulary_provider.dart';
import 'vocabulary_screen.dart';

class VocabularyHistoryScreen extends ConsumerWidget {
  const VocabularyHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(vocabularyReviewHistoryProvider);
    return Scaffold(
      backgroundColor: VocabularyColors.background,
      appBar: AppBar(
        backgroundColor: VocabularyColors.background,
        foregroundColor: VocabularyColors.primaryText,
        title: const Text('Tekrar geçmişi'),
      ),
      body: history.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: VocabularyColors.accent),
        ),
        error: (error, stack) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Tekrar geçmişi yüklenemedi.',
                style: TextStyle(color: VocabularyColors.primaryText),
              ),
              TextButton(
                onPressed: () =>
                    ref.invalidate(vocabularyReviewHistoryProvider),
                child: const Text('Tekrar dene'),
              ),
            ],
          ),
        ),
        data: (items) => items.isEmpty
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Henüz tekrar geçmişi bulunmuyor.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: VocabularyColors.secondaryText),
                  ),
                ),
              )
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                itemCount: items.length,
                separatorBuilder: (context, index) => const SizedBox(height: 9),
                itemBuilder: (context, index) {
                  final review = items[index];
                  return Container(
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      color: VocabularyColors.surface,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.history_rounded,
                          color: VocabularyColors.accent,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                review.word,
                                style: const TextStyle(
                                  color: VocabularyColors.primaryText,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${_resultLabel(review.result)} · '
                                'Adım ${review.stepBefore} → ${review.stepAfter}',
                                style: const TextStyle(
                                  color: VocabularyColors.secondaryText,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _formatDate(review.reviewedAt),
                                style: const TextStyle(
                                  color: VocabularyColors.secondaryText,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
      ),
    );
  }
}

String _resultLabel(String result) => switch (result) {
  'forgot' => 'Hatırlamadım',
  'hard' => 'Zorlandım',
  'easy' => 'Kolay',
  _ => result,
};

String _formatDate(DateTime value) {
  final local = value.toLocal();
  final day = local.day.toString().padLeft(2, '0');
  final month = local.month.toString().padLeft(2, '0');
  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  return '$day.$month.${local.year} $hour:$minute';
}
