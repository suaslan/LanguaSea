import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../data/writing_submission.dart';
import 'writing_colors.dart';

class WritingFeedbackCard extends StatelessWidget {
  const WritingFeedbackCard({
    super.key,
    required this.feedback,
    required this.submissionId,
  });

  final WritingFeedback feedback;
  final String submissionId;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: WritingColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: WritingColors.accent.withValues(alpha: .18),
            ),
          ),
          child: Text(
            feedback.overallFeedback,
            style: const TextStyle(
              color: WritingColors.primaryText,
              height: 1.55,
              fontSize: 14,
            ),
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'Yazma puanları',
          style: TextStyle(
            color: WritingColors.primaryText,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 12),
        _score('Dil bilgisi', feedback.grammarScore),
        _score('Kelime kullanımı', feedback.vocabularyScore),
        if (feedback.spellingPunctuationScore case final score?)
          _score('Yazım ve noktalama', score),
        if (feedback.sentenceStructureScore case final score?)
          _score('Cümle yapısı', score),
        _score('Tutarlılık', feedback.coherenceScore),
        if (feedback.taskCompletionScore case final score?)
          _score('Görevi tamamlama', score),
        if (feedback.corrections.isNotEmpty) ...[
          const SizedBox(height: 12),
          _sectionTitle('Düzeltmeler'),
          const SizedBox(height: 8),
          for (final correction in feedback.corrections)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 9),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: WritingColors.surface,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    correction.originalText,
                    style: const TextStyle(color: Color(0xFFFFC58A)),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    correction.correctedText,
                    style: const TextStyle(
                      color: WritingColors.accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    correction.explanation,
                    style: const TextStyle(
                      color: WritingColors.secondaryText,
                      height: 1.4,
                    ),
                  ),
                  if (correction.naturalAlternative.isNotEmpty) ...[
                    const SizedBox(height: 9),
                    Text(
                      'Daha doğal: ${correction.naturalAlternative}',
                      style: const TextStyle(
                        color: WritingColors.accent,
                        height: 1.4,
                      ),
                    ),
                  ],
                  if (correction.grammarTopic?.isNotEmpty ?? false)
                    TextButton.icon(
                      onPressed: () => context.push(
                        Uri(
                          path: AppRoutes.grammarCoach,
                          queryParameters: {'topic': correction.grammarTopic!},
                        ).toString(),
                      ),
                      icon: const Icon(Icons.school_outlined, size: 18),
                      label: const Text('Bu konuyu çalış'),
                      style: TextButton.styleFrom(
                        foregroundColor: WritingColors.accent,
                      ),
                    ),
                  if (correction.hasCatalogRule) ...[
                    const SizedBox(height: 9),
                    Material(
                      color: Colors.transparent,
                      child: ListTile(
                        title: const Text(
                          'İlgili kuralı gör',
                          style: TextStyle(
                            color: WritingColors.primaryText,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle:
                            correction.grammarExplanation?['title'] == null
                            ? null
                            : Text(
                                '${correction.grammarExplanation!['title']}',
                                style: const TextStyle(
                                  color: WritingColors.secondaryText,
                                ),
                              ),
                        trailing: const Icon(
                          Icons.chevron_right_rounded,
                          color: WritingColors.accent,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        onTap: () => context.push(
                          AppRoutes.writingGrammarRulePath(
                            submissionId,
                            feedback.corrections.indexOf(correction),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
        ],
        _listSection('Güçlü yanlar', feedback.strengths),
        _listSection('Gelişim alanları', feedback.improvementAreas),
        if (feedback.improvedVersion.isNotEmpty) ...[
          const SizedBox(height: 14),
          _sectionTitle('Düzenlenmiş örnek metin'),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: WritingColors.surface,
              borderRadius: BorderRadius.circular(15),
            ),
            child: Text(
              feedback.improvedVersion,
              style: const TextStyle(
                color: WritingColors.primaryText,
                height: 1.6,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _score(String label, int value) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(color: WritingColors.secondaryText),
              ),
            ),
            Text(
              value < 40
                  ? 'Geliştirilmeli'
                  : value < 70
                  ? 'Gelişiyor'
                  : value < 85
                  ? 'İyi'
                  : 'Çok iyi',
              style: const TextStyle(
                color: WritingColors.accent,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        LinearProgressIndicator(
          value: value / 100,
          minHeight: 6,
          borderRadius: BorderRadius.circular(8),
          backgroundColor: WritingColors.background,
          color: WritingColors.accent,
        ),
      ],
    ),
  );

  Widget _listSection(String title, List<String> items) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(title),
          const SizedBox(height: 8),
          for (final item in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.check_circle_outline_rounded,
                    color: WritingColors.accent,
                    size: 17,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      item,
                      style: const TextStyle(
                        color: WritingColors.secondaryText,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) => Text(
    title,
    style: const TextStyle(
      color: WritingColors.primaryText,
      fontSize: 16,
      fontWeight: FontWeight.w700,
    ),
  );
}
