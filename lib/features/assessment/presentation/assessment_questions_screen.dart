import 'package:material_ui/material_ui.dart';

import '../../../core/network/friendly_error.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../onboarding/data/profile_repository.dart';
import '../data/assessment_repository.dart';

class AssessmentQuestionsScreen extends ConsumerStatefulWidget {
  const AssessmentQuestionsScreen({super.key, required this.sessionId});

  final String sessionId;

  @override
  ConsumerState<AssessmentQuestionsScreen> createState() =>
      _AssessmentQuestionsScreenState();
}

class _AssessmentQuestionsScreenState
    extends ConsumerState<AssessmentQuestionsScreen> {
  static const Color background = Color(0xFF071B26);
  static const Color surface = Color(0xFF102D3A);
  static const Color accent = Color(0xFF76D9D4);
  static const Color primaryText = Color(0xFFE8F5F4);
  static const Color secondaryText = Color(0xFFA4C4CA);

  List<Map<String, dynamic>> _questions = [];
  Map<int, Map<String, dynamic>> _passages = {};
  final Map<int, int?> _answers = {};
  final Map<int, int> _responseTimes = {};
  final Map<int, Map<String, dynamic>> _pendingAnswerSaves = {};
  final Set<int> _failedAnswerIds = {};
  Future<void> _answerSaveQueue = Future<void>.value();

  int _currentIndex = 0;
  DateTime _questionStartedAt = DateTime.now();

  bool _isLoading = true;
  bool _isFinishing = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadQuestions();
  }

  Future<void> _loadQuestions() async {
    try {
      final repository = ref.read(assessmentRepositoryProvider);
      final data = await repository.getQuestions(widget.sessionId);

      final questionList = (data['questions'] as List<dynamic>? ?? [])
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();

      final passageList = (data['passages'] as List<dynamic>? ?? []).map(
        (item) => Map<String, dynamic>.from(item as Map),
      );

      if (questionList.isEmpty) {
        throw Exception('Test için henüz soru bulunamadı.');
      }

      if (!mounted) return;

      setState(() {
        _questions = questionList;
        _passages = {
          for (final passage in passageList)
            (passage['id'] as num).toInt(): passage,
        };
        _isLoading = false;
        _questionStartedAt = DateTime.now();
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = friendlyError(e);
        _isLoading = false;
      });
    }
  }

  Map<String, dynamic> get _currentQuestion => _questions[_currentIndex];

  int get _currentQuestionId => (_currentQuestion['id'] as num).toInt();

  List<dynamic> get _currentOptions =>
      _currentQuestion['options'] as List<dynamic>? ?? [];

  String? get _currentSkill {
    final skill = _currentQuestion['skill']?.toString();
    if (skill == null) return null;

    switch (skill) {
      case 'grammar':
        return 'Grammar';
      case 'vocabulary':
        return 'Vocabulary';
      case 'reading':
        return 'Reading';
      default:
        return skill;
    }
  }

  Map<String, dynamic>? get _currentPassage {
    final passageId = _currentQuestion['passage_id'];
    if (passageId == null) return null;

    return _passages[(passageId as num).toInt()];
  }

  void _recordAnswer(int? selectedOption) {
    final elapsed = DateTime.now()
        .difference(_questionStartedAt)
        .inMilliseconds;

    setState(() {
      _answers[_currentQuestionId] = selectedOption;
      _responseTimes[_currentQuestionId] = elapsed;
    });

    final questionId = _currentQuestionId;
    _pendingAnswerSaves[questionId] = {
      'question_id': questionId,
      'selected_option': selectedOption,
      'response_time_ms': elapsed,
    };
    _queueAnswerSaves();
  }

  void _queueAnswerSaves() {
    _answerSaveQueue = _answerSaveQueue.then((_) async {
      while (_pendingAnswerSaves.isNotEmpty) {
        final batch = Map<int, Map<String, dynamic>>.from(_pendingAnswerSaves);
        _pendingAnswerSaves.clear();
        try {
          await ref
              .read(assessmentRepositoryProvider)
              .saveAnswers(widget.sessionId, batch.values.toList());
          _failedAnswerIds.removeAll(batch.keys);
        } catch (_) {
          _failedAnswerIds.addAll(batch.keys);
        }
      }
    });
  }

  void _goToQuestion(int index) {
    if (index < 0 || index >= _questions.length) return;

    setState(() {
      _currentIndex = index;
      _questionStartedAt = DateTime.now();
    });
  }

  Future<void> _finishAssessment() async {
    if (_isFinishing) return;

    final shouldFinish = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: surface,
        title: const Text(
          'Testi tamamla',
          style: TextStyle(color: primaryText),
        ),
        content: Text(
          '${_questions.length} soruluk testini tamamlamak istiyor musun? '
          'Cevaplamadığın sorular yanlış olarak değerlendirilecektir.',
          style: const TextStyle(color: secondaryText),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Teste dön'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Testi bitir'),
          ),
        ],
      ),
    );

    if (shouldFinish != true || !mounted) return;

    setState(() {
      _isFinishing = true;
    });

    try {
      final repository = ref.read(assessmentRepositoryProvider);

      final answers = _questions.map((question) {
        final questionId = (question['id'] as num).toInt();

        return <String, dynamic>{
          'question_id': questionId,
          'selected_option': _answers[questionId],
          'response_time_ms': _responseTimes[questionId] ?? 0,
        };
      }).toList();

      await _answerSaveQueue;
      // Retry failures and send a final idempotent snapshot before finishing.
      await repository.saveAnswers(widget.sessionId, answers);
      _failedAnswerIds.clear();
      final result = await repository.finishAssessment(widget.sessionId);

      if (!mounted) return;
      ref.invalidate(myProfileProvider);
      context.go(AppRoutes.assessmentResult, extra: result);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isFinishing = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Test tamamlanamadı. ${friendlyError(e)}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: background,
        body: Center(child: CircularProgressIndicator(color: accent)),
      );
    }

    if (_error != null) {
      return Scaffold(
        backgroundColor: background,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, color: accent, size: 42),
                const SizedBox(height: 16),
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: primaryText),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      _isLoading = true;
                      _error = null;
                    });
                    _loadQuestions();
                  },
                  child: const Text('Tekrar dene'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final question = _currentQuestion;
    final selectedOption = _answers[_currentQuestionId];
    final passage = _currentPassage;
    final progress = (_currentIndex + 1) / _questions.length;

    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        onPressed: () => context.pop(),
                        icon: const Icon(Icons.close, color: primaryText),
                      ),
                      Text(
                        '${_currentIndex + 1} / ${_questions.length}',
                        style: const TextStyle(
                          color: primaryText,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        _currentSkill ?? '',
                        style: const TextStyle(
                          color: accent,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 7,
                      backgroundColor: surface,
                      valueColor: const AlwaysStoppedAnimation<Color>(accent),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                children: [
                  if (passage != null) ...[
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: surface,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            passage['title']?.toString() ?? 'Reading',
                            style: const TextStyle(
                              color: accent,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            passage['body']?.toString() ?? '',
                            style: const TextStyle(
                              color: primaryText,
                              height: 1.7,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                  Text(
                    'Soru ${_currentIndex + 1}',
                    style: const TextStyle(
                      color: accent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    question['prompt']?.toString() ?? '',
                    style: const TextStyle(
                      color: primaryText,
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 28),
                  ...List.generate(_currentOptions.length, (index) {
                    final isSelected = selectedOption == index;

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: InkWell(
                        onTap: () => _recordAnswer(index),
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.all(17),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? accent.withValues(alpha: 0.15)
                                : surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isSelected ? accent : Colors.white12,
                              width: isSelected ? 1.5 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 30,
                                height: 30,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: isSelected ? accent : secondaryText,
                                  ),
                                ),
                                child: Text(
                                  String.fromCharCode(65 + index),
                                  style: TextStyle(
                                    color: isSelected ? accent : primaryText,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Text(
                                  _optionText(_currentOptions[index]),
                                  style: const TextStyle(
                                    color: primaryText,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                              if (isSelected)
                                const Icon(Icons.check_circle, color: accent),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 4),
                  TextButton(
                    onPressed: () => _recordAnswer(null),
                    child: Text(
                      selectedOption == null
                          ? 'Bilmiyorum • Seçildi'
                          : 'Bilmiyorum',
                      style: const TextStyle(color: secondaryText),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _currentIndex == 0
                          ? null
                          : () => _goToQuestion(_currentIndex - 1),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: primaryText,
                        side: const BorderSide(color: secondaryText),
                        minimumSize: const Size.fromHeight(52),
                      ),
                      child: const Text('Önceki'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _isFinishing
                          ? null
                          : _currentIndex == _questions.length - 1
                          ? _finishAssessment
                          : () => _goToQuestion(_currentIndex + 1),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: accent,
                        foregroundColor: background,
                        minimumSize: const Size.fromHeight(52),
                      ),
                      child: _isFinishing
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(
                              _currentIndex == _questions.length - 1
                                  ? 'Testi tamamla'
                                  : 'Sonraki',
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _optionText(dynamic option) {
    if (option is Map) {
      return option['text']?.toString() ??
          option['label']?.toString() ??
          option.toString();
    }

    return option.toString();
  }
}
