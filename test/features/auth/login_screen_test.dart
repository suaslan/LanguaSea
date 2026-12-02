import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/features/auth/presentation/login_screen.dart';

void main() {
  group('LoginScreen', () {
    testWidgets('giriş ekranının temel alanlarını gösterir', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: LoginScreen()),
      );

      expect(find.text('LanguaSea'), findsOneWidget);
      expect(find.text('Yeniden keşfetmeye hazır mısın?'), findsOneWidget);
      expect(find.text('E-posta adresi'), findsOneWidget);
      expect(find.text('Şifre'), findsOneWidget);
      expect(find.text('Şifremi unuttum?'), findsOneWidget);
      expect(find.text('Giriş Yap'), findsOneWidget);
      expect(find.text('Kayıt Ol'), findsOneWidget);
    });

    testWidgets('boş form gönderildiğinde doğrulama mesajlarını gösterir',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: LoginScreen()),
      );

      await tester.ensureVisible(find.text('Giriş Yap'));
      await tester.tap(find.text('Giriş Yap'));
      await tester.pumpAndSettle();

      expect(find.text('E-posta adresinizi girin.'), findsOneWidget);
      expect(find.text('Şifrenizi girin.'), findsOneWidget);
    });

    testWidgets('şifre görünürlüğü değiştirilebilir', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: LoginScreen()),
      );

      EditableText passwordField() {
        return tester.widget<EditableText>(
          find.descendant(
            of: find.byKey(const Key('password-field')),
            matching: find.byType(EditableText),
          ),
        );
      }

      expect(passwordField().obscureText, isTrue);

      await tester.tap(
        find.byKey(const Key('password-visibility-button')),
      );
      await tester.pump();

      expect(passwordField().obscureText, isFalse);
    });
  });
}
