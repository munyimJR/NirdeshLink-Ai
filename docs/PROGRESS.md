# Build progress

## Stage 0
Inspected the Flutter template, platform runners, test, SDK metadata, complete build prompt, prototype script and three preview images. Recorded assumptions and stage checks in PROJECT_AUDIT.md and IMPLEMENTATION_PLAN.md.

## Stage 1
Retained the Flutter root. Added the Express gateway, private FastAPI service, React console, SQL migrations, local environment template and OpenAPI route. npm dependency installation and Flutter dependency resolution succeeded.

## Stage 2
Implemented two-language onboarding, navigation, responsive directory, service details, settings and device-local bookmarks. A mobile test found an offscreen bookmark tap in the test harness. A later SDK compatibility check found a missing Bengali Material delegate after migrating the UI package. Updated the tests and delegate registration.

## Stage 3
Implemented catalogue and protected editorial APIs, immutable submissions, reviewer roles, audit history and publication filtering. SQLite integration tests exercised editor and reviewer permissions, concurrent approval, stale versions and video availability. PostgreSQL migrations and vector distance were also exercised against embedded PostgreSQL.

## Stage 4
Added HTML, PDF and JSON extraction, table-preserving paragraph grouping, content hashes, human review and source health records. Staged a bilingual summary linked to the official E-Passport regional-availability form. Sparse extraction, blocked fetching and oversized records require manual review.

## Stage 5
Implemented private provider adapters, hybrid retrieval, clarification, abstention and evidence-ID validation. Ran multilingual E5 on 108 evaluation prompts. See RAG_EVALUATION.md for scope and results.

## Stage 6
Implemented permission-gated push-to-talk, in-memory PCM capture, editable transcription and answer playback. Python tests covered malformed audio, provider outages and transient processing. Device and human accent evaluation are separate release checks.

## Stage 7
Implemented the curated video workflow, YouTube status checks, local video bookmarks and playback through YouTube. The mission-linked tutorial enters the human review queue.

## Stage 8
Audited the code against the build prompt and fixed the gaps found.

- Typed questions and history have long numbers, one-time codes and passwords redacted at the gateway.
- Follow-up questions reuse the previous question for keyword retrieval. Common passport words match across English, Banglish and Bangla.
- The local model path now declines delivery-guarantee and appointment-slip questions without collection evidence.
- One failed source or embedding no longer stops a monitoring run.
- The app shows review status on service pages, a portal button when evidence is insufficient, section locators on citations, a clear-conversation action, and reads answers aloud in their own language without citation markers. Microphone errors are separated from permission denial.
- The console counts sources by their latest check, names the target of each history entry and compares a pending document with the published version.
- Completed `.env.example`, corrected web metadata and applied Dart formatting.

Checks run on Windows: `flutter analyze`, `flutter test` (8), `npm test` (8), `npm run build`, `pytest` (13), `ruff`, web build, Android debug APK build, `browser-check.mjs` with and without local voice, `model-check.mjs` and `evaluate-answers.mjs`. All completed successfully. Docker, hosted PostgreSQL, physical devices and iOS were not tested. See RELEASE_CHECKLIST.md for open items.

## Content and design update

- Published official guides for all six services and twelve independent tutorials to the local database, with the owner's approval.
- Added screenshot guides with highlighted controls for NID, driving licence, tax and land.
- Redesigned the app with a green gradient, translucent cards, floating navigation, wrapping section filters, equal-height service cards and video thumbnails.
- Retrieval now prefers passages in the answer language and the section a question asks for, and matches more Bangla and Banglish words.
- Speech recognition uses the small model with a single greedy pass and discards output in unrelated scripts.

Checks: Flutter analyze and tests (10), npm tests (8), pytest (14), ruff, web and Android debug builds, browser check with local voice, answer benchmark with the local model (108 of 108 expected decisions, tuned on that benchmark), and manual emulator checks of home, services, a service page, a screenshot guide and a Bangla question.
