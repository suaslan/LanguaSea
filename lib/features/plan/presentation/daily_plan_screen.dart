import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../data/daily_plan.dart';
import 'providers/daily_plan_provider.dart';
import 'widgets/daily_plan_widgets.dart';

class DailyPlanScreen extends ConsumerWidget {
  const DailyPlanScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final planAsync = ref.watch(dailyPlanProvider);
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        child: planAsync.when(
          loading: () => const DailyPlanLoading(),
          error: (error, stack) =>
              DailyPlanError(onRetry: () => ref.invalidate(dailyPlanProvider)),
          data: (plan) => _DailyPlanContent(plan: plan),
        ),
      ),
    );
  }
}

class _DailyPlanContent extends ConsumerWidget {
  const _DailyPlanContent({required this.plan});

  final DailyPlan plan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final completedTasks = plan.tasks.where((task) => task.done).length;
    final allDone =
        plan.tasks.isNotEmpty && completedTasks == plan.tasks.length;
    final remainingTasks = plan.tasks.where((task) => !task.done).toList();
    final completionRatio = plan.tasks.isEmpty
        ? 0.0
        : (plan.completedCount / plan.tasks.length).clamp(0.0, 1.0).toDouble();

    return RefreshIndicator(
      color: AppColors.accent,
      backgroundColor: AppColors.surface,
      onRefresh: () async {
        // Refreshes the existing GET provider; task completion remains backend-owned.
        ref.invalidate(dailyPlanProvider);
        await ref.read(dailyPlanProvider.future);
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          _DailyPlanHeader(),
          const SizedBox(height: 22),
          DailyGoalCard(
            dailyMinutes: plan.dailyMinutes,
            plannedMinutes: plan.plannedMinutes,
            completedCount: plan.completedCount,
            taskCount: plan.tasks.length,
            progress: completionRatio,
          ),
          const SizedBox(height: 27),
          DailyPlanSectionTitle(
            eyebrow: 'TODAY’S MISSIONS',
            title: 'Your learning route',
            trailing:
                '${plan.tasks.length} ${plan.tasks.length == 1 ? 'mission' : 'missions'}',
          ),
          const SizedBox(height: 13),
          if (plan.tasks.isEmpty)
            const DailyPlanEmpty()
          else
            for (var index = 0; index < plan.tasks.length; index++) ...[
              DailyTaskCard(
                task: plan.tasks[index],
                index: index,
                onOpen: () => _openTask(context, plan.tasks[index]),
              ),
              if (index != plan.tasks.length - 1) const SizedBox(height: 10),
            ],
          const SizedBox(height: 23),
          if (allDone)
            const DailyPlanComplete()
          else if (remainingTasks.isNotEmpty)
            DailyPlanRemaining(tasks: remainingTasks),
        ],
      ),
    );
  }

  static void _openTask(BuildContext context, PlanTask task) {
    switch (task.type) {
      case PlanTaskType.vocabulary:
        context.go(AppRoutes.vocabulary);
      case PlanTaskType.grammar:
        final uri = Uri(
          path: AppRoutes.grammarCoach,
          queryParameters: task.topic == null ? null : {'topic': task.topic},
        );
        context.go(uri.toString());
      case PlanTaskType.writing:
        context.go(AppRoutes.writing);
    }
  }
}

class _DailyPlanHeader extends StatelessWidget {
  const _DailyPlanHeader();

  static const _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final date = '${_months[now.month - 1]} ${now.day}, ${now.year}';
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IconButton.filledTonal(
          tooltip: 'Back to home',
          onPressed: () => context.go(AppRoutes.home),
          style: IconButton.styleFrom(
            foregroundColor: AppColors.ink,
            backgroundColor: AppColors.surface,
            minimumSize: const Size(48, 48),
          ),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Your Daily Journey', style: AppTypography.title),
                const SizedBox(height: 3),
                Text(
                  date,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.inkMuted,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  'A little progress takes you deeper.',
                  style: AppTypography.secondary.copyWith(
                    color: AppColors.inkMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 6),
        const _FloatingSeaMark(),
      ],
    );
  }
}

class _FloatingSeaMark extends StatelessWidget {
  const _FloatingSeaMark();

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: -2, end: 2),
    duration: const Duration(milliseconds: 1700),
    curve: Curves.easeInOut,
    builder: (context, value, child) =>
        Transform.translate(offset: Offset(0, value), child: child),
    child: Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(15),
      ),
      child: const Icon(Icons.explore_rounded, color: AppColors.accent),
    ),
    onEnd: () {},
  );
}
