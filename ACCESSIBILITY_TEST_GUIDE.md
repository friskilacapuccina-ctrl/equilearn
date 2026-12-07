# Panduan Uji Aksesibilitas dan Suara EquiLearn

Panduan ini untuk pengujian manual pada perangkat nyata, terutama Android dengan TalkBack. Pengujian kode dan widget tidak membuktikan pengalaman TalkBack, kualitas TTS, dukungan bahasa STT, atau izin mikrofon di perangkat. **Belum ada hasil perangkat nyata yang dicatat dalam dokumen ini.** Isi kolom aktual dan status setelah setiap langkah diuji.

## Persiapan

1. Gunakan ponsel Android dengan TalkBack, suara Bahasa Indonesia pada layanan Text-to-Speech, layanan pengenalan suara Bahasa Indonesia, dan mikrofon yang berfungsi.
2. Pasang build EquiLearn yang akan diuji. Catat model perangkat, versi Android, versi aplikasi/build, bahasa sistem, layanan TTS, layanan pengenalan suara, dan apakah internet aktif.
3. Gunakan akun demo dan data buatan. Jangan ucapkan alamat, nomor telepon, kata sandi, atau data anak yang sebenarnya.
4. Sambungkan earphone bila tersedia. Siapkan cara menghentikan TalkBack dan TTS secara terpisah agar sumber suara dapat dikenali.

## Mengaktifkan TalkBack di Android

1. Buka **Setelan → Aksesibilitas → TalkBack**. Nama dan posisi menu dapat berbeda menurut merek dan versi Android.
2. Aktifkan TalkBack dan ikuti konfirmasi yang muncul. Jika pintasan tombol volume sudah dikonfigurasi, pintasan itu juga dapat dipakai.
3. Geser ke kanan/kiri untuk berpindah elemen. Ketuk sekali untuk mendengar fokus; ketuk dua kali untuk menjalankan elemen. Gunakan gerakan TalkBack untuk menggulir.
4. Pastikan volume media dan aksesibilitas cukup terdengar. Catat apabila TalkBack menyebut label kosong, label berulang, fokus meloncat, atau fokus tidak terlihat.
5. Untuk menguji izin mikrofon, buka **Setelan → Aplikasi → EquiLearn → Izin → Mikrofon**. Untuk pengujian penolakan, pilih **Jangan izinkan**; pada kasus lain, pilih izinkan dan uji ulang setelah menutup/membuka aplikasi.

## Langkah uji dan pencatatan

Untuk setiap baris, lakukan langkah berurutan dengan TalkBack aktif. Pada fitur suara, uji pula satu kali dengan TalkBack nonaktif untuk membedakan suara aplikasi dari ucapan pembaca layar. Isi aktual dengan apa yang benar-benar terjadi, termasuk kata yang dibacakan, keterlambatan, fokus, izin, dan pesan kesalahan. Gunakan status **Lulus**, **Gagal**, atau **Tidak dapat diuji** setelah hasil aktual dicatat. Biarkan sebagai **Belum diuji** sampai perangkat nyata digunakan.

| nomor | fitur | langkah pengujian | hasil yang diharapkan | hasil aktual | status |
|---:|---|---|---|---|---|
| 1 | Aktivasi TalkBack | Aktifkan TalkBack, buka EquiLearn, lalu geser fokus dari awal halaman login ke bawah dan kembali. | Fokus mulai pada judul/isi login, bergerak satu per satu secara berurutan, dan tidak terjebak pada elemen dekoratif. | Belum diuji | Belum diuji |
| 2 | Login | Dengarkan judul, kolom email, kata sandi, tombol tampilkan kata sandi, Masuk, dan Daftar. Coba kirim formulir kosong. | Kolom menyebut nama dan jenisnya; tombol ikon punya nama tindakan; validasi dibacakan dan fokus mudah ditemukan. | Belum diuji | Belum diuji |
| 3 | Dashboard dan navigasi | Geser melalui sapaan, tombol navigasi suara, ringkasan progres, pengaturan, kartu belajar, dan navigasi bawah. Aktifkan Beranda/Belajar/Tersimpan/Profil. | Nama tindakan dan tujuan tiap kontrol jelas; kartu menyebut materi, status, dan tindakan; status progres tidak bergantung pada warna/gambar saja. | Belum diuji | Belum diuji |
| 4 | Status mikrofon di dashboard | Dengan izin mikrofon aktif, pilih tombol navigasi suara dan dengarkan status sebelum, selama, dan sesudah pengenalan. | TalkBack mengumumkan kapan aplikasi siap mendengar dan kapan berhenti; tindakan mulai mendengar hanya terjadi setelah pengguna memilih navigasi suara. | Belum diuji — ada risiko alur materi/kuis lain memulai dengar otomatis (lihat temuan audit). | Belum diuji |
| 5 | Profil | Buka Profil, navigasikan nama/email dan tombol Logout di AppBar serta tombol Logout di isi halaman. Uji logout. | Identitas akun dibacakan sebagai teks; tombol logout memiliki nama yang jelas; logout mengembalikan ke login tanpa fokus tersesat. | Belum diuji | Belum diuji |
| 6 | Daftar enam modul | Buka Materi Pembelajaran. Lewati seluruh enam kartu dengan TalkBack; catat judul, ringkasan, status, dan aksi tiap kartu. | Keenam modul dapat ditemukan; label tidak hanya menyebut ikon; status mulai/progres/selesai terbaca. | Belum diuji | Belum diuji |
| 7 | Detail modul dan posisi | Buka satu modul dari tiap kelompok. Dengarkan judul, tujuan, bagian, urutan bagian, status bagian, dan kontrol kembali. Ulangi pada layar kecil bila ada. | Judul/heading mudah dikenali; posisi bagian diketahui; fokus mengikuti urutan materi lalu aktivitas; tombol kembali kembali ke daftar modul. | Belum diuji | Belum diuji |
| 8 | TTS materi | Pada detail modul, aktifkan “Bacakan seluruh materi”. Dengarkan pengucapan istilah, angka, dan tanda baca sampai selesai. | Suara Bahasa Indonesia jelas dan tidak terlalu cepat; isi yang dibaca sesuai urutan teks; pengguna tahu kapan bacaan dimulai/selesai. | Belum diuji | Belum diuji |
| 9 | Ulangi dan jeda materi | Mulai bacaan, pilih “Jeda bacaan”, lalu “Lanjutkan materi”. Ulangi bacaan dan pindah ke bagian sebelumnya/berikutnya. | Jeda segera menghentikan bacaan, lanjutkan tidak mengulang bagian secara membingungkan, dan pengguna dapat meminta bacaan ulang. | Belum diuji | Belum diuji |
| 10 | Aktivitas modul | Selesaikan atau buka aktivitas. Dengarkan instruksi dan tiap pilihan, pilih satu jawaban dengan TalkBack, lalu dengarkan umpan balik. | Setiap pilihan dibacakan berbeda dan status terpilih diumumkan; umpan balik menyebut benar/salah dan langkah selanjutnya. | Belum diuji | Belum diuji |
| 11 | Kuis | Masuk kuis, dengarkan nomor soal, soal, pilihan, jawaban, umpan balik, tombol berikutnya, hasil, ulangi, dan kembali. | Nomor/posisi soal jelas; pilihan mengumumkan A/B/C/dst. dan status terpilih; hasil diumumkan dan dapat dicapai dengan fokus. | Belum diuji | Belum diuji |
| 12 | Jawab kuis dengan suara | Masuk kuis. Pastikan mikrofon tetap mati. Pilih “Jawab dengan suara”, izinkan mikrofon bila diminta, ucapkan jawaban, lalu uji “Berhenti mendengarkan”. | Mikrofon baru aktif setelah tombol dipilih; status mulai/berhenti dan hasil ucapan diumumkan; jawaban tap tetap tersedia. | Belum diuji pada perangkat nyata — kode meminta tindakan eksplisit; tes widget memeriksa tidak ada inisialisasi sebelum tombol. | Belum diuji |
| 13 | Pretest dan posttest | Dari menu Belajar, buka kedua asesmen. Dengarkan soal dan empat pilihan; pilih, mundur/maju, periksa jawaban, kumpulkan, tinjau skor, ulangi, lalu kembali belajar. | Jenis asesmen dan posisi soal jelas; pilihan tersimpan saat berpindah; skor dan ringkasan dibacakan/terakses. Periksa apakah jawaban suara benar-benar tersedia atau hanya pilihan layar. | Belum diuji — implementasi asesmen saat ini memakai TTS dan tombol, tanpa kontrol STT di halaman. | Belum diuji |
| 14 | Ringkasan video demo | Buka ringkasan demo, dengarkan alternatif teks, status ringkasan, dan tombol tandai selesai. | Halaman menyatakan bahwa video asli tidak tersedia; alternatif teks dapat dibaca; status selesai diumumkan tanpa mengandalkan warna. | Belum diuji | Belum diuji |
| 15 | Tutor AI | Buka Tutor AI. Dengarkan sapaan, navigasikan chip pertanyaan, kolom pesan, Kirim, indikator proses, balasan, error, dan Coba lagi. | Semua kontrol memiliki nama jelas; balasan baru diumumkan walau fokus masih di kolom pesan; error dan tindakan pemulihan dibacakan. | Belum diuji pada perangkat nyata — balasan sukses kini live region dan diuji pada semantics Flutter. | Belum diuji |
| 16 | Izin mikrofon diberikan | Tekan navigasi suara saat izin belum pernah diberikan. Izinkan mikrofon, ucapkan nama topik yang didukung, dan pastikan materi yang cocok dibuka. | Alasan izin mudah dipahami; setelah izin diberikan, pengenalan Bahasa Indonesia bekerja atau menyampaikan keterbatasan dengan jelas; navigasi layar tetap bisa dipakai. | Belum diuji | Belum diuji |
| 17 | Izin mikrofon ditolak | Tolak izin saat diminta. Coba navigasi suara, menjawab suara, dan lanjutkan dengan tombol layar. Setelahnya, berikan izin melalui Setelan dan coba lagi tanpa memaksa aplikasi dimulai ulang. | Aplikasi tidak macet; pengguna menerima pesan izin ditolak dan petunjuk Setelan; tombol layar tetap berfungsi; izin baru dicoba kembali pada tindakan berikutnya. | Belum diuji pada perangkat nyata — Future gagal tidak disimpan dan status izin ditolak dicakup tes unit. | Belum diuji |
| 18 | Ucapan kosong/tidak dikenal | Saat mendengarkan, diam sampai batas waktu atau ucapkan topik/jawaban yang tidak dikenal. Ulangi sekali dengan kata yang didukung. | Pesan menyatakan ucapan belum tertangkap, memberi contoh singkat, menyediakan coba lagi dan pilihan layar, lalu menghentikan mikrofon setelah batas waktu. | Belum diuji | Belum diuji |
| 19 | Hentikan dengar dan navigasi keluar | Mulai pengenalan suara lalu gunakan kontrol jeda/kembali atau pindah halaman. Pastikan indikator dan mikrofon berhenti. | Tidak ada rekaman/pengenalan berlanjut setelah pengguna berhenti atau meninggalkan konteks; status berhenti disampaikan. | Belum diuji | Belum diuji |
| 20 | TalkBack dan TTS bersamaan | Aktifkan TalkBack, mulai bacaan aplikasi, gerakkan fokus, pilih jeda, lalu lanjutkan. Ulangi di tutor AI dan ringkasan demo. | Ucapan TalkBack dan aplikasi tidak saling menutupi; kontrol TalkBack tetap terdengar; jeda menghentikan suara aplikasi tanpa mematikan TalkBack. | Belum diuji pada perangkat nyata — TTS aplikasi kini memakai satu VoiceGuide bersama dengan rate/pitch terpusat. | Belum diuji |
| 21 | Dua bacaan berdekatan | Mulai sapaan/bacaan, segera buka halaman lain atau picu balasan tutor. Dengarkan apakah ucapan lama berhenti sebelum ucapan baru. | Hanya ada satu suara aplikasi pada satu waktu; pindah halaman menghentikan bacaan lama; TalkBack tidak ikut terhenti. | Belum diuji pada perangkat nyata — tes widget memeriksa stop TTS saat rute aplikasi berganti. | Belum diuji |

## Rekap sesi perangkat

- Perangkat/model: ______________________________
- Android/build aplikasi: ________________________
- TalkBack versi/bahasa: _________________________
- Mesin TTS dan voice Bahasa Indonesia: __________
- Mesin STT dan locale yang tersedia: ____________
- Kondisi jaringan: ______________________________
- Tanggal/penguji: _______________________________
- Isu yang menghalangi penyandang tunanetra menyelesaikan alur: _______________________________
- Tindak lanjut yang disepakati: ____________________________________________________________

## Catatan kode sebelum pengujian

Audit kode menemukan risiko awal berikut. Ini bukan hasil perangkat; verifikasi melalui tabel di atas sebelum menyimpulkan dampaknya:

1. Masuk ke detail modul dapat menjalankan rangkaian bacaan dan `listenOnce`; kuis juga memanggil pengenalan suara setelah membaca soal. Default baca-suara aktif, sehingga jalur ini berpotensi meminta/menyalakan mikrofon setelah navigasi biasa.
2. Label Semantics luar tombol navigasi suara di dashboard tetap menyebut “Pilih materi dengan suara” ketika teks visual berubah menjadi “Sedang mendengarkan”. Verifikasi apa yang diumumkan TalkBack selama status berubah.
3. `VoiceGuide` menyimpan Future hasil inisialisasi. Bila izin ditolak, pemberian izin melalui Setelan mungkin tidak dicoba ulang oleh instance yang sama. Jalur dashboard juga dapat mengubah error saat mendengarkan menjadi pesan “belum menangkap materi”.
4. TTS tersebar pada Login, modul, kuis, asesmen, tutor, video demo, serta VoiceGuide. Beberapa halaman membaca otomatis tanpa tombol jeda/ulang yang konsisten; perpindahan halaman dan TalkBack perlu diuji untuk mendeteksi ucapan bertumpuk.
5. Balasan sukses tutor tidak diberi `liveRegion`, sedangkan indikator proses dan error memilikinya. TalkBack mungkin tidak mengumumkan jawaban jika fokus tetap pada kolom atau tombol kirim.
6. Teks preferensi menyebut jawaban dapat memakai mikrofon, tetapi halaman Pretest/Posttest saat ini hanya menyediakan TTS dan tombol jawaban.

Rekomendasi di atas berasal dari audit sebelum perbaikan. Status implementasi kode setelah perbaikan tahap 3:

- Listening hanya dimulai setelah tombol navigasi suara dashboard atau tombol suara kuis/aktivitas dipilih. Tombol aktif dapat menghentikan sesi.
- Pesan izin, layanan, ucapan kosong, ucapan tidak dikenal, dan pembatalan dipisahkan; izin permanen memberi arahan ke Setelan. Inisialisasi gagal dicoba ulang pada tindakan suara selanjutnya.
- Login, materi, kuis, asesmen, Tutor AI, dan ringkasan demo memakai VoiceGuide bersama. Navigasi menghentikan suara aplikasi; kontrol ulangi/jeda/lanjut/berhenti tersedia pada soal kuis dan ringkasan demo.
- Balasan sukses tutor memakai live region tanpa pemindahan fokus paksa. Teks preferensi menyebut asesmen menggunakan tombol layar.

Perubahan tersebut belum diuji dengan TalkBack, layanan STT/TTS, atau mikrofon perangkat nyata. Kolom hasil aktual dan status perangkat di tabel tetap **Belum diuji** sampai seorang penguji menjalankan langkahnya pada perangkat. Hasil tes otomatis tercatat di `AUDIT_AND_ROADMAP.md`.
