import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/network/friendly_error.dart';

import '../../plan/presentation/providers/daily_plan_provider.dart';
import '../../progress/presentation/providers/progress_provider.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../onboarding/data/profile_repository.dart';
import '../data/writing_repository.dart';
import '../data/writing_submission.dart';
import '../data/writing_task.dart';
import 'providers/writing_provider.dart';
import 'widgets/writing_colors.dart';
import 'widgets/writing_editor.dart';

class WritingTaskDetailScreen extends ConsumerWidget {
  const WritingTaskDetailScreen({
    super.key,
    required this.taskId,
    this.submissionId,
  });

  final int taskId;
  final String? submissionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final taskAsync = ref.watch(writingTaskDetailProvider(taskId));
    return Scaffold(
      backgroundColor: WritingColors.background,
      appBar: AppBar(
        backgroundColor: WritingColors.background,
        foregroundColor: WritingColors.primaryText,
        title: const Text('Yazma görevi'),
      ),
      body: taskAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: WritingColors.accent),
        ),
        error: (error, stack) => _message('Yazma görevi yüklenemedi.'),
        data: (task) {
          if (submissionId == null) {
            return _WritingTaskForm(task: task);
          }
          final submissionAsync = ref.watch(
            writingSubmissionProvider(submissionId!),
          );
          return submissionAsync.when(
            loading: () => const Center(
              child: CircularProgressIndicator(color: WritingColors.accent),
            ),
            error: (error, stack) => _message('Kaydedilen yazı yüklenemedi.'),
            data: (submission) =>
                _WritingTaskForm(task: task, initialSubmission: submission),
          );
        },
      ),
    );
  }

  Widget _message(String message) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: const TextStyle(color: WritingColors.primaryText),
      ),
    ),
  );
}

class _WritingTaskForm extends ConsumerStatefulWidget {
  const _WritingTaskForm({required this.task, this.initialSubmission});

  final WritingTask task;
  final WritingSubmission? initialSubmission;

  @override
  ConsumerState<_WritingTaskForm> createState() => _WritingTaskFormState();
}

class _WritingTaskFormState extends ConsumerState<_WritingTaskForm> {
  late final TextEditingController _controller;
  String? _submissionId;
  String? _savedContent;
  String? _savedStatus;
  String? _error;
  bool _busy = false;
  bool _aiConsentGiven = false;
  Timer? _draftSaveTimer;
  bool _restoringDraft = true;

  String get _localDraftKey => 'writing_draft_${widget.task.id}';

  int get _wordCount => _countWords(_controller.text);

  @override
  void initState() {
    super.initState();
    final initial = widget.initialSubmission;
    _controller = TextEditingController(text: initial?.content ?? '');
    _submissionId = initial?.id;
    _savedContent = initial?.content;
    _savedStatus = initial?.status;
    unawaited(_restoreDraft());
  }

  Future<void> _restoreDraft() async {
    var serverSubmission = widget.initialSubmission;
    if (serverSubmission == null) {
      try {
        final submissions = await ref
            .read(writingRepositoryProvider)
            .getSubmissions();
        final matching =
            submissions
                .where((submission) => submission.taskId == widget.task.id)
                .toList()
              ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        if (matching.isNotEmpty) {
          serverSubmission = await ref
              .read(writingRepositoryProvider)
              .getSubmission(matching.first.id);
        }
      } catch (_) {
        // Continue with the local draft when the server cannot be reached.
      }
    }

    String? localDraft;
    try {
      localDraft = (await SharedPreferences.getInstance()).getString(
        _localDraftKey,
      );
    } catch (_) {
      // Local storage is optional and must not prevent the editor from opening.
    }

    if (!mounted) return;
    if (serverSubmission != null) {
      _submissionId = serverSubmission.id;
      _savedContent = serverSubmission.content;
      _savedStatus = serverSubmission.status;
      _controller.text = serverSubmission.content;
      unawaited(_clearLocalDraft());
    } else if (localDraft != null) {
      _controller.text = localDraft;
    }
    setState(() => _restoringDraft = false);
  }

  @override
  void dispose() {
    _draftSaveTimer?.cancel();
    if (!_restoringDraft &&
        _savedContent != _controller.text &&
        _savedStatus != 'submitted' &&
        _savedStatus != 'evaluated') {
      unawaited(_persistLocalDraft(_controller.text));
    }
    _controller.dispose();
    super.dispose();
  }

  void _scheduleLocalDraftSave(String content) {
    if (_restoringDraft) return;
    _draftSaveTimer?.cancel();
    _draftSaveTimer = Timer(
      const Duration(seconds: 1),
      () => unawaited(_persistLocalDraft(content)),
    );
  }

  Future<void> _persistLocalDraft(String content) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString(_localDraftKey, content);
    } catch (_) {
      // Ignore local storage failures; editing and submission remain available.
    }
  }

  Future<void> _clearLocalDraft() async {
    _draftSaveTimer?.cancel();
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.remove(_localDraftKey);
    } catch (_) {
      // Ignore local storage failures.
    }
  }

  Future<void> _saveDraft() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final submission = await ref
          .read(writingRepositoryProvider)
          .saveSubmission(
            taskId: widget.task.id,
            submissionId: _submissionId,
            content: _controller.text,
            isDraft: true,
          );
      setState(() {
        _submissionId = submission.id;
        _savedContent = submission.content;
        _savedStatus = submission.status;
      });
      await _clearLocalDraft();
      ref.invalidate(writingSubmissionsProvider);
      if (mounted) _showMessage('Taslak kaydedildi.');
    } catch (error) {
      if (mounted) setState(() => _error = friendlyError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _submitAndEvaluate() async {
    final content = _controller.text;
    final count = _countWords(content);
    var evaluationDialogOpen = false;
    if (content.trim().isEmpty) {
      setState(() => _error = 'Göndermeden önce bir metin yaz.');
      return;
    }
    if (count < widget.task.minimumWords) {
      setState(
        () => _error =
            'Göndermeden önce en az ${widget.task.minimumWords} kelime yaz.',
      );
      return;
    }
    if (count > widget.task.maximumWords) {
      setState(
        () => _error =
            'Yanıtını en fazla ${widget.task.maximumWords} kelimeyle sınırla.',
      );
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_savedStatus != 'submitted' || _savedContent != content) {
        final submission = await ref
            .read(writingRepositoryProvider)
            .saveSubmission(
              taskId: widget.task.id,
              submissionId: _submissionId,
              content: content,
              isDraft: false,
            );
        _submissionId = submission.id;
        _savedContent = submission.content;
        _savedStatus = submission.status;
        ref.invalidate(writingSubmissionsProvider);
        await _clearLocalDraft();
      }
      if (!mounted) return;
      evaluationDialogOpen = true;
      unawaited(
        showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (context) => Dialog(
            backgroundColor: WritingColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
              side: BorderSide(
                color: WritingColors.accent.withValues(alpha: .2),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(26),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox.square(
                    dimension: 52,
                    child: CircularProgressIndicator(
                      color: WritingColors.accent,
                      strokeWidth: 3,
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Yazın inceleniyor...',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: WritingColors.primaryText,
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 7),
                  const Text(
                    'Geri bildirimin hazırlanıyor. Bu biraz zaman alabilir.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: WritingColors.secondaryText,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      final result = await ref
          .read(writingRepositoryProvider)
          .evaluateSubmission(_submissionId!);
      await _clearLocalDraft();
      ref.invalidate(writingSubmissionProvider(_submissionId!));
      ref.invalidate(myProfileProvider);
      ref.invalidate(progressReportProvider);
      ref.invalidate(dailyPlanProvider);
      ref.invalidate(writingSubmissionsProvider);
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop();
        evaluationDialogOpen = false;
        context.push(AppRoutes.writingSubmissionPath(result.id));
      }
    } catch (error) {
      if (mounted) {
        if (evaluationDialogOpen) {
          Navigator.of(context, rootNavigator: true).pop();
          evaluationDialogOpen = false;
        }
        setState(() => _error = friendlyError(error));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmAndSubmit() async {
    final content = _controller.text;
    final count = _countWords(content);
    if (content.trim().isEmpty ||
        count < widget.task.minimumWords ||
        count > widget.task.maximumWords) {
      await _submitAndEvaluate();
      return;
    }

    final profile = await ref.read(myProfileProvider.future);
    if (!mounted) return;
    if (!profile.aiWritingConsentAvailable) {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: WritingColors.surface,
          title: const Text(
            'AI değerlendirmesi kullanılamıyor',
            style: TextStyle(color: WritingColors.primaryText),
          ),
          content: const Text(
            'Kalıcı AI izni henüz sunucuda etkin değil. Bu özellik kullanıma açılana kadar AI değerlendirmesi yapılamaz.',
            style: TextStyle(color: WritingColors.secondaryText),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Kapat'),
            ),
          ],
        ),
      );
      return;
    }

    if (profile.allowAiWritingEvaluation != true) {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: WritingColors.surface,
          title: const Text(
            'AI değerlendirmesi kapalı',
            style: TextStyle(color: WritingColors.primaryText),
          ),
          content: const Text(
            'Bu özellik profil gizlilik ayarlarından kapatılmış. Açsan bile her gönderimde ayrıca onay istenir.',
            style: TextStyle(color: WritingColors.secondaryText),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Vazgeç'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                context.push(AppRoutes.profileEdit);
              },
              child: const Text('Profil ayarları'),
            ),
          ],
        ),
      );
      return;
    }

    if (!_aiConsentGiven) {
      final accepted = await showModalBottomSheet<bool>(
        context: context,
        backgroundColor: Colors.transparent,
        builder: (sheetContext) => SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
            decoration: const BoxDecoration(
              color: WritingColors.surface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: WritingColors.secondaryText.withValues(alpha: .45),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                const Icon(
                  Icons.privacy_tip_outlined,
                  color: WritingColors.accent,
                  size: 28,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Bilgilendirme',
                  style: TextStyle(
                    color: WritingColors.primaryText,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Yazın değerlendirme için yapay zekâ servisine gönderilir. '
                  'Metnine ad, e-posta veya başka kişisel bilgi ekleme.',
                  style: TextStyle(
                    color: WritingColors.secondaryText,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.pop(sheetContext, false),
                        child: const Text('Geri dön'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        onPressed: () => Navigator.pop(sheetContext, true),
                        style: FilledButton.styleFrom(
                          backgroundColor: WritingColors.accent,
                          foregroundColor: WritingColors.background,
                        ),
                        child: const Text('Anladım, gönder'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
      if (!mounted || accepted != true) return;
      _aiConsentGiven = true;
    }

    await _submitAndEvaluate();
  }

  @override
  Widget build(BuildContext context) {
    final task = widget.task;
    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 12, 22, 32),
      children: [
        Row(
          children: [
            _badge(task.level),
            if (task.topic case final topic?) ...[
              const SizedBox(width: 9),
              Text(
                topic,
                style: const TextStyle(color: WritingColors.secondaryText),
              ),
            ],
            const Spacer(),
            if (task.estimatedMinutes case final minutes?) ...[
              const Icon(
                Icons.schedule_rounded,
                color: WritingColors.accent,
                size: 17,
              ),
              const SizedBox(width: 5),
              Text(
                '$minutes dk',
                style: const TextStyle(color: WritingColors.secondaryText),
              ),
            ],
          ],
        ),
        const SizedBox(height: 13),
        Text(
          task.title,
          style: const TextStyle(
            color: WritingColors.primaryText,
            fontSize: 25,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 7),
        if (task.description case final description?) ...[
          Text(
            description,
            style: const TextStyle(
              color: WritingColors.secondaryText,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 20),
        ],
        _informationCard('Yönerge', task.instructions),
        if (task.exampleText case final exampleText?) ...[
          const SizedBox(height: 12),
          _informationCard('Örnek metin', exampleText, isExample: true),
        ],
        const SizedBox(height: 18),
        const Text(
          'Yanıtın',
          style: TextStyle(
            color: WritingColors.primaryText,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        WritingEditor(
          controller: _controller,
          wordCount: _wordCount,
          minimumWords: task.minimumWords,
          maximumWords: task.maximumWords,
          onChanged: (content) {
            setState(() {});
            _scheduleLocalDraftSave(content);
          },
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!, style: const TextStyle(color: Color(0xFFFFC58A))),
        ],
        const SizedBox(height: 17),
        OutlinedButton.icon(
          onPressed: _busy ? null : _saveDraft,
          icon: const Icon(Icons.bookmark_add_outlined),
          label: const Text('Taslağı kaydet'),
          style: OutlinedButton.styleFrom(
            foregroundColor: WritingColors.accent,
            side: BorderSide(color: WritingColors.accent.withValues(alpha: .4)),
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
        ),
        const SizedBox(height: 10),
        FilledButton.icon(
          onPressed: _busy ? null : _confirmAndSubmit,
          icon: _busy
              ? const SizedBox.square(
                  dimension: 17,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: WritingColors.background,
                  ),
                )
              : const Icon(Icons.auto_awesome_rounded),
          label: Text(_busy ? 'Değerlendiriliyor…' : 'Gönder ve değerlendir'),
          style: FilledButton.styleFrom(
            backgroundColor: WritingColors.accent,
            foregroundColor: WritingColors.background,
            padding: const EdgeInsets.symmetric(vertical: 15),
          ),
        ),
      ],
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

  Widget _informationCard(
    String title,
    String content, {
    bool isExample = false,
  }) => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: WritingColors.surface,
      borderRadius: BorderRadius.circular(15),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: WritingColors.accent,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 7),
        Text(
          content,
          style: TextStyle(
            color: isExample
                ? WritingColors.secondaryText
                : WritingColors.primaryText,
            height: 1.5,
            fontStyle: isExample ? FontStyle.italic : FontStyle.normal,
          ),
        ),
      ],
    ),
  );

  int _countWords(String text) =>
      text.trim().isEmpty ? 0 : text.trim().split(RegExp(r'\s+')).length;

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}
