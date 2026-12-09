import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:universal_io/io.dart';

import 'package:flutter/foundation.dart' show kDebugMode, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'
    show HapticFeedback, SystemSound, SystemSoundType;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;
import 'package:record/record.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'whisper_platform.dart';

enum VoiceStatus {
  permissionNotRequested,
  requestingPermission,
  permissionDenied,
  permissionDeniedPermanently,
  unavailable,
  listening,
  noSpeech,
  recognized,
  unrecognized,
  cancelled,
  idle,
}

class VoiceRecognitionResult {
  const VoiceRecognitionResult(this.status, {this.transcript});

  final VoiceStatus status;
  final String? transcript;
}

/// Jeda stabilisasi antara ucapan/kue mikrofon Nara dan recognizer benar-benar
/// dimulai. Membuka recognizer seketika membuatnya masih mendengar sisa audio
/// TTS (atau klik kue) sehingga kata pertama pengguna terpotong; setiap giliran
/// mendengarkan menunggu di sini lebih dulu.
Future<void> settleBeforeListening() =>
    Future<void>.delayed(const Duration(milliseconds: 300));

/// Owns the app's single TTS engine and voice-input session.
///
/// Speech recognition is only initialized by an explicit user action. A false
/// initialization result is not cached, so a later tap can retry after a
/// permission change in system settings.
class VoiceGuide extends ChangeNotifier {
  // Keep normal conversational pace across platforms. Android's TTS plugin
  // scales this value internally, while browser SpeechSynthesis uses it
  // directly.
  double get _speechRate => kIsWeb ? 0.92 : 0.48;
  VoiceGuide({
    FlutterTts? tts,
    bool? useWindowsWhisper,
    Uri? transcriptionEndpoint,
  }) : _tts = tts ?? FlutterTts(),
       // universal_io detects the host OS from the browser user agent, so
       // Platform.isWindows is also true in Chrome on Windows. Whisper uses
       // dart:ffi and must never be selected for a Flutter web build.
       _useWindowsWhisper =
           useWindowsWhisper ?? (!kIsWeb && Platform.isWindows),
       _transcriptionEndpoint =
           transcriptionEndpoint ?? _configuredTranscriptionEndpoint() {
    _tts.setCompletionHandler(_handleSpeechComplete);
    _tts.setStartHandler(_handleSpeechStart);
    _tts.setErrorHandler(_handleSpeechError);
  }

  final FlutterTts _tts;
  final bool _useWindowsWhisper;
  final Uri? _transcriptionEndpoint;
  final SpeechToText _speech = SpeechToText();
  AudioRecorder? _recorder;
  final WhisperController _whisper = WhisperController();
  String? _preferredVoiceName;
  // The Indonesian voice Nara actually handed to the TTS engine. It is kept so
  // every later setLanguage('id-ID') can be followed by the same setVoice.
  Map<String, String>? _activeVoice;
  List<Map<String, String>>? _availableVoices;
  Future<bool>? _initialization;
  Future<void>? _voiceSetup;
  Future<void> _speechQueue = Future<void>.value();
  int _speechGeneration = 0;
  // Bumped by every speak() so a prompt that is still waiting can be retired
  // the moment a newer prompt takes over the engine.
  int _speechSequence = 0;
  // Web Speech API recovery state: see _handleBlockedSpeech.
  bool _speechStarted = false;
  Timer? _speechStartWatchdog;
  String? _pendingGestureSpeech;
  bool _disposed = false;
  bool _speechPaused = false;
  bool _speechPlaying = false;
  Completer<VoiceRecognitionResult>? _activeRecognition;
  Completer<void>? _listeningStartedCompleter;
  String _latestRecognizedWords = '';
  String? _speechErrorCode;
  bool _speechErrorPermanent = false;
  String? _transcriptionFailure;
  String? _windowsModelPath;
  Future<void> Function()? _cancelWhisperRecognition;
  Future<String?>? _windowsListenOperation;
  Future<VoiceRecognitionResult>? _serverListenOperation;
  Future<void> Function()? _cancelServerListening;
  String? _lastSpokenText;
  Timer? _voiceRetryTimer;
  Completer<void>? _voiceRetryWait;
  VoiceStatus _status = VoiceStatus.permissionNotRequested;
  // Set once prepareListening() has verified the microphone in this session,
  // either from an explicit tap or from a permission the system already
  // granted. Automatic narration may only listen after this is true, so a
  // page entry never triggers a permission dialog on its own (audit S7).
  bool _microphoneSessionReady = false;

  /// Release builds may only reach an HTTPS backend. Debug builds may also
  /// use plain HTTP for local development servers, mirroring the rule used
  /// by the AI tutor client.
  static bool _isAllowedTranscriptionScheme(Uri uri) =>
      uri.scheme == 'https' ||
      (kDebugMode &&
          uri.scheme == 'http' &&
          (uri.host == 'localhost' ||
              uri.host == '127.0.0.1' ||
              (!kIsWeb && Platform.isAndroid && uri.host == '10.0.2.2')));

  static Uri? _configuredTranscriptionEndpoint() {
    const chatEndpoint = String.fromEnvironment('EQUILEARN_TUTOR_API_URL');
    var chatUri = Uri.tryParse(chatEndpoint.trim());
    if (chatUri != null && chatUri.hasScheme && chatUri.host.isNotEmpty) {
      if (!kIsWeb &&
          kDebugMode &&
          Platform.isAndroid &&
          (chatUri.host == 'localhost' || chatUri.host == '127.0.0.1')) {
        chatUri = chatUri.replace(host: '10.0.2.2');
      }
      if (!_isAllowedTranscriptionScheme(chatUri)) return null;
      final path = chatUri.path.replaceFirst(RegExp(r'/api/chat/?$'), '');
      // Collapse duplicate slashes so a base URL like `https://host/` still
      // yields `/api/transcribe` instead of `//api/transcribe`.
      var transcriptPath = '$path/api/transcribe'.replaceAll(
        RegExp(r'/+'),
        '/',
      );
      if (!transcriptPath.startsWith('/')) {
        transcriptPath = '/$transcriptPath';
      }
      return chatUri.replace(path: transcriptPath, query: null, fragment: null);
    }
    if (kIsWeb && kDebugMode) {
      final pageUri = Uri.base;
      if (pageUri.host.isNotEmpty) {
        return pageUri.replace(
          port: 8787,
          path: '/api/transcribe',
          query: null,
          fragment: null,
        );
      }
    }
    if (!kIsWeb && kDebugMode && Platform.isAndroid) {
      // Android emulator's 10.0.2.2 address points back to the development PC.
      return Uri.parse('http://10.0.2.2:8787/api/transcribe');
    }
    if (!kIsWeb && kDebugMode && Platform.isIOS) {
      return Uri.parse('http://127.0.0.1:8787/api/transcribe');
    }
    return null;
  }

  VoiceStatus get status => _status;
  bool get isListening => _status == VoiceStatus.listening;
  bool get isSpeaking => _speechPlaying;
  bool get isSpeechPaused => _speechPaused;
  bool get hasSpeechToRepeat => _lastSpokenText?.isNotEmpty ?? false;

  /// True once a microphone session was verified in this app session, either
  /// from a user gesture or a permission the system already granted.
  bool get isMicrophoneSessionReady => _microphoneSessionReady;

  /// Preloads the selected device voice before a user taps a speak button.
  Future<void> prepareVoice() async {
    _voiceSetup ??= _configureVoice();
    await _voiceSetup;
  }

  void _handleSpeechComplete() {
    _speechPlaying = false;
    if (!_disposed) notifyListeners();
  }

  void _handleSpeechStart() {
    _speechStarted = true;
    _speechStartWatchdog?.cancel();
    _speechStartWatchdog = null;
  }

  void _handleSpeechError(dynamic error) {
    _handleSpeechComplete();
    if (_isGestureBlockedSpeech(error)) _handleBlockedSpeech();
  }

  /// Chromium reports a speak() it refused before the first user gesture as
  /// the `not-allowed` error. Other platforms use different messages, so
  /// this recovery only ever triggers for the browser block.
  bool _isGestureBlockedSpeech(dynamic error) {
    final message = error?.toString().toLowerCase() ?? '';
    return message.contains('not-allowed') || message.contains('not allowed');
  }

  /// Recovers the TTS queue after a gesture-blocked utterance. Without this,
  /// the browser can leave the speak() future pending forever and every later
  /// utterance queues behind the dead one. The queue is reset immediately and
  /// the interrupted text is replayed from the first user touch.
  void _handleBlockedSpeech() {
    if (_disposed || _speechStarted) return;
    final text = _lastSpokenText;
    _speechGeneration++;
    _speechQueue = Future<void>.value();
    _speechPaused = false;
    _speechPlaying = false;
    if (text != null && text.isNotEmpty) _pendingGestureSpeech = text;
    _speechStartWatchdog?.cancel();
    _speechStartWatchdog = null;
    // Cancel whatever the browser still holds so its queue cannot stay wedged.
    unawaited(_ignoreTtsError(_tts.stop()));
    if (!_disposed) notifyListeners();
  }

  void _setStatus(VoiceStatus status) {
    if (_status == status) return;
    _status = status;
    if (!_disposed) notifyListeners();
  }

  /// Checks/requests microphone permission and prepares the recognizer.
  /// Call this only from a button or another clear user-initiated voice action.
  Future<VoiceStatus> prepareListening({
    bool preferServerTranscription = false,
  }) async {
    final status = await _prepareListening(
      preferServerTranscription: preferServerTranscription,
    );
    // A ready session is the gate that lets later page narration start
    // listening on its own without ever re-prompting for permission.
    if (status == VoiceStatus.idle) _microphoneSessionReady = true;
    return status;
  }

  /// Whether narration that starts without a user gesture may open the
  /// microphone right now. This never prompts: permission dialogs stay tied
  /// to an explicit tap (audit rule S7), so it only reports a permission the
  /// system already granted or a microphone this session already prepared
  /// from a user gesture.
  Future<bool> canStartListeningAutomatically() async {
    if (_disposed) return false;
    if (_microphoneSessionReady) return true;
    // Browsers cannot query microphone permission without prompting, and the
    // Windows Whisper path may download its model file; both wait for a tap.
    if (kIsWeb || _useWindowsWhisper) return false;
    try {
      // speech_to_text checks the current permission without the system
      // dialog on Android, iOS, and the browser.
      if (await _speech.hasPermission) return true;
    } catch (_) {
      // Missing platform support: fall through to the recorder check below.
    }
    if (_transcriptionEndpoint != null) {
      try {
        final recorder = _recorder ??= AudioRecorder();
        return await recorder.hasPermission(request: false);
      } catch (_) {
        return false;
      }
    }
    return false;
  }

  /// Brief haptic/click cue telling the learner Nara's microphone is open
  /// and they may speak now. Purely additive feedback: it never touches the
  /// TTS queue or any sound the app already plays, and a platform that never
  /// answers (headless test runners, devices without a vibrator) is given up
  /// on quickly so the cue can never block the listening turn itself.
  Future<void> signalListeningReady() async {
    try {
      await HapticFeedback.mediumImpact().timeout(
        const Duration(milliseconds: 400),
      );
    } catch (_) {
      // Vibrator unavailable: the spoken prompt still carries the cue.
    }
    try {
      await SystemSound.play(SystemSoundType.click)
          .timeout(const Duration(milliseconds: 400));
    } catch (_) {
      // Platforms without a click sound simply skip it.
    }
  }

  Future<VoiceStatus> _prepareListening({
    bool preferServerTranscription = false,
  }) async {
    if (_disposed) return VoiceStatus.unavailable;
    _setStatus(VoiceStatus.requestingPermission);

    if (preferServerTranscription && _transcriptionEndpoint != null) {
      // Prepare the built-in recognizer first, inside the button gesture: it
      // needs no backend, so pressing the microphone again after navigating
      // back must keep using speech_to_text. The recorder/backend path is
      // only prepared when speech_to_text cannot run on this device.
      if (await initialize()) {
        _setStatus(VoiceStatus.idle);
        return VoiceStatus.idle;
      }
      try {
        final recorder = _recorder ??= AudioRecorder();
        if (!await recorder.hasPermission()) {
          _setStatus(VoiceStatus.permissionDenied);
          return VoiceStatus.permissionDenied;
        }
        final status = VoiceStatus.idle;
        _setStatus(status);
        return status;
      } catch (_) {
        _setStatus(VoiceStatus.unavailable);
        return VoiceStatus.unavailable;
      }
    }

    if (kIsWeb) {
      // Request microphone permission while this method is still called from
      // a user gesture. Dashboard auto-start happens later and is not allowed
      // by some browsers to open the permission prompt on its own.
      if (_transcriptionEndpoint != null) {
        try {
          final recorder = _recorder ??= AudioRecorder();
          if (!await recorder.hasPermission()) {
            _setStatus(VoiceStatus.permissionDenied);
            return VoiceStatus.permissionDenied;
          }
        } catch (_) {
          _setStatus(VoiceStatus.unavailable);
          return VoiceStatus.unavailable;
        }
      }
      final recognizerReady = await initialize();
      if (recognizerReady) {
        _setStatus(VoiceStatus.idle);
        return VoiceStatus.idle;
      }
      if (_transcriptionEndpoint != null) {
        // The recorder permission was already granted above. Keep listening
        // available through server transcription without querying it twice.
        _setStatus(VoiceStatus.idle);
        return VoiceStatus.idle;
      }
    }

    if (_transcriptionEndpoint != null) {
      try {
        final recorder = _recorder ??= AudioRecorder();
        final permitted = await recorder.hasPermission();
        final status = permitted
            ? VoiceStatus.idle
            : VoiceStatus.permissionDenied;
        _setStatus(status);
        return status;
      } catch (_) {
        _setStatus(VoiceStatus.unavailable);
        return VoiceStatus.unavailable;
      }
    }

    if (_useWindowsWhisper) {
      final ready = await initialize();
      if (ready) {
        _setStatus(VoiceStatus.idle);
        return VoiceStatus.idle;
      }
      _setStatus(VoiceStatus.unavailable);
      return VoiceStatus.unavailable;
    }

    try {
      final ready = await initialize();
      if (ready) {
        _setStatus(VoiceStatus.idle);
        return VoiceStatus.idle;
      }

      final stillDenied = !await _speech.hasPermission;
      final isPermissionError =
          (_speechErrorCode ?? '').toLowerCase().contains('permission') ||
          stillDenied;
      if (!isPermissionError) {
        _setStatus(VoiceStatus.unavailable);
        return VoiceStatus.unavailable;
      }
      final permanent = _speechErrorPermanent;
      final status = permanent
          ? VoiceStatus.permissionDeniedPermanently
          : VoiceStatus.permissionDenied;
      _setStatus(status);
      return status;
    } catch (_) {
      _setStatus(VoiceStatus.unavailable);
      return VoiceStatus.unavailable;
    }
  }

  /// Compatibility helper for callers that only need a readiness flag.
  Future<bool> initialize() async {
    while (!_disposed) {
      final current = _initialization ??= _initialize();
      final ready = await current;
      if (identical(_initialization, current)) {
        if (!ready) _initialization = null;
        return ready;
      }
      // cancelListening() cleared the cached initialization while this call
      // was in flight. Retry so the next attempt re-registers this guide's
      // listeners instead of returning a result from the torn-down session.
    }
    return false;
  }

  Future<bool> _initialize() async {
    if (_useWindowsWhisper) return _initializeWindowsWhisper();
    _speechErrorCode = null;
    _speechErrorPermanent = false;
    void handleError(SpeechRecognitionError error) {
      _speechErrorCode = error.errorMsg;
      _speechErrorPermanent = error.permanent;
      if (kDebugMode && kIsWeb) {
        debugPrint(
          'EquiLearn browser speech recognition error: '
          'code=${error.errorMsg}, permanent=${error.permanent}',
        );
      }
      final errorText = error.errorMsg.toLowerCase();
      final status =
          !errorText.contains('service-not-allowed') &&
              (errorText.contains('permission') ||
                  errorText.contains('not-allowed'))
          ? (error.permanent
                ? VoiceStatus.permissionDeniedPermanently
                : VoiceStatus.permissionDenied)
          : VoiceStatus.unavailable;
      _setStatus(status);
      _finishRecognition(VoiceRecognitionResult(status));
    }

    void handleStatus(String status) {
      if (status == 'listening') {
        _setStatus(VoiceStatus.listening);
        final started = _listeningStartedCompleter;
        if (started != null && !started.isCompleted) started.complete();
      } else if (status == 'notListening' || status == 'done') {
        final active = _activeRecognition;
        if (active != null && !active.isCompleted) {
          final heard = _latestRecognizedWords.trim();
          final outcome = heard.isEmpty
              ? const VoiceRecognitionResult(VoiceStatus.noSpeech)
              : VoiceRecognitionResult(
                  VoiceStatus.recognized,
                  transcript: heard,
                );
          active.complete(outcome);
        }
        if (_status == VoiceStatus.listening) {
          _setStatus(VoiceStatus.idle);
        }
      }
    }

    try {
      final ready = await _speech.initialize(
        onError: handleError,
        onStatus: handleStatus,
      );
      // speech_to_text keeps one process-wide instance, so a later
      // initialize() can short-circuit without touching its listeners.
      // Re-register ours so recognition events always reach this guide,
      // including right after a route change cleared the cached session.
      _speech.errorListener = handleError;
      _speech.statusListener = handleStatus;
      return ready;
    } catch (error) {
      _speechErrorCode ??= 'service_unavailable';
      if (kDebugMode && kIsWeb) {
        debugPrint(
          'EquiLearn browser speech initialization failed: ${error.runtimeType}: $error',
        );
      }
      return false;
    }
  }

  Future<bool> _initializeWindowsWhisper() async {
    try {
      final appDirectory = File(Platform.resolvedExecutable).parent;
      final bundledModel = File(
        '${appDirectory.path}\\data\\models\\ggml-tiny.bin',
      );
      if (await bundledModel.exists()) {
        _windowsModelPath = bundledModel.path;
      } else {
        await speak(
          'Sebentar, Nara sedang menyiapkan pengenal suara Bahasa Indonesia.',
        );
        _windowsModelPath = await _whisper.downloadModel(WhisperModel.tiny);
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  static const String _indonesianVoicePrompt =
      'Bahasa Indonesia. Jawaban lisan anak SD. Kata-kata: ya, tidak, lanjut, '
      'materi, modul, video, vidio, nonton, kuis, kusi, quiz, latihan, pretest, '
      'posttest, Nara, berhenti, ulangi, pilihan satu, dua, tiga, empat, '
      'lima, enam, tujuh. Materi EquiLearn.';

  /// Starts a single bounded listening turn. It never restarts on its own.
  ///
  /// Prepares/initializes speech recognition first, starts listening and waits
  /// until the microphone is actively recording (plus a 300 ms stabilization
  /// delay), and only then plays [signalListeningReady] so the learner's first
  /// spoken word is never clipped.
  Future<VoiceRecognitionResult> listenOnce({
    Duration timeout = const Duration(seconds: 15),
    bool fallbackOnNoSpeech = true,
    bool preferServerTranscription = false,
    bool preferBrowserRecognition = true,
    // When false, the device-only path below never calls the transcription
    // endpoint; the preferServerTranscription caller decides instead.
    bool allowServerFallback = true,
  }) async {
    if (_disposed) return const VoiceRecognitionResult(VoiceStatus.cancelled);
    if (_activeRecognition != null ||
        _windowsListenOperation != null ||
        _serverListenOperation != null) {
      return const VoiceRecognitionResult(VoiceStatus.listening);
    }
    final prepStatus = await prepareListening(
      preferServerTranscription: preferServerTranscription,
    );
    if (prepStatus != VoiceStatus.idle) {
      return VoiceRecognitionResult(prepStatus);
    }
    // The built-in speech_to_text service needs no backend, so a working
    // microphone keeps working after navigating back to this page. Try it
    // first on every platform; only reach for the transcription endpoint
    // when speech_to_text itself cannot run on this device.
    if (preferServerTranscription && _transcriptionEndpoint != null) {
      if (await initialize()) {
        final deviceResult = await _listenWithDeviceRecognizer(
          timeout,
          fallbackOnNoSpeech: false,
          allowServerFallback: false,
        );
        if (deviceResult.status != VoiceStatus.unavailable) {
          // The recognizer ran: it heard speech, heard nothing, or was
          // cancelled. Report what the device heard instead of blaming a
          // backend it never needed.
          return deviceResult;
        }
        // speech_to_text is installed but could not start; fall through to
        // the endpoint, which is the supported fallback below.
      }
      // speech_to_text is unsupported or failed to initialize: this is the
      // only case that transcribes through the backend.
      return await _listenWithServerTranscriptionOnce(timeout);
    }
    if (_useWindowsWhisper) {
      final ready = await initialize();
      if (!ready) return const VoiceRecognitionResult(VoiceStatus.unavailable);
      final words = await _listenWithWindowsWhisper(timeout);
      if (_status == VoiceStatus.cancelled) {
        return const VoiceRecognitionResult(VoiceStatus.cancelled);
      }
      if (words == null || words.trim().isEmpty) {
        final status = (_speechErrorCode ?? '').contains('permission')
            ? VoiceStatus.permissionDenied
            : VoiceStatus.noSpeech;
        _setStatus(status);
        return VoiceRecognitionResult(status);
      }
      _setStatus(VoiceStatus.recognized);
      return VoiceRecognitionResult(
        VoiceStatus.recognized,
        transcript: words.trim(),
      );
    }

    return _listenWithDeviceRecognizer(
      timeout,
      fallbackOnNoSpeech: fallbackOnNoSpeech,
      allowServerFallback: allowServerFallback,
    );
  }

  Future<VoiceRecognitionResult> _listenWithDeviceRecognizer(
    Duration timeout, {
    bool fallbackOnNoSpeech = true,
    bool allowServerFallback = true,
  }) async {
    if (!await initialize()) {
      if (allowServerFallback && _transcriptionEndpoint != null) {
        return await _listenWithServerTranscriptionOnce(timeout);
      }
      final status = _status == VoiceStatus.permissionDeniedPermanently
          ? VoiceStatus.permissionDeniedPermanently
          : _status == VoiceStatus.permissionDenied
          ? VoiceStatus.permissionDenied
          : VoiceStatus.unavailable;
      _setStatus(status);
      return VoiceRecognitionResult(status);
    }

    final result = Completer<VoiceRecognitionResult>();
    _activeRecognition = result;
    _latestRecognizedWords = '';
    _speechErrorCode = null;
    _speechErrorPermanent = false;
    try {
      final installedLocales = await _speech.locales();
      final locale = installedLocales.where((item) {
        final id = item.localeId.toLowerCase().replaceAll('-', '_');
        return id == 'id_id' || id == 'id' || id == 'in_id' || id == 'in';
      }).firstOrNull;
      // The Web Speech plugin exposes only its current language in locales().
      // Before listen() that value is empty, so requiring an enumerated locale
      // incorrectly disabled Indonesian recognition on every fresh web page.
      final localeId = kIsWeb ? 'id-ID' : locale?.localeId;
      if (localeId == null) {
        if (allowServerFallback && _transcriptionEndpoint != null) {
          _activeRecognition = null;
          return await _listenWithServerTranscriptionOnce(timeout);
        }
        _setStatus(VoiceStatus.unavailable);
        _activeRecognition = null;
        return const VoiceRecognitionResult(VoiceStatus.unavailable);
      }

      final listeningStarted = Completer<void>();
      _listeningStartedCompleter = listeningStarted;
      await _speech.listen(
        listenOptions: SpeechListenOptions(
          localeId: localeId,
          listenFor: timeout,
          pauseFor: timeout <= const Duration(seconds: 4)
              ? const Duration(milliseconds: 1200)
              : const Duration(seconds: 4),
          partialResults: true,
          cancelOnError: true,
          listenMode: ListenMode.confirmation,
        ),
        onResult: (speechResult) {
          final heard = speechResult.recognizedWords.trim();
          if (heard.isNotEmpty) _latestRecognizedWords = heard;
          if (speechResult.finalResult && !result.isCompleted) {
            result.complete(
              heard.isEmpty
                  ? const VoiceRecognitionResult(VoiceStatus.noSpeech)
                  : VoiceRecognitionResult(
                      VoiceStatus.recognized,
                      transcript: heard,
                    ),
            );
          }
        },
      );
      if (_speech.isListening && !listeningStarted.isCompleted) {
        listeningStarted.complete();
      }
      await Future.any([
        listeningStarted.future,
        result.future,
        Future<void>.delayed(const Duration(milliseconds: 600)),
      ]);
      if (identical(_listeningStartedCompleter, listeningStarted)) {
        _listeningStartedCompleter = null;
      }
      if (!result.isCompleted &&
          !_disposed &&
          _status != VoiceStatus.cancelled) {
        _setStatus(VoiceStatus.listening);
        // Jeda stabilisasi 300 ms setelah mikrofon berstatus aktif merekam,
        // sebelum tanda siap bicara diputar agar kata pertama tertangkap penuh.
        await Future.any([
          Future<void>.delayed(const Duration(milliseconds: 300)),
          result.future,
        ]);
        if (!result.isCompleted &&
            !_disposed &&
            _status == VoiceStatus.listening) {
          await signalListeningReady();
        }
      }
      final outcome = await result.future.timeout(
        timeout + const Duration(seconds: 2),
        onTimeout: () {
          final heard = _latestRecognizedWords.trim();
          return heard.isEmpty
              ? const VoiceRecognitionResult(VoiceStatus.noSpeech)
              : VoiceRecognitionResult(
                  VoiceStatus.recognized,
                  transcript: heard,
                );
        },
      );
      _activeRecognition = null;
      await _speech.stop();
      // Web Speech reports many engine/network failures through onError and
      // completes normally with an unavailable result. Route those failures
      // to the server fallback just as we do for thrown listen errors.
      if (allowServerFallback &&
          _transcriptionEndpoint != null &&
          (outcome.status == VoiceStatus.unavailable ||
              (fallbackOnNoSpeech && outcome.status == VoiceStatus.noSpeech) ||
              outcome.status == VoiceStatus.permissionDenied ||
              outcome.status == VoiceStatus.permissionDeniedPermanently)) {
        return await _listenWithServerTranscriptionOnce(timeout);
      }
      if (outcome.status != VoiceStatus.cancelled) _setStatus(outcome.status);
      return outcome;
    } catch (error) {
      _listeningStartedCompleter = null;
      _activeRecognition = null;
      try {
        await _speech.stop();
      } catch (_) {}
      final code = '${_speechErrorCode ?? ''} $error'.toLowerCase();
      if (kDebugMode && kIsWeb) {
        debugPrint(
          'EquiLearn browser speech listen failed: '
          'recognitionError=${_speechErrorCode ?? 'none'}, '
          'exception=${error.runtimeType}',
        );
      }
      final serviceNotAllowed = code.contains('service-not-allowed');
      final status =
          !serviceNotAllowed &&
              (code.contains('permission') ||
                  code.contains('not-allowed') ||
                  code.contains('notallowed'))
          ? (_speechErrorPermanent
                ? VoiceStatus.permissionDeniedPermanently
                : VoiceStatus.permissionDenied)
          : code.contains('no_match') || code.contains('speech_timeout')
          ? VoiceStatus.noSpeech
          : VoiceStatus.unavailable;
      _setStatus(status);
      if (allowServerFallback &&
          _transcriptionEndpoint != null &&
          (status == VoiceStatus.unavailable ||
              (fallbackOnNoSpeech && status == VoiceStatus.noSpeech) ||
              status == VoiceStatus.permissionDenied ||
              status == VoiceStatus.permissionDeniedPermanently ||
              code.contains('service-not-allowed'))) {
        return _listenWithServerTranscriptionOnce(timeout);
      }
      return VoiceRecognitionResult(status);
    }
  }

  Future<VoiceRecognitionResult> _listenWithServerTranscriptionOnce(
    Duration timeout,
  ) async {
    final current = _serverListenOperation;
    if (current != null) return current;
    final operation = _listenWithServerTranscription(timeout);
    _serverListenOperation = operation;
    try {
      return await operation;
    } finally {
      if (identical(_serverListenOperation, operation)) {
        _serverListenOperation = null;
      }
    }
  }

  VoiceStatus classifyUnrecognized() {
    _setStatus(VoiceStatus.unrecognized);
    return _status;
  }

  String messageFor(VoiceStatus status) => switch (status) {
    VoiceStatus.permissionNotRequested || VoiceStatus.requestingPermission =>
      'Pilih tombol suara untuk mengizinkan mikrofon dan mulai berbicara.',
    VoiceStatus.permissionDenied =>
      kIsWeb
          ? 'Izin mikrofon belum diberikan. Izinkan mikrofon untuk situs EquiLearn di ikon pengaturan situs pada bilah alamat Chrome, lalu coba lagi.'
          : 'Izin mikrofon belum diberikan. Buka Setelan aplikasi EquiLearn, pilih Izin, aktifkan Mikrofon, lalu coba lagi.',
    VoiceStatus.permissionDeniedPermanently =>
      kIsWeb
          ? 'Izin mikrofon diblokir. Minta bantuan orang dewasa untuk mengizinkan mikrofon pada pengaturan situs Chrome, lalu muat ulang EquiLearn.'
          : 'Izin mikrofon diblokir. Buka Setelan aplikasi EquiLearn, aktifkan izin Mikrofon, lalu kembali ke aplikasi.',
    VoiceStatus.unavailable =>
      _transcriptionEndpoint != null
          ? 'Layanan pengenal suara EquiLearn belum tersedia: '
                '${_transcriptionFailure ?? 'rekaman belum berhasil dikenali'}.'
                ' Pastikan backend EquiLearn berjalan dan periksa terminal backend.'
          : kIsWeb
          ? 'Pengenal suara belum tersedia. Pastikan Chrome terhubung ke internet, gunakan localhost atau HTTPS, dan izinkan mikrofon.'
          : 'Pengenal suara belum tersedia di perangkat ini. Gunakan tombol jawaban, atau minta bantuan orang dewasa menghubungkan backend EquiLearn yang aman (HTTPS).',
    VoiceStatus.listening =>
      'Nara sedang mendengarkan. Pilih berhenti untuk membatalkan.',
    VoiceStatus.noSpeech =>
      'Nara belum mendengar suara. Coba lagi atau pilih tombol jawaban.',
    VoiceStatus.recognized => 'Nara mendengar jawabanmu.',
    VoiceStatus.unrecognized => 'Nara belum mengenali jawaban itu. Coba sebut nomor pilihan atau pilih tombol.',
    VoiceStatus.cancelled =>
      'Mendengarkan dihentikan. Kamu bisa memilih tombol.',
    VoiceStatus.idle => 'Nara berhenti mendengarkan.',
  };

  void _finishRecognition(VoiceRecognitionResult result) {
    final active = _activeRecognition;
    if (active != null && !active.isCompleted) active.complete(result);
  }

  Future<String?> _listenWithWindowsWhisper(Duration timeout) {
    final activeOperation = _windowsListenOperation;
    if (activeOperation != null) return activeOperation;
    final operation = _listenWindowsWhisper(timeout);
    _windowsListenOperation = operation;
    return operation.whenComplete(() {
      if (identical(_windowsListenOperation, operation)) {
        _windowsListenOperation = null;
      }
    });
  }

  Future<VoiceRecognitionResult> _listenWithServerTranscription(
    Duration timeout,
  ) async {
    final endpoint = _transcriptionEndpoint;
    if (endpoint == null) {
      return const VoiceRecognitionResult(VoiceStatus.unavailable);
    }
    final recorder = _recorder ??= AudioRecorder();
    StreamSubscription<Uint8List>? audioSubscription;
    Timer? silenceTimer;
    Timer? maximumTimer;
    final chunks = <Uint8List>[];
    final result = Completer<VoiceRecognitionResult>();
    var hasSpeech = false;
    var isFinishing = false;
    _transcriptionFailure = null;
    late final Future<void> Function() cancelThisTurn;

    Future<void> finish({bool cancelled = false}) async {
      if (isFinishing) return;
      isFinishing = true;
      silenceTimer?.cancel();
      maximumTimer?.cancel();
      try {
        if (await recorder.isRecording()) await recorder.stop();
      } catch (_) {}
      try {
        await audioSubscription?.cancel();
      } catch (_) {}
      if (identical(_cancelServerListening, cancelThisTurn)) {
        _cancelServerListening = null;
      }
      if (cancelled || _status == VoiceStatus.cancelled) {
        if (!result.isCompleted) {
          result.complete(const VoiceRecognitionResult(VoiceStatus.cancelled));
        }
        return;
      }
      if (!hasSpeech || chunks.isEmpty) {
        _setStatus(VoiceStatus.noSpeech);
        if (!result.isCompleted) {
          result.complete(const VoiceRecognitionResult(VoiceStatus.noSpeech));
        }
        return;
      }

      try {
        final pcmLength = chunks.fold<int>(
          0,
          (sum, chunk) => sum + chunk.length,
        );
        final pcm = Uint8List(pcmLength);
        var offset = 0;
        for (final chunk in chunks) {
          pcm.setRange(offset, offset + chunk.length, chunk);
          offset += chunk.length;
        }
        final wav = _wavFromPcm16(pcm, sampleRate: 16000, channels: 1);
        final response = await http
            .post(
              endpoint,
              headers: const {'Content-Type': 'audio/wav'},
              body: wav,
            )
            .timeout(const Duration(seconds: 35));
        if (response.statusCode < 200 || response.statusCode >= 300) {
          var providerCode = 'unknown';
          try {
            final body = jsonDecode(response.body);
            if (body is Map && body['error'] is Map) {
              providerCode =
                  '${(body['error'] as Map)['code'] ?? providerCode}';
            }
          } catch (_) {}
          _transcriptionFailure =
              'HTTP ${response.statusCode}, kode $providerCode';
          if (kDebugMode) {
            debugPrint(
              'EquiLearn transcription failed: HTTP ${response.statusCode}, code=$providerCode',
            );
          }
          _setStatus(VoiceStatus.unavailable);
          if (!result.isCompleted) {
            result.complete(
              const VoiceRecognitionResult(VoiceStatus.unavailable),
            );
          }
          return;
        }
        final payload = jsonDecode(response.body);
        final transcript = payload is Map ? payload['text'] : null;
        if (transcript is String && transcript.trim().isNotEmpty) {
          _transcriptionFailure = null;
          _setStatus(VoiceStatus.recognized);
          if (!result.isCompleted) {
            result.complete(
              VoiceRecognitionResult(
                VoiceStatus.recognized,
                transcript: transcript.trim(),
              ),
            );
          }
        } else {
          _setStatus(VoiceStatus.noSpeech);
          if (!result.isCompleted) {
            result.complete(const VoiceRecognitionResult(VoiceStatus.noSpeech));
          }
        }
      } catch (error) {
        _transcriptionFailure = 'koneksi gagal (${error.runtimeType})';
        if (kDebugMode) {
          debugPrint(
            'EquiLearn transcription request failed: ${error.runtimeType}',
          );
        }
        _setStatus(VoiceStatus.unavailable);
        if (!result.isCompleted) {
          result.complete(
            const VoiceRecognitionResult(VoiceStatus.unavailable),
          );
        }
      }
    }

    cancelThisTurn = () => finish(cancelled: true);
    _cancelServerListening = cancelThisTurn;
    _setStatus(VoiceStatus.requestingPermission);
    try {
      if (!await recorder.hasPermission()) {
        _setStatus(VoiceStatus.permissionDenied);
        _cancelServerListening = null;
        return const VoiceRecognitionResult(VoiceStatus.permissionDenied);
      }
      final stream = await recorder.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: 16000,
          numChannels: 1,
          autoGain: true,
          echoCancel: true,
          noiseSuppress: true,
        ),
      );
      _setStatus(VoiceStatus.listening);
      audioSubscription = stream.listen(
        (chunk) {
          if (isFinishing || chunk.isEmpty) return;
          chunks.add(chunk);
          if (_hasAudiblePcm(chunk)) {
            hasSpeech = true;
            silenceTimer?.cancel();
            silenceTimer = Timer(
              const Duration(milliseconds: 1300),
              () => unawaited(finish()),
            );
          }
        },
        onError: (_) {
          _speechErrorCode = 'microphone_stream_failed';
          unawaited(finish());
        },
        onDone: () => unawaited(finish()),
      );
      maximumTimer = Timer(timeout, () => unawaited(finish()));
      await Future.any([
        Future<void>.delayed(const Duration(milliseconds: 300)),
        result.future,
      ]);
      if (!result.isCompleted &&
          !_disposed &&
          _status == VoiceStatus.listening) {
        await signalListeningReady();
      }
      return await result.future;
    } catch (error) {
      _transcriptionFailure = 'mikrofon gagal (${error.runtimeType})';
      if (kDebugMode) {
        debugPrint('EquiLearn microphone capture failed: $error');
      }
      _speechErrorCode = 'microphone_stream_failed';
      await finish(cancelled: true);
      _setStatus(VoiceStatus.unavailable);
      return const VoiceRecognitionResult(VoiceStatus.unavailable);
    }
  }

  bool _hasAudiblePcm(Uint8List bytes) {
    if (bytes.length < 2) return false;
    var sumSquares = 0.0;
    var count = 0;
    for (var i = 0; i + 1 < bytes.length; i += 2) {
      final unsigned = bytes[i] | (bytes[i + 1] << 8);
      final sample = unsigned >= 0x8000 ? unsigned - 0x10000 : unsigned;
      sumSquares += sample * sample;
      count++;
    }
    // Children may speak softly or sit farther from the microphone. The old
    // threshold discarded those chunks before they could reach transcription.
    return count > 0 && math.sqrt(sumSquares / count) >= 75;
  }

  Uint8List _wavFromPcm16(
    Uint8List pcm, {
    required int sampleRate,
    required int channels,
  }) {
    final bytes = Uint8List(44 + pcm.length);
    final data = ByteData.sublistView(bytes);
    void writeTag(int offset, String tag) {
      for (var i = 0; i < tag.length; i++) {
        bytes[offset + i] = tag.codeUnitAt(i);
      }
    }

    writeTag(0, 'RIFF');
    data.setUint32(4, 36 + pcm.length, Endian.little);
    writeTag(8, 'WAVE');
    writeTag(12, 'fmt ');
    data.setUint32(16, 16, Endian.little);
    data.setUint16(20, 1, Endian.little);
    data.setUint16(22, channels, Endian.little);
    data.setUint32(24, sampleRate, Endian.little);
    data.setUint32(28, sampleRate * channels * 2, Endian.little);
    data.setUint16(32, channels * 2, Endian.little);
    data.setUint16(34, 16, Endian.little);
    writeTag(36, 'data');
    data.setUint32(40, pcm.length, Endian.little);
    bytes.setRange(44, bytes.length, pcm);
    return bytes;
  }

  Future<String?> _listenWindowsWhisper(Duration timeout) async {
    final modelPath = _windowsModelPath;
    if (modelPath == null) return null;

    StreamSubscription<String>? partialSubscription;
    WhisperLiveSession? session;
    Timer? silenceTimer;
    Timer? maximumTimer;
    final result = Completer<String?>();
    var latestWords = '';
    var isFinishing = false;
    late final Future<void> Function() cancelThisTurn;

    Future<void> finish({bool cancelled = false}) async {
      if (isFinishing) return;
      isFinishing = true;
      silenceTimer?.cancel();
      maximumTimer?.cancel();
      try {
        final recorder = _recorder;
        if (recorder != null && await recorder.isRecording()) {
          await recorder.stop();
        }
      } catch (_) {}
      try {
        final finalWords = await session?.stop();
        if (!cancelled && (finalWords?.trim().isNotEmpty ?? false)) {
          latestWords = finalWords!.trim();
        }
      } catch (_) {
        _speechErrorCode = 'recognition_failed';
      }
      try {
        await partialSubscription?.cancel();
      } catch (_) {}
      if (identical(_cancelWhisperRecognition, cancelThisTurn)) {
        _cancelWhisperRecognition = null;
      }
      if (!result.isCompleted) {
        result.complete(cancelled || latestWords.isEmpty ? null : latestWords);
      }
    }

    cancelThisTurn = () => finish(cancelled: true);
    _cancelWhisperRecognition = cancelThisTurn;
    _speechErrorCode = null;
    _setStatus(VoiceStatus.requestingPermission);

    try {
      final recorder = _recorder ??= AudioRecorder();
      final hasPermission = await recorder.hasPermission();
      if (!hasPermission) {
        _speechErrorCode = 'permission_denied';
        _setStatus(VoiceStatus.permissionDenied);
        _cancelWhisperRecognition = null;
        return null;
      }

      final pcm16Stream = await recorder.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: 16000,
          numChannels: 1,
          autoGain: true,
          echoCancel: true,
          noiseSuppress: true,
        ),
      );
      session = await _whisper.transcribeLive(
        modelPath: modelPath,
        pcm16Stream: pcm16Stream,
        lang: 'id',
        keepModelLoaded: true,
        suppressNonSpeechTokens: true,
        initialPrompt: _indonesianVoicePrompt,
      );
      _setStatus(VoiceStatus.listening);
      partialSubscription = session.partials.listen(
        (words) {
          final heard = words.trim();
          if (heard.isEmpty) return;
          latestWords = heard;
          silenceTimer?.cancel();
          silenceTimer = Timer(
            const Duration(milliseconds: 1400),
            () => unawaited(finish()),
          );
        },
        onError: (_) {
          _speechErrorCode = 'recognition_failed';
          unawaited(finish());
        },
      );
      maximumTimer = Timer(timeout, () => unawaited(finish()));
      await Future.any([
        Future<void>.delayed(const Duration(milliseconds: 300)),
        result.future,
      ]);
      if (!result.isCompleted &&
          !_disposed &&
          _status == VoiceStatus.listening) {
        await signalListeningReady();
      }
      final words = await result.future.timeout(
        timeout + const Duration(seconds: 8),
        onTimeout: () async {
          await finish();
          return result.future;
        },
      );
      if (_status != VoiceStatus.cancelled) {
        _setStatus(
          words?.trim().isNotEmpty ?? false
              ? VoiceStatus.recognized
              : VoiceStatus.noSpeech,
        );
      }
      return words;
    } catch (_) {
      _speechErrorCode = 'permission_denied';
      await finish(cancelled: true);
      _setStatus(VoiceStatus.permissionDenied);
      return null;
    }
  }

  /// Speaks through the one app-wide TTS engine.
  ///
  /// Only one utterance may own the engine at a time. A new prompt stops
  /// whatever the platform is still playing and retires every older prompt
  /// that is still waiting in the queue, so two sentences are never heard on
  /// top of each other. Prompts Nara reads one after another are unaffected:
  /// each one is awaited by its caller, so by the time the next prompt is
  /// issued the previous one has already finished.
  Future<void> speak(String text) {
    if (_disposed || text.trim().isEmpty) return Future<void>.value();
    // Retire every prompt queued before this one: they return without ever
    // reaching the platform when their turn comes.
    final sequence = ++_speechSequence;
    // Stop is issued, never awaited. Callers must not hang on a channel reply
    // that some platforms never send; the queue below is what this method
    // waits on, and the platform stop is what cuts an utterance in progress.
    unawaited(_ignoreTtsError(_tts.stop()));
    final generation = _speechGeneration;
    final previous = _speechQueue;
    final done = Completer<void>();
    _speechQueue = done.future;
    return () async {
      try {
        await previous;
        if (_disposed || sequence != _speechSequence) return;
        if (generation != _speechGeneration) return;
        await (_voiceSetup ??= _configureVoice());
        if (_disposed || sequence != _speechSequence) return;
        if (generation != _speechGeneration) return;
        // One voice profile only: re-state it right before speaking so an
        // earlier setLanguage (or a browser default that changed) can never
        // leave Nara talking with a substitute local voice.
        _reapplyActiveVoice();
        _lastSpokenText = text;
        _speechPaused = false;
        _speechPlaying = true;
        notifyListeners();
        if (_pendingGestureSpeech != null) {
          // The browser is still refusing speech before the first user
          // gesture. Queueing another utterance behind the rejected one
          // would wedge the queue again: keep the newest text for the
          // replay that runs from the first touch instead.
          _pendingGestureSpeech = text;
          return;
        }
        await _tts.awaitSpeakCompletion(true);
        _speechStarted = false;
        if (kIsWeb) {
          // Chromium sometimes drops a blocked speak() call without ever
          // firing an event; if nothing starts, recover instead of letting
          // this future hang and block every later utterance.
          _speechStartWatchdog?.cancel();
          final watchdogGeneration = _speechGeneration;
          _speechStartWatchdog = Timer(const Duration(seconds: 3), () {
            if (!_speechStarted &&
                !_disposed &&
                watchdogGeneration == _speechGeneration) {
              _handleBlockedSpeech();
            }
          });
        }
        try {
          await _tts.speak(text);
        } finally {
          _speechStartWatchdog?.cancel();
          _speechStartWatchdog = null;
        }
      } catch (_) {
        // Screen reader semantics remain available if device TTS is missing.
      } finally {
        if (generation == _speechGeneration && !_speechPaused) {
          _speechPlaying = false;
          if (!_disposed) notifyListeners();
        }
        if (!done.isCompleted) done.complete();
      }
    }();
  }

  Future<void> pauseSpeaking() async {
    if (!_speechPlaying || _speechPaused) return;
    try {
      await _tts.pause();
      _speechPaused = true;
      _speechPlaying = false;
      if (!_disposed) notifyListeners();
    } catch (_) {}
  }

  Future<void> resumeSpeaking() async {
    final text = _lastSpokenText;
    if (!_speechPaused || text == null || _disposed) return;
    final generation = _speechGeneration;
    _speechPaused = false;
    _speechPlaying = true;
    notifyListeners();
    try {
      await _tts.awaitSpeakCompletion(true);
      await _tts.speak(text);
    } catch (_) {
      _speechPlaying = false;
    } finally {
      if (generation == _speechGeneration && !_speechPaused) {
        _speechPlaying = false;
        if (!_disposed) notifyListeners();
      }
    }
  }

  Future<void> repeatSpeaking() async {
    final text = _lastSpokenText;
    if (text != null) await speak(text);
  }

  /// Waits before retrying voice discovery. The timer is tracked on the
  /// instance so disposing the guide cancels it instead of leaking a pending
  /// timer past the lifetime of the page that owns it.
  Future<void> _waitForVoiceRetry() async {
    final wait = Completer<void>();
    _voiceRetryWait = wait;
    _voiceRetryTimer = Timer(const Duration(milliseconds: 250), () {
      _voiceRetryTimer = null;
      _voiceRetryWait = null;
      if (!wait.isCompleted) wait.complete();
    });
    await wait.future;
  }

  void _cancelVoiceRetry() {
    _voiceRetryTimer?.cancel();
    _voiceRetryTimer = null;
    final wait = _voiceRetryWait;
    _voiceRetryWait = null;
    if (wait != null && !wait.isCompleted) wait.complete();
  }

  Future<List<Map<String, String>>> availableIndonesianVoices({
    bool refresh = false,
  }) async {
    if (refresh) _availableVoices = null;
    if (_availableVoices?.isNotEmpty ?? false) return _availableVoices!;

    // Web Speech voices can arrive asynchronously after the first page load.
    // An empty first response is not definitive, so retry briefly before
    // reporting that no Indonesian voice is installed.
    for (var attempt = 0; attempt < 6; attempt++) {
      try {
        final voices = await _tts.getVoices;
        if (voices is List) {
          final allVoices = voices
              .whereType<Map>()
              .map(
                (voice) => voice.map(
                  (key, value) => MapEntry(key.toString(), value.toString()),
                ),
              )
              .toList(growable: false);
          if (allVoices.isNotEmpty) {
            final indonesian = allVoices.where((voice) {
              final locale = (voice['locale'] ?? '').toLowerCase().replaceAll(
                '-',
                '_',
              );
              // Android TTS engines often expose Indonesian with its older
              // ISO language code `in-ID` rather than `id-ID`. Excluding it
              // leaves only the synthetic default entry, so Android speaks
              // Indonesian text with its English default voice.
              return locale == 'id_id' ||
                  locale == 'id' ||
                  locale == 'in_id' ||
                  locale == 'in';
            }).toList();
            // Never offer English or other-language voices as Nara voices.
            // Some devices label their English voice as the default for
            // id-ID, which produces Indonesian text with a strong English
            // accent. Keep the device Indonesian fallback available, then
            // list only voices that explicitly identify as Indonesian.
            _availableVoices = [
              {
                'name': 'Bawaan perangkat (Bahasa Indonesia)',
                'locale': 'id-ID',
                'default': 'true',
              },
              ...indonesian,
            ];
            return _availableVoices!;
          }
        }
      } catch (_) {}
      if (attempt < 5) {
        await _waitForVoiceRetry();
        if (_disposed) break;
      }
    }
    _availableVoices = const [
      {
        'name': 'Bawaan perangkat (Bahasa Indonesia)',
        'locale': 'id-ID',
        'default': 'true',
      },
    ];
    return _availableVoices!;
  }

  /// Reports a pointer anywhere in the app. Browsers only allow speech
  /// synthesis after a user gesture, so an utterance Chromium rejected before
  /// that point is replayed here, from inside the gesture itself.
  void notifyUserGesture() {
    if (_disposed) return;
    final pending = _pendingGestureSpeech;
    if (pending == null) return;
    _pendingGestureSpeech = null;
    speakFromUserGesture(pending);
  }

  /// Restores the Indonesian voice Nara settled on after a call that makes the
  /// browser pick one by itself.
  ///
  /// flutter_tts' `setLanguage` answers by assigning the *first* voice it
  /// lists for that language. On Windows Chromium that is the offline
  /// Microsoft voice, so a greeting issued through [speakFromUserGesture]
  /// would silently drop Google Bahasa Indonesia and come out robotic. Every
  /// `setLanguage('id-ID')` is therefore followed by this re-selection.
  void _reapplyActiveVoice() {
    final voice = _activeVoice;
    if (voice == null || voice['default'] == 'true') return;
    unawaited(_ignoreTtsError(_tts.setVoice(voice)));
  }

  /// Starts speech from a user gesture, before async setup can cause a
  /// browser to reject it as autoplay.
  void speakFromUserGesture(String text) {
    if (_disposed || text.trim().isEmpty) return;
    // The app-wide pointer listener replays a browser-blocked greeting from
    // the very same touch that presses a button. Speaking the identical text
    // a second time would cut it off and start over, which the learner hears
    // as a doubled voice, so the replay alone carries the gesture.
    if (_speechPlaying && _lastSpokenText == text) return;
    // Keep browser autoplay activation synchronous with this user gesture.
    _speechGeneration++;
    // A browser may never complete an autoplay-blocked utterance. Detach the
    // new user initiated utterance from that stale queue so future speech can
    // continue normally after the first permitted voice interaction.
    _speechQueue = Future<void>.value();
    _speechStarted = false;
    _speechStartWatchdog?.cancel();
    _speechStartWatchdog = null;
    _pendingGestureSpeech = null;
    _lastSpokenText = text;
    _speechPaused = false;
    _speechPlaying = true;
    // Errors from a missing or busy engine are non-fatal here; never let them
    // surface as unhandled async errors that could break the calling screen.
    unawaited(_ignoreTtsError(_tts.stop()));
    unawaited(_ignoreTtsError(_tts.setLanguage('id-ID')));
    _reapplyActiveVoice();
    unawaited(_ignoreTtsError(_tts.setSpeechRate(_speechRate)));
    unawaited(_ignoreTtsError(_tts.setPitch(1.05)));
    unawaited(_ignoreTtsError(_tts.setVolume(1)));
    unawaited(_ignoreTtsError(_tts.awaitSpeakCompletion(false)));
    unawaited(_ignoreTtsError(_tts.speak(text)));
    if (!_disposed) notifyListeners();
  }

  Future<void> _ignoreTtsError(Future<dynamic> call) async {
    try {
      await call;
    } catch (_) {
      // Keep user-gesture speech best effort; the queue recovers on the next
      // utterance.
    }
  }

  Future<void> selectVoice(Map<String, String> voice) async {
    if (voice['default'] != 'true' && _isMasculineVoice(voice)) {
      await _selectPreferredIndonesianVoice(await availableIndonesianVoices());
      return;
    }
    _preferredVoiceName = voice['name'];
    // Releasing the explicit selection leaves `setLanguage('id-ID')` in charge
    // of the voice, which is exactly what "Bawaan perangkat" asks for.
    _activeVoice = voice['default'] == 'true' ? null : voice;
    try {
      await _tts.setLanguage('id-ID');
      if (voice['default'] != 'true') await _tts.setVoice(voice);
    } catch (_) {}
  }

  Future<void> selectVoiceByName(String name) async {
    if (_preferredVoiceName == name) return;
    final voices = await availableIndonesianVoices();
    for (final voice in voices) {
      if (voice['name'] == name) {
        if (voice['default'] == 'true' || !_isMasculineVoice(voice)) {
          await selectVoice(voice);
        } else {
          await _selectPreferredIndonesianVoice(voices);
        }
        return;
      }
    }
    // A stale saved preference may refer to a voice from another language.
    // Drop it instead of letting TTS speak Indonesian with an English voice.
    _preferredVoiceName = 'Bawaan perangkat (Bahasa Indonesia)';
    try {
      await _tts.setLanguage('id-ID');
    } catch (_) {}
    await _selectPreferredIndonesianVoice(voices);
  }

  bool _isFeminineVoice(Map<String, String> voice) {
    final name = (voice['name'] ?? '').toLowerCase();
    final gender = (voice['gender'] ?? '').toLowerCase();
    return gender.contains('female') ||
        name.contains('female') ||
        name.contains('idc') ||
        name.contains('gadis') ||
        name.contains('bahasa indonesia') ||
        name.contains('woman') ||
        name.contains('perempuan') ||
        name.contains('wanita');
  }

  bool _isMasculineVoice(Map<String, String> voice) {
    final name = (voice['name'] ?? '').toLowerCase();
    final gender = (voice['gender'] ?? '').toLowerCase();
    if (gender.contains('female') ||
        name.contains('female') ||
        name.contains('woman')) {
      return false;
    }
    return gender == 'male' ||
        name.contains('male') ||
        name.contains('id-id-x-ide') ||
        name.contains('id-id-x-dfz') ||
        name.contains('man') ||
        name.contains('pria') ||
        name.contains('laki');
  }

  Future<void> _selectPreferredIndonesianVoice(
    List<Map<String, String>> voices,
  ) async {
    final candidates = voices
        .where(
          (voice) =>
              voice['default'] != 'true' &&
              _isFeminineVoice(voice) &&
              !_isMasculineVoice(voice) &&
              !_isRoboticLocalVoice(voice),
        )
        .toList();
    if (candidates.isEmpty) return;
    candidates.sort(
      (a, b) => _voicePreferenceScore(b).compareTo(_voicePreferenceScore(a)),
    );
    final selected = candidates.first;
    _preferredVoiceName = selected['name'];
    _activeVoice = selected;
    try {
      await _tts.setLanguage('id-ID');
      await _tts.setVoice(selected);
    } catch (_) {}
  }

  /// The offline Indonesian voices Windows installs (Microsoft Ardi, the
  /// `x-ide`/`x-dfz` variants, ...) are audibly robotic next to the online
  /// Indonesian voices. Nara never selects one while a better voice exists;
  /// when nothing else is installed the browser default is used, which is the
  /// same voice those entries would have resolved to anyway.
  bool _isRoboticLocalVoice(Map<String, String> voice) {
    final name = (voice['name'] ?? '').toLowerCase();
    return name.contains('andika') ||
        name.contains('ardi') ||
        name.contains('id-id-x-ide') ||
        name.contains('id-id-x-dfz');
  }

  /// Ranks the Indonesian voices Nara may speak with.
  ///
  /// Google Bahasa Indonesia wins outright: it is the clearest Indonesian
  /// voice Chromium exposes on Windows and it is the voice Nara is profiled
  /// for. Feminine voices follow, then any other non-robotic Indonesian voice.
  int _voicePreferenceScore(Map<String, String> voice) {
    final name = (voice['name'] ?? '').toLowerCase();
    var score = _isFeminineVoice(voice) ? 100 : 0;
    if (_isMasculineVoice(voice)) score -= 100;
    if (name.contains('google') && name.contains('bahasa indonesia')) {
      score += 1000;
    } else if (name.contains('google')) {
      score += 500;
    }
    if (name.contains('id-id-x-idc')) score += 200;
    if (name.contains('bahasa indonesia')) score += 80;
    if (name.contains('natural') || name.contains('neural')) score += 20;
    if (_isRoboticLocalVoice(voice)) score -= 500;
    return score;
  }

  /// Stops the current utterance and invalidates any queued utterance.
  Future<void> stopSpeaking() async {
    _speechGeneration++;
    _speechStartWatchdog?.cancel();
    _speechStartWatchdog = null;
    // An explicit stop also gives up the blocked-utterance replay: the
    // learner asked for silence, so nothing should resume on the next touch.
    _pendingGestureSpeech = null;
    // Invalidate any browser utterance that failed to complete because
    // autoplay was blocked; later navigation must not wait behind it.
    _speechQueue = Future<void>.value();
    _speechPaused = false;
    _speechPlaying = false;
    try {
      await _tts.stop();
    } catch (_) {}
    if (!_disposed) notifyListeners();
  }

  Future<void> cancelListening() async {
    final started = _listeningStartedCompleter;
    _listeningStartedCompleter = null;
    if (started != null && !started.isCompleted) started.complete();
    final cancelServer = _cancelServerListening;
    if (cancelServer != null) await cancelServer();
    final cancelWhisper = _cancelWhisperRecognition;
    if (cancelWhisper != null) await cancelWhisper();
    final active = _activeRecognition;
    _activeRecognition = null;
    if (active != null && !active.isCompleted) {
      active.complete(const VoiceRecognitionResult(VoiceStatus.cancelled));
    }
    if (!_useWindowsWhisper) {
      // Abort instead of stop: a route change ends the session for good, so
      // no final result or late final-result timer (stop() schedules one)
      // from the previous page may complete the next listen.
      try {
        await _speech.cancel();
      } catch (_) {}
      // Drop the cached initialization so the next explicit microphone press
      // re-runs _initialize(): speech_to_text keeps one process-wide
      // listener set, and re-running re-registers this guide's listeners
      // instead of leaving the previous page's session behind.
      _initialization = null;
    }
    if (_status == VoiceStatus.listening ||
        _status == VoiceStatus.requestingPermission) {
      _setStatus(VoiceStatus.cancelled);
    }
  }

  Future<void> disposeVoiceGuide() async {
    if (_disposed) return;
    _disposed = true;
    _cancelVoiceRetry();
    await stopSpeaking();
    await cancelListening();
    try {
      await _speech.cancel();
    } catch (_) {}
    try {
      await _recorder?.dispose();
    } catch (_) {}
    if (_useWindowsWhisper) {
      try {
        await _whisper.releaseModel();
      } catch (_) {}
    }
    super.dispose();
  }

  Future<void> _configureVoice() async {
    // Volume first and on its own: Nara must stay at full volume even when a
    // later step (rate, pitch, language, voice discovery) fails here.
    try {
      await _tts.setVolume(1);
    } catch (_) {}
    try {
      await _tts.setSpeechRate(_speechRate);
      await _tts.setPitch(1.05);
    } catch (_) {}
    try {
      await _tts.setLanguage('id-ID');
      final voices = await availableIndonesianVoices();
      // "Bawaan perangkat" is an explicit request for the browser default, so
      // nothing is forced after setLanguage in that case.
      final keepDeviceDefault =
          _preferredVoiceName == 'Bawaan perangkat (Bahasa Indonesia)';
      if (keepDeviceDefault) _activeVoice = null;
      if (!keepDeviceDefault && voices.isNotEmpty) {
        // Google Bahasa Indonesia first, then the saved preference, then the
        // best remaining feminine Indonesian voice. Offline Windows voices
        // take no part in this list, so Nara never falls back to a robotic
        // one; when nothing usable is installed the browser default is kept,
        // which is the only voice the device has left.
        final usable =
            voices
                .where(
                  (voice) =>
                      voice['default'] != 'true' &&
                      !_isMasculineVoice(voice) &&
                      !_isRoboticLocalVoice(voice),
                )
                .toList()
              ..sort(
                (a, b) =>
                    _voicePreferenceScore(b)
                        .compareTo(_voicePreferenceScore(a)),
              );
        final preferred = usable
            .where(
              (voice) =>
                  voice['name'] == _preferredVoiceName &&
                  _isFeminineVoice(voice),
            )
            .toList();
        final selected = preferred.isNotEmpty
            ? preferred.first
            : usable.firstOrNull;
        if (selected != null) {
          _activeVoice = selected;
          await _tts.setVoice(selected);
          if (kDebugMode) {
            debugPrint('Nara TTS voice selected: ${selected['name']}');
          }
        } else if (kDebugMode) {
          debugPrint(
            'Nara TTS: no usable Indonesian voice is installed; '
            'available=${voices.map((voice) => voice['name']).join(' | ')}',
          );
        }
      }
    } catch (_) {
      // No usable Indonesian voice on this device or browser: keep the
      // default voice so Nara still speaks instead of staying silent.
    }
  }
}

/// Consistent, screen-reader-labelled playback controls for the current page.
class VoicePlaybackControls extends StatelessWidget {
  const VoicePlaybackControls({
    required this.voiceGuide,
    this.repeatLabel = 'Ulangi',
    super.key,
  });

  final VoiceGuide voiceGuide;
  final String repeatLabel;

  @override
  Widget build(BuildContext context) {
    final buttonStyle = OutlinedButton.styleFrom(
      minimumSize: const Size(0, 46),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    );
    return ListenableBuilder(
      listenable: voiceGuide,
      builder: (context, _) {
        final pauseSemantic = voiceGuide.isSpeechPaused
            ? 'Lanjutkan bacaan'
            : 'Jeda bacaan';
        final pauseShort = voiceGuide.isSpeechPaused ? 'Lanjut' : 'Jeda';
        return Row(
          children: [
            Expanded(
              child: Semantics(
                button: true,
                label: repeatLabel,
                child: OutlinedButton(
                  style: buttonStyle,
                  onPressed: voiceGuide.hasSpeechToRepeat
                      ? voiceGuide.repeatSpeaking
                      : null,
                  child: const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.replay_rounded, size: 18),
                        SizedBox(width: 6),
                        Text('Ulangi'),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Semantics(
                button: true,
                label: pauseSemantic,
                child: OutlinedButton(
                  style: buttonStyle,
                  onPressed: voiceGuide.isSpeechPaused
                      ? voiceGuide.resumeSpeaking
                      : voiceGuide.isSpeaking
                      ? voiceGuide.pauseSpeaking
                      : null,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          voiceGuide.isSpeechPaused
                              ? Icons.play_arrow_rounded
                              : Icons.pause_rounded,
                          size: 18,
                        ),
                        const SizedBox(width: 6),
                        Text(pauseShort),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Semantics(
                button: true,
                label: 'Hentikan bacaan',
                child: OutlinedButton(
                  style: buttonStyle,
                  onPressed: voiceGuide.isSpeaking || voiceGuide.isSpeechPaused
                      ? voiceGuide.stopSpeaking
                      : null,
                  child: const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.stop_rounded, size: 18),
                        SizedBox(width: 6),
                        Text('Hentikan'),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Maps a spoken answer onto one of [options]: a number, letter, ordinal, or
/// the option text itself. Shared by every page that accepts voice answers so
/// quiz and assessment recognize choices the same way.
int? matchVoiceAnswer(String raw, List<String> options) {
  final words = raw.toLowerCase().replaceAll(RegExp(r'[^a-z0-9 ]'), ' ').trim();
  if (words.isEmpty) return null;
  const numberWords = ['satu', 'dua', 'tiga', 'empat', 'lima'];
  const letterChoices = ['a', 'b', 'c', 'd', 'e'];
  const ordinalWords = ['pertama', 'kedua', 'ketiga', 'keempat', 'kelima'];
  for (var i = 0; i < options.length && i < numberWords.length; i++) {
    if (words == '${i + 1}' ||
        words.contains('pilihan ${i + 1}') ||
        words.contains('opsi ${i + 1}') ||
        words.contains('nomor ${i + 1}') ||
        words.contains('pilihan ${String.fromCharCode(97 + i)}') ||
        words.split(' ').contains(numberWords[i]) ||
        words.split(' ').contains(ordinalWords[i]) ||
        words.split(' ').contains(letterChoices[i])) {
      return i;
    }
    final option = options[i]
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9 ]'), ' ')
        .trim();
    if (words.contains(option) || option.contains(words)) return i;
  }
  const ignored = {
    'pilihan',
    'opsi',
    'jawaban',
    'nomor',
    'yang',
    'atau',
    'dan',
    'dari',
  };
  final answerWords = words
      .split(' ')
      .where((word) => word.length > 2 && !ignored.contains(word))
      .toSet();
  final scores = options.map((option) {
    final optionWords = option
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9 ]'), ' ')
        .split(' ')
        .where((word) => word.length > 2 && !ignored.contains(word))
        .toSet();
    return answerWords.intersection(optionWords).length;
  }).toList();
  final best = scores.isEmpty ? 0 : scores.reduce((a, b) => a > b ? a : b);
  if (best == 0 || scores.where((score) => score == best).length != 1) {
    return null;
  }
  return scores.indexOf(best);
}

/// Menormalkan ucapan menjadi kata-kata kecil tanpa tanda baca, agar kata
/// kunci perintah dapat dicocokkan dengan cara yang sama di semua halaman.
String _normalizeVoiceCommand(String raw) => raw
    .toLowerCase()
    .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

/// True when the learner asks to move on after answering: "lanjut",
/// "lanjutkan", "berikutnya", "soal berikutnya", "selanjutnya", or "next".
/// Shared by the pretest, posttest, and quiz pages so one spoken keyword
/// always runs the same "go to the next question" action.
bool wantsNextQuestion(String raw) {
  final words = _normalizeVoiceCommand(raw);
  if (words.isEmpty) return false;
  const keywords = {'lanjut', 'lanjutkan', 'berikutnya', 'selanjutnya', 'next'};
  return words.split(' ').any(keywords.contains);
}

/// True when the learner asks to finish: "selesai", "selesaikan", or
/// "periksa". Callers only honour this on the last question, where it opens
/// the review or the results screen.
bool wantsToFinish(String raw) {
  final words = _normalizeVoiceCommand(raw);
  if (words.isEmpty) return false;
  const keywords = {'selesai', 'selesaikan', 'periksa'};
  return words.split(' ').any(keywords.contains);
}
