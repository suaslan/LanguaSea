import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../onboarding/data/profile_repository.dart';
import 'providers/writing_provider.dart';
import 'widgets/writing_colors.dart';

class WritingGrammarRuleScreen extends ConsumerWidget {
  const WritingGrammarRuleScreen({
    super.key,
    required this.submissionId,
    required this.correctionIndex,
  });

  final String submissionId;
  final int correctionIndex;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(myProfileProvider);
    final submissionAsync = ref.watch(writingSubmissionProvider(submissionId));

    return profileAsync.when(
      loading: () => _loadingScreen(),
      error: (error, stack) => _errorScreen(
        title: 'Kural açıklama dili yüklenemedi.',
        retry: () => ref.invalidate(myProfileProvider),
      ),
      data: (profile) {
        final isEnglish = profile.preferredLanguage == 'en';
        return Scaffold(
          backgroundColor: WritingColors.background,
          appBar: AppBar(
            backgroundColor: WritingColors.background,
            foregroundColor: WritingColors.primaryText,
            title: Text(isEnglish ? 'Grammar rule' : 'Dil bilgisi kuralı'),
          ),
          body: submissionAsync.when(
            loading: () => const Center(
              child: CircularProgressIndicator(color: WritingColors.accent),
            ),
            error: (error, stack) => _errorScreen(
              title: isEnglish
                  ? 'The writing feedback could not be loaded.'
                  : 'Yazma geri bildirimi yüklenemedi.',
              retry: () =>
                  ref.invalidate(writingSubmissionProvider(submissionId)),
            ),
            data: (submission) {
              final corrections = submission.feedback?.corrections ?? const [];
              if (correctionIndex < 0 ||
                  correctionIndex >= corrections.length) {
                return _emptyState(
                  isEnglish
                      ? 'This correction is no longer available.'
                      : 'Bu düzeltme artık mevcut değil.',
                );
              }

              final correction = corrections[correctionIndex];
              final explanation = correction.grammarExplanation;
              if (explanation == null) {
                return _emptyState(
                  isEnglish
                      ? 'No matching grammar explanation is available in the catalog.'
                      : 'Katalogda bu düzeltmeyle eşleşen bir gramer açıklaması yok.',
                );
              }

              final examples = explanation['examples'];
              return ListView(
                padding: const EdgeInsets.fromLTRB(22, 18, 22, 32),
                children: [
                  Text(
                    '${explanation['title'] ?? (isEnglish ? 'Grammar rule' : 'Dil bilgisi kuralı')}',
                    style: const TextStyle(
                      color: WritingColors.primaryText,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 22),
                  if (explanation['rule'] is String &&
                      (explanation['rule'] as String).isNotEmpty)
                    _section(
                      isEnglish ? 'Rule' : 'Kural',
                      explanation['rule'] as String,
                    ),
                  if (correction.explanation.isNotEmpty)
                    _section(
                      isEnglish ? 'Why this correction' : 'Düzeltme açıklaması',
                      correction.explanation,
                    ),
                  if (examples is List && examples.isNotEmpty)
                    _section(
                      isEnglish ? 'Examples' : 'Örnekler',
                      examples.map((value) => value.toString()).join('\n'),
                    ),
                  if (explanation['common_mistake'] is String &&
                      (explanation['common_mistake'] as String).isNotEmpty)
                    _section(
                      isEnglish ? 'Common mistake' : 'Yaygın hata',
                      explanation['common_mistake'] as String,
                    ),
                  _section(
                    isEnglish ? 'Your correction' : 'Yazındaki düzeltme',
                    '${correction.originalText} → ${correction.correctedText}',
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isEnglish
                        ? explanation['source'] == null
                              ? ''
                              : 'Source: ${explanation['source']}'
                        : explanation['source'] == null
                        ? ''
                        : 'Kaynak: ${explanation['source']}',
                    style: const TextStyle(
                      color: WritingColors.secondaryText,
                      fontSize: 12,
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget _loadingScreen() => const Scaffold(
    backgroundColor: WritingColors.background,
    body: Center(child: CircularProgressIndicator(color: WritingColors.accent)),
  );

  Widget _errorScreen({required String title, required VoidCallback retry}) =>
      Scaffold(
        backgroundColor: WritingColors.background,
        appBar: AppBar(
          backgroundColor: WritingColors.background,
          foregroundColor: WritingColors.primaryText,
          title: const Text('Writing'),
        ),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: const TextStyle(color: WritingColors.primaryText),
              ),
              TextButton(
                onPressed: retry,
                child: const Text('Retry / Yeniden dene'),
              ),
            ],
          ),
        ),
      );

  Widget _emptyState(String message) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: const TextStyle(color: WritingColors.secondaryText, height: 1.5),
      ),
    ),
  );

  Widget _section(String title, String content) => Container(
    margin: const EdgeInsets.only(bottom: 14),
    padding: const EdgeInsets.all(17),
    decoration: BoxDecoration(
      color: WritingColors.surface,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: WritingColors.accent,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          content,
          style: const TextStyle(color: WritingColors.primaryText, height: 1.5),
        ),
      ],
    ),
  );
}
