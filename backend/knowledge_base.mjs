const entries = [
  {
    id: 'digital-devices',
    title: 'Perangkat digital dan teknologi bantu',
    keywords: 'digital teknologi komputer laptop tablet ponsel hp handphone gawai aplikasi ikon tombol menu speaker mikrofon pembaca layar braille perangkat bantu',
    text: 'Ponsel, tablet, dan komputer dapat membantu kita belajar dan berkomunikasi. Ikon adalah gambar kecil yang membantu mengenali perintah. Tombol menjalankan tindakan. Speaker mengeluarkan suara, sedangkan mikrofon menangkap suara. Pembaca layar membacakan informasi pada perangkat. Setiap orang boleh memakai cara atau alat bantu yang sesuai.',
    example: 'Aplikasi dapat membacakan cerita melalui speaker. Mikrofon dapat menangkap jawaban yang diucapkan.',
  },
  {
    id: 'reading-writing',
    title: 'Membaca dan menulis',
    keywords: 'baca membaca bacain bacakan tulisan menulis huruf kata abjad alfabet buku cerita kalimat ejaan braille',
    text: 'Huruf dapat disusun menjadi kata, lalu kata menjadi kalimat. Kita dapat membaca dengan melihat, meraba huruf Braille, membaca dalam hati, atau mendengarkan bacaan.',
    example: 'Kata BUKU terdiri dari huruf B, U, K, dan U.',
  },
  {
    id: 'arithmetic',
    title: 'Berhitung: tambah dan kurang',
    keywords: 'hitung itung ngitung matematika angka bilangan jumlah tambah nambah penjumlahan plus kurang ngurang pengurangan kali perkalian bagi pembagian berapa',
    text: 'Penjumlahan menggabungkan jumlah. Pengurangan mengambil sebagian dari jumlah. Benda nyata, jari, gambar, atau alat hitung dapat membantu berhitung.',
    example: 'Ada 2 pensil lalu ditambah 1 pensil. Hitung: 1, 2, 3. Jadi jumlahnya 3 pensil.',
  },
  {
    id: 'shapes-patterns',
    title: 'Bentuk, warna, dan pola',
    keywords: 'bentuk warna pola urutan lingkaran segitiga persegi persegi panjang merah biru hijau berulang berikutnya',
    text: 'Benda dapat dikelompokkan menurut bentuk, warna, atau ciri lainnya. Pola adalah urutan yang berulang.',
    example: 'Pola merah, biru, merah, biru. Setelah biru, warna berikutnya merah.',
  },
  {
    id: 'communication',
    title: 'Komunikasi dan kebutuhan',
    keywords: 'komunikasi bicara ngomong berbicara menjawab menyampaikan pesan kebutuhan perasaan senang sedih lelah bingung isyarat tulisan gambar simbol AAC bantuan tolong',
    text: 'Pesan dan kebutuhan dapat disampaikan dengan kata, tulisan, gambar, simbol, alat komunikasi, atau bahasa isyarat. Beri waktu kepada orang lain untuk menyampaikan pesannya. Kita tidak harus menatap mata atau memakai suara untuk berkomunikasi.',
    example: 'Saat lelah, kamu bisa mengucapkan, menulis, atau menunjukkan kartu bertuliskan “istirahat”.',
  },
  {
    id: 'daily-routines',
    title: 'Rutinitas dan kemandirian',
    keywords: 'mandiri kemandirian rutinitas kegiatan jadwal urutan checklist daftar perlengkapan sekolah tas buku alat tulis cuci tangan langkah bantuan',
    text: 'Rutinitas adalah kegiatan yang biasa dilakukan berulang. Jadwal atau daftar dapat membantu mengingat urutan kegiatan. Setiap orang boleh melakukan kegiatan dengan mandiri atau meminta bantuan yang dibutuhkan.',
    example: 'Daftar perlengkapan sekolah dapat berisi buku, alat tulis, dan botol minum.',
  },
  {
    id: 'safety',
    title: 'Keselamatan dan privasi',
    keywords: 'aman keselamatan bahaya takut rumah sekolah internet privasi pribadi alamat password kata sandi rahasia nomor telepon perundungan bully ejek orang dewasa guru orang tua',
    text: 'Alamat, kata sandi, nomor telepon, dan lokasi adalah informasi pribadi. Jangan membagikannya kepada orang yang tidak dikenal. Jika ada pesan atau perlakuan yang membuat tidak nyaman, berhenti dan ceritakan kepada orang tua, guru, atau orang dewasa tepercaya. Anak tidak bersalah ketika mengalami perundungan.',
    example: 'Jika sebuah permainan meminta alamat rumah, tunjukkan pesan itu kepada orang dewasa tepercaya.',
  },
  {
    id: 'environment',
    title: 'Tumbuhan, hewan, cuaca, dan lingkungan',
    keywords: 'alam lingkungan tumbuhan tanaman hewan binatang kucing anjing pohon air udara cahaya cuaca hujan mendung cerah sampah sebab akibat bersih',
    text: 'Tumbuhan memerlukan air, udara, dan cahaya untuk tumbuh. Hewan memerlukan makanan, air, dan tempat yang sesuai. Kita dapat mengamati makhluk hidup tanpa menyakiti atau mengganggunya. Sebab adalah hal yang membuat sesuatu terjadi; akibat adalah hasilnya.',
    example: 'Jika sampah dibuang ke tempat sampah, halaman lebih mudah dijaga kebersihannya.',
  },
  {
    id: 'time-money',
    title: 'Waktu dan uang',
    keywords: 'waktu jam kalender pagi siang sore malam jadwal uang rupiah belanja harga bayar kembalian',
    text: 'Pagi, siang, sore, dan malam membantu kita membicarakan waktu. Jam, kalender, dan jadwal memberi informasi tentang kegiatan. Uang digunakan untuk membayar barang atau jasa. Saat berbelanja sungguhan, mintalah bantuan orang dewasa tepercaya.',
    example: 'Jika pensil berharga seribu rupiah dan kamu punya dua ribu rupiah, orang dewasa dapat membantu menghitung kembaliannya.',
  },
  {
    id: 'app-navigation',
    title: 'Fitur aplikasi EquiLearn',
    keywords: 'aplikasi equilearn nara materi belajar modul video tontonan kuis latihan profil dashboard beranda simpan tersimpan lanjut berhenti ulangi lanjutkan buka halaman pindah',
    text: 'EquiLearn menyediakan materi, video pembelajaran, kuis, AI Tutor Nara, dan profil. Nara dapat membantu menjelaskan materi dan menjawab pertanyaan belajar. Perintah seperti berhenti, lanjut, dan ulangi berlaku untuk bacaan atau percakapan yang sedang berlangsung. Jika Nara tidak dapat membuka fitur secara langsung, jelaskan fitur yang perlu dipilih dengan singkat.',
    example: 'Kamu dapat berkata, “Aku mau belajar berhitung,” “buka video,” atau “ulangi penjelasannya.”',
  },
];

const wordVariants = new Map(Object.entries({
  nggak: 'tidak', enggak: 'tidak', ngga: 'tidak', gak: 'tidak', ga: 'tidak', gk: 'tidak',
  itung: 'hitung', ngitung: 'hitung', ngitungin: 'hitung', nambah: 'tambah', ngurang: 'kurang',
  bacain: 'baca', bacakan: 'baca', blajar: 'belajar', belajarr: 'belajar', ngomong: 'bicara',
  hp: 'ponsel', gawai: 'ponsel', binatang: 'hewan', tetumbuhan: 'tumbuhan',
}));

function normalizeWords(value) {
  return value.toLocaleLowerCase('id-ID')
    .normalize('NFKD')
    .replace(/[\u0300-\u036f]/g, '')
    .replace(/[^a-z0-9\s]/g, ' ')
    .split(/\s+/)
    .filter(Boolean)
    .map((word) => wordVariants.get(word) ?? word);
}

const normalizedEntries = entries.map((entry) => ({
  ...entry,
  terms: new Set(normalizeWords(`${entry.title} ${entry.keywords}`)),
}));

/** Return a concise, relevance-ranked set of child-friendly lesson notes. */
export function findKnowledge(query, { limit = 3, maxCharacters = 2400 } = {}) {
  const words = normalizeWords(query);
  const meaningfulWords = words.filter((word) => word.length > 2);
  if (meaningfulWords.length === 0) return [];

  const ranked = normalizedEntries.map((entry) => {
    let score = 0;
    for (const word of meaningfulWords) {
      if (entry.terms.has(word)) score += 2;
      else if ([...entry.terms].some((term) => term.length > 4 && term.startsWith(word))) score += 1;
    }
    return { entry, score };
  }).filter((item) => item.score > 0)
    .sort((first, second) => second.score - first.score || first.entry.id.localeCompare(second.entry.id));

  const selected = [];
  let characters = 0;
  for (const { entry } of ranked) {
    if (selected.length >= limit) break;
    const note = `Topik: ${entry.title}\n${entry.text}\nContoh: ${entry.example}`;
    if (characters + note.length > maxCharacters) continue;
    selected.push(note);
    characters += note.length;
  }
  return selected;
}

export function formatKnowledgeContext(query, options) {
  const notes = findKnowledge(query, options);
  return notes.length ? notes.join('\n\n') : '';
}
