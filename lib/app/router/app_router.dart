import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../features/assessment/presentation/assessment_screen.dart';
import '../../features/assessment/presentation/assessment_result_screen.dart';
import '../../features/auth/presentation/forgot_password_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/register_screen.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/splash/presentation/splash_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/grammar/presentation/grammar_coach_screen.dart';
import '../../features/plan/presentation/daily_plan_screen.dart';
import '../../features/profile/presentation/profile_edit_screen.dart';
import '../../features/skills/domain/skill_level.dart';
import '../../features/skills/presentation/skill_detail_screen.dart';
import '../../features/skills/presentation/skill_expedition_screen.dart';
import '../../features/assessment/presentation/assessment_questions_screen.dart';
import '../../features/writing/presentation/writing_task_detail_screen.dart';
import '../../features/writing/presentation/writing_result_screen.dart';
import '../../features/writing/presentation/writing_grammar_rule_screen.dart';
import '../../features/vocabulary/presentation/vocabulary_review_screen.dart';
import '../../features/vocabulary/presentation/vocabulary_history_screen.dart';
import '../../features/vocabulary/presentation/vocabulary_screen.dart';
import '../../features/reading/presentation/reading_screen.dart';
import 'app_routes.dart';

class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    _subscription = stream.listen((_) {
      notifyListeners();
    });
  }

  late final StreamSubscription<dynamic> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

Stream<dynamic> _authStateChanges() {
  try {
    return Supabase.instance.client.auth.onAuthStateChange;
  } on AssertionError {
    return const Stream<dynamic>.empty();
  }
}

bool _hasActiveSession() {
  try {
    return Supabase.instance.client.auth.currentSession != null;
  } on AssertionError {
    return false;
  }
}

final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.splash,

  refreshListenable: GoRouterRefreshStream(_authStateChanges()),

  redirect: (context, state) {
    final isLoggedIn = _hasActiveSession();

    final currentPath = state.matchedLocation;

    final isAuthRoute =
        currentPath == AppRoutes.login ||
        currentPath == AppRoutes.register ||
        currentPath == AppRoutes.forgotPassword;

    final isProtectedRoute =
        currentPath == AppRoutes.home ||
        currentPath.startsWith('/profile') ||
        currentPath == AppRoutes.progress ||
        currentPath == AppRoutes.dailyPlan ||
        currentPath == AppRoutes.onboarding ||
        currentPath == AppRoutes.assessment ||
        currentPath == AppRoutes.assessmentResult ||
        currentPath.startsWith('/assessment/questions/') ||
        currentPath.startsWith('/skills/') ||
        currentPath.startsWith('/writing');
    final isVocabularyRoute = currentPath.startsWith('/vocabulary');
    final isGrammarRoute =
        currentPath.startsWith('/grammar-coach') ||
        currentPath == AppRoutes.reading;

    if (!isLoggedIn &&
        (isProtectedRoute || isVocabularyRoute || isGrammarRoute)) {
      return AppRoutes.login;
    }

    if (isLoggedIn && isAuthRoute) {
      return AppRoutes.splash;
    }

    return null;
  },

  routes: [
    GoRoute(
      path: AppRoutes.splash,
      builder: (context, state) => const SplashScreen(),
    ),
    GoRoute(
      path: AppRoutes.login,
      builder: (context, state) => const LoginScreen(),
    ),
    GoRoute(
      path: AppRoutes.register,
      builder: (context, state) => const RegisterScreen(),
    ),
    GoRoute(
      path: AppRoutes.forgotPassword,
      builder: (context, state) => const ForgotPasswordScreen(),
    ),
    GoRoute(
      path: AppRoutes.assessment,
      builder: (context, state) => const AssessmentScreen(),
    ),
    GoRoute(
      path: AppRoutes.assessmentResult,
      builder: (context, state) => AssessmentResultScreen(
        result: state.extra is Map<String, dynamic>
            ? state.extra! as Map<String, dynamic>
            : const {},
      ),
    ),
    GoRoute(
      path: AppRoutes.onboarding,
      builder: (context, state) => const OnboardingScreen(),
    ),
    GoRoute(
      path: AppRoutes.home,
      pageBuilder: (context, state) => CustomTransitionPage<void>(
        key: state.pageKey,
        child: const HomeScreen(),
        transitionDuration: const Duration(milliseconds: 300),
        reverseTransitionDuration: const Duration(milliseconds: 300),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    ),
    GoRoute(
      path: AppRoutes.profile,
      builder: (context, state) => const HomeScreen(initialTab: 4),
    ),
    GoRoute(
      path: AppRoutes.profileEdit,
      builder: (context, state) => const ProfileEditScreen(),
    ),
    GoRoute(
      path: AppRoutes.progress,
      builder: (context, state) => const HomeScreen(initialTab: 3),
    ),
    GoRoute(
      path: AppRoutes.dailyPlan,
      builder: (context, state) => const DailyPlanScreen(),
    ),
    GoRoute(
      path: AppRoutes.skillDetail,
      builder: (context, state) {
        final skill = Skill.values.byName(state.pathParameters['skill']!);
        return SkillDetailRouteScreen(skill: skill);
      },
    ),
    GoRoute(
      path: AppRoutes.skillExpedition,
      builder: (context, state) {
        final skill = Skill.values.byName(state.pathParameters['skill']!);
        return SkillExpeditionRouteScreen(skill: skill);
      },
    ),
    GoRoute(
      path: AppRoutes.writing,
      builder: (context, state) => const HomeScreen(initialTab: 1),
    ),
    GoRoute(
      path: AppRoutes.reading,
      builder: (context, state) => const ReadingScreen(),
    ),
    GoRoute(
      path: AppRoutes.grammarCoach,
      builder: (context, state) =>
          GrammarCoachScreen(initialTopic: state.uri.queryParameters['topic']),
    ),
    GoRoute(
      path: AppRoutes.writingTask,
      builder: (context, state) => WritingTaskDetailScreen(
        taskId: int.parse(state.pathParameters['taskId']!),
        submissionId: state.uri.queryParameters['draftId'],
      ),
    ),
    GoRoute(
      path: AppRoutes.writingSubmission,
      builder: (context, state) => WritingResultScreen(
        submissionId: state.pathParameters['submissionId']!,
      ),
    ),
    GoRoute(
      path: AppRoutes.writingGrammarRule,
      builder: (context, state) => WritingGrammarRuleScreen(
        submissionId: state.pathParameters['submissionId']!,
        correctionIndex: int.parse(state.pathParameters['correctionIndex']!),
      ),
    ),
    GoRoute(
      path: AppRoutes.vocabulary,
      builder: (context, state) => const HomeScreen(initialTab: 2),
    ),
    GoRoute(
      path: AppRoutes.vocabularyReview,
      builder: (context, state) => const VocabularyReviewScreen(),
    ),
    GoRoute(
      path: AppRoutes.vocabularyMine,
      builder: (context, state) => const VocabularyListScreen(),
    ),
    GoRoute(
      path: AppRoutes.vocabularyHistory,
      builder: (context, state) => const VocabularyHistoryScreen(),
    ),
    GoRoute(
      path: AppRoutes.assessmentQuestions,
      builder: (context, state) => AssessmentQuestionsScreen(
        sessionId: state.pathParameters['sessionId']!,
      ),
    ),
  ],
);

class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(body: Center(child: Text(title)));
  }
}
