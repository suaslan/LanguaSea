import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../data/daily_plan.dart';

class DailyGoalCard extends StatelessWidget {
  const DailyGoalCard({
    super.key,
    required this.dailyMinutes,
    required this.plannedMinutes,
    required this.completedCount,
    required this.taskCount,
    required this.progress,
  });

  final int dailyMinutes;
  final int plannedMinutes;
  final int completedCount;
  final int taskCount;
  final double progress;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AppColors.accent.withValues(alpha: .28)),
    ),
    child: Row(
      children: [
        SizedBox(
          width: 86,
          height: 86,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox.expand(
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: progress),
                  duration: const Duration(milliseconds: 700),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, _) => CircularProgressIndicator(
                    value: value,
                    strokeWidth: 7,
                    strokeCap: StrokeCap.round,
                    backgroundColor: AppColors.track,
                    color: AppColors.accent,
                  ),
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${(progress * 100).round()}%',
                    style: AppTypography.titleSmall.copyWith(
                      color: AppColors.ink,
                    ),
                  ),
                  Text(
                    'explored',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.inkMuted,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 17),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'DAILY LEARNING GOAL',
                style: TextStyle(
                  color: AppColors.accent,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: .9,
                ),
              ),
              const SizedBox(height: 7),
              Text('$dailyMinutes min / day', style: AppTypography.titleSmall),
              const SizedBox(height: 4),
              Text(
                '$plannedMinutes min planned',
                style: AppTypography.secondary.copyWith(
                  color: AppColors.inkMuted,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                '$completedCount of $taskCount missions completed',
                style: AppTypography.caption.copyWith(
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

class DailyTaskCard extends StatelessWidget {
  const DailyTaskCard({
    super.key,
    required this.task,
    required this.index,
    required this.onOpen,
  });

  final PlanTask task;
  final int index;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final accent = task.done ? AppColors.accent : AppColors.inkMuted;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: .97, end: 1),
      duration: Duration(milliseconds: 240 + index * 60),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) =>
          Transform.scale(scale: value, child: child),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(
            color: task.done
                ? AppColors.accent.withValues(alpha: .34)
                : AppColors.border,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 43,
                  height: 43,
                  decoration: BoxDecoration(
                    color:
                        (task.done ? AppColors.accent : AppColors.surfaceLight)
                            .withValues(alpha: .16),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(_iconFor(task.type), color: accent, size: 23),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _typeLabel(task.type),
                        style: AppTypography.caption.copyWith(
                          color: accent,
                          letterSpacing: .75,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        task.title,
                        style: AppTypography.titleSmall.copyWith(
                          color: AppColors.ink,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 7),
                Icon(
                  task.done
                      ? Icons.check_circle_rounded
                      : Icons.circle_outlined,
                  color: accent,
                  size: 21,
                ),
              ],
            ),
            const SizedBox(height: 15),
            Row(
              children: [
                const Icon(
                  Icons.schedule_rounded,
                  size: 15,
                  color: AppColors.inkMuted,
                ),
                const SizedBox(width: 5),
                Text(
                  '${task.minutes} min',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.inkMuted,
                  ),
                ),
                const Spacer(),
                Text(
                  '${task.doneCount.clamp(0, task.target)} / ${task.target}',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.inkMuted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Semantics(
              label:
                  '${task.title}: ${task.doneCount.clamp(0, task.target)} of ${task.target}',
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: task.progress),
                  duration: const Duration(milliseconds: 550),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, _) => LinearProgressIndicator(
                    value: value,
                    minHeight: 6,
                    backgroundColor: AppColors.track,
                    color: task.done
                        ? AppColors.accent
                        : AppColors.accent.withValues(alpha: .7),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 13),
            SizedBox(
              width: double.infinity,
              child: task.done
                  ? OutlinedButton.icon(
                      onPressed: onOpen,
                      icon: const Icon(Icons.replay_rounded, size: 18),
                      label: const Text('Review mission'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.accent,
                        side: BorderSide(
                          color: AppColors.accent.withValues(alpha: .4),
                        ),
                        minimumSize: const Size.fromHeight(44),
                      ),
                    )
                  : FilledButton.icon(
                      onPressed: onOpen,
                      icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                      label: const Text('Continue mission'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.surfaceLight,
                        foregroundColor: AppColors.ink,
                        minimumSize: const Size.fromHeight(44),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  static IconData _iconFor(PlanTaskType type) => switch (type) {
    PlanTaskType.vocabulary => Icons.auto_stories_rounded,
    PlanTaskType.grammar => Icons.account_tree_rounded,
    PlanTaskType.writing => Icons.edit_note_rounded,
  };

  static String _typeLabel(PlanTaskType type) => switch (type) {
    PlanTaskType.vocabulary => 'VOCABULARY',
    PlanTaskType.grammar => 'GRAMMAR',
    PlanTaskType.writing => 'WRITING',
  };
}

class DailyPlanSectionTitle extends StatelessWidget {
  const DailyPlanSectionTitle({
    super.key,
    required this.eyebrow,
    required this.title,
    this.trailing,
  });

  final String eyebrow;
  final String title;
  final String? trailing;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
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
            const SizedBox(height: 3),
            Text(title, style: AppTypography.titleSmall),
          ],
        ),
      ),
      if (trailing != null)
        Text(
          trailing!,
          style: AppTypography.caption.copyWith(color: AppColors.inkMuted),
        ),
    ],
  );
}

class DailyPlanRemaining extends StatelessWidget {
  const DailyPlanRemaining({super.key, required this.tasks});

  final List<PlanTask> tasks;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.surfaceLight.withValues(alpha: .62),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.border),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.near_me_outlined, color: AppColors.accent, size: 21),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${tasks.length} ${tasks.length == 1 ? 'mission' : 'missions'} left to explore',
                style: AppTypography.titleSmall,
              ),
              const SizedBox(height: 5),
              for (var i = 0; i < tasks.length; i++)
                Text(
                  '• ${tasks[i].title}',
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

class DailyPlanComplete extends StatelessWidget {
  const DailyPlanComplete({super.key});

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: const Duration(milliseconds: 650),
    curve: Curves.easeOutBack,
    builder: (context, value, child) => Opacity(
      opacity: value.clamp(0, 1),
      child: Transform.scale(scale: .92 + (value * .08), child: child),
    ),
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 19),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.accent.withValues(alpha: .38)),
      ),
      child: const Column(
        children: [
          Icon(Icons.sailing_rounded, color: AppColors.accent, size: 33),
          SizedBox(height: 9),
          Text('Journey complete', style: AppTypography.titleSmall),
          SizedBox(height: 4),
          Text(
            'You explored every mission in today’s plan.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.inkMuted,
              fontSize: 13,
              height: 1.45,
            ),
          ),
        ],
      ),
    ),
  );
}

class DailyPlanEmpty extends StatelessWidget {
  const DailyPlanEmpty({super.key});

  @override
  Widget build(BuildContext context) => _NoticeCard(
    icon: Icons.explore_outlined,
    title: 'No missions planned yet',
    message: 'There are no learning tasks in your plan today.',
  );
}

class DailyPlanError extends StatelessWidget {
  const DailyPlanError({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(26),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.waves_rounded, size: 40, color: AppColors.accent),
          const SizedBox(height: 13),
          Text(
            'Daily plan unavailable',
            style: AppTypography.title,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 7),
          Text(
            'Check your connection and try again.',
            style: AppTypography.secondary.copyWith(color: AppColors.inkMuted),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Try again'),
          ),
        ],
      ),
    ),
  );
}

class DailyPlanLoading extends StatelessWidget {
  const DailyPlanLoading({super.key});

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(20, 18, 20, 30),
    children: const [
      _SkeletonBlock(height: 76),
      SizedBox(height: 22),
      _SkeletonBlock(height: 132),
      SizedBox(height: 27),
      _SkeletonBlock(height: 22),
      SizedBox(height: 12),
      _SkeletonBlock(height: 178),
      SizedBox(height: 10),
      _SkeletonBlock(height: 178),
    ],
  );
}

class _NoticeCard extends StatelessWidget {
  const _NoticeCard({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(17),
      border: Border.all(color: AppColors.border),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppColors.accent, size: 23),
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

class _SkeletonBlock extends StatelessWidget {
  const _SkeletonBlock({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) => Container(
    height: height,
    padding: height < 80 ? EdgeInsets.zero : const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.border),
    ),
    child: height < 80
        ? null
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _line(125, 12),
              _line(double.infinity, 17),
              _line(185, 11),
              _line(double.infinity, 8),
            ],
          ),
  );

  Widget _line(double width, double height) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: AppColors.surfaceLight,
      borderRadius: BorderRadius.circular(7),
    ),
  );
}
