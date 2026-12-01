# Architecture

Flutter and the React editorial console use the versioned Express API. The gateway checks input, applies rate limits and selects approved active versions from the catalogue. Flutter retains anonymous preferences and bookmarks locally. Messages and voice bytes stay transient. The console sends its role credential per request and holds it in memory.

The database stores catalogue metadata, official sources, immutable document versions, chunks, review events, video submissions and availability checks. Replacing a version and recording the review occur in one transaction. Retrieval reads approved current evidence. SQLite supports a single-process local development setup. PostgreSQL with pgvector is the deployment target.

The gateway calls a private FastAPI application for embeddings, grounded generation, transcription and synthesis. Environment settings select the provider. Only server-generated metadata is returned as citations. The monitoring worker checks registered sources and YouTube availability independently of public browsing.
