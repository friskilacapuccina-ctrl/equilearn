# Audit EquiLearn dan status pengerjaan

Tanggal audit: 9 November 2026.

## Tahap 1 — Kondisi awal

### Struktur dan komponen

- Flutter app: `lib/main.dart`, `lib/auth_flow.dart`, `lib/auth_service.dart`, serta fitur belajar di `lib/learning/`.
- Materi, modul, aktivitas, kuis, dan asesmen tersedia sebagai konstanta lokal di `lib/learning/learning_content.dart`, `assessment_content.dart`, dan `video_content.dart`.
- Backend Node.js tanpa framework berada di `backend/server.mjs`; tes menggunakan `node:test`.
- Tidak ditemukan Supabase, skema SQL, migrasi, Hive, maupun database server. Proyek menggunakan `shared_preferences`.
- Tidak ada instruksi `AGENTS.md` di dalam direktori proyek yang ditemukan saat audit.

### Status fitur

- Berfungsi secara lokal: login demo, dashboard, enam modul lokal, aktivitas dan kuis, asesmen, ringkasan video berbentuk teks, progres lokal, pengaturan aksesibilitas dasar, dan pembacaan materi.
- Suara: TTS memakai `flutter_tts`/mesin suara sistem dengan locale `id-ID`, rate/pitch tetap, dan pemilihan voice Indonesia jika OS menyediakan. Pengakuan suara memakai `speech_to_text`; Windows juga memiliki jalur Whisper lokal yang mengunduh model bila belum ada.
- Tutor: UI chat dapat memakai backend melalui URL build-time. Tanpa endpoint, pratinjau menjelaskan bahwa AI belum aktif. Jawaban khusus dan voice chat Realtime belum terhubung ke aplikasi.
- Data demo: autentikasi bukan verifikasi server; nama/email sesi dan progres disimpan di SharedPreferences. Materi saat ini bukan data dummy kosong, tetapi konten lokal statis, belum dikelola dari server.
- Navigasi suara hanya sebagian: alur dashboard meminta pilihan materi dan ada pengenalan ucapan di pembelajaran. Belum ada command handler global untuk semua perintah yang diminta.

### Database dan keamanan

- Tidak ada tabel database sehingga relasi, RLS, akses guru/admin, dan sinkronisasi lintas perangkat belum tersedia. Tidak dibuat tabel duplikat atau migrasi.
- `.gitignore` mengecualikan `.env` dan memperbolehkan `.env.example`. Backend tidak mencatat isi prompt dan menyaring data pribadi/permintaan berbahaya, memvalidasi ukuran/input, menerapkan CORS dan rate limit per IP, serta tidak mengirim API key ke Flutter.
- Temuan konfigurasi: nama variabel di `backend/.env` adalah `OPENAI_API_KEY`/`OPENAI_MODEL`, sementara server dan `.env.example` awal hanya membaca Gemini. Nilai rahasia tidak dibaca atau ditampilkan dalam audit.
- Backend chat belum memiliki autentikasi pengguna; CORS dan rate limit bukan pengganti autentikasi. Endpoint Realtime yang menerbitkan client secret belum aman untuk dibuka sebelum identitas pengguna dan otorisasi tersedia.

### Aksesibilitas dan kualitas suara

- Banyak kontrol sudah memakai label Semantics, target sentuh besar, teks besar, kontras, petunjuk audio, dan tombol alternatif. Belum ada hasil pengujian TalkBack nyata di perangkat.
- TTS lokal dapat terdengar kaku karena memakai suara bawaan OS dan setelan rate/pitch konstan; kualitas, voice Indonesia, serta pelafalan angka/istilah berbeda antar perangkat. Belum ada uji audio di perangkat.
- Beberapa halaman membuat instance TTS sendiri. Risiko: ucapan bisa bertumpuk saat berpindah konteks; tutor tidak menyediakan kontrol mikrofon/penyelaan terpadu.

## Tahap 2 — Perubahan yang dibuat pada giliran ini

- Backend kini memiliki adapter OpenAI Chat Completions dan memilihnya saat `OPENAI_API_KEY` tersedia; jalur Gemini lama tetap tersedia sebagai fallback.
- Instruksi tutor menyebut Nara, menggunakan bahasa sederhana, serta instruksi keselamatan anak yang sudah ada.
- `.env.example` menampilkan `OPENAI_API_KEY`, `OPENAI_MODEL`, `OPENAI_REALTIME_MODEL`, dan `OPENAI_REALTIME_VOICE` tanpa kredensial.
- Server memvalidasi rentang port dan memberi peringatan aman jika API key belum diatur.
- Dokumentasi menjelaskan Realtime belum diaktifkan karena autentikasi pengguna belum tersedia; Flutter mempertahankan pratinjau/voice perangkat sebagai fallback.
- Sapaan dashboard kini singkat, hanya diputar sekali selama halaman dashboard aktif, mengikuti sakelar preferensi, dan tidak menyalakan mikrofon. Tombol "Pilih materi dengan suara" memulai pengenalan suara setelah tindakan pengguna; perintah lokal untuk memilih modul dan bantuan diarahkan langsung oleh aplikasi.
- Ditambahkan sakelar sapaan otomatis yang disimpan di SharedPreferences. Tinggi kartu dashboard menyesuaikan skala teks agar isi aksesibel tidak terpotong.
- Tes kini mengisolasi SharedPreferences antar kasus. Ditambahkan uji adapter OpenAI dengan fetch tiruan. Perubahan skema database: tidak ada.

## Rencana bertahap

1. Selesaikan koneksi OpenAI berbasis environment dan uji backend/analyze/test; rapikan semua label provider.
2. Ubah sapaan serta identitas asisten menjadi Nara dan lengkapi preferensi suara lokal dengan kontrol yang dapat diuji.
3. Tambahkan pengenalan perintah lokal untuk navigasi/ulang/berhenti/bantuan serta koneksi ke materi lokal yang benar-benar ada.
4. Evaluasi integrasi Realtime setelah autentikasi dan otorisasi sesi dibuat; gunakan client secret sementara dari backend dan jangan pernah memasukkan API key ke Flutter.
5. Rancang autentikasi/database/RLS bersama skema dan kebijakan akses yang jelas sebelum migrasi; saat ini demo lokal tetap dipertahankan.
6. Jalankan analisis Flutter, tes Flutter dan backend, lalu uji perangkat/TalkBack/audio serta offline bila runtime perangkat tersedia.

## Batas verifikasi saat ini

Belum ada Supabase, akun OpenAI yang diverifikasi, server produksi, perangkat Android/TalkBack, atau sesi audio untuk uji pelafalan. Uji kode tidak membuktikan kredensial/provider live berfungsi. Jangan masukkan secret asli ke laporan atau log.

Verifikasi terakhir sebelum stabilisasi: `flutter analyze` berhasil dan `npm test` berhasil (8 tes backend). Catatan di bawah memperbarui status pengujian Flutter tersebut.

## Tahap 3 — Stabilisasi pengujian Flutter

- Audit ulang lima file tes Flutter dan jalankan ulang suite. Kegagalan berasal dari assertion UI lama (status TTS, alur placeholder Kuis, teks progres, dan ringkasan video) serta scroll helper yang mengarah ke scrollable/posisi yang salah atau menargetkan konten yang belum terlihat.
- Sesuaikan tes agar menguji label dan alur aplikasi saat ini, termasuk hub belajar, ringkasan demo, aksesibilitas, kuis, dan asesmen. Tes navigasi modul mengatur preferensi suara/step-by-step khusus agar skenario tes dapat fokus pada alur tap yang diuji.
- Pindahkan akses Logout ke aksi AppBar Profil supaya selalu mudah dijangkau; tombol Logout di isi profil tetap tersedia.
- Hapus diagnostik `print` sementara dari tes.
- Verifikasi terbaru: `flutter test --reporter expanded` lulus (29 tes) dan `flutter analyze` melaporkan tidak ada masalah.
- Verifikasi ini tetap tidak mencakup TalkBack, perangkat audio/mikrofon, kredensial OpenAI live, atau deployment produksi.

## Tahap 4 — Audit kode aksesibilitas dan suara

- Dasar Semantics tersedia pada banyak halaman: judul/heading, label tombol dan kartu, pilihan terpilih, status soal, alternatif ilustrasi, dan beberapa live region. Ini belum membuktikan urutan fokus atau pengumuman aktual TalkBack; perangkat nyata masih diperlukan.
- Izin `RECORD_AUDIO` dan `INTERNET` terdaftar di manifest Android. iOS memiliki `NSMicrophoneUsageDescription` dan `NSSpeechRecognitionUsageDescription`. `speech_to_text` menangani jalur mobile; Windows menggunakan `record` dan Whisper lokal setelah model tersedia.
- Temuan prioritas: pembukaan detail modul dapat menjalankan dialog suara/pengenalan otomatis; kuis juga mulai mendengarkan setelah soal dibacakan. Jalur ini tidak selalu diawali tombol mikrofon eksplisit. Ini tidak selaras dengan pesan preferensi/dashboard yang menyatakan mikrofon tetap mati sampai navigasi suara dipilih.
- Kegagalan STT mobile dapat dikembalikan sebagai hasil kosong dan diinterpretasikan sebagai ucapan tidak dikenal. Future inisialisasi `VoiceGuide` disimpan, sehingga izin yang diberikan setelah penolakan mungkin tidak dicoba ulang oleh instance yang sama.
- TTS memakai beberapa instance page-local selain antrean `VoiceGuide`. Kontrol jeda/ulang tidak seragam; Tutor AI dan ringkasan demo membaca otomatis tanpa kontrol baca ulang/jeda yang jelas. Balasan sukses Tutor AI belum menjadi live region. Teks preferensi menyebut jawaban mikrofon secara umum, tetapi Pretest/Posttest belum memakai STT.
- Rekomendasi sebelum perubahan kode: persetujuan mikrofon yang eksplisit per sesi; status mendengarkan dan pemulihan izin yang diumumkan; bedakan izin ditolak dari ucapan kosong; pusatkan TTS dan hentikan saat rute berubah; sediakan jeda/ulang konsisten; umumkan balasan tutor sukses; samakan teks preferensi dengan fungsi asesmen.
- Tidak ada perubahan kode aplikasi pada tahap audit ini. Panduan uji perangkat dan tabel hasil aktual/status ada di [ACCESSIBILITY_TEST_GUIDE.md](ACCESSIBILITY_TEST_GUIDE.md). Semua pengujian TalkBack/audio perangkat masih berstatus belum diuji.

## Tahap 5 — Perbaikan aksesibilitas dan pengelolaan suara

- **Mikrofon:** detail modul dan kuis tidak memulai pengenalan ucapan otomatis. Jawaban suara memerlukan tombol “Jawab dengan suara”; dashboard memakai tombol navigasi suara yang dapat ditekan kembali untuk membatalkan. Pesan status membedakan izin ditolak/permanen, layanan tidak tersedia, tidak ada ucapan, ucapan tidak dikenali, dan pembatalan. Inisialisasi yang gagal tidak disimpan, sehingga izin dapat dicoba lagi pada pemakaian berikutnya setelah perubahan di Setelan.
- **Konsistensi TTS:** pemakaian `flutter_tts` di login, materi, kuis, asesmen, Tutor AI, dan ringkasan demo diarahkan melalui `VoiceGuide`. Satu instance aplikasi dipakai bersama; bacaan dihentikan saat rute berganti. Pengaturan id-ID, rate 0,43 dan pitch 1,05 diterapkan terpusat. Halaman soal/ringkasan menyediakan ulangi, jeda/lanjutkan, dan berhenti.
- **Tutor AI:** sapaan dan balasan sukses ditandai sebagai live region tanpa memindahkan fokus; status proses/error tetap diumumkan. Riwayat tetap tersedia sebagai teks di halaman.
- **Pengaturan:** deskripsi kini membedakan latihan modul yang mendukung jawaban suara dari pretest/posttest yang masih memakai tombol layar.
- **File implementasi:** `lib/learning/voice_guide.dart`, `lib/main.dart`, `lib/auth_flow.dart`, `lib/learning/module_detail_page.dart`, `lib/learning/quiz_page.dart`, `lib/learning/assessment_page.dart`, `lib/learning/learning_hub_page.dart`, `lib/learning/video_pages.dart`, `lib/learning/ai_tutor_page.dart`, dan `lib/learning/learning_preferences_page.dart`.
- **Tes:** ditambah `test/voice_guide_test.dart` untuk status/izin, tidak ada aktivasi otomatis pada kuis, locale tidak tersedia, hening, pembatalan, kontrol TTS, dan penghentian saat navigasi; `test/ai_tutor_test.dart` memeriksa balasan sukses live region. Verifikasi terbaru: `flutter analyze` bersih; seluruh 37 tes Flutter lulus; seluruh 8 tes backend lulus.
- **Belum diverifikasi:** TalkBack, izin Android sesungguhnya, layanan pengenalan Bahasa Indonesia, suara/pitch, jeda dan perilaku audio saat TalkBack aktif masih harus diuji pada perangkat nyata sesuai `ACCESSIBILITY_TEST_GUIDE.md`. Tes kode dan mock plugin bukan bukti pengujian perangkat.

Tidak ada perubahan autentikasi, database, Supabase, Realtime, kredensial, atau fitur navigasi suara.
