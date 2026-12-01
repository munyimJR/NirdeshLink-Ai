# Implementation plan

| Stage | Deliverable | Verification |
| --- | --- | --- |
| 0 · Audit | Inventory the root app, tooling and four design references. | Inspect all references and identify simulated interactions. |
| 1 · Foundation | Keep Flutter at the root. Add a TypeScript gateway, internal FastAPI service, React admin, database migrations and environment templates. | Install dependencies and check contracts. |
| 2 · Flutter | Implement guest onboarding, bilingual navigation, discovery, detail, assistant, saved items and settings. | Exercise mobile and desktop layouts, search, deep navigation and preference persistence. |
| 3 · Content | Serve the six starting categories, manage official sources and reviewable records, isolate editor and reviewer permissions. | Test anonymous access, role boundaries and publication filtering. |
| 4 · Ingestion | Import an E-Passport source, hash versions, preserve metadata and queue changed documents for review. | Reimport identical content, change it, reject or publish, inspect history. |
| 5 · RAG | Retrieve current approved passages, support provider replacement, validate citations, clarify or abstain. | Test multilingual queries, insufficient evidence, invalid citations and retired versions. |
| 6 · Voice | Capture only after consent, transcribe, edit, submit through chat and play the written answer aloud. | Test failure paths locally. Evaluate real audio and accents with a configured provider and device. |
| 7 · Learning | Publish reviewed YouTube metadata, verify availability and save locally. | Only approved, available tutorials appear. |
| 8 · Release | Run analysis, builds and integration checks, document setup, limitations and rollback. | Record executed checks separately from external release gates. |

Start with one narrow E-Passport question supported by the official onboarding page. Stage its evidence for human approval. Add more procedures only as the editorial review queue clears.
