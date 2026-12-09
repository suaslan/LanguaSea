import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/features/onboarding/data/profile.dart';
import 'package:frontend/features/onboarding/data/profile_repository.dart';
import 'package:frontend/features/profile/presentation/profile_edit_screen.dart';

void main() {
  testWidgets('profile preferences can be changed in the edit form', (
    tester,
  ) async {
    final profile = Profile(
      learningGoals: const ['daily'],
      dailyMinutes: 15,
      preferredLanguage: 'tr',
      selfAssessedLevel: 'A1',
      onboardingCompleted: true,
      assessmentCompleted: true,
      skillLevels: const [],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [myProfileProvider.overrideWith((ref) async => profile)],
        child: const MaterialApp(home: ProfileEditScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Günlük çalışma süresi: 15 dakika'), findsOneWidget);
    expect(find.text('A1'), findsOneWidget);
    await tester.tap(find.text('İş hayatı'));
    await tester.pumpAndSettle();
    expect(find.text('İş hayatı'), findsOneWidget);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -700));
    await tester.pumpAndSettle();
    expect(find.text('Değişiklikleri kaydet'), findsOneWidget);
  });
}
