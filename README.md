# EquiLearn

EquiLearn is a Flutter learning prototype with six locally bundled learning modules for elementary learners, quizzes, pre/post assessments, text-based video summaries, on-device progress storage, and an optional OpenAI tutor backend. Audio guidance, larger text, stronger contrast, larger touch targets, and step-by-step lessons are enabled by default. Read-aloud uses the device's Indonesian speech voice when one is available; students can turn off audio in Cara Belajar.

Authentication is currently demonstration-only: the app does not verify accounts or send credentials to a server. It remembers the learner's name and email locally so the demo session survives app restarts, until logout. This is not school SSO or production authentication; connect an identity provider before production use. Progress and the demo session are stored locally and are not synced between devices. Review the learning content and accessibility with educators and intended learners before production use.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## AI Tutor backend

The Flutter app never contains an OpenAI API key. In debug web mode it connects
to `http://127.0.0.1:8787` by default; other builds use the local preview unless
`EQUILEARN_TUTOR_API_URL` is configured. The Node backend is a separate service
in `backend/`; it reads `OPENAI_API_KEY` from its process environment.

### Configure and run the backend

Requirements: Node.js 20 or newer and an OpenAI API key stored only on the
backend machine/host.

```powershell
cd backend
npm.cmd install
Copy-Item .env.example .env
```

Edit `backend/.env` locally and set `OPENAI_API_KEY` to the key from your
provider account. `OPENAI_MODEL` may be set to a model available to your
account. `.env` is ignored by Git. Never paste the key into Flutter,
`--dart-define`, source files, app settings, or logs.

Start the server:

```powershell
npm.cmd start
```

The default development address is `http://127.0.0.1:8787`. `GET /health`
reports whether a key is configured without returning it. `POST /api/chat`
accepts JSON with a `message` (up to 500 characters) and optional `history`
(up to 8 messages). The backend applies validation, child-safety checks, CORS,
and a basic per-IP request limit before calling the configured provider. It does not log request
bodies or provider errors. Use HTTPS and configure `ALLOWED_ORIGINS` for a
deployed service.

The app sends short microphone recordings to the backend at
`POST /api/transcribe`. With `AI_PROVIDER=gemini`, Gemini transcribes the audio;
with `AI_PROVIDER=openai`, OpenAI is used. Audio is kept in memory for the
request and is not stored by EquiLearn. Gemini's free tier has usage limits;
check the provider's current quota and billing settings.

Run backend tests without a real key or network call:

```powershell
npm.cmd test
```

### Connect Flutter

For local Chrome development, start the backend as shown above and then run:

```powershell
flutter run -d chrome
```

Debug web builds use the current page's hostname on port `8787` for chat and
transcription. Android emulators use `10.0.2.2:8787` for local transcription.
The Android emulator maps its loopback backend automatically; no extra URL
flag is needed. For a physical phone, configure a reachable HTTPS backend URL
explicitly:

```powershell
flutter run --dart-define=EQUILEARN_TUTOR_API_URL=http://127.0.0.1:8787/api/chat
```

For other local Flutter targets or a physical phone, pass the backend URL
explicitly (for example, a secured development tunnel or HTTPS staging host):

```powershell
flutter run --dart-define=EQUILEARN_TUTOR_API_URL=https://your-secure-host.example/api/chat
```

Debug builds allow local HTTP for the Android emulator (`10.0.2.2`) and
loopback development hosts. Release builds require HTTPS. If the URL is absent,
invalid, or insecure, the app stays in preview mode. A configured URL alone
does not prove that the provider can answer; check `GET /health` and the backend
terminal for provider diagnostics.

The Realtime voice model and voice name in `.env.example` are reserved settings;
the current mobile app does not create Realtime sessions. That integration needs
an authenticated backend session and a client-secret lifecycle. Supabase Auth is
not present in this project, so the backend must not issue anonymous Realtime
credentials. Existing voice guidance uses device TTS and speech recognition.
