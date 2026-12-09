import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../onboarding/data/profile_repository.dart';
import '../../skills/domain/skill_level.dart';
import '../data/writing_repository.dart';
import '../data/writing_submission.dart';
import 'providers/writing_provider.dart';
import 'widgets/writing_colors.dart';
import 'widgets/writing_task_card.dart';

class WritingScreen extends ConsumerStatefulWidget {
  const WritingScreen({super.key});

  @override
  ConsumerState<WritingScreen> createState() => _WritingScreenState();
}

class _WritingScreenState extends ConsumerState<WritingScreen> {
  String? _selectedLevel;

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(myProfileProvider);
    return Scaffold(
      backgroundColor: WritingColors.background,
      body: SafeArea(
        child: profileAsync.when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: WritingColors.accent),
          ),
          error: (error, stack) => _errorState(
            'Profil bilgilerin yüklenemedi. Bağlantını kontrol edip tekrar dene.',
            onRetry: () => ref.invalidate(myProfileProvider),
          ),
          data: (profile) {
            final submissionsAsync = ref.watch(writingSubmissionsProvider);
            final writingAssessment = profile.skillLevels
                .where((item) => item.skill.toLowerCase() == Skill.writing.name)
                .firstOrNull;
            final assessedLevel = _validLevel(writingAssessment?.currentLevel);
            final suggestedLevel = _validLevel(profile.selfAssessedLevel);
            final defaultLevel = assessedLevel ?? suggestedLevel ?? _allLevels;
            final selectedLevel = _selectedLevel ?? defaultLevel;
            final isSuggested =
                assessedLevel == null &&
                suggestedLevel != null &&
                selectedLevel == suggestedLevel;
            final level = selectedLevel == _allLevels ? null : selectedLevel;
            final tasksAsync = ref.watch(writingTasksProvider(level));

            return RefreshIndicator(
              color: WritingColors.accent,
              backgroundColor: WritingColors.surface,
              onRefresh: () async {
                ref.invalidate(writingTasksProvider(level));
                ref.invalidate(writingSubmissionsProvider);
              },
              child: ListView(
                padding: const EdgeInsets.fromLTRB(22, 24, 22, 125),
                children: [
                  const Text(
                    'Writing',
                    style: TextStyle(
                      color: WritingColors.primaryText,
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 7),
                  const Text(
                    'Her görevle İngilizce yazma becerini geliştir.',
                    style: TextStyle(
                      color: WritingColors.secondaryText,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 20),
                  _levelCard(
                    assessedLevel: assessedLevel,
                    suggestedLevel: suggestedLevel,
                    selectedLevel: selectedLevel,
                    onLevelChanged: (value) =>
                        setState(() => _selectedLevel = value),
                  ),
                  const SizedBox(height: 24),
                  Material(
                    color: WritingColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    child: ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      leading: const Icon(
                        Icons.edit_note_rounded,
                        color: WritingColors.accent,
                      ),
                      title: const Text(
                        'Serbest yazı',
                        style: TextStyle(
                          color: WritingColors.primaryText,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(
                        selectedLevel == _allLevels
                            ? 'Önce bir CEFR seviyesi seç.'
                            : '$selectedLevel seviyesinde kendi konunu seçip yaz.',
                        style: const TextStyle(
                          color: WritingColors.secondaryText,
                        ),
                      ),
                      trailing: const Icon(
                        Icons.chevron_right_rounded,
                        color: WritingColors.accent,
                      ),
                      onTap: selectedLevel == _allLevels
                          ? null
                          : () async {
                              try {
                                final task = await ref
                                    .read(writingRepositoryProvider)
                                    .getFreeWritingTask(selectedLevel);
                                if (!context.mounted) return;
                                context.push(
                                  AppRoutes.writingTaskPath(task.id),
                                );
                              } catch (_) {
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Serbest yazı açılamadı. Tekrar dene.',
                                    ),
                                  ),
                                );
                              }
                            },
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Yazma görevleri',
                          style: TextStyle(
                            color: WritingColors.primaryText,
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      if (isSuggested)
                        const Text(
                          'Başlangıç önerisi',
                          style: TextStyle(
                            color: WritingColors.accent,
                            fontSize: 11,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  tasksAsync.when(
                    loading: () => const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: WritingColors.accent,
                        ),
                      ),
                    ),
                    error: (error, stack) => _errorState(
                      'Yazma görevleri yüklenemedi.',
                      onRetry: () =>
                          ref.invalidate(writingTasksProvider(level)),
                    ),
                    data: (tasks) => tasks.isEmpty
                        ? _emptyState('Bu seviyede henüz görev bulunmuyor.')
                        : Column(
                            children: [
                              for (final task in tasks) ...[
                                WritingTaskCard(
                                  task: task,
                                  onTap: () {
                                    final existing = submissionsAsync
                                        .asData
                                        ?.value
                                        .where(
                                          (submission) =>
                                              submission.taskId == task.id &&
                                              !submission.isLegacy &&
                                              !submission.isEvaluated,
                                        )
                                        .firstOrNull;
                                    context.push(
                                      AppRoutes.writingTaskPath(
                                        task.id,
                                        draftId: existing?.id,
                                      ),
                                    );
                                  },
                                ),
                                const SizedBox(height: 11),
                              ],
                            ],
                          ),
                  ),
                  const SizedBox(height: 15),
                  _recentSubmissions(context, submissionsAsync),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _levelCard({
    required String? assessedLevel,
    required String? suggestedLevel,
    required String? selectedLevel,
    required ValueChanged<String?>? onLevelChanged,
  }) {
    final hasAssessment = assessedLevel != null;
    final message = hasAssessment
        ? 'Writing beceri seviyen $assessedLevel. Bu seçim yalnızca görev filtresidir.'
        : suggestedLevel != null
        ? 'Writing becerin henüz değerlendirilmedi. Kendi seçtiğin seviye yalnızca başlangıç önerisidir.'
        : 'Writing becerin henüz değerlendirilmedi. Bir başlangıç seviyesi seç veya tüm görevleri görüntüle.';

    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: WritingColors.surface,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: WritingColors.accent.withValues(alpha: .18)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.edit_note_rounded,
            color: WritingColors.accent,
            size: 26,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Görev seviyesi filtresi',
                  style: TextStyle(
                    color: WritingColors.secondaryText,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 5),
                DropdownButton<String>(
                  value: selectedLevel,
                  hint: const Text(
                    'Tüm seviyeler',
                    style: TextStyle(color: WritingColors.primaryText),
                  ),
                  dropdownColor: WritingColors.surfaceLight,
                  underline: const SizedBox.shrink(),
                  style: const TextStyle(
                    color: WritingColors.accent,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                  items: [
                    const DropdownMenuItem(
                      value: _allLevels,
                      child: Text('Tüm seviyeler'),
                    ),
                    for (final level in _levels)
                      DropdownMenuItem(value: level, child: Text(level)),
                  ],
                  onChanged: onLevelChanged,
                ),
                const SizedBox(height: 4),
                Text(
                  message,
                  style: const TextStyle(
                    color: WritingColors.secondaryText,
                    fontSize: 11,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _recentSubmissions(
    BuildContext context,
    AsyncValue<List<WritingSubmission>> submissionsAsync,
  ) {
    return submissionsAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (error, stack) => TextButton.icon(
        onPressed: () => ref.invalidate(writingSubmissionsProvider),
        icon: const Icon(Icons.refresh_rounded),
        label: const Text('Çalışma geçmişi yüklenemedi. Tekrar dene.'),
        style: TextButton.styleFrom(
          foregroundColor: WritingColors.secondaryText,
        ),
      ),
      data: (submissions) {
        if (submissions.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text(
                'Yazma çalışmaların',
                style: TextStyle(
                  color: WritingColors.primaryText,
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            for (final submission in submissions.take(5))
              _submissionTile(context, submission),
          ],
        );
      },
    );
  }

  Widget _submissionTile(BuildContext context, WritingSubmission submission) {
    final taskId = submission.taskId;
    final status = submission.isLegacy
        ? 'Arşiv kaydı - ${submission.wordCount} kelime'
        : submission.isDraft
        ? 'Taslak - ${submission.wordCount} kelime'
        : submission.isEvaluated
        ? 'Değerlendirildi - ${submission.wordCount} kelime'
        : 'Gönderildi - ${submission.wordCount} kelime';
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Material(
        color: WritingColors.surface,
        borderRadius: BorderRadius.circular(14),
        child: ListTile(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          title: Text(
            submission.task?.title ?? 'Arşiv yazısı',
            style: const TextStyle(color: WritingColors.primaryText),
          ),
          subtitle: Text(
            status,
            style: const TextStyle(color: WritingColors.secondaryText),
          ),
          trailing: const Icon(
            Icons.chevron_right_rounded,
            color: WritingColors.accent,
          ),
          onTap: () {
            if (submission.isLegacy || submission.isEvaluated) {
              context.push(AppRoutes.writingSubmissionPath(submission.id));
            } else if (taskId != null) {
              context.push(
                AppRoutes.writingTaskPath(taskId, draftId: submission.id),
              );
            }
          },
        ),
      ),
    );
  }

  Widget _errorState(String message, {VoidCallback? onRetry}) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: WritingColors.primaryText),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 12),
            TextButton(onPressed: onRetry, child: const Text('Tekrar dene')),
          ],
        ],
      ),
    ),
  );

  Widget _emptyState(String message) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: WritingColors.surface,
      borderRadius: BorderRadius.circular(15),
    ),
    child: Text(
      message,
      style: const TextStyle(color: WritingColors.secondaryText),
    ),
  );

  String? _validLevel(String? level) => _levels.contains(level) ? level : null;

  static const _allLevels = 'ALL';
  static const _levels = ['A1', 'A2', 'B1', 'B2', 'C1', 'C2'];
}
