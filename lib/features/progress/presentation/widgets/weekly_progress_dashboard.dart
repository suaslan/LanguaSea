import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../data/weekly_progress.dart';
import '../providers/weekly_progress_provider.dart';

class WeeklyProgressDashboard extends ConsumerWidget {
  const WeeklyProgressDashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(weeklyProgressProvider);
    return progress.when(
      loading: () => const _LoadingState(),
      error: (error, stack) =>
          _ErrorState(onRetry: () => ref.invalidate(weeklyProgressProvider)),
      data: (data) => _ProgressContent(progress: data),
    );
  }
}

class _ProgressContent extends StatelessWidget {
  const _ProgressContent({required this.progress});

  final WeeklyProgress progress;

  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  @override
  Widget build(BuildContext context) {
    final weekEnd = progress.weekStart.add(const Duration(days: 6));
    final weekDots = progress.weekDots;
    final currentDay = progress.today.difference(progress.weekStart).inDays;
    final isEmpty =
        progress.activeDaysThisWeek == 0 &&
        progress.writingsThisWeek == 0 &&
        progress.vocabularyReviewsThisWeek == 0 &&
        progress.practiceAnswersThisWeek == 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Weekly Progress', style: AppTypography.title),
                  const SizedBox(height: 4),
                  Text(
                    '${_date(progress.weekStart)} – ${_date(weekEnd)}',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.inkMuted,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Your learning journey this week',
                    style: AppTypography.secondary.copyWith(
                      color: AppColors.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.surfaceLight,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.explore_rounded, color: AppColors.accent),
            ),
          ],
        ),
        const SizedBox(height: 18),
        if (isEmpty) ...[
          const _Notice(
            icon: Icons.water_outlined,
            title: 'A new week to explore',
            message: 'Whenever you are ready, a little practice can begin your weekly journey.',
          ),
          const SizedBox(height: 11),
        ],
        _GoalCard(progress: progress),
        const SizedBox(height: 11),
        _ActivityCard(
          weekDots: weekDots,
          currentDay: currentDay,
          activeDays: progress.activeDaysThisWeek,
        ),
        const SizedBox(height: 11),
        _StreakCard(
          current: progress.currentStreak,
          longest: progress.longestStreak,
        ),
        const SizedBox(height: 20),
        const _Heading(eyebrow: 'THIS WEEK', title: 'Practice stats'),
        const SizedBox(height: 11),
        LayoutBuilder(
          builder: (context, constraints) {
            final gap = 8.0;
            final width = (constraints.maxWidth - gap * 2) / 3;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                _StatCard(
                  width: width,
                  icon: Icons.edit_note_rounded,
                  count: progress.writingsThisWeek,
                  label: 'Writing',
                ),
                _StatCard(
                  width: width,
                  icon: Icons.style_rounded,
                  count: progress.vocabularyReviewsThisWeek,
                  label: 'Vocabulary reviews',
                ),
                _StatCard(
                  width: width,
                  icon: Icons.quiz_outlined,
                  count: progress.practiceAnswersThisWeek,
                  label: 'Grammar answers',
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 22),
        Row(
          children: [
            const Expanded(
              child: _Heading(eyebrow: 'MILESTONES', title: 'Badges'),
            ),
            Text(
              '${progress.badges.where((badge) => badge.earned).length} earned',
              style: AppTypography.caption.copyWith(color: AppColors.inkMuted),
            ),
          ],
        ),
        const SizedBox(height: 11),
        if (progress.badges.isEmpty)
          const _Notice(
            icon: Icons.workspace_premium_outlined,
            title: 'Your milestones will appear here',
            message: 'Keep exploring at your own pace. There is no rush.',
          )
        else
          for (var i = 0; i < progress.badges.length; i++) ...[
            _BadgeCard(badge: progress.badges[i]),
            if (i < progress.badges.length - 1) const SizedBox(height: 8),
          ],
        const SizedBox(height: 16),
        Center(
          child: Text(
            'Week of ${progress.weekStart.month}/${progress.weekStart.day} – ${weekEnd.month}/${weekEnd.day}',
            style: AppTypography.caption.copyWith(color: AppColors.inkMuted),
          ),
        ),
      ],
    );
  }

  String _date(DateTime date) => '${_months[date.month - 1]} ${date.day}';
}

class _GoalCard extends StatelessWidget {
  const _GoalCard({required this.progress});
  final WeeklyProgress progress;

  @override
  Widget build(BuildContext context) {
    final ratio = progress.weeklyGoalDays <= 0
        ? 0.0
        : (progress.activeDaysThisWeek / progress.weeklyGoalDays)
              .clamp(0.0, 1.0)
              .toDouble();
    return _Card(
      border: progress.goalMet
          ? AppColors.accent.withValues(alpha: .4)
          : AppColors.border,
      child: Row(
        children: [
          SizedBox(
            width: 82,
            height: 82,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox.expand(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: ratio),
                    duration: const Duration(milliseconds: 650),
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
                      '${progress.activeDaysThisWeek}/${progress.weeklyGoalDays}',
                      style: AppTypography.fieldLabel,
                    ),
                    Text(
                      'days',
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
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'WEEKLY LEARNING GOAL',
                  style: TextStyle(
                    color: AppColors.accent,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: .8,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '${progress.activeDaysThisWeek} of ${progress.weeklyGoalDays} days',
                  style: AppTypography.titleSmall.copyWith(fontSize: 18),
                ),
                const SizedBox(height: 4),
                Text(
                  progress.goalMet
                      ? 'Weekly goal reached. Nicely done.'
                      : 'Every learning session counts.',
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
}

class _ActivityCard extends StatelessWidget {
  const _ActivityCard({
    required this.weekDots,
    required this.currentDay,
    required this.activeDays,
  });
  final List<bool> weekDots;
  final int currentDay;
  final int activeDays;

  static const labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  static const names = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  @override
  Widget build(BuildContext context) => _Card(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _Heading(eyebrow: 'WEEK AT A GLANCE', title: 'Activity'),
        const SizedBox(height: 13),
        Row(
          children: [
            for (var i = 0; i < 7; i++)
              Expanded(
                child: Semantics(
                  label:
                      '${names[i]}${weekDots[i] ? ', active' : ''}${i == currentDay ? ', today' : ''}',
                  child: Column(
                    children: [
                      Text(
                        labels[i],
                        style: AppTypography.caption.copyWith(
                          color: i == currentDay
                              ? AppColors.accent
                              : AppColors.inkMuted,
                          fontWeight: i == currentDay
                              ? FontWeight.w700
                              : FontWeight.w400,
                        ),
                      ),
                      const SizedBox(height: 7),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 320),
                        width: 27,
                        height: 27,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: weekDots[i]
                              ? AppColors.accent
                              : AppColors.surfaceLight,
                          border: i == currentDay
                              ? Border.all(color: AppColors.ink, width: 1.5)
                              : null,
                        ),
                        child: weekDots[i]
                            ? const Icon(
                                Icons.check_rounded,
                                size: 16,
                                color: AppColors.onAccent,
                              )
                            : null,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          '$activeDays ${activeDays == 1 ? 'day' : 'days'} of activity this week',
          style: AppTypography.caption.copyWith(color: AppColors.inkMuted),
        ),
      ],
    ),
  );
}

class _StreakCard extends StatelessWidget {
  const _StreakCard({required this.current, required this.longest});
  final int current;
  final int longest;

  @override
  Widget build(BuildContext context) => _Card(
    child: Row(
      children: [
        Container(
          width: 47,
          height: 47,
          decoration: BoxDecoration(
            color: AppColors.accent.withValues(alpha: .12),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(
            Icons.explore_rounded,
            color: AppColors.accent,
            size: 24,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'CURRENT STREAK',
                style: TextStyle(
                  color: AppColors.accent,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: .8,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '$current ${current == 1 ? 'day' : 'days'}',
                style: AppTypography.title,
              ),
              const SizedBox(height: 2),
              Text(
                current > 0
                    ? 'Your progress is here whenever you return.'
                    : 'Start again whenever it works for you.',
                style: AppTypography.caption.copyWith(
                  color: AppColors.inkMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 7),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: AppColors.surfaceLight,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Column(
            children: [
              Text('$longest', style: AppTypography.titleSmall),
              Text(
                'BEST',
                style: AppTypography.caption.copyWith(
                  color: AppColors.inkMuted,
                  fontSize: 9,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.width,
    required this.icon,
    required this.count,
    required this.label,
  });
  final double width;
  final IconData icon;
  final int count;
  final String label;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    child: _Card(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.accent, size: 19),
          const SizedBox(height: 9),
          Text('$count', style: AppTypography.title.copyWith(fontSize: 22)),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 2,
            style: AppTypography.caption.copyWith(
              color: AppColors.inkMuted,
              height: 1.3,
            ),
          ),
        ],
      ),
    ),
  );
}

class _BadgeCard extends StatelessWidget {
  const _BadgeCard({required this.badge});
  final LearningBadge badge;

  static IconData _icon(String id) => switch (id) {
    'first_dive' => Icons.scuba_diving_rounded,
    'first_writing' || 'writer_10' => Icons.edit_note_rounded,
    'word_hunter' => Icons.auto_stories_rounded,
    'grammar_explorer' => Icons.account_tree_rounded,
    'streak_7' => Icons.explore_rounded,
    _ => Icons.workspace_premium_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final ratio = badge.threshold <= 0
        ? (badge.earned ? 1.0 : 0.0)
        : (badge.progress / badge.threshold).clamp(0.0, 1.0).toDouble();
    return _Card(
      padding: const EdgeInsets.all(13),
      border: badge.earned
          ? AppColors.accent.withValues(alpha: .35)
          : AppColors.border,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 41,
            height: 41,
            decoration: BoxDecoration(
              color: badge.earned
                  ? AppColors.accent.withValues(alpha: .14)
                  : AppColors.surfaceLight,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              _icon(badge.id),
              color: badge.earned ? AppColors.accent : AppColors.inkMuted,
              size: 21,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(badge.title, style: AppTypography.fieldLabel),
                    ),
                    if (badge.earned)
                      const Icon(
                        Icons.verified_rounded,
                        color: AppColors.accent,
                        size: 17,
                      )
                    else
                      Text(
                        '${badge.progress} / ${badge.threshold}',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.inkMuted,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  badge.description,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.inkMuted,
                  ),
                ),
                if (!badge.earned) ...[
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: ratio,
                      minHeight: 5,
                      backgroundColor: AppColors.surfaceLight,
                      color: AppColors.inkMuted.withValues(alpha: .8),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading({required this.eyebrow, required this.title});
  final String eyebrow;
  final String title;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        eyebrow,
        style: AppTypography.caption.copyWith(
          color: AppColors.accent,
          fontWeight: FontWeight.w700,
          letterSpacing: .8,
        ),
      ),
      const SizedBox(height: 3),
      Text(title, style: AppTypography.titleSmall),
    ],
  );
}

class _Notice extends StatelessWidget {
  const _Notice({
    required this.icon,
    required this.title,
    required this.message,
  });
  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => _Card(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppColors.accent, size: 21),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppTypography.fieldLabel),
              const SizedBox(height: 4),
              Text(
                message,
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

class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) => const Column(
    children: [
      _Skeleton(height: 72),
      SizedBox(height: 17),
      _Skeleton(height: 120),
      SizedBox(height: 10),
      _Skeleton(height: 120),
      SizedBox(height: 10),
      _Skeleton(height: 105),
      SizedBox(height: 10),
      _Skeleton(height: 140),
    ],
  );
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => _Card(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const Icon(Icons.waves_rounded, color: AppColors.accent, size: 30),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Weekly progress unavailable',
                style: AppTypography.fieldLabel,
              ),
              const SizedBox(height: 2),
              Text(
                'Check your connection and try again.',
                style: AppTypography.caption.copyWith(
                  color: AppColors.inkMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 5),
        IconButton(
          tooltip: 'Try again',
          onPressed: onRetry,
          icon: const Icon(Icons.refresh_rounded),
          color: AppColors.accent,
        ),
      ],
    ),
  );
}

class _Skeleton extends StatelessWidget {
  const _Skeleton({required this.height});
  final double height;

  @override
  Widget build(BuildContext context) => Container(
    height: height,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(17),
      border: Border.all(color: AppColors.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _line(120, 11),
        _line(double.infinity, 15),
        _line(double.infinity, 7),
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

class _Card extends StatelessWidget {
  const _Card({
    required this.child,
    this.padding = const EdgeInsets.all(15),
    this.border = AppColors.border,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color border;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(17),
      border: Border.all(color: border),
    ),
    child: child,
  );
}
