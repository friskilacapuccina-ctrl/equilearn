class AssessmentQuestion {
  const AssessmentQuestion({
    required this.id,
    required this.moduleId,
    required this.prompt,
    required this.options,
    required this.correctIndex,
    required this.explanation,
  });

  final String id;
  final String moduleId;
  final String prompt;
  final List<String> options;
  final int correctIndex;
  final String explanation;
}

// Kualitas butir: keempat pilihan selalu berupa jawaban yang masuk akal dengan
// panjang seimbang dan konteks yang homogen, sehingga pilihan benar harus
// dipahami bukan ditebak. Posisi kunci jawaban sengaja disebar agar siswa
// tidak bisa menebak selalu opsi pertama. Tes regresi di
// test/learning_extras_test.dart memeriksa panjang seimbang ini.
const pretestQuestions = <AssessmentQuestion>[
  AssessmentQuestion(
    id: 'pre-digital-1',
    moduleId: 'digital-world',
    prompt: 'Kamu ingin membaca cerita digital. Perangkat mana yang dapat membantu?',
    options: [
      'Tablet dengan aplikasi buku digital',
      'Kalkulator untuk menghitung soal',
      'Pemutar musik untuk hafalan',
      'Kamera untuk memfoto kegiatan',
    ],
    correctIndex: 0,
    explanation: 'Tablet dapat membuka aplikasi dan cerita digital.',
  ),
  AssessmentQuestion(
    id: 'pre-digital-2',
    moduleId: 'digital-world',
    prompt: 'Ikon kaca pembesar pada aplikasi biasanya digunakan untuk…',
    options: [
      'Mengatur kecerahan layar',
      'Mengunci layar perangkat',
      'Mencari kata atau topik',
      'Memutar video pembelajaran',
    ],
    correctIndex: 2,
    explanation: 'Kaca pembesar menandai fitur pencarian pada aplikasi.',
  ),
  AssessmentQuestion(
    id: 'pre-literacy-1',
    moduleId: 'read-write-count',
    prompt: 'Kata “padi” dimulai dengan huruf apa?',
    options: ['Huruf B', 'Huruf S', 'Huruf M', 'Huruf P'],
    correctIndex: 3,
    explanation: 'Huruf pertama pada kata “padi” adalah P.',
  ),
  AssessmentQuestion(
    id: 'pre-literacy-2',
    moduleId: 'read-write-count',
    prompt: 'Ada 7 jeruk. Kamu makan 2. Berapa jeruk yang tersisa?',
    options: [
      'Tersisa 9 jeruk',
      'Tersisa 5 jeruk',
      'Tersisa 4 jeruk',
      'Tersisa 2 jeruk',
    ],
    correctIndex: 1,
    explanation: 'Tujuh dikurangi dua sama dengan lima.',
  ),
  AssessmentQuestion(
    id: 'pre-literacy-3',
    moduleId: 'read-write-count',
    prompt: 'Pola 2, 4, 2, 4. Angka berikutnya adalah…',
    options: ['Angka 5', 'Angka 2', 'Angka 3', 'Angka 6'],
    correctIndex: 1,
    explanation: 'Polanya bergantian antara 2 dan 4, jadi berikutnya 2.',
  ),
  AssessmentQuestion(
    id: 'pre-communication-1',
    moduleId: 'communication',
    prompt: 'Kamu haus dan ingin minum. Cara mana yang dapat menyampaikan kebutuhanmu?',
    options: [
      'Berbicara keras tanpa memperhatikan lawan',
      'Menatap lawan bicara tanpa suara',
      'Menyimpan pesan hanya di kepala',
      'Menunjukkan gambar air atau menulis pesan',
    ],
    correctIndex: 3,
    explanation:
        'Gambar dan tulisan dapat menyampaikan kebutuhan dengan jelas.',
  ),
  AssessmentQuestion(
    id: 'pre-communication-2',
    moduleId: 'communication',
    prompt:
        'Teman sedang memilih gambar pada papan komunikasinya. Kita sebaiknya…',
    options: [
      'Mengambil papan komunikasi darinya',
      'Menjawab semua pertanyaan untuknya',
      'Memberi waktu untuk memilih sendiri',
      'Memaksanya segera berbicara keras',
    ],
    correctIndex: 2,
    explanation:
        'Memberi waktu membantu teman menyampaikan pilihannya sendiri.',
  ),
  AssessmentQuestion(
    id: 'pre-communication-3',
    moduleId: 'communication',
    prompt: 'Kamu perlu bantuan membuka botol. Apa yang dapat kamu lakukan?',
    options: [
      'Menyimpan masalah sendiri tanpa bercerita',
      'Meminta bantuan dengan cara yang nyaman',
      'Menyalahkan diri sendiri terus menerus',
      'Berhenti mencoba membuka botol itu',
    ],
    correctIndex: 1,
    explanation: 'Meminta bantuan adalah cara berkomunikasi yang baik.',
  ),
  AssessmentQuestion(
    id: 'pre-independence-1',
    moduleId: 'daily-independence',
    prompt: 'Apa yang dapat membantu mengingat perlengkapan sekolah?',
    options: [
      'Menyembunyikan tas di kolong meja',
      'Menebak perlengkapan tanpa memeriksa',
      'Membawa semua barang dari rumah',
      'Membuat daftar periksa perlengkapan',
    ],
    correctIndex: 3,
    explanation:
        'Daftar periksa membantu memeriksa perlengkapan satu per satu.',
  ),
  AssessmentQuestion(
    id: 'pre-independence-2',
    moduleId: 'daily-independence',
    prompt: 'Kamu kesulitan memakai pengunci tas. Pilihan yang baik adalah…',
    options: [
      'Menyalahkan diri sendiri berulang kali',
      'Meminta bantuan orang tepercaya',
      'Membuang tas yang sulit terbuka',
      'Menyerah dan tidak pernah mencoba',
    ],
    correctIndex: 1,
    explanation:
        'Meminta dukungan saat dibutuhkan adalah bagian dari kemandirian.',
  ),
  AssessmentQuestion(
    id: 'pre-safety-1',
    moduleId: 'safety',
    prompt: 'Informasi mana yang perlu dijaga saat memakai internet?',
    options: [
      'Warna kesukaan di profilmu',
      'Judul lagu yang sedang populer',
      'Kata sandi akun pribadi',
      'Nama tokoh cerita favorit',
    ],
    correctIndex: 2,
    explanation:
        'Kata sandi adalah informasi pribadi yang tidak boleh dibagikan.',
  ),
  AssessmentQuestion(
    id: 'pre-safety-2',
    moduleId: 'safety',
    prompt: 'Pesan tidak dikenal meminta alamat rumahmu. Apa yang sebaiknya kamu lakukan?',
    options: [
      'Mengirim alamat segera ke pengirim',
      'Membagikan alamat ke banyak grup',
      'Bercerita kepada orang dewasa tepercaya',
      'Membalas pesan dengan kata sandi',
    ],
    correctIndex: 2,
    explanation:
        'Orang dewasa tepercaya membantu memeriksa pesan yang tidak dikenal.',
  ),
  AssessmentQuestion(
    id: 'pre-safety-3',
    moduleId: 'safety',
    prompt: 'Jika seseorang mengejekmu berulang kali, kamu dapat…',
    options: [
      'Menganggap semua kesalahan ada padamu',
      'Menyimpan rasa tidak nyaman sendirian',
      'Berhenti meminta bantuan kepada siapa pun',
      'Bercerita kepada orang yang dapat membantu',
    ],
    correctIndex: 3,
    explanation:
        'Perundungan bukan salahmu. Orang dewasa tepercaya dapat membantu.',
  ),
  AssessmentQuestion(
    id: 'pre-environment-1',
    moduleId: 'environment',
    prompt: 'Apa yang membantu tanaman tumbuh dengan baik?',
    options: [
      'Air berlebihan setiap saat',
      'Air dan cahaya secukupnya',
      'Tempat gelap tanpa udara',
      'Pupuk tanpa menyiram sama sekali',
    ],
    correctIndex: 1,
    explanation: 'Tumbuhan memerlukan air, udara, dan cahaya yang cukup.',
  ),
  AssessmentQuestion(
    id: 'pre-environment-2',
    moduleId: 'environment',
    prompt: 'Kamu melihat kertas berserakan di halaman sekolah. Apa tindakan yang baik?',
    options: [
      'Mendorongnya ke selokan dekat kelas',
      'Membakarnya sendiri di halaman sekolah',
      'Menyembunyikannya di balik pot tanaman',
      'Membuangnya ke tempat sampah dengan aman',
    ],
    correctIndex: 3,
    explanation: 'Menjaga kebersihan berarti membuang sampah pada tempatnya.',
  ),
];

const posttestQuestions = <AssessmentQuestion>[
  AssessmentQuestion(
    id: 'post-digital-1',
    moduleId: 'digital-world',
    prompt: 'Aplikasi membacakan cerita dengan suara. Bagian perangkat mana yang mengeluarkan suara?',
    options: [
      'Kamera untuk memotret',
      'Tombol daya untuk menyalakan',
      'Speaker pada perangkat',
      'Kabel pengisi daya baterai',
    ],
    correctIndex: 2,
    explanation: 'Speaker adalah bagian perangkat yang mengeluarkan suara.',
  ),
  AssessmentQuestion(
    id: 'post-digital-2',
    moduleId: 'digital-world',
    prompt: 'Menu pada aplikasi biasanya berisi…',
    options: [
      'Seluruh isi penyimpanan perangkat',
      'Kumpulan pilihan perintah aplikasi',
      'Catatan nilai ujian harian',
      'Daftar teman sekelas kamu',
    ],
    correctIndex: 1,
    explanation: 'Menu berisi kumpulan pilihan perintah untuk menjalankan bagian aplikasi.',
  ),
  AssessmentQuestion(
    id: 'post-literacy-1',
    moduleId: 'read-write-count',
    prompt: 'Kalimat “Rani menyiram bunga.” menceritakan kegiatan apa?',
    options: [
      'Kegiatan menyiram bunga',
      'Kegiatan membaca buku',
      'Kegiatan makan bekal',
      'Kegiatan mencuci sepatu',
    ],
    correctIndex: 0,
    explanation: 'Kalimat itu menyebut Rani sedang menyiram bunga.',
  ),
  AssessmentQuestion(
    id: 'post-literacy-2',
    moduleId: 'read-write-count',
    prompt: 'Berapa hasil penjumlahan 3 + 2?',
    options: ['Jawabannya 1', 'Jawabannya 6', 'Jawabannya 4', 'Jawabannya 5'],
    correctIndex: 3,
    explanation: 'Tiga ditambah dua sama dengan lima.',
  ),
  AssessmentQuestion(
    id: 'post-literacy-3',
    moduleId: 'read-write-count',
    prompt: 'Bentuk roda sepeda jika dilihat dari depan adalah…',
    options: [
      'Segitiga sama kaki',
      'Bulat seperti lingkaran',
      'Bintang lima sudut',
      'Persegi panjang',
    ],
    correctIndex: 1,
    explanation: 'Roda berbentuk bulat seperti lingkaran.',
  ),
  AssessmentQuestion(
    id: 'post-communication-1',
    moduleId: 'communication',
    prompt: 'Kamu ingin beristirahat. Cara mana yang dapat menyampaikan kebutuhanmu?',
    options: [
      'Berbicara keras tanpa memberi jeda',
      'Tersenyum tanpa memberi keterangan',
      'Menatap orang lain terus menerus',
      'Menunjukkan simbol istirahat atau menulis pesan',
    ],
    correctIndex: 3,
    explanation:
        'Simbol dan tulisan dapat menyampaikan kebutuhan dengan jelas.',
  ),
  AssessmentQuestion(
    id: 'post-communication-2',
    moduleId: 'communication',
    prompt: 'Setelah kamu menyampaikan pesan, apa yang sebaiknya kamu lakukan?',
    options: [
      'Memberi giliran kepada teman',
      'Mengambil semua alat komunikasinya',
      'Memaksa teman menjawab dengan cepat',
      'Berbicara untuk teman tanpa bertanya',
    ],
    correctIndex: 0,
    explanation:
        'Bergantian memberi setiap orang waktu untuk menyampaikan pesan.',
  ),
  AssessmentQuestion(
    id: 'post-communication-3',
    moduleId: 'communication',
    prompt: 'Teman terlihat lelah. Apa cara yang baik untuk mengetahui kebutuhannya?',
    options: [
      'Memaksa teman untuk segera tersenyum',
      'Bertanya atau menawarkan pilihan dengan ramah',
      'Memaksa teman menatap mata kita',
      'Menentukan jawabannya sendiri untuknya',
    ],
    correctIndex: 1,
    explanation:
        'Bertanya dan menawarkan pilihan menghargai cara komunikasi teman.',
  ),
  AssessmentQuestion(
    id: 'post-independence-1',
    moduleId: 'daily-independence',
    prompt:
        'Kamu sudah selesai mencuci tangan. Apa langkah berikutnya yang tepat?',
    options: [
      'Menyalakan kran air kembali',
      'Menyeka tangan ke baju',
      'Mengeringkan tangan dengan bersih',
      'Menyimpan sabun di dalam tas',
    ],
    correctIndex: 2,
    explanation:
        'Mengeringkan tangan adalah langkah yang sesuai setelah mencuci.',
  ),
  AssessmentQuestion(
    id: 'post-independence-2',
    moduleId: 'daily-independence',
    prompt: 'Jadwal pagi sulit dibaca. Apa yang dapat membantu?',
    options: [
      'Menyalahkan diri sendiri berulang',
      'Membuang jadwal pagi itu',
      'Menolak meminta bantuan siapa pun',
      'Memakai gambar atau meminta bantuan',
    ],
    correctIndex: 3,
    explanation: 'Jadwal dapat disesuaikan, misalnya memakai gambar atau dukungan orang lain.',
  ),
  AssessmentQuestion(
    id: 'post-safety-1',
    moduleId: 'safety',
    prompt: 'Seseorang mengirim tautan yang tidak kamu kenal. Apa pilihan yang aman?',
    options: [
      'Memasukkan semua data pribadi ke tautan',
      'Mengirim kata sandi kepada pengirim tautan',
      'Tidak membukanya lalu bertanya kepada pendamping',
      'Membagikan tautan itu kepada semua teman',
    ],
    correctIndex: 2,
    explanation:
        'Orang dewasa tepercaya membantu memeriksa tautan yang tidak dikenal.',
  ),
  AssessmentQuestion(
    id: 'post-safety-2',
    moduleId: 'safety',
    prompt:
        'Informasi mana yang harus dijaga agar tidak dibagikan ke orang asing?',
    options: [
      'Warna kesukaan dan hobi kamu',
      'Alamat rumah dan nomor telepon',
      'Nama tokoh kartun favoritmu',
      'Jenis hewan yang kamu sukai',
    ],
    correctIndex: 1,
    explanation:
        'Alamat rumah dan nomor telepon adalah data pribadi yang harus dijaga.',
  ),
  AssessmentQuestion(
    id: 'post-safety-3',
    moduleId: 'safety',
    prompt: 'Kamu merasa tidak nyaman dengan perlakuan seseorang. Apa yang boleh kamu lakukan?',
    options: [
      'Menganggap perasaanmu tidak penting',
      'Menyimpan semuanya sendiri tanpa bercerita',
      'Menjauh lalu bercerita ke orang dewasa',
      'Menyalahkan diri sendiri terus menerus',
    ],
    correctIndex: 2,
    explanation: 'Kamu boleh menjauh dan bercerita; perasaanmu penting.',
  ),
  AssessmentQuestion(
    id: 'post-environment-1',
    moduleId: 'environment',
    prompt:
        'Langit mendung dan hujan mulai turun. Benda apa yang dapat membantu?',
    options: [
      'Buku tulis untuk mencatat pelajaran',
      'Payung untuk melindungi dari hujan',
      'Sendok untuk mengaduk makanan',
      'Kacamata renang untuk berenang',
    ],
    correctIndex: 1,
    explanation: 'Payung membantu melindungi kita saat hujan turun.',
  ),
  AssessmentQuestion(
    id: 'post-environment-2',
    moduleId: 'environment',
    prompt: 'Benda mana yang berasal dari tumbuhan?',
    options: [
      'Batu di tepi sungai',
      'Kelereng kaca warna warni',
      'Gelas kaca bening',
      'Daun kering di tanah',
    ],
    correctIndex: 3,
    explanation: 'Daun tumbuh pada tanaman; batu, kelereng, dan gelas bukan bagian tumbuhan.',
  ),
];
