
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/app/app.dart';
import 'package:frontend/features/splash/presentation/splash_screen.dart';

void main() {
  testWidgets('LanguaSea app starts with splash screen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const LanguaSeaApp());
    await tester.pump();

    expect(find.byType(SplashScreen), findsOneWidget);
  });
}
