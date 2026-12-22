import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/features/auth/presentation/register_screen.dart';

import 'support/fake_supabase.dart';

void main() {
  setUpAll(FakeSupabaseAuth.initialize);
  setUp(FakeSupabaseAuth.reset);

  Future<void> openRegister(WidgetTester tester) async {
    await FakeSupabaseAuth.pumpWidget(
      tester,
      const MaterialApp(home: RegisterScreen()),
    );
  }

  Future<void> enterForm(
    WidgetTester tester, {
    String name = 'Sudenaz Akdaş',
    String email = 'learner@example.com',
    String password = 'secret123',
    String confirmPassword = 'secret123',
  }) async {
    final fields = find.byType(TextFormField);
    for (final entry in <(int, String)>[
      (0, name),
      (1, email),
      (2, password),
      (3, confirmPassword),
    ]) {
      await tester.ensureVisible(fields.at(entry.$1));
      await tester.enterText(fields.at(entry.$1), entry.$2);
    }
  }

  Future<void> submit(WidgetTester tester) async {
    final button = find.widgetWithText(FilledButton, 'Kayıt Ol');
    await tester.scrollUntilVisible(
      button,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  Future<void> acceptTerms(WidgetTester tester) async {
    final checkbox = find.byType(Checkbox);
    await tester.scrollUntilVisible(
      checkbox,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(checkbox);
    await tester.pumpAndSettle();
  }

  group('RegisterScreen', () {
    testWidgets('renders the current account form and terms requirement', (
      tester,
    ) async {
      await openRegister(tester);

      expect(find.text('LanguaSea'), findsOneWidget);
      expect(find.text('Hesap Oluştur'), findsOneWidget);
      expect(find.text('Ad Soyad'), findsOneWidget);
      expect(find.text('E-posta adresi'), findsOneWidget);
      expect(find.text('Şifre'), findsOneWidget);
      expect(find.text('Şifre Tekrarı'), findsOneWidget);
      expect(
        find.text(
          'Kullanım koşullarını ve gizlilik politikasını kabul ediyorum.',
        ),
        findsOneWidget,
      );
      expect(find.widgetWithText(FilledButton, 'Kayıt Ol'), findsOneWidget);
      expect(find.byType(TextFormField), findsNWidgets(4));
    });

    testWidgets('shows all required-field validation messages', (tester) async {
      await openRegister(tester);
      await acceptTerms(tester);
      await submit(tester);

      expect(find.text('Adınızı ve soyadınızı girin.'), findsOneWidget);
      expect(find.text('E-posta adresinizi girin.'), findsOneWidget);
      expect(find.text('Şifre oluşturun.'), findsOneWidget);
      expect(find.text('Şifrenizi tekrar girin.'), findsOneWidget);
      expect(FakeSupabaseAuth.requests, isEmpty);
    });

    testWidgets('rejects an invalid email before calling Supabase', (
      tester,
    ) async {
      await openRegister(tester);
      await enterForm(tester, email: 'invalid-address');
      await acceptTerms(tester);
      await submit(tester);

      expect(find.text('Geçerli bir e-posta adresi girin.'), findsOneWidget);
      expect(FakeSupabaseAuth.requests, isEmpty);
    });

    testWidgets('requires a six-character password', (tester) async {
      await openRegister(tester);
      await enterForm(tester, password: '12345', confirmPassword: '12345');
      await acceptTerms(tester);
      await submit(tester);

      expect(find.text('Şifreniz en az 6 karakter olmalıdır.'), findsOneWidget);
      expect(FakeSupabaseAuth.requests, isEmpty);
    });

    testWidgets('requires matching password fields', (tester) async {
      await openRegister(tester);
      await enterForm(tester, confirmPassword: 'different123');
      await acceptTerms(tester);
      await submit(tester);

      expect(find.text('Şifreler eşleşmiyor.'), findsOneWidget);
      expect(FakeSupabaseAuth.requests, isEmpty);
    });

    testWidgets('toggles visibility on the password field', (tester) async {
      await openRegister(tester);
      final password = find.byType(TextFormField).at(2);
      EditableText editablePassword() => tester.widget<EditableText>(
        find.descendant(of: password, matching: find.byType(EditableText)),
      );

      expect(editablePassword().obscureText, isTrue);
      await tester.ensureVisible(password);
      await tester.tap(
        find.descendant(of: password, matching: find.byType(IconButton)),
      );
      await tester.pump();
      expect(editablePassword().obscureText, isFalse);
      await tester.tap(
        find.descendant(of: password, matching: find.byType(IconButton)),
      );
      await tester.pump();
      expect(editablePassword().obscureText, isTrue);
      expect(
        tester
            .widget<EditableText>(
              find.descendant(
                of: find.byType(TextFormField).at(3),
                matching: find.byType(EditableText),
              ),
            )
            .obscureText,
        isTrue,
      );
    });

    testWidgets('does not call Supabase until terms are accepted', (
      tester,
    ) async {
      await openRegister(tester);
      await enterForm(tester);
      await submit(tester);

      expect(
        find.text('Devam etmek için kullanım koşullarını kabul edin.'),
        findsOneWidget,
      );
      expect(FakeSupabaseAuth.requests, isEmpty);
    });

    testWidgets('submits the registration and routes to login on success', (
      tester,
    ) async {
      await FakeSupabaseAuth.pumpWidget(
        tester,
        const AuthTestApp(
          initialLocation: '/register',
          screens: {'/register': RegisterScreen()},
        ),
      );
      await enterForm(tester);
      await acceptTerms(tester);
      await submit(tester);

      expect(find.text('route:/login'), findsOneWidget);
      expect(
        find.text('Kayıt başarılı! E-posta adresinizi kontrol edin.'),
        findsOneWidget,
      );
      expect(FakeSupabaseAuth.requests, hasLength(1));
      expect(FakeSupabaseAuth.requests.single.url.path, '/auth/v1/signup');
      final requestBody = jsonDecode(
        FakeSupabaseAuth.requests.single.body,
      ) as Map<String, dynamic>;
      expect(requestBody['email'], 'learner@example.com');
      expect(requestBody['password'], 'secret123');
      expect(requestBody['data']['full_name'], 'Sudenaz Akdaş');
    });

    testWidgets('shows Supabase registration errors for valid form data', (
      tester,
    ) async {
      FakeSupabaseAuth.signUpStatus = 400;
      FakeSupabaseAuth.errorMessage = 'User already registered';
      await openRegister(tester);
      await enterForm(tester);
      await acceptTerms(tester);
      await submit(tester);

      expect(find.text('Bu e-posta ile zaten bir hesap var.'), findsOneWidget);
      expect(FakeSupabaseAuth.requests.single.url.path, '/auth/v1/signup');
    });
  });
}
