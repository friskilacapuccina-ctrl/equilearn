import 'dart:async';

import 'package:flutter/material.dart';

import 'learning_content.dart';
import 'learning_progress.dart';
import 'learning_preferences.dart';
import 'modules_page.dart';
import 'quiz_page.dart';
import 'voice_guide.dart';

class ModuleDetailPage extends StatefulWidget {
  const ModuleDetailPage({
    required this.module,
    required this.progress,
    this.preferences,
    this.voiceGuide,
    super.key,
  });

  final LearningModule module;
  final LearningProgressController progress;
  final LearningPreferencesController? preferences;
  final VoiceGuide? voiceGuide;

  @override
  State<ModuleDetailPage> createState() => _ModuleDetailPageState();
}

class _ModuleDetailPageState extends State<ModuleDetailPage> {
  int? _activityChoice;
  int _sectionIndex = 0;
  bool _showActivity = false;
  bool _isSpeaking = false;
  bool _isListeningForActivity = false;
  bool _lessonVoiceCommandsAvailable = true;
  int _activityVoiceTurn = 0;
  String? _activityVoiceHint;
  late final VoiceGuide _voiceGuide;
  late final bool _ownsVoiceGuide;
  bool _narrationActive = false;
  bool _narrationPaused = false;
  bool _lessonIntroRead = false;
  bool _quizOfferStarted = false;
  bool _lessonReadComplete = false;
  bool _lessonChoiceResolved = false;
  final ScrollController _contentScrollController = ScrollController();
  late final List<GlobalKey> _sectionKeys;

  @override
  void initState() {
    super.initState();
    _ownsVoiceGuide = widget.voiceGuide == null;
    _voiceGuide = widget.voiceGuide ?? VoiceGuide();
    _sectionKeys = List<GlobalKey>.generate(
      widget.module.sections.length,
      (_) => GlobalKey(),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && (widget.preferences?.readAloud ?? true)) {
        _readLessonAndOfferQuiz();
      }
    });
  }

  Future<void> _readLessonAndOfferQuiz() async {
    if (_narrationActive || _lessonReadComplete || !mounted) return;
    _narrationActive = true;
    _narrationPaused = false;
    final module = widget.module;
    try {
      if (!_lessonIntroRead) {
        _lessonIntroRead = true;
        await _speakLessonWithVoiceCommands(
          'Hai, teman belajar! Yuk, kita belajar ${module.title}. ${module.summary} Setelah setiap kalimat, kamu bisa bilang berhenti untuk jeda, lanjut untuk meneruskan, atau ulangi untuk mendengar kalimat tadi lagi.',
        );
      }

      final firstSection = _showActivity
          ? module.sections.length
          : _sectionIndex;
      for (var index = firstSection; index < module.sections.length; index++) {
        if (!mounted || _narrationPaused) return;
        await _showSection(index);
        if (!mounted || _narrationPaused) return;
        final section = module.sections[index];
        await _speakLessonWithVoiceCommands(
          '${section.heading}. ${section.body} Contohnya, ${section.example}',
        );
      }

      if (!mounted || _narrationPaused) return;
      setState(() => _showActivity = true);
      await WidgetsBinding.instance.endOfFrame;
      await _speakActivity();
    } finally {
      _narrationActive = false;
    }
  }

  Future<void> _listenForActivityAnswer() async {
    if (_isListeningForActivity) return;
    final listeningTurn = ++_activityVoiceTurn;
    setState(() {
      _isListeningForActivity = true;
      _activityVoiceHint = 'Nara sedang menyiapkan mikrofon.';
    });
    try {
      final permission = await _voiceGuide.prepareListening(
        preferServerTranscription: true,
      );
      if (!mounted || listeningTurn != _activityVoiceTurn) return;
      if (permission != VoiceStatus.idle) {
        final message = _voiceGuide.messageFor(permission);
        if (mounted) setState(() => _activityVoiceHint = message);
        await _speakText(message);
        return;
      }
      await _speakText(
        'Nara mendengarkan jawabanmu. Sebutkan nomor pilihan atau jawab dengan kata-katamu sendiri.',
      );
      if (!mounted || listeningTurn != _activityVoiceTurn) return;
      final result = await _voiceGuide.listenOnce(
        timeout: const Duration(seconds: 8),
        preferServerTranscription: true,
      );
      if (!mounted || listeningTurn != _activityVoiceTurn) return;
      if (result.status != VoiceStatus.recognized) {
        final message = _voiceGuide.messageFor(result.status);
        setState(() => _activityVoiceHint = message);
        await _speakText(message);
        return;
      }
      final choice = _matchActivityAnswer(result.transcript ?? '');
      if (choice == null) {
        _voiceGuide.classifyUnrecognized();
        final message = _voiceGuide.messageFor(VoiceStatus.unrecognized);
        setState(() => _activityVoiceHint = message);
        await _speakText(message);
        return;
      }
      setState(() => _activityVoiceHint = 'Nara berhenti mendengarkan.');
      await _speakText('Nara berhenti mendengarkan.');
      await _chooseActivity(choice, fromVoice: true);
    } finally {
      if (mounted && listeningTurn == _activityVoiceTurn) {
        setState(() => _isListeningForActivity = false);
      }
    }
  }

  Future<void> _cancelActivityListening() async {
    ++_activityVoiceTurn;
    await _voiceGuide.cancelListening();
    if (!mounted) return;
    final message = _voiceGuide.messageFor(VoiceStatus.cancelled);
    setState(() {
      _isListeningForActivity = false;
      _activityVoiceHint = message;
    });
    await _speakText(message);
  }

  Future<void> _speakActivity() async {
    final activity = widget.module.activity;
    await _speakLessonWithVoiceCommands(
      'Sekarang aktivitas kecil, ya. ${activity.title}. ${activity.instruction}. ${_spokenActivityOptions()}',
    );
    if (mounted && !_narrationPaused && _activityChoice == null) {
      await _listenForActivityAnswer();
    }
  }

  Future<void> _speakLessonWithVoiceCommands(String text) async {
    final sentences = text
        .split(RegExp(r'(?<=[.!?])\s+'))
        .map((sentence) => sentence.trim())
        .where((sentence) => sentence.isNotEmpty);
    for (final sentence in sentences) {
      if (!mounted || _narrationPaused) return;
      await _speakText(sentence);
      if (!mounted || _narrationPaused) return;
      await _listenForLessonCommand(sentence);
    }
  }

  Future<void> _listenForLessonCommand(String lastSentence) async {
    if (!_lessonVoiceCommandsAvailable || !mounted) return;
    final ready = await _voiceGuide.prepareListening();
    if (!mounted) return;
    if (ready != VoiceStatus.idle) {
      _lessonVoiceCommandsAvailable = false;
      if (mounted) {
        setState(() => _activityVoiceHint = _voiceGuide.messageFor(ready));
      }
      return;
    }
    final result = await _voiceGuide.listenOnce(
      timeout: const Duration(seconds: 4),
      fallbackOnNoSpeech: false,
    );
    if (!mounted) return;
    if (result.status == VoiceStatus.unavailable ||
        result.status == VoiceStatus.permissionDenied ||
        result.status == VoiceStatus.permissionDeniedPermanently) {
      _lessonVoiceCommandsAvailable = false;
      final message = _voiceGuide.messageFor(result.status);
      if (mounted) setState(() => _activityVoiceHint = message);
      await _speakText(message);
      return;
    }
    // Give the learner the full listening window, then continue quietly.
    if (result.status == VoiceStatus.noSpeech) return;
    if (result.status != VoiceStatus.recognized) return;
    final words = _normalizeVoiceWords(result.transcript ?? '');
    if (_containsVoiceCommand(words, const [
      'berhenti',
      'berhenti dulu',
      'stop',
      'jeda',
      'pause',
      'cukup dulu',
      'diam dulu',
      'sudah dulu',
      'hentikan',
      'berhentikan',
      'berhenti membaca',
      'stop membaca',
    ])) {
      _narrationPaused = true;
      await _voiceGuide.stopSpeaking();
      if (mounted) {
        setState(
          () => _activityVoiceHint =
              'Materi dijeda. Katakan lanjut untuk meneruskan.',
        );
      }
      await _speakText(
        'Baik, materi berhenti dulu. Katakan lanjut atau teruskan kalau kamu siap.',
      );
      await _waitForLessonResume(lastSentence);
      return;
    }
    if (_containsVoiceCommand(words, const [
      'ulangi',
      'ulang',
      'ulang lagi',
      'sekali lagi',
      'bacakan lagi',
      'ulangi kalimat',
      'ulang kalimat',
      'repeat',
    ])) {
      await _speakText(lastSentence);
      return;
    }
    if (_containsVoiceCommand(words, const [
      'lanjut',
      'lanjutkan',
      'terus',
      'teruskan',
      'ayo lanjut',
      'lanjut baca',
      'lanjutkan bacaan',
      'terus baca',
      'next',
      'berikutnya',
    ])) {
      await _speakText('Baik, kita lanjutkan.');
      return;
    }
    await _speakText(
      'Nara mendengar jawabanmu. Untuk mengatur bacaan, kamu bisa bilang berhenti, lanjut, atau ulangi.',
    );
  }

  Future<void> _waitForLessonResume(String lastSentence) async {
    while (mounted && _narrationPaused && _lessonVoiceCommandsAvailable) {
      final ready = await _voiceGuide.prepareListening();
      if (!mounted) return;
      if (ready != VoiceStatus.idle) {
        _lessonVoiceCommandsAvailable = false;
        if (mounted) {
          setState(() => _activityVoiceHint = _voiceGuide.messageFor(ready));
        }
        return;
      }
      final result = await _voiceGuide.listenOnce(
        timeout: const Duration(seconds: 8),
      );
      if (!mounted) return;
      if (result.status == VoiceStatus.cancelled) return;
      if (result.status == VoiceStatus.unavailable ||
          result.status == VoiceStatus.permissionDenied ||
          result.status == VoiceStatus.permissionDeniedPermanently) {
        _lessonVoiceCommandsAvailable = false;
        final message = _voiceGuide.messageFor(result.status);
        if (mounted) setState(() => _activityVoiceHint = message);
        await _speakText(message);
        return;
      }
      if (result.status != VoiceStatus.recognized) continue;
      final words = _normalizeVoiceWords(result.transcript ?? '');
      if (_containsVoiceCommand(words, const [
        'lanjut',
        'lanjutkan',
        'terus',
        'teruskan',
        'ayo lanjut',
        'lanjut baca',
        'next',
      ])) {
        _narrationPaused = false;
        if (mounted) setState(() => _activityVoiceHint = 'Materi dilanjutkan.');
        await _speakText('Siap, kita lanjutkan.');
        return;
      }
      if (_containsVoiceCommand(words, const [
        'ulangi',
        'ulang',
        'ulang lagi',
        'sekali lagi',
        'bacakan lagi',
        'repeat',
      ])) {
        await _speakText(lastSentence);
        continue;
      }
      if (_containsVoiceCommand(words, const [
        'berhenti',
        'stop',
        'cukup dulu',
        'sudah dulu',
      ])) {
        await _speakText(
          'Baik, Nara tetap menunggu. Katakan lanjut kalau siap.',
        );
      } else {
        await _speakText(
          'Nara mendengar. Katakan lanjut untuk meneruskan materi.',
        );
      }
    }
  }

  String _normalizeVoiceWords(String words) => words
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  bool _containsVoiceCommand(String words, List<String> phrases) =>
      phrases.any((phrase) => words.contains(phrase));

  String _spokenActivityOptions() => widget.module.activity.options
      .asMap()
      .entries
      .map((entry) => 'Pilihan ${entry.key + 1}: ${entry.value}')
      .join('. ');

  int? _matchActivityAnswer(String raw) {
    final answer = raw
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (answer.isEmpty) return null;
    const numberWords = ['satu', 'dua', 'tiga', 'empat', 'lima'];
    for (
      var index = 0;
      index < widget.module.activity.options.length;
      index++
    ) {
      if (answer == '${index + 1}' ||
          answer.contains('pilihan ${index + 1}') ||
          answer.contains('nomor ${index + 1}') ||
          answer.split(' ').contains(numberWords[index])) {
        return index;
      }
    }
    final answerWords = answer
        .split(' ')
        .where((word) => word.length > 2)
        .toSet();
    final scores = widget.module.activity.options.map((option) {
      final words = option
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
          .split(RegExp(r'\s+'))
          .where((word) => word.length > 2)
          .toSet();
      return answerWords.intersection(words).length;
    }).toList();
    final highest = scores.isEmpty ? 0 : scores.reduce((a, b) => a > b ? a : b);
    if (highest == 0 || scores.where((score) => score == highest).length != 1) {
      return null;
    }
    return scores.indexOf(highest);
  }

  Future<void> _chooseActivity(int index, {bool fromVoice = false}) async {
    if (_activityChoice != null ||
        index < 0 ||
        index >= widget.module.activity.options.length) {
      return;
    }
    final stopNarration = !fromVoice && _narrationActive;
    if (stopNarration) _narrationPaused = true;
    setState(() {
      _activityChoice = index;
      _showActivity = true;
      _lessonReadComplete = true;
      if (fromVoice) _narrationPaused = false;
    });
    if (stopNarration) {
      await _voiceGuide.stopSpeaking();
      await _voiceGuide.cancelListening();
    }
    if (!mounted) return;
    final activity = widget.module.activity;
    await _speakText(
      index == activity.correctIndex
          ? 'Hebat, jawabanmu benar! ${activity.feedback}'
          : 'Terima kasih sudah mencoba. Jawaban yang tepat adalah pilihan ${activity.correctIndex + 1}, ${activity.options[activity.correctIndex]}. ${activity.feedback}',
    );
    if (mounted) await _completeLessonAndOfferQuiz();
  }

  Future<void> _completeLessonAndOfferQuiz() async {
    if (!mounted) return;
    setState(() => _lessonReadComplete = true);
    if (_quizOfferStarted) return;
    _quizOfferStarted = true;
    await _speakText(
      'Hebat, semua bagian dan aktivitas materi ${widget.module.title} sudah selesai! Kamu bisa bilang kuis, materi berikutnya, atau cukup dulu.',
    );
  }

  Future<void> _pauseLessonFromButton() async {
    final wasActive = _narrationActive || _isSpeaking;
    _narrationPaused = true;
    await _voiceGuide.stopSpeaking();
    await _voiceGuide.cancelListening();
    if (mounted) setState(() {});
    if (wasActive) {
      await _speakText(
        'Baik, aku berhenti dulu. Katakan lanjut kalau sudah siap.',
      );
    }
  }

  Future<void> _resumeLesson() async {
    _narrationPaused = false;
    await _readLessonAndOfferQuiz();
  }

  Future<void> _resolveLessonChoice(_VoiceIntent choice) async {
    if (_lessonChoiceResolved || !mounted) return;
    _lessonChoiceResolved = true;
    await _voiceGuide.cancelListening();
    if (choice == _VoiceIntent.next) {
      await _openNextModule();
      return;
    }
    if (choice == _VoiceIntent.quiz) {
      await _voiceGuide.speak(
        'Asyik, kita mulai kuisnya! Dengarkan soal dan pilihan jawabannya, lalu jawab dengan nomor atau sebut jawabannya.',
      );
      if (!mounted) return;
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => QuizPage(
            module: widget.module,
            progress: widget.progress,
            voiceGuide: _voiceGuide,
          ),
        ),
      );
      return;
    }
    await _voiceGuide.speak('Baik, kita cukupkan dulu, ya.');
  }

  Future<void> _openNextModule() async {
    final index = learningModules.indexWhere(
      (module) => module.id == widget.module.id,
    );
    if (index < 0 || index >= learningModules.length - 1) {
      await _voiceGuide.speak(
        'Ini materi terakhir yang tersedia. Kamu sudah menyelesaikan semua materi. Hebat!',
      );
      return;
    }
    final next = learningModules[index + 1];
    await _voiceGuide.speak('Siap! Kita lanjut ke ${next.title}.');
    if (!mounted) return;
    Navigator.of(context).pushReplacement<void, void>(
      MaterialPageRoute<void>(
        builder: (_) => ModulesPage(
          progress: widget.progress,
          preferences: widget.preferences,
          voiceGuide: _voiceGuide,
          initialModuleId: next.id,
        ),
      ),
    );
  }

  Future<void> _speakText(String text) async {
    if (mounted) setState(() => _isSpeaking = true);
    await _voiceGuide.speak(text);
    if (mounted) setState(() => _isSpeaking = false);
  }

  Future<void> _showSection(int index) async {
    if (!mounted || index < 0 || index >= widget.module.sections.length) return;
    setState(() {
      _sectionIndex = index;
      _showActivity = false;
    });
    await WidgetsBinding.instance.endOfFrame;
    final sectionContext = _sectionKeys[index].currentContext;
    if (!mounted || sectionContext == null || !sectionContext.mounted) return;
    await Scrollable.ensureVisible(
      sectionContext,
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeInOutCubic,
      alignment: 0.08,
    );
  }

  Future<void> _speakCurrentStep() async {
    final module = widget.module;
    if (widget.preferences?.stepByStep ?? true) {
      if (_showActivity) {
        await _speakLessonWithVoiceCommands(
          'Sekarang waktunya tantangan kecil! ${module.activity.title}. ${module.activity.instruction}. Yuk, dengarkan pilihan jawabannya. ${module.activity.options.asMap().entries.map((e) => 'Pilihan ${e.key + 1}: ${e.value}').join('. ')}. Menurutmu yang mana? Pilih satu, ya!',
        );
      } else {
        final section = module.sections[_sectionIndex];
        await _speakLessonWithVoiceCommands(
          'Hai, teman belajar! Yuk, kita lanjut ke bagian ${_sectionIndex + 1}. ${section.heading}. ${section.body}. Contohnya begini: ${section.example}. Coba ceritakan kembali dengan kata-katamu. Kalau sudah siap, pilih bagian berikutnya, ya!',
        );
      }
    } else {
      await _speakModule();
    }
  }

  Future<void> _speakModule() async {
    final module = widget.module;
    final text = [
      module.title,
      module.summary,
      ...module.sections.expand(
        (section) => [
          section.heading,
          section.body,
          'Contoh. ${section.example}',
        ],
      ),
      module.activity.title,
      module.activity.instruction,
    ].join('. ');
    await _speakLessonWithVoiceCommands(text);
  }

  @override
  void dispose() {
    unawaited(_voiceGuide.cancelListening());
    unawaited(_voiceGuide.stopSpeaking());
    if (_ownsVoiceGuide) unawaited(_voiceGuide.disposeVoiceGuide());
    _contentScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final module = widget.module;
    final activity = module.activity;
    final stepByStep = widget.preferences?.stepByStep ?? true;
    final requireLessonCompletion =
        widget.voiceGuide != null && (widget.preferences?.readAloud ?? true);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Kembali ke Daftar Modul',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: Text(
          module.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1040),
            child: ListView(
              controller: _contentScrollController,
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              children: [
                Semantics(
                  image: true,
                  label:
                      'Ikon untuk ${module.title}. Ilustrasi khusus belum tersedia. Deskripsi ilustrasi yang direncanakan: ${module.accessibleIllustrationDescription}',
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 118),
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: module.color,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          module.icon,
                          size: 52,
                          color: const Color(0xFF145B50),
                        ),
                        const SizedBox(width: 16),
                        const Expanded(
                          child: Text(
                            'Ilustrasi khusus belum tersedia. Ikon dan deskripsi teks membantu mengenali topik.',
                            style: TextStyle(
                              color: Color(0xFF173B38),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  module.title,
                  key: const ValueKey('module-detail-title'),
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                Text(
                  module.summary,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const SizedBox(height: 20),
                Text(
                  'Tujuan belajar',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                for (final objective in module.objectives)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Semantics(
                      label: 'Tujuan belajar: $objective',
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.check_circle_outline_rounded,
                            size: 20,
                            color: Color(0xFF145B50),
                          ),
                          const SizedBox(width: 9),
                          Expanded(child: Text(objective)),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                if (widget.preferences?.readAloud ?? true)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        FilledButton.icon(
                          onPressed: _isSpeaking || _narrationActive
                              ? null
                              : _speakModule,
                          icon: const Icon(Icons.volume_up_rounded),
                          label: const Text('Bacakan seluruh materi'),
                        ),
                        if (_narrationPaused && !_lessonReadComplete)
                          OutlinedButton.icon(
                            onPressed: _resumeLesson,
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: const Text('Lanjutkan materi'),
                          ),
                        if (_isSpeaking || _narrationActive)
                          OutlinedButton.icon(
                            onPressed: _pauseLessonFromButton,
                            icon: const Icon(Icons.stop_rounded),
                            label: const Text('Jeda bacaan'),
                          ),
                      ],
                    ),
                  )
                else
                  const _AvailabilityNote(
                    icon: Icons.volume_off_outlined,
                    message: 'Suara otomatis sedang mati. Kamu bisa menyalakannya kembali di Cara Belajar.',
                  ),
                if (widget.preferences?.readAloud ?? true)
                  VoicePlaybackControls(
                    voiceGuide: _voiceGuide,
                    repeatLabel: 'Ulangi materi',
                  ),
                const SizedBox(height: 20),
                Text(
                  'Mari belajar',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                if (stepByStep) ...[
                  _LearningSectionView(
                    key: _sectionKeys[_sectionIndex],
                    number: _sectionIndex + 1,
                    section: module.sections[_sectionIndex],
                  ),
                  Text(
                    'Bagian ${_sectionIndex + 1} dari ${module.sections.length}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _sectionIndex > 0 || _showActivity
                            ? () async {
                                await _pauseLessonFromButton();
                                if (_showActivity) {
                                  await _showSection(_sectionIndex);
                                } else {
                                  await _showSection(_sectionIndex - 1);
                                }
                                _speakCurrentStep();
                              }
                            : null,
                        icon: const Icon(Icons.arrow_back_rounded),
                        label: const Text('Sebelumnya'),
                      ),
                      if (!_showActivity)
                        FilledButton.icon(
                          onPressed: () async {
                            await _pauseLessonFromButton();
                            if (_sectionIndex < module.sections.length - 1) {
                              await _showSection(_sectionIndex + 1);
                            } else {
                              setState(() => _showActivity = true);
                            }
                            _speakCurrentStep();
                          },
                          icon: const Icon(Icons.arrow_forward_rounded),
                          label: Text(
                            _sectionIndex < module.sections.length - 1
                                ? 'Bagian berikutnya'
                                : 'Lanjut ke aktivitas',
                          ),
                        ),
                    ],
                  ),
                ] else
                  for (var index = 0; index < module.sections.length; index++)
                    _LearningSectionView(
                      key: _sectionKeys[index],
                      number: index + 1,
                      section: module.sections[index],
                    ),
                if (!stepByStep || _showActivity) ...[
                  if (stepByStep) ...[
                    const SizedBox(height: 12),
                    Text(
                      'Aktivitas pilihan',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ] else ...[
                    const SizedBox(height: 12),
                    Text(
                      'Aktivitas pilihan',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ],
                  const SizedBox(height: 6),
                  Text(
                    activity.title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(activity.instruction),
                  const SizedBox(height: 10),
                  for (var index = 0; index < activity.options.length; index++)
                    _ActivityOption(
                      key: ValueKey('activity-option-$index'),
                      text: activity.options[index],
                      selected: _activityChoice == index,
                      onPressed: () => _chooseActivity(index),
                    ),
                  if (_activityChoice != null) ...[
                    const SizedBox(height: 8),
                    _ActivityFeedback(
                      isCorrect: _activityChoice == activity.correctIndex,
                      message: _activityChoice == activity.correctIndex
                          ? activity.feedback
                          : 'Jawaban yang tepat adalah pilihan ${activity.correctIndex + 1}, ${activity.options[activity.correctIndex]}. ${activity.feedback}',
                    ),
                  ],
                ],
                const SizedBox(height: 16),
                _AvailabilityNote(
                  icon: Icons.sign_language_outlined,
                  message: 'Video bahasa isyarat khusus belum tersedia. Materi teks tetap dapat dibaca dan aktivitas dapat dijawab dengan sentuhan atau alat input yang kompatibel.',
                ),
                const SizedBox(height: 22),
                if (!requireLessonCompletion || _lessonReadComplete)
                  SizedBox(
                    height: 54,
                    child: FilledButton.icon(
                      key: const ValueKey('module-quiz-start'),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => QuizPage(
                            module: module,
                            progress: widget.progress,
                            voiceGuide: _voiceGuide,
                          ),
                        ),
                      ),
                      icon: const Icon(Icons.quiz_outlined),
                      label: const Text('Lanjut ke Evaluasi · 5 soal'),
                    ),
                  )
                else
                  const _AvailabilityNote(
                    icon: Icons.lock_outline_rounded,
                    message: 'Selesaikan bacaan dan aktivitas materi ini dulu untuk membuka kuis.',
                  ),
                if (_lessonReadComplete) ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 54,
                    child: FilledButton.icon(
                      onPressed: () => _resolveLessonChoice(_VoiceIntent.next),
                      icon: const Icon(Icons.arrow_forward_rounded),
                      label: const Text('Lanjut ke materi berikutnya'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 50,
                    child: OutlinedButton.icon(
                      onPressed: () =>
                          _resolveLessonChoice(_VoiceIntent.enough),
                      icon: const Icon(Icons.pause_circle_outline_rounded),
                      label: const Text('Cukup dulu'),
                    ),
                  ),
                ],
                Semantics(
                  liveRegion: true,
                  child: Text(
                    _activityVoiceHint ??
                        (_isListeningForActivity
                            ? 'Nara sedang mendengarkan jawaban.'
                            : 'Mikrofon mati. Pilih Jawab dengan suara untuk mengaktifkannya.'),
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  key: const ValueKey('activity-voice-answer'),
                  onPressed: _activityChoice != null
                      ? null
                      : _isListeningForActivity
                      ? _cancelActivityListening
                      : _listenForActivityAnswer,
                  icon: Icon(
                    _isListeningForActivity
                        ? Icons.stop_circle_outlined
                        : Icons.mic_rounded,
                  ),
                  label: Text(
                    _isListeningForActivity
                        ? 'Berhenti mendengarkan'
                        : 'Jawab dengan suara',
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 50,
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back_rounded),
                    label: const Text('Kembali ke Daftar Modul'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

enum _VoiceIntent { next, quiz, enough }

class _LearningSectionView extends StatelessWidget {
  const _LearningSectionView({
    super.key,
    required this.number,
    required this.section,
  });

  final int number;
  final LearningSection section;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F4E6),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFD5E1CB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              '$number. ${section.heading}',
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(color: const Color(0xFF173B38), fontSize: 18),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            section.body,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: const Color(0xFF344D45),
              fontSize: 17,
              height: 1.55,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: const Color(0xFFE2EDD8),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Text(
              'Contoh: ${section.example}',
              style: const TextStyle(
                color: Color(0xFF344D45),
                fontSize: 15,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _ActivityOption extends StatelessWidget {
  const _ActivityOption({
    super.key,
    required this.text,
    required this.selected,
    required this.onPressed,
  });

  final String text;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Semantics(
      button: true,
      selected: selected,
      label: text,
      onTap: onPressed,
      child: ExcludeSemantics(
        child: Material(
          color: selected ? const Color(0xFFE3F2EA) : const Color(0xFFFFFBF4),
          borderRadius: BorderRadius.circular(13),
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(13),
            child: Container(
              constraints: const BoxConstraints(minHeight: 56),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(13),
                border: Border.all(
                  color: selected
                      ? const Color(0xFF145B50)
                      : const Color(0xFFB8C7C1),
                  width: selected ? 2 : 1,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    selected
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked,
                    color: const Color(0xFF145B50),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Text(text)),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _ActivityFeedback extends StatelessWidget {
  const _ActivityFeedback({required this.isCorrect, required this.message});

  final bool isCorrect;
  final String message;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isCorrect ? const Color(0xFFE3F2EA) : const Color(0xFFFFF1C9),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.lightbulb_outline, color: Color(0xFF174638)),
          const SizedBox(width: 8),
          Expanded(child: Text(message)),
        ],
      ),
    ),
  );
}

class _AvailabilityNote extends StatelessWidget {
  const _AvailabilityNote({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF1C9),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: const Color(0xFF795400), size: 21),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            message,
            style: const TextStyle(color: Color(0xFF503B08), fontSize: 13),
          ),
        ),
      ],
    ),
  );
}
