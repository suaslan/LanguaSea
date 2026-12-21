import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../grammar/data/grammar_coach.dart';
import '../../grammar/presentation/widgets/grammar_coach_widgets.dart';
import '../../onboarding/data/profile_repository.dart';
import '../../plan/presentation/providers/daily_plan_provider.dart';
import '../../progress/presentation/providers/progress_provider.dart';
import '../data/reading_repository.dart';

class ReadingScreen extends ConsumerStatefulWidget {
  const ReadingScreen({super.key});

  @override
  ConsumerState<ReadingScreen> createState() => _ReadingScreenState();
}

class _ReadingScreenState extends ConsumerState<ReadingScreen> {
  final List<PracticeAnswer> _answers = [];
  PracticeResult? _result;
  int? _selected;
  bool _unknown = false;
  bool _busy = false;
  String? _error;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.canvas,
    appBar: AppBar(title: const Text('Okuma')),
    body: SafeArea(
      child: ref
          .watch(readingPracticeProvider)
          .when(
            skipLoadingOnRefresh: false,
            loading: () => const GrammarCoachLoading(),
            error: (_, _) => Center(
              child: TextButton.icon(
                onPressed: () => ref.invalidate(readingPracticeProvider),
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Metin yüklenemedi. Tekrar dene'),
              ),
            ),
            data: _content,
          ),
    ),
  );

  Widget _content(ReadingPractice practice) {
    final questions = practice.questions;
    if (practice.body == null || questions.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            practice.message ?? 'Henüz okuma metni yok.',
            style: AppTypography.body,
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 36),
      children: [
        Text(practice.title ?? '', style: AppTypography.title),
        const SizedBox(height: 12),
        Text(practice.body!, style: AppTypography.body),
        const SizedBox(height: 28),
        if (_result == null)
          _question(questions)
        else ...[
          GrammarResultsCard(
            result: _result!,
            questions: questions,
            onRetry: () => setState(_reset),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () {
              setState(_reset);
              ref.invalidate(readingPracticeProvider);
            },
            child: const Text('Yeni metin'),
          ),
        ],
      ],
    );
  }

  Widget _question(List<PracticeQuestion> questions) {
    final question = questions[_answers.length];
    final isLast = _answers.length == questions.length - 1;
    final answer = PracticeAnswer(
      questionId: question.id,
      selectedOption: _unknown ? null : _selected,
    );
    return GrammarPracticeCard(
      question: question,
      questionNumber: _answers.length + 1,
      questionCount: questions.length,
      selectedOption: _selected,
      isUnknown: _unknown,
      busy: _busy,
      error: _error,
      isLastQuestion: isLast,
      onOptionSelected: (index) => setState(() {
        _selected = index;
        _unknown = false;
      }),
      onUnknownSelected: () => setState(() {
        _selected = null;
        _unknown = true;
      }),
      onContinue: () => isLast
          ? _submit([..._answers, answer])
          : setState(() {
              _answers.add(answer);
              _selected = null;
              _unknown = false;
            }),
      onRetry: () => _submit([..._answers, answer]),
    );
  }

  Future<void> _submit(List<PracticeAnswer> answers) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final (result, newLevel) = await ref
          .read(readingRepositoryProvider)
          .submit(answers);
      if (!mounted) return;
      ref.invalidate(myProfileProvider);
      ref.invalidate(progressReportProvider);
      ref.invalidate(dailyPlanProvider);
      setState(() {
        _result = result;
        _busy = false;
      });
      if (newLevel != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Tebrikler! Okuma seviyen: $newLevel')),
        );
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Yanıtlar gönderilemedi. Lütfen tekrar dene.';
      });
    }
  }

  void _reset() {
    _answers.clear();
    _result = null;
    _selected = null;
    _unknown = false;
    _error = null;
  }
}
