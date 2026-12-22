import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/features/auth/presentation/login_screen.dart';

import 'support/fake_supabase.dart';

void main() {
  setUpAll(FakeSupabaseAuth.initialize);
  setUp(FakeSupabaseAuth.reset);

  Future<void> submit(WidgetTester tester) async {
    final button = find.widgetWithText(FilledButton, 'Giriş Yap');
    await tester.scrollUntilVisible(
      button,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  group('LoginScreen', () {
    testWidgets('renders the current login labels and actions', (tester) async {
      await FakeSupabaseAuth.pumpWidget(
        tester,
        const MaterialApp(home: LoginScreen()),
      );

      expect(find.text('LanguaSea'), findsOneWidget);
      expect(find.text('Yeniden keşfetmeye hazır mısın?'), findsOneWidget);
      expect(find.text('E-posta adresi'), findsOneWidget);
      expect(find.text('Şifre'), findsOneWidget);
      expect(find.text('Şifremi unuttum?'), findsOneWidget);
      expect(find.text('Giriş Yap'), findsOneWidget);
      expect(find.text('Kayıt Ol'), findsOneWidget);
      expect(find.byType(TextFormField), findsNWidgets(2));
    });

    testWidgets('shows required-field errors for an empty form', (
      tester,
    ) async {
      await FakeSupabaseAuth.pumpWidget(
        tester,
        const MaterialApp(home: LoginScreen()),
      );

      await submit(tester);

      expect(find.text('E-posta adresinizi girin.'), findsOneWidget);
      expect(find.text('Şifrenizi girin.'), findsOneWidget);
      expect(FakeSupabaseAuth.requests, isEmpty);
    });

    testWidgets('rejects an invalid email before contacting Supabase', (
      tester,
    ) async {
      await FakeSupabaseAuth.pumpWidget(
        tester,
        const MaterialApp(home: LoginScreen()),
      );
      await tester.enterText(find.byType(TextFormField).at(0), 'not-an-email');
      await tester.enterText(find.byType(TextFormField).at(1), 'secret1');

      await submit(tester);

      expect(find.text('Geçerli bir e-posta adresi girin.'), findsOneWidget);
      expect(FakeSupabaseAuth.requests, isEmpty);
    });

    testWidgets('rejects passwords shorter than six characters', (
      tester,
    ) async {
      await FakeSupabaseAuth.pumpWidget(
        tester,
        const MaterialApp(home: LoginScreen()),
      );
      await tester.enterText(
        find.byType(TextFormField).at(0),
        'learner@example.com',
      );
      await tester.enterText(find.byType(TextFormField).at(1), '12345');

      await submit(tester);

      expect(find.text('Şifreniz en az 6 karakter olmalıdır.'), findsOneWidget);
      expect(FakeSupabaseAuth.requests, isEmpty);
    });

    testWidgets('toggles visibility on the actual password field', (
      tester,
    ) async {
      await FakeSupabaseAuth.pumpWidget(
        tester,
        const MaterialApp(home: LoginScreen()),
      );
      final password = find.byType(TextFormField).at(1);
      EditableText editablePassword() => tester.widget<EditableText>(
        find.descendant(of: password, matching: find.byType(EditableText)),
      );

      expect(editablePassword().obscureText, isTrue);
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
    });

    testWidgets(
      'shows Supabase login errors and submits the entered credentials',
      (tester) async {
        FakeSupabaseAuth.errorMessage = 'Invalid login credentials';
        await FakeSupabaseAuth.pumpWidget(
          tester,
          const MaterialApp(home: LoginScreen()),
        );
        await tester.enterText(
          find.byType(TextFormField).at(0),
          'learner@example.com',
        );
        await tester.enterText(find.byType(TextFormField).at(1), 'secret123');

        await submit(tester);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.text('E-posta veya şifre hatalı.'), findsOneWidget);
        expect(FakeSupabaseAuth.requests, hasLength(1));
        expect(FakeSupabaseAuth.requests.single.url.path, '/auth/v1/token');
        expect(
          jsonDecode(FakeSupabaseAuth.requests.single.body),
          containsPair('email', 'learner@example.com'),
        );
      },
    );

    testWidgets('routes to the startup flow after a successful sign in', (
      tester,
    ) async {
      FakeSupabaseAuth.signInStatus = 200;
      await FakeSupabaseAuth.pumpWidget(
        tester,
        const AuthTestApp(
          initialLocation: '/login',
          screens: {'/login': LoginScreen()},
        ),
      );

      await tester.enterText(
        find.byType(TextFormField).at(0),
        'learner@example.com',
      );
      await tester.enterText(find.byType(TextFormField).at(1), 'secret123');
      await submit(tester);
      await tester.pumpAndSettle();

      expect(find.text('route:/splash'), findsOneWidget);
      expect(FakeSupabaseAuth.requests.single.url.path, '/auth/v1/token');
    });
  });
}
