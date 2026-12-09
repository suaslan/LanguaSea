import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/writing_submission.dart';
import 'providers/writing_provider.dart';
import 'widgets/writing_colors.dart';
import 'widgets/writing_feedback_card.dart';

class WritingResultScreen extends ConsumerWidget {
  const WritingResultScreen({super.key, required this.submissionId});

  final String submissionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final submissionAsync = ref.watch(writingSubmissionProvider(submissionId));
    return Scaffold(
      backgroundColor: WritingColors.background,
      appBar: AppBar(
        backgroundColor: WritingColors.background,
        foregroundColor: WritingColors.primaryText,
        title: const Text('Writing geri bildirimi'),
      ),
      body: submissionAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: WritingColors.accent),
        ),
        error: (error, stack) => _message('Yazma geri bildirimi yüklenemedi.'),
        data: (submission) => ListView(
          padding: const EdgeInsets.fromLTRB(22, 16, 22, 32),
          children: [
            if (submission.task != null)
              Row(
                children: [
                  _badge(submission.task!.level),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      submission.task!.title,
                      style: const TextStyle(
                        color: WritingColors.secondaryText,
                      ),
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 17),
            const Text(
              'Yazma değerlendirmen',
              style: TextStyle(
                color: WritingColors.primaryText,
                fontSize: 26,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              '${submission.wordCount} kelime - ${_statusLabel(submission)}',
              style: const TextStyle(color: WritingColors.secondaryText),
            ),
            const SizedBox(height: 20),
            if (submission.feedback case final feedback?)
              WritingFeedbackCard(
                feedback: feedback,
                submissionId: submission.id,
              )
            else if (submission.isLegacy)
              _legacyDetails(submission)
            else
              _message(
                submission.status == 'submitted'
                    ? 'Yazın kaydedildi. Geri bildirim henüz hazır değil.'
                    : 'Bu yazı henüz değerlendirilmedi.',
              ),
          ],
        ),
      ),
    );
  }

  Widget _badge(String level) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: WritingColors.accent.withValues(alpha: .12),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(
      level,
      style: const TextStyle(
        color: WritingColors.accent,
        fontWeight: FontWeight.w800,
      ),
    ),
  );

  String _statusLabel(WritingSubmission submission) {
    if (submission.isLegacy) return 'Arşiv kaydı';
    return switch (submission.status) {
      'draft' => 'Taslak',
      'submitted' => 'Gönderildi',
      'evaluated' => 'Değerlendirildi',
      _ => 'Durum bilgisi yok',
    };
  }

  Widget _legacyDetails(WritingSubmission submission) {
    final legacyFeedback = submission.legacyFeedback;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _message(
          'Bu eski yazı kaydı değiştirilemez veya yeniden değerlendirilemez. '
          'Arşivdeki puanlar özgün 1–5 ölçeğinde gösterilir.',
        ),
        if (legacyFeedback != null) ...[
          const SizedBox(height: 14),
          for (final entry in legacyFeedback.entries)
            if (entry.key.endsWith('_score') && entry.value is num)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  '${entry.key.replaceAll('_', ' ')}: ${entry.value} / 5',
                  style: const TextStyle(color: WritingColors.secondaryText),
                ),
              ),
          if (legacyFeedback['overall_comment'] is String &&
              (legacyFeedback['overall_comment'] as String).isNotEmpty)
            _message(legacyFeedback['overall_comment'] as String),
        ],
        if (submission.legacyErrors.isNotEmpty) ...[
          const SizedBox(height: 18),
          const Text(
            'Arşivdeki düzeltmeler',
            style: TextStyle(
              color: WritingColors.primaryText,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          for (final error in submission.legacyErrors)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: WritingColors.surface,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    error.original,
                    style: const TextStyle(color: Color(0xFFFFC58A)),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    error.correction,
                    style: const TextStyle(color: WritingColors.accent),
                  ),
                  if (error.explanation.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      error.explanation,
                      style: const TextStyle(
                        color: WritingColors.secondaryText,
                      ),
                    ),
                  ],
                  if (error.alternative != null &&
                      error.alternative!.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      error.alternative!,
                      style: const TextStyle(
                        color: WritingColors.secondaryText,
                      ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ],
    );
  }

  Widget _message(String message) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: WritingColors.surface,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Text(
      message,
      style: const TextStyle(color: WritingColors.secondaryText, height: 1.5),
    ),
  );
}
