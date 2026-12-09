import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:frontend/features/onboarding/data/profile.dart';
import 'package:frontend/features/onboarding/data/profile_repository.dart';
import 'package:frontend/features/profile/presentation/profile_screen.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  testWidgets(
    'hides the consent switch until the server feature is available',
    (tester) async {
      final repository = FakeProfileRepository(
        _profile(consentAvailable: false, consent: null),
      );

      await tester.pumpWidget(_app(repository));
      await tester.pumpAndSettle();

      await tester.drag(find.byType(Scrollable).first, const Offset(0, -900));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Kalıcı AI izni henüz sunucuda etkin değil.'),
        findsOneWidget,
      );
      expect(find.byType(SwitchListTile), findsNothing);
    },
  );

  testWidgets('consent requires confirmation and can be revoked', (
    tester,
  ) async {
    final repository = FakeProfileRepository(
      _profile(consentAvailable: true, consent: false),
    );

    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    await tester.drag(find.byType(Scrollable).first, const Offset(0, -900));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();
    expect(find.text('AI değerlendirmesi için açık izin'), findsOneWidget);
    expect(repository.updates, isEmpty);

    await tester.tap(find.text('Onay ver'));
    await tester.pumpAndSettle();
    expect(repository.updates, [true]);
    expect(
      (tester.widget(find.byType(SwitchListTile)) as SwitchListTile).value,
      isTrue,
    );

    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();
    expect(repository.updates, [true, false]);
    expect(
      (tester.widget(find.byType(SwitchListTile)) as SwitchListTile).value,
      isFalse,
    );
  });
}

Widget _app(FakeProfileRepository repository) => ProviderScope(
  overrides: [profileRepositoryProvider.overrideWithValue(repository)],
  child: const MaterialApp(home: ProfileScreen(onBack: _noop)),
);

void _noop() {}

Profile _profile({required bool consentAvailable, required bool? consent}) =>
    Profile(
      learningGoals: const ['general'],
      dailyMinutes: 15,
      preferredLanguage: 'tr',
      selfAssessedLevel: null,
      onboardingCompleted: true,
      assessmentCompleted: true,
      aiWritingConsentAvailable: consentAvailable,
      allowAiWritingEvaluation: consent,
      skillLevels: const [],
    );

class FakeProfileRepository extends ProfileRepository {
  FakeProfileRepository(this.profile)
    : super(
        ApiClient(client: MockClient((_) async => http.Response('{}', 200))),
      );

  Profile profile;
  final List<bool> updates = [];

  @override
  Future<Profile> getMyProfile() async => profile;

  @override
  Future<void> setAiWritingConsent(bool allowed) async {
    updates.add(allowed);
    profile = Profile(
      learningGoals: profile.learningGoals,
      dailyMinutes: profile.dailyMinutes,
      preferredLanguage: profile.preferredLanguage,
      selfAssessedLevel: profile.selfAssessedLevel,
      onboardingCompleted: profile.onboardingCompleted,
      assessmentCompleted: profile.assessmentCompleted,
      aiWritingConsentAvailable: profile.aiWritingConsentAvailable,
      allowAiWritingEvaluation: allowed,
      skillLevels: profile.skillLevels,
    );
  }
}
