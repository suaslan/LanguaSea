import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/features/auth/presentation/forgot_password_screen.dart';

import 'support/fake_supabase.dart';

void main() {
  setUpAll(FakeSupabaseAuth.initialize);
  setUp(FakeSupabaseAuth.reset);

  Future<void> submit(WidgetTester tester) async {
    final button = find.widgetWithText(
      FilledButton,
      'Sıfırlama Bağlantısı Gönder',
    );
    await tester.scrollUntilVisible(
      button,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  group('ForgotPasswordScreen', () {
    testWidgets('renders the current reset-password instructions and action', (
      tester,
    ) async {
      await FakeSupabaseAuth.pumpWidget(
        tester,
        const MaterialApp(home: ForgotPasswordScreen()),
      );

      expect(find.text('LanguaSea'), findsOneWidget);
      expect(find.text('Şifreni sıfırlamana yardımcı olalım.'), findsOneWidget);
      expect(find.text('E-posta adresi'), findsOneWidget);
      expect(find.text('Sıfırlama Bağlantısı Gönder'), findsOneWidget);
      expect(find.text('Giriş Yap'), findsOneWidget);
      expect(find.byType(TextFormField), findsOneWidget);
    });

    testWidgets('returns to login from the back action', (tester) async {
      const app = AuthTestApp(
        initialLocation: '/forgot-password',
        screens: {'/forgot-password': ForgotPasswordScreen()},
      );
      await FakeSupabaseAuth.pumpWidget(tester, app);
      await tester.tap(find.byTooltip('Geri'));
      await tester.pumpAndSettle();

      expect(find.text('route:/login'), findsOneWidget);
    });

    testWidgets('returns to login from the login action', (tester) async {
      await FakeSupabaseAuth.pumpWidget(
        tester,
        const AuthTestApp(
          initialLocation: '/forgot-password',
          screens: {'/forgot-password': ForgotPasswordScreen()},
        ),
      );
      await tester.tap(find.text('Giriş Yap'));
      await tester.pumpAndSettle();

      expect(find.text('route:/login'), findsOneWidget);
    });

    testWidgets('requires an email before submitting a recovery request', (
      tester,
    ) async {
      await FakeSupabaseAuth.pumpWidget(
        tester,
        const MaterialApp(home: ForgotPasswordScreen()),
      );
      await submit(tester);

      expect(find.text('E-posta adresinizi girin.'), findsOneWidget);
      expect(FakeSupabaseAuth.requests, isEmpty);
    });

    testWidgets('rejects an invalid email without contacting Supabase', (
      tester,
    ) async {
      await FakeSupabaseAuth.pumpWidget(
        tester,
        const MaterialApp(home: ForgotPasswordScreen()),
      );
      await tester.enterText(find.byType(TextFormField), 'not-an-email');
      await submit(tester);

      expect(find.text('Geçerli bir e-posta adresi girin.'), findsOneWidget);
      expect(FakeSupabaseAuth.requests, isEmpty);
    });

    testWidgets(
      'sends a recovery email through Supabase and shows confirmation',
      (tester) async {
        await FakeSupabaseAuth.pumpWidget(
          tester,
          const MaterialApp(home: ForgotPasswordScreen()),
        );
        await tester.enterText(
          find.byType(TextFormField),
          'learner@example.com',
        );
        await submit(tester);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(
          find.text(
            'Şifre sıfırlama bağlantısı e-posta adresinize gönderildi. Gelen kutunuzu kontrol edin.',
          ),
          findsOneWidget,
        );
        expect(FakeSupabaseAuth.requests, hasLength(1));
        expect(FakeSupabaseAuth.requests.single.url.path, '/auth/v1/recover');
        expect(
          jsonDecode(FakeSupabaseAuth.requests.single.body),
          containsPair('email', 'learner@example.com'),
        );
      },
    );

    testWidgets(
      'shows a Supabase recovery error without a network dependency',
      (tester) async {
        FakeSupabaseAuth.recoveryStatus = 400;
        FakeSupabaseAuth.errorMessage = 'Recovery is unavailable';
        await FakeSupabaseAuth.pumpWidget(
          tester,
          const MaterialApp(home: ForgotPasswordScreen()),
        );
        await tester.enterText(
          find.byType(TextFormField),
          'learner@example.com',
        );
        await submit(tester);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(
          find.text('İşlem tamamlanamadı. Lütfen tekrar dene.'),
          findsOneWidget,
        );
        expect(FakeSupabaseAuth.requests.single.url.path, '/auth/v1/recover');
      },
    );
  });
}
