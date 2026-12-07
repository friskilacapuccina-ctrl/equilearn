import 'dart:async';

import 'package:flutter/material.dart';

import 'auth_flow.dart';
import 'auth_service.dart';
import 'learning/learning_progress.dart';
import 'learning/learning_hub_page.dart';
import 'learning/ai_tutor_page.dart';
import 'learning/ai_tutor_service.dart';
import 'learning/modules_page.dart';
import 'learning/video_pages.dart';
import 'learning/learning_preferences_page.dart';
import 'learning/learning_preferences.dart';
import 'learning/learning_content.dart';
import 'learning/voice_guide.dart';
import 'learning/garden_scene.dart';
import 'welcome_page.dart';

const _ink = Color(0xFF173B38);
const _forest = Color(0xFF145B50);
const _cardSurface = Color(0xFFFFFBF4);

// The height the dashboard's NavigationBar always requests. Pinning the bar
// to the bottom needs at least this much vertical room, so viewports shorter
// than this must scroll the whole page instead of overflowing.
const _navigationBarHeight = 68.0;

LearningModule? _moduleById(String? id) {
  if (id == null) return null;
  for (final module in learningModules) {
    if (module.id == id) return module;
  }
  return null;
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const EquiLearnApp());
}

class EquiLearnApp extends StatefulWidget {
  const EquiLearnApp({
    super.key,
    this.authService = const MockAuthService(),
    this.aiTutorService,
  });

  final AuthService authService;
  final AiTutorService? aiTutorService;

  @override
  State<EquiLearnApp> createState() => _EquiLearnAppState();
}

class _EquiLearnAppState extends State<EquiLearnApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  final _learningProgress = LearningProgressController();
  final _learningPreferences = LearningPreferencesController();
  final _voiceGuide = VoiceGuide();
  late final AuthController _authController;
  late final AiTutorService _aiTutorService;
  bool _showAuthentication = false;

  @override
  void initState() {
    super.initState();
    _authController = AuthController(service: widget.authService);
    _aiTutorService = widget.aiTutorService ?? createConfiguredAiTutorService();
    unawaited(_voiceGuide.prepareVoice());
  }

  @override
  void dispose() {
    _authController.dispose();
    _learningProgress.dispose();
    _learningPreferences.dispose();
    unawaited(_voiceGuide.disposeVoiceGuide());
    super.dispose();
  }

  void _completeAuthentication(String message) {
    _navigatorKey.currentState?.popUntil((route) => route.isFirst);
    _messengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  void _logOut() {
    _authController.signOut();
    _navigatorKey.currentState?.popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _learningPreferences,
    builder: (context, _) {
      return MaterialApp(
        title: 'EquiLearn',
        debugShowCheckedModeBanner: false,
        scrollBehavior: const MaterialScrollBehavior().copyWith(
          scrollbars: false,
        ),
        navigatorKey: _navigatorKey,
        navigatorObservers: [VoiceGuideRouteObserver(_voiceGuide)],
        scaffoldMessengerKey: _messengerKey,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: _forest,
            primary: _forest,
            contrastLevel: _learningPreferences.highContrast ? 1 : 0,
          ),
          scaffoldBackgroundColor: Colors.transparent,
          appBarTheme: const AppBarTheme(
            backgroundColor: Colors.transparent,
            surfaceTintColor: Colors.transparent,
            foregroundColor: _ink,
            elevation: 0,
          ),
          cardTheme: const CardThemeData(
            color: _cardSurface,
            surfaceTintColor: Colors.transparent,
            elevation: 1,
            margin: EdgeInsets.zero,
          ),
          filledButtonTheme: FilledButtonThemeData(
            style: FilledButton.styleFrom(
              backgroundColor: _forest,
              foregroundColor: Colors.white,
              disabledBackgroundColor: const Color(0xFFCBD8D2),
              disabledForegroundColor: const Color(0xFF536460),
              minimumSize: Size(
                48,
                _learningPreferences.largeTargets ? 56 : 48,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              textStyle: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          outlinedButtonTheme: OutlinedButtonThemeData(
            style: OutlinedButton.styleFrom(
              backgroundColor: const Color(0xFFE5EFE5),
              foregroundColor: _ink,
              side: const BorderSide(color: Color(0xFFABC4AE), width: 1.4),
              minimumSize: Size(
                48,
                _learningPreferences.largeTargets ? 56 : 48,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              textStyle: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          textButtonTheme: TextButtonThemeData(
            style: TextButton.styleFrom(
              backgroundColor: const Color(0xFFF4EBDD),
              foregroundColor: _forest,
              minimumSize: Size(
                48,
                _learningPreferences.largeTargets ? 56 : 48,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              textStyle: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          // Chip minimal 48dp agar mudah ditap anak dan pengguna motorik.
          chipTheme: ChipThemeData(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            labelStyle: const TextStyle(
              color: _ink,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
            side: const BorderSide(color: Color(0xFFABC4AE), width: 1.4),
            backgroundColor: const Color(0xFFE5EFE5),
            selectedColor: const Color(0xFFC9DFC5),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          navigationBarTheme: const NavigationBarThemeData(
            backgroundColor: Color(0xFFFFF8E8),
            surfaceTintColor: Colors.transparent,
            indicatorColor: Color(0xFFD6E8C5),
            elevation: 3,
          ),
          visualDensity: _learningPreferences.largeTargets
              ? VisualDensity.comfortable
              : VisualDensity.standard,
          materialTapTargetSize: MaterialTapTargetSize.padded,
          iconButtonTheme: IconButtonThemeData(
            style: IconButton.styleFrom(
              backgroundColor: const Color(0xFFE6EFE4),
              foregroundColor: _ink,
              minimumSize: _learningPreferences.largeTargets
                  ? const Size(56, 56)
                  : const Size(48, 48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: _cardSurface,
            labelStyle: const TextStyle(color: Color(0xFF536460)),
            prefixIconColor: _forest,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFFB7CDB8)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFFB7CDB8)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: _forest, width: 2),
            ),
          ),
          textTheme: const TextTheme(
            headlineSmall: TextStyle(
              color: _ink,
              fontSize: 28,
              fontWeight: FontWeight.w800,
            ),
            titleLarge: TextStyle(
              color: _ink,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
            titleMedium: TextStyle(
              color: _ink,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
            bodyLarge: TextStyle(color: Color(0xFF344D45), fontSize: 16),
            bodyMedium: TextStyle(color: Color(0xFF536460), fontSize: 14),
          ),
        ),
        builder: (context, child) {
          final media = MediaQuery.of(context);
          final systemScale = media.textScaler.scale(1);
          final preferenceScale = _learningPreferences.largeText ? 1.25 : 1.0;
          return MediaQuery(
            data: media.copyWith(
              textScaler: TextScaler.linear(systemScale * preferenceScale),
            ),
            // Any pointer anywhere in the app counts as the user gesture
            // browsers require before they allow speech synthesis. This is
            // how narration that Chromium blocked during startup is replayed
            // the moment the learner first touches the screen.
            child: Listener(
              behavior: HitTestBehavior.translucent,
              onPointerDown: (_) => _voiceGuide.notifyUserGesture(),
              child: GardenScene(child: child ?? const SizedBox.shrink()),
            ),
          );
        },
        home: AnimatedBuilder(
          animation: _authController,
          builder: (context, _) {
            if (_authController.isRestoring) {
              return Scaffold(
                body: Center(
                  child: Semantics(
                    liveRegion: true,
                    label: 'Memulihkan sesi belajar. Mohon tunggu.',
                    child: CircularProgressIndicator(),
                  ),
                ),
              );
            }
            final user = _authController.currentUser;
            if (user == null) {
              if (!_showAuthentication) {
                return WelcomePage(
                  voiceGuide: _voiceGuide,
                  onContinue: () => setState(() => _showAuthentication = true),
                  readAloud: _learningPreferences.readAloud,
                  automaticGreeting: _learningPreferences.automaticGreeting,
                );
              }
              return LoginPage(
                authController: _authController,
                onAuthenticated: _completeAuthentication,
                voiceGuide: _voiceGuide,
                onBack: () => setState(() => _showAuthentication = false),
              );
            }
            return DashboardPage(
              user: user,
              voiceGuide: _voiceGuide,
              progress: _learningProgress,
              onProfileTap: () => _navigatorKey.currentState?.push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => ProfilePage(user: user, onLogout: _logOut),
                ),
              ),
              onMaterialsTap: () => _navigatorKey.currentState?.push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => ModulesPage(
                    progress: _learningProgress,
                    preferences: _learningPreferences,
                    voiceGuide: _voiceGuide,
                  ),
                ),
              ),
              onVideosTap: () => _navigatorKey.currentState?.push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => VideoCatalogPage(
                    progress: _learningProgress,
                    voiceGuide: _voiceGuide,
                  ),
                ),
              ),
              onLearningTap: () => _navigatorKey.currentState?.push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => LearningHubPage(
                    progress: _learningProgress,
                    preferences: _learningPreferences,
                    voiceGuide: _voiceGuide,
                  ),
                ),
              ),
              onAiTutorTap: () => _navigatorKey.currentState?.push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => AiTutorPage(
                    service: _aiTutorService,
                    voiceGuide: _voiceGuide,
                    preferences: _learningPreferences,
                  ),
                ),
              ),
              onVoiceTutorTap: () => _navigatorKey.currentState?.push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => AiTutorPage(
                    service: _aiTutorService,
                    voiceGuide: _voiceGuide,
                    preferences: _learningPreferences,
                    startVoiceConversation: true,
                  ),
                ),
              ),
              onPreferencesTap: () => _navigatorKey.currentState?.push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => LearningPreferencesPage(
                    preferences: _learningPreferences,
                    voiceGuide: _voiceGuide,
                  ),
                ),
              ),
              preferences: _learningPreferences,
            );
          },
        ),
      );
    },
  );
}

class DashboardPage extends StatefulWidget {
  const DashboardPage({
    required this.user,
    required this.voiceGuide,
    required this.progress,
    required this.onProfileTap,
    required this.onMaterialsTap,
    required this.onVideosTap,
    required this.onLearningTap,
    required this.onAiTutorTap,
    required this.onVoiceTutorTap,
    required this.onPreferencesTap,
    required this.preferences,
    super.key,
  });

  final AuthUser user;
  final VoiceGuide voiceGuide;
  final LearningProgressController progress;
  final VoidCallback onProfileTap;
  final VoidCallback onMaterialsTap;
  final VoidCallback onVideosTap;
  final VoidCallback onLearningTap;
  final VoidCallback onAiTutorTap;
  final VoidCallback onVoiceTutorTap;
  final VoidCallback onPreferencesTap;
  final LearningPreferencesController preferences;

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  bool _topicPromptStarted = false;
  bool _voiceNavigationBusy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _startAutomaticVoiceGuide(),
    );
  }

  Future<void> _startAutomaticVoiceGuide() async {
    if (_topicPromptStarted ||
        !widget.preferences.readAloud ||
        !widget.preferences.automaticGreeting ||
        !_isCurrentRoute) {
      return;
    }
    _topicPromptStarted = true;
    if (mounted) {
      setState(() {
        _voiceNavigationBusy = false;
        _voiceStatus = 'Nara sedang menyapa.';
      });
    }
    try {
      if (!mounted || !_isCurrentRoute) return;
      // Sapaan TTS tetap otomatis. Mikrofon TIDAK dibuka di sini — hanya
      // ketukan pengguna pada area status suara yang memulai mendengarkan.
      await widget.voiceGuide.speak(
        'Halo, ${widget.user.fullName}! Nara siap menemanimu. Mau belajar materi, menonton video, atau mencoba kuis? Ketuk area suara di bawah bila ingin Nara mendengarkan jawabanmu.',
      );
    } finally {
      if (mounted) {
        setState(() {
          _voiceNavigationBusy = false;
          _voiceStatus = 'Nara siap. Ketuk untuk mendengarkan perintah: materi, video, kuis, atau tanya Nara.';
        });
      }
    }
  }

  /// Dipanggil saat pengguna menekan area status suara: memulai atau
  /// menghentikan sesi mendengarkan sesuai tombol, bukan otomatis.
  Future<void> _handleVoiceStatusTap() async {
    if (_voiceNavigationBusy) {
      await widget.voiceGuide.cancelListening();
      return;
    }
    await _startVoiceNavigation();
  }

  Future<void> _startVoiceNavigation() async {
    if (_voiceNavigationBusy || !mounted || !_isCurrentRoute) return;
    setState(() {
      _voiceNavigationBusy = true;
      _voiceStatus = 'Nara sedang menyiapkan mikrofon.';
    });
    try {
      final ready = await widget.voiceGuide.prepareListening(
        preferServerTranscription: true,
      );
      if (!mounted || !_isCurrentRoute) return;
      if (ready != VoiceStatus.idle) {
        if (mounted) setState(() => _voiceStatus = 'Mikrofon belum siap.');
        await widget.voiceGuide.speak(widget.voiceGuide.messageFor(ready));
        return;
      }
      // Haptic/click cue: Nara is ready, the microphone is open.
      await widget.voiceGuide.signalListeningReady();
      // Jeda stabilisasi: biarkan kue mikrofon benar-benar selesai sebelum
      // recognizer dibuka, agar kata pertama pengguna terekam penuh.
      await settleBeforeListening();
      for (var attempt = 0; attempt < 2 && mounted; attempt++) {
        if (mounted) {
          setState(() => _voiceStatus = 'Nara sedang mendengarkan jawabanmu.');
        }
        final answer = await widget.voiceGuide.listenOnce(
          timeout: const Duration(seconds: 8),
          preferServerTranscription: true,
        );
        if (!mounted || !_isCurrentRoute) return;
        // A route change cancels the dashboard's pending listen. Do not let
        // its cancellation announcement interrupt the newly opened page.
        if (answer.status == VoiceStatus.cancelled) return;
        if (answer.status == VoiceStatus.recognized) {
          final words = (answer.transcript ?? '').toLowerCase();
          if (_containsAny(words, const [
            'berhenti',
            'stop',
            'cukup',
            'nanti saja',
            'sudah dulu',
          ])) {
            await widget.voiceGuide.speak(
              'Baik, kita berhenti dulu. Kamu bisa mulai belajar kapan saja.',
            );
            return;
          }
          if (_openFeatureForVoice(words)) return;
          await widget.voiceGuide.speak(
            'Nara mendengar jawabanmu. Kamu bisa bilang materi, belajar, video, nonton, kuis, latihan, atau tanya Nara.',
          );
          continue;
        }
        if (answer.status != VoiceStatus.noSpeech) {
          await widget.voiceGuide.speak(
            widget.voiceGuide.messageFor(answer.status),
          );
          return;
        }
        if (attempt == 0) {
          await widget.voiceGuide.speak(
            'Nara belum mendengar jawabanmu. Nara akan mendengarkan sekali lagi. Katakan materi, video, kuis, atau tanya Nara.',
          );
        }
      }
    } finally {
      if (mounted) {
        setState(() {
          _voiceNavigationBusy = false;
          _voiceStatus = 'Nara siap. Ketuk untuk mendengarkan perintah: materi, video, kuis, atau tanya Nara.';
        });
      }
    }
  }

  String _voiceStatus = 'Nara akan menyapa setelah masuk.';

  bool get _isCurrentRoute => ModalRoute.of(context)?.isCurrent ?? true;

  String _timeGreeting() {
    final hour = DateTime.now().hour;
    if (hour >= 5 && hour < 11) return 'Selamat pagi';
    if (hour >= 11 && hour < 15) return 'Selamat siang';
    if (hour >= 15 && hour < 19) return 'Selamat sore';
    return 'Selamat malam';
  }

  bool _containsAny(String words, List<String> choices) {
    final normalizedWords = words
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim()
        .replaceAll(RegExp(r'\b(vidio|vedio|fideo)\b'), 'video')
        .replaceAll(RegExp(r'\b(kusi|kuiz|quis|quiz|kues)\b'), 'kuis');
    return choices.any((choice) {
      final normalizedChoice = choice
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
      return normalizedWords.contains(normalizedChoice) ||
          normalizedWords.split(' ').any((word) => word == normalizedChoice);
    });
  }

  bool _openFeatureForVoice(String words) {
    if (_containsAny(words, const [
      'video',
      'vidio',
      'vedio',
      'youtube',
      'menonton',
      'nonton',
      'tonton',
      'lihat video',
      'buka video',
      'belajar lewat video',
      'belajar dengan video',
      'mau menonton',
      'mau nonton',
      'ingin menonton',
      'ingin nonton',
      'video pembelajaran',
      'lihat video',
      'buka video',
      'film',
      'tayangan',
      'tontonan',
      'youtube',
      'putar video',
      'buka tontonan',
    ])) {
      widget.onVideosTap();
      return true;
    }
    if (_containsAny(words, const [
      'kuis',
      'kusi',
      'quis',
      'kuiz',
      'quiz',
      'kursus soal',
      'soal',
      'latihan',
      'main kuis',
      'bermain kuis',
      'mengerjakan kuis',
      'mengerjakan soal',
      'mau kuis',
      'mau latihan',
      'ingin kuis',
      'ingin latihan',
      'coba kuis',
      'buka kuis',
      'kuis pembelajaran',
      'mau mengerjakan soal',
      'pretest',
      'posttest',
      'ujian',
      'tes',
      'permainan soal',
      'main soal',
      'jawab soal',
      'mengerjakan latihan',
    ])) {
      widget.onLearningTap();
      return true;
    }
    if (_containsAny(words, const [
      'pengaturan',
      'setelan',
      'atur suara',
      'ganti suara',
      'pilih suara',
    ])) {
      widget.onPreferencesTap();
      return true;
    }
    if (_containsAny(words, const [
      'tanya',
      'nanya',
      'bertanya',
      'ngobrol',
      'bicara dengan nara',
      'ai tutor',
      'asisten',
      'nara',
    ])) {
      widget.onVoiceTutorTap();
      return true;
    }
    if (_containsAny(words, const ['profil', 'akun', 'account'])) {
      widget.onProfileTap();
      return true;
    }
    if (_containsAny(words, const [
      'materi',
      'belajar',
      'pelajaran',
      'membaca',
      'bacaan',
      'modul',
      'ajar',
    ])) {
      widget.onMaterialsTap();
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final pageContent = Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1200),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            MediaQuery.sizeOf(context).width < 600 ? 16 : 24,
            14,
            MediaQuery.sizeOf(context).width < 600 ? 16 : 24,
            28,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Header(onPreferencesTap: widget.onPreferencesTap),
              const SizedBox(height: 20),
              Text(
                '${_timeGreeting()},',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 3),
              Text(
                '${widget.user.fullName}!',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 5),
              Text(
                'Belajar lebih mudah, untuk semua.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 18),
              _WelcomeAdventureBanner(
                name: widget.user.fullName,
                onTap: widget.onMaterialsTap,
              ),
              const SizedBox(height: 18),
              Semantics(
                liveRegion: true,
                label: _voiceStatus,
                child: Material(
                  color: const Color(0xFFE3F2EA),
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: _handleVoiceStatusTap,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _voiceNavigationBusy
                                ? Icons.hearing_rounded
                                : Icons.record_voice_over_rounded,
                            color: _forest,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _voiceStatus,
                              style: const TextStyle(
                                color: Color(0xFF173B38),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.touch_app_rounded,
                            size: 20,
                            color: Color(0xFF3A8C77),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              ListenableBuilder(
                listenable: widget.progress,
                builder: (context, _) => _LastMaterialPanel(
                  module: _moduleById(widget.progress.lastOpenedModuleId),
                  status: widget.progress.lastOpenedModuleId == null
                      ? null
                      : widget.progress
                            .forModule(widget.progress.lastOpenedModuleId!)
                            .status,
                  onTap: widget.onMaterialsTap,
                ),
              ),
              const SizedBox(height: 14),
              ListenableBuilder(
                listenable: widget.progress,
                builder: (context, _) => _ProgressPanel(
                  completedCount: widget.progress.completedCount,
                  totalCount: learningModules.length,
                ),
              ),
              const SizedBox(height: 14),
              Card(
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  key: const ValueKey('learning-preferences-card'),
                  minTileHeight: 76,
                  leading: const Icon(Icons.accessibility_new_rounded),
                  title: const Text('Atur cara belajarmu'),
                  subtitle: const Text(
                    'Suara, ukuran teks, kontras, dan langkah belajar',
                  ),
                  trailing: const Icon(Icons.arrow_forward_rounded),
                  onTap: widget.onPreferencesTap,
                ),
              ),
              const SizedBox(height: 28),
              _SectionTitle(
                title: 'Jelajahi belajar',
                action: TextButton(
                  onPressed: widget.onLearningTap,
                  child: const Text('Lihat semua'),
                ),
              ),
              const SizedBox(height: 10),
              LayoutBuilder(
                builder: (context, constraints) {
                  final isNarrow = constraints.maxWidth < 560;
                  final textScale = MediaQuery.textScalerOf(context).scale(1);
                  final featureCardHeight = 194 + (textScale - 1) * 110;
                  final cardWidth = isNarrow
                      ? constraints.maxWidth
                      : (constraints.maxWidth - 12) / 2;
                  return Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      SizedBox(
                        width: cardWidth,
                        height: featureCardHeight,
                        child: _FeatureTile(
                          key: const ValueKey('feature-materi'),
                          title: 'Materi Pembelajaran',
                          description: 'Baca modul dan materi belajar.',
                          detail: '${learningModules.length} modul tersedia',
                          actionLabel: 'Lihat Materi',
                          icon: Icons.menu_book_rounded,
                          iconColor: _forest,
                          onTap: widget.onMaterialsTap,
                        ),
                      ),
                      SizedBox(
                        width: cardWidth,
                        height: featureCardHeight,
                        child: _FeatureTile(
                          key: const ValueKey('feature-video'),
                          title: 'Video Pembelajaran',
                          description: 'Pahami topik lewat video.',
                          detail: 'Video dan ringkasan tersedia',
                          actionLabel: 'Lihat Video',
                          icon: Icons.play_circle_fill_rounded,
                          iconColor: _forest,
                          onTap: widget.onVideosTap,
                        ),
                      ),
                      SizedBox(
                        width: cardWidth,
                        height: featureCardHeight,
                        child: _FeatureTile(
                          key: const ValueKey('feature-quiz'),
                          title: 'Kuis',
                          description: 'Latihan untuk cek pemahaman.',
                          detail: 'Contoh: 5 soal',
                          actionLabel: 'Mulai Kuis',
                          icon: Icons.quiz_rounded,
                          iconColor: _forest,
                          onTap: widget.onLearningTap,
                        ),
                      ),
                      SizedBox(
                        width: cardWidth,
                        height: featureCardHeight,
                        child: _FeatureTile(
                          key: const ValueKey('feature-ai-tutor'),
                          title: 'AI Tutor',
                          description: 'Teman bertanya saat belajar.',
                          detail: 'Tanya Nara dengan suara atau teks',
                          actionLabel: 'Buka AI Tutor',
                          icon: Icons.auto_awesome_rounded,
                          iconColor: _forest,
                          onTap: widget.onAiTutorTap,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
    final navigationBar = NavigationBar(
      height: _navigationBarHeight,
      selectedIndex: 0,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      onDestinationSelected: (index) {
        switch (index) {
          case 1:
            widget.onMaterialsTap();
          case 2:
            widget.onLearningTap();
          case 3:
            widget.onAiTutorTap();
          case 4:
            widget.onProfileTap();
        }
      },
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.dashboard_outlined),
          selectedIcon: Icon(Icons.dashboard_rounded),
          label: 'Beranda',
        ),
        NavigationDestination(
          icon: Icon(Icons.menu_book_outlined),
          selectedIcon: Icon(Icons.menu_book_rounded),
          label: 'Materi',
        ),
        NavigationDestination(
          icon: Icon(Icons.school_outlined),
          selectedIcon: Icon(Icons.school_rounded),
          label: 'Belajar',
        ),
        NavigationDestination(
          icon: Icon(Icons.auto_awesome_outlined),
          selectedIcon: Icon(Icons.auto_awesome_rounded),
          label: 'Nara',
        ),
        NavigationDestination(
          icon: Icon(Icons.person_outline_rounded),
          selectedIcon: Icon(Icons.person_rounded),
          label: 'Profil',
        ),
      ],
    );
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            // A Column always lays non-flexible children (the 68px bottom
            // bar) out at full height, so pinning the bar needs at least its
            // own height. A viewport shorter than that - a collapsed browser
            // window or a keyboard covering the screen - would overflow, so
            // those screens scroll the whole page instead.
            if (constraints.maxHeight.isFinite &&
                constraints.maxHeight >= _navigationBarHeight) {
              return Column(
                children: [
                  Expanded(child: pageContent),
                  navigationBar,
                ],
              );
            }
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight.isFinite
                      ? constraints.maxHeight
                      : 0,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [pageContent, navigationBar],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _LastMaterialPanel extends StatelessWidget {
  const _LastMaterialPanel({
    required this.module,
    required this.status,
    required this.onTap,
  });

  final LearningModule? module;
  final ModuleStatus? status;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final progressLabel = switch (status) {
      ModuleStatus.inProgress => 'Sedang dipelajari',
      ModuleStatus.completed => 'Sudah selesai',
      ModuleStatus.notStarted => 'Belum dimulai',
      null => 'Siap dijelajahi',
    };
    return Semantics(
      label: module == null
          ? 'Belum ada materi terakhir. Pilih materi untuk mulai belajar.'
          : 'Materi terakhir: ${module!.title}. $progressLabel.',
      child: Material(
        color: const Color(0xFFFFF6E3),
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFE6D7B6)),
            ),
            child: Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .8),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Icon(
                    module?.icon ?? Icons.auto_stories_rounded,
                    color: const Color(0xFF145B50),
                    size: 27,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Materi terakhir',
                        style: TextStyle(
                          color: Color(0xFF526A54),
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        module?.title ?? 'Ayo mulai belajar',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF173B38),
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        module?.summary ??
                            'Materi yang kamu buka akan muncul di sini.',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF465A4B),
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        progressLabel,
                        style: const TextStyle(
                          color: Color(0xFF245D3F),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.arrow_forward_rounded,
                  color: Color(0xFF145B50),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WelcomeAdventureBanner extends StatelessWidget {
  const _WelcomeAdventureBanner({required this.name, required this.onTap});

  final String name;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label:
        'Halo, $name! Petualangan belajar dimulai. Pilih materi dan kita belajar bersama.',
    onTap: onTap,
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(26),
        child: Ink(
          width: double.infinity,
          padding: EdgeInsets.all(
            MediaQuery.sizeOf(context).width < 600 ? 16 : 20,
          ),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF3A8C77), Color(0xFF68AF98)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(26),
            boxShadow: const [
              BoxShadow(
                color: Color(0x223A8C77),
                blurRadius: 18,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hai, ${name.split(' ').first}!',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: MediaQuery.sizeOf(context).width < 600
                            ? 21
                            : 23,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Siap untuk petualangan belajar hari ini?',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        height: 1.35,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFD95A),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'Yuk, mulai!  →',
                        style: TextStyle(
                          color: Color(0xFF453400),
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '🚀',
                style: TextStyle(
                  fontSize: MediaQuery.sizeOf(context).width < 600 ? 46 : 64,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _Header extends StatelessWidget {
  const _Header({required this.onPreferencesTap});

  final VoidCallback onPreferencesTap;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: _forest,
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Icon(
          Icons.menu_book_rounded,
          color: Colors.white,
          size: 23,
        ),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'EquiLearn',
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontSize: 18),
            ),
            const Text(
              'Belajar untuk semua',
              style: TextStyle(color: Color(0xFF536460), fontSize: 12),
            ),
          ],
        ),
      ),
      IconButton(
        tooltip: 'Cara belajar dan aksesibilitas',
        onPressed: onPreferencesTap,
        style: IconButton.styleFrom(
          minimumSize: const Size(48, 48),
          backgroundColor: const Color(0xFFE6EFE4),
        ),
        icon: const Icon(Icons.accessibility_new_rounded, color: _ink),
      ),
    ],
  );
}

class _ProgressPanel extends StatelessWidget {
  const _ProgressPanel({
    required this.completedCount,
    required this.totalCount,
  });

  final int completedCount;
  final int totalCount;

  double get _progress => totalCount == 0 ? 0 : completedCount / totalCount;

  @override
  Widget build(BuildContext context) => Semantics(
    label:
        'Progres belajar: $completedCount dari $totalCount modul selesai, ${(100 * _progress).round()} persen.',
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFE7EFE5),
        border: Border.all(color: const Color(0xFFAFC4AA), width: 1.5),
        borderRadius: BorderRadius.circular(22),
      ),
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Progres belajarmu',
                              style: TextStyle(color: _ink, fontSize: 15),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: '$completedCount',
                              style: TextStyle(
                                fontSize: 34,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            TextSpan(
                              text: ' / $totalCount modul',
                              style: TextStyle(
                                color: const Color(0xFF536460),
                                fontSize: 15,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 76,
                  height: 76,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CircularProgressIndicator(
                        value: _progress,
                        strokeWidth: 7,
                        backgroundColor: const Color(0xFFD5E3D3),
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          _forest,
                        ),
                      ),
                      Text(
                        '${(100 * _progress).round()}%',
                        style: TextStyle(
                          color: _forest,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: _progress,
                minHeight: 7,
                backgroundColor: const Color(0xFFD5E3D3),
                valueColor: const AlwaysStoppedAnimation<Color>(_forest),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.action});

  final String title;
  final Widget action;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(title, style: Theme.of(context).textTheme.titleLarge),
      ),
      action,
    ],
  );
}

class _FeatureTile extends StatelessWidget {
  const _FeatureTile({
    super.key,
    required this.title,
    required this.description,
    required this.detail,
    required this.actionLabel,
    required this.icon,
    required this.iconColor,
    required this.onTap,
  });

  final String title;
  final String description;
  final String detail;
  final String actionLabel;
  final IconData icon;
  final Color iconColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    onTap: onTap,
    onTapHint: actionLabel,
    label: '$title. $description $detail. $actionLabel.',
    child: ExcludeSemantics(
      child: Material(
        color: const Color(0xFFFFFBF4),
        borderRadius: BorderRadius.circular(23),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(23),
          overlayColor: WidgetStatePropertyAll(
            iconColor.withValues(alpha: 0.08),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      _featurePicture(icon),
                      style: const TextStyle(fontSize: 31),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(fontSize: 12),
                ),
                const SizedBox(height: 4),
                Text(
                  detail,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF145B50),
                  ),
                ),
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: onTap,
                    icon: Icon(icon, size: 17),
                    label: Text(actionLabel),
                    style: FilledButton.styleFrom(
                      foregroundColor: Colors.white,
                      backgroundColor: _forest,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      textStyle: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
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
  );
}

String _featurePicture(IconData icon) => switch (icon) {
  Icons.menu_book_rounded => '📚',
  Icons.play_circle_fill_rounded => '🎬',
  Icons.quiz_rounded => '🧩',
  Icons.auto_awesome_rounded => '🪄',
  _ => '⭐',
};

class FeaturePlaceholderPage extends StatelessWidget {
  const FeaturePlaceholderPage({
    required this.title,
    required this.description,
    required this.icon,
    super.key,
  });

  final String title;
  final String description;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: IconButton(
        tooltip: 'Kembali ke dashboard',
        onPressed: () => Navigator.of(context).pop(),
        icon: const Icon(Icons.arrow_back_rounded),
      ),
      title: Text(title),
    ),
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE3F2EA),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Icon(icon, color: _forest, size: 42),
                ),
                const SizedBox(height: 20),
                Text(
                  title,
                  key: const ValueKey('feature-page-title'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 10),
                Text(
                  description,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 20),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF1C9),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      'Fitur ini masih dalam pengembangan. Konten pembelajaran belum tersedia.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Color(0xFF503B08),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton.icon(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.home_outlined),
                    label: const Text('Kembali ke beranda'),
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

class VoiceGuideRouteObserver extends NavigatorObserver {
  VoiceGuideRouteObserver(this.voiceGuide);

  final VoiceGuide voiceGuide;

  void _stopVoice() {
    // cancelListening() aborts the session and clears the cached
    // initialization, so pushing a page or returning to the dashboard makes
    // the next press re-register the recognizer listeners from scratch.
    //
    // Both calls run synchronously here, and NavigatorObserver.didPush fires
    // during Navigator.push() — before the revealed route draws its first
    // frame. The new page therefore always starts its postFrameCallback
    // announcement after the stop has been issued (and after _speechGeneration
    // was bumped), so this stop can never cut the first sentence or the first
    // listening turn of the page it reveals. Nothing is awaited on purpose:
    // awaiting the platform stop here would chain every later utterance
    // behind a channel reply that may never arrive.
    unawaited(voiceGuide.stopSpeaking());
    unawaited(voiceGuide.cancelListening());
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _stopVoice();

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _stopVoice();
}
