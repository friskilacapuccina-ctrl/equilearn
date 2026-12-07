import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:equilearn/learning/ai_tutor_page.dart';
import 'package:equilearn/learning/ai_tutor_service.dart';
import 'package:equilearn/main.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test(
    'HTTP tutor client mengirim JSON tanpa API key atau Authorization',
    () async {
      late http.Request capturedRequest;
      final service = HttpAiTutorService(
        endpoint: Uri.parse('https://tutor.example.test/api/chat'),
        clientFactory: () => MockClient((request) async {
          capturedRequest = request;
          return http.Response(
            jsonEncode({'reply': 'Kita belajar satu langkah dulu.'}),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      );

      final reply = await service.reply(
        prompt: 'Apa itu penjumlahan?',
        conversation: const [
          TutorMessage(
            role: TutorMessageRole.child,
            text: 'Aku belajar angka.',
          ),
        ],
      );

      expect(reply, 'Kita belajar satu langkah dulu.');
      expect(capturedRequest.method, 'POST');
      expect(capturedRequest.url.path, '/api/chat');
      expect(capturedRequest.headers['authorization'], isNull);
      expect(capturedRequest.body, contains('Apa itu penjumlahan?'));
      expect(capturedRequest.body, isNot(contains('OPENAI_API_KEY')));
    },
  );

  test(
    'HTTP tutor client membatasi prompt dan menyamarkan error endpoint',
    () async {
      final service = HttpAiTutorService(
        endpoint: Uri.parse('https://tutor.example.test/api/chat'),
        clientFactory: () =>
            MockClient((_) async => http.Response('error', 503)),
      );

      await expectLater(
        service.reply(prompt: 'x' * 501, conversation: const []),
        throwsA(isA<TutorServiceUnavailable>()),
      );
      await expectLater(
        service.reply(prompt: 'Tolong jelaskan.', conversation: const []),
        throwsA(isA<TutorServiceUnavailable>()),
      );
    },
  );

  testWidgets(
    'dashboard membuka chat preview yang menandai backend belum aktif',
    (WidgetTester tester) async {
      await _signIn(tester);
      final tutorButton = find.widgetWithText(FilledButton, 'Buka AI Tutor');
      await tester.scrollUntilVisible(
        tutorButton,
        240,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(tutorButton);
      await tester.pumpAndSettle();

      expect(find.text('Teman Belajar EquiLearn'), findsOneWidget);
      expect(find.textContaining('Layanan AI belum terhubung'), findsOneWidget);
      expect(find.text('Jelaskan lebih mudah'), findsOneWidget);
      expect(find.text('Berikan contoh'), findsOneWidget);
      expect(find.text('Buatkan latihan'), findsOneWidget);
      expect(find.textContaining('dibacakan otomatis'), findsOneWidget);
    },
  );

  testWidgets('pertanyaan cepat menerima balasan preview yang jujur', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: AiTutorPage(service: TutorPreviewService())),
    );

    await tester.tap(find.text('Berikan contoh'));
    await tester.pumpAndSettle();

    expect(find.text('Berikan contoh'), findsWidgets);
    expect(find.textContaining('Layanan AI belum terhubung'), findsOneWidget);
    expect(find.textContaining('belum yakin maksudnya'), findsOneWidget);
  });

  testWidgets('informasi pribadi tidak diteruskan ke service', (
    WidgetTester tester,
  ) async {
    final service = _FakeTutorService();
    await tester.pumpWidget(MaterialApp(home: AiTutorPage(service: service)));

    final input = find.byKey(const ValueKey('ai-message-input'));
    await tester.enterText(input, 'alamat rumah saya Jalan Mawar nomor 8');
    tester.testTextInput.hide();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('ai-send')));
    await tester.pumpAndSettle();

    expect(service.calls, 0);
    expect(find.textContaining('jangan kirim alamat'), findsOneWidget);
    expect(
      find.textContaining('tidak dikirim atau ditampilkan ulang'),
      findsOneWidget,
    );
    expect(find.textContaining('Jalan Mawar'), findsNothing);
  });

  testWidgets('alamat tempat tinggal tidak ditampilkan ulang', (
    WidgetTester tester,
  ) async {
    final service = _FakeTutorService();
    await tester.pumpWidget(MaterialApp(home: AiTutorPage(service: service)));

    await tester.enterText(
      find.byKey(const ValueKey('ai-message-input')),
      'Saya tinggal di Jalan Melati nomor 4',
    );
    tester.testTextInput.hide();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('ai-send')));
    await tester.pumpAndSettle();

    expect(service.calls, 0);
    expect(find.textContaining('Jalan Melati'), findsNothing);
    expect(find.textContaining('orang dewasa tepercaya'), findsOneWidget);
  });

  testWidgets('indikator proses tampil sampai service selesai', (
    WidgetTester tester,
  ) async {
    final service = _FakeTutorService()..pendingReply = Completer<String>();
    await tester.pumpWidget(MaterialApp(home: AiTutorPage(service: service)));

    await tester.enterText(
      find.byKey(const ValueKey('ai-message-input')),
      'Apa itu pola?',
    );
    tester.testTextInput.hide();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('ai-send')));
    await tester.pump();
    expect(find.text('Menyiapkan balasan…'), findsOneWidget);

    service.pendingReply!.complete('Pola adalah urutan yang berulang.');
    await tester.pumpAndSettle();
    expect(find.text('Pola adalah urutan yang berulang.'), findsOneWidget);
    expect(find.text('Menyiapkan balasan…'), findsNothing);
  });

  testWidgets('balasan sukses Nara menjadi pengumuman live region', (
    WidgetTester tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(home: AiTutorPage(service: _FakeTutorService())),
    );
    await tester.enterText(
      find.byKey(const ValueKey('ai-message-input')),
      'Apa itu pola?',
    );
    await tester.tap(find.byKey(const ValueKey('ai-send')));
    await tester.pumpAndSettle();

    expect(find.text('Jawaban berhasil setelah dicoba lagi.'), findsOneWidget);
    final data = tester
        .getSemantics(find.text('Jawaban berhasil setelah dicoba lagi.'))
        .getSemanticsData();
    expect(data.flagsCollection.isLiveRegion, isTrue);
    semantics.dispose();
  });

  testWidgets('error service menyediakan tombol coba lagi', (
    WidgetTester tester,
  ) async {
    final service = _FakeTutorService()..failNext = true;
    await tester.pumpWidget(MaterialApp(home: AiTutorPage(service: service)));

    await tester.enterText(
      find.byKey(const ValueKey('ai-message-input')),
      'Bagaimana cara berhitung?',
    );
    tester.testTextInput.hide();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('ai-send')));
    await tester.pumpAndSettle();

    expect(
      find.text('Balasan belum tersedia sekarang. Coba kirim lagi nanti.'),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('ai-retry')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('ai-retry')));
    await tester.pumpAndSettle();
    expect(find.text('Jawaban berhasil setelah dicoba lagi.'), findsOneWidget);
    expect(service.calls, 2);
  });
}

Future<void> _signIn(WidgetTester tester) async {
  await tester.pumpWidget(const EquiLearnApp());
  await tester.pumpAndSettle();
  final welcomeButton = find.text('Ayo mulai belajar');
  if (welcomeButton.evaluate().isNotEmpty) {
    await tester.ensureVisible(welcomeButton);
    await tester.tap(welcomeButton);
    await tester.pumpAndSettle();
  }
  await tester.enterText(
    find.byKey(const ValueKey('login-email')),
    'siswa@example.com',
  );
  await tester.enterText(
    find.byKey(const ValueKey('login-password')),
    'belajar123',
  );
  final loginButton = find.byKey(const ValueKey('login-submit'));
  await tester.ensureVisible(loginButton);
  await tester.tap(loginButton);
  await tester.pumpAndSettle();
  tester
      .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger))
      .hideCurrentSnackBar();
  await tester.pumpAndSettle();
}

class _FakeTutorService implements AiTutorService {
  int calls = 0;
  bool failNext = false;
  Completer<String>? pendingReply;

  @override
  String get connectionNotice => 'Backend tes lokal.';

  @override
  Future<String> reply({
    required String prompt,
    required List<TutorMessage> conversation,
  }) async {
    calls++;
    if (failNext) {
      failNext = false;
      throw const TutorServiceUnavailable();
    }
    if (pendingReply != null) return pendingReply!.future;
    return 'Jawaban berhasil setelah dicoba lagi.';
  }
}
