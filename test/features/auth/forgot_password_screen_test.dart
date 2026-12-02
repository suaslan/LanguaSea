import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/features/auth/presentation/forgot_password_screen.dart';

void main() {
  group('ForgotPasswordScreen', () {
    testWidgets('sifre yenileme ekranini gosterir', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: ForgotPasswordScreen()),
      );

      expect(find.text('LanguaSea'), findsOneWidget);
      expect(find.text('\u015eifreni mi unuttun?'), findsOneWidget);
      expect(find.text('E-posta adresi'), findsOneWidget);
      expect(find.byType(FilledButton), findsOneWidget);
      expect(find.text('Giri\u015f Yap'), findsOneWidget);
    });

    testWidgets('bos e-posta gonderildiginde uyari gosterir',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: ForgotPasswordScreen()),
      );

      await tester.ensureVisible(find.byType(FilledButton));
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();

      expect(find.text('E-posta adresinizi girin.'), findsOneWidget);
    });
  });
}
