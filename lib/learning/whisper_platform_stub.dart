import 'dart:async';
import 'dart:typed_data';

enum WhisperModel { tiny }

class WhisperController {
  Future<String> downloadModel(WhisperModel model) async =>
      throw UnsupportedError('Whisper is unavailable on this platform.');

  Future<WhisperLiveSession> transcribeLive({
    String? modelPath,
    required Stream<Uint8List> pcm16Stream,
    String lang = 'en',
    String? initialPrompt,
    bool suppressNonSpeechTokens = false,
    bool keepModelLoaded = false,
  }) async =>
      throw UnsupportedError('Whisper is unavailable on this platform.');

  Future<void> releaseModel() async {}
}

class WhisperLiveSession {
  Stream<String> get partials => const Stream<String>.empty();

  Future<String?> stop() async => null;
}
