# Deployment and rollback

1. Back up the database and record the currently deployed container tags. Apply the SQL migrations in file order to a PostgreSQL instance with pgvector. Use a private schema or server-owned tables with row-level security and no anonymous grants. The gateway also applies idempotent migrations on startup.
2. Provide a database URL, unique internal credential, individual editorial credentials and allowed browser origins. Configure the private model, embedding and speech providers. Enable the YouTube API key for scheduled availability checks.
3. Build from the repository root using the supplied API and AI Dockerfiles. In the Compose example, set POSTGRES_PASSWORD and COMPOSE_DATABASE_URL for its private db host. Run `docker compose up --build -d`. Bind the gateway behind a TLS reverse proxy. Allow the public versioned API and restrict editorial access. Block external access to `/internal/`, port 8000, and the database.
4. Build the admin with VITE_API_BASE_URL and serve its dist directory over HTTPS. Build Flutter with the public API_BASE_URL. Configure Android release signing, the release application identifier, and iOS signing in the appropriate platform projects.
5. Populate the initial editorial queue with `node services/api/dist/start.js --stage-passport` in the API container. Inspect the government page and video, check bilingual content, and then approve or reject each candidate. Run the monitor separately from interactive requests.
6. Check health, public source visibility, current evidence, role controls, citations, microphone consent, transcription editing and playback. Recheck them against the release provider and real devices.

To roll back application code, deploy the preceding image and frontend bundle against the compatible schema. For a content correction, submit the prior reviewed text as a new revision and have a reviewer approve it. This preserves the event history. Restore the pre-deployment backup to a separate database and validate it before switching traffic if a schema rollback is necessary.

Docker and a hosted Supabase instance were unavailable on the development host. The SQL migrations were tested with embedded PostgreSQL and pgvector. Container startup and target-host networking require a deployment-environment smoke test.
