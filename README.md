# NirdeshLink AI

**Government services, within reach.** · সরকারি সেবা বুঝুন, সঠিক পথে এগিয়ে যান।

A Bangla-first, guest-accessible navigator for Bangladesh government services. People can find a service, follow screenshot guides, watch tutorials, and ask questions by text or voice. Editors manage the content in a React console.

NirdeshLink AI is an independent guidance tool. It is not a government authority.

## Screenshots

| Home | Services | Profile |
| :---: | :---: | :---: |
| <img src="docs/screenshots/home.png" alt="Home screen with search, service discovery and voice entry" width="250"> | <img src="docs/screenshots/services.png" alt="Service directory with category filters" width="250"> | <img src="docs/screenshots/profile.png" alt="Profile screen with language and accessibility settings" width="250"> |

| Text assistant | Voice assistant |
| :---: | :---: |
| <img src="docs/screenshots/assistant.png" alt="Nirdesh AI text chat" width="250"> | <img src="docs/screenshots/voice.png" alt="Talk to Nirdesh voice screen" width="250"> |

These were taken without a backend connection, so live content shows as unavailable and recording is disabled. See [Start this workspace](#start-this-workspace-on-windows) to connect the app.

## Features

### App

- Bangla and English interface, with guest access and no account needed.
- Six services: E-Passport, National Identity Card, birth registration, driving licence, tax and e-TIN, and land services.
- Search in Bangla, English and Banglish, with category filters.
- Service pages with reviewed guide sections, review date, official source and portal link.
- Step-by-step screenshot guides for NID, driving licence, tax and land, with the control to tap outlined.
- Curated YouTube tutorials, labelled official or independent.
- Saved services and videos stored on the device.
- Larger text, spoken-answer and update preferences, and clearing of chat history.
- Browsing of the bundled directory and screenshot guides without a backend.

### Nirdesh AI

- Text questions with follow-ups and cited sources from approved content only.
- Asks which service is meant, or says the evidence is insufficient and links the official portal.
- Push-to-talk voice with consent, an editable transcript and read-aloud answers.
- Long identity numbers, one-time codes and labelled passwords are redacted from typed questions.

### Editorial console

- Manage services, official sources, documents and videos.
- Review queue with comparison against the published version.
- Expiring soon list, so guides and videos can be reconfirmed before they leave the app.
- Separate admin, editor and reviewer roles, with an audit history.
- Source monitoring for HTML, PDF and JSON, with human approval before publication.

Birth registration guidance currently covers the Dubai consulate only, and local Bangla speech recognition is unreliable. See [known limitations](docs/RELEASE_CHECKLIST.md).

## Tech stack

| Area | Technology |
| --- | --- |
| Mobile and web app | Flutter 3.50, Dart 3.14, go_router, material_ui, http, shared_preferences, url_launcher, record, audioplayers, ARB localisation |
| Editorial console | React 19, TypeScript 5.9, Vite 6 |
| API gateway | Node.js 22, Express 5, TypeScript, Zod 4, express-rate-limit, OpenAPI 3.1 |
| AI service | Python 3.13, FastAPI, Pydantic, HTTPX, Beautiful Soup, pypdf |
| Database | SQLite for local development, PostgreSQL with pgvector and row-level security for deployment |
| Local models | llama.cpp with Qwen2.5-1.5B-Instruct, faster-whisper, eSpeak NG, multilingual-e5-small for optional embeddings |
| Model providers | Any OpenAI-compatible endpoint for chat, embeddings, transcription and speech |
| Testing | flutter_test, Node test runner, pytest, Ruff, Playwright, PGlite |
| Deployment | Docker and Docker Compose |

## Start this workspace on Windows

From the project root, run the following after building the three frontends/services as described below. The local launcher serves the built Flutter and React bundles and starts the gateway, private Python service and configured local model. Ctrl+C stops processes it started.

```powershell
node --env-file=.env scripts/start-local.mjs
```

Open the [guest app](http://localhost:8181) or the [editorial console](http://127.0.0.1:5173). Sign in to the console with the ADMIN_KEY in the untracked local .env file. New submissions wait in the Review queue, and publication requires a human decision.

## Fresh checkout

Use Flutter 3.50.1 / Dart 3.14, Node 22.14 or compatible Node 22 with node:sqlite, npm and Python 3.13. The package locks capture the resolved Flutter and JavaScript dependencies. This project uses Material UI's package delegates for Bengali support on Flutter 3.50. Hind Siliguri is bundled with its OFL licence. Android uses the installed Flutter SDK's Gradle, Android Gradle Plugin and Kotlin template versions. The development APK targets the emulator's host gateway.

```powershell
npm ci
python -m venv .venv
.\.venv\Scripts\python -m pip install -r services/ai/requirements-dev.txt
flutter pub get
node scripts/setup-local.mjs
npm run build
node --env-file=.env services/api/dist/start.js --stage-passport
flutter build web --no-web-resources-cdn --dart-define=API_BASE_URL=http://127.0.0.1:4100
node --env-file=.env scripts/start-local.mjs
```

Local setup creates unique random editorial and private-service keys on first run. It preserves an existing .env. Database startup creates the schema and inserts six catalogue categories. The explicit seed command stages the official regional-availability guide and one independently produced tutorial. Re-running it is safe for existing submissions.

## Local content

The collected official guides and tutorials are in `database/seed/content.json`. Stage them for review, or publish them to the local database after the project owner agrees.

```powershell
npm run build -w services/api
node --env-file=.env scripts/publish-content.mjs
```

Add `--approve` to publish. Screenshot guides are bundled from `assets/walkthroughs.json` and `assets/steps/`.

## Run components independently

Run each applicable command in its own terminal from the project root.

| Component | Command | Default address |
| --- | --- | --- |
| API in development | `npm run dev:api` | http://127.0.0.1:4100 |
| Private AI and speech | `.\.venv\Scripts\python -m uvicorn nirdesh.app:app --app-dir services/ai --env-file .env --port 8000 --no-access-log` | http://127.0.0.1:8000 |
| Editorial console in development | `npm run dev:admin` | http://127.0.0.1:5173 |
| Flutter web with hot reload | `flutter run -d chrome --web-port 8181 --dart-define=API_BASE_URL=http://127.0.0.1:4100` | http://localhost:8181 |
| Flutter Android emulator | `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:4100` | Select the emulator in Flutter |
| Run one source/video monitoring pass | `.\.venv\Scripts\python -m services.ai.nirdesh.ingest --once` | Private gateway |
| Inspect API contracts | `GET /openapi.json` on the running API | http://127.0.0.1:4100/openapi.json |

For a physical phone, point API_BASE_URL at a reachable HTTPS gateway. The local debug APK uses the Android emulator loopback alias. An app built without an API address can browse the bundled directory and save categories offline.

## Configuration

| Setting | Use |
| --- | --- |
| ADMIN_KEY, EDITOR_KEY, REVIEWER_KEY | Separate, randomly generated local role credentials. For named staff use ADMIN_PRINCIPALS on the gateway. |
| INTERNAL_KEY | Same 32+ character secret on the API, monitor and private AI service. |
| DATABASE_URL | PostgreSQL/Supabase connection for deployment. Local development defaults to SQLite in database/local.sqlite. |
| AI_URL, GATEWAY_URL, CORS_ORIGINS | Private inference URL, monitor gateway and allowed browser origins. |
| TRUST_PROXY | Number of reverse proxies in front of the gateway, for example `1`, or a list of proxy addresses. Rate limits then count each guest by their own address. Leave it empty without a proxy and never set `true`. Docker Compose defaults it to `1`. |
| PROVIDER_BASE_URL, PROVIDER_API_KEY, LLM_MODEL | Hosted or self-hosted OpenAI-compatible inference. A localhost model can operate without an API key. |
| LLM_ANSWER_MODE | `extractive` asks the model to select reviewed wording. The general generation path checks each claim's passage ID and supporting quotation. |
| EMBEDDING_MODEL, E5_MODEL_DIR | PostgreSQL semantic index model identifier and optional local E5 directory. Set the same identifier for gateway and monitor. Without E5_MODEL_DIR the adapter uses the configured embeddings API. |
| ASR_MODEL, TTS_MODEL, TTS_VOICE | Hosted transcription and speech synthesis. WHISPER_MODEL_DIR and TTS_BACKEND=espeak enable the offline development alternatives. |
| MIN_VECTOR_SIMILARITY | Optional PostgreSQL semantic match threshold. Default 0.8. |
| REVIEW_WINDOW_DAYS | Days a guide or video stays public after its last review or playback check. Default 90, from 1 to 365. Reviewers renew items from the console's Expiring soon tab. |
| POSTGRES_PASSWORD, COMPOSE_DATABASE_URL | Required by Docker Compose only. |
| YOUTUBE_API_KEY | Optional for manual curation. Required for scheduled YouTube availability checks. |
| VITE_API_BASE_URL, API_BASE_URL | Set gateway origin at build time for admin and Flutter respectively. |

The prepared workspace includes a quantized Qwen2.5-1.5B-Instruct model and the verified Windows CPU llama.cpp runner under `build/local-model`. The launcher recognises LLM_MODEL=nirdesh-local and PROVIDER_BASE_URL=http://127.0.0.1:8085/v1. To use another installation, set LLAMA_SERVER and LLAMA_MODEL. The local speech dependencies are in `services/ai/requirements-speech.txt`. Model downloads and generated outputs are ignored by source control and can be removed by Flutter clean. See LOCAL_MODELS.md for reproducible provisioning. [Local models](docs/LOCAL_MODELS.md)

## Project structure

| Path | Contents |
| --- | --- |
| lib/, assets/, test/ | Flutter features, session state, localisation, Bengali fonts, offline directory, screenshot guides and widget tests |
| apps/admin/ | React + TypeScript editorial console |
| services/api/ | Express + TypeScript gateway, OpenAPI contract and database integration tests |
| services/ai/ | FastAPI inference, speech adapters, extraction, monitoring, evaluations and tests |
| database/migrations/, database/seed/ | SQLite/PostgreSQL schema, pgvector/RLS migration and editorial content to import |
| evaluation/ | 108 multilingual benchmark questions and expected evidence |
| scripts/, docs/ | Local startup, browser/model checks, environment audit, operations and results |

## Verification

```powershell
flutter analyze --no-pub
flutter test --no-pub --timeout 90s
npm test
npm run build
.\.venv\Scripts\python -m pytest services/ai/tests -q
.\.venv\Scripts\ruff check services/ai
node scripts/browser-check.mjs
node scripts/model-check.mjs
node scripts/evaluate-answers.mjs
```

Run browser checks with localhost ports 4100, 5173 and 8181 free and Chrome installed. The script uses disposable credentials and an in-memory database. For PostgreSQL, apply the migration files in order. The gateway enables row security on the monitoring snapshot table as part of startup. Embedded PostgreSQL tests exercise schema and vector operations. Production deployment and rollback procedures are in the deployment guide.

[Walkthrough](docs/WALKTHROUGH.md) · [Build status and executed checks](docs/PROGRESS.md) · [Evaluation](docs/RAG_EVALUATION.md) · [Data sources](docs/DATA_SOURCES.md) · [Privacy and security](docs/PRIVACY_AND_SECURITY.md) · [Deployment](docs/DEPLOYMENT.md) · [Release checklist](docs/RELEASE_CHECKLIST.md)
