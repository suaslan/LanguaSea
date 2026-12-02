import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/features/auth/presentation/register_screen.dart';

void main() {
  Future<void> openRegister(WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: RegisterScreen(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> fillValidForm(
    WidgetTester tester, {
    String email = 'test@example.com',
    String password = '123456',
    String confirmPassword = '123456',
  }) async {
    final fields = find.byType(TextFormField);

    await tester.enterText(fields.at(0), 'Sudenaz Akdaş');
    await tester.enterText(fields.at(1), email);
    await tester.enterText(fields.at(2), password);
    await tester.enterText(fields.at(3), confirmPassword);

    await tester.pumpAndSettle();
  }

  Future<void> submitForm(WidgetTester tester) async {
    final button = find.text('Kay\u0131t Ol');
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  group('RegisterScreen', () {
    testWidgets('kayıt ekranını ve form alanlarını gösterir', (tester) async {
      await openRegister(tester);

      expect(find.text('LanguaSea'), findsOneWidget);
      expect(find.text('Hesap Oluştur'), findsOneWidget);
      expect(find.text('Ad Soyad'), findsOneWidget);
      expect(find.text('E-posta adresi'), findsOneWidget);
      expect(find.text('Şifre'), findsOneWidget);
      expect(find.text('Şifre Tekrar'), findsOneWidget);
      expect(find.text('Kay\u0131t Ol'), findsOneWidget);
    });

    testWidgets('boş alanlar için doğrulama hataları gösterir', (tester) async {
      await openRegister(tester);
      await submitForm(tester);

      expect(find.text('Adınızı ve soyadınızı girin.'), findsOneWidget);
      expect(find.text('E-posta adresinizi girin.'), findsOneWidget);
      expect(find.text('Şifrenizi girin.'), findsOneWidget);
      expect(find.text('Şifrenizi tekrar girin.'), findsOneWidget);
    });

    testWidgets('geçersiz e-posta adresini kabul etmez', (tester) async {
      await openRegister(tester);

      await fillValidForm(
        tester,
        email: 'gecersiz-email',
      );

      await submitForm(tester);

      expect(
        find.text('Geçerli bir e-posta adresi girin.'),
        findsOneWidget,
      );
    });

    testWidgets('6 karakterden kısa şifreyi kabul etmez', (tester) async {
      await openRegister(tester);

      await fillValidForm(
        tester,
        password: '12345',
        confirmPassword: '12345',
      );

      await submitForm(tester);

      expect(
        find.text('Şifreniz en az 6 karakter olmalı.'),
        findsOneWidget,
      );
    });

    testWidgets('eşleşmeyen şifreler için hata gösterir', (tester) async {
      await openRegister(tester);

      await fillValidForm(
        tester,
        password: '123456',
        confirmPassword: '654321',
      );

      await submitForm(tester);

      expect(
        find.text('Şifreler birbiriyle eşleşmiyor.'),
        findsOneWidget,
      );
    });

    testWidgets('şifre görünürlüğü değiştirilebilir', (tester) async {
      await openRegister(tester);

      final visibilityButton =
          find.byIcon(Icons.visibility_off_outlined).first;

      await tester.ensureVisible(visibilityButton);
      await tester.tap(visibilityButton);
      await tester.pumpAndSettle();

      expect(
        find.byIcon(Icons.visibility_outlined),
        findsOneWidget,
      );
    });

    testWidgets('kullanım koşulları kabul edilmeden kayıt yapmaz',
        (tester) async {
      await openRegister(tester);

      await fillValidForm(tester);
      await submitForm(tester);

      expect(
        find.text('Devam etmek için kullanım koşullarını kabul edin.'),
        findsOneWidget,
      );
    });

    testWidgets('geçerli bilgilerle kayıt demo mesajını gösterir',
        (tester) async {
      await openRegister(tester);

      await fillValidForm(tester);

      final termsCheckbox = find.byType(CheckboxListTile);

await tester.ensureVisible(termsCheckbox);
await tester.pumpAndSettle();

await tester.tap(termsCheckbox);
await tester.pumpAndSettle();

      await submitForm(tester);

      expect(
        find.text(
          'Kayıt servisi henüz bağlanmadı. Bu ekran şu an demo aşamasında.',
        ),
        findsOneWidget,
      );
    });
  });
}
