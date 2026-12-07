import 'dart:async';

import 'package:flutter/material.dart';

import 'learning_preferences.dart';
import 'voice_guide.dart';

class LearningPreferencesPage extends StatelessWidget {
  const LearningPreferencesPage({
    required this.preferences,
    required this.voiceGuide,
    super.key,
  });

  final LearningPreferencesController preferences;
  final VoiceGuide voiceGuide;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: IconButton(
        tooltip: 'Kembali',
        onPressed: () => Navigator.of(context).pop(),
        icon: const Icon(Icons.arrow_back_rounded),
      ),
      title: const Text('Cara Belajar'),
    ),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: ListenableBuilder(
            listenable: preferences,
            builder: (context, _) => ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              children: [
                Text(
                  'Mode belajar dengan suara',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                Text(
                  'Suara, langkah demi langkah, tombol besar, dan kontras tinggi aktif sejak awal. Suara Bahasa Indonesia pada perangkat diperlukan untuk membacakan petunjuk.',
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const SizedBox(height: 24),
                _PreferenceGroup(
                  title: 'Untuk membaca dan melihat',
                  children: [
                    _VoicePicker(
                      preferences: preferences,
                      voiceGuide: voiceGuide,
                    ),
                    _PreferenceTile(
                      icon: Icons.volume_up_outlined,
                      title: 'Bacakan materi dengan suara',
                      subtitle: 'Membacakan materi, soal, dan petunjuk secara otomatis.',
                      value: preferences.readAloud,
                      onChanged: (value) => preferences.setEnabled(
                        LearningSupport.readAloud,
                        value,
                      ),
                    ),
                    _PreferenceTile(
                      icon: Icons.waving_hand_outlined,
                      title: 'Sapaan Nara saat aplikasi dibuka',
                      subtitle: 'Nara menyapa dan menanyakan pilihanmu. Mikrofon meminta izin saat dibutuhkan.',
                      value: preferences.automaticGreeting,
                      onChanged: (value) => preferences.setEnabled(
                        LearningSupport.automaticGreeting,
                        value,
                      ),
                    ),
                    _PreferenceTile(
                      icon: Icons.text_fields_rounded,
                      title: 'Tulisan lebih besar',
                      subtitle: 'Memperbesar teks di seluruh aplikasi.',
                      value: preferences.largeText,
                      onChanged: (value) => preferences.setEnabled(
                        LearningSupport.largeText,
                        value,
                      ),
                    ),
                    _PreferenceTile(
                      icon: Icons.contrast_rounded,
                      title: 'Kontras lebih tinggi',
                      subtitle: 'Membuat warna teks dan latar lebih tegas.',
                      value: preferences.highContrast,
                      onChanged: (value) => preferences.setEnabled(
                        LearningSupport.highContrast,
                        value,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                _PreferenceGroup(
                  title: 'Untuk mengikuti kegiatan',
                  children: [
                    _PreferenceTile(
                      icon: Icons.touch_app_outlined,
                      title: 'Tombol lebih besar',
                      subtitle:
                          'Memperbesar area sentuh agar lebih mudah dipilih.',
                      value: preferences.largeTargets,
                      onChanged: (value) => preferences.setEnabled(
                        LearningSupport.largeTargets,
                        value,
                      ),
                    ),
                    _PreferenceTile(
                      icon: Icons.format_list_numbered_rounded,
                      title: 'Belajar langkah demi langkah',
                      subtitle: 'Menampilkan satu bagian materi sebelum melanjutkan ke bagian berikutnya.',
                      value: preferences.stepByStep,
                      onChanged: (value) => preferences.setEnabled(
                        LearningSupport.stepByStep,
                        value,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                _InfoCard(
                  icon: Icons.closed_caption_outlined,
                  title: 'Materi dalam bentuk teks',
                  message: 'Semua instruksi dan ringkasan video saat ini tersedia sebagai teks. Video yang dapat diputar dan takarir video belum tersedia.',
                ),
                const SizedBox(height: 12),
                _InfoCard(
                  icon: Icons.chat_bubble_outline_rounded,
                  title: 'Belajar dipandu suara',
                  message: 'Petunjuk dan materi dibacakan. Pada latihan modul kamu bisa memilih jawaban lewat suara atau tombol. Asesmen dijawab dengan memilih tombol di layar.',
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _PreferenceGroup extends StatelessWidget {
  const _PreferenceGroup({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          ...children,
        ],
      ),
    ),
  );
}

class _VoicePicker extends StatefulWidget {
  const _VoicePicker({required this.preferences, required this.voiceGuide});
  final LearningPreferencesController preferences;
  final VoiceGuide voiceGuide;

  @override
  State<_VoicePicker> createState() => _VoicePickerState();
}

class _VoicePickerState extends State<_VoicePicker> {
  late Future<List<Map<String, String>>> _voicesFuture;

  @override
  void initState() {
    super.initState();
    _voicesFuture = widget.voiceGuide.availableIndonesianVoices();
  }

  void _refreshVoices() {
    setState(() {
      _voicesFuture = widget.voiceGuide.availableIndonesianVoices(
        refresh: true,
      );
    });
  }

  @override
  Widget build(BuildContext context) =>
      FutureBuilder<List<Map<String, String>>>(
        future: _voicesFuture,
        builder: (context, snapshot) {
          final voices = snapshot.data ?? const <Map<String, String>>[];
          final names = voices
              .map((voice) => voice['name'] ?? '')
              .where((name) => name.isNotEmpty)
              .toSet()
              .toList();
          if (snapshot.connectionState != ConnectionState.done) {
            return const ListTile(
              leading: Icon(Icons.record_voice_over_rounded),
              title: Text('Memeriksa suara perangkat…'),
            );
          }
          if (names.isEmpty) {
            return ListTile(
              leading: const Icon(Icons.record_voice_over_rounded),
              title: const Text('Pilihan suara Nara'),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Belum ada suara perangkat yang terdeteksi. Coba cari lagi atau gunakan suara bawaan berbahasa Indonesia.',
                  ),
                  TextButton.icon(
                    onPressed: _refreshVoices,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Coba cari suara lagi'),
                  ),
                ],
              ),
            );
          }
          final selected = names.contains(widget.preferences.voiceName)
              ? widget.preferences.voiceName
              : names.first;
          return ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.record_voice_over_rounded, size: 28),
            title: const Text('Suara Nara'),
            subtitle: DropdownButton<String>(
              isExpanded: true,
              value: selected,
              items: [
                for (final name in names)
                  DropdownMenuItem(
                    value: name,
                    child: Text(name, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (name) {
                if (name == null) return;
                final voice = voices.firstWhere(
                  (voice) => voice['name'] == name,
                );
                unawaited(() async {
                  await widget.voiceGuide.selectVoice(voice);
                  await widget.preferences.setVoiceName(name);
                  await widget.voiceGuide.speak(
                    'Halo! Aku Nara, teman belajar EquiLearn. Senang belajar bersamamu.',
                  );
                }());
              },
            ),
          );
        },
      );
}

class _PreferenceTile extends StatelessWidget {
  const _PreferenceTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => SwitchListTile.adaptive(
    contentPadding: EdgeInsets.zero,
    secondary: Icon(icon, size: 28),
    title: Text(title),
    subtitle: Text(subtitle),
    value: value,
    onChanged: onChanged,
  );
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(message),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
