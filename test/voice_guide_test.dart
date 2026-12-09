import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:equilearn/learning/voice_guide.dart';
import 'package:equilearn/learning/assessment_page.dart';
import 'package:equilearn/learning/learning_content.dart';
import 'package:equilearn/learning/learning_progress.dart';
import 'package:equilearn/learning/quiz_page.dart';
import 'package:equilearn/learning/video_pages.dart';
import 'package:equilearn/main.dart';
// ignore: depend_on_referenced_packages
import 'package:speech_to_text_platform_interface/speech_to_text_platform_interface.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const ttsChannel = MethodChannel('flutter_tts');
  const speechChannel = MethodChannel('plugin.csdcorp.com/speech_to_text');
  final ttsCalls = <String>[];
  final ttsVolumes = <double>[];
  final speechCalls = <String>[];
  Completer<void>? speakGate;
  Completer<void>? speakStarted;

  setUp(() {
    ttsCalls.clear();
    ttsVolumes.clear();
    speechCalls.clear();
    speakGate = null;
    speakStarted = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      ..setMockMethodCallHandler(ttsChannel, (call) async {
        ttsCalls.add(call.method);
        if (call.method == 'setVolume') {
          ttsVolumes.add((call.arguments as num).toDouble());
        }
        if (call.method == 'speak') {
          if (speakStarted?.isCompleted == false) speakStarted!.complete();
          await speakGate?.future;
        }
        if (call.method == 'getVoices') return <Object>[];
        return true;
      })
      ..setMockMethodCallHandler(speechChannel, (call) async {
        speechCalls.add(call.method);
        if (call.method == 'has_permission') return false;
        if (call.method == 'initialize') return false;
        return true;
      });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      ..setMockMethodCallHandler(ttsChannel, null)
      ..setMockMethodCallHandler(speechChannel, null);
  });

  testWidgets(
    'quiz otomatis menyiapkan pengenal suara setelah narasi tanpa menunggu ketukan',
    (tester) async {
      final guide = VoiceGuide(useWindowsWhisper: false);
      final progress = LearningProgressController();
      await tester.pumpWidget(
        MaterialApp(
          home: QuizPage(
            module: learningModules.first,
            progress: progress,
            voiceGuide: guide,
          ),
        ),
      );
      await tester.pumpAndSettle();
      // Begitu narasi soal selesai, QuizPage langsung menjalankan listenOnce()
      // -> prepareListening() -> initialize() tanpa menunggu ketukan layar.
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(speechCalls, contains('initialize'));
      expect(find.textContaining('Izin mikrofon'), findsOneWidget);
      await guide.disposeVoiceGuide();
      progress.dispose();
    },
  );

  testWidgets(
    'ketukan pada area kosong mengaktifkan mikrofon dan tombol jawaban tetap menang',
    (tester) async {
      final guide = VoiceGuide(useWindowsWhisper: false);
      final progress = LearningProgressController();
      await tester.pumpWidget(
        MaterialApp(
          home: QuizPage(
            module: learningModules.first,
            progress: progress,
            voiceGuide: guide,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      speechCalls.clear();

      // Ketukan pada area kosong (di atas tombol jawaban) harus membuka
      // mikrofon sebagai alternatif tombol kecil.
      await tester.tapAt(const Offset(400, 120));
      await tester.pumpAndSettle();
      expect(speechCalls, contains('initialize'));

      // Menekan tombol jawaban tidak boleh memicu _listenForAnswer(), dan
      // langsung memilih jawaban serta memunculkan umpan balik benar.
      speechCalls.clear();
      final firstAnswer = find.byKey(const ValueKey('quiz-answer-0'));
      await tester.scrollUntilVisible(
        firstAnswer,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(firstAnswer);
      await tester.pumpAndSettle();
      expect(speechCalls, isNot(contains('listen')));
      expect(find.textContaining('Jawabanmu benar'), findsOneWidget);
      await guide.disposeVoiceGuide();
      progress.dispose();
    },
  );

  test('jawaban suara cocok dengan nomor, huruf, dan teks pilihan', () {
    const options = ['Kucing', 'Anjing', 'Burung'];
    expect(matchVoiceAnswer('dua', options), 1);
    expect(matchVoiceAnswer('pilihan b', options), 1);
    expect(matchVoiceAnswer('burung', options), 2);
    expect(matchVoiceAnswer('satu', options), 0);
    expect(matchVoiceAnswer('xyz', options), isNull);
    expect(matchVoiceAnswer('', options), isNull);
  });

  test(
    'pemeriksaan mikrofon otomatis tidak pernah memicu prompt izin',
    () async {
      final guide = VoiceGuide(useWindowsWhisper: false);
      expect(guide.isMicrophoneSessionReady, isFalse);
      expect(await guide.canStartListeningAutomatically(), isFalse);
      // Satu panggilan cek status tanpa dialog, tanpa initialize/listen.
      expect(speechCalls, ['has_permission']);
      await guide.disposeVoiceGuide();
    },
  );

  test('microphone stays idle until explicit permission preparation', () async {
    final guide = VoiceGuide(useWindowsWhisper: false);
    expect(guide.status, VoiceStatus.permissionNotRequested);
    expect(speechCalls, isEmpty);

    final permission = await guide.prepareListening();
    expect(permission, VoiceStatus.permissionDenied);
    expect(speechCalls, contains('initialize'));
    await guide.disposeVoiceGuide();
  });

  test(
    'voice guidance distinguishes child friendly listening outcomes',
    () async {
      final guide = VoiceGuide(useWindowsWhisper: false);
      expect(
        guide.messageFor(VoiceStatus.permissionDenied),
        contains('Izin mikrofon'),
      );
      expect(
        guide.messageFor(VoiceStatus.permissionDeniedPermanently),
        contains('Setelan'),
      );
      expect(
        guide.messageFor(VoiceStatus.unavailable),
        contains('belum tersedia'),
      );
      expect(
        guide.messageFor(VoiceStatus.noSpeech),
        contains('belum mendengar'),
      );
      expect(
        guide.messageFor(VoiceStatus.unrecognized),
        contains('belum mengenali'),
      );
      expect(guide.messageFor(VoiceStatus.cancelled), contains('dihentikan'));
      expect(guide.classifyUnrecognized(), VoiceStatus.unrecognized);
      expect(guide.status, VoiceStatus.unrecognized);
      await guide.disposeVoiceGuide();
    },
  );

  // SpeechToText is a process-wide singleton whose initialize() result is
  // cached, so this success-path test must run after every test that expects
  // initialize to reach the platform and fail.
  testWidgets(
    'quiz otomatis mendengarkan setelah narasi ketika izin sudah diberikan',
    (tester) async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(speechChannel, (call) async {
            speechCalls.add(call.method);
            if (call.method == 'has_permission') return true;
            if (call.method == 'initialize') return true;
            if (call.method == 'locales') {
              return <String>['id_ID:Bahasa Indonesia'];
            }
            if (call.method == 'listen') {
              SpeechToTextPlatform.instance.onStatus?.call('listening');
              SpeechToTextPlatform.instance.onStatus?.call('notListening');
            }
            return true;
          });
      final guide = VoiceGuide(useWindowsWhisper: false);
      final progress = LearningProgressController();
      await tester.pumpWidget(
        MaterialApp(
          home: QuizPage(
            module: learningModules.first,
            progress: progress,
            voiceGuide: guide,
          ),
        ),
      );
      await tester.pumpAndSettle();
      // Setelah narasi soal selesai, Nara membuka mikrofon sendiri tanpa
      // tombol, lalu meminta jawaban.
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(speechCalls, contains('initialize'));
      expect(speechCalls, contains('listen'));
      await guide.disposeVoiceGuide();
      progress.dispose();
    },
  );

  test('listenOnce membuka mikrofon dan menunggu stabilisasi 300ms sebelum bunyi siap', () async {
    final events = <String>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'HapticFeedback.vibrate' ||
              call.method == 'SystemSound.play') {
            events.add(call.method);
          }
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null),
    );

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(speechChannel, (call) async {
          events.add(call.method);
          if (call.method == 'has_permission') return true;
          if (call.method == 'initialize') return true;
          if (call.method == 'locales') {
            return <String>['id_ID:Bahasa Indonesia'];
          }
          if (call.method == 'listen') {
            SpeechToTextPlatform.instance.onStatus?.call('listening');
            Future<void>.delayed(const Duration(milliseconds: 450), () {
              SpeechToTextPlatform.instance.onStatus?.call('notListening');
            });
          }
          return true;
        });

    final guide = VoiceGuide(useWindowsWhisper: false);
    final result = await guide.listenOnce();
    expect(result.status, VoiceStatus.noSpeech);
    final listenIndex = events.indexOf('listen');
    final hapticIndex = events.indexOf('HapticFeedback.vibrate');
    final soundIndex = events.indexOf('SystemSound.play');
    expect(listenIndex, greaterThanOrEqualTo(0));
    expect(hapticIndex, greaterThan(listenIndex));
    expect(soundIndex, greaterThan(listenIndex));
    await guide.disposeVoiceGuide();
  });

  test(
    'pengenal tanpa locale Indonesia dan hening menghasilkan status tepat',
    () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(speechChannel, (call) async {
            speechCalls.add(call.method);
            if (call.method == 'has_permission') return true;
            if (call.method == 'initialize') return true;
            if (call.method == 'locales') return <String>[];
            return true;
          });
      final guide = VoiceGuide(useWindowsWhisper: false);
      expect(await guide.prepareListening(), VoiceStatus.idle);
      expect((await guide.listenOnce()).status, VoiceStatus.unavailable);
      await guide.disposeVoiceGuide();

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(speechChannel, (call) async {
            speechCalls.add(call.method);
            if (call.method == 'has_permission') return true;
            if (call.method == 'initialize') return true;
            if (call.method == 'locales') {
              return <String>['id_ID:Bahasa Indonesia'];
            }
            if (call.method == 'listen') {
              SpeechToTextPlatform.instance.onStatus?.call('listening');
              SpeechToTextPlatform.instance.onStatus?.call('notListening');
            }
            return true;
          });
      final quietGuide = VoiceGuide(useWindowsWhisper: false);
      expect(await quietGuide.prepareListening(), VoiceStatus.idle);
      expect((await quietGuide.listenOnce()).status, VoiceStatus.noSpeech);
      await quietGuide.disposeVoiceGuide();
    },
  );

  test(
    'anak dapat membatalkan sesi mendengarkan yang sedang berjalan',
    () async {
      final listeningStarted = Completer<void>();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(speechChannel, (call) async {
            speechCalls.add(call.method);
            if (call.method == 'has_permission') return true;
            if (call.method == 'initialize') return true;
            if (call.method == 'locales') {
              return <String>['id_ID:Bahasa Indonesia'];
            }
            if (call.method == 'listen') {
              SpeechToTextPlatform.instance.onStatus?.call('listening');
              if (!listeningStarted.isCompleted) {
                listeningStarted.complete();
              }
            }
            return true;
          });
      final guide = VoiceGuide(useWindowsWhisper: false);
      expect(await guide.prepareListening(), VoiceStatus.idle);
      final listening = guide.listenOnce(timeout: const Duration(seconds: 3));
      await listeningStarted.future;
      await guide.cancelListening();
      expect((await listening).status, VoiceStatus.cancelled);
      await guide.disposeVoiceGuide();
    },
  );

  test(
    'kembali ke halaman menyiapkan ulang pengenal suara dengan bersih',
    () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(speechChannel, (call) async {
            speechCalls.add(call.method);
            if (call.method == 'has_permission') return true;
            if (call.method == 'initialize') return true;
            if (call.method == 'locales') {
              return <String>['id_ID:Bahasa Indonesia'];
            }
            if (call.method == 'listen') {
              SpeechToTextPlatform.instance.onStatus?.call('listening');
              SpeechToTextPlatform.instance.onStatus?.call('notListening');
            }
            return true;
          });
      final guide = VoiceGuide(useWindowsWhisper: false);
      expect(await guide.prepareListening(), VoiceStatus.idle);
      expect((await guide.listenOnce()).status, VoiceStatus.noSpeech);
      expect(speechCalls.where((method) => method == 'listen').length, 1);

      // The route observer tears the session down when the destination page
      // closes, so the next microphone press must open the recognizer again
      // and finish from live events instead of a stale session.
      await guide.cancelListening();
      final secondPress = Stopwatch()..start();
      expect(await guide.prepareListening(), VoiceStatus.idle);
      final second = await guide.listenOnce();
      expect(second.status, VoiceStatus.noSpeech);
      expect(speechCalls.where((method) => method == 'listen').length, 2);
      // A stale session would only finish through the 12 second timeout.
      expect(secondPress.elapsed, lessThan(const Duration(seconds: 8)));
      await guide.disposeVoiceGuide();
    },
  );

  test(
    'mikrofon dengan endpoint memakai pengenal perangkat lebih dulu',
    () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(speechChannel, (call) async {
            speechCalls.add(call.method);
            if (call.method == 'has_permission') return true;
            if (call.method == 'initialize') return true;
            if (call.method == 'locales') {
              return <String>['id_ID:Bahasa Indonesia'];
            }
            if (call.method == 'listen') {
              SpeechToTextPlatform.instance.onStatus?.call('listening');
              SpeechToTextPlatform.instance.onStatus?.call('notListening');
            }
            return true;
          });
      final guide = VoiceGuide(
        useWindowsWhisper: false,
        transcriptionEndpoint: Uri.parse('http://localhost:8787'),
      );
      // The dashboard microphone keeps reporting what the device recognizer
      // heard (noSpeech here) and never blames the backend for it, even
      // though a transcription endpoint is configured.
      expect(
        await guide.prepareListening(preferServerTranscription: true),
        VoiceStatus.idle,
      );
      final result = await guide.listenOnce(preferServerTranscription: true);
      expect(result.status, VoiceStatus.noSpeech);
      expect(guide.messageFor(result.status), contains('belum mendengar'));
      await guide.disposeVoiceGuide();
    },
  );

  test('central TTS supports start, pause, resume, repeat, and stop', () async {
    final guide = VoiceGuide(useWindowsWhisper: false);
    speakGate = Completer<void>();
    speakStarted = Completer<void>();
    final initialSpeech = guide.speak('Halo, teman belajar.');
    await speakStarted!.future;
    expect(ttsCalls, contains('speak'));

    await guide.pauseSpeaking();
    expect(ttsCalls, contains('pause'));
    speakGate!.complete();
    await initialSpeech;
    await guide.resumeSpeaking();
    await guide.repeatSpeaking();
    expect(
      ttsCalls.where((method) => method == 'speak').length,
      greaterThanOrEqualTo(3),
    );
    await guide.stopSpeaking();
    expect(ttsCalls, contains('stop'));
    await guide.disposeVoiceGuide();
  });

  testWidgets('navigation stops the current app utterance', (tester) async {
    final guide = VoiceGuide(useWindowsWhisper: false);
    await tester.pumpWidget(
      MaterialApp(
        navigatorObservers: [VoiceGuideRouteObserver(guide)],
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) => const Text('Halaman lain'),
              ),
            ),
            child: const Text('Buka halaman'),
          ),
        ),
      ),
    );
    final initialStops = ttsCalls.where((method) => method == 'stop').length;
    await tester.tap(find.text('Buka halaman'));
    await tester.pumpAndSettle();
    expect(
      ttsCalls.where((method) => method == 'stop').length,
      greaterThan(initialStops),
    );
    await guide.disposeVoiceGuide();
  });

  test(
    'ucapan yang ditolak browser tidak menggantungkan antrean TTS',
    () async {
      final guide = VoiceGuide(useWindowsWhisper: false);
      await guide.speak('Selamat datang di EquiLearn.');
      expect(ttsCalls.where((m) => m == 'speak').length, 1);

      // Chromium menolak speak() yang dijalankan sebelum gestur pengguna.
      await deliverTtsPlatformEvent('speak.onError', 'not-allowed');
      await pumpEventQueue();
      expect(guide.isSpeaking, isFalse);
      expect(ttsCalls, contains('stop'));

      // Antrean langsung bebas: panggilan berikutnya segera kembali tanpa
      // menunggu ucapan yang ditolak, dan teksnya disimpan untuk gestur.
      await guide
          .speak('Nara siap membantu.')
          .timeout(const Duration(seconds: 1));
      expect(ttsCalls.where((m) => m == 'speak').length, 1);
      await guide.disposeVoiceGuide();
    },
  );

  test(
    'sentuhan pertama memutar ulang ucapan yang ditolak dengan volume 1',
    () async {
      final guide = VoiceGuide(useWindowsWhisper: false);
      await guide.speak('Halo, teman belajar!');
      await deliverTtsPlatformEvent('speak.onError', 'not-allowed');
      await pumpEventQueue();
      ttsVolumes.clear();

      guide.notifyUserGesture();
      await pumpEventQueue();

      expect(ttsCalls.where((m) => m == 'speak').length, greaterThan(1));
      expect(ttsVolumes, contains(1.0));
      // Tanpa suara id-ID di perangkat, ucapan tetap berjalan dengan suara
      // default perangkat; suara asing tidak pernah dipaksa masuk.
      expect(ttsCalls, isNot(contains('setVoice')));
      await guide.disposeVoiceGuide();
    },
  );

  test('petunjuk siap mendengarkan tidak membatalkan ucapan Nara', () async {
    final guide = VoiceGuide(useWindowsWhisper: false);
    speakGate = Completer<void>();
    speakStarted = Completer<void>();
    final speech = guide.speak('Materi hari ini sangat seru.');
    await speakStarted!.future;
    final stopsBefore = ttsCalls.where((m) => m == 'stop').length;
    final pausesBefore = ttsCalls.where((m) => m == 'pause').length;

    await guide.signalListeningReady();

    expect(ttsCalls.where((m) => m == 'stop').length, stopsBefore);
    expect(ttsCalls.where((m) => m == 'pause').length, pausesBefore);
    expect(guide.isSpeaking, isTrue);
    speakGate!.complete();
    await speech;
    await guide.disposeVoiceGuide();
  });

  test('perintah suara lanjut dan selesai dikenali dengan tepat', () {
    expect(wantsNextQuestion('lanjut'), isTrue);
    expect(wantsNextQuestion('lanjut ke soal berikutnya'), isTrue);
    expect(wantsNextQuestion('soal selanjutnya'), isTrue);
    expect(wantsNextQuestion('berikutnya'), isTrue);
    expect(wantsNextQuestion('pilihan satu'), isFalse);
    expect(wantsNextQuestion(''), isFalse);
    expect(wantsToFinish('selesai'), isTrue);
    expect(wantsToFinish('sudah selesai'), isTrue);
    expect(wantsToFinish('lanjut'), isFalse);
    expect(wantsToFinish('  '), isFalse);
  });

  testWidgets('pretest menawarkan perintah lanjut begitu jawaban tersimpan', (
    tester,
  ) async {
    final spoken = captureSpokenSentences();
    final guide = VoiceGuide(useWindowsWhisper: false);
    await tester.pumpWidget(
      MaterialApp(
        home: AssessmentPage(
          kind: AssessmentKind.pretest,
          progress: LearningProgressController(),
          voiceGuide: guide,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    spoken.clear();
    speechCalls.clear();

    final option = find.byKey(const ValueKey('assessment-option-0'));
    await tester.ensureVisible(option);
    await tester.pumpAndSettle();
    await tester.tap(option);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    expect(
      spoken.where((sentence) => sentence.contains('Pilihan A dipilih')),
      isNotEmpty,
      reason: 'jawaban yang tersimpan harus dikonfirmasikan secara netral',
    );
    expect(
      spoken.where((sentence) => sentence.contains('Katakan lanjut')),
      isNotEmpty,
      reason: 'Nara harus menawarkan kata kunci lanjut setelah menjawab',
    );
    // Setelah menjawab, sistem langsung menjalankan sesi mendengarkan untuk
    // perintah lanjut (memanggil initialize atau locales pada SpeechToText).
    expect(speechCalls.any((c) => c == 'initialize' || c == 'locales'), isTrue);
    await guide.disposeVoiceGuide();
  });

  testWidgets('kuis menawarkan perintah lanjut begitu jawaban tersimpan', (
    tester,
  ) async {
    final spoken = captureSpokenSentences();
    final guide = VoiceGuide(useWindowsWhisper: false);
    await tester.pumpWidget(
      MaterialApp(
        home: QuizPage(
          module: learningModules.first,
          progress: LearningProgressController(),
          voiceGuide: guide,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    spoken.clear();

    final answer = find.byKey(const ValueKey('quiz-answer-0'));
    await tester.scrollUntilVisible(
      answer,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(answer);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    expect(
      spoken.where((sentence) => sentence.contains('Ucapkan lanjut')),
      isNotEmpty,
      reason: 'Nara harus menawarkan kata kunci lanjut setelah menjawab',
    );
    await guide.disposeVoiceGuide();
  });

  testWidgets(
    'katalog video membacakan daftar sekali lalu hanya prompt pendek',
    (tester) async {
      final spoken = captureSpokenSentences();
      final guide = VoiceGuide(useWindowsWhisper: false);
      await tester.pumpWidget(
        MaterialApp(
          home: VideoCatalogPage(
            progress: LearningProgressController(),
            voiceGuide: guide,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      expect(
        spoken.where((sentence) => sentence.startsWith('Kita pilih video')),
        hasLength(1),
        reason: 'daftar video hanya boleh dibacakan sekali saat halaman buka',
      );

      // Ketukan pada area kosong tidak boleh memutar pengumuman penuh lagi:
      // cukup prompt pendek, lalu mikrofon dibuka dari gestur itu.
      await tester.tap(find.text('Pilih video belajar'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      expect(
        spoken.where((sentence) => sentence.startsWith('Kita pilih video')),
        hasLength(1),
        reason: 'pengumuman penuh tidak boleh terpicu ulang oleh ketukan',
      );
      expect(
        spoken.where(
          (sentence) => sentence.contains('Dengarkan pilihan video'),
        ),
        isNotEmpty,
        reason: 'ketukan cukup mengulang prompt pendek',
      );
      await guide.disposeVoiceGuide();
    },
  );
}

/// Re-registers the TTS mock so a test can read the exact sentences Nara
/// speaks instead of only the platform methods she used.
List<String> captureSpokenSentences() {
  const ttsChannel = MethodChannel('flutter_tts');
  final spoken = <String>[];
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(ttsChannel, (call) async {
        if (call.method == 'speak') {
          spoken.add(call.arguments as String);
        }
        if (call.method == 'getVoices') return <Object>[];
        return true;
      });
  return spoken;
}

/// Simulates an event the platform sends to the app over the flutter_tts
/// channel, e.g. the browser reporting that it blocked a speak() call.
Future<void> deliverTtsPlatformEvent(String method, Object? arguments) {
  return TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .handlePlatformMessage(
        'flutter_tts',
        const StandardMethodCodec().encodeMethodCall(
          MethodCall(method, arguments),
        ),
        (_) {},
      );
}
