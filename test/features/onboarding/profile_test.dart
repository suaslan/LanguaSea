import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/features/onboarding/data/profile.dart';

void main() {
  group('Profile', () {
    test('self-assessment does not count as a completed placement test', () {
      final profile = Profile.fromJson({
        'onboarding_completed': true,
        'assessment_completed': false,
        'self_assessed_level': 'B2',
      });

      expect(profile.onboardingCompleted, isTrue);
      expect(profile.assessmentCompleted, isFalse);
      expect(profile.selfAssessedLevel, 'B2');
      expect(profile.needsAssessment, isTrue);
    });

    test('a completed assessment prevents another placement test', () {
      final profile = Profile.fromJson({
        'onboarding_completed': true,
        'assessment_completed': true,
        'self_assessed_level': null,
      });

      expect(profile.needsAssessment, isFalse);
    });

    test('onboarding completion remains independent of assessment status', () {
      final profile = Profile.fromJson({
        'onboarding_completed': false,
        'assessment_completed': true,
      });

      expect(profile.onboardingCompleted, isFalse);
      expect(profile.assessmentCompleted, isTrue);
      expect(profile.needsAssessment, isFalse);
    });

    test(
      'missing AI preference remains unknown instead of granting consent',
      () {
        final profile = Profile.fromJson({
          'onboarding_completed': true,
          'assessment_completed': false,
        });

        expect(profile.allowAiWritingEvaluation, isNull);
      },
    );
  });
}
