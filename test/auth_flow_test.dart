import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:equilearn/main.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  testWidgets('login dan registrasi dapat berpindah halaman', (
    WidgetTester tester,
  ) async {
    await _openLogin(tester);

    expect(find.text('Masuk ke EquiLearn'), findsOneWidget);
    final registerLink = find.byKey(const ValueKey('open-register'));
    await tester.ensureVisible(registerLink);
    await tester.tap(registerLink);
    await tester.pumpAndSettle();
    expect(find.text('Buat akun EquiLearn'), findsOneWidget);
    expect(
      find.textContaining('Jangan gunakan kata sandi penting di demo ini.'),
      findsOneWidget,
    );

    final loginLink = find.byKey(const ValueKey('open-login'));
    await tester.ensureVisible(loginLink);
    await tester.tap(loginLink);
    await tester.pumpAndSettle();
    expect(find.text('Masuk ke EquiLearn'), findsOneWidget);
  });

  testWidgets('login dan registrasi menampilkan validasi yang mudah dipahami', (
    WidgetTester tester,
  ) async {
    await _openLogin(tester);
    final loginButton = find.byKey(const ValueKey('login-submit'));
    await tester.ensureVisible(loginButton);
    await tester.tap(loginButton);
    await tester.pumpAndSettle();

    expect(find.text('Masukkan alamat email.'), findsOneWidget);
    expect(find.text('Masukkan kata sandi.'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('login-email')),
      'email-tidak-valid',
    );
    await tester.enterText(
      find.byKey(const ValueKey('login-password')),
      'pendek',
    );
    await tester.tap(loginButton);
    await tester.pumpAndSettle();
    expect(
      find.text('Periksa format email, contoh: nama@email.com.'),
      findsOneWidget,
    );
    expect(find.text('Kata sandi minimal 8 karakter.'), findsOneWidget);

    final registerLink = find.byKey(const ValueKey('open-register'));
    await tester.ensureVisible(registerLink);
    await tester.tap(registerLink);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('register-submit')));
    await tester.tap(find.byKey(const ValueKey('register-submit')));
    await tester.pumpAndSettle();

    expect(find.text('Masukkan nama lengkap.'), findsOneWidget);
    expect(find.text('Masukkan alamat email.'), findsOneWidget);
    expect(find.text('Masukkan kata sandi.'), findsOneWidget);
    expect(find.text('Ulangi kata sandi untuk konfirmasi.'), findsOneWidget);
  });

  testWidgets(
    'registrasi berhasil membuka dashboard lalu logout membersihkan stack',
    (WidgetTester tester) async {
      await _openLogin(tester);
      final registerLink = find.byKey(const ValueKey('open-register'));
      await tester.ensureVisible(registerLink);
      await tester.tap(registerLink);
      await tester.pumpAndSettle();

      final nameField = find.byKey(const ValueKey('register-name'));
      await tester.ensureVisible(nameField);
      await tester.enterText(nameField, 'Nadia');
      final emailField = find.byKey(const ValueKey('register-email'));
      await tester.ensureVisible(emailField);
      await tester.enterText(emailField, 'nadia@example.com');
      final passwordField = find.byKey(const ValueKey('register-password'));
      await tester.ensureVisible(passwordField);
      await tester.enterText(passwordField, 'belajar123');
      final confirmationField = find.byKey(
        const ValueKey('register-confirm-password'),
      );
      await tester.ensureVisible(confirmationField);
      await tester.enterText(confirmationField, 'berbeda123');
      final submitButton = find.byKey(const ValueKey('register-submit'));
      tester.testTextInput.hide();
      await tester.pumpAndSettle();
      await tester.ensureVisible(submitButton);
      await tester.tap(submitButton);
      await tester.pumpAndSettle();
      expect(find.text('Kata sandi belum sama.'), findsOneWidget);

      await tester.ensureVisible(confirmationField);
      await tester.enterText(confirmationField, 'belajar123');
      tester.testTextInput.hide();
      await tester.pumpAndSettle();
      await tester.ensureVisible(submitButton);
      await tester.tap(submitButton);
      await tester.pumpAndSettle();
      expect(find.text('Nadia!'), findsOneWidget);
      expect(find.textContaining('Akun demo dibuat.'), findsOneWidget);

      tester
          .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger))
          .hideCurrentSnackBar();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Profil'));
      await tester.pumpAndSettle();
      expect(find.text('Nadia'), findsOneWidget);
      expect(find.text('nadia@example.com'), findsOneWidget);

      final logoutButton = find.byKey(const ValueKey('logout-button-body'));
      await tester.scrollUntilVisible(
        logoutButton,
        240,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(logoutButton);
      await tester.pumpAndSettle();
      expect(find.text('Keluar dari akun?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Keluar'));
      await tester.pumpAndSettle();
      expect(find.text('Masuk ke EquiLearn'), findsOneWidget);
      expect(find.text('Nadia!'), findsNothing);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Masuk ke EquiLearn'), findsOneWidget);
      expect(find.text('Profil'), findsNothing);
    },
  );

  testWidgets('login prototipe menampilkan dashboard dan profil pengguna', (
    WidgetTester tester,
  ) async {
    await _openLogin(tester);

    final emailField = find.byKey(const ValueKey('login-email'));
    await tester.ensureVisible(emailField);
    await tester.enterText(emailField, 'n.cahya@example.com');
    final passwordField = find.byKey(const ValueKey('login-password'));
    await tester.ensureVisible(passwordField);
    await tester.enterText(passwordField, 'belajar123');
    final loginButton = find.byKey(const ValueKey('login-submit'));
    await tester.ensureVisible(loginButton);
    await tester.tap(loginButton);
    await tester.pumpAndSettle();

    expect(find.text('N Cahya!'), findsOneWidget);
    expect(
      find.textContaining('Berhasil masuk. Sesi tersimpan'),
      findsOneWidget,
    );

    tester
        .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger))
        .hideCurrentSnackBar();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    expect(find.text('N Cahya'), findsOneWidget);
    expect(find.text('n.cahya@example.com'), findsOneWidget);
  });

  testWidgets('kata sandi dapat ditampilkan dan disembunyikan', (
    WidgetTester tester,
  ) async {
    await _openLogin(tester);
    final editablePassword = find.descendant(
      of: find.byKey(const ValueKey('login-password')),
      matching: find.byType(EditableText),
    );
    expect(tester.widget<EditableText>(editablePassword).obscureText, isTrue);

    await tester.tap(find.byTooltip('Tampilkan kata sandi'));
    await tester.pumpAndSettle();
    expect(tester.widget<EditableText>(editablePassword).obscureText, isFalse);

    await tester.tap(find.byTooltip('Sembunyikan kata sandi'));
    await tester.pumpAndSettle();
    expect(tester.widget<EditableText>(editablePassword).obscureText, isTrue);
  });
}

Future<void> _openLogin(WidgetTester tester) async {
  await tester.pumpWidget(const EquiLearnApp());
  await tester.pumpAndSettle();
  final welcomeButton = find.text('Ayo mulai belajar');
  if (welcomeButton.evaluate().isNotEmpty) {
    await tester.ensureVisible(welcomeButton);
    await tester.tap(welcomeButton);
    await tester.pumpAndSettle();
  }
}
