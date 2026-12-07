# Laporan Audit EquiLearn — Kesiapan Mobile & Rencana Migrasi Expo

Tanggal audit: 2 Desember 2026
Ruang lingkup: seluruh struktur proyek (`lib/`, `backend/`, `third_party/`, konfigurasi platform). **Tidak ada kode yang diubah** — dokumen ini hanya laporan.
Metode: pembacaan langsung seluruh kode sumber utama, verifikasi silang klaim kunci, plus dua analisis paralel (audit UI/UX mobile dan audit bug/fitur). Catatan: `backend/.env` berisi nilai aktif; hanya nama variabel yang dicatat, tidak ada rahasia yang ditampilkan.

---

## Ringkasan Eksekutif

1. **Framework: Flutter (Dart SDK ^3.13.3), Material 3 — bukan React Native/Expo.** Expo hanya bisa menjalankan React Native; Flutter **tidak bisa** dijalankan di Expo Go. Jika tujuan hanya menguji aplikasi di HP, **tidak perlu migrasi** — cukup `flutter run` atau build APK.
2. **Kesiapan mobile sudah cukup baik di permukaan**: bottom `NavigationBar` untuk layar <900px, `SafeArea` di 15 dari 16 `Scaffold`, nol scroll horizontal, breakpoint responsif (900/600/560/420/380), target sentuh tema 48–56px, izin mikrofon lengkap di Android & iOS.
3. **Namun masih banyak jejak pengembangan web desktop**: pesan error yang ditulis khusus Chrome dipakai di semua platform, layout halaman AI Tutor yang bisa overflow di HP, navigasi ganda (bottom bar + tombol back di semua halaman), highlight tab yang tidak sinkron dengan rute aktif, menu "Lainnya" yang menyembunyikan fitur penting.
4. **5 bug kritis terverifikasi** (lihat §2.1): jalur "Kembali Belajar" memicu instance TTS kedua + preferensi suara diabaikan; default preferensi kontradiktif dalam satu file; pesan izin mikrofon Chrome-only; endpoint transkripsi tanpa validasi HTTPS di release; path transkripsi bisa 404 permanen.
5. **Fitur "belum terhubung"**: notifikasi & "Lihat semua" hanya snackbar placeholder; chip "Yuk, mulai! →" tidak bisa ditekan; pilihan suara Nara tidak pernah dipulihkan setelah restart; `GET /health` tidak pernah dipanggil aplikasi; Realtime voice memang sengaja belum diaktifkan (ada di dokumentasi).
6. **whisper_ggml hanya aktif di Windows** — deklarasi plugin hanya `windows: ffiPlugin`, folder `android/` tidak pernah dibangun. Di Android/iOS ia hanya kode mati.

---

## 1. Tech Stack & Kompatibilitas Mobile

### 1.1 Framework

| Aspek | Kondisi |
|---|---|
| Framework UI | **Flutter** (Dart `^3.13.3`), Material 3 (`useMaterial3: true`) |
| Bukan | React Native / Expo — tidak ada `package.json` aplikasi, `app.json`, atau file JS/TS di sisi klien |
| Platform target | Android, iOS, **Web** (folder `web/`), **Windows** (folder `windows/`), macOS |
| Kode kondisional | `kIsWeb` / `Platform.isWindows` / import kondisional (`video_embed_web.dart` vs `_stub`, `whisper_platform*`) |

### 1.2 Dependensi Flutter (dari `pubspec.yaml` + `pubspec.lock`)

| Paket | Versi | Peran | Status mobile |
|---|---|---|---|
| `flutter_tts` | **4.2.5 (path: `third_party/flutter_tts`)** | Text-to-speech | ✅ Dipakai — fork lokal (ada folder `example/` besar ikut ter-bundle; tidak ada patch yang terlihat wajib) |
| `speech_to_text` | ^7.5.0 | Speech-to-text (mobile/web) | ✅ Jalur utama STT di Android/iOS/Web |
| `record` | ^7.1.2 | Rekaman audio | ⚠️ Hanya dipakai jalur Windows/Whisper; overlap izin mikrofon dengan `speech_to_text` di iOS |
| `whisper_ggml` | **2.8.1 (path: `third_party/whisper_ggml`)** | Whisper lokal (FFI) | ⚠️ **Windows-only** — pubspec hanya mendeklarasikan `windows: ffiPlugin: true`; folder `android/src/whisper/CMakeLists.txt` ada tetapi **tanpa `android/build.gradle` sehingga tidak pernah dibangun** |
| `http` | ^1.6.0 | Klien HTTP | ✅ |
| `shared_preferences` | ^2.5.3 | Penyimpanan lokal | ✅ |
| `url_launcher` | ^6.3.2 | Buka tautan | ✅ |
| `universal_io` | ^2.3.1 | API `Platform` lintas platform | ✅ |
| `web` | ^1.1.1 | API web | ✅ |
| `cupertino_icons` | ^1.0.8 | Ikon iOS | ❌ **Tidak terpakai** — nol referensi `CupertinoIcons` di `lib/` maupun `test/` (terverifikasi via grep) |
| `flutter_lints` | ^6.0.0 (dev) | Lint | ✅ |

### 1.3 Backend (`backend/`)

- **Node.js ≥20, ESM (`type: module`), tanpa framework** (murni `node:http`), **tanpa dependensi npm** (`dependencies: {}`).
- Endpoint:
  - `GET /health` — status konfigurasi (tidak pernah dipanggil aplikasi).
  - `POST /api/chat` — chat tutor (payload ≤500 karakter, riwayat ≤8 pesan).
  - `POST /api/transcribe` — transkripsi WAV (≤5 MB).
- Provider: **OpenAI** (default, `gpt-4o-mini` + `gpt-transcribe`) atau **Gemini** (`gemini-3.8-flash`) — dipilih via `AI_PROVIDER`; key hanya di `.env` server.
- Pengaman: validasi input, pola data pribadi & permintaan berbahaya (regex), CORS (`ALLOWED_ORIGINS`), rate limit **20 req/menit/IP (gabungan chat+transkripsi)**, redaksi API key di log.
- `knowledge_base.mjs` — konteks materi lokal untuk jawaban fallback.
- Status: `backend/.env` **berisi nilai aktif** (nama variabel: `OPENAI_API_KEY`, `OPENAI_MODEL`, `HOST`, `PORT`, `ALLOWED_ORIGINS`, `AI_PROVIDER`, `GEMINI_API_KEY`, `GEMINI_MODEL`, `GEMINI_AUDIO_MODEL`).

### 1.4 Izin platform (terverifikasi)

| Platform | Izin | Status |
|---|---|---|
| Android (`AndroidManifest.xml`) | `RECORD_AUDIO`, `INTERNET` + `<queries>` RecognitionService | ✅ Lengkap |
| iOS (`Info.plist`) | `NSMicrophoneUsageDescription`, `NSSpeechRecognitionUsageDescription` (teks Bahasa Indonesia) | ✅ Lengkap |
| Orientasi | iOS: potret + lanskap; Android: `configChanges` fleksibel | ⚠️ Tidak ada lock/adaptasi orientasi di kode |

### 1.5 Penilaian kesiapan mobile

**Sudah siap:** bottom nav, SafeArea konsisten, responsivitas breakpoint, tema sentuh besar, Material 3, Semantics aksesibilitas, izin lengkap, storage lokal berfungsi, backend terisolasi dari API key.

**Belum siap:** pesan error web-only, layout AI Tutor, navigasi ganda & highlight salah, preferensi suara tidak persist, endpoint transkripsi tanpa kebijakan HTTPS release, tanpa penanganan landscape.

---

## 2. Masalah & Bug Potensial

### 2.1 Bug kritis (Tinggi) — semua terverifikasi langsung dari kode

**T1. Jalur "Kembali Belajar" melepas `preferences` & `voiceGuide` → instance TTS kedua + preferensi diabaikan**
- `lib/learning/assessment_page.dart:459`: `ModulesPage(progress: widget.progress)` — tanpa `preferences`, tanpa `voiceGuide` (terverifikasi).
- Akibat: `ModulesPage` melewatkan pengumuman suara (guard `voiceGuide != null` di `modules_page.dart:58`); `ModuleDetailPage` membuat **`VoiceGuide()` baru** (`module_detail_page.dart:54`) → dua engine TTS hidup bersamaan (ucapan tumpang tindih).
- Kontradiktif: bacaan otomatis menyala (`readAloud ?? true`, baris 60/583) sementara kontrol jeda/berhenti disembunyikan (`?? false`, baris 676/710) — pengguna melihat "suara sedang mati" sementara Nara membacakan materi tanpa tombol henti.

**T2. Default fallback preferensi tidak konsisten dalam satu file**
- `module_detail_page.dart`: `readAloud ?? true` (baris 60, 583) vs `readAloud ?? false` (676, 710); `stepByStep ?? true` (534) vs `?? false` (581) — terverifikasi.
- Dampak: narasi jalan sementara UI menyembunyikan kontrol; bug hanya muncul di jalur tanpa `preferences` sehingga lolos pengujian.

**T3. Pesan izin mikrofon & "layanan tidak tersedia" selalu berbahasa Chrome**
- `voice_guide.dart:585-592` (terverifikasi): "…ikon pengaturan situs pada bilah alamat **Chrome**", "Pastikan **Chrome** terhubung ke internet…" — dipanggil di **semua platform** (Android/iOS/Windows/web) dari `main.dart:801`, `quiz_page.dart:74`, `module_detail_page.dart`, `modules_page.dart:353`, `ai_tutor_page.dart:81`.
- Dampak: instruksi mustahil dilakukan di HP → anak/pendamping mengira fitur suara rusak.

**T4. Endpoint `/api/transcribe` tidak divalidasi HTTPS di build release**
- `voice_guide.dart:92-128`: blok default & validasi hanya berjalan saat `kDebugMode` (baris 97, 109, 120, 124 — terverifikasi); **tanpa pemeriksaan skema sama sekali**.
- Bandingkan `ai_tutor_service.dart:326-333` yang menolak non-HTTPS di release → chat aman/preview, tetapi **rekaman suara anak tetap dikirim via HTTP plaintext**.

**T5. Path transkripsi bisa menghasilkan `//api/transcribe` → 404 permanen**
- `voice_guide.dart:102-107`: bila `EQUILEARN_TUTOR_API_URL` di-set tanpa path (mis. `https://host`), hasilnya `'//api/transcribe'` → `new URL` menginterpretasikan `api` sebagai host → 404. Chat tetap hidup sehingga sulit ditebak.

### 2.2 Bug sedang

| # | Temuan | Lokasi | Dampak |
|---|---|---|---|
| S1 | Rate limiter chat+transkripsi **digabung** (20/menit per IP; semua klien lokal berbagi `127.0.0.1`) | `server.mjs:451,481,537` | Sesi suara (dashboard 2×, kuis, tutor) mudah kena 429 → navigasi suara berhenti |
| S2 | Klien **membuang semua kode error server** (429/503/400 tampil sama); `GET /health` tidak pernah dipanggil | `ai_tutor_service.dart:276-289` | Backend mati / rate-limit / key kosong tidak bisa dibedakan pengguna |
| S3 | `VoiceStatus.listening` (guard rute sibuk) dianggap kegagalan → loop navigasi suara & percakapan AI **berhenti sendiri** | `voice_guide.dart:371-376`, `main.dart:836-841`, `ai_tutor_page.dart:123-125` | Fitur suara mati dengan pesan membingungkan |
| S4 | `pause`/`resume` TTS tidak didukung web/Windows → resume memanggil `speak()` ulang = **dua ucapan bersamaan** atau mulai dari awal | `voice_guide.dart:992-1020` | Suara tumpang tindih (khususnya Chrome) |
| S5 | Cek generasi `speak()` dilakukan **sebelum** `awaitSpeakCompletion`, tidak sesudah → "berhenti/navigasi" kadang tidak menghentikan ucapan | `voice_guide.dart:968-989` | Suara lanjut setelah rute berganti |
| S6 | **Pilihan suara Nara tidak pernah dipulihkan** — `selectVoiceByName()` hanya didefinisikan, tidak pernah dipanggil (terverifikasi: 1 match = definisi saja) | `voice_guide.dart:1131`, `learning_preferences.dart:37-53` | Setelah restart, pilihan suara kembali ke default |
| S7 | `LearningPreferencesController.ready` tidak pernah ditunggu; `_voiceName` direstore tanpa guard → race di awal aplikasi | `learning_preferences.dart:17,35,53,65-75` | Preferensi suara bisa tertimpa |
| S8 | Instance `VoiceGuide` per halaman masih tersisa — jalur "Hub → Video" benar-benar membuat instance kedua | `learning_hub_page.dart:81` → `video_pages.dart:243-244`; fallback serupa di `quiz_page.dart:42`, `assessment_page.dart:46`, `auth_flow.dart:41` | Dua engine TTS hidup bersamaan |
| S9 | Toggle "Bacakan materi" hanya dihormati di modul/dashboard/welcome — **kuis, asesmen, video, dan tutor selalu membacakan otomatis** | `quiz_page.dart`, `assessment_page.dart`, `video_pages.dart:221-254`, `ai_tutor_page.dart:60-66` | Melanggar janji UI preferensi |
| S10 | `_containsAny` memakai **pencocokan substring** pada seluruh transkrip (`tes`→"kertas", `ajar`→"menjajarkan", `nara`→"narasi") + daftar kata dobel | `main.dart:871-890, 892-994` | Navigasi suara salah sasaran |

### 2.3 Bug rendah (ringkas)

- **R1** Pesan privasi diucapkan diawali "Balasan belum tersedia…" (sisa pesan error) — `ai_tutor_page.dart:194-199`.
- **R2** Semua error jalur Whisper Windows dilaporkan sebagai "izin mikrofon" — `voice_guide.dart:952-956, 418-423`.
- **R3** Migrasi sesi auth gagal total bila JSON baru korup (satu `try` untuk decode + migrasi) — `auth_service.dart:76-105`.
- **R4** `notifyListeners()` berpotensi setelah `dispose()` (restore asinkron) — `learning_progress.dart:183`, `learning_preferences.dart:59`, `auth_service.dart:110`.
- **R5** `VoiceGuideRouteObserver` tidak menangani `didReplace`/`didRemove` (dipakai `pushReplacement` di `module_detail_page.dart:497`) — `main.dart:1801-1818`.
- **R6** Dashboard tidak membatalkan `listenOnce` saat State dibuang (logout) → mikrofon menyala sampai timeout 8 detik — `main.dart:763-773`.
- **R7** `static Set` pengumuman daftar materi hanya sekali per aplikasi + menahan referensi (kebocoran) — `modules_page.dart:331,341-346`.
- **R8** Cabang "belum ada suara perangkat" kode mati (fallback selalu disisipkan) — `learning_preferences_page.dart:210-228`.
- **R9** Default server hanya `127.0.0.1` → perangkat fisik selalu mode preview tanpa `--dart-define` — `server.mjs:632`, `voice_guide.dart:120-127`.
- **R10** Dependensi: `cupertino_icons` mati; `speech_to_text`+`record` overlap izin iOS; `flutter_tts` vendored lengkap folder `example/` (membuat bundle besar); `whisper_ggml` windows-only; paket transitive `jni` ikut dibangun di Windows.
- **R11** Prompt pembuka chat ±437 karakter dengan limit server 500 → penambahan satu judul modul membuat **pesan pertama selalu gagal 400** — `ai_tutor_page.dart:49-52`, `server.mjs:116`.
- **R12** Blokir privasi memeriksa **pesan + seluruh history** → percakapan "macet" dengan jawaban sama sampai pola keluar dari jendela 8 — `server.mjs:558-562`.
- **R13** Auth demo tak pernah gagal → cabang error login kode mati (memang didokumentasikan sebagai demo) — `auth_service.dart:23-52`.
- **R14** Penyimpanan progres **berfungsi baik** (antrian save anti-race, skema konsisten, korup ditelan); catatan: tanpa migrasi key legacy `equilearn.support.v1.*` → preferensi build lama di-reset ke default (suara menyala lagi).

### 2.4 Fitur yang belum terhubung / placeholder

| Fitur | Kondisi |
|---|---|
| Notifikasi | Snackbar "akan segera tersedia" — `main.dart:1026` |
| "Lihat semua" | Snackbar placeholder — `main.dart:1121` |
| Chip "Yuk, mulai! →" | Terlihat seperti CTA tapi **tidak tappable** — `main.dart:1379-1395` |
| Pretest/Posttest | Hanya 3 ketukan: Lainnya → Kuis → kartu; tanpa akses langsung |
| "Cara Belajar" | Hanya dari Dashboard — hilang setelah pindah halaman |
| Realtime voice | Reserved di `.env.example`; memang belum diimplementasikan (butuh autentikasi sesi) — sesuai dokumentasi |
| Tutor AI tanpa backend | Mode preview lokal (jawaban berbasis kata kunci) — berfungsi sesuai desain |
| Health check | `GET /health` tidak pernah dipanggil aplikasi |

---

## 3. Audit UI/UX Mobile

### 3.1 Yang sudah baik (pertahankan)

- **Bottom `NavigationBar`** untuk layar <900px dengan sidebar desktop ≥900px — breakpoint bersih di `_ResponsiveLearningShell` (`main.dart:516-667`).
- **`SafeArea` di 15 dari 16 `Scaffold`** (hanya layar loading `main.dart:322` yang tidak) + bottom sheet & nav bar sudah aman.
- **Nol scroll horizontal** di seluruh aplikasi (terverifikasi grep).
- **Breakpoint responsif** 900/600/560/420/380; padding menyesuaikan (<600 → 16px); grid 1 kolom di HP.
- **Tema sentuh besar**: tombol 48–56px, `MaterialTapTargetSize.padded`, `minTileHeight` 60–76px.
- **Halaman contoh terbaik**: `assessment_page.dart` (tombol Sebelumnya/Berikutnya menumpuk <380px, opsi ≥62px), `welcome_page.dart`, `auth_flow.dart` (keyboard aman via scroll + minHeight), `learning_preferences_page.dart` (`SwitchListTile.adaptive`).

### 3.2 Temuan Tinggi

**T1. Halaman AI Tutor bisa overflow / area chat menyusut jadi hampir nol di HP**
- `ai_tutor_page.dart:338-446`: `Column` tetap (tidak scroll) dengan `Expanded` hanya untuk ListView chat; di atasnya banner prototipe (±75px) + tombol suara (60px) + `VoicePlaybackControls` 3 tombol 2 baris (±100px) + label + 3 chip (±70px); di bawah `Expanded` masih ada 3 anak (indikator, catatan permanen, composer). Dengan `NavigationBar` 68px + inset, area chat tersisa ~40px pada HP 640px; saat keyboard terbuka → RenderFlex overflow & composer tertutup keyboard. Terburuk: landscape & preferensi teks/tombol besar.
- **Perbaikan**: bungkus header ke bagian collapse/scroll (atau `CustomScrollView` + slivers), kontrol suara jadi baris ikon ringkas, sembunyikan catatan permanen, `SafeArea` khusus area input.

**T2. Bottom bar menempel di SEMUA route → navigasi ganda & highlight salah**
- `MaterialApp.builder` membungkus **Navigator** dengan `_ResponsiveLearningShell` (`main.dart:295-317`) → `NavigationBar` selalu tampil di bawah **setiap halaman yang di-push** (modul, kuis, asesmen, profil, tutor): dua sistem navigasi (tombol back AppBar + bottom bar), pola web desktop.
- `_selectedIndex` tidak pernah diberi tahu saat kartu dashboard mem-push route langsung (`main.dart:358-410`) → pengguna buka "Materi" tapi tab **"Beranda" tetap menyala**.
- **Perbaikan**: bottom bar hanya untuk halaman root (nested navigator per tab) atau sinkronkan state highlight dengan rute aktif; hapus back duplikat.

**T3. Menu "Lainnya" menyembunyikan tujuan penting & label menyesatkan**
- Bottom bar hanya 5 tab; **"Lainnya" hanya berisi Kuis + Profil** (`main.dart:475-513`) → Profil 2 ketukan, sidebar desktop menampilkan 6 item langsung.
- Label **"Kuis" membuka `LearningHubPage` berjudul "Belajar"** (isi: Materi + Video + Pretest/Posttest) — pengguna menekan "Kuis" mendarat di halaman lain.
- **Cara Belajar** (aksesibilitas) hanya dari Dashboard.
- **Perbaikan**: tambah "Belajar" & "Cara Belajar" ke sheet "Lainnya"; ganti label konsisten; pertimbangkan Profil 1 ketukan.

### 3.3 Temuan Sedang

| # | Temuan | Lokasi |
|---|---|---|
| S1 | Chip interaktif ~32px (prompt AI Tutor, filter video) — di bawah 44–48px | `ai_tutor_page.dart:409-416`, `video_pages.dart:74-91` |
| S2 | Tombol kartu fitur **44px di-hardcode** (preferensi "tombol besar" tidak menaikkan); TextButton tema 46px | `main.dart:1674-1691`, `main.dart:224-227` |
| S3 | Judul AppBar QuizPage tanpa `maxLines`/ellipsis (modul terpanjang 47 karakter → 2 baris) | `quiz_page.dart:242-246` |
| S4 | Grid Materi 2 kolom (560–900px, mis. landscape/tablet) tanpa penyesuaian skala teks → konten terdesak | `modules_page.dart:105-126` |
| S5 | **Tanpa penanganan orientasi** (nol `OrientationBuilder`/lock) — landscape memperparah T1 | seluruh `lib/` |
| S6 | CTA mati terasa "web placeholder": Notifikasi, "Lihat semua", chip "Yuk, mulai! →" tidak bereaksi | `main.dart:1026, 1121, 1379-1395` |
| S7 | Sapaan suara + **izin mikrofon otomatis** saat dashboard dibuka (tanpa gestur) — prompt izin tiba-tiba di HP | `main.dart:767-857` |
| S8 | Akses preferensi aksesibilitas hilang setelah meninggalkan Dashboard | `main.dart:403-410, 1455-1473, 1103-1116` |

### 3.4 Temuan Rendah

- **R1** Tooltip sebagai satu-satunya label ikon ambigu (pilih suara, notifikasi) — hanya muncul saat long-press.
- **R2** Scrollbar dimatikan global (`main.dart:161-163`) — baik untuk gesture, buruk untuk web desktop.
- **R3** Layar loading tanpa SafeArea (`main.dart:322-330`).
- **R4** Inkonsistensi nama: "AI Tutor" (sidebar) vs "Nara" (bottom bar) vs "Teman Belajar EquiLearn" (halaman).
- **R5** Counter `0/500` pada input chat — terlihat "form web" (`ai_tutor_page.dart:609`).
- **R6** Jarak dua IconButton header 6px (di bawah rekomendasi 8px).
- **R7** Beberapa halaman mengandalkan back bawaan AppBar, tidak konsisten dengan halaman yang setel `leading` manual.

### 3.5 Status per halaman

| Halaman | Status mobile |
|---|---|
| Welcome | ✅ Baik |
| Login/Register/Profil | ✅ Baik (keyboard aman) |
| Dashboard | ✅ Cukup baik (perbaiki CTA mati & highlight) |
| Assessment (Pretest/Posttest) | ✅ **Contoh responsif terbaik** |
| Preferences, Hub, Video, Modules (1 kolom), ModuleDetail, Quiz | ⚠️ Cukup baik (perbaikan kecil: S1–S4) |
| **AI Tutor** | ❌ **Perlu perbaikan utama (T1)** |
| Skema navigasi (`main.dart:420-667`) | ❌ **Perlu penataan (T2/T3)** |

---

## 4. Rencana Migrasi / Penyesuaian Expo

### 4.1 Fakta kunci

1. **Expo (expo.dev) = ekosistem React Native.** Flutter **tidak bisa** dijalankan di Expo Go atau development build Expo. Tidak ada jembatan resmi.
2. Jika tujuan hanya **menguji dan menjalankan aplikasi di HP**, jalur tercepat dan paling aman adalah **tetap Flutter**: `flutter run` ke perangkat (Android: langsung; iOS: Xcode/simulator), atau `flutter build apk` + instal manual. **Estimasi: 0 hari, risiko rendah.**
3. Jika **wajib Expo** (keputusan ekosistem JS), konsekuensinya adalah **rewrite total dari Dart ke JS/TS** — bukan migrasi otomatis.

### 4.2 Pilihan opsi

| Opsi | Upaya | Risiko | Catatan |
|---|---|---|---|
| **A. Tetap Flutter, jalankan di HP** (rekomendasi untuk tujuan uji) | 0 hari | Rendah | Semua fitur (TTS, STT, storage, Tutor) langsung jalan; tinggal perbaiki bug §2 |
| **B. Flutter Web + hosting, buka dari browser HP** | 0–1 hari | Rendah | Tanpa instal; pengalaman web; TTS/STT tergantung browser |
| **C. Rewrite ke React Native/Expo** | 4–6 minggu (parity dasar), 8–12 minggu (parity penuh) | **Tinggi** | Hanya jika ada kebutuhan ekosistem JS jangka panjang |

### 4.3 Langkah teknis Opsi C (rewrite ke Expo) — jika tetap dipilih

> Prasyarat: **development build** (`expo-dev-client` / EAS Build) — **Expo Go tidak bisa** menjalankan modul native pengenalan suara & rekaman.

**Fase 0 — Setup & keputusan (1–2 hari)**
1. `npx create-expo-app equilearn-expo --template blank-typescript`.
2. Struktur folder meniru `lib/` (`auth/`, `learning/`, `services/`).
3. React Navigation: bottom tabs + stack per tab (nested navigator) — **sekaligus memperbaiki masalah highlight T2 sejak awal**.
4. Keputusan: pakai development build (bukan Expo Go) karena modul suara native.

**Fase 1 — Fondasi data (3–4 hari)**
1. Konten statis: `learning_content.dart` (29 KB), `assessment_content.dart` (12 KB), `video_content.dart` → modul data TypeScript (pemetaan langsung, tanpa logika).
2. Storage: `shared_preferences` → `@react-native-async-storage/async-storage` (API mirip: `getString/setString`).
3. Port `auth_service.ts` + `learning_progress.ts` + `learning_preferences.ts` (state machine + queue save relatif mudah dipetakan).

**Fase 2 — Shell navigasi (2–3 hari)**
- `_ResponsiveLearningShell` → React Navigation bottom tabs; perbaiki sekaligus: highlight sinkron, menu "Lainnya" berisi Kuis + Profil + Cara Belajar, label konsisten.

**Fase 3 — Halaman inti (5–7 hari)**
- Dashboard, Modules, ModuleDetail, Quiz, Assessment, Video, Hub, Preferences, Profile, Welcome, Login.
- Pemetaan widget: `Card`→`Card`, `ListTile`→baris pressable, `Semantics`→`accessibilityLabel/Role/Hint`, `SafeArea`→`react-native-safe-area-context`.
- Prioritaskan perbaikan layout AI Tutor (T1) sejak awal — jangan meniru struktur `Column` tetap.

**Fase 4 — AI Tutor (2–3 hari)**
- `ai_tutor_service.ts` port hampir 1:1 (`fetch`, resolusi URL, mode preview identik).
- Chat UI → `FlatList` + `KeyboardAvoidingView` (RN) — struktur berbeda dari Flutter, perbaiki sejak awal.
- **Backend tidak perlu diubah** — aplikasi native tidak butuh CORS (CORS hanya untuk web).

**Fase 5 — Suara: TTS/STT (4–6 hari) — paling berisiko**
- TTS: `expo-speech` (locale `id-ID`, rate/pitch) — perilaku pause/resume berbeda dari `flutter_tts`; port `VoiceGuide` (48 KB Dart, state machine) → custom hook React.
- STT: `@react-native-voice/voice` atau `expo-speech-recognition` (**tidak tersedia di Expo Go**).
- Rekaman untuk transkripsi server: `expo-av`/`expo-audio` → WAV → `POST /api/transcribe` (endpoint tidak berubah).
- Hilangkan jalur Whisper Windows (tidak relevan di mobile).
- Terapkan perbaikan bug §2.1 T3–T5 saat port (pesan per platform, validasi HTTPS, normalisasi path).

**Fase 6 — Aksesibilitas & polish (3–4 hari)**
- `Semantics`→`accessibility*` props, live region→`accessibilityLiveRegion`.
- Audit ulang safe area, touch target ≥48px, orientasi landscape.

**Fase 7 — Testing (3–4 hari)**
- Port 37 tes Flutter → Jest + React Native Testing Library.
- **Uji perangkat nyata wajib**: izin mikrofon Android/iOS, TTS suara Indonesia, TalkBack/VoiceOver, keyboard terbuka, offline.

### 4.4 Estimasi risiko

| Area | Risiko | Mitigasi |
|---|---|---|
| Port `VoiceGuide` (state machine 48 KB) | **Tinggi** | Port bertahap per fungsi (speak/listen/status) dengan tes unit per fungsi |
| Aksesibilitas suara Nara (fitur unggulan) | **Tinggi** | Jangan mulai UI baru sebelum jalur suara dasar teruji di HP |
| Perilaku plugin TTS/STT berbeda antar OS | Sedang–Tinggi | Uji perangkat nyata sejak Fase 5, bukan di akhir |
| Konten statis besar (40+ KB) | Sedang | Bisa diekstrak/otomatiskan dari Dart ke TS |
| Kehilangan parity Windows/Web | Rendah | Fokus mobile sesuai tujuan |
| Backend | **Rendah** | Tidak berubah; hanya tambah origin bila kelak dipakai web |

### 4.5 Prioritas urutan kerja (jika migrasi)

1. Fondasi data + storage (tanpa ini tidak ada yang jalan).
2. Shell navigasi (perbaiki pola navigasi sejak awal — jangan meniru bug T2/T3).
3. Halaman inti belajar (modul → kuis → asesmen).
4. AI Tutor (service mudah, UI berhati-hati soal keyboard).
5. Suara TTS/STT (paling sulit, lakukan setelah fondasi stabil).
6. Aksesibilitas & polish.
7. Testing perangkat nyata.

### 4.6 Rekomendasi akhir

- **Untuk tujuan "menguji di HP": pilih Opsi A (tetap Flutter).** Aplikasi sudah punya izin, storage, TTS/STT, dan layout responsif yang berfungsi; hambatannya adalah bug §2 (terutama 5 bug kritis), bukan framework-nya. Perbaikan bug + uji perangkat jauh lebih murah daripada rewrite.
- **Pilih Opsi C (Expo) hanya jika** ada kebutuhan jangka panjang ekosistem JavaScript/React Native (mis. integrasi tim JS, library RN spesifik, atau target publikasi yang mengharuskan RN). Siapkan 8–12 minggu dan prioritas Fase 0–5 di atas.
- **Apa pun pilihannya**, perbaiki 5 bug kritis §2.1 terlebih dahulu — bug-bug itu akan ikut terbawa atau berulang dalam bentuk baru setelah migrasi.

---

## Lampiran: Verifikasi

- Klaim kunci diverifikasi langsung: `assessment_page.dart:459` (tanpa preferences/voiceGuide), `module_detail_page.dart` baris 60/583/676/710/534/581 (default kontradiktif), `voice_guide.dart:585-592` (pesan Chrome), `voice_guide.dart:97-127` (validasi hanya `kDebugMode`), `selectVoiceByName` tidak pernah dipanggil, `cupertino_icons` nol referensi, `whisper_ggml/pubspec.yaml` hanya deklarasi `windows`.
- Tidak ada file kode yang diubah dalam audit ini; dokumen ini satu-satunya penambahan.
- `backend/.env` berisi nilai aktif — rahasia tidak ditampilkan di laporan ini.
- Belum diverifikasi (butuh perangkat): TalkBack/VoiceOver nyata, izin mikrofon Android/iOS sungguhan, kualitas TTS id-ID, latency backend live, dan build release penuh.
