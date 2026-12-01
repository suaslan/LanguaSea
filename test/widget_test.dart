import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/app/app.dart';

void main() {
  testWidgets('LanguaSea app starts', (WidgetTester tester) async {
    await tester.pumpWidget(const LanguaSeaApp());

    expect(find.text('LanguaSea'), findsOneWidget);
  });
}
