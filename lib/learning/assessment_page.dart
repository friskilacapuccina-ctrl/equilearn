import 'package:flutter/material.dart';

import 'dart:async';

import 'assessment_content.dart';
import 'learning_content.dart';
import 'learning_preferences.dart';
import 'learning_progress.dart';
import 'modules_page.dart';
import 'voice_guide.dart';

class AssessmentPage extends StatefulWidget {
  const AssessmentPage({
    required this.kind,
    required this.progress,
    this.voiceGuide,
    this.preferences,
    super.key,
  });

  final AssessmentKind kind;
  final LearningProgressController progress;
  final VoiceGuide? voiceGuide;
  final LearningPreferencesController? preferences;

  @override
  State<AssessmentPage> createState() => _AssessmentPageState();
}

class _AssessmentPageState extends State<AssessmentPage> {
  late final List<AssessmentQuestion> _questions;
  late final List<int?> _answers;
  int _questionIndex = 0;
  bool _showReview = false;
  bool _submitted = false;
  int _score = 0;
  bool _isListeningForVoice = false;
  int _voiceTurn = 0;
  String? _voiceHint;
  late final VoiceGuide _voiceGuide;
  late final bool _ownsVoiceGuide;
  late Map<String, int> _correctByModule;
  late Map<String, int> _totalByModule;

  bool get _isPretest => widget.kind == AssessmentKind.pretest;
  AssessmentQuestion get _currentQuestion => _questions[_questionIndex];
  bool get _isCurrentRoute => ModalRoute.of(context)?.isCurrent ?? true;

  @override
  void initState() {
    super.initState();
    _ownsVoiceGuide = widget.voiceGuide == null;
    _voiceGuide = widget.voiceGuide ?? VoiceGuide();
    _questions = _isPretest ? pretestQuestions : posttestQuestions;
    _answers = List<int?>.filled(_questions.length, null);
    _correctByModule = {};
    _totalByModule = {};
    WidgetsBinding.instance.addPostFrameCallback((_) => _readCurrentQuestion());
  }

  Future<void> _readCurrentQuestion() async {
    try {
      final choices = _currentQuestion.options
          .asMap()
          .entries
          .map((e) => 'Pilihan ${e.key + 1}: ${e.value}')
          .join('. ');
      await _voiceGuide.speak(
        'Ayo, kita coba tantangan belajar! Ada ${_questions.length} soal. Soal ${_questionIndex + 1} dari ${_questions.length}. ${_currentQuestion.prompt}. Dengarkan pilihannya, ya. $choices. Menurutmu yang mana? Pilih satu jawaban.',
      );
    } catch (_) {
      // Use the operating system screen reader if speech synthesis is absent.
    }
    await _maybeAutoListen();
  }

  /// Opens the microphone right after Nara finishes the prompt, but only when
  /// that cannot trigger a permission dialog; otherwise Nara invites the tap
  /// that is allowed to ask for permission.
  Future<void> _maybeAutoListen() async {
    if (!mounted || !_isCurrentRoute || _showReview || _submitted) return;
    if (_isListeningForVoice) return;
    if (!await _voiceGuide.canStartListeningAutomatically()) {
      if (!mounted || !_isCurrentRoute || _showReview || _submitted) return;
      const hint = 'Ketuk area layar untuk menjawab dengan suara.';
      setState(() => _voiceHint = hint);
      await _say(hint);
      return;
    }
    if (!mounted || !_isCurrentRoute || _showReview || _submitted) return;
    await _listenForAnswer();
  }

  /// Tap on empty screen space: starts the microphone without hunting for a
  /// small button. Once the current question is answered the same tap waits
  /// for the "lanjut" keyword instead of listening for an answer. Answer
  /// options and navigation buttons win the gesture arena first, so their
  /// taps never land here.
  Future<void> _handleScreenTap() async {
    if (_showReview || _submitted || _isListeningForVoice) return;
    if (_answers[_questionIndex] != null) {
      await _listenForNextCommand();
      return;
    }
    await _listenForAnswer();
  }

  Future<void> _listenForAnswer() async {
    if (_isListeningForVoice || !mounted) return;
    final listeningTurn = ++_voiceTurn;
    int? acceptedIndex;
    setState(() {
      _isListeningForVoice = true;
      _voiceHint = 'Nara sedang menyiapkan mikrofon.';
    });
    try {
      // Started from the microphone button or a tap on empty screen space,
      // so permission is requested inside that user gesture.
      final permission = await _voiceGuide.prepareListening(
        preferServerTranscription: true,
      );
      if (!mounted || listeningTurn != _voiceTurn) return;
      if (permission != VoiceStatus.idle) {
        final message = _voiceGuide.messageFor(permission);
        if (mounted) setState(() => _voiceHint = message);
        await _say(message);
        return;
      }
      await _say(
        'Nara mulai mendengarkan. Sebut nomor pilihan atau jawabannya.',
      );
      if (!mounted || listeningTurn != _voiceTurn) return;
      // Haptic/click cue: Nara has stopped talking, the microphone is open.
      await _voiceGuide.signalListeningReady();
      // Jeda stabilisasi: kue mikrofon harus selesai lebih dulu supaya kata
      // pertama pengguna terekam penuh dan tidak menjadi jawaban Nara.
      await settleBeforeListening();
      final outcome = await _voiceGuide.listenOnce(
        timeout: const Duration(seconds: 15),
        preferServerTranscription: true,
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
        await _say(message);
        return;
      }
      final index = matchVoiceAnswer(
        outcome.transcript ?? '',
        _currentQuestion.options,
      );
      if (index == null) {
        _voiceGuide.classifyUnrecognized();
        final message = _voiceGuide.messageFor(VoiceStatus.unrecognized);
        setState(() => _voiceHint = message);
        await _say(message);
        return;
      }
      setState(() {
        _voiceHint = 'Nara berhenti mendengarkan.';
        _answers[_questionIndex] = index;
      });
      acceptedIndex = index;
    } finally {
      if (mounted && listeningTurn == _voiceTurn) {
        setState(() => _isListeningForVoice = false);
      }
    }
    // Konfirmasi dan tawaran "lanjut" berjalan setelah giliran mendengarkan
    // benar-benar selesai, agar penawaran berikutnya tidak dianggap bagian
    // dari giliran yang sama.
    await _confirmAnswer(acceptedIndex);
  }

  /// Confirms a stored answer, then offers the spoken keywords that move the
  /// assessment forward and opens the microphone when that is allowed without
  /// a permission prompt.
  Future<void> _confirmAnswer(int index) async {
    if (!mounted || _showReview || _submitted) return;
    if (_answers[_questionIndex] != index) return;
    await _say('${_answerStoredPrompt()} ${_nextCommandPrompt()}');
    await _maybeListenForNextCommand();
  }

  String _answerStoredPrompt() =>
      'Pilihan ${_answers[_questionIndex]! + 1} sudah tersimpan. Kamu hebat sudah menjawab!';

  String _nextCommandPrompt() => _questionIndex == _questions.length - 1
      ? 'Ucapkan selesai untuk memeriksa jawabannya.'
      : 'Ucapkan lanjut untuk ke soal berikutnya.';

  /// Opens the microphone for the continuation keyword only when that cannot
  /// prompt for permission; otherwise the learner taps the screen, which asks
  /// for the same keyword and may open the permission dialog.
  Future<void> _maybeListenForNextCommand() async {
    if (!mounted || !_isCurrentRoute || _showReview || _submitted) return;
    if (_isListeningForVoice || _answers[_questionIndex] == null) return;
    if (!await _voiceGuide.canStartListeningAutomatically()) return;
    if (!mounted || !_isCurrentRoute || _showReview || _submitted) return;
    await _listenForNextCommand();
  }

  /// Waits for "lanjut"/"berikutnya"/"soal selanjutnya", or "selesai" on the
  /// last question, and runs the very same action as the Berikutnya button.
  Future<void> _listenForNextCommand() async {
    if (_isListeningForVoice || !mounted) return;
    if (_answers[_questionIndex] == null) return;
    final listeningTurn = ++_voiceTurn;
    setState(() {
      _isListeningForVoice = true;
      _voiceHint = 'Nara menunggu perintah lanjut atau selesai.';
    });
    try {
      final permission = await _voiceGuide.prepareListening(
        preferServerTranscription: true,
      );
      if (!mounted || listeningTurn != _voiceTurn) return;
      if (permission != VoiceStatus.idle) {
        final message = _voiceGuide.messageFor(permission);
        setState(() => _voiceHint = message);
        await _say(message);
        return;
      }
      await _say(_nextCommandPrompt());
      if (!mounted || listeningTurn != _voiceTurn) return;
      await _voiceGuide.signalListeningReady();
      await settleBeforeListening();
      final outcome = await _voiceGuide.listenOnce(
        timeout: const Duration(seconds: 15),
        preferServerTranscription: true,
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
        await _say(message);
        return;
      }
      final words = outcome.transcript ?? '';
      final isLast = _questionIndex == _questions.length - 1;
      if (wantsNextQuestion(words) || (isLast && wantsToFinish(words))) {
        setState(() => _voiceHint = 'Nara berhenti mendengarkan.');
        _goToNextQuestion();
        return;
      }
      setState(() => _voiceHint = 'Nara belum mengenali perintah itu.');
      await _say('Nara belum mengenali perintah itu. ${_nextCommandPrompt()}');
    } finally {
      if (mounted && listeningTurn == _voiceTurn) {
        setState(() => _isListeningForVoice = false);
      }
    }
  }

  /// Satu-satunya jalur pindah soal: tombol Berikutnya dan perintah suara
  /// "lanjut" memakai fungsi ini, sehingga keduanya selalu berperilaku sama.
  void _goToNextQuestion() {
    // Meninggalkan soal mengakhiri giliran mendengarkan yang sedang terbuka,
    // agar hasil telat tidak pernah memajukan soal yang salah.
    _voiceTurn++;
    unawaited(_voiceGuide.cancelListening());
    if (_questionIndex == _questions.length - 1) {
      setState(() {
        _showReview = true;
        _isListeningForVoice = false;
      });
      _say('Baik, kita periksa jawabannya.');
      return;
    }
    setState(() {
      _questionIndex++;
      _isListeningForVoice = false;
      _voiceHint = null;
    });
    _readCurrentQuestion();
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
    await _say(message);
  }

  Future<void> _say(String text) async {
    try {
      await _voiceGuide.speak(text);
    } catch (_) {}
  }

  @override
  void dispose() {
    unawaited(_voiceGuide.cancelListening());
    unawaited(_voiceGuide.stopSpeaking());
    if (_ownsVoiceGuide) unawaited(_voiceGuide.disposeVoiceGuide());
    super.dispose();
  }

  void _submitAnswers() {
    var score = 0;
    final correctByModule = {
      for (final module in learningModules) module.id: 0,
    };
    final totalByModule = {for (final module in learningModules) module.id: 0};

    for (var index = 0; index < _questions.length; index++) {
      final question = _questions[index];
      totalByModule[question.moduleId] = totalByModule[question.moduleId]! + 1;
      if (_answers[index] == question.correctIndex) {
        score++;
        correctByModule[question.moduleId] =
            correctByModule[question.moduleId]! + 1;
      }
    }

    _score = score;
    _correctByModule = correctByModule;
    _totalByModule = totalByModule;
    widget.progress.recordAssessment(
      kind: widget.kind,
      score: score,
      total: _questions.length,
      correctByModule: correctByModule,
      totalByModule: totalByModule,
    );
    setState(() {
      _submitted = true;
      _showReview = false;
    });
  }

  void _retry() {
    setState(() {
      for (var index = 0; index < _answers.length; index++) {
        _answers[index] = null;
      }
      _questionIndex = 0;
      _showReview = false;
      _submitted = false;
      _score = 0;
    });
    _readCurrentQuestion();
  }

  @override
  Widget build(BuildContext context) {
    final title = _isPretest ? 'Pretest' : 'Posttest';
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Kembali ke Menu Belajar',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: Text(title),
      ),
      body: SafeArea(
        // Tapping empty screen space activates Nara's microphone. Answer
        // options and navigation buttons are hit first and win the gesture
        // arena, so pressing them never starts a listening turn by accident.
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _handleScreenTap,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1040),
              child: _submitted
                  ? _buildResults(context)
                  : _showReview
                  ? _buildReview(context)
                  : _buildQuestion(context),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuestion(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
    children: [
      Text(
        _isPretest ? 'Cek awal belajarmu' : 'Cek kembali yang sudah dipelajari',
        style: Theme.of(context).textTheme.titleLarge,
      ),
      const SizedBox(height: 6),
      Text(
        _isPretest
            ? 'Ini bukan tes medis. Jawaban membantu memilih materi yang dapat dipelajari kembali.'
            : 'Hasil ini hanya untuk melihat materi yang sudah dipahami dan yang ingin diulang.',
        style: Theme.of(context).textTheme.bodyMedium,
      ),
      const SizedBox(height: 16),
      Semantics(
        label: 'Soal ${_questionIndex + 1} dari ${_questions.length}',
        child: Text(
          'Soal ${_questionIndex + 1} dari ${_questions.length}',
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ),
      const SizedBox(height: 8),
      Semantics(
        label: 'Kemajuan soal ${_questionIndex + 1} dari ${_questions.length}',
        child: LinearProgressIndicator(
          value: (_questionIndex + 1) / _questions.length,
          minHeight: 8,
          borderRadius: BorderRadius.circular(8),
          backgroundColor: const Color(0xFFE3EAE6),
          color: const Color(0xFF145B50),
        ),
      ),
      const SizedBox(height: 18),
      Semantics(
        header: true,
        child: Text(
          _currentQuestion.prompt,
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(fontSize: 23),
        ),
      ),
      const SizedBox(height: 8),
      VoicePlaybackControls(
        voiceGuide: _voiceGuide,
        repeatLabel: 'Ulangi soal',
      ),
      const SizedBox(height: 14),
      for (
        var optionIndex = 0;
        optionIndex < _currentQuestion.options.length;
        optionIndex++
      )
        Padding(
          padding: const EdgeInsets.only(bottom: 9),
          child: _AssessmentOption(
            key: ValueKey('assessment-option-$optionIndex'),
            optionIndex: optionIndex,
            text: _currentQuestion.options[optionIndex],
            selected: _answers[_questionIndex] == optionIndex,
            onPressed: () {
              setState(() => _answers[_questionIndex] = optionIndex);
              _confirmAnswer(optionIndex);
            },
          ),
        ),
      const SizedBox(height: 14),
      LayoutBuilder(
        builder: (context, constraints) {
          final previous = OutlinedButton.icon(
            key: const ValueKey('assessment-previous'),
            onPressed: _questionIndex == 0
                ? null
                : () {
                    setState(() => _questionIndex--);
                    _readCurrentQuestion();
                  },
            icon: const Icon(Icons.arrow_back_rounded),
            label: const Text('Sebelumnya'),
          );
          final next = FilledButton.icon(
            key: const ValueKey('assessment-next'),
            onPressed: _goToNextQuestion,
            icon: Icon(
              _questionIndex == _questions.length - 1
                  ? Icons.fact_check_outlined
                  : Icons.arrow_forward_rounded,
            ),
            label: Text(
              _questionIndex == _questions.length - 1
                  ? 'Periksa Jawaban'
                  : 'Berikutnya',
            ),
          );
          if (constraints.maxWidth < 380) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(height: 52, child: previous),
                const SizedBox(height: 8),
                SizedBox(height: 52, child: next),
              ],
            );
          }
          return Row(
            children: [
              Expanded(child: SizedBox(height: 52, child: previous)),
              const SizedBox(width: 10),
              Expanded(child: SizedBox(height: 52, child: next)),
            ],
          );
        },
      ),
      const SizedBox(height: 16),
      Semantics(
        liveRegion: true,
        child: Text(
          _voiceHint ?? 'Mikrofon mati. Ketuk area layar atau tombol untuk menjawab dengan suara.',
        ),
      ),
      const SizedBox(height: 8),
      OutlinedButton.icon(
        key: const ValueKey('assessment-voice-answer'),
        onPressed: _isListeningForVoice
            ? _cancelVoiceAnswer
            : _answers[_questionIndex] != null
            ? _listenForNextCommand
            : _listenForAnswer,
        icon: Icon(
          _isListeningForVoice ? Icons.stop_circle_outlined : Icons.mic_rounded,
        ),
        label: Text(
          _isListeningForVoice
              ? 'Berhenti mendengarkan'
              : _answers[_questionIndex] != null
              ? 'Ucapkan lanjut'
              : 'Jawab dengan suara',
        ),
      ),
    ],
  );

  Widget _buildReview(BuildContext context) {
    final unanswered = _answers.where((answer) => answer == null).length;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
            children: [
              Text(
                'Periksa jawaban',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                unanswered == 0
                    ? 'Periksa ringkasan ini sebelum mengumpulkan jawaban.'
                    : 'Masih ada $unanswered soal kosong. Jawaban kosong dihitung sebagai belum benar. Kamu dapat kembali untuk mengisinya.',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 14),
              for (var index = 0; index < _questions.length; index++)
                _AssessmentReviewRow(
                  number: index + 1,
                  answer: _answers[index] == null
                      ? null
                      : _questions[index].options[_answers[index]!],
                  onTap: () {
                    setState(() {
                      _questionIndex = index;
                      _showReview = false;
                    });
                    _readCurrentQuestion();
                  },
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: Column(
            children: [
              SizedBox(
                width: double.infinity,
                height: 52,
                child: OutlinedButton.icon(
                  onPressed: () => setState(() {
                    _questionIndex = _answers.indexWhere(
                      (answer) => answer == null,
                    );
                    if (_questionIndex < 0) _questionIndex = 0;
                    _showReview = false;
                  }),
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Kembali Perbaiki Jawaban'),
                ),
              ),

              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton.icon(
                  key: const ValueKey('assessment-submit'),
                  onPressed: _submitAnswers,
                  icon: const Icon(Icons.check_rounded),
                  label: const Text('Kumpulkan Jawaban'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildResults(BuildContext context) {
    final previousPretest = widget.progress.assessmentResult(
      AssessmentKind.pretest,
    );
    final correctModules = learningModules.where((module) {
      final total = _totalByModule[module.id] ?? 0;
      return total > 0 && (_correctByModule[module.id] ?? 0) == total;
    }).toList();
    final reviewModules = learningModules.where((module) {
      final total = _totalByModule[module.id] ?? 0;
      return total > 0 && (_correctByModule[module.id] ?? 0) < total;
    }).toList();

    return ListView(
      padding: const EdgeInsets.all(22),
      children: [
        const Icon(
          Icons.emoji_events_outlined,
          size: 62,
          color: Color(0xFF145B50),
        ),
        const SizedBox(height: 10),
        Text(
          _isPretest ? 'Pretest selesai' : 'Posttest selesai',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 10),
        Semantics(
          liveRegion: true,
          label: 'Nilai $_score dari ${_questions.length}.',
          child: Text(
            'Nilai: $_score dari ${_questions.length}',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Benar $_score · Salah atau kosong ${_questions.length - _score}',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        const SizedBox(height: 8),
        Text(
          'Hasil ini hanya membantu memilih materi belajar. Hasil bukan diagnosis atau label kemampuan.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        if (!_isPretest && previousPretest != null) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFE5EFE5),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              'Perbandingan sesi: pretest ${previousPretest.score} dari ${previousPretest.total}; posttest $_score dari ${_questions.length}.',
              style: const TextStyle(color: Color(0xFF173B38)),
            ),
          ),
        ],
        const SizedBox(height: 20),
        Text(
          'Ringkasan per materi',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        for (final module in learningModules)
          if ((_totalByModule[module.id] ?? 0) > 0)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _ModuleResultRow(
                title: module.title,
                correct: _correctByModule[module.id] ?? 0,
                total: _totalByModule[module.id] ?? 0,
              ),
            ),
        const SizedBox(height: 10),
        Text(
          'Materi yang dapat dipelajari kembali',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 5),
        Text(
          reviewModules.isEmpty
              ? 'Semua kelompok materi pada latihan ini dijawab benar. Kamu tetap boleh membaca modul kapan saja.'
              : reviewModules.map((module) => module.title).join('\n'),
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        if (correctModules.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text(
            'Pada latihan ini, semua soal kelompok ${correctModules.map((module) => module.title).join(', ')} dijawab benar.',
            style: const TextStyle(color: Color(0xFF344D48)),
          ),
        ],
        const SizedBox(height: 20),
        SizedBox(
          height: 52,
          child: FilledButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ModulesPage(
                  progress: widget.progress,
                  preferences: widget.preferences,
                  voiceGuide: _voiceGuide,
                ),
              ),
            ),
            icon: const Icon(Icons.menu_book_rounded),
            label: const Text('Kembali Belajar'),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 52,
          child: OutlinedButton.icon(
            onPressed: _retry,
            icon: const Icon(Icons.refresh_rounded),
            label: Text(_isPretest ? 'Ulangi Pretest' : 'Ulangi Posttest'),
          ),
        ),
      ],
    );
  }
}

class _AssessmentOption extends StatelessWidget {
  const _AssessmentOption({
    super.key,
    required this.optionIndex,
    required this.text,
    required this.selected,
    required this.onPressed,
  });

  final int optionIndex;
  final String text;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: 'Pilihan ${String.fromCharCode(65 + optionIndex)}. $text',
    onTap: onPressed,
    child: ExcludeSemantics(
      child: Material(
        color: selected ? const Color(0xFFE3F2EA) : const Color(0xFFFFFBF4),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            constraints: const BoxConstraints(minHeight: 62),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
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
                    String.fromCharCode(65 + optionIndex),
                    style: TextStyle(
                      color: selected ? Colors.white : const Color(0xFF173B38),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(text)),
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

class _AssessmentReviewRow extends StatelessWidget {
  const _AssessmentReviewRow({
    required this.number,
    required this.answer,
    required this.onTap,
  });

  final int number;
  final String? answer;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Semantics(
      button: true,
      label:
          'Soal $number. ${answer == null ? 'Belum dijawab' : 'Sudah dijawab: $answer'}',
      onTap: onTap,
      child: ExcludeSemantics(
        child: Material(
          color: const Color(0xFFFFFBF4),
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.all(13),
              child: Row(
                children: [
                  Icon(
                    answer == null
                        ? Icons.radio_button_unchecked
                        : Icons.check_circle_outline_rounded,
                    color: const Color(0xFF145B50),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text('Soal $number: ${answer ?? 'Belum dijawab'}'),
                  ),
                  const Icon(Icons.edit_outlined, size: 19),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _ModuleResultRow extends StatelessWidget {
  const _ModuleResultRow({
    required this.title,
    required this.correct,
    required this.total,
  });

  final String title;
  final int correct;
  final int total;

  @override
  Widget build(BuildContext context) {
    final isAllCorrect = correct == total;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBF4),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            isAllCorrect
                ? Icons.check_circle_outline_rounded
                : Icons.menu_book_outlined,
            color: const Color(0xFF145B50),
          ),
          const SizedBox(width: 9),
          Expanded(child: Text(title)),
          Text('$correct dari $total'),
        ],
      ),
    );
  }
}
