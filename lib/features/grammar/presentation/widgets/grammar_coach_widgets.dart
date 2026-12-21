import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../data/grammar_coach.dart';

class GrammarFocusCard extends StatelessWidget {
  const GrammarFocusCard({
    super.key,
    required this.topic,
    required this.mastery,
    required this.topics,
    required this.selectedTopic,
    required this.onTopicChanged,
  });

  final String? topic;
  final double? mastery;
  final List<String> topics;
  final String? selectedTopic;
  final ValueChanged<String?> onTopicChanged;

  @override
  Widget build(BuildContext context) {
    final percent = mastery == null ? null : (mastery! * 100).round();
    final dropdownValue =
        selectedTopic ?? (topics.contains(topic) ? topic : null);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.accent.withValues(alpha: .28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.my_location_rounded,
                color: AppColors.accent,
                size: 19,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'FOCUS AREA',
                  style: TextStyle(
                    color: AppColors.accent,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.1,
                  ),
                ),
              ),
              if (percent != null)
                Text(
                  '$percent%',
                  style: AppTypography.titleSmall.copyWith(
                    color: AppColors.ink,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(topic ?? 'Bir konu seç', style: AppTypography.title),
          const SizedBox(height: 13),
          Semantics(
            label: percent == null
                ? 'Ustalık verisi henüz yok'
                : 'Konu ustalığı yüzde $percent',
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: LinearProgressIndicator(
                value: mastery?.clamp(0, 1) ?? 0,
                minHeight: 8,
                backgroundColor: AppColors.track,
                color: AppColors.accent,
              ),
            ),
          ),
          const SizedBox(height: 17),
          if (topics.isNotEmpty) ...[
            const Text('Konuyu değiştir', style: AppTypography.caption),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              initialValue: dropdownValue,
              isExpanded: true,
              dropdownColor: AppColors.surfaceLight,
              decoration: InputDecoration(
                filled: true,
                fillColor: AppColors.canvas.withValues(alpha: .42),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 10,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.accent),
                ),
              ),
              style: AppTypography.body.copyWith(color: AppColors.ink),
              iconEnabledColor: AppColors.accent,
              items: topics
                  .map(
                    (item) => DropdownMenuItem(value: item, child: Text(item)),
                  )
                  .toList(),
              onChanged: onTopicChanged,
            ),
          ],
        ],
      ),
    );
  }
}

class GrammarExplanationCard extends StatelessWidget {
  const GrammarExplanationCard({super.key, required this.explanation});

  final GrammarExplanation explanation;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const GrammarSectionHeading(
        eyebrow: 'THE RULE',
        title: 'Understand the pattern',
        icon: Icons.auto_stories_rounded,
      ),
      const SizedBox(height: 13),
      _Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(explanation.title, style: AppTypography.title),
            const SizedBox(height: 9),
            Text(
              explanation.rule,
              style: AppTypography.body.copyWith(color: AppColors.inkMuted),
            ),
            if (explanation.examples.isNotEmpty) ...[
              const SizedBox(height: 18),
              for (final example in explanation.examples) ...[
                _ExampleLine(text: example),
                const SizedBox(height: 8),
              ],
            ],
            if (explanation.commonMistake.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: .08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.error.withValues(alpha: .24),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          color: AppColors.error,
                          size: 17,
                        ),
                        SizedBox(width: 7),
                        Text(
                          'COMMON MISTAKE',
                          style: TextStyle(
                            color: AppColors.error,
                            fontWeight: FontWeight.w700,
                            fontSize: 11,
                            letterSpacing: .7,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    Text(
                      explanation.commonMistake,
                      style: AppTypography.secondary.copyWith(
                        color: AppColors.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    ],
  );
}

class GrammarPracticeCard extends StatelessWidget {
  const GrammarPracticeCard({
    super.key,
    required this.question,
    required this.questionNumber,
    required this.questionCount,
    required this.selectedOption,
    required this.isUnknown,
    required this.busy,
    required this.error,
    required this.onOptionSelected,
    required this.onUnknownSelected,
    required this.onContinue,
    required this.onRetry,
    required this.isLastQuestion,
  });

  final PracticeQuestion question;
  final int questionNumber;
  final int questionCount;
  final int? selectedOption;
  final bool isUnknown;
  final bool busy;
  final String? error;
  final ValueChanged<int> onOptionSelected;
  final VoidCallback onUnknownSelected;
  final VoidCallback onContinue;
  final VoidCallback onRetry;
  final bool isLastQuestion;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      GrammarSectionHeading(
        eyebrow: 'PRACTICE',
        title: 'Apply what you know',
        icon: Icons.edit_note_rounded,
        trailing: '$questionNumber/$questionCount',
      ),
      const SizedBox(height: 13),
      _Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: LinearProgressIndicator(
                value: questionNumber / questionCount,
                minHeight: 5,
                backgroundColor: AppColors.track,
                color: AppColors.accent,
              ),
            ),
            const SizedBox(height: 17),
            Text(
              question.prompt,
              style: AppTypography.titleSmall.copyWith(fontSize: 18),
            ),
            const SizedBox(height: 14),
            for (var i = 0; i < question.options.length; i++) ...[
              _AnswerOption(
                index: i,
                text: question.options[i],
                selected: selectedOption == i,
                onTap: busy ? null : () => onOptionSelected(i),
              ),
              const SizedBox(height: 8),
            ],
            _AnswerOption(
              text: "I don't know",
              selected: isUnknown,
              isUnknown: true,
              onTap: busy ? null : onUnknownSelected,
            ),
            if (error != null) ...[
              const SizedBox(height: 12),
              Text(
                error!,
                style: AppTypography.secondary.copyWith(color: AppColors.error),
              ),
              TextButton.icon(
                onPressed: busy ? null : onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Tekrar dene'),
                style: TextButton.styleFrom(foregroundColor: AppColors.accent),
              ),
            ],
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: busy || (selectedOption == null && !isUnknown)
                    ? null
                    : onContinue,
                icon: busy
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.onAccent,
                        ),
                      )
                    : Icon(
                        isLastQuestion
                            ? Icons.send_rounded
                            : Icons.arrow_forward_rounded,
                      ),
                label: Text(
                  busy
                      ? 'Gönderiliyor…'
                      : isLastQuestion
                      ? 'Yanıtları gönder'
                      : 'Sonraki soru',
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: AppColors.onAccent,
                  disabledBackgroundColor: AppColors.surfaceLight,
                  disabledForegroundColor: AppColors.inkMuted,
                  minimumSize: const Size.fromHeight(50),
                ),
              ),
            ),
            const SizedBox(height: 9),
            Text(
              'Doğru yanıtlar ve açıklamalar gönderimden sonra gösterilir.',
              textAlign: TextAlign.center,
              style: AppTypography.caption.copyWith(color: AppColors.inkMuted),
            ),
          ],
        ),
      ),
    ],
  );
}

class GrammarResultsCard extends StatelessWidget {
  const GrammarResultsCard({
    super.key,
    required this.result,
    required this.questions,
    required this.onRetry,
  });

  final PracticeResult result;
  final List<PracticeQuestion> questions;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final mastery = result.mastery.firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const GrammarSectionHeading(
          eyebrow: 'EXPEDITION COMPLETE',
          title: 'Your practice results',
          icon: Icons.task_alt_rounded,
        ),
        const SizedBox(height: 13),
        _Panel(
          child: Column(
            children: [
              const Icon(
                Icons.sailing_rounded,
                size: 38,
                color: AppColors.accent,
              ),
              const SizedBox(height: 10),
              Text(
                '${result.correctCount}/${result.totalCount}',
                style: AppTypography.display.copyWith(color: AppColors.ink),
              ),
              const SizedBox(height: 3),
              Text(
                'correct answers',
                style: AppTypography.secondary.copyWith(
                  color: AppColors.inkMuted,
                ),
              ),
              if (mastery != null && mastery.enoughData) ...[
                const SizedBox(height: 17),
                const Divider(color: AppColors.border),
                const SizedBox(height: 9),
                Text(
                  'Güncel konu ustalığı',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.inkMuted,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${(mastery.mastery * 100).round()}%',
                  style: AppTypography.title.copyWith(color: AppColors.accent),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        for (var i = 0; i < questions.length; i++) ...[
          _QuestionFeedback(
            question: questions[i],
            result: result.results
                .where((r) => r.questionId == questions[i].id)
                .firstOrNull,
            number: i + 1,
          ),
          const SizedBox(height: 9),
        ],
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.replay_rounded),
            label: const Text('Yeniden dene'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.accent,
              side: const BorderSide(color: AppColors.accent),
              minimumSize: const Size.fromHeight(49),
            ),
          ),
        ),
      ],
    );
  }
}

class GrammarSuggestedTaskCard extends StatelessWidget {
  const GrammarSuggestedTaskCard({
    super.key,
    required this.task,
    required this.onTap,
  });

  final SuggestedTask task;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.surfaceLight,
    borderRadius: BorderRadius.circular(18),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.all(17),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const GrammarSectionHeading(
              eyebrow: 'SUGGESTED TASK',
              title: 'Take it into your writing',
              icon: Icons.edit_note_rounded,
            ),
            const SizedBox(height: 14),
            Text(
              task.title,
              style: AppTypography.titleSmall.copyWith(color: AppColors.ink),
            ),
            const SizedBox(height: 8),
            Text(
              '${task.level}  ·  ${task.minWords}–${task.maxWords} words',
              style: AppTypography.secondary.copyWith(
                color: AppColors.inkMuted,
              ),
            ),
            const SizedBox(height: 12),
            const Row(
              children: [
                Text(
                  'Open writing task',
                  style: TextStyle(
                    color: AppColors.accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(width: 5),
                Icon(
                  Icons.arrow_forward_rounded,
                  color: AppColors.accent,
                  size: 17,
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class GrammarInfoNotice extends StatelessWidget {
  const GrammarInfoNotice({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => _Panel(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppColors.accent, size: 21),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppTypography.titleSmall),
              const SizedBox(height: 5),
              Text(
                message,
                style: AppTypography.secondary.copyWith(
                  color: AppColors.inkMuted,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class GrammarCoachLoading extends StatelessWidget {
  const GrammarCoachLoading({super.key});

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
    children: const [
      _Skeleton(height: 56),
      SizedBox(height: 24),
      _Skeleton(height: 192),
      SizedBox(height: 22),
      _Skeleton(height: 230),
      SizedBox(height: 22),
      _Skeleton(height: 280),
    ],
  );
}

class GrammarCoachError extends StatelessWidget {
  const GrammarCoachError({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.waves_rounded, size: 42, color: AppColors.accent),
          const SizedBox(height: 13),
          Text(
            'Grammar Coach yüklenemedi',
            style: AppTypography.title,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'Bağlantını kontrol edip tekrar deneyebilirsin.',
            style: AppTypography.secondary.copyWith(color: AppColors.inkMuted),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 17),
          FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Tekrar dene'),
          ),
        ],
      ),
    ),
  );
}

class GrammarSectionHeading extends StatelessWidget {
  const GrammarSectionHeading({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.icon,
    this.trailing,
  });

  final String eyebrow;
  final String title;
  final IconData icon;
  final String? trailing;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, color: AppColors.accent, size: 21),
      const SizedBox(width: 9),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              eyebrow,
              style: AppTypography.caption.copyWith(
                color: AppColors.accent,
                letterSpacing: .85,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(title, style: AppTypography.titleSmall),
          ],
        ),
      ),
      if (trailing != null)
        Text(
          trailing!,
          style: AppTypography.fieldLabel.copyWith(color: AppColors.inkMuted),
        ),
    ],
  );
}

class _QuestionFeedback extends StatelessWidget {
  const _QuestionFeedback({
    required this.question,
    required this.result,
    required this.number,
  });

  final PracticeQuestion question;
  final PracticeQuestionResult? result;
  final int number;

  @override
  Widget build(BuildContext context) {
    final correct = result?.isCorrect ?? false;
    final color = correct ? AppColors.accent : AppColors.error;
    final correctText =
        result != null && result!.correctOption < question.options.length
        ? question.options[result!.correctOption]
        : null;
    return _Panel(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                correct ? Icons.check_circle_rounded : Icons.cancel_rounded,
                color: color,
                size: 19,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Question $number',
                  style: AppTypography.fieldLabel.copyWith(color: color),
                ),
              ),
              Text(
                result == null
                    ? 'Yanıt bulunamadı'
                    : correct
                    ? 'Doğru'
                    : 'Yanlış',
                style: AppTypography.caption.copyWith(color: color),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            question.prompt,
            style: AppTypography.secondary.copyWith(color: AppColors.ink),
          ),
          if (correctText != null) ...[
            const SizedBox(height: 7),
            Text(
              'Doğru yanıt: $correctText',
              style: AppTypography.caption.copyWith(color: AppColors.accent),
            ),
          ],
          if (result?.explanation case final explanation?
              when explanation.isNotEmpty) ...[
            const SizedBox(height: 5),
            Text(
              explanation,
              style: AppTypography.caption.copyWith(color: AppColors.inkMuted),
            ),
          ],
        ],
      ),
    );
  }
}

class _ExampleLine extends StatelessWidget {
  const _ExampleLine({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Icon(Icons.check_rounded, size: 17, color: AppColors.accent),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          text,
          style: AppTypography.secondary.copyWith(color: AppColors.ink),
        ),
      ),
    ],
  );
}

class _AnswerOption extends StatelessWidget {
  const _AnswerOption({
    required this.text,
    required this.selected,
    required this.onTap,
    this.index,
    this.isUnknown = false,
  });

  final int? index;
  final String text;
  final bool selected;
  final bool isUnknown;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.accent : AppColors.inkMuted;
    return Material(
      color: selected
          ? AppColors.accent.withValues(alpha: .1)
          : AppColors.canvas.withValues(alpha: .42),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? AppColors.accent : AppColors.border,
            ),
          ),
          child: Row(
            children: [
              Icon(
                isUnknown
                    ? Icons.help_outline_rounded
                    : selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                size: 19,
                color: color,
              ),
              if (index != null) ...[
                const SizedBox(width: 9),
                Text(
                  '${String.fromCharCode(65 + index!)}.',
                  style: AppTypography.fieldLabel.copyWith(color: color),
                ),
              ],
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  text,
                  style: AppTypography.secondary.copyWith(color: AppColors.ink),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.child, this.padding = const EdgeInsets.all(17)});

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(17),
      border: Border.all(color: AppColors.border),
    ),
    child: child,
  );
}

class _Skeleton extends StatelessWidget {
  const _Skeleton({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) => Container(
    height: height,
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.border),
    ),
    child: Padding(
      padding: const EdgeInsets.all(17),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _shimmer(width: 130, height: 14),
          _shimmer(width: double.infinity, height: 18),
          _shimmer(width: 190, height: 13),
          _shimmer(width: double.infinity, height: 42),
        ],
      ),
    ),
  );

  Widget _shimmer({required double width, required double height}) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: AppColors.surfaceLight,
      borderRadius: BorderRadius.circular(7),
    ),
  );
}
