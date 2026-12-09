import 'dart:async';

import 'package:flutter/material.dart';

import 'learning/voice_guide.dart';

class WelcomePage extends StatefulWidget {
  const WelcomePage({
    required this.voiceGuide,
    required this.onContinue,
    required this.readAloud,
    required this.automaticGreeting,
    super.key,
  });

  final VoiceGuide voiceGuide;
  final VoidCallback onContinue;
  final bool readAloud;
  final bool automaticGreeting;

  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage> {
  static const _tagline = 'Belajar seru, tumbuh bersama!';

  @override
  void initState() {
    super.initState();
    if (widget.readAloud && widget.automaticGreeting) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(widget.voiceGuide.speak('Halo, teman belajar! $_tagline'));
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              MediaQuery.sizeOf(context).width < 420 ? 18 : 24,
              20,
              MediaQuery.sizeOf(context).width < 420 ? 18 : 24,
              28,
            ),
            child: Column(
              children: [
                const SizedBox(height: 12),
                Text(
                  'EquiLearn',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 26),
                Container(
                  width: MediaQuery.sizeOf(context).width < 420 ? 142 : 178,
                  height: MediaQuery.sizeOf(context).width < 420 ? 142 : 178,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF8E8).withValues(alpha: .94),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 5),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x223F6D42),
                        blurRadius: 16,
                        offset: Offset(0, 7),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      '📚',
                      style: TextStyle(
                        fontSize: MediaQuery.sizeOf(context).width < 420
                            ? 68
                            : 84,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  _tagline,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: const Color(0xFFB74E32),
                    fontSize: MediaQuery.sizeOf(context).width < 420 ? 27 : 32,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Jelajahi cerita, angka, alam, dan banyak hal baru bersama Nara.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: const Color(0xFF384A3D),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 24),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 10,
                  runSpacing: 10,
                  children: const [
                    _WelcomeBadge(
                      icon: Icons.menu_book_rounded,
                      label: 'Materi seru',
                    ),
                    _WelcomeBadge(
                      icon: Icons.record_voice_over_rounded,
                      label: 'Panduan suara',
                    ),
                    _WelcomeBadge(
                      icon: Icons.accessibility_new_rounded,
                      label: 'Belajar nyaman',
                    ),
                  ],
                ),
                const SizedBox(height: 30),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: FilledButton.icon(
                    onPressed: () {
                      if (widget.readAloud) {
                        widget.voiceGuide.speakFromUserGesture(
                          'Halo, teman belajar! $_tagline',
                        );
                      }
                      widget.onContinue();
                    },
                    icon: const Icon(Icons.arrow_forward_rounded),
                    label: const Text('Ayo mulai belajar'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(62),
                      backgroundColor: const Color(0xFF145B50),
                      foregroundColor: Colors.white,
                      textStyle: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: () => unawaited(
                    widget.voiceGuide.speak('Halo, teman belajar! $_tagline'),
                  ),
                  icon: const Icon(Icons.volume_up_outlined),
                  label: const Text('Dengarkan sapaan Nara'),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _WelcomeBadge extends StatelessWidget {
  const _WelcomeBadge({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Chip(
    avatar: Icon(icon, size: 18, color: const Color(0xFF145B50)),
    label: Text(label),
    backgroundColor: const Color(0xFFFFFBF4),
    side: BorderSide.none,
  );
}
