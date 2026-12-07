import 'package:flutter/material.dart';

import 'dart:async';

import 'ai_tutor_service.dart';
import 'learning_content.dart';
import 'learning_preferences.dart';
import 'voice_guide.dart';

class AiTutorPage extends StatefulWidget {
  const AiTutorPage({
    required this.service,
    this.voiceGuide,
    this.preferences,
    this.startVoiceConversation = false,
    super.key,
  });

  final AiTutorService service;
  final VoiceGuide? voiceGuide;
  final LearningPreferencesController? preferences;
  final bool startVoiceConversation;

  @override
  State<AiTutorPage> createState() => _AiTutorPageState();
}

class _AiTutorPageState extends State<AiTutorPage> {
  static const _quickPrompts = [
    'Jelaskan lebih mudah',
    'Berikan contoh',
    'Buatkan latihan',
  ];

  final _inputController = TextEditingController();
  final _scrollController = ScrollController();
  final _composerFocusNode = FocusNode();
  late final VoiceGuide _voiceGuide;
  late final bool _ownsVoiceGuide;
  late final Future<List<Map<String, String>>> _voiceOptionsFuture;
  late final List<_TutorBubble> _messages = [
    _TutorBubble(text: _openingPrompt, fromChild: false, announce: true),
  ];
  bool _isSending = false;
  bool _voiceConversationActive = false;
  bool _voiceConversationStarting = false;
  bool _announcedSilence = false;
  String? _lastFailedPrompt;

  String get _openingPrompt {
    final materials = learningModules.map((module) => module.title).join(', ');
    return 'Halo! Aku Nara, teman belajar EquiLearn. Senang kamu di sini. Kita punya ${learningModules.length} materi: $materials. Materi mana yang ingin kamu pelajari hari ini? Kamu bisa menjawab dengan kata-katamu sendiri. Setelah itu kita ngobrol dan belajar bersama.';
  }

  @override
  void initState() {
    super.initState();
    _ownsVoiceGuide = widget.voiceGuide == null;
    _voiceGuide = widget.voiceGuide ?? VoiceGuide();
    _voiceOptionsFuture = _voiceGuide.availableIndonesianVoices();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.startVoiceConversation) {
        unawaited(_startVoiceConversation());
      } else {
        unawaited(_speak(_messages.first.text));
      }
    });
  }

  Future<void> _speak(String text) async {
    await _voiceGuide.speak(text);
  }

  Future<void> _startVoiceConversation() async {
    if (_voiceConversationActive || _voiceConversationStarting) return;
    setState(() => _voiceConversationStarting = true);
    final ready = await _voiceGuide.prepareListening();
    if (!mounted) return;
    if (!_voiceConversationStarting) return;
    if (ready != VoiceStatus.idle) {
      setState(() => _voiceConversationStarting = false);
      await _speak(_voiceGuide.messageFor(ready));
      return;
    }
    setState(() {
      _voiceConversationStarting = false;
      _voiceConversationActive = true;
    });
    await _speak(_messages.first.text);
    await _listenLoop();
  }

  Future<void> _listenLoop() async {
    while (mounted && _voiceConversationActive) {
      // Haptic/click cue: Nara has finished speaking and may hear the answer.
      await _voiceGuide.signalListeningReady();
      final result = await _voiceGuide.listenOnce(
        timeout: const Duration(seconds: 14),
      );
      if (!mounted || !_voiceConversationActive) break;
      if (result.status == VoiceStatus.recognized) {
        final words = (result.transcript ?? '').trim();
        if (RegExp(
          r'\b(berhenti|stop|cukup dulu|sudah dulu|sampai sini|nara selesai|aku selesai)\b',
          caseSensitive: false,
        ).hasMatch(words)) {
          setState(() => _voiceConversationActive = false);
          await _speak(
            'Baik, kita berhenti dulu. Terima kasih sudah belajar bersamaku. Sampai jumpa lagi!',
          );
          break;
        }
        _announcedSilence = false;
        await _sendPrompt(words);
        continue;
      }
      if (result.status == VoiceStatus.noSpeech) {
        if (!_announcedSilence) {
          _announcedSilence = true;
          await _speak(
            'Aku masih di sini. Kamu bisa menjawab kapan saja, atau katakan berhenti kalau ingin selesai.',
          );
        }
        continue;
      }
      setState(() => _voiceConversationActive = false);
      await _speak(_voiceGuide.messageFor(result.status));
      break;
    }
  }

  Future<void> _stopVoiceConversation() async {
    if (!_voiceConversationActive && !_voiceConversationStarting) return;
    setState(() {
      _voiceConversationActive = false;
      _voiceConversationStarting = false;
    });
    await _voiceGuide.cancelListening();
    await _voiceGuide.stopSpeaking();
    await _speak(
      'Percakapan suara berhenti. Kamu bisa melanjutkan dengan tulisan atau mulai lagi kapan saja.',
    );
  }

  /// Tap on empty screen space: starts the voice conversation without
  /// hunting for the microphone button. Ignored while the text composer has
  /// focus so a tap meant for typing or dismissing the keyboard never opens
  /// the microphone, and ignored while a conversation is already running.
  Future<void> _handleScreenTap() async {
    if (_voiceConversationActive ||
        _voiceConversationStarting ||
        _isSending ||
        _composerFocusNode.hasFocus) {
      return;
    }
    await _startVoiceConversation();
  }

  Future<void> _selectVoice(String name) async {
    final voices = await _voiceOptionsFuture;
    for (final voice in voices) {
      if (voice['name'] == name) {
        await _voiceGuide.selectVoice(voice);
        await widget.preferences?.setVoiceName(name);
        await _speak('Halo! Aku Nara. Senang bisa belajar bersamamu.');
        return;
      }
    }
  }

  @override
  void dispose() {
    unawaited(_voiceGuide.cancelListening());
    _voiceConversationActive = false;
    unawaited(_voiceGuide.stopSpeaking());
    if (_ownsVoiceGuide) unawaited(_voiceGuide.disposeVoiceGuide());
    _inputController.dispose();
    _scrollController.dispose();
    _composerFocusNode.dispose();
    super.dispose();
  }

  bool _containsPrivateInformation(String text) {
    final containsPersonalPhrase = RegExp(
      r'\b(?:alamat rumah|alamat saya|rumah saya di|saya tinggal di|nomor hp saya|nomor telepon saya|kata sandi saya|password saya|email saya|nama lengkap saya|nama saya)\b',
      caseSensitive: false,
    ).hasMatch(text);
    final containsPhone = RegExp(r'\b(?:\+?62|0)\d(?:[\s-]?\d){8,}\b')
        .hasMatch(text);
    final containsEmail = RegExp(r'\b[\w.+-]+@[\w.-]+\.[A-Za-z]{2,}\b')
        .hasMatch(text);
    return containsPersonalPhrase || containsPhone || containsEmail;
  }

  Future<void> _sendPrompt([String? quickPrompt]) async {
    if (_isSending) return;
    final prompt = (quickPrompt ?? _inputController.text).trim();
    if (prompt.isEmpty) return;

    _inputController.clear();
    if (_containsPrivateInformation(prompt)) {
      setState(() {
        _lastFailedPrompt = null;
        _messages.add(
          const _TutorBubble(
            text: 'Untuk menjaga privasimu, jangan kirim alamat, nomor telepon, email, atau kata sandi. Pesan ini tidak dikirim atau ditampilkan ulang. Jika kamu butuh bantuan, ceritakan kepada orang dewasa tepercaya.',
            fromChild: false,
          ),
        );
      });
      _scrollToBottom();
      await _speak(
        'Balasan belum tersedia sekarang. Coba lagi nanti, atau kita bisa beralih ke materi yang sudah tersedia di aplikasi.',
      );
      await _speak(
        'Ups, pesan ini sebaiknya jangan dikirim karena berisi informasi pribadi. Ceritakan kepada orang dewasa tepercaya jika kamu butuh bantuan.',
      );
      return;
    }

    setState(() {
      _lastFailedPrompt = null;
      _messages.add(_TutorBubble(text: prompt, fromChild: true));
    });
    _scrollToBottom();

    await _requestReply(prompt);
  }

  Future<void> _requestReply(String prompt) async {
    setState(() => _isSending = true);
    _scrollToBottom();
    try {
      final conversation = _messages
          .where((message) => !message.isError)
          .map(
            (message) => TutorMessage(
              role: message.fromChild
                  ? TutorMessageRole.child
                  : TutorMessageRole.tutor,
              text: message.text,
            ),
          )
          .toList();
      if (conversation.isNotEmpty &&
          conversation.last.role == TutorMessageRole.child &&
          conversation.last.text == prompt) {
        conversation.removeLast();
      }
      final recentConversation = conversation.length <= 8
          ? conversation
          : conversation.sublist(conversation.length - 8);
      final reply = await widget.service.reply(
        prompt: prompt,
        conversation: recentConversation,
      );
      if (!mounted) return;
      setState(() {
        _messages.add(
          _TutorBubble(text: reply, fromChild: false, announce: true),
        );
        _isSending = false;
        _lastFailedPrompt = null;
      });
      _scrollToBottom();
      await _speak(reply);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _messages.add(
          const _TutorBubble(
            text: 'Balasan belum tersedia sekarang. Coba kirim lagi nanti.',
            fromChild: false,
            isError: true,
            announce: true,
          ),
        );
        _isSending = false;
        _lastFailedPrompt = prompt;
      });
      _scrollToBottom();
      await _speak(
        'Balasan belum tersedia sekarang. Coba lagi nanti, atau kita bisa beralih ke materi yang sudah tersedia di aplikasi.',
      );
    }
  }

  Future<void> _retry() async {
    final prompt = _lastFailedPrompt;
    if (prompt == null || _isSending) return;
    setState(() {
      if (_messages.isNotEmpty && _messages.last.isError) {
        _messages.removeLast();
      }
      _lastFailedPrompt = null;
    });
    await _requestReply(prompt);
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: IconButton(
        tooltip: 'Kembali ke dashboard',
        onPressed: () => Navigator.of(context).pop(),
        icon: const Icon(Icons.arrow_back_rounded),
      ),
      title: const Text('Teman Belajar EquiLearn'),
      actions: [
        FutureBuilder<List<Map<String, String>>>(
          future: _voiceOptionsFuture,
          builder: (context, snapshot) {
            final voices = snapshot.data ?? const <Map<String, String>>[];
            return PopupMenuButton<String>(
              tooltip: 'Pilih suara Nara',
              enabled:
                  snapshot.connectionState == ConnectionState.done &&
                  !_voiceConversationActive &&
                  !_voiceConversationStarting,
              onSelected: _selectVoice,
              itemBuilder: (context) => voices.isEmpty
                  ? const [
                      PopupMenuItem<String>(
                        enabled: false,
                        child: Text(
                          'Suara Indonesia belum tersedia di perangkat',
                        ),
                      ),
                    ]
                  : [
                      for (final voice in voices)
                        CheckedPopupMenuItem<String>(
                          value: voice['name']!,
                          checked:
                              voice['name'] == widget.preferences?.voiceName,
                          child: Text(voice['name']!),
                        ),
                    ],
              icon: const Icon(Icons.record_voice_over_rounded),
            );
          },
        ),
      ],
    ),
    body: SafeArea(
      // Tapping empty screen space starts Nara's voice conversation. The
      // composer, chips, and buttons are hit first and win the gesture
      // arena; the tap is also ignored while the composer has focus so it
      // never hijacks typing.
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _handleScreenTap,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1040),
            child: Column(
              children: [
                // Banner prototip tetap di luar area gulir agar selalu terlihat.
                _PrototypeBanner(message: widget.service.connectionNotice),
                // Header (kontrol suara, chip) menggulir bersama pesan
                // sehingga area ini tidak pernah memaksa layout melebihi tinggi
                // layar pada perangkat kecil.
                Expanded(
                  child: CustomScrollView(
                    key: const ValueKey('ai-chat-list'),
                    controller: _scrollController,
                    slivers: [
                      SliverToBoxAdapter(
                        child: Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 10, 16, 2),
                              child: SizedBox(
                                width: double.infinity,
                                child: _voiceConversationActive
                                    ? OutlinedButton.icon(
                                        onPressed: _stopVoiceConversation,
                                        icon: const Icon(
                                          Icons.stop_circle_outlined,
                                        ),
                                        label: const Text(
                                          'Hentikan percakapan suara',
                                        ),
                                      )
                                    : FilledButton.icon(
                                        onPressed: _voiceConversationStarting
                                            ? null
                                            : _startVoiceConversation,
                                        icon: Icon(
                                          _voiceConversationStarting
                                              ? Icons.hourglass_top_rounded
                                              : Icons.mic_rounded,
                                        ),
                                        label: Text(
                                          _voiceConversationStarting
                                              ? 'Menyiapkan mikrofon…'
                                              : 'Mulai percakapan suara',
                                        ),
                                      ),
                              ),
                            ),
                            if (_voiceConversationActive)
                              Semantics(
                                liveRegion: true,
                                label: 'Percakapan suara aktif. Nara akan mendengarkan setelah selesai berbicara.',
                                child: Padding(
                                  padding: EdgeInsets.only(top: 4),
                                  child: Text(
                                    'Silakan bicara. Nara akan mendengarkan otomatis.',
                                  ),
                                ),
                              ),
                            if (!_voiceConversationActive)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                child: VoicePlaybackControls(
                                  voiceGuide: _voiceGuide,
                                  repeatLabel: 'Ulangi bacaan Nara',
                                ),
                              ),
                            if (!_voiceConversationActive)
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  10,
                                  16,
                                  6,
                                ),
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    'Pertanyaan cepat',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium,
                                  ),
                                ),
                              ),
                            if (!_voiceConversationActive)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                child: Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  children: [
                                    for (final prompt in _quickPrompts)
                                      ActionChip(
                                        label: Text(prompt),
                                        onPressed: _isSending
                                            ? null
                                            : () => _sendPrompt(prompt),
                                        avatar: const Icon(
                                          Icons.lightbulb_outline,
                                          size: 18,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            const SizedBox(height: 6),
                          ],
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                        sliver: SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (context, index) => _MessageBubble(
                              key: ValueKey('ai-message-$index'),
                              message: _messages[index],
                              onRetry: _messages[index].isError ? _retry : null,
                            ),
                            childCount: _messages.length,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (_isSending) const _ThinkingIndicator(),
                const _SpeechAvailabilityNote(),
                if (!_voiceConversationActive)
                  _MessageComposer(
                    controller: _inputController,
                    focusNode: _composerFocusNode,
                    enabled: !_isSending,
                    onSend: () => _sendPrompt(),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _TutorBubble {
  const _TutorBubble({
    required this.text,
    required this.fromChild,
    this.isError = false,
    this.announce = false,
  });

  final String text;
  final bool fromChild;
  final bool isError;
  final bool announce;
}

class _PrototypeBanner extends StatelessWidget {
  const _PrototypeBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      color: const Color(0xFFFFF1C9),
      child: Text(
        message,
        style: const TextStyle(color: Color(0xFF503B08), fontSize: 13),
      ),
    ),
  );
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.message,
    required this.onRetry,
    super.key,
  });

  final _TutorBubble message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final background = message.isError
        ? const Color(0xFFFFE7DE)
        : message.fromChild
        ? const Color(0xFFE3F2EA)
        : const Color(0xFFFFFBF4);
    final alignment = message.fromChild
        ? Alignment.centerRight
        : Alignment.centerLeft;

    return Align(
      alignment: alignment,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 560),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: message.isError
                ? const Color(0xFF9E4937)
                : const Color(0xFFD7E1DC),
          ),
        ),
        child: Semantics(
          liveRegion: message.announce,
          label:
              '${message.fromChild ? 'Pesanmu' : 'Teman Belajar'}: ${message.text}',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(message.text, style: Theme.of(context).textTheme.bodyLarge),
              if (onRetry != null) ...[
                const SizedBox(height: 8),
                TextButton.icon(
                  key: const ValueKey('ai-retry'),
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Coba lagi'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ThinkingIndicator extends StatelessWidget {
  const _ThinkingIndicator();

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    label: 'Teman Belajar sedang menyiapkan balasan',
    child: Padding(
      padding: EdgeInsets.fromLTRB(18, 4, 18, 10),
      child: Row(
        children: [
          SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          SizedBox(width: 10),
          Expanded(child: Text('Menyiapkan balasan…')),
        ],
      ),
    ),
  );
}

class _SpeechAvailabilityNote extends StatelessWidget {
  const _SpeechAvailabilityNote();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.fromLTRB(16, 3, 16, 5),
    child: Align(
      alignment: Alignment.centerLeft,
      child: Text(
        'Pesan Teman Belajar dibacakan otomatis. Jawaban khusus tutor AI tersedia jika layanan terhubung.',
        style: TextStyle(color: Color(0xFF536460), fontSize: 12),
      ),
    ),
  );
}

class _MessageComposer extends StatelessWidget {
  const _MessageComposer({
    required this.controller,
    required this.focusNode,
    required this.enabled,
    required this.onSend,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool enabled;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: TextField(
            key: const ValueKey('ai-message-input'),
            controller: controller,
            focusNode: focusNode,
            enabled: enabled,
            minLines: 1,
            maxLines: 4,
            maxLength: 500,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.send,
            onSubmitted: enabled ? (_) => onSend() : null,
            decoration: InputDecoration(
              labelText: 'Tulis pertanyaan',
              hintText: 'Tanyakan materi yang sedang kamu pelajari',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          height: 56,
          child: FilledButton.icon(
            key: const ValueKey('ai-send'),
            onPressed: enabled ? onSend : null,
            icon: const Icon(Icons.send_rounded),
            label: const Text('Kirim'),
          ),
        ),
      ],
    ),
  );
}
