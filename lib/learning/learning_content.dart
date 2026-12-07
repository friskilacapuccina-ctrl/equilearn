import 'package:flutter/material.dart';

class LearningSection {
  const LearningSection({
    required this.heading,
    required this.body,
    required this.example,
  });

  final String heading;
  final String body;
  final String example;
}

class LearningActivity {
  const LearningActivity({
    required this.title,
    required this.instruction,
    required this.options,
    required this.correctIndex,
    required this.feedback,
  });

  final String title;
  final String instruction;
  final List<String> options;
  final int correctIndex;
  final String feedback;
}

class QuizQuestion {
  const QuizQuestion({
    required this.prompt,
    required this.options,
    required this.correctIndex,
    required this.explanation,
  });

  final String prompt;
  final List<String> options;
  final int correctIndex;
  final String explanation;
}

class LearningModule {
  const LearningModule({
    required this.id,
    required this.title,
    required this.summary,
    required this.icon,
    required this.color,
    required this.accessibleIllustrationDescription,
    required this.objectives,
    required this.sections,
    required this.activity,
    required this.questions,
  });

  final String id;
  final String title;
  final String summary;
  final IconData icon;
  final Color color;
  final String accessibleIllustrationDescription;
  final List<String> objectives;
  final List<LearningSection> sections;
  final LearningActivity activity;
  final List<QuizQuestion> questions;
}

const learningModules = <LearningModule>[
  LearningModule(
    id: 'digital-world',
    title: 'Aku Mengenal Dunia Digital',
    summary: 'Kenali perangkat, ikon, tombol, dan aplikasi belajar.',
    icon: Icons.devices_rounded,
    color: Color(0xFFE3F2EA),
    accessibleIllustrationDescription: 'Ilustrasi ponsel, tablet, komputer, dan perangkat bantu yang digunakan untuk belajar.',
    objectives: [
      'Mengenali beberapa perangkat digital dan kegunaannya.',
      'Menemukan ikon, tombol, dan menu sederhana.',
      'Memilih cara belajar yang terasa nyaman, termasuk memakai perangkat bantu.',
    ],
    sections: [
      LearningSection(
        heading: 'Perangkat digital membantu kita',
        body: 'Ponsel, tablet, dan komputer dapat digunakan untuk belajar, menggambar, membaca, dan berkomunikasi. Perangkat bantu, seperti papan ketik khusus atau pembaca layar, juga membantu seseorang menggunakan perangkat dengan caranya sendiri.',
        example: 'Kamu dapat membaca cerita di tablet atau mendengarkan teks dengan pembaca layar.',
      ),
      LearningSection(
        heading: 'Ikon, tombol, dan menu',
        body: 'Ikon adalah gambar kecil yang membantu kita mengenali perintah. Tombol menjalankan suatu tindakan. Menu berisi beberapa pilihan. Ikon kaca pembesar sering dipakai untuk mencari atau memperbesar tampilan.',
        example: 'Untuk mencari cerita, pilih tombol pencarian yang bergambar kaca pembesar.',
      ),
      LearningSection(
        heading: 'Suara dan aplikasi belajar',
        body: 'Speaker mengeluarkan suara. Mikrofon menangkap suara. Aplikasi adalah program yang membantu kita melakukan kegiatan tertentu. Kamu boleh memakai teks, suara, sentuhan, papan ketik, atau perangkat bantu yang tersedia.',
        example: 'Aplikasi membaca dapat menampilkan kata sekaligus membacakannya melalui speaker.',
      ),
    ],
    activity: LearningActivity(
      title: 'Pilih perangkat yang membantu mendengar bacaan',
      instruction: 'Sebuah cerita dibacakan oleh aplikasi. Perangkat mana yang dapat mengeluarkan suara?',
      options: ['Speaker atau earphone', 'Kamera', 'Kabel pengisi daya'],
      correctIndex: 0,
      feedback: 'Speaker atau earphone mengeluarkan suara. Kamu juga dapat membaca teksnya jika itu lebih nyaman.',
    ),
    questions: [
      QuizQuestion(
        prompt: 'Perangkat mana yang dapat dipakai untuk belajar membaca?',
        options: ['Tablet', 'Sendok', 'Bantal'],
        correctIndex: 0,
        explanation: 'Tablet dapat membuka aplikasi dan bahan bacaan.',
      ),
      QuizQuestion(
        prompt: 'Ikon kaca pembesar biasanya membantu kita untuk apa?',
        options: [
          'Mencari atau memperbesar',
          'Mematikan lampu kamar',
          'Menghapus meja',
        ],
        correctIndex: 0,
        explanation: 'Kaca pembesar sering dipakai untuk mencari atau memperbesar tampilan.',
      ),
      QuizQuestion(
        prompt: 'Apa kegunaan speaker pada perangkat?',
        options: [
          'Mengeluarkan suara',
          'Mengetik huruf',
          'Mengisi daya baterai',
        ],
        correctIndex: 0,
        explanation: 'Speaker membantu kita mendengar suara dari perangkat.',
      ),
      QuizQuestion(
        prompt: 'Apa yang dapat dilakukan saat membuka aplikasi belajar?',
        options: [
          'Membaca atau mendengarkan materi',
          'Menyimpan makanan',
          'Menyiram tanaman',
        ],
        correctIndex: 0,
        explanation: 'Aplikasi belajar dapat berisi materi dalam bentuk teks atau suara.',
      ),
      QuizQuestion(
        prompt: 'Papan ketik khusus atau pembaca layar adalah contoh apa?',
        options: ['Perangkat bantu', 'Alat olahraga', 'Alat makan'],
        correctIndex: 0,
        explanation: 'Perangkat bantu membuat penggunaan teknologi lebih sesuai bagi penggunanya.',
      ),
    ],
  ),
  LearningModule(
    id: 'read-write-count',
    title: 'Asyik Membaca, Menulis, dan Berhitung',
    summary: 'Belajar kata, angka, bentuk, warna, dan pola sederhana.',
    icon: Icons.calculate_rounded,
    color: Color(0xFFFFF1C9),
    accessibleIllustrationDescription: 'Ilustrasi kartu huruf, angka, bentuk, dan warna untuk kegiatan membaca dan berhitung.',
    objectives: [
      'Mengenali huruf dan kata yang sering dijumpai.',
      'Menyusun urutan bilangan dan menghitung benda.',
      'Menemukan bentuk, warna, dan pola sederhana.',
    ],
    sections: [
      LearningSection(
        heading: 'Huruf menjadi kata',
        body: 'Huruf dapat disusun menjadi kata. Kata membantu kita menyebut benda, orang, atau kegiatan. Kita dapat membaca dengan suara, dalam hati, memakai huruf besar, atau mendengarkan bacaan.',
        example: 'Kata BUKU terdiri dari huruf B, U, K, dan U.',
      ),
      LearningSection(
        heading: 'Angka dan hitungan',
        body: 'Bilangan memiliki urutan. Penjumlahan menggabungkan jumlah. Pengurangan mengambil sebagian dari jumlah. Benda nyata, gambar, jari, atau alat hitung boleh digunakan untuk membantu.',
        example:
            'Ada 2 apel di meja. Ibu memberi 1 apel lagi. Sekarang ada 3 apel.',
      ),
      LearningSection(
        heading: 'Bentuk, warna, dan pola',
        body: 'Benda dapat dikelompokkan menurut bentuk, warna, atau ciri lainnya. Pola adalah urutan yang berulang. Kita dapat melihat, menyentuh benda, atau membaca namanya.',
        example:
            'Pola merah, biru, merah, biru akan dilanjutkan dengan warna biru.',
      ),
    ],
    activity: LearningActivity(
      title: 'Lanjutkan pola warna',
      instruction: 'Urutannya merah, biru, merah. Warna apa yang berikutnya?',
      options: ['Biru', 'Hijau', 'Merah'],
      correctIndex: 0,
      feedback:
          'Pola merah dan biru bergantian, jadi setelah merah adalah biru.',
    ),
    questions: [
      QuizQuestion(
        prompt: 'Huruf apa yang memulai kata “mata”?',
        options: ['M', 'S', 'T'],
        correctIndex: 0,
        explanation: 'Kata “mata” dimulai dengan huruf M.',
      ),
      QuizQuestion(
        prompt: 'Angka setelah 4 adalah berapa?',
        options: ['5', '3', '7'],
        correctIndex: 0,
        explanation: 'Urutannya adalah 3, 4, lalu 5.',
      ),
      QuizQuestion(
        prompt: 'Ada 2 pensil. Kamu mendapat 1 pensil lagi. Berapa jumlahnya?',
        options: ['3', '1', '4'],
        correctIndex: 0,
        explanation: 'Dua ditambah satu sama dengan tiga.',
      ),
      QuizQuestion(
        prompt: 'Ada 5 biskuit dan 2 dimakan. Berapa yang tersisa?',
        options: ['3', '7', '2'],
        correctIndex: 0,
        explanation: 'Lima dikurangi dua sama dengan tiga.',
      ),
      QuizQuestion(
        prompt: 'Pola merah, biru, merah, biru. Warna berikutnya adalah?',
        options: ['Merah', 'Biru', 'Kuning'],
        correctIndex: 0,
        explanation: 'Pola bergantian, jadi setelah biru adalah merah.',
      ),
    ],
  ),
  LearningModule(
    id: 'communication',
    title: 'Aku Bisa Berkomunikasi',
    summary: 'Sampaikan kebutuhan dengan cara yang paling nyaman.',
    icon: Icons.forum_rounded,
    color: Color(0xFFFFE7DE),
    accessibleIllustrationDescription: 'Ilustrasi kartu kata, gambar, simbol, tulisan, dan isyarat untuk menyampaikan pesan.',
    objectives: [
      'Mengenali beberapa emosi dan kebutuhan.',
      'Meminta bantuan dengan kata, tulisan, gambar, simbol, atau isyarat.',
      'Berkomunikasi bergiliran dengan cara yang nyaman bagi setiap orang.',
    ],
    sections: [
      LearningSection(
        heading: 'Perasaan dan kebutuhan',
        body: 'Kita dapat merasa senang, sedih, lelah, bingung, atau memiliki perasaan lain. Semua perasaan boleh dirasakan. Kita dapat memilih cara untuk menyampaikan apa yang dibutuhkan.',
        example: 'Saat lelah, kamu dapat menunjukkan kartu “istirahat” atau menuliskannya.',
      ),
      LearningSection(
        heading: 'Banyak cara menyampaikan pesan',
        body: 'Pesan dapat disampaikan dengan kata, tulisan, gambar, simbol, alat komunikasi, atau bahasa isyarat. Tidak semua orang menggunakan suara untuk berbicara, dan setiap cara komunikasi patut dihargai.',
        example:
            'Kamu dapat memberikan kartu bergambar air untuk meminta minum.',
      ),
      LearningSection(
        heading: 'Mendengarkan dan bergiliran',
        body: 'Saat berkomunikasi, kita dapat memberi waktu bagi orang lain untuk menyampaikan pesannya. Kita tidak harus menatap mata atau menunjukkan ekspresi tertentu. Yang penting, pesan dan kebutuhan dihargai.',
        example: 'Temanmu menunjuk gambar. Beri waktu agar ia selesai menyampaikan pilihannya.',
      ),
    ],
    activity: LearningActivity(
      title: 'Pilih cara meminta bantuan',
      instruction: 'Kamu ingin meminta bantuan membuka kotak. Cara mana yang bisa dipakai?',
      options: [
        'Menunjukkan kartu “tolong” atau menulis pesan',
        'Harus berbicara dengan suara keras',
        'Harus menatap mata orang lain',
      ],
      correctIndex: 0,
      feedback: 'Kartu dan tulisan adalah cara berkomunikasi. Kamu juga boleh memakai cara lain yang nyaman.',
    ),
    questions: [
      QuizQuestion(
        prompt: 'Kamu ingin minum. Apa yang dapat kamu lakukan?',
        options: [
          'Menggunakan kata, gambar, tulisan, atau simbol',
          'Menyembunyikan gelas',
          'Menunggu tanpa memberi tahu siapa pun',
        ],
        correctIndex: 0,
        explanation: 'Kebutuhan dapat disampaikan dengan cara komunikasi yang kamu pilih.',
      ),
      QuizQuestion(
        prompt: 'Temanmu sedang menyampaikan pesan dengan kartu. Apa yang baik dilakukan?',
        options: [
          'Memberi waktu dan memperhatikan pesannya',
          'Mengambil kartunya',
          'Menyela terus',
        ],
        correctIndex: 0,
        explanation: 'Memberi waktu membantu teman menyelesaikan pesannya.',
      ),
      QuizQuestion(
        prompt: 'Cara apa yang dapat digunakan untuk meminta bantuan?',
        options: [
          'Tulisan atau gambar',
          'Hanya suara keras',
          'Hanya tatapan mata',
        ],
        correctIndex: 0,
        explanation:
            'Tulisan dan gambar juga dapat menyampaikan pesan dengan jelas.',
      ),
      QuizQuestion(
        prompt: 'Apakah semua anak harus berbicara dengan suara?',
        options: [
          'Tidak, ada banyak cara berkomunikasi',
          'Ya, hanya suara yang boleh',
          'Tidak boleh memakai gambar',
        ],
        correctIndex: 0,
        explanation: 'Orang dapat berkomunikasi dengan suara, tulisan, simbol, gambar, atau isyarat.',
      ),
      QuizQuestion(
        prompt: 'Saat teman berbicara atau memakai alat komunikasi, kita sebaiknya…',
        options: [
          'Menunggu giliran dan menghargai caranya',
          'Memaksanya menatap mata',
          'Memilihkan semua jawabannya',
        ],
        correctIndex: 0,
        explanation:
            'Setiap orang berhak memakai cara komunikasi yang nyaman baginya.',
      ),
    ],
  ),
  LearningModule(
    id: 'daily-independence',
    title: 'Aku Mandiri Setiap Hari',
    summary: 'Kenali rutinitas dan minta dukungan yang dibutuhkan.',
    icon: Icons.checklist_rounded,
    color: Color(0xFFE5EFE5),
    accessibleIllustrationDescription: 'Ilustrasi checklist kegiatan pagi, perlengkapan sekolah, dan bantuan dari pendamping.',
    objectives: [
      'Mengenali urutan kegiatan harian.',
      'Menyiapkan perlengkapan dengan cara yang sesuai.',
      'Meminta bantuan saat diperlukan adalah bagian dari kemandirian.',
    ],
    sections: [
      LearningSection(
        heading: 'Rutinitas membuat kegiatan lebih teratur',
        body: 'Rutinitas adalah kegiatan yang biasa dilakukan berulang. Urutan dan gambar dapat membantu kita mengetahui kegiatan berikutnya. Setiap orang boleh memiliki urutan yang sesuai dengan kebutuhannya.',
        example: 'Setelah bangun, kamu dapat melihat jadwal kegiatan pagi.',
      ),
      LearningSection(
        heading: 'Menyiapkan perlengkapan sekolah',
        body: 'Daftar atau checklist membantu mengingat barang. Sebagian anak dapat mengambil dan menata barang sendiri. Sebagian anak lain mungkin memerlukan bantuan. Kedua cara itu sama-sama baik.',
        example: 'Checklist dapat berisi buku, alat tulis, dan botol minum.',
      ),
      LearningSection(
        heading: 'Langkah kecil dan meminta bantuan',
        body: 'Kegiatan seperti mencuci tangan dapat dibagi menjadi beberapa langkah. Bantuan dari keluarga, guru, atau alat bantu dapat membuat kegiatan terasa lebih aman dan nyaman.',
        example: 'Jika tutup botol sulit dibuka, kamu boleh meminta bantuan orang tepercaya.',
      ),
    ],
    activity: LearningActivity(
      title: 'Susun kegiatan sebelum sekolah',
      instruction:
          'Pilih kegiatan yang biasanya dilakukan sebelum berangkat sekolah.',
      options: [
        'Memeriksa perlengkapan dengan checklist',
        'Menyimpan tas tanpa memeriksanya',
        'Membawa semua barang di rumah',
      ],
      correctIndex: 0,
      feedback: 'Checklist membantu mengingat perlengkapan. Kamu dapat meminta orang lain membantu memeriksanya.',
    ),
    questions: [
      QuizQuestion(
        prompt: 'Apa yang dapat membantu mengingat buku yang perlu dibawa?',
        options: [
          'Checklist bergambar atau tulisan',
          'Menyembunyikan tas',
          'Menebak saja',
        ],
        correctIndex: 0,
        explanation:
            'Checklist membantu kita memeriksa perlengkapan satu per satu.',
      ),
      QuizQuestion(
        prompt: 'Kamu ingin mencuci tangan. Apa langkah awal yang sesuai?',
        options: [
          'Mendekati tempat cuci tangan dengan aman',
          'Langsung mengeringkan tangan',
          'Menyimpan sabun dahulu',
        ],
        correctIndex: 0,
        explanation: 'Kita mulai dengan menuju tempat cuci tangan dengan aman.',
      ),
      QuizQuestion(
        prompt: 'Kamu kesulitan membuka kotak makan. Apa pilihan yang baik?',
        options: [
          'Meminta bantuan orang tepercaya',
          'Menyalahkan diri sendiri',
          'Tidak makan seharian',
        ],
        correctIndex: 0,
        explanation: 'Meminta bantuan adalah langkah yang baik saat kita membutuhkannya.',
      ),
      QuizQuestion(
        prompt: 'Jadwal kegiatan yang baik seharusnya…',
        options: [
          'Dapat disesuaikan dengan kebutuhanmu',
          'Sama persis untuk semua anak',
          'Tidak boleh memakai gambar',
        ],
        correctIndex: 0,
        explanation: 'Jadwal dapat memakai tulisan, gambar, atau bantuan yang sesuai untuk anak.',
      ),
      QuizQuestion(
        prompt: 'Apa arti mandiri dalam kegiatan sehari-hari?',
        options: [
          'Belajar melakukan hal yang mampu dan meminta bantuan bila perlu',
          'Tidak boleh meminta bantuan',
          'Harus melakukan semuanya sendiri',
        ],
        correctIndex: 0,
        explanation: 'Kemandirian juga berarti mengetahui kapan dan bagaimana meminta dukungan.',
      ),
    ],
  ),
  LearningModule(
    id: 'safety',
    title: 'Aku Aman di Rumah, Sekolah, dan Internet',
    summary: 'Kenali batasan pribadi dan cara meminta bantuan.',
    icon: Icons.shield_rounded,
    color: Color(0xFFFFF1C9),
    accessibleIllustrationDescription: 'Ilustrasi anak berbicara dengan orang dewasa tepercaya dan menjaga informasi pribadi.',
    objectives: [
      'Mengenali orang dewasa tepercaya yang dapat dimintai bantuan.',
      'Menjaga informasi pribadi dan mengenali pesan yang perlu diperiksa.',
      'Mengetahui bahwa anak boleh bercerita jika merasa tidak nyaman.',
    ],
    sections: [
      LearningSection(
        heading: 'Orang dewasa tepercaya',
        body: 'Orang dewasa tepercaya dapat berupa orang tua, wali, guru, atau pendamping yang sudah dikenal. Kamu boleh bercerita kepada mereka ketika bingung, membutuhkan bantuan, atau merasa tidak nyaman.',
        example: 'Di sekolah, kamu dapat menemui guru yang kamu kenal.',
      ),
      LearningSection(
        heading: 'Informasi pribadi tetap dijaga',
        body: 'Nama lengkap, alamat rumah, kata sandi, dan lokasi adalah informasi pribadi. Jangan membagikannya di internet tanpa berdiskusi dengan orang dewasa tepercaya.',
        example: 'Jika sebuah permainan meminta alamat rumah, tunjukkan pesan itu kepada orang dewasa.',
      ),
      LearningSection(
        heading: 'Pesan dan perlakuan yang membuat tidak nyaman',
        body: 'Pesan yang tidak dikenal atau meminta rahasia sebaiknya diperiksa bersama orang dewasa. Jika ada perundungan, kamu tidak bersalah. Ceritakan kepada orang yang dapat membantu.',
        example: 'Kamu boleh menutup pesan dan meminta guru atau keluarga memeriksanya.',
      ),
    ],
    activity: LearningActivity(
      title: 'Pilih orang yang dapat membantu',
      instruction: 'Sebuah pesan meminta alamat rumahmu. Kepada siapa kamu bisa bercerita?',
      options: [
        'Orang tua, wali, atau guru tepercaya',
        'Mengirim alamat agar cepat selesai',
        'Membagikan pesan ke semua orang',
      ],
      correctIndex: 0,
      feedback: 'Orang dewasa tepercaya dapat membantu memeriksa pesan. Kamu tidak perlu membagikan alamat.',
    ),
    questions: [
      QuizQuestion(
        prompt: 'Informasi mana yang perlu dijaga saat bermain internet?',
        options: [
          'Alamat rumah dan kata sandi',
          'Warna kesukaan',
          'Nama hewan dalam cerita',
        ],
        correctIndex: 0,
        explanation: 'Alamat dan kata sandi adalah informasi pribadi.',
      ),
      QuizQuestion(
        prompt: 'Orang yang dapat kamu mintai bantuan di sekolah adalah…',
        options: [
          'Guru atau pendamping tepercaya',
          'Orang yang tidak dikenal',
          'Akun permainan',
        ],
        correctIndex: 0,
        explanation:
            'Guru atau pendamping yang kamu kenal dapat membantu di sekolah.',
      ),
      QuizQuestion(
        prompt: 'Pesan tidak dikenal meminta kata sandi. Apa yang sebaiknya dilakukan?',
        options: [
          'Jangan kirim, lalu beri tahu orang dewasa tepercaya',
          'Kirim segera',
          'Tulis kata sandi di tempat umum',
        ],
        correctIndex: 0,
        explanation: 'Kata sandi perlu dijaga dan pesan tersebut sebaiknya diperiksa bersama orang dewasa.',
      ),
      QuizQuestion(
        prompt: 'Jika teman mengejek atau merundungmu, apa yang dapat kamu lakukan?',
        options: [
          'Bercerita kepada orang dewasa yang dapat membantu',
          'Menyalahkan diri sendiri',
          'Diam karena kamu pasti salah',
        ],
        correctIndex: 0,
        explanation:
            'Perundungan bukan salahmu. Orang dewasa tepercaya dapat membantu.',
      ),
      QuizQuestion(
        prompt: 'Sebuah pesan membuatmu merasa tidak nyaman. Apa pilihan yang aman?',
        options: [
          'Berhenti membalas dan minta bantuan',
          'Membagikan data pribadi',
          'Membalas dengan data lain',
        ],
        correctIndex: 0,
        explanation: 'Kamu boleh berhenti dan meminta orang dewasa tepercaya memeriksa pesan itu.',
      ),
    ],
  ),
  LearningModule(
    id: 'environment',
    title: 'Aku Belajar dari Lingkungan',
    summary: 'Amati tumbuhan, hewan, cuaca, dan benda di sekitar.',
    icon: Icons.nature_rounded,
    color: Color(0xFFE3F2EA),
    accessibleIllustrationDescription: 'Ilustrasi tanaman, hewan, awan, dan benda yang dikelompokkan berdasarkan cirinya.',
    objectives: [
      'Mengenali kebutuhan sederhana tumbuhan dan hewan.',
      'Mengamati cuaca dan mengelompokkan benda.',
      'Menghubungkan tindakan sederhana dengan akibatnya pada lingkungan.',
    ],
    sections: [
      LearningSection(
        heading: 'Tumbuhan dan hewan',
        body: 'Tumbuhan memerlukan air, udara, dan cahaya untuk tumbuh. Hewan memiliki kebutuhan yang berbeda, seperti air, makanan, dan tempat yang sesuai. Kita mengamati tanpa mengganggu atau menyakiti makhluk hidup.',
        example: 'Tanaman kecil dapat tumbuh jika dirawat dan mendapat air secukupnya.',
      ),
      LearningSection(
        heading: 'Cuaca dan benda di sekitar',
        body: 'Cuaca dapat cerah, mendung, atau hujan. Benda dapat dikelompokkan menurut bahan, ukuran, bentuk, atau kegunaan. Kita dapat mengamati dengan melihat, menyentuh bila aman, atau mendengar penjelasan.',
        example: 'Payung dan jas hujan dapat dipakai saat cuaca hujan.',
      ),
      LearningSection(
        heading: 'Sebab dan akibat sederhana',
        body: 'Sebab adalah hal yang membuat sesuatu terjadi. Akibat adalah hasilnya. Tindakan kecil, seperti membuang sampah pada tempatnya, membantu menjaga lingkungan tetap bersih.',
        example: 'Jika sampah dimasukkan ke tempat sampah, halaman lebih mudah dijaga kebersihannya.',
      ),
    ],
    activity: LearningActivity(
      title: 'Pilih cara menjaga halaman',
      instruction:
          'Kamu melihat kertas bekas di halaman. Apa tindakan yang baik?',
      options: [
        'Memungutnya jika aman atau meminta bantuan, lalu membuangnya ke tempat sampah',
        'Mendorongnya ke selokan',
        'Membakarnya sendiri',
      ],
      correctIndex: 0,
      feedback: 'Menjaga kebersihan dapat dilakukan bersama. Minta bantuan jika sulit atau tidak aman.',
    ),
    questions: [
      QuizQuestion(
        prompt: 'Apa yang membantu tanaman tumbuh?',
        options: [
          'Air dan cahaya secukupnya',
          'Membuang semua tanahnya',
          'Menutupnya tanpa udara',
        ],
        correctIndex: 0,
        explanation: 'Tumbuhan memerlukan air, udara, dan cahaya untuk tumbuh.',
      ),
      QuizQuestion(
        prompt: 'Cuaca sedang hujan. Benda apa yang dapat membantu kita tetap kering?',
        options: ['Payung', 'Kipas kertas', 'Buku gambar'],
        correctIndex: 0,
        explanation: 'Payung membantu melindungi tubuh dari air hujan.',
      ),
      QuizQuestion(
        prompt: 'Batu dan kelereng dapat dikelompokkan bersama karena…',
        options: [
          'Keduanya benda yang keras',
          'Keduanya selalu dapat dimakan',
          'Keduanya tumbuhan',
        ],
        correctIndex: 0,
        explanation: 'Batu dan kelereng memiliki ciri sama, yaitu keras.',
      ),
      QuizQuestion(
        prompt: 'Apa akibat membuang sampah pada tempatnya?',
        options: [
          'Lingkungan lebih mudah tetap bersih',
          'Sampah berubah menjadi hujan',
          'Tanaman berhenti tumbuh',
        ],
        correctIndex: 0,
        explanation:
            'Membuang sampah pada tempatnya membantu menjaga kebersihan.',
      ),
      QuizQuestion(
        prompt: 'Kamu melihat tanaman layu dan tidak tahu cara merawatnya. Apa yang dapat dilakukan?',
        options: [
          'Bertanya kepada orang yang tahu cara merawat tanaman',
          'Mencabutnya tanpa bertanya',
          'Menyiram terus-menerus tanpa melihat kondisinya',
        ],
        correctIndex: 0,
        explanation: 'Bertanya membantu kita memilih perawatan yang sesuai untuk tanaman.',
      ),
    ],
  ),
  LearningModule(
    id: 'time-and-money',
    title: 'Aku Mengenal Waktu dan Uang',
    summary: 'Belajar urutan waktu dan menggunakan uang dengan aman.',
    icon: Icons.access_time_rounded,
    color: Color(0xFFE6F0FF),
    accessibleIllustrationDescription: 'Ilustrasi kalender, jam sederhana, dan beberapa keping uang untuk belajar dengan pendamping.',
    objectives: [
      'Mengenali pagi, siang, sore, dan malam.',
      'Membaca urutan kegiatan dengan jadwal sederhana.',
      'Mengenali uang sebagai alat untuk membayar dengan bantuan orang dewasa.',
    ],
    sections: [
      LearningSection(
        heading: 'Urutan waktu sehari-hari',
        body: 'Pagi, siang, sore, dan malam membantu kita membicarakan waktu. Jam dan kalender memberi informasi tambahan. Jadwal dapat menggunakan tulisan, gambar, atau simbol.',
        example: 'Sarapan biasanya dilakukan pada pagi hari. Jadwal bergambar dapat menunjukkan kegiatan berikutnya.',
      ),
      LearningSection(
        heading: 'Mengikuti jadwal dengan nyaman',
        body: 'Kegiatan dapat disusun dari awal sampai akhir. Jadwal boleh disesuaikan dan diperiksa bersama orang yang mendampingi. Jika ada perubahan, kita dapat meminta penjelasan.',
        example:
            'Setelah membaca buku, jadwal dapat menunjukkan waktu istirahat.',
      ),
      LearningSection(
        heading: 'Mengenal uang dengan aman',
        body: 'Uang digunakan untuk membayar barang atau jasa. Kita dapat berlatih menghitung uang mainan. Saat berbelanja sungguhan, mintalah bantuan orang dewasa tepercaya dan jangan memberikan uang atau data kepada orang yang tidak dikenal.',
        example: 'Jika sebuah pensil berharga seribu rupiah dan kamu punya dua ribu rupiah, orang dewasa dapat membantu menghitung kembaliannya.',
      ),
    ],
    activity: LearningActivity(
      title: 'Pilih urutan kegiatan',
      instruction: 'Kamu selesai membaca buku dan jadwal berikutnya adalah istirahat. Apa yang dilakukan?',
      options: [
        'Mengikuti jadwal dan beristirahat',
        'Membuang jadwal',
        'Pergi tanpa memberi tahu pendamping',
      ],
      correctIndex: 0,
      feedback: 'Jadwal membantu kita mengetahui kegiatan selanjutnya. Kamu boleh bertanya jika ada perubahan.',
    ),
    questions: [
      QuizQuestion(
        prompt: 'Sarapan biasanya dilakukan pada waktu…',
        options: ['Pagi', 'Tengah malam', 'Sebelum bangun'],
        correctIndex: 0,
        explanation: 'Pagi adalah salah satu bagian waktu dalam sehari.',
      ),
      QuizQuestion(
        prompt: 'Apa yang dapat menunjukkan urutan kegiatan?',
        options: [
          'Jadwal bergambar atau tulisan',
          'Menebak tanpa bertanya',
          'Menyembunyikan kalender',
        ],
        correctIndex: 0,
        explanation: 'Jadwal dapat menunjukkan kegiatan yang akan dilakukan.',
      ),
      QuizQuestion(
        prompt: 'Siapa yang dapat membantu saat berbelanja?',
        options: [
          'Orang dewasa tepercaya',
          'Orang asing di internet',
          'Akun yang meminta kata sandi',
        ],
        correctIndex: 0,
        explanation:
            'Orang dewasa tepercaya dapat mendampingi kegiatan berbelanja.',
      ),
      QuizQuestion(
        prompt: 'Untuk apa uang digunakan?',
        options: [
          'Membayar barang atau jasa',
          'Membuka kata sandi',
          'Mengganti kalender',
        ],
        correctIndex: 0,
        explanation: 'Uang dapat digunakan untuk membayar barang atau jasa.',
      ),
      QuizQuestion(
        prompt:
            'Jika jadwal berubah dan kamu bingung, apa yang boleh dilakukan?',
        options: [
          'Bertanya kepada pendamping',
          'Menyalahkan diri sendiri',
          'Pergi tanpa memberi tahu siapa pun',
        ],
        correctIndex: 0,
        explanation: 'Meminta penjelasan adalah pilihan yang baik.',
      ),
    ],
  ),
];
