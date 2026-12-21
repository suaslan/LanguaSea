class AppRoutes {
  AppRoutes._();

  static const String splash = '/splash';
  static const String login = '/login';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';
  static const String onboarding = '/onboarding';
  static const String assessment = '/assessment';
  static const String assessmentResult = '/assessment-result';
  static const String home = '/home';
  static const String profile = '/profile';
  static const String profileEdit = '/profile/edit';
  static const String progress = '/progress';
  static const String dailyPlan = '/daily-plan';
  static const String skillDetail = '/skills/:skill';
  static const String skillExpedition = '/skills/:skill/expedition';
  static const String assessmentQuestions = '/assessment/questions/:sessionId';
  static const String writing = '/writing';
  static const String grammarCoach = '/grammar-coach';
  static const String reading = '/reading';
  static const String writingTask = '/writing/tasks/:taskId';
  static const String writingSubmission = '/writing/submissions/:submissionId';
  static const String writingGrammarRule =
      '/writing/submissions/:submissionId/rules/:correctionIndex';
  static const String vocabulary = '/vocabulary';
  static const String vocabularyReview = '/vocabulary/review';
  static const String vocabularyMine = '/vocabulary/mine';
  static const String vocabularyHistory = '/vocabulary/history';

  static String writingTaskPath(int taskId, {String? draftId}) {
    final path = '/writing/tasks/$taskId';
    return draftId == null ? path : '$path?draftId=$draftId';
  }

  static String writingSubmissionPath(String submissionId) =>
      '/writing/submissions/$submissionId';

  static String writingGrammarRulePath(
    String submissionId,
    int correctionIndex,
  ) => '/writing/submissions/$submissionId/rules/$correctionIndex';

  static String assessmentQuestionsPath(String sessionId) =>
      '/assessment/questions/$sessionId';

  static String skillDetailPath(String skill) => '/skills/$skill';

  static String skillExpeditionPath(String skill) =>
      '/skills/$skill/expedition';
}
