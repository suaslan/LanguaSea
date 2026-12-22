import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../plan/presentation/providers/daily_plan_provider.dart';
import '../../progress/presentation/providers/progress_provider.dart';
import '../../onboarding/data/profile_repository.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../data/grammar_coach.dart';
import '../data/grammar_repository.dart';
import 'providers/grammar_provider.dart';
import 'widgets/grammar_coach_widgets.dart';

class GrammarCoachScreen extends ConsumerStatefulWidget {
  const GrammarCoachScreen({super.key, this.initialTopic});

  final String? initialTopic;

  @override
  ConsumerState<GrammarCoachScreen> createState() => _GrammarCoachScreenState();
}

class _GrammarCoachScreenState extends ConsumerState<GrammarCoachScreen> {
  String? _selectedTopic;
  final List<PracticeAnswer> _answers = [];
  PracticeResult? _result;
  bool _unknown = false;
  int? _selectedOption;
  bool _submitting = false;
  String? _submitError;

  @override
  void initState() {
    super.initState();
    _selectedTopic = widget.initialTopic;
  }

  @override
  Widget build(BuildContext context) {
    final coachAsync = ref.watch(grammarCoachProvider(_selectedTopic));
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        child: coachAsync.when(
          loading: () => const GrammarCoachLoading(),
          error: (error, stack) => GrammarCoachError(
            onRetry: () => ref.invalidate(grammarCoachProvider(_selectedTopic)),
          ),
          data: (coach) => _content(coach),
        ),
      ),
    );
  }

  Widget _content(GrammarCoach coach) {
    final enoughMastery = coach.mastery?.enoughData ?? false;
    final topic = coach.topic ?? coach.weakTopics.firstOrNull;
    final availableQuestions = coach.questions.take(5).toList();
    final isComplete = _result != null;
    final hasPractice = availableQuestions.isNotEmpty;

    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 36),
          sliver: SliverList.list(
            children: [
              _header(),
              const SizedBox(height: 24),
              GrammarFocusCard(
                topic: topic,
                mastery: enoughMastery ? coach.mastery!.mastery : null,
                topics: coach.topics,
                selectedTopic: _selectedTopic,
                onTopicChanged: _changeTopic,
              ),
              if (!coach.hasEnoughData || !enoughMastery) ...[
                const SizedBox(height: 16),
                GrammarInfoNotice(
                  icon: Icons.insights_outlined,
                  title: 'Daha fazla çalışma verisi gerekli',
                  message: coach.message ?? 'Ustalık düzeyini göstermek için biraz daha alıştırma verisi gerekiyor.',
                ),
              ],
              if (coach.hasEnoughData && coach.explanation != null) ...[
                const SizedBox(height: 28),
                GrammarExplanationCard(explanation: coach.explanation!),
              ] else if (coach.hasEnoughData &&
                  coach.explanation == null &&
                  coach.message != null) ...[
                const SizedBox(height: 16),
                GrammarInfoNotice(
                  icon: Icons.menu_book_outlined,
                  title: 'Konu anlatımı',
                  message: coach.message!,
                ),
              ],
              if (hasPractice && coach.hasEnoughData) ...[
                const SizedBox(height: 28),
                if (isComplete)
                  _results(availableQuestions)
                else
                  _practice(availableQuestions),
              ],
              if (coach.suggestedTask != null) ...[
                const SizedBox(height: 28),
                GrammarSuggestedTaskCard(
                  task: coach.suggestedTask!,
                  onTap: () => context.push(
                    AppRoutes.writingTaskPath(coach.suggestedTask!.id),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _header() => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      IconButton.filledTonal(
        tooltip: 'Geri',
        onPressed: () => context.pop(),
        style: IconButton.styleFrom(
          foregroundColor: AppColors.ink,
          backgroundColor: AppColors.surface,
          minimumSize: const Size(48, 48),
        ),
        icon: const Icon(Icons.arrow_back_rounded),
      ),
      const SizedBox(width: 12),
      const Expanded(
        child: Padding(
          padding: EdgeInsets.only(top: 2),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Grammar Coach', style: AppTypography.title),
              SizedBox(height: 4),
              Text(
                'Dil bilgini birlikte güçlendirelim.',
                style: AppTypography.secondary,
              ),
            ],
          ),
        ),
      ),
      const SizedBox(width: 8),
      Container(
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          color: AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(15),
        ),
        child: const Icon(Icons.scuba_diving_rounded, color: AppColors.accent),
      ),
    ],
  );

  Widget _practice(List<PracticeQuestion> questions) {
    final question = questions[_answers.length];
    final lastQuestion = _answers.length == questions.length - 1;
    return GrammarPracticeCard(
      question: question,
      questionNumber: _answers.length + 1,
      questionCount: questions.length,
      selectedOption: _selectedOption,
      isUnknown: _unknown,
      busy: _submitting,
      error: _submitError,
      onOptionSelected: (index) => setState(() {
        _selectedOption = index;
        _unknown = false;
      }),
      onUnknownSelected: () => setState(() {
        _selectedOption = null;
        _unknown = true;
      }),
      onContinue: () =>
          lastQuestion ? _submit(questions) : _saveAndAdvance(question),
      onRetry: () => _submit(questions),
      isLastQuestion: lastQuestion,
    );
  }

  Widget _results(List<PracticeQuestion> questions) => GrammarResultsCard(
    result: _result!,
    questions: questions,
    onRetry: _restart,
  );

  void _changeTopic(String? topic) {
    if (topic == null || topic == _selectedTopic) return;
    setState(() {
      _selectedTopic = topic;
      _resetPractice();
    });
  }

  void _saveAndAdvance(PracticeQuestion question) {
    setState(() {
      _answers.add(
        PracticeAnswer(
          questionId: question.id,
          selectedOption: _unknown ? null : _selectedOption,
        ),
      );
      _selectedOption = null;
      _unknown = false;
      _submitError = null;
    });
  }

  Future<void> _submit(List<PracticeQuestion> questions) async {
    final last = questions.last;
    final answers = [
      ..._answers,
      PracticeAnswer(
        questionId: last.id,
        selectedOption: _unknown ? null : _selectedOption,
      ),
    ];
    setState(() {
      _submitting = true;
      _submitError = null;
    });
    try {
      final result = await ref
          .read(grammarRepositoryProvider)
          .submitPractice(answers);
      if (!mounted) return;
      ref.invalidate(myProfileProvider);
      ref.invalidate(progressReportProvider);
      ref.invalidate(dailyPlanProvider);
      if (!mounted) return;
      setState(() {
        _answers
          ..clear()
          ..addAll(answers);
        _result = result;
        _submitting = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _submitError = 'Yanıtlar gönderilemedi. Lütfen tekrar dene.';
      });
    }
  }

  void _restart() => setState(_resetPractice);

  void _resetPractice() {
    _answers.clear();
    _result = null;
    _selectedOption = null;
    _unknown = false;
    _submitError = null;
  }
}
