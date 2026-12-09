// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:equilearn/main.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  testWidgets('dashboard menampilkan sapaan dan ringkasan belajar', (
    WidgetTester tester,
  ) async {
    await _signInForDashboard(tester);

    expect(find.text('EquiLearn'), findsOneWidget);
    expect(find.text('Nadia!'), findsOneWidget);
    expect(find.text('Progres belajarmu'), findsOneWidget);
    expect(find.text('Jelajahi belajar'), findsOneWidget);
  });

  testWidgets('kartu Kuis membuka menu kegiatan belajar', (
    WidgetTester tester,
  ) async {
    await _signInForDashboard(tester);
    final tile = find.byKey(const ValueKey('feature-quiz'));
    await tester.scrollUntilVisible(
      tile,
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(find.text('Pilih kegiatan belajar'), findsOneWidget);
    await _scrollTo(tester, find.text('Mulai Pretest'));
    expect(find.text('Mulai Pretest'), findsOneWidget);
    expect(find.text('Mulai Posttest'), findsOneWidget);
  });

  testWidgets('tombol aksi pada setiap kartu membuka halaman yang sesuai', (
    WidgetTester tester,
  ) async {
    await _signInForDashboard(tester);
    final materialsButton = find.widgetWithText(FilledButton, 'Lihat Materi');
    await tester.scrollUntilVisible(
      materialsButton,
      240,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(materialsButton);
    await tester.pumpAndSettle();
    expect(find.text('Materi Pembelajaran'), findsOneWidget);
    expect(find.text('Aku Mengenal Dunia Digital'), findsOneWidget);
    await tester.tap(find.byTooltip('Kembali ke dashboard'));
    await tester.pumpAndSettle();

    final actionButton = find.widgetWithText(FilledButton, 'Mulai Kuis');
    await tester.scrollUntilVisible(
      actionButton,
      220,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(actionButton);
    await tester.pumpAndSettle();
    expect(find.text('Pilih kegiatan belajar'), findsOneWidget);
  });

  testWidgets('kartu belajar tampil utuh pada ukuran layar ponsel', (
    WidgetTester tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final size in [const Size(320, 640), const Size(393, 852)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      await _signInForDashboard(tester, appKey: ValueKey(size));

      for (final title in [
        'Materi Pembelajaran',
        'Video Pembelajaran',
        'Kuis',
      ]) {
        expect(find.text(title), findsOneWidget);
      }
      expect(find.text('AI Tutor'), findsNothing);
      expect(find.text('Buka AI Tutor'), findsNothing);
      expect(find.text('Nara'), findsNothing);
      expect(find.text('Baca modul dan materi belajar.'), findsOneWidget);
      expect(find.text('7 modul tersedia'), findsOneWidget);
      expect(find.text('Video dan ringkasan tersedia'), findsOneWidget);
      expect(find.text('Lihat Materi'), findsOneWidget);
      expect(find.text('Lihat Video'), findsOneWidget);
      expect(find.text('Mulai Kuis'), findsOneWidget);
      final layoutError = tester.takeException();
      expect(layoutError, isNull, reason: 'Ukuran layar: $size');
    }
  });

  testWidgets('skala teks default tidak diperbesar berlebihan di ponsel', (
    WidgetTester tester,
  ) async {
    await _signInForDashboard(tester);
    final textContext = tester.element(find.text('EquiLearn'));
    expect(MediaQuery.textScalerOf(textContext).scale(1), 1.0);
  });

  testWidgets('dashboard aman di layar sangat pendek tanpa overflow', (
    WidgetTester tester,
  ) async {
    addTearDown(tester.view.reset);

    // A Column lays its non-flexible NavigationBar (68px) out at full
    // height, so viewports shorter than that used to overflow by
    // 68 - height pixels. Every short size must now be scrollable instead.
    for (final size in [
      const Size(800, 60),
      const Size(800, 40),
      const Size(800, 70),
      const Size(800, 120),
    ]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      await _signInForDashboard(tester, appKey: ValueKey(size));
      expect(tester.takeException(), isNull, reason: 'Ukuran layar: $size');
    }
  });

  testWidgets('halaman sapaan dan login aman di layar pendek', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(600, 150);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const EquiLearnApp());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'Halaman sapaan');

    final welcomeButton = find.text('Ayo mulai belajar');
    await tester.ensureVisible(welcomeButton);
    await tester.tap(welcomeButton);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'Halaman login');

    final emailField = find.byKey(const ValueKey('login-email'));
    await tester.ensureVisible(emailField);
    expect(tester.takeException(), isNull, reason: 'Formulir login');
  });

  testWidgets('sentuhan pertama melanjutkan ucapan yang ditolak browser', (
    WidgetTester tester,
  ) async {
    const ttsChannel = MethodChannel('flutter_tts');
    final ttsCalls = <String>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(ttsChannel, (call) async {
          ttsCalls.add(call.method);
          if (call.method == 'getVoices') return <Object>[];
          return true;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(ttsChannel, null),
    );

    await tester.pumpWidget(const EquiLearnApp());
    await tester.pumpAndSettle();
    // Halaman sapaan membacakan salam otomatis; penemuan suara menunggu
    // beberapa kali percobaan singkat sebelum ucapan dikirim.
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(ttsCalls, contains('speak'));

    // Chromium menolak ucapan otomatis sebelum ada sentuhan pengguna.
    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage(
          'flutter_tts',
          const StandardMethodCodec().encodeMethodCall(
            const MethodCall('speak.onError', 'not-allowed'),
          ),
          (_) {},
        );
    await tester.pump();
    final speaksAfterBlock = ttsCalls.where((m) => m == 'speak').length;

    // Menyentuh area mana pun (bukan tombol) harus memutar ulang ucapan
    // Nara dari dalam gestur itu sendiri.
    await tester.tap(find.text('EquiLearn'));
    await tester.pumpAndSettle();
    expect(
      ttsCalls.where((m) => m == 'speak').length,
      greaterThan(speaksAfterBlock),
    );
  });
}

Future<void> _scrollTo(WidgetTester tester, Finder target) async {
  final scrollable = find.byType(Scrollable).last;
  for (var attempt = 0; target.evaluate().isEmpty && attempt < 20; attempt++) {
    await tester.drag(scrollable, const Offset(0, -400));
    await tester.pumpAndSettle();
  }
  expect(target, findsOneWidget);
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
}

Future<void> _signInForDashboard(WidgetTester tester, {Key? appKey}) async {
  SharedPreferences.setMockInitialValues({});
  await tester.pumpWidget(EquiLearnApp(key: appKey));
  await tester.pumpAndSettle();
  final welcomeButton = find.text('Ayo mulai belajar');
  if (welcomeButton.evaluate().isNotEmpty) {
    await tester.ensureVisible(welcomeButton);
    await tester.tap(welcomeButton);
    await tester.pumpAndSettle();
  }
  final emailField = find.byKey(const ValueKey('login-email'));
  await tester.ensureVisible(emailField);
  await tester.enterText(emailField, 'nadia@example.com');
  final passwordField = find.byKey(const ValueKey('login-password'));
  await tester.ensureVisible(passwordField);
  await tester.enterText(passwordField, 'belajar123');
  final loginButton = find.byKey(const ValueKey('login-submit'));
  await tester.ensureVisible(loginButton);
  await tester.tap(loginButton);
  await tester.pumpAndSettle();
  tester
      .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger))
      .hideCurrentSnackBar();
  await tester.pumpAndSettle();
}
