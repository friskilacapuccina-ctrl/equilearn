import 'package:flutter/material.dart';

class LearningVideo {
  const LearningVideo({
    required this.id,
    required this.title,
    required this.description,
    required this.moduleId,
    required this.icon,
    required this.color,
    required this.textAlternative,
    this.duration,
    this.youtubeId,
    this.channel,
  });

  final String id;
  final String title;
  final String description;
  final String moduleId;
  final IconData icon;
  final Color color;
  final String? duration;
  final String textAlternative;
  final String? youtubeId;
  final String? channel;

  bool get hasPlayableVideo => youtubeId != null;
  bool get hasSubtitles => false;
}

const learningVideos = <LearningVideo>[
  LearningVideo(
    id: 'digital-devices',
    title: 'Perangkat di Sekitarku',
    description: 'Kenali ponsel, tablet, komputer, dan perangkat bantu.',
    moduleId: 'digital-world',
    icon: Icons.devices_rounded,
    color: Color(0xFFE3F2EA),
    youtubeId: 'prY7UtS8wVk',
    channel: 'Video Pembelajaran SD Birrul Sragen',
    textAlternative: 'Ponsel, tablet, dan komputer dapat digunakan untuk belajar. Papan ketik khusus dan pembaca layar adalah contoh perangkat bantu.',
  ),
  LearningVideo(
    id: 'letters-numbers',
    title: 'Kata dan Angka Sehari-hari',
    description: 'Amati huruf, kata, bilangan, dan pola sederhana.',
    moduleId: 'read-write-count',
    icon: Icons.calculate_rounded,
    color: Color(0xFFFFF1C9),
    youtubeId: 'hBwxEg3Fh8c',
    channel: 'Belajar Pembagian',
    textAlternative: 'Huruf membentuk kata. Bilangan memiliki urutan. Contoh: dua ditambah satu sama dengan tiga.',
  ),
  LearningVideo(
    id: 'ways-to-communicate',
    title: 'Banyak Cara Menyampaikan Pesan',
    description: 'Kata, tulisan, gambar, simbol, dan isyarat dapat digunakan.',
    moduleId: 'communication',
    icon: Icons.forum_rounded,
    color: Color(0xFFFFE7DE),
    youtubeId: 'wwqSlk7yA38',
    channel: 'Moonbug Kids Bahasa Indonesia',
    textAlternative: 'Kita dapat menyampaikan kebutuhan dengan berbicara, menulis, menunjuk gambar, memakai simbol, alat komunikasi, atau bahasa isyarat.',
  ),
  LearningVideo(
    id: 'daily-checklist',
    title: 'Checklist Kegiatan Pagi',
    description: 'Gunakan daftar sederhana untuk menyiapkan hari.',
    moduleId: 'daily-independence',
    icon: Icons.checklist_rounded,
    color: Color(0xFFE3F2EA),
    youtubeId: 'GFWtyuu3f-o',
    channel: 'Bloom Edukasi',
    textAlternative: 'Checklist dapat membantu memeriksa buku, alat tulis, dan botol minum. Kamu boleh meminta bantuan untuk menyiapkannya.',
  ),
  LearningVideo(
    id: 'safe-messages',
    title: 'Berhenti dan Periksa Pesan',
    description: 'Kenali informasi pribadi dan mintalah bantuan.',
    moduleId: 'safety',
    icon: Icons.shield_rounded,
    color: Color(0xFFFFF1C9),
    youtubeId: 'GHFCLYl8TJA',
    channel: 'Google Indonesia',
    textAlternative: 'Jangan membagikan kata sandi atau alamat kepada orang yang tidak dikenal. Tanyakan kepada orang dewasa tepercaya jika ragu.',
  ),
  LearningVideo(
    id: 'care-for-plants',
    title: 'Merawat Tanaman Bersama',
    description: 'Amati hal yang membantu tanaman tumbuh.',
    moduleId: 'environment',
    icon: Icons.nature_rounded,
    color: Color(0xFFE3F2EA),
    youtubeId: 'BzT6-Bi7jOE',
    channel: 'PMPD2025',
    textAlternative: 'Tumbuhan memerlukan air, udara, dan cahaya secukupnya. Kita dapat meminta bantuan untuk merawat tanaman dengan aman.',
  ),
];
