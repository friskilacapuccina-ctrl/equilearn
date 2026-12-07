import 'dart:async';

import 'package:flutter/material.dart';

import 'learning_content.dart';
import 'learning_progress.dart';
import 'voice_guide.dart';

class QuizPage extends StatefulWidget {
  const QuizPage({
    required this.module,
    required this.progress,
    this.voiceGuide,
    super.key,
  });

  final LearningModule module;
  final LearningProgressController progress;
  final VoiceGuide? voiceGuide;

  @override
  State<QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends State<QuizPage> {
  int _questionIndex = 0;
  int? _selectedIndex;
  int _correctAnswers = 0;
  bool _isComplete = false;
  bool _isListeningForVoice = false;
  int _voiceTurn = 0;
  String? _voiceHint;
  late final VoiceGuide _voiceGuide;
  late final bool _ownsVoiceGuide;

  QuizQuestion get _question => widget.module.questions[_questionIndex];

  @override
  void initState() {
    super.initState();
    _ownsVoiceGuide = widget.voiceGuide == null;
    _voiceGuide = widget.voiceGuide ?? VoiceGuide();
    WidgetsBinding.instance.addPostFrameCallback((_) => _introduceQuestion());
  }

  /// Reads the question aloud, then hands over to the microphone so a learner
  /// who cannot see the screen hears the prompt and may answer immediately.
  Future<void> _introduceQuestion() async {
    await _readQuestion();
    await _maybeAutoListen();
  }

  Future<void> _readQuestion() async {
    try {
      final choices = _question.options
          .asMap()
          .entries
          .map((e) => 'Pilihan ${e.key + 1}: ${e.value}')
          .join('. ');
      await _voiceGuide.speak(
        'Yuk, tebak-tebakan! Ada ${widget.module.questions.length} soal. Soal nomor ${_questionIndex + 1}. ${_question.prompt}. Ini pilihan jawabannya. $choices. Menurutmu yang mana?',
      );
    } catch (_) {}
  }

  /// Opens the microphone right after Nara finishes the prompt, but only when
  /// that cannot trigger a permission dialog; otherwise Nara invites the tap
  /// that is allowed to ask for permission.
  Future<void> _maybeAutoListen() async {
    if (!mounted || !_isCurrentRoute) return;
    if (_selectedIndex != null || _isListeningForVoice) return;
    if (!await _voiceGuide.canStartListeningAutomatically()) {
      if (!mounted || !_isCurrentRoute || _selectedIndex != null) return;
      const hint = 'Ketuk area layar untuk menjawab dengan suara.';
      setState(() => _voiceHint = hint);
      await _voiceGuide.speak(hint);
      return;
    }
    if (!mounted || !_isCurrentRoute || _selectedIndex != null) return;
    await _listenForAnswer();
  }

  /// Tap on empty screen space: starts (or restarts) the microphone without
  /// hunting for the small microphone button. Once an answer is chosen the
  /// same tap waits for the "lanjut" keyword instead. Answer buttons and
  /// other controls win the gesture arena first, so their taps never land
  /// here.
  Future<void> _handleScreenTap() async {
    if (_isComplete || _isListeningForVoice) return;
    if (_selectedIndex != null) {
      await _listenForNextCommand();
      return;
    }
    await _listenForAnswer();
  }

  bool get _isCurrentRoute => ModalRoute.of(context)?.isCurrent ?? true;

  Future<void> _listenForAnswer() async {
    if (_isListeningForVoice || _selectedIndex != null || !mounted) return;
    final listeningTurn = ++_voiceTurn;
    int? acceptedIndex;
    setState(() {
      _isListeningForVoice = true;
      _voiceHint = 'Nara sedang menyiapkan mikrofon.';
    });
    try {
      // This callback is activated by the learner's microphone button or a
      // tap on empty screen space, so initialize Chrome's recognizer in that
      // gesture. The service/backend remains the fallback if the browser
      // recognizer is unavailable.
      final permission = await _voiceGuide.prepareListening();
      if (!mounted || listeningTurn != _voiceTurn) return;
      if (permission != VoiceStatus.idle) {
        final message = _voiceGuide.messageFor(permission);
        if (mounted) setState(() => _voiceHint = message);
        await _voiceGuide.speak(message);
        return;
      }
      await _voiceGuide.speak(
        'Nara mulai mendengarkan. Sebut nomor pilihan atau jawabannya.',
      );
      if (!mounted || listeningTurn != _voiceTurn) return;
      // Haptic/click cue: Nara has stopped talking, the microphone is open.
      await _voiceGuide.signalListeningReady();
      // Jeda stabilisasi: beri waktu kue mikrofon selesai sebelum recognizer
      // menyala, agar kata pertama pengguna tidak terpotong.
      await settleBeforeListening();
      final outcome = await _voiceGuide.listenOnce(
        timeout: const Duration(seconds: 15),
      );
      if (!mounted || listeningTurn != _voiceTurn) return;
      if (outcome.status == VoiceStatus.cancelled) {
        setState(
          () => _voiceHint = _voiceGuide.messageFor(VoiceStatus.cancelled),
        );
        return;
      }
      if (outcome.status != VoiceStatus.recognized) {
        final message = _voiceGuide.messageFor(outcome.status);
        setState(() => _voiceHint = message);
        await _voiceGuide.speak(message);
        return;
      }
      final index = matchVoiceAnswer(
        outcome.transcript ?? '',
        _question.options,
      );
      if (index == null) {
        _voiceGuide.classifyUnrecognized();
        final message = _voiceGuide.messageFor(VoiceStatus.unrecognized);
        setState(() => _voiceHint = message);
        await _voiceGuide.speak(message);
        return;
      }
      setState(() => _voiceHint = 'Nara berhenti mendengarkan.');
      acceptedIndex = index;
    } finally {
      if (mounted && listeningTurn == _voiceTurn) {
        setState(() => _isListeningForVoice = false);
      }
    }
    // Konfirmasi dan tawaran "lanjut" berjalan setelah giliran mendengarkan
    // benar-benar selesai, agar penawaran berikutnya tidak dianggap bagian
    // dari giliran yang sama.
    await _selectAnswer(acceptedIndex);
  }

  Future<void> _cancelVoiceAnswer() async {
    ++_voiceTurn;
    await _voiceGuide.cancelListening();
    if (!mounted) return;
    final message = _voiceGuide.messageFor(VoiceStatus.cancelled);
    setState(() {
      _isListeningForVoice = false;
      _voiceHint = message;
    });
    await _voiceGuide.speak(message);
  }

  @override
  void dispose() {
    unawaited(_voiceGuide.cancelListening());
    unawaited(_voiceGuide.stopSpeaking());
    if (_ownsVoiceGuide) unawaited(_voiceGuide.disposeVoiceGuide());
    super.dispose();
  }

  Future<void> _selectAnswer(int index, {bool speakFeedback = true}) async {
    if (_selectedIndex != null) return;
    setState(() {
      _selectedIndex = index;
      if (index == _question.correctIndex) _correctAnswers++;
    });
    if (speakFeedback) await _voiceGuide.cancelListening();
    final isCorrect = index == _question.correctIndex;
    if (speakFeedback) await _speakFeedback(isCorrect);
    if (speakFeedback) await _offerNextCommand();
  }

  Future<void> _speakFeedback(bool isCorrect) async {
    final message = isCorrect
        ? 'Yeay, betul! ${_question.explanation}'
        : 'Hampir! Jawaban yang benar pilihan ${_question.correctIndex + 1}, ${_question.options[_question.correctIndex]}. ${_question.explanation}';
    await _voiceGuide.speak(message);
  }

  String _nextCommandPrompt() =>
      _questionIndex == widget.module.questions.length - 1
      ? 'Ucapkan selesai untuk melihat hasil.'
      : 'Ucapkan lanjut untuk ke soal berikutnya.';

  /// After the feedback Nara offers the keyword that moves the quiz forward
  /// and opens the microphone for it when that cannot prompt for permission.
  Future<void> _offerNextCommand() async {
    if (!mounted || _isComplete) return;
    await _voiceGuide.speak(_nextCommandPrompt());
    await _maybeListenForNextCommand();
  }

  Future<void> _maybeListenForNextCommand() async {
    if (!mounted || !_isCurrentRoute || _isComplete) return;
    if (_isListeningForVoice || _selectedIndex == null) return;
    if (!await _voiceGuide.canStartListeningAutomatically()) return;
    if (!mounted || !_isCurrentRoute || _isComplete) return;
    await _listenForNextCommand();
  }

  /// Waits for "lanjut"/"berikutnya"/"soal selanjutnya", or "selesai" on the
  /// last question, and runs the same action as the Soal Berikutnya button.
  Future<void> _listenForNextCommand() async {
    if (_isListeningForVoice || _isComplete || !mounted) return;
    if (_selectedIndex == null) return;
    final listeningTurn = ++_voiceTurn;
    setState(() {
      _isListeningForVoice = true;
      _voiceHint = 'Nara menunggu perintah lanjut atau selesai.';
    });
    try {
      final permission = await _voiceGuide.prepareListening();
      if (!mounted || listeningTurn != _voiceTurn) return;
      if (permission != VoiceStatus.idle) {
        final message = _voiceGuide.messageFor(permission);
        setState(() => _voiceHint = message);
        await _voiceGuide.speak(message);
        return;
      }
      await _voiceGuide.speak(_nextCommandPrompt());
      if (!mounted || listeningTurn != _voiceTurn) return;
      await _voiceGuide.signalListeningReady();
      await settleBeforeListening();
      final outcome = await _voiceGuide.listenOnce(
        timeout: const Duration(seconds: 15),
      );
      if (!mounted || listeningTurn != _voiceTurn) return;
      if (outcome.status == VoiceStatus.cancelled) {
        setState(
          () => _voiceHint = _voiceGuide.messageFor(VoiceStatus.cancelled),
        );
        return;
      }
      if (outcome.status != VoiceStatus.recognized) {
        final message = _voiceGuide.messageFor(outcome.status);
        setState(() => _voiceHint = message);
        await _voiceGuide.speak(message);
        return;
      }
      final words = outcome.transcript ?? '';
      final isLast = _questionIndex == widget.module.questions.length - 1;
      if (wantsNextQuestion(words) || (isLast && wantsToFinish(words))) {
        setState(() => _voiceHint = 'Nara berhenti mendengarkan.');
        await _continue();
        return;
      }
      setState(() => _voiceHint = 'Nara belum mengenali perintah itu.');
      await _voiceGuide.speak(
        'Nara belum mengenali perintah itu. ${_nextCommandPrompt()}',
      );
    } finally {
      if (mounted && listeningTurn == _voiceTurn) {
        setState(() => _isListeningForVoice = false);
      }
    }
  }

  Future<void> _continue() async {
    if (_selectedIndex == null) return;
    _voiceTurn++;
    await _voiceGuide.cancelListening();
    if (_questionIndex == widget.module.questions.length - 1) {
      final finalScore = _correctAnswers;
      widget.progress.recordResult(widget.module.id, finalScore);
      setState(() {
        _isComplete = true;
        _isListeningForVoice = false;
        _voiceHint = null;
      });
      await _voiceGuide.speak(
        'Kuis selesai! Skormu $_correctAnswers dari ${widget.module.questions.length}. Hebat, kamu sudah berusaha!',
      );
      return;
    }
    setState(() {
      _questionIndex++;
      _selectedIndex = null;
      _isListeningForVoice = false;
      _voiceHint = null;
    });
    _introduceQuestion();
  }

  void _retry() {
    setState(() {
      _questionIndex = 0;
      _selectedIndex = null;
      _correctAnswers = 0;
      _isComplete = false;
    });
    _introduceQuestion();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        _isComplete ? 'Hasil latihan' : 'Latihan ${widget.module.title}',
      ),
    ),
    body: SafeArea(
      // Tapping empty screen space activates Nara's microphone. Interactive
      // children (answer buttons, next, repeat controls) are hit first and
      // win the gesture arena, so pressing them never starts a listening
      // turn by accident.
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _handleScreenTap,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: _isComplete
                ? _buildResults(context)
                : _buildQuestion(context),
          ),
        ),
      ),
    ),
  );

  Widget _buildQuestion(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
    children: [
      Semantics(
        label:
            'Soal ${_questionIndex + 1} dari ${widget.module.questions.length}',
        child: Text(
          'Soal ${_questionIndex + 1} dari ${widget.module.questions.length}',
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ),
      const SizedBox(height: 10),
      Semantics(
        header: true,
        child: Text(
          _question.prompt,
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(fontSize: 23),
        ),
      ),
      const SizedBox(height: 20),
      for (var index = 0; index < _question.options.length; index++)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _AnswerOption(
            key: ValueKey('quiz-answer-$index'),
            index: index,
            text: _question.options[index],
            selected: _selectedIndex == index,
            disabled: _selectedIndex != null,
            onPressed: () => _selectAnswer(index),
          ),
        ),
      if (_selectedIndex case final selected?) ...[
        const SizedBox(height: 6),
        _FeedbackPanel(
          isCorrect: selected == _question.correctIndex,
          message: selected == _question.correctIndex
              ? 'Jawabanmu tepat. ${_question.explanation}'
              : 'Tidak apa-apa, kita belajar lagi. Jawaban yang benar: Pilihan ${_question.correctIndex + 1}, ${_question.options[_question.correctIndex]}. ${_question.explanation}',
        ),
        const SizedBox(height: 18),
        SizedBox(
          height: 52,
          child: FilledButton(
            onPressed: _continue,
            child: Text(
              _questionIndex == widget.module.questions.length - 1
                  ? 'Lihat Hasil'
                  : 'Soal Berikutnya',
            ),
          ),
        ),
      ],
      VoicePlaybackControls(
        voiceGuide: _voiceGuide,
        repeatLabel: 'Ulangi soal',
      ),
      Semantics(
        liveRegion: true,
        child: Text(
          _voiceHint ??
              'Mikrofon mati. Pilih jika ingin menjawab dengan suara.',
        ),
      ),
      if (_selectedIndex == null)
        Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 12),
          child: OutlinedButton.icon(
            onPressed: _isListeningForVoice
                ? _cancelVoiceAnswer
                : _listenForAnswer,
            icon: Icon(
              _isListeningForVoice
                  ? Icons.stop_circle_outlined
                  : Icons.mic_rounded,
            ),
            label: Text(
              _isListeningForVoice
                  ? 'Berhenti mendengarkan'
                  : 'Jawab dengan suara',
            ),
          ),
        ),
    ],
  );

  Widget _buildResults(BuildContext context) => ListView(
    padding: const EdgeInsets.all(24),
    children: [
      const Icon(
        Icons.celebration_outlined,
        size: 64,
        color: Color(0xFF145B50),
      ),
      const SizedBox(height: 14),
      Text(
        'Latihan selesai!',
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.headlineSmall,
      ),
      const SizedBox(height: 10),
      Semantics(
        liveRegion: true,
        label:
            'Skor kamu $_correctAnswers dari ${widget.module.questions.length}.',
        child: Text(
          'Skor kamu: $_correctAnswers dari ${widget.module.questions.length}',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleLarge,
        ),
      ),
      const SizedBox(height: 10),
      Text(
        _correctAnswers == widget.module.questions.length
            ? 'Bagus, kamu menjawab semua soal dengan tepat.'
            : 'Terima kasih sudah mencoba. Kamu boleh mengulang kapan saja.',
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodyMedium,
      ),
      const SizedBox(height: 22),
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFE3F2EA),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          'Skor terbaik: ${widget.progress.forModule(widget.module.id).bestScore} dari ${widget.module.questions.length}. Hasil disimpan di perangkat ini.',
          style: const TextStyle(color: Color(0xFF174638)),
        ),
      ),
      const SizedBox(height: 20),
      SizedBox(
        height: 52,
        child: FilledButton.icon(
          onPressed: _retry,
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('Ulangi Latihan'),
        ),
      ),
      const SizedBox(height: 8),
      SizedBox(
        height: 52,
        child: OutlinedButton.icon(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back_rounded),
          label: const Text('Kembali ke Materi'),
        ),
      ),
    ],
  );
}

class _AnswerOption extends StatelessWidget {
  const _AnswerOption({
    super.key,
    required this.index,
    required this.text,
    required this.selected,
    required this.disabled,
    required this.onPressed,
  });

  final int index;
  final String text;
  final bool selected;
  final bool disabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: 'Pilihan ${String.fromCharCode(65 + index)}. $text',
    onTap: disabled ? null : onPressed,
    child: ExcludeSemantics(
      child: Material(
        color: selected ? const Color(0xFFE3F2EA) : const Color(0xFFFFFBF4),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: disabled ? null : onPressed,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            constraints: const BoxConstraints(minHeight: 60),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected
                    ? const Color(0xFF145B50)
                    : const Color(0xFFB8C7C1),
                width: selected ? 2 : 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected
                        ? const Color(0xFF145B50)
                        : const Color(0xFFE5EFE5),
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    String.fromCharCode(65 + index),
                    style: TextStyle(
                      color: selected ? Colors.white : const Color(0xFF173B38),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    text,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ),
                if (selected)
                  const Icon(Icons.check_circle, color: Color(0xFF145B50)),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _FeedbackPanel extends StatelessWidget {
  const _FeedbackPanel({required this.isCorrect, required this.message});

  final bool isCorrect;
  final String message;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isCorrect ? const Color(0xFFE3F2EA) : const Color(0xFFFFF1C9),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isCorrect ? Icons.check_circle_outline : Icons.lightbulb_outline,
            color: const Color(0xFF174638),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: Color(0xFF173B38)),
            ),
          ),
        ],
      ),
    ),
  );
}
