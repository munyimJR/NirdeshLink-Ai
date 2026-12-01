# MASTER BUILD PROMPT — NIRDESHLINK AI
## AI-powered Bangladesh Government Service Navigator

You are the lead product designer, Flutter engineer, backend architect, AI/RAG engineer, QA engineer, and technical writer for **NirdeshLink AI**.

Your task is to design and build a production-minded, maintainable, full-stack application called **NirdeshLink AI**. This is not a toy chatbot or a static portfolio mockup. Build a useful Bangladesh-focused government-service navigator with a polished Flutter mobile app, a secure backend, a retrieval-augmented AI assistant, voice interaction, a curated YouTube learning library, an admin content dashboard, and a reliable official-information update pipeline.

Work autonomously in clear phases. Inspect the existing repository before changing anything. Do not generate the entire application as one large file. Do not stop after writing a plan: after the initial audit and plan, implement the project phase by phase, test each phase, and keep the application runnable.

---

# 1. PRODUCT VISION

**Product name:** NirdeshLink AI  
**Tagline:** Government services, within reach.  
**Bangla positioning:** সরকারি সেবা বুঝুন, সঠিক পথে এগিয়ে যান।

NirdeshLink AI helps people in Bangladesh understand how to access government services. A user should be able to discover a service, understand the process in simple Bangla or English, watch a relevant tutorial, ask an AI assistant about their own situation by text or voice, and open the correct official portal.

The product should reduce confusion and make government procedures easier to understand. It is an independent guidance platform, **not a government application portal and not an official government representative**.


## Brand architecture — use consistently

- **Primary brand / wordmark:** `NirdeshLink`
- **Full product title:** `NirdeshLink AI`
- **Product descriptor:** `AI-powered government service navigator`
- **Primary tagline:** `Government services, within reach.`
- **AI assistant name:** `Nirdesh AI`
- **Voice entry/action label:** `Talk to Nirdesh`
- **Curated video/learning section:** `Nirdesh Learn`

In the visual identity, make `NirdeshLink` the prominent wordmark and use `AI` as a smaller descriptor or suffix. Do not make “AI” visually larger than the primary brand. Do not use the retired name “ShebaBD” anywhere in the new app, user-facing copy, package metadata, app title, or admin dashboard. The supplied HTML/CSS prototype may still contain the old ShebaBD identity: inspect it for layout and interaction patterns, then rebrand all visible UI elements to NirdeshLink AI, using NirdeshLink as the prominent wordmark. Keep the legacy filename `sheba_bd_frontend.html` only as a reference-file path if that is the file provided.

## Core product promise

A person who does not know the formal name of a government service should still be able to describe their situation in ordinary language and receive clear, source-grounded guidance.

## Non-negotiable product principles

1. **No crowdsourced information requirement.** Users must never be asked to upload receipts, submit prices, report service experiences, write public reviews, or contribute data to make the app useful.
2. **Official-source-first.** Government facts, procedures, fees, eligibility, deadlines, and document requirements must be supported by authoritative sources.
3. **No fabricated government information.** If a verified source is unavailable or unclear, say so. Never invent fees, required documents, deadlines, eligibility rules, office addresses, or processing times.
4. **Bangla-first, bilingual.** Bangla is the default interface language, with a complete English option. The AI should understand Bangla, English, and common Banglish/code-switched input where technically supported.
5. **Guest-first access.** Users can browse services and use core features without creating an account. Authentication is optional and should mainly enable synchronisation across devices.
6. **Privacy by design.** Do not request or store NID numbers, passwords, OTPs, full identity documents, or unnecessary sensitive personal information.
7. **Guidance, not transactions.** Link to official portals. Do not pretend to submit applications, make payments, book appointments, or access government records unless a legitimate official integration is later implemented and authorised.
8. **Accessible to non-technical users.** Clear language, large touch targets, simple navigation, readable Bangla typography, and helpful explanations.
9. **Replaceable AI providers.** Start with Option C (RAG using an existing LLM). Design provider interfaces so the LLM can later be replaced by the developer's own fine-tuned/self-hosted model without rewriting Flutter screens or the RAG pipeline.
10. **Honest product status.** Clearly distinguish verified official information, pending review, unavailable information, and demonstration content.

---

# 2. DESIGN REFERENCES AND VISUAL DIRECTION

The existing ShebaBD HTML/CSS/JavaScript frontend prototype may be provided in the workspace as `sheba_bd_frontend.html`, along with preview images. **Inspect that file before implementing the UI.** Treat it as the main visual and interaction reference, not as production code. Preserve its useful layout ideas and improve its usability. Rebrand every visible occurrence of the retired ShebaBD identity to NirdeshLink AI, using NirdeshLink as the prominent wordmark. Do not blindly copy its mock content or assume its demo actions are real.

The design direction combines these references:

- **UMANG-style service discovery:** clear government-service categories, document/service shortcuts, and structured information.
- **Nagarik App-style clarity:** strong blue identity, clear hierarchy, simple bilingual navigation.
- **Wallet-app polish:** restrained gradients, soft surfaces, careful spacing, premium cards. Do not turn the app into a financial dashboard.
- **Minimal AI assistant:** clean conversation layout, mint/teal accents, visible voice interaction, readable source cards.

Do not copy third-party logos, exact brand identities, or proprietary assets. Create an original NirdeshLink visual identity.

## Design tokens

Use these as the initial design system. You may refine them if there is a clear accessibility or usability reason, but document changes.

- Deep navy: `#123B63`
- Secondary navy: `#174C7B`
- Primary blue: `#1769C2`
- Bright blue: `#2F8BE8`
- Teal: `#159B83`
- Mint surface: `#EAF8F1`
- App background: `#F4F7FB`
- Main text: `#172B40`
- Muted text: `#738397`
- Border: `#E7EDF3`
- Amber accent: `#E9A83A`
- White: `#FFFFFF`

Typography:
- English: Inter (or a visually similar system-safe sans serif).
- Bangla: Hind Siliguri or Noto Sans Bengali. Ensure Bangla glyphs render correctly on Android and iOS.
- Maintain a clear type scale, strong contrast, and comfortable line height.

Visual rules:
- Professional, calm, trustworthy, modern.
- Use rounded cards consistently, not excessively.
- Subtle shadows only where they improve hierarchy.
- Use consistent line icons.
- Avoid excessive gradients, glass effects, decorative animation, and visual clutter.
- Never use tiny text for important fees, warnings, or source details.
- Design mobile-first. Also support tablet and web-sized layouts where practical.
- Respect safe areas, keyboard insets, Android back navigation, and platform conventions.
- Include light theme first. Dark theme is optional and should not delay core functionality.

## Navigation model

Use five primary destinations:

1. Home
2. Services
3. Nirdesh AI
4. Saved
5. Profile

On mobile, use a bottom navigation bar. On larger screens, use a side navigation rail/sidebar if appropriate. Service details are nested routes, not a sixth primary destination.

---

# 3. APPLICATION FEATURES AND SCREEN REQUIREMENTS

Build the following screens and flows.

## 3.1 Onboarding and language selection

- Short introduction to what NirdeshLink AI does.
- Select Bangla or English; default to Bangla.
- Explain that NirdeshLink AI is an independent guidance tool and not a government authority.
- Allow “Continue as guest”.
- Do not force account creation.
- Ask for notification permission only when the user enables notifications or a relevant feature needs it, not immediately on first launch.

## 3.2 Home screen

Include:

- NirdeshLink AI logo/name and a concise greeting.
- Language switch.
- Notification entry point.
- Search field with Bangla, English, and Banglish-friendly search.
- Prominent Nirdesh AI entry card.
- Prominent voice entry point: “কথা বলুন, আপনার সমস্যার সমাধান জানুন”.
- Popular services grid.
- Curated video/tutorial section.
- Recently updated government information section.
- Saved/recently viewed shortcuts where appropriate.

The home screen must not be overloaded. Prioritise search, popular services, and AI/voice access.

## 3.3 Services directory

Initial service categories:

1. E-Passport
2. NID / National Identity Card
3. Birth Registration
4. Driving Licence / BRTA
5. Tax and e-TIN
6. Land Services

Build the data model so new services can be added through the admin dashboard without changing Flutter code.

Include:
- Search.
- Category filters.
- Clear service cards.
- Empty search state.
- Loading and error states.
- Search that can match Bangla and English aliases.

Do not display unsupported service content as if it were verified. Services with incomplete content should be marked “Information being prepared” or hidden from the public catalogue until approved.

## 3.4 Individual service detail

Each service page should provide a consistent structure:

- Service title, short description, responsible department/authority.
- Official-source status and last-verified date.
- Overview.
- Who the service is for / eligibility (only where verified).
- Step-by-step process.
- Required documents (only where verified).
- Government fees and payment instructions (only where verified).
- Processing/appointment/collection information (only where verified).
- Common questions.
- Official portal links.
- Related curated YouTube videos.
- Save/bookmark action.
- Contextual “Ask Nirdesh AI” action.

Suggested detail tabs or sections:
- Overview
- Steps
- Documents
- Fees
- Videos
- FAQs

When the user opens AI from a service detail page, automatically pass the service context to the assistant. For example, opening AI from NID should open the NID-focused assistant, not a generic blank chat.

## 3.5 Nirdesh AI — text assistant

Build a dedicated conversational AI screen.

Requirements:
- Text conversation.
- Bangla and English UI.
- Understand Bangla, English, and common Banglish input as well as the selected models permit.
- Suggested question chips.
- Context-aware follow-up questions.
- Conversation history for the current session.
- Optional history saving only with transparent user controls.
- Answer text should be readable, structured, and concise.
- Show source citations for factual government claims.
- Source cards should include department/source name, document or page title, link, and last-verified date where available.
- Show uncertainty and ask a clarifying question when the user's situation is underspecified.
- If retrieved evidence is insufficient, abstain and direct the user to the official source/contact channel.
- Clearly state that AI guidance is not an official decision.

### Situation understanding

The AI must handle natural descriptions, not only formal service questions.

Example:
“আমার NID কার্ডে বাবার নাম ভুল আছে। আমার জন্ম নিবন্ধনে সঠিক নাম আছে। এখন কী করব?”

The assistant should:
1. Identify the likely service (NID).
2. Identify the problem (father's name mismatch).
3. Identify the mentioned supporting evidence.
4. Detect missing details.
5. Ask one useful clarification at a time if necessary.
6. Retrieve the relevant approved official information.
7. Explain the next steps with citations.

Do not infer eligibility or promise a successful application.

## 3.6 Talk to Nirdesh — voice input and voice conversation

Voice is a signature feature. Support both voice input and text chat, and design for a future full voice conversation mode.

### V1 voice flow

1. User taps the microphone.
2. App requests microphone permission with a clear explanation.
3. User speaks naturally in Bangla, English, or mixed language.
4. Audio is transcribed using a replaceable speech-to-text provider.
5. Show the recognised transcript.
6. Allow the user to edit the transcript before sending.
7. Send the text through the same RAG/AI conversation pipeline.
8. Display the written AI answer with citations.
9. Provide a play button to read the answer aloud using a replaceable text-to-speech provider.

### Voice UI states

Design distinct states for:
- Ready to listen.
- Permission required/denied.
- Recording.
- Processing/transcribing.
- Transcript ready for editing.
- Sending.
- AI responding.
- Speaking response.
- Error/retry.

Include:
- Large microphone control.
- Recording waveform or clear recording indicator.
- Recording duration.
- Stop/cancel controls.
- Transcript preview and edit capability.
- Resend/re-record.
- Text/voice mode switch.
- Play, pause, replay, and stop spoken answer controls.
- Always keep the written answer visible alongside spoken audio.

### Voice conversation roadmap

After reliable push-to-talk is working, add a full voice conversation mode with turn-taking, follow-up questions, and eventually interruption support. Do not make hands-free always-listening the default.

### Voice privacy

- Do not permanently store raw audio by default.
- Process audio transiently and delete temporary files after processing.
- Explain if an external speech provider processes the audio.
- Never ask the user to speak an OTP, password, or full identity number.
- Do not log raw audio or sensitive transcript content.
- Allow users to clear conversation history.

Do not rely on browser-only Web Speech APIs for the Flutter production implementation. Use a provider abstraction around a suitable ASR and TTS service. Evaluate real Bangladeshi Bangla accents, code-switching, and noisy environments before choosing providers.

## 3.7 Curated YouTube learning library

Do not simply show arbitrary YouTube search results.

Build an admin-managed video catalogue with:
- Service.
- Topic/subtopic.
- YouTube video ID.
- Video title.
- Channel name.
- Language.
- Official/non-official classification.
- Review/approval status.
- Last-reviewed date.
- Availability status.

Prioritise official government channels. Reputable non-government tutorials may be included only when clearly labelled as non-official and reviewed.

Use the YouTube Data API on the backend/admin side where needed and the official YouTube player/embed for playback. Do not download or rehost YouTube videos. Do not make a search API request every time a user opens a service screen. Store approved video metadata and periodically verify availability.

## 3.8 Saved guides

- Save/unsave a service guide, topic, or video.
- Guest users can save locally.
- Authenticated users can optionally sync saved items.
- Allow removal and clear saved items.
- Do not require account creation to use bookmarks.

## 3.9 Profile and settings

Include:
- Language preference.
- Notification preferences.
- Accessibility options (text size, voice playback preference).
- Privacy information.
- Clear chat history.
- Account sign-in/sign-out if implemented.
- About NirdeshLink AI.
- Version information.
- Links to terms and privacy policy.

---

# 4. TECHNICAL ARCHITECTURE

Use a modular architecture. Prefer a working, understandable implementation over unnecessary microservices.

## Recommended stack

### Mobile application
- Flutter / Dart.
- Riverpod for state management.
- GoRouter for navigation.
- Dio or another well-maintained HTTP client.
- Flutter localization using ARB files and generated localization code.
- Local persistence for guest preferences and bookmarks.
- Secure storage for authentication tokens where needed.
- Audio recording/playback packages selected after checking current Flutter compatibility.

### Main backend
- Node.js + TypeScript.
- Express or Fastify (choose one and use it consistently).
- REST API with documented request/response contracts.
- Input validation, rate limiting, structured logs, and central error handling.

### AI/RAG service
- Python + FastAPI.
- Separate modules for document ingestion, chunking, embeddings, retrieval, reranking (if used), prompt construction, LLM generation, citations, ASR, and TTS.
- Keep the AI service independent of Flutter.

### Database and storage
- Supabase PostgreSQL.
- pgvector extension for vector search.
- Supabase Auth if authentication is implemented.
- Supabase Storage for approved source documents and related assets where appropriate.
- Use database migrations and row-level security.
- Do not store raw user audio by default.

### Admin dashboard
- React + TypeScript.
- A maintainable component system.
- Responsive desktop-first admin interface.
- Role-based access for admin/editor/reviewer.

### Notifications
- Firebase Cloud Messaging where push notifications are required.

### Deployment
- Dockerise backend and AI services for reproducible local development.
- Provide `.env.example` files.
- Keep hosting choices configurable.
- Never commit API keys or secrets.

Do not blindly use outdated package versions. Check the current official documentation and choose mutually compatible stable versions. Record important version decisions in the README.

---

# 5. RAG IMPLEMENTATION — OPTION C FOR V1

The first release must use RAG with an existing LLM. Do not fine-tune or train a foundation model in this phase.

## 5.1 Provider abstraction

Create interfaces such as:

- `LLMProvider`
- `EmbeddingProvider`
- `SpeechToTextProvider`
- `TextToSpeechProvider`

Implement the initial provider through environment-based configuration. A hosted LLM API may be used for V1. Keep the model/provider name and API configuration out of the Flutter app.

The LLM must be replaceable later with a self-hosted or fine-tuned ShebaLM model through the provider interface. Do not couple business logic to one provider's proprietary response format.

## 5.2 Official knowledge sources

Use only approved, authoritative sources for government-service facts:
- Official ministry/department websites.
- Official service portals.
- Official government circulars and notices.
- Official PDFs and published instructions.
- Official FAQs.
- Other sources explicitly approved by an admin.

Create a source registry. Each source should include:
- Department/authority.
- Official domain and URL.
- Service/category.
- Source type (HTML, PDF, API, manual upload).
- Retrieval method.
- Last checked timestamp.
- Last successful retrieval.
- Approval status.
- Reliability/priority metadata.

Respect robots.txt, website terms, rate limits, and applicable law. Do not bypass authentication, CAPTCHAs, access controls, or anti-bot restrictions. If a source cannot be retrieved automatically, support manual admin import and review.

## 5.3 Ingestion pipeline

Implement a background ingestion workflow:

1. Fetch approved source URLs or API endpoints according to configured schedules.
2. Detect changes using content hashes and metadata.
3. Extract text from HTML and PDFs.
4. Use OCR only when required and flag low-confidence extraction.
5. Preserve document title, issuing authority, URL, publication date, retrieval date, page number, section heading, and version.
6. Clean and normalise text without losing important tables or legal wording.
7. Chunk by headings/semantic sections, not only arbitrary character counts.
8. Keep fee tables and related conditions together.
9. Generate embeddings.
10. Store chunks and metadata in PostgreSQL/pgvector.
11. Notify the admin when a source changes.
12. Require human approval before publishing material changes to fees, legal requirements, eligibility, deadlines, or other high-impact facts.
13. Retain version history and mark superseded documents inactive without deleting the audit trail.

Do not silently publish uncertain extracted text.

## 5.4 Retrieval

Implement:
- Query normalisation while preserving the original user wording.
- Service/topic classification.
- Metadata filtering by service, document status, authority, and active version.
- Multilingual semantic vector retrieval.
- PostgreSQL full-text or keyword search as a complementary retrieval method.
- Optional reranking if evaluation shows it is useful.
- Deduplication and context-size limits.
- Retrieval confidence thresholds.
- Freshness checks.

Benchmark an embedding model such as BGE-M3 or another suitable multilingual model against a test set containing Bangla, English, and Banglish queries. Do not assume the model handles Banglish well without testing.

## 5.5 Answer generation and citations

The generation prompt must instruct the LLM to:
- Answer only from retrieved approved evidence for government-specific factual claims.
- Explain procedures in simple language.
- Ask a clarification question when important information is missing.
- Never invent fees, dates, eligibility, document lists, or processing times.
- Say when the evidence is insufficient or conflicting.
- Distinguish official instructions from general explanatory guidance.
- Provide source citations.

The backend must validate citation IDs against retrieved documents. Do not allow the LLM to invent source URLs or citation IDs.

Every factual answer should return structured source metadata, for example:
- source title
- authority
- URL
- page/section if available
- publication date if available
- last retrieved/verified date
- document version/status

If there is no sufficiently relevant approved source, the system should abstain, ask a clarifying question, or provide the official portal/contact route. It must not fill the gap with general model knowledge.

---

# 6. CONTENT UPDATE AND ADMIN SYSTEM

Build a React admin dashboard so the product can be maintained without changing code.

Admin modules:

1. **Dashboard:** source health, pending reviews, recent updates, ingestion errors.
2. **Services:** create/edit service categories and topics.
3. **Sources:** manage approved official URLs, retrieval settings, source status.
4. **Documents:** inspect extracted text, page/section metadata, versions, and chunks.
5. **Review queue:** approve/reject changed information before publication.
6. **Videos:** add/edit/approve curated YouTube videos and classify channels.
7. **FAQs and guide content:** manage reviewed structured content.
8. **Update history:** show what changed, when, by whom, and which version became active.
9. **Admin roles:** restrict publishing and source-management actions to authorised users.

Automatic monitoring should detect and flag changes, not blindly rewrite the public knowledge base. High-impact information must be reviewed by a human before it becomes active.

---

# 7. DATA MODEL

Design a normalised schema with migrations. At minimum consider:

- `services`
- `service_topics`
- `service_guides`
- `service_steps`
- `service_documents_required`
- `service_fees`
- `service_faqs`
- `official_sources`
- `source_checks`
- `source_documents`
- `source_document_versions`
- `document_chunks`
- `curated_videos`
- `content_review_events`
- `content_updates`
- `users` / profile preferences if authentication is enabled
- `saved_items`
- `chat_sessions`
- `chat_messages` only when history is enabled by the user
- `admin_users` / role assignments
- `notification_preferences`

Include:
- stable IDs
- created/updated timestamps
- publication status
- source references
- version information
- soft deactivation where audit history is important

Do not duplicate authoritative fees or requirements in multiple places without a clear source-of-truth strategy. For rapidly changing facts, prefer approved structured records linked to the source document.

---

# 8. API CONTRACTS

Create and document versioned APIs. At minimum plan endpoints for:

- `GET /api/v1/services`
- `GET /api/v1/services/:slug`
- `GET /api/v1/services/:slug/guides`
- `GET /api/v1/services/:slug/videos`
- `GET /api/v1/updates`
- `GET /api/v1/search`
- `POST /api/v1/ai/chat`
- `POST /api/v1/ai/voice/transcribe`
- `POST /api/v1/ai/voice/speak` (or a streaming equivalent later)
- `GET /api/v1/sources/:id` where public source detail is appropriate
- Auth and saved-item endpoints if accounts are implemented.
- Protected admin endpoints for source, document, video, and review management.

Use consistent response envelopes, validation errors, pagination, and request IDs. Publish OpenAPI documentation. Do not expose internal ingestion or admin endpoints publicly.

---

# 9. SECURITY, PRIVACY, AND TRUST

Implement:
- HTTPS in production.
- Server-side secret management.
- Rate limiting on AI, search, and voice endpoints.
- Request validation and safe file handling.
- Authentication and role-based access for admin operations.
- Supabase row-level security where applicable.
- CORS restrictions.
- Audit logs for content approvals and admin changes.
- PII-aware logging and redaction.
- Data retention rules.
- Clear consent before microphone use.
- No raw voice retention by default.
- No unnecessary collection of identity information.
- User controls to clear saved conversations and account data.

Do not collect or request NID numbers, passwords, OTPs, bank details, or full identity documents for ordinary guidance. Warn users not to share these details in voice or chat.

Show a clear disclaimer:
“NirdeshLink AI is an independent information and guidance platform. It is not a government authority. Always confirm important requirements with the responsible official department.”

---

# 10. QUALITY, TESTING, AND ACCEPTANCE CRITERIA

Do not mark a feature complete because its screen exists. A feature is complete only when its main user flow works, errors are handled, and tests have been run.

## Flutter
- Unit tests for business logic.
- Widget tests for important screens and states.
- Navigation tests.
- Localization checks for Bangla and English.
- Layout tests for small and large screens.
- Accessibility checks: semantics, contrast, scalable text, touch target size.
- Permission-denied and offline states.

## Backend
- Unit tests for services and validation.
- Integration tests for database and API routes.
- Authentication and authorisation tests.
- Rate-limit tests for AI/voice endpoints.
- API contract/OpenAPI validation.

## RAG evaluation
Create a manually reviewed benchmark of at least 100–200 questions across:
- Bangla.
- English.
- Banglish/code-switching.
- Different phrasings of the same question.
- Ambiguous situations.
- Questions requiring clarification.
- Outdated or conflicting source cases.
- Questions with no official evidence.

Measure:
- Retrieval relevance/recall.
- Answer correctness.
- Citation correctness.
- Groundedness.
- Freshness/version correctness.
- Abstention when evidence is insufficient.
- Latency and token/cost usage.

Do not claim the AI is accurate without evaluation results. Keep benchmark questions and expected evidence in the repository.

## Voice evaluation
Test:
- Bangladeshi Bangla accents.
- Mixed Bangla-English speech.
- Common Banglish phrases.
- Quiet and noisy environments.
- Long and short utterances.
- Permission denied.
- Network interruption.
- Transcription correction.
- TTS pronunciation and intelligibility.

## End-to-end acceptance criteria

The first usable release must allow a guest user to:

1. Open the app and select Bangla or English.
2. Search for a government service.
3. Open a service detail page.
4. Read approved guidance and see official source information.
5. Open an approved YouTube tutorial.
6. Save a guide without creating an account.
7. Ask Nirdesh AI a text question.
8. Speak a question, review/edit the transcript, and submit it.
9. Receive a written AI answer with valid citations.
10. Play the answer aloud.
11. Ask a contextual follow-up question.
12. Understand when information is unavailable or needs official confirmation.

Admin acceptance:
1. Admin can add an official source.
2. Admin can ingest or manually import a document.
3. The system extracts and versions it.
4. Admin can inspect the extracted content.
5. Admin can approve or reject it.
6. Approved content becomes searchable by RAG.
7. A changed high-impact source is flagged for review, not automatically published.
8. Admin can curate and approve a YouTube video.

---

# 11. REQUIRED IMPLEMENTATION WORKFLOW — FOLLOW THIS ORDER

You are an autonomous coding agent. Follow these stages in order. Keep the project runnable throughout.

## Stage 0 — Repository and environment audit

Before editing:
1. Inspect the repository structure and existing code.
2. Identify existing Flutter, backend, database, and admin setup.
3. Inspect `sheba_bd_frontend.html` and preview assets if available.
4. Identify operating system, available SDKs, installed tooling, and existing tests.
5. Identify existing code that should be preserved.
6. Do not overwrite or delete user work.
7. Write `docs/PROJECT_AUDIT.md` and `docs/IMPLEMENTATION_PLAN.md`.
8. List assumptions, missing credentials, and external dependencies.

If the HTML reference is not present, continue using the design specification in this prompt. Do not block the entire project because a reference asset is missing.

## Stage 1 — Architecture and project foundation

1. Set up a clear monorepo or document the chosen repository structure.
2. Create Flutter app, Node.js API, Python AI service, and React admin app as appropriate.
3. Add environment templates and local development instructions.
4. Set up database migrations.
5. Define API contracts and provider interfaces.
6. Set up linting, formatting, and tests.
7. Write `docs/ARCHITECTURE.md`.

Do not add unnecessary infrastructure or microservices.

## Stage 2 — Flutter UI and navigation

1. Implement design tokens, typography, reusable components, and responsive layouts.
2. Implement onboarding/language selection.
3. Implement Home, Services, Service Details, Nirdesh AI, Saved, and Profile.
4. Implement empty, loading, error, offline, and permission states.
5. Use clearly labelled development fixtures only where backend data is not ready.
6. Keep mock repositories separate from production repositories.
7. Ensure every visible control has a meaningful action. No dead buttons.

At the end of this stage, the app should be navigable and visually coherent even if backend services are not connected.

## Stage 3 — Backend and content management

1. Implement database schema and migrations.
2. Implement service catalogue and content APIs.
3. Implement optional guest/local saved items and account sync if appropriate.
4. Build admin authentication and role checks.
5. Build source, document, video, and review management screens.
6. Add seed data only for clearly labelled development fixtures.
7. Never seed fake government fees or requirements as real data.

## Stage 4 — Official-source ingestion

1. Implement approved source registry.
2. Implement permitted fetchers for supported HTML/PDF/API sources.
3. Implement extraction, metadata preservation, chunking, and versioning.
4. Implement content hashes and change detection.
5. Implement review queue and approval workflow.
6. Implement ingestion logs, retry handling, and admin alerts.
7. Add one real service's verified official content first.

## Stage 5 — RAG assistant

1. Implement embedding provider abstraction.
2. Benchmark a multilingual embedding model with Bangla, English, and Banglish test questions.
3. Implement vector + keyword retrieval and metadata filters.
4. Implement LLM provider abstraction.
5. Implement grounded answer generation.
6. Validate citations server-side.
7. Implement clarifying questions and safe abstention.
8. Create the initial evaluation dataset and report.
9. Do not connect unverified demo content to production AI answers.

## Stage 6 — Voice

1. Implement audio recording and permission handling in Flutter.
2. Implement ASR provider abstraction.
3. Show editable transcript before submission.
4. Send the transcript through the same RAG chat pipeline.
5. Implement Bengali/English TTS provider abstraction.
6. Display written answer and source citations while audio is playable.
7. Implement playback controls and error states.
8. Test privacy and deletion behaviour.
9. Add full duplex/interruptible voice only after the basic flow is reliable.

## Stage 7 — YouTube library and saved content

1. Implement admin-curated video catalogue.
2. Implement approved video display and official player playback.
3. Add service/topic matching.
4. Implement guest bookmarks and optional sync.
5. Add video availability checks and review dates.

## Stage 8 — Integration, hardening, and release preparation

1. Run Flutter analyze, format, and tests.
2. Run backend lint, type checks, and tests.
3. Run Python lint and tests.
4. Run admin dashboard checks and tests.
5. Run end-to-end acceptance flows.
6. Fix issues rather than merely documenting them.
7. Check accessibility, responsive behaviour, privacy, and security.
8. Document deployment and rollback steps.
9. Produce a release checklist and known limitations.

---

# 12. CODING AGENT BEHAVIOUR RULES

These instructions are mandatory:

1. **Plan, then build.** Start with a repository audit and a phased plan, then continue implementation. Do not return only a plan.
2. **Work incrementally.** Complete one coherent phase at a time. Keep the code runnable and test after meaningful changes.
3. **Do not dump everything into one file.** Use feature-based modules, reusable widgets, services, repositories, models, and clear boundaries.
4. **Do not over-engineer.** Use the simplest architecture that supports the stated requirements and future model replacement.
5. **Do not silently change the product.** If a requirement is technically impossible, unsafe, legally questionable, or materially expensive, explain the issue and propose the closest practical alternative.
6. **Do not invent data.** Use official sources for real government facts. Clearly label development fixtures.
7. **Do not fake integrations.** If credentials are missing, build a clean provider interface and a clearly labelled local development adapter. Never claim a real API is connected when it is not.
8. **Do not hardcode secrets.** Use environment variables and provide `.env.example`.
9. **Do not expose API keys in Flutter.** All privileged AI, YouTube, ingestion, and provider calls must go through the backend.
10. **Do not make destructive changes without checking.** Preserve existing files, data, and project conventions.
11. **Do not ask the user to approve every small step.** Make sensible defaults and document them. Ask only when a genuine blocker or irreversible decision requires user input.
12. **Keep a decision log.** Record important architecture and product decisions in `docs/DECISIONS.md`.
13. **Keep a progress log.** Update `docs/PROGRESS.md` after each stage with completed work, tests run, issues, and next steps.
14. **Be honest about tests.** Report exactly which commands were run and whether they passed. Do not claim tests passed if they were not executed.
15. **Use official documentation.** Check current official package/provider documentation before integrating SDKs or APIs.
16. **Avoid premature optimisation.** First make the correct user flow work; then improve performance based on measurement.
17. **No placeholder buttons in completed screens.** Either implement the action, disable it with a clear explanation, or label it as “Coming soon”.
18. **No production mock data.** Development fixtures must be isolated and impossible to mistake for verified government information.
19. **Maintain accessibility and localisation from the beginning.** Do not leave Bangla support until the end.
20. **At each stage, summarise what changed and what remains.** Continue automatically unless blocked.

---

# 13. REPOSITORY STRUCTURE — SUGGESTED

Adapt this to the existing repository rather than forcing it if a sound structure already exists.

```text
nirdeshlink-ai/
  apps/
    mobile/                 # Flutter app
    admin/                  # React + TypeScript admin dashboard
  services/
    api/                    # Node.js + TypeScript API
    ai/                     # Python + FastAPI RAG/voice service
  packages/
    api-contracts/          # Shared API schemas/OpenAPI output if useful
  database/
    migrations/
    seed/
  docs/
    PROJECT_AUDIT.md
    IMPLEMENTATION_PLAN.md
    ARCHITECTURE.md
    DECISIONS.md
    PROGRESS.md
    DATA_SOURCES.md
    RAG_EVALUATION.md
    DEPLOYMENT.md
    PRIVACY_AND_SECURITY.md
  design/
    reference/
      sheba_bd_frontend.html
      previews/
  .env.example
  README.md
```

---

# 14. DEFINITION OF DONE

The project is not complete merely because the Flutter UI looks good.

A credible V1 is complete when:

- The Flutter app is navigable and responsive.
- Bangla and English localisation work.
- The six initial service categories are supported by the data model, while only verified content is publicly presented as authoritative.
- At least one service (start with E-Passport) has a complete, reviewed content pipeline.
- Users can search, read, save, watch approved tutorials, and ask AI.
- The RAG assistant retrieves approved source material and provides validated citations.
- The assistant asks clarifying questions when needed and abstains when evidence is insufficient.
- Voice input works through a real ASR provider or clearly documented development adapter.
- Users can review/edit transcripts.
- AI answers are shown as text and can be played using TTS.
- Admins can manage sources, documents, videos, and content review.
- Automated source changes are versioned and high-impact changes require human approval.
- Security, privacy, error handling, and core tests are implemented.
- Setup, environment configuration, architecture, and deployment are documented.

At the end, provide:
1. A concise summary of what was built.
2. The final repository structure.
3. Local setup/run commands for each application/service.
4. Required environment variables and which credentials are still missing.
5. Database migration and seed instructions.
6. Tests executed and their results.
7. Screenshots or a short walkthrough of the main flows if the environment supports it.
8. Known limitations and recommended next steps.

**Start now with Stage 0: inspect the repository and the NirdeshLink AI HTML design reference. Then write the audit and implementation plan, and proceed through the stages in order.**
