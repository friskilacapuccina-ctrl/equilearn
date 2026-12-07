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

const pretestQuestions = <AssessmentQuestion>[
  AssessmentQuestion(
    id: 'pre-digital-1',
    moduleId: 'digital-world',
    prompt: 'Kamu ingin membaca cerita digital. Perangkat mana yang dapat membantu?',
    options: ['Tablet', 'Piring', 'Bantal', 'Sapu'],
    correctIndex: 0,
    explanation: 'Tablet dapat membuka aplikasi dan cerita digital.',
  ),
  AssessmentQuestion(
    id: 'pre-digital-2',
    moduleId: 'digital-world',
    prompt: 'Ikon kaca pembesar biasanya digunakan untuk…',
    options: [
      'Mencari sesuatu',
      'Mengisi air',
      'Mengunci pintu',
      'Menyiram tanaman',
    ],
    correctIndex: 0,
    explanation: 'Kaca pembesar sering menandai fitur pencarian.',
  ),
  AssessmentQuestion(
    id: 'pre-literacy-1',
    moduleId: 'read-write-count',
    prompt: 'Kata “padi” dimulai dengan huruf apa?',
    options: ['P', 'B', 'S', 'M'],
    correctIndex: 0,
    explanation: 'Huruf pertama pada kata “padi” adalah P.',
  ),
  AssessmentQuestion(
    id: 'pre-literacy-2',
    moduleId: 'read-write-count',
    prompt: 'Ada 7 jeruk. Kamu makan 2. Berapa jeruk yang tersisa?',
    options: ['5', '9', '4', '2'],
    correctIndex: 0,
    explanation: 'Tujuh dikurangi dua sama dengan lima.',
  ),
  AssessmentQuestion(
    id: 'pre-literacy-3',
    moduleId: 'read-write-count',
    prompt: 'Pola 2, 4, 2, 4. Angka berikutnya adalah…',
    options: ['2', '3', '5', '6'],
    correctIndex: 0,
    explanation: 'Pola bergantian antara 2 dan 4, jadi berikutnya 2.',
  ),
  AssessmentQuestion(
    id: 'pre-communication-1',
    moduleId: 'communication',
    prompt: 'Kamu haus dan ingin minum. Cara mana yang dapat kamu pakai?',
    options: [
      'Menunjukkan gambar air atau menulis pesan',
      'Harus berteriak',
      'Harus menatap mata orang lain',
      'Menyembunyikan gelas',
    ],
    correctIndex: 0,
    explanation: 'Gambar dan tulisan dapat menyampaikan kebutuhan.',
  ),
  AssessmentQuestion(
    id: 'pre-communication-2',
    moduleId: 'communication',
    prompt:
        'Teman sedang memilih gambar pada papan komunikasinya. Kita sebaiknya…',
    options: [
      'Memberi waktu untuk memilih',
      'Mengambil papan itu',
      'Menjawab untuknya tanpa bertanya',
      'Memaksanya berbicara',
    ],
    correctIndex: 0,
    explanation: 'Memberi waktu membantu teman menyampaikan pilihannya.',
  ),
  AssessmentQuestion(
    id: 'pre-communication-3',
    moduleId: 'communication',
    prompt: 'Kamu perlu bantuan membuka botol. Apa yang dapat kamu lakukan?',
    options: [
      'Meminta bantuan dengan cara yang nyaman',
      'Menyalahkan diri sendiri',
      'Melempar botol',
      'Tidak boleh meminta bantuan',
    ],
    correctIndex: 0,
    explanation: 'Meminta bantuan adalah cara berkomunikasi yang baik.',
  ),
  AssessmentQuestion(
    id: 'pre-independence-1',
    moduleId: 'daily-independence',
    prompt: 'Apa yang dapat membantu mengingat perlengkapan sekolah?',
    options: [
      'Checklist',
      'Menyembunyikan tas',
      'Menebak saja',
      'Membawa semua barang di rumah',
    ],
    correctIndex: 0,
    explanation: 'Checklist membantu memeriksa perlengkapan satu per satu.',
  ),
  AssessmentQuestion(
    id: 'pre-independence-2',
    moduleId: 'daily-independence',
    prompt: 'Kamu kesulitan memakai pengunci tas. Pilihan yang baik adalah…',
    options: [
      'Meminta bantuan orang tepercaya',
      'Menyalahkan diri sendiri',
      'Membuang tas',
      'Tidak boleh meminta bantuan',
    ],
    correctIndex: 0,
    explanation:
        'Meminta dukungan saat dibutuhkan juga bagian dari kemandirian.',
  ),
  AssessmentQuestion(
    id: 'pre-safety-1',
    moduleId: 'safety',
    prompt: 'Informasi mana yang perlu dijaga saat memakai internet?',
    options: [
      'Kata sandi',
      'Warna kesukaan',
      'Nama tokoh cerita',
      'Judul lagu',
    ],
    correctIndex: 0,
    explanation: 'Kata sandi adalah informasi pribadi dan tidak boleh dibagikan sembarangan.',
  ),
  AssessmentQuestion(
    id: 'pre-safety-2',
    moduleId: 'safety',
    prompt: 'Pesan tidak dikenal meminta alamat rumahmu. Apa yang sebaiknya kamu lakukan?',
    options: [
      'Bercerita kepada orang dewasa tepercaya',
      'Mengirim alamat segera',
      'Menyebarkan alamat ke grup',
      'Membalas dengan kata sandi',
    ],
    correctIndex: 0,
    explanation: 'Orang dewasa tepercaya dapat membantu memeriksa pesan itu.',
  ),
  AssessmentQuestion(
    id: 'pre-safety-3',
    moduleId: 'safety',
    prompt: 'Jika seseorang mengejekmu berulang kali, kamu dapat…',
    options: [
      'Bercerita kepada orang yang dapat membantu',
      'Menganggap semuanya salahmu',
      'Menyimpan rasa tidak nyaman sendirian',
      'Berhenti meminta bantuan',
    ],
    correctIndex: 0,
    explanation:
        'Perundungan bukan salahmu. Orang dewasa tepercaya dapat membantu.',
  ),
  AssessmentQuestion(
    id: 'pre-environment-1',
    moduleId: 'environment',
    prompt: 'Apa yang membantu tanaman tumbuh?',
    options: [
      'Air dan cahaya secukupnya',
      'Menutupnya tanpa udara',
      'Membuang tanahnya',
      'Menginjaknya',
    ],
    correctIndex: 0,
    explanation: 'Tumbuhan memerlukan air, udara, dan cahaya untuk tumbuh.',
  ),
  AssessmentQuestion(
    id: 'pre-environment-2',
    moduleId: 'environment',
    prompt: 'Kamu melihat kertas di halaman. Apa tindakan yang baik?',
    options: [
      'Membuangnya ke tempat sampah jika aman atau meminta bantuan',
      'Mendorongnya ke selokan',
      'Membakarnya sendiri',
      'Membuangnya ke tanaman',
    ],
    correctIndex: 0,
    explanation:
        'Kita dapat menjaga kebersihan bersama dan meminta bantuan bila perlu.',
  ),
];

const posttestQuestions = <AssessmentQuestion>[
  AssessmentQuestion(
    id: 'post-digital-1',
    moduleId: 'digital-world',
    prompt: 'Aplikasi membacakan cerita. Bagian perangkat mana yang mengeluarkan suara?',
    options: ['Speaker', 'Kamera', 'Tombol daya', 'Kabel pengisi daya'],
    correctIndex: 0,
    explanation: 'Speaker mengeluarkan suara dari perangkat.',
  ),
  AssessmentQuestion(
    id: 'post-digital-2',
    moduleId: 'digital-world',
    prompt: 'Menu pada aplikasi biasanya berisi…',
    options: [
      'Beberapa pilihan perintah',
      'Makanan dan minuman',
      'Pakaian sekolah',
      'Tanaman di halaman',
    ],
    correctIndex: 0,
    explanation: 'Menu membantu kita memilih perintah atau bagian aplikasi.',
  ),
  AssessmentQuestion(
    id: 'post-literacy-1',
    moduleId: 'read-write-count',
    prompt: 'Kalimat “Rani menyiram bunga.” menceritakan kegiatan apa?',
    options: [
      'Menyiram bunga',
      'Membaca buku',
      'Mencuci sepatu',
      'Makan bekal',
    ],
    correctIndex: 0,
    explanation: 'Kalimat itu menyebut Rani sedang menyiram bunga.',
  ),
  AssessmentQuestion(
    id: 'post-literacy-2',
    moduleId: 'read-write-count',
    prompt: 'Berapa hasil 3 + 2?',
    options: ['5', '1', '6', '4'],
    correctIndex: 0,
    explanation: 'Tiga ditambah dua sama dengan lima.',
  ),
  AssessmentQuestion(
    id: 'post-literacy-3',
    moduleId: 'read-write-count',
    prompt: 'Bentuk roda sepeda jika dilihat dari depan adalah…',
    options: ['Lingkaran', 'Segitiga', 'Persegi', 'Bintang'],
    correctIndex: 0,
    explanation: 'Roda berbentuk bulat seperti lingkaran.',
  ),
  AssessmentQuestion(
    id: 'post-communication-1',
    moduleId: 'communication',
    prompt: 'Kamu ingin beristirahat. Cara mana yang dapat menyampaikan kebutuhanmu?',
    options: [
      'Menunjukkan simbol istirahat atau menulis pesan',
      'Harus berbicara keras',
      'Harus tersenyum dahulu',
      'Harus menatap orang lain',
    ],
    correctIndex: 0,
    explanation:
        'Simbol dan tulisan dapat digunakan untuk menyampaikan kebutuhan.',
  ),
  AssessmentQuestion(
    id: 'post-communication-2',
    moduleId: 'communication',
    prompt: 'Setelah kamu menyampaikan pesan, apa yang dapat kamu lakukan?',
    options: [
      'Memberi giliran kepada teman',
      'Mengambil semua alat komunikasinya',
      'Memaksanya menjawab cepat',
      'Berbicara untuk teman tanpa bertanya',
    ],
    correctIndex: 0,
    explanation:
        'Bergiliran memberi setiap orang waktu untuk menyampaikan pesan.',
  ),
  AssessmentQuestion(
    id: 'post-communication-3',
    moduleId: 'communication',
    prompt: 'Teman terlihat lelah. Apa cara yang baik untuk mengetahui kebutuhannya?',
    options: [
      'Bertanya atau menawarkan pilihan dengan cara yang ramah',
      'Memaksanya tersenyum',
      'Memaksanya menatap mata',
      'Menentukan jawabannya sendiri',
    ],
    correctIndex: 0,
    explanation:
        'Bertanya dan memberi pilihan menghargai cara komunikasi teman.',
  ),
  AssessmentQuestion(
    id: 'post-independence-1',
    moduleId: 'daily-independence',
    prompt: 'Kamu sudah selesai mencuci tangan. Apa langkah berikutnya?',
    options: [
      'Mengeringkan tangan',
      'Mengotori tangan lagi',
      'Menyimpan air di tas',
      'Membuang sabun ke lantai',
    ],
    correctIndex: 0,
    explanation:
        'Mengeringkan tangan adalah langkah yang sesuai setelah mencuci.',
  ),
  AssessmentQuestion(
    id: 'post-independence-2',
    moduleId: 'daily-independence',
    prompt: 'Jadwal pagi sulit dibaca. Apa yang dapat membantu?',
    options: [
      'Memakai gambar atau meminta bantuan mengubah jadwal',
      'Menyalahkan diri sendiri',
      'Membuang jadwal',
      'Tidak boleh meminta bantuan',
    ],
    correctIndex: 0,
    explanation:
        'Jadwal dapat disesuaikan, misalnya memakai gambar atau dukungan.',
  ),
  AssessmentQuestion(
    id: 'post-safety-1',
    moduleId: 'safety',
    prompt:
        'Seseorang mengirim tautan yang tidak kamu kenal. Apa pilihan aman?',
    options: [
      'Jangan membukanya dahulu dan tanyakan kepada orang dewasa tepercaya',
      'Masukkan semua data pribadi',
      'Kirim kata sandi',
      'Sebarkan tautan tanpa memeriksa',
    ],
    correctIndex: 0,
    explanation: 'Orang dewasa tepercaya dapat membantu memeriksa tautan.',
  ),
  AssessmentQuestion(
    id: 'post-safety-2',
    moduleId: 'safety',
    prompt: 'Informasi mana yang aman untuk tidak dibagikan kepada orang asing di internet?',
    options: [
      'Alamat rumah',
      'Warna kesukaan',
      'Nama tokoh kartun',
      'Bentuk awan',
    ],
    correctIndex: 0,
    explanation: 'Alamat rumah adalah informasi pribadi.',
  ),
  AssessmentQuestion(
    id: 'post-safety-3',
    moduleId: 'safety',
    prompt: 'Kamu merasa tidak nyaman dengan perlakuan seseorang. Apa yang boleh kamu lakukan?',
    options: [
      'Menjauh jika bisa dan bercerita kepada orang dewasa tepercaya',
      'Menganggap perasaanmu tidak penting',
      'Menyimpan semuanya sendiri',
      'Menyalahkan diri sendiri',
    ],
    correctIndex: 0,
    explanation:
        'Kamu boleh bercerita dan meminta bantuan. Perasaanmu penting.',
  ),
  AssessmentQuestion(
    id: 'post-environment-1',
    moduleId: 'environment',
    prompt:
        'Langit mendung dan hujan mulai turun. Benda apa yang dapat membantu?',
    options: ['Payung', 'Kacamata renang', 'Buku tulis', 'Sendok'],
    correctIndex: 0,
    explanation: 'Payung dapat membantu melindungi kita dari hujan.',
  ),
  AssessmentQuestion(
    id: 'post-environment-2',
    moduleId: 'environment',
    prompt: 'Benda mana yang berasal dari tumbuhan?',
    options: ['Daun kering', 'Batu', 'Kelereng', 'Gelas kaca'],
    correctIndex: 0,
    explanation: 'Daun tumbuh pada tanaman. Benda lain pada pilihan bukan bagian tanaman.',
  ),
];
