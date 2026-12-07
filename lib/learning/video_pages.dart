import 'dart:async';

import 'package:flutter/material.dart';

import 'learning_content.dart';
import 'learning_progress.dart';
import 'video_content.dart';
import 'video_embed.dart';
import 'voice_guide.dart';

class VideoCatalogPage extends StatefulWidget {
  const VideoCatalogPage({required this.progress, this.voiceGuide, super.key});

  final LearningProgressController progress;
  final VoiceGuide? voiceGuide;

  @override
  State<VideoCatalogPage> createState() => _VideoCatalogPageState();
}

class _VideoCatalogPageState extends State<VideoCatalogPage> {
  String _query = '';
  String? _moduleFilter;
  // Daftar video dibacakan hanya sekali per kunjungan halaman. Setiap
  // ketukan berikutnya hanya mengulang prompt pendek, sehingga pengumuman
  // tidak pernah berputar lagi saat widget di-build ulang.
  bool _hasAnnounced = false;
  bool _isAnnouncing = false;
  bool _listeningForChoice = false;
  final FocusNode _searchFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _announceChoices());
  }

  @override
  void dispose() {
    unawaited(widget.voiceGuide?.cancelListening());
    unawaited(widget.voiceGuide?.stopSpeaking());
    _searchFocus.dispose();
    super.dispose();
  }

  bool get _isCurrentRoute => ModalRoute.of(context)?.isCurrent ?? true;

  /// Reads the catalogue aloud exactly once when the page opens and, when the
  /// microphone can open without a permission prompt, listens for the video
  /// the learner wants (same flow as the materials page). The flag plus the
  /// re-entry guard make an announcement impossible to trigger twice: a
  /// rebuild, a tap, or a listening turn that ends without an answer all fall
  /// back to the short prompt instead of reading the whole list again.
  Future<void> _announceChoices() async {
    final guide = widget.voiceGuide;
    if (guide == null ||
        _isAnnouncing ||
        _listeningForChoice ||
        !mounted ||
        !_isCurrentRoute) {
      return;
    }
    _isAnnouncing = true;
    try {
      if (!_hasAnnounced) {
        _hasAnnounced = true;
        await guide.speak(
          'Kita pilih video. Ada ${learningVideos.length} video. Dengarkan pilihannya.',
        );
        for (var start = 0; start < learningVideos.length; start += 2) {
          final end = start + 2 < learningVideos.length
              ? start + 2
              : learningVideos.length;
          final choices = [
            for (var index = start; index < end; index++)
              'Pilihan ${index + 1}, ${learningVideos[index].title}',
          ].join('. ');
          final isLast = end == learningVideos.length;
          await guide.speak(
            '$choices.${isLast ? ' Jawab dengan nomor atau judul video.' : ''}',
          );
          if (!mounted || !_isCurrentRoute) return;
        }
      } else {
        await guide.speak(
          'Dengarkan pilihan video. Jawab dengan nomor atau judul video.',
        );
      }
      if (!mounted || !_isCurrentRoute) return;
      if (!await guide.canStartListeningAutomatically()) {
        if (!mounted || !_isCurrentRoute) return;
        await guide.speak('Ketuk area layar untuk memilih video dengan suara.');
        return;
      }
      if (!mounted || !_isCurrentRoute) return;
      await _listenForChoice();
    } finally {
      _isAnnouncing = false;
    }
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
      // Jeda stabilisasi: beri waktu kue mikrofon benar-benar selesai sebelum
      // recognizer menyala agar kata pertama tidak terpotong.
      await settleBeforeListening();
      final result = await guide.listenOnce(
        timeout: const Duration(seconds: 30),
        preferServerTranscription: true,
      );
      if (!mounted || !_isCurrentRoute) return;
      if (result.status != VoiceStatus.recognized) {
        // Mikrofon selesai tanpa jawaban: cukup umpan balik singkat. Tidak ada
        // pengumuman ulang, tidak ada listen otomatis kedua.
        await guide.speak(
          result.status == VoiceStatus.noSpeech
              ? 'Nara belum mendengar pilihanmu. Kamu masih bisa memilih video dari daftar, atau ketuk area layar untuk mencoba lagi.'
              : guide.messageFor(result.status),
        );
        return;
      }
      final selected = _matchVideoChoice(result.transcript ?? '');
      if (selected == null) {
        await guide.speak(
          'Nara belum mengenali pilihanmu. Sebut nomor atau judul video, atau ketuk area layar untuk mencoba lagi.',
        );
        return;
      }
      await guide.speak('Baik, kita buka ${selected.title}.');
      if (!mounted || !_isCurrentRoute) return;
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => VideoDemoPage(
            video: selected,
            progress: widget.progress,
            voiceGuide: widget.voiceGuide,
          ),
        ),
      );
    } finally {
      _listeningForChoice = false;
    }
  }

  LearningVideo? _matchVideoChoice(String raw) {
    final words = raw
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9 ]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (words.isEmpty) return null;
    const numberWords = ['satu', 'dua', 'tiga', 'empat', 'lima', 'enam'];
    const ordinalWords = [
      'pertama',
      'kedua',
      'ketiga',
      'keempat',
      'kelima',
      'keenam',
    ];
    final tokens = words.split(' ');
    for (var i = 0; i < learningVideos.length; i++) {
      final video = learningVideos[i];
      if (words.contains(video.title.toLowerCase()) ||
          words.contains('pilihan ${i + 1}') ||
          words.contains('nomor ${i + 1}') ||
          (i < numberWords.length && tokens.contains(numberWords[i])) ||
          (i < ordinalWords.length && tokens.contains(ordinalWords[i]))) {
        return video;
      }
    }
    for (final video in learningVideos) {
      final distinctiveWords = video.title
          .toLowerCase()
          .split(RegExp(r'\s+'))
          .where((word) => word.length > 3);
      if (distinctiveWords.any(words.contains)) return video;
    }
    return null;
  }

  /// Tap on empty screen space: opens the microphone from inside this gesture,
  /// so a browser may ask for microphone permission right here instead of the
  /// page repeating its announcement forever without ever listening. Only the
  /// short prompt is repeated — the full list is read once per visit. The
  /// search field and video cards win the gesture arena first, so their taps
  /// never land here.
  Future<void> _handleScreenTap() async {
    final guide = widget.voiceGuide;
    if (guide == null || _listeningForChoice || _isAnnouncing) return;
    // Typing in the search box must never be hijacked by the microphone.
    if (_searchFocus.hasFocus) return;
    if (!_hasAnnounced) {
      await _announceChoices();
      return;
    }
    await guide.speak(
      'Dengarkan pilihan video. Jawab dengan nomor atau judul video.',
    );
    if (!mounted || !_isCurrentRoute) return;
    await _listenForChoice();
  }

  @override
  Widget build(BuildContext context) {
    final visibleVideos = learningVideos.where((video) {
      final moduleMatches =
          _moduleFilter == null || video.moduleId == _moduleFilter;
      final query = _query.trim().toLowerCase();
      final textMatches =
          query.isEmpty ||
          '${video.title} ${video.description} ${video.textAlternative}'
              .toLowerCase()
              .contains(query);
      return moduleMatches && textMatches;
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Video Pembelajaran')),
      body: SafeArea(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _handleScreenTap,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1040),
              child: ListenableBuilder(
                listenable: widget.progress,
                builder: (context, _) => ListView(
                  padding: const EdgeInsets.fromLTRB(18, 10, 18, 30),
                  children: [
                    Text(
                      'Pilih video belajar',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      key: const ValueKey('video-search'),
                      focusNode: _searchFocus,
                      onChanged: (value) => setState(() => _query = value),
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        labelText: 'Cari topik',
                        prefixIcon: const Icon(Icons.search_rounded),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Semantics(
                      label: 'Filter kategori video berdasarkan modul',
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          FilterChip(
                            label: const Text('Semua'),
                            selected: _moduleFilter == null,
                            onSelected: (_) =>
                                setState(() => _moduleFilter = null),
                          ),
                          for (final module in learningModules)
                            FilterChip(
                              label: Text(
                                'Modul ${learningModules.indexOf(module) + 1}',
                              ),
                              selected: _moduleFilter == module.id,
                              onSelected: (_) => setState(
                                () => _moduleFilter = _moduleFilter == module.id
                                    ? null
                                    : module.id,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (visibleVideos.isEmpty)
                      const _EmptyVideoResults()
                    else
                      for (final video in visibleVideos)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _VideoCard(
                            video: video,
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => VideoDemoPage(
                                  video: video,
                                  progress: widget.progress,
                                  voiceGuide: widget.voiceGuide,
                                ),
                              ),
                            ),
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
}

class _VideoCard extends StatelessWidget {
  const _VideoCard({required this.video, required this.onPressed});

  final LearningVideo video;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final moduleIndex = learningModules.indexWhere(
      (module) => module.id == video.moduleId,
    );
    final moduleName = learningModules
        .firstWhere((module) => module.id == video.moduleId)
        .title;
    return Semantics(
      button: true,
      label:
          '${video.title}. Materi ${moduleIndex + 1}, $moduleName. ${video.description}',
      onTap: onPressed,
      onTapHint: 'Buka video dan ringkasannya',
      child: ExcludeSemantics(
        child: Material(
          color: const Color(0xFFFFFBF4),
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(18),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        image: true,
                        label: 'Gambar untuk video ${video.title}',
                        child: Container(
                          width: 76,
                          height: 76,
                          decoration: BoxDecoration(
                            color: video.color,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            video.icon,
                            size: 36,
                            color: const Color(0xFF145B50),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'MODUL ${moduleIndex + 1}',
                              style: const TextStyle(
                                color: Color(0xFF536460),
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              video.title,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton.icon(
                      onPressed: onPressed,
                      icon: const Icon(Icons.subject_rounded),
                      label: const Text('Putar video'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class VideoDemoPage extends StatefulWidget {
  const VideoDemoPage({
    required this.video,
    required this.progress,
    this.voiceGuide,
    super.key,
  });

  final LearningVideo video;
  final LearningProgressController progress;
  final VoiceGuide? voiceGuide;

  @override
  State<VideoDemoPage> createState() => _VideoDemoPageState();
}

class _VideoDemoPageState extends State<VideoDemoPage> {
  late final VoiceGuide _voiceGuide;
  late final bool _ownsVoiceGuide;
  bool _isListeningForVoice = false;
  int _voiceTurn = 0;
  String? _voiceHint;

  @override
  void initState() {
    super.initState();
    _ownsVoiceGuide = widget.voiceGuide == null;
    _voiceGuide = widget.voiceGuide ?? VoiceGuide();
    WidgetsBinding.instance.addPostFrameCallback((_) => _introduce());
  }

  bool get _isCurrentRoute => ModalRoute.of(context)?.isCurrent ?? true;

  Future<void> _introduce() async {
    await _readSummary();
    await _maybeAutoListenForCommands();
  }

  Future<void> _readSummary() async {
    try {
      await _voiceGuide.speak(
        'Yuk, kita simak ringkasan ${widget.video.title}. ${widget.video.description}. ${widget.video.textAlternative}',
      );
    } catch (_) {}
  }

  /// After the summary Nara opens the microphone for commands (ulangi,
  /// selesai, kembali), but only when that cannot trigger a permission
  /// prompt; otherwise Nara invites the tap that may ask for permission.
  Future<void> _maybeAutoListenForCommands() async {
    if (!mounted || !_isCurrentRoute || _isListeningForVoice) return;
    if (!await _voiceGuide.canStartListeningAutomatically()) {
      if (!mounted || !_isCurrentRoute) return;
      setState(
        () => _voiceHint = 'Ketuk area layar untuk memberi perintah suara.',
      );
      await _voiceGuide.speak('Ketuk area layar untuk memberi perintah suara.');
      return;
    }
    if (!mounted || !_isCurrentRoute) return;
    await _listenForCommands();
  }

  /// Tap on empty screen space: starts (or repeats) the command microphone.
  /// The player, buttons, and playback controls win the gesture arena first,
  /// so their taps never land here.
  Future<void> _handleScreenTap() async {
    if (_isListeningForVoice) return;
    await _listenForCommands();
  }

  Future<void> _listenForCommands() async {
    if (_isListeningForVoice || !mounted) return;
    final listeningTurn = ++_voiceTurn;
    setState(() {
      _isListeningForVoice = true;
      _voiceHint = 'Nara sedang menyiapkan mikrofon.';
    });
    try {
      // Started from a tap on empty screen space, so permission is requested
      // inside that user gesture.
      final permission = await _voiceGuide.prepareListening(
        preferServerTranscription: true,
      );
      if (!mounted || listeningTurn != _voiceTurn) return;
      if (permission != VoiceStatus.idle) {
        final message = _voiceGuide.messageFor(permission);
        if (mounted) setState(() => _voiceHint = message);
        await _voiceGuide.speak(message);
        return;
      }
      await _voiceGuide.speak(
        'Nara mendengarkan. Katakan ulangi, selesai, atau kembali.',
      );
      if (!mounted || listeningTurn != _voiceTurn) return;
      // Haptic/click cue: Nara has stopped talking, the microphone is open.
      await _voiceGuide.signalListeningReady();
      // Jeda stabilisasi agar kata pertama perintah tidak tertelan sisa
      // ucapan atau bunyi kue mikrofon.
      await settleBeforeListening();
      final result = await _voiceGuide.listenOnce(
        timeout: const Duration(seconds: 15),
        preferServerTranscription: true,
      );
      if (!mounted || listeningTurn != _voiceTurn) return;
      if (result.status == VoiceStatus.cancelled) {
        setState(
          () => _voiceHint = _voiceGuide.messageFor(VoiceStatus.cancelled),
        );
        return;
      }
      if (result.status != VoiceStatus.recognized) {
        final message = _voiceGuide.messageFor(result.status);
        setState(() => _voiceHint = message);
        await _voiceGuide.speak(message);
        return;
      }
      final words = (result.transcript ?? '').toLowerCase();
      if (RegExp(r'\b(ulangi|ulang|ulang lagi|sekali lagi|bacakan lagi)\b')
          .hasMatch(words)) {
        setState(() => _voiceHint = 'Ringkasan dibacakan ulang.');
        await _introduce();
        return;
      }
      if (RegExp(r'\b(selesai|tandai selesai|sudah selesai|sudah)\b')
          .hasMatch(words)) {
        if (!widget.progress.hasReadDemoSummary(widget.video.id)) {
          widget.progress.markDemoSummaryRead(widget.video.id);
        }
        setState(() => _voiceHint = 'Ringkasan selesai dipelajari.');
        await _voiceGuide.speak('Ringkasan selesai dipelajari.');
        return;
      }
      if (RegExp(r'\b(kembali|balik|kembali ke daftar|tutup)\b')
          .hasMatch(words)) {
        await _voiceGuide.speak('Baik, kita kembali ke daftar video.');
        if (mounted && _isCurrentRoute) Navigator.of(context).pop();
        return;
      }
      setState(
        () =>
            _voiceHint = 'Katakan ulangi, selesai, atau kembali untuk lanjut.',
      );
      await _voiceGuide.speak(
        'Nara belum mengenali perintah itu. Katakan ulangi untuk mengulang, selesai untuk menandai, atau kembali untuk ke daftar video.',
      );
    } finally {
      if (mounted && listeningTurn == _voiceTurn) {
        setState(() => _isListeningForVoice = false);
      }
    }
  }

  @override
  void dispose() {
    unawaited(_voiceGuide.cancelListening());
    unawaited(_voiceGuide.stopSpeaking());
    if (_ownsVoiceGuide) unawaited(_voiceGuide.disposeVoiceGuide());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final video = widget.video;
    final progress = widget.progress;
    final module = learningModules.firstWhere(
      (item) => item.id == video.moduleId,
    );

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Kembali ke daftar video',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: Text(
          video.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        // Tapping empty screen space activates Nara's command microphone.
        // The player, buttons, and playback controls are hit first and win
        // the gesture arena, so their taps never start a listening turn.
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _handleScreenTap,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1040),
              child: ListenableBuilder(
                listenable: progress,
                builder: (context, _) => ListView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                  children: [
                    _DemoPlayerPanel(video: video),
                    const SizedBox(height: 18),
                    Text('Materi · ${module.title}'),
                    if (video.channel != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Sumber: ${video.channel}',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                    const SizedBox(height: 8),
                    Text(
                      video.description,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Ringkasan teks',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE5EFE5),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        video.textAlternative,
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    ),
                    const SizedBox(height: 8),
                    VoicePlaybackControls(
                      voiceGuide: _voiceGuide,
                      repeatLabel: 'Ulangi ringkasan',
                    ),
                    const SizedBox(height: 8),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        _voiceHint ?? 'Ketuk area layar untuk perintah suara.',
                        style: const TextStyle(
                          color: Color(0xFF344D48),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        progress.hasReadDemoSummary(video.id)
                            ? 'Ringkasan selesai dipelajari.'
                            : 'Tonton video atau dengarkan ringkasan.',
                        style: const TextStyle(
                          color: Color(0xFF344D48),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 52,
                      child: FilledButton.icon(
                        key: const ValueKey('mark-demo-summary-read'),
                        onPressed: progress.hasReadDemoSummary(video.id)
                            ? null
                            : () {
                                progress.markDemoSummaryRead(video.id);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Ringkasan selesai dipelajari.',
                                    ),
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                              },
                        icon: const Icon(Icons.menu_book_rounded),
                        label: Text(
                          progress.hasReadDemoSummary(video.id)
                              ? 'Selesai dipelajari'
                              : 'Tandai selesai',
                        ),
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
}

class _DemoPlayerPanel extends StatelessWidget {
  const _DemoPlayerPanel({required this.video});

  final LearningVideo video;

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: 'Pemutar video ${video.title}',
    child: video.youtubeId == null
        ? AspectRatio(
            aspectRatio: 16 / 9,
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFFE6EFE4),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Center(
                child: Icon(
                  video.icon,
                  size: 48,
                  color: const Color(0xFF145B50),
                ),
              ),
            ),
          )
        : buildYoutubePlayer(video.youtubeId!),
  );
}

class _EmptyVideoResults extends StatelessWidget {
  const _EmptyVideoResults();

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Column(
        children: [
          const Icon(
            Icons.search_off_rounded,
            size: 42,
            color: Color(0xFF536460),
          ),
          const SizedBox(height: 10),
          Text(
            'Video tidak ditemukan.',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          const Text('Coba kata kunci atau kategori lain.'),
        ],
      ),
    ),
  );
}
