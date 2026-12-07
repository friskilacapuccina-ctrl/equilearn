import 'dart:async';

import 'package:flutter/material.dart';

import 'assessment_page.dart';
import 'learning_progress.dart';
import 'modules_page.dart';
import 'video_content.dart';
import 'video_pages.dart';
import 'learning_preferences.dart';
import 'voice_guide.dart';
import 'learning_content.dart';

class LearningHubPage extends StatefulWidget {
  const LearningHubPage({
    required this.progress,
    this.preferences,
    this.voiceGuide,
    super.key,
  });

  final LearningProgressController progress;
  final LearningPreferencesController? preferences;
  final VoiceGuide? voiceGuide;

  @override
  State<LearningHubPage> createState() => _LearningHubPageState();
}

class _LearningHubPageState extends State<LearningHubPage> {
  bool _announcedChoices = false;
  bool _listeningForChoice = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _announceChoices());
  }

  @override
  void dispose() {
    unawaited(widget.voiceGuide?.cancelListening());
    unawaited(widget.voiceGuide?.stopSpeaking());
    super.dispose();
  }

  bool get _isCurrentRoute => ModalRoute.of(context)?.isCurrent ?? true;

  void _openModules() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ModulesPage(
          progress: widget.progress,
          preferences: widget.preferences,
          voiceGuide: widget.voiceGuide,
        ),
      ),
    );
  }

  void _openVideos() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => VideoCatalogPage(
          progress: widget.progress,
          voiceGuide: widget.voiceGuide,
        ),
      ),
    );
  }

  void _openAssessment(AssessmentKind kind) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AssessmentPage(
          kind: kind,
          progress: widget.progress,
          voiceGuide: widget.voiceGuide,
          preferences: widget.preferences,
        ),
      ),
    );
  }

  /// Reads the activity menu aloud and, when the microphone can open without
  /// a permission prompt, listens for the activity the learner wants (same
  /// flow as the materials page).
  Future<void> _announceChoices() async {
    final guide = widget.voiceGuide;
    if (guide == null || _listeningForChoice || !mounted || !_isCurrentRoute) {
      return;
    }
    if (!_announcedChoices) {
      _announcedChoices = true;
      await guide.speak(
        'Kita pilih kegiatan belajar. Ada 4 kegiatan. Dengarkan pilihannya.',
      );
      if (!mounted || !_isCurrentRoute) return;
      await guide.speak(
        'Pilihan 1, Materi Pembelajaran. Pilihan 2, Video Pembelajaran.',
      );
      if (!mounted || !_isCurrentRoute) return;
      await guide.speak(
        'Pilihan 3, Pretest. Pilihan 4, Posttest. Jawab dengan nomor atau judul kegiatan.',
      );
    } else {
      await guide.speak(
        'Dengarkan pilihan kegiatan. Jawab dengan nomor atau judul kegiatan.',
      );
    }
    if (!mounted || !_isCurrentRoute) return;
    if (!await guide.canStartListeningAutomatically()) {
      if (!mounted || !_isCurrentRoute) return;
      await guide.speak('Ketuk area layar untuk memilih dengan suara.');
      return;
    }
    if (!mounted || !_isCurrentRoute) return;
    await _listenForChoice();
  }

  Future<void> _listenForChoice() async {
    final guide = widget.voiceGuide;
    if (guide == null || _listeningForChoice || !mounted) return;
    _listeningForChoice = true;
    try {
      final ready = await guide.prepareListening(
        preferServerTranscription: true,
      );
      if (!mounted || !_isCurrentRoute) return;
      if (ready != VoiceStatus.idle) {
        await guide.speak(guide.messageFor(ready));
        return;
      }
      // Haptic/click cue: Nara has stopped talking, the microphone is open.
      await guide.signalListeningReady();
      // Jeda stabilisasi sebelum recognizer menyala agar kata pertama
      // pengguna tidak tertelan sisa ucapan atau bunyi kue.
      await settleBeforeListening();
      final result = await guide.listenOnce(
        timeout: const Duration(seconds: 30),
        preferServerTranscription: true,
      );
      if (!mounted || !_isCurrentRoute) return;
      if (result.status != VoiceStatus.recognized) {
        await guide.speak(
          result.status == VoiceStatus.noSpeech
              ? 'Nara belum mendengar pilihanmu. Kamu masih bisa memilih dari daftar, atau ketuk area layar untuk mencoba lagi.'
              : guide.messageFor(result.status),
        );
        return;
      }
      final selected = _matchChoice(result.transcript ?? '');
      if (selected == null) {
        await guide.speak(
          'Nara belum mengenali pilihanmu. Sebut materi, video, pretest, atau posttest, atau ketuk area layar untuk mencoba lagi.',
        );
        return;
      }
      const titles = [
        'Materi Pembelajaran',
        'Video Pembelajaran',
        'Pretest',
        'Posttest',
      ];
      await guide.speak('Baik, kita buka ${titles[selected]}.');
      if (!mounted || !_isCurrentRoute) return;
      switch (selected) {
        case 0:
          _openModules();
        case 1:
          _openVideos();
        case 2:
          _openAssessment(AssessmentKind.pretest);
        case 3:
          _openAssessment(AssessmentKind.posttest);
      }
    } finally {
      _listeningForChoice = false;
    }
  }

  int? _matchChoice(String raw) {
    final words = raw
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9 ]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (words.isEmpty) return null;
    const numberWords = ['satu', 'dua', 'tiga', 'empat'];
    const ordinalWords = ['pertama', 'kedua', 'ketiga', 'keempat'];
    const titles = [
      'materi pembelajaran',
      'video pembelajaran',
      'pretest',
      'posttest',
    ];
    const distinctive = ['materi', 'video', 'pretest', 'posttest'];
    final tokens = words.split(' ');
    for (var i = 0; i < titles.length; i++) {
      if (words.contains(titles[i]) ||
          words.contains('pilihan ${i + 1}') ||
          words.contains('nomor ${i + 1}') ||
          tokens.contains(numberWords[i]) ||
          tokens.contains(ordinalWords[i])) {
        return i;
      }
    }
    for (var i = 0; i < distinctive.length; i++) {
      if (tokens.contains(distinctive[i])) return i;
    }
    return null;
  }

  /// Tap on empty screen space: repeats the spoken activity prompt and opens
  /// the microphone. Cards and buttons win the gesture arena first, so their
  /// taps never land here.
  Future<void> _handleScreenTap() async {
    if (widget.voiceGuide == null || _listeningForChoice) return;
    await _announceChoices();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: IconButton(
        tooltip: 'Kembali ke dashboard',
        onPressed: () => Navigator.of(context).pop(),
        icon: const Icon(Icons.arrow_back_rounded),
      ),
      title: const Text('Belajar'),
    ),
    body: SafeArea(
      // Tapping empty screen space activates Nara's choice microphone.
      // Cards and buttons are hit first and win the gesture arena, so their
      // taps never start a listening turn by accident.
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _handleScreenTap,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1040),
            child: ListenableBuilder(
              listenable: widget.progress,
              builder: (context, _) => ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 30),
                children: [
                  Text(
                    'Pilih kegiatan belajar',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Belajar selangkah demi selangkah. Kamu boleh berhenti atau meminta bantuan kapan saja.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 18),
                  _HubCard(
                    title: 'Materi Pembelajaran',
                    description:
                        '${learningModules.length} modul dengan bacaan, aktivitas pilihan, dan latihan.',
                    status:
                        '${widget.progress.completedCount} dari ${learningModules.length} modul selesai · tersimpan di perangkat',
                    icon: Icons.menu_book_rounded,
                    color: const Color(0xFFE3F2EA),
                    actionLabel: 'Buka Modul',
                    onPressed: _openModules,
                  ),
                  _HubCard(
                    title: 'Video Pembelajaran',
                    description: 'Tonton video lalu baca ringkasan teks dari topik modul EquiLearn.',
                    status: '${learningVideos.length} video tersedia',
                    icon: Icons.play_circle_outline_rounded,
                    color: const Color(0xFFFFE7DE),
                    actionLabel: 'Lihat Video',
                    onPressed: _openVideos,
                  ),
                  _HubCard(
                    title: 'Pretest',
                    description:
                        '15 soal untuk melihat materi yang ingin dipelajari.',
                    status: _assessmentStatus(
                      widget.progress.assessmentResult(AssessmentKind.pretest),
                    ),
                    icon: Icons.flag_outlined,
                    color: const Color(0xFFFFF1C9),
                    actionLabel: 'Mulai Pretest',
                    onPressed: () => _openAssessment(AssessmentKind.pretest),
                  ),
                  _HubCard(
                    title: 'Posttest',
                    description:
                        '15 soal berbeda untuk meninjau materi EquiLearn.',
                    status: _assessmentStatus(
                      widget.progress.assessmentResult(AssessmentKind.posttest),
                    ),
                    icon: Icons.emoji_events_outlined,
                    color: const Color(0xFFE5EFE5),
                    actionLabel: 'Mulai Posttest',
                    onPressed: () => _openAssessment(AssessmentKind.posttest),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Hasil dan progres tersimpan di perangkat ini. Hasil latihan bukan diagnosis.',
                    style: TextStyle(color: Color(0xFF536460), fontSize: 13),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

String _assessmentStatus(AssessmentResult? result) {
  if (result == null) return 'Belum dikerjakan';
  return 'Skor sesi ini ${result.score} dari ${result.total}';
}

class _HubCard extends StatelessWidget {
  const _HubCard({
    required this.title,
    required this.description,
    required this.status,
    required this.icon,
    required this.color,
    required this.actionLabel,
    required this.onPressed,
  });

  final String title;
  final String description;
  final String status;
  final IconData icon;
  final Color color;
  final String actionLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Semantics(
      button: true,
      label: '$title. $description Status: $status.',
      onTap: onPressed,
      onTapHint: actionLabel,
      child: ExcludeSemantics(
        child: Material(
          color: const Color(0xFFFFFBF4),
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(18),
            child: Padding(
              padding: const EdgeInsets.all(15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(icon, color: const Color(0xFF145B50)),
                      ),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 4),
                            Text(description),
                            const SizedBox(height: 6),
                            Text(
                              status,
                              style: const TextStyle(
                                color: Color(0xFF536460),
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton.tonalIcon(
                      onPressed: onPressed,
                      icon: const Icon(Icons.arrow_forward_rounded),
                      label: Text(actionLabel),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
