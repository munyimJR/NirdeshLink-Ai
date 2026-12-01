# NirdeshLink AI

A Bangla-first, guest-accessible navigator for Bangladesh government services. The Flutter app supports bilingual discovery, local bookmarks, reviewed guides, curated YouTube tutorials, and source-grounded text and voice questions. The React editorial console manages the catalogue and publication workflow.

## Start this workspace on Windows

From the project root, run the following after building the three frontends/services as described below. The local launcher serves the built Flutter and React bundles and starts the gateway, private Python service and configured local model. Ctrl+C stops processes it started.

```powershell
node --env-file=.env scripts/start-local.mjs
```

Open the [guest app](http://localhost:8181) or the [editorial console](http://127.0.0.1:5173). Sign in to the console with the ADMIN_KEY in the untracked local .env file. Open Review queue to inspect the two E-Passport candidates. Their publication requires a human decision.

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
| PROVIDER_BASE_URL, PROVIDER_API_KEY, LLM_MODEL | Hosted or self-hosted OpenAI-compatible inference. A localhost model can operate without an API key. |
| LLM_ANSWER_MODE | `extractive` asks the model to select reviewed wording. The general generation path checks each claim's passage ID and supporting quotation. |
| EMBEDDING_MODEL, E5_MODEL_DIR | PostgreSQL semantic index model identifier and optional local E5 directory. Set the same identifier for gateway and monitor. Without E5_MODEL_DIR the adapter uses the configured embeddings API. |
| ASR_MODEL, TTS_MODEL, TTS_VOICE | Hosted transcription and speech synthesis. WHISPER_MODEL_DIR and TTS_BACKEND=espeak enable the offline development alternatives. |
| MIN_VECTOR_SIMILARITY | Optional PostgreSQL semantic match threshold. Default 0.8. |
| POSTGRES_PASSWORD, COMPOSE_DATABASE_URL | Required by Docker Compose only. |
| YOUTUBE_API_KEY | Optional for manual curation. Required for scheduled YouTube availability checks. |
| VITE_API_BASE_URL, API_BASE_URL | Set gateway origin at build time for admin and Flutter respectively. |

The prepared workspace includes a quantized Qwen2.5-1.5B-Instruct model and the verified Windows CPU llama.cpp runner under `build/local-model`. The launcher recognises LLM_MODEL=nirdesh-local and PROVIDER_BASE_URL=http://127.0.0.1:8085/v1. To use another installation, set LLAMA_SERVER and LLAMA_MODEL. The local speech dependencies are in `services/ai/requirements-speech.txt`. Model downloads and generated outputs are ignored by source control and can be removed by Flutter clean. See LOCAL_MODELS.md for reproducible provisioning. [Local models](docs/LOCAL_MODELS.md)

## Project structure

| Path | Contents |
| --- | --- |
| lib/, assets/, test/ | Flutter features, session state, localisation, Bengali fonts, offline directory and widget tests |
| apps/admin/ | React + TypeScript editorial console |
| services/api/ | Express + TypeScript gateway, OpenAPI contract and database integration tests |
| services/ai/ | FastAPI inference, speech adapters, extraction, monitoring, evaluations and tests |
| database/migrations/, database/seed/ | SQLite/PostgreSQL schema, pgvector/RLS migration and unpublished editorial candidates |
| evaluation/ | 108 multilingual benchmark questions and expected evidence |
| scripts/, docs/ | Local startup, browser/model checks, environment audit, operations and results |
| Design/ | Original HTML design reference and its three previews |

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
