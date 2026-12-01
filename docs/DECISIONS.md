# Decisions

- Keep the existing Flutter root so standard Flutter and IDE commands still work. The Design directory remains the reference archive.
- Guests own preferences and bookmarks on their device. Conversation context lives in memory. Account sync and push delivery are optional future integrations.
- Use the same version/review workflow for SQLite local development and PostgreSQL deployment. The API exclusively owns publishing. The private AI service receives only candidate evidence selected by the gateway.
- Every imported version starts pending. First-party source discovery and editorial publication are distinct operations.
- Run the provider-free development assistant in explicitly labelled extractive mode. Production generation and speech require configured server-side providers.
