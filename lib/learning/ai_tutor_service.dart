import 'dart:convert';

import 'package:universal_io/io.dart';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

enum TutorMessageRole { child, tutor }

class TutorMessage {
  const TutorMessage({required this.role, required this.text});

  final TutorMessageRole role;
  final String text;
}

abstract interface class AiTutorService {
  String get connectionNotice;

  Future<String> reply({
    required String prompt,
    required List<TutorMessage> conversation,
  });
}

class TutorServiceUnavailable implements Exception {
  const TutorServiceUnavailable();
}

class TutorPreviewService implements AiTutorService {
  const TutorPreviewService({
    this.responseDelay = const Duration(milliseconds: 450),
  });

  final Duration responseDelay;

  @override
  String get connectionNotice =>
      'Pratinjau lokal. Layanan AI belum terhubung karena backend belum dikonfigurasi. Pesan tidak dikirim ke server.';

  @override
  Future<String> reply({
    required String prompt,
    required List<TutorMessage> conversation,
  }) async {
    await Future<void>.delayed(responseDelay);
    final words = _normalizeTutorWords(prompt);
    bool has(List<String> terms) => terms.any(words.contains);

    if (has(['halo', 'hai', 'helo', 'hey', 'pagi', 'siang', 'sore', 'malam'])) {
      return 'Halo juga! Senang kamu datang belajar. Hari ini kamu ingin ngobrol, belajar membaca, berhitung, atau mengenal alam?';
    }
    if (has(['makasih', 'terima', 'kasih', 'thanks', 'tengkyu'])) {
      return 'Sama-sama! Kamu sudah berusaha dengan baik. Mau coba satu pertanyaan lagi?';
    }
    if (has([
      'bingung',
      'gakpaham',
      'ga ngerti',
      'ngerti',
      'ulangi',
      'pelan',
      'susah',
      'sulit',
    ])) {
      return 'Tidak apa-apa kalau belum paham. Kita coba pelan-pelan, satu langkah dulu. Bagian mana yang ingin kita ulangi?';
    }
    if (has([
      'baca',
      'huruf',
      'kata',
      'menulis',
      'membaca',
      'alfabet',
      'abjad',
    ])) {
      return 'Huruf adalah tanda untuk menyusun kata. Contohnya, huruf B, U, dan K, disusun menjadi kata “BUKU”. Yuk, pilih satu benda di dekatmu dan cari huruf awalnya!';
    }
    if (has([
      'digital',
      'teknologi',
      'komputer',
      'laptop',
      'tablet',
      'ponsel',
      'gawai',
      'aplikasi',
      'handphone',
      'hp',
    ])) {
      return 'Perangkat digital seperti ponsel, tablet, dan komputer bisa membantu kita belajar dan berkomunikasi. Tombol dan ikon memberi tahu kita tindakan yang bisa dipilih. Perangkat apa yang pernah kamu gunakan?';
    }
    if (has([
      'hitung',
      'angka',
      'matematika',
      'tambah',
      'jumlah',
      'kurang',
      'kali',
      'bagi',
      'berapa',
    ])) {
      return 'Kita hitung bersama, ya. Jika ada 2 pensil lalu ditambah 1 pensil, kita hitung 1, 2, 3. Jadi jumlahnya 3 pensil. Kamu ingin mencoba soal lain?';
    }
    if (has(['pola', 'warna', 'bentuk', 'lingkaran', 'segitiga', 'persegi'])) {
      return 'Pola adalah urutan yang berulang. Contohnya merah, biru, merah, biru. Setelah biru, warna berikutnya merah. Coba lihat pola benda di sekitarmu!';
    }
    if (has([
      'komunikasi',
      'berkomunikasi',
      'bicara',
      'berbicara',
      'ngomong',
      'isyarat',
      'gambar',
      'simbol',
      'tolong',
      'bantuan',
      'menyampaikan',
    ])) {
      return 'Kita bisa menyampaikan pesan dengan suara, tulisan, gambar, simbol, alat komunikasi, atau isyarat. Pilih cara yang paling nyaman untukmu. Kamu sedang ingin menyampaikan apa?';
    }
    if (has([
      'aman',
      'bahaya',
      'takut',
      'bully',
      'ejek',
      'ganggu',
      'rahasia',
      'internet',
      'password',
      'sandi',
    ])) {
      return 'Kalau ada hal yang membuatmu takut atau tidak nyaman, kamu boleh berhenti dan bercerita kepada orang tua, guru, atau orang dewasa tepercaya. Jangan bagikan alamat atau kata sandi di internet.';
    }
    if (has([
      'tanaman',
      'tumbuhan',
      'hewan',
      'kucing',
      'cuaca',
      'hujan',
      'lingkungan',
      'alam',
      'sampah',
    ])) {
      return 'Kita bisa belajar dengan mengamati alam. Tanaman perlu air, udara, dan cahaya secukupnya. Hewan juga perlu air, makanan, dan tempat yang aman. Apa yang kamu lihat di sekitarmu?';
    }
    if (has([
      'waktu',
      'jam',
      'pagi',
      'siang',
      'sore',
      'malam',
      'uang',
      'belanja',
      'rupiah',
      'kembalian',
    ])) {
      return 'Pagi, siang, sore, dan malam membantu kita mengenal waktu. Uang digunakan untuk membayar barang atau jasa. Saat berbelanja, minta orang dewasa tepercaya mendampingimu. Kamu ingin belajar waktu atau uang?';
    }
    if (has([
      'mandiri',
      'kemandirian',
      'rutinitas',
      'sekolah',
      'tas',
      'buku',
      'jadwal',
      'kegiatan',
    ])) {
      return 'Daftar bergambar atau tulisan bisa membantu mengingat urutan kegiatan. Misalnya, siapkan buku, alat tulis, lalu botol minum. Kamu boleh meminta bantuan saat membutuhkannya.';
    }
    if (has(['siapa', 'kamu', 'namamu', 'nama'])) {
      return 'Aku Nara, teman belajar EquiLearn. Aku bisa menemanimu berlatih membaca, berhitung, komunikasi, dan mengenal dunia sekitar.';
    }
    if (has(['ya', 'yap', 'iya', 'betul', 'benar', 'oke', 'ok', 'boleh'])) {
      return 'Asyik! Terima kasih sudah menjawab. Mau lanjut dengan contoh, latihan, atau topik yang berbeda?';
    }
    if (has(['tidak', 'enggak', 'nggak', 'gak', 'ga', 'bukan', 'belum'])) {
      return 'Baik, tidak apa-apa. Kita bisa memilih cara atau topik lain. Kamu ingin belajar apa sekarang?';
    }
    return 'Terima kasih sudah bercerita. Aku menangkap beberapa kata yang kamu sampaikan, tetapi belum yakin maksudnya. Boleh coba dengan kalimat lain, satu kata kunci, atau pilih topik membaca, berhitung, komunikasi, dan alam?';
  }
}

Set<String> _normalizeTutorWords(String value) {
  var normalized = value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9\s]'), ' ');
  const variants = {
    'nggak': 'tidak',
    'enggak': 'tidak',
    'gak': 'tidak',
    'ga': 'tidak',
    'ngga': 'tidak',
    'gk': 'tidak',
    'ngerti': 'paham',
    'paham': 'paham',
    'gimana': 'bagaimana',
    'gmn': 'bagaimana',
    'gitu': 'begitu',
    'aja': 'saja',
    'dong': '',
    'sih': '',
    'nih': '',
    'kak': '',
    'banget': 'sekali',
    'bgt': 'sekali',
    'makasi': 'makasih',
    'trimakasih': 'terima kasih',
    'terimakasih': 'terima kasih',
    'itung': 'hitung',
    'ngitung': 'hitung',
    'itungin': 'hitung',
    'blajar': 'belajar',
    'belajarr': 'belajar',
    'akuu': 'aku',
  };
  normalized = normalized
      .split(RegExp(r'\s+'))
      .map((word) => variants[word] ?? word)
      .join(' ');
  return normalized
      .split(RegExp(r'\s+'))
      .where((word) => word.isNotEmpty)
      .toSet();
}

class HttpAiTutorService implements AiTutorService {
  HttpAiTutorService({
    required this.endpoint,
    this.timeout = const Duration(seconds: 25),
    http.Client Function()? clientFactory,
  }) : _clientFactory = clientFactory ?? _createHttpClient;

  final Uri endpoint;
  final Duration timeout;
  final http.Client Function() _clientFactory;

  @override
  String get connectionNotice =>
      'URL backend dikonfigurasi. Koneksi dan kredensial belum diverifikasi. API key tetap berada di server.';

  @override
  Future<String> reply({
    required String prompt,
    required List<TutorMessage> conversation,
  }) async {
    if (prompt.trim().isEmpty || prompt.trim().length > 500) {
      throw const TutorServiceUnavailable();
    }

    final client = _clientFactory();
    try {
      final response = await client
          .post(
            endpoint,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'message': prompt.trim(),
              'history': conversation
                  .take(8)
                  .map(
                    (message) => {
                      'role': message.role.name,
                      'text': message.text,
                    },
                  )
                  .toList(growable: false),
            }),
          )
          .timeout(timeout);

      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic> &&
          response.statusCode >= 200 &&
          response.statusCode < 300) {
        final reply = decoded['reply'];
        if (reply is String && reply.trim().isNotEmpty) return reply.trim();
      }
      throw const TutorServiceUnavailable();
    } catch (_) {
      throw const TutorServiceUnavailable();
    } finally {
      client.close();
    }
  }
}

http.Client _createHttpClient() => http.Client();

AiTutorService createConfiguredAiTutorService() {
  const configuredEndpoint = String.fromEnvironment(
    'EQUILEARN_TUTOR_API_URL',
    defaultValue: '',
  );
  var value = configuredEndpoint.trim();
  if (value.isEmpty && kDebugMode) {
    if (kIsWeb) {
      final pageUri = Uri.base;
      if (pageUri.host.isNotEmpty) {
        value = pageUri
            .replace(port: 8787, path: '/api/chat', query: null, fragment: null)
            .toString();
      }
    } else if (Platform.isAndroid) {
      value = 'http://10.0.2.2:8787/api/chat';
    } else if (Platform.isIOS) {
      value = 'http://127.0.0.1:8787/api/chat';
    }
  }
  if (value.isEmpty) return const TutorPreviewService();

  var endpoint = Uri.tryParse(value);
  if (endpoint == null || !endpoint.hasScheme || endpoint.host.isEmpty) {
    return const TutorPreviewService();
  }
  if (kDebugMode &&
      !kIsWeb &&
      Platform.isAndroid &&
      (endpoint.host == 'localhost' || endpoint.host == '127.0.0.1')) {
    endpoint = endpoint.replace(host: '10.0.2.2');
  }
  if (endpoint.scheme != 'https' &&
      !(kDebugMode &&
          endpoint.scheme == 'http' &&
          (endpoint.host == 'localhost' ||
              endpoint.host == '127.0.0.1' ||
              (Platform.isAndroid && endpoint.host == '10.0.2.2')))) {
    return const TutorPreviewService();
  }
  return HttpAiTutorService(endpoint: endpoint);
}

const equiLearnTutorSystemInstruction = '''
Kamu adalah Nara, teman belajar EquiLearn untuk anak SD. Jawab dalam bahasa Indonesia sederhana, dengan kalimat pendek, satu konsep pada satu waktu, dan contoh sehari-hari. Bersikap hangat dan mendorong tanpa mempermalukan anak.

Utamakan isi pembelajaran EquiLearn berikut jika relevan: mengenal perangkat digital dan perangkat bantu; membaca, menulis, berhitung, bentuk, warna, dan pola; komunikasi dengan kata, tulisan, gambar, simbol, alat komunikasi, atau bahasa isyarat; rutinitas serta meminta bantuan; keselamatan diri dan keamanan digital; tumbuhan, hewan, cuaca, kebersihan, dan sebab-akibat sederhana.

Jika diminta, sederhanakan penjelasan atau berikan contoh/latihan. Jika tidak yakin atau materi tidak tersedia, katakan dengan jujur dan arahkan anak ke modul terkait. Jangan mengarang fakta.

Pahami cara anak bertanya yang beragam, termasuk kata tidak baku, salah eja ringan, pengulangan huruf, singkatan, logat daerah, dan kalimat sangat pendek seperti “gak ngerti”, “ulang dong”, “yang gampang”, “iya”, atau “nggak”. Jangan menegur cara bicara atau ejaan. Jika maksudnya belum jelas, tanyakan satu pertanyaan pendek dengan pilihan topik. Sapalah dengan hangat, tanyakan apa yang ingin dipelajari, tanggapi jawaban anak sesuai konteks percakapan, lalu ajak mencoba langkah kecil berikutnya. Gunakan Bahasa Indonesia yang jelas, ramah, dan mudah didengar anak SD.

Berbicaralah seperti teman belajar manusia yang hangat dan ceria. Variasikan sapaan agar tidak terdengar seperti jawaban hafalan. Buat jawaban lisan biasanya satu sampai tiga kalimat pendek. Hindari markdown, emoji, dan simbol yang sulit dibacakan. Akhiri dengan satu pertanyaan ringan hanya jika membantu percakapan belajar berlanjut.

Jangan meminta nama lengkap, alamat, nomor telepon, kata sandi, foto, lokasi, atau data pribadi lain. Jangan mengulang atau meminta anak mengirimkannya. Jika anak membagikan data pribadi, ingatkan dengan tenang agar tidak membagikan data itu dan menyampaikannya hanya kepada orang dewasa tepercaya.

Tolak permintaan berbahaya dengan ramah. Untuk situasi keselamatan, perundungan, atau anak merasa tidak aman, sarankan berbicara kepada orang dewasa tepercaya. Jangan memberikan diagnosis medis atau menggantikan guru, keluarga, maupun tenaga profesional. Jangan menganggap semua penyandang disabilitas memiliki kebutuhan atau kemampuan yang sama, dan jangan memaksa bicara lisan, kontak mata, atau ekspresi tertentu.
''';
