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
    final turnQuestionIndex = _questionIndex;
    await _readQuestion();
    await _maybeAutoListen(expectedQuestionIndex: turnQuestionIndex);
  }

  Future<void> _readQuestion() async {
    try {
      final choices = _question.options
          .asMap()
          .entries
          .map((e) => 'Pilihan ${e.key + 1}: ${e.value}')
          .join('. ');
      await _voiceGuide.speak(
        'Yuk, tebak-tebakan! Ada ${widget.module.questions.length} soal. Soal nomor ${_questionIndex + 1}. ${_question.prompt}. Ini pilihan jawabannya. $choices. Menurutmu yang mana? Sebut nomor pilihan atau jawabannya.',
      );
    } catch (_) {}
  }

  /// Opens the microphone automatically right after Nara finishes the prompt.
  Future<void> _maybeAutoListen({int? expectedQuestionIndex}) async {
    if (!mounted || !_isCurrentRoute || _isComplete) return;
    if (expectedQuestionIndex != null &&
        _questionIndex != expectedQuestionIndex) {
      return;
    }
    if (_selectedIndex != null || _isListeningForVoice) return;
    await _listenForAnswer();
  }

  /// Tap on empty screen space: starts (or restarts) the microphone without
  /// hunting for the small microphone button. Once an answer is chosen the
  /// same tap waits for the "lanjut" keyword instead.
  Future<void> _handleScreenTap() async {
    if (_isComplete || _isListeningForVoice) return;
    if (_selectedIndex != null) {
      await _listenForNextCommand(announce: true);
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
      if (mounted) {
        setState(
          () => _voiceHint =
              'Nara mendengarkan. Sebut nomor pilihan atau jawabannya.',
        );
      }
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
    if (_ownsVoiceGuide) {
      unawaited(_voiceGuide.cancelListening());
      unawaited(_voiceGuide.stopSpeaking());
      unawaited(_voiceGuide.disposeVoiceGuide());
    }
    super.dispose();
  }

  Future<void> _selectAnswer(int index, {bool speakFeedback = true}) async {
    if (_selectedIndex != null) return;
    setState(() {
      _selectedIndex = index;
      if (index == _question.correctIndex) _correctAnswers++;
    });
    if (speakFeedback && (_isListeningForVoice || _voiceGuide.isListening)) {
      _voiceTurn++;
      await _voiceGuide.cancelListening();
    }
    final isCorrect = index == _question.correctIndex;
    if (speakFeedback) await _speakFeedback(isCorrect);
    if (speakFeedback) await _offerNextCommand();
  }

  Future<void> _speakFeedback(bool isCorrect) async {
    final message = isCorrect
        ? 'Jawabanmu benar! ${_question.explanation}'
        : 'Jawabanmu salah. Jawaban yang benar adalah pilihan ${_question.correctIndex + 1}, ${_question.options[_question.correctIndex]}. ${_question.explanation}';
    await _voiceGuide.speak(message);
  }

  String _nextCommandPrompt() =>
      _questionIndex == widget.module.questions.length - 1
      ? 'Ucapkan selesai untuk melihat hasil.'
      : 'Ucapkan lanjut untuk ke soal berikutnya.';

  /// After the feedback Nara offers the keyword that moves the quiz forward
  /// and automatically opens the microphone for it.
  Future<void> _offerNextCommand() async {
    if (!mounted || _isComplete) return;
    await _voiceGuide.speak(_nextCommandPrompt());
    await _maybeListenForNextCommand();
  }

  Future<void> _maybeListenForNextCommand() async {
    if (!mounted || !_isCurrentRoute || _isComplete) return;
    if (_isListeningForVoice || _selectedIndex == null) return;
    await _listenForNextCommand(announce: false);
  }

  /// Waits for "lanjut"/"berikutnya"/"soal selanjutnya", or "selesai" on the
  /// last question, and runs the same action as the Soal Berikutnya button.
  Future<void> _listenForNextCommand({bool announce = true}) async {
    if (_isListeningForVoice || _isComplete || !mounted) return;
    if (_selectedIndex == null) return;
    final listeningTurn = ++_voiceTurn;
    setState(() {
      _isListeningForVoice = true;
      _voiceHint = 'Nara menunggu perintah lanjut atau selesai.';
    });
    try {
      if (announce) {
        await _voiceGuide.speak(_nextCommandPrompt());
        if (!mounted || listeningTurn != _voiceTurn) return;
      }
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
    if (_isListeningForVoice || _voiceGuide.isListening) {
      await _voiceGuide.cancelListening();
    }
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
            isCorrectOption:
                _selectedIndex != null && index == _question.correctIndex,
            isWrongSelected:
                _selectedIndex == index && index != _question.correctIndex,
            disabled: _selectedIndex != null,
            onPressed: () => _selectAnswer(index),
          ),
        ),
      if (_selectedIndex case final selected?) ...[
        const SizedBox(height: 6),
        _FeedbackPanel(
          isCorrect: selected == _question.correctIndex,
          message: selected == _question.correctIndex
              ? 'Jawabanmu benar, tepat sekali! ${_question.explanation}'
              : 'Jawabanmu salah. Jawaban yang benar: Pilihan ${_question.correctIndex + 1} (${String.fromCharCode(65 + _question.correctIndex)}), ${_question.options[_question.correctIndex]}. ${_question.explanation}',
        ),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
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
      const SizedBox(height: 14),
      VoicePlaybackControls(
        voiceGuide: _voiceGuide,
        repeatLabel: 'Ulangi soal',
      ),
      const SizedBox(height: 10),
      Semantics(
        liveRegion: true,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFFE3F2EA),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            _voiceHint ?? 'Nara siap mendengarkan jawaban atau perintah suara.',
            style: const TextStyle(
              color: Color(0xFF173B38),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
      if (_selectedIndex == null)
        Padding(
          padding: const EdgeInsets.only(top: 10, bottom: 12),
          child: SizedBox(
            width: double.infinity,
            height: 50,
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
    required this.isCorrectOption,
    required this.isWrongSelected,
    required this.disabled,
    required this.onPressed,
  });

  final int index;
  final String text;
  final bool selected;
  final bool isCorrectOption;
  final bool isWrongSelected;
  final bool disabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final background = isCorrectOption
        ? const Color(0xFFDDF3E4)
        : isWrongSelected
        ? const Color(0xFFFDE8E8)
        : const Color(0xFFFFFBF4);
    final borderColor = isCorrectOption
        ? const Color(0xFF1E7A46)
        : isWrongSelected
        ? const Color(0xFFC62828)
        : const Color(0xFFB8C7C1);
    final badgeColor = isCorrectOption
        ? const Color(0xFF1E7A46)
        : isWrongSelected
        ? const Color(0xFFC62828)
        : const Color(0xFFE5EFE5);
    final badgeTextColor = isCorrectOption || isWrongSelected
        ? Colors.white
        : const Color(0xFF173B38);
    return Semantics(
      button: true,
      selected: selected,
      label: 'Pilihan ${String.fromCharCode(65 + index)}. $text',
      onTap: disabled ? null : onPressed,
      child: ExcludeSemantics(
        child: Material(
          color: background,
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
                  color: borderColor,
                  width: isCorrectOption || isWrongSelected ? 2 : 1,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: badgeColor,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      String.fromCharCode(65 + index),
                      style: TextStyle(
                        color: badgeTextColor,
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
                  if (isCorrectOption)
                    const Icon(
                      Icons.check_circle_rounded,
                      color: Color(0xFF1E7A46),
                    )
                  else if (isWrongSelected)
                    const Icon(Icons.cancel_rounded, color: Color(0xFFC62828)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FeedbackPanel extends StatelessWidget {
  const _FeedbackPanel({required this.isCorrect, required this.message});

  final bool isCorrect;
  final String message;

  @override
  Widget build(BuildContext context) {
    final background = isCorrect
        ? const Color(0xFFDDF3E4)
        : const Color(0xFFFDE8E8);
    final borderColor = isCorrect
        ? const Color(0xFF1E7A46)
        : const Color(0xFFC62828);
    final iconColor = isCorrect
        ? const Color(0xFF1E7A46)
        : const Color(0xFFC62828);
    final textColor = isCorrect
        ? const Color(0xFF144D2D)
        : const Color(0xFF7F1D1D);
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor, width: 1.5),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              isCorrect ? Icons.check_circle_rounded : Icons.cancel_rounded,
              color: iconColor,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: TextStyle(color: textColor, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
