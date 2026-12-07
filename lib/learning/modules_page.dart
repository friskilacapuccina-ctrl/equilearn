import 'package:flutter/material.dart';

import 'learning_content.dart';
import 'learning_progress.dart';
import 'module_detail_page.dart';
import 'learning_preferences.dart';
import 'voice_guide.dart';

String learningCategoryForModule(LearningModule module) => switch (module.id) {
  'digital-world' ||
  'read-write-count' ||
  'communication' => 'Bahasa, teknologi, dan komunikasi',
  'daily-independence' || 'safety' => 'Kemandirian dan keselamatan',
  _ => 'Alam dan lingkungan',
};

class ModulesPage extends StatelessWidget {
  const ModulesPage({
    required this.progress,
    this.preferences,
    this.voiceGuide,
    this.initialModuleId,
    super.key,
  });

  final LearningProgressController progress;
  final LearningPreferencesController? preferences;
  final VoiceGuide? voiceGuide;
  final String? initialModuleId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Kembali ke dashboard',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: const Text('Materi Pembelajaran'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: ListenableBuilder(
              listenable: progress,
              builder: (context, _) => ListView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 36),
                children: [
                  if (initialModuleId != null)
                    _AutoOpenSelectedModule(
                      moduleId: initialModuleId!,
                      progress: progress,
                      preferences: preferences,
                      voiceGuide: voiceGuide,
                    ),
                  if (initialModuleId == null && voiceGuide != null)
                    _AnnounceAvailableModules(
                      voiceGuide: voiceGuide!,
                      onModuleChosen: (module) {
                        progress.startModule(module.id);
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ModuleDetailPage(
                              module: module,
                              progress: progress,
                              preferences: preferences,
                              voiceGuide: voiceGuide,
                            ),
                          ),
                        );
                      },
                    ),
                  Text(
                    'Pilih materi belajar',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: const Color(0xFFB74E32),
                      fontSize: MediaQuery.sizeOf(context).width < 600
                          ? 25
                          : 30,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Pilih satu topik untuk mulai.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Color(0xFF4F5549), fontSize: 16),
                  ),
                  const SizedBox(height: 10),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      '${progress.completedCount} dari ${learningModules.length} materi selesai.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xFF344D35),
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final textScale = MediaQuery.textScalerOf(context)
                          .scale(1);
                      final columns = constraints.maxWidth < 560
                          ? 1
                          : constraints.maxWidth < 900
                          ? 2
                          : 3;
                      return GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: learningModules.length,
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: columns,
                          crossAxisSpacing: 16,
                          mainAxisSpacing: 16,
                          mainAxisExtent: columns == 1
                              ? (textScale > 1.1 ? 270 : 232)
                              : null,
                          childAspectRatio: columns == 1 ? 2.2 : 1.36,
                        ),
                        itemBuilder: (context, index) {
                          final module = learningModules[index];
                          return _StoryChoice(
                            number: index + 1,
                            module: module,
                            progress: progress.forModule(module.id),
                            onPressed: () {
                              progress.startModule(module.id);
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => ModuleDetailPage(
                                    module: module,
                                    progress: progress,
                                    preferences: preferences,
                                    voiceGuide: voiceGuide,
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      );
                    },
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

class _StoryChoice extends StatelessWidget {
  const _StoryChoice({
    required this.number,
    required this.module,
    required this.progress,
    required this.onPressed,
  });

  final int number;
  final LearningModule module;
  final ModuleProgress progress;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final status = switch (progress.status) {
      ModuleStatus.notStarted => 'Belum mulai',
      ModuleStatus.inProgress => 'Sedang dipelajari',
      ModuleStatus.completed => 'Selesai',
    };
    final statusColor = switch (progress.status) {
      ModuleStatus.notStarted => const Color(0xFFE7EFE5),
      ModuleStatus.inProgress => const Color(0xFFFFF1C9),
      ModuleStatus.completed => const Color(0xFFD8EAD8),
    };
    final label = 'Materi $number. ${module.title}. ${module.summary} $status.';
    return Semantics(
      key: ValueKey('module-card-${module.id}'),
      button: true,
      label: label,
      onTap: onPressed,
      child: ExcludeSemantics(
        child: Card(
          color: const Color(0xFFFFFBF4),
          elevation: 2,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: Color(0xFFD9E4D7)),
          ),
          child: InkWell(
            onTap: onPressed,
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: module.color,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          module.icon,
                          size: 27,
                          color: const Color(0xFF145B50),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'MATERI ${number.toString().padLeft(2, '0')}',
                          style: const TextStyle(
                            color: Color(0xFF526A54),
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            letterSpacing: .5,
                          ),
                        ),
                      ),
                      if (progress.status == ModuleStatus.completed)
                        const Icon(
                          Icons.check_circle_rounded,
                          color: Color(0xFF236B42),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    module.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF173B38),
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Expanded(
                    child: Text(
                      module.summary,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF536460),
                        fontSize: 14,
                        height: 1.35,
                      ),
                    ),
                  ),
                  // Badge status mengecil dulu saat layar sempit atau teks
                  // besar, sehingga baris tidak pernah meluber. Tombol CTA
                  // tetap utuh di sebelah kanan.
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: statusColor,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            status,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFF245D3F),
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(width: 8),
                          const Text(
                            'Buka materi',
                            style: TextStyle(
                              color: Color(0xFF145B50),
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.arrow_forward_rounded,
                            size: 18,
                            color: Color(0xFF145B50),
                          ),
                        ],
                      ),
                    ],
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

class _AnnounceAvailableModules extends StatefulWidget {
  const _AnnounceAvailableModules({
    required this.voiceGuide,
    required this.onModuleChosen,
  });

  final VoiceGuide voiceGuide;
  final ValueChanged<LearningModule> onModuleChosen;

  @override
  State<_AnnounceAvailableModules> createState() =>
      _AnnounceAvailableModulesState();
}

class _AnnounceAvailableModulesState extends State<_AnnounceAvailableModules> {
  // The shared voice guide survives page rebuilds and route changes. Track
  // the first module prompt there so a rebuilt module list cannot start a
  // second prompt while the child is answering.
  static final Set<VoiceGuide> _announcedGuides = <VoiceGuide>{};
  bool _started = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _announce());
  }

  Future<void> _announce() async {
    if (_started ||
        !mounted ||
        !_isCurrentRoute ||
        !_announcedGuides.add(widget.voiceGuide)) {
      return;
    }
    _started = true;
    final ready = await widget.voiceGuide.prepareListening(
      preferServerTranscription: true,
    );
    if (!mounted || !_isCurrentRoute) return;
    if (ready != VoiceStatus.idle) {
      await widget.voiceGuide.speak(widget.voiceGuide.messageFor(ready));
      return;
    }
    await widget.voiceGuide.speak(
      'Kita akan belajar. Ada tujuh materi. Dengarkan pilihannya.',
    );
    if (!mounted || !_isCurrentRoute) return;
    // Short utterances avoid Chrome TTS clipping long Google voice prompts.
    for (var start = 0; start < learningModules.length; start += 2) {
      final end = start + 2 < learningModules.length
          ? start + 2
          : learningModules.length;
      final choices = [
        for (var index = start; index < end; index++)
          'Pilihan ${index + 1}, ${learningModules[index].title}',
      ].join('. ');
      final isLast = end == learningModules.length;
      await widget.voiceGuide.speak(
        '$choices.${isLast ? ' Jawab dengan nomor atau judul materi.' : ''}',
      );
      if (!mounted || !_isCurrentRoute) return;
    }
    if (!mounted || !_isCurrentRoute) return;
    // Haptic/click cue: Nara has stopped listing choices, the microphone is
    // open for the answer.
    await widget.voiceGuide.signalListeningReady();
    // Jeda stabilisasi: kue mikrofon harus benar-benar selesai sebelum
    // recognizer menyala, supaya kata pertama tidak terpotong.
    await settleBeforeListening();
    final result = await widget.voiceGuide.listenOnce(
      timeout: const Duration(seconds: 30),
      preferServerTranscription: true,
    );
    if (!mounted || !_isCurrentRoute) return;
    if (result.status != VoiceStatus.recognized) {
      await widget.voiceGuide.speak(
        result.status == VoiceStatus.noSpeech
            ? 'Nara belum mendengar pilihanmu. Kamu masih bisa memilih materi dari daftar.'
            : widget.voiceGuide.messageFor(result.status),
      );
      return;
    }
    final words = (result.transcript ?? '').toLowerCase();
    final numberWords = [
      'satu',
      'dua',
      'tiga',
      'empat',
      'lima',
      'enam',
      'tujuh',
    ];
    final ordinalWords = [
      'pertama',
      'kedua',
      'ketiga',
      'keempat',
      'kelima',
      'keenam',
      'ketujuh',
    ];
    LearningModule? selected;
    for (var i = 0; i < learningModules.length; i++) {
      final module = learningModules[i];
      final normalizedTitle = module.title.toLowerCase();
      if (words.contains(normalizedTitle) ||
          words.contains('pilihan ${i + 1}') ||
          words.contains('nomor ${i + 1}') ||
          words.split(RegExp(r'\s+')).contains(ordinalWords[i]) ||
          words.split(RegExp(r'\s+')).contains(numberWords[i])) {
        selected = module;
        break;
      }
    }
    for (final module in learningModules) {
      if (selected != null) break;
      final distinctiveWords = module.title
          .toLowerCase()
          .split(RegExp(r'\s+'))
          .where((word) => word.length > 3);
      if (distinctiveWords.any(words.contains)) selected = module;
    }
    if (selected == null) {
      await widget.voiceGuide.speak(
        'Nara belum mengenali pilihanmu. Kamu bisa memilih materi dari daftar.',
      );
      return;
    }
    await widget.voiceGuide.speak('Baik, kita belajar ${selected.title}.');
    if (mounted && _isCurrentRoute) widget.onModuleChosen(selected);
  }

  bool get _isCurrentRoute => ModalRoute.of(context)?.isCurrent ?? true;

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class _AutoOpenSelectedModule extends StatefulWidget {
  const _AutoOpenSelectedModule({
    required this.moduleId,
    required this.progress,
    required this.preferences,
    required this.voiceGuide,
  });

  final String moduleId;
  final LearningProgressController progress;
  final LearningPreferencesController? preferences;
  final VoiceGuide? voiceGuide;

  @override
  State<_AutoOpenSelectedModule> createState() =>
      _AutoOpenSelectedModuleState();
}

class _AutoOpenSelectedModuleState extends State<_AutoOpenSelectedModule> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final matchingModules = learningModules
          .where((item) => item.id == widget.moduleId)
          .toList();
      final module = matchingModules.isEmpty ? null : matchingModules.first;
      if (module == null) return;
      widget.progress.startModule(module.id);
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ModuleDetailPage(
            module: module,
            progress: widget.progress,
            preferences: widget.preferences,
            voiceGuide: widget.voiceGuide,
          ),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
