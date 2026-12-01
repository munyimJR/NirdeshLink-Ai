# Release checklist and known limitations

## Before release

- [ ] A reviewer checks every published guide, translation and tutorial. The local content was approved in bulk, and tutorials were not watched.
- [ ] Choose a release application ID (currently `com.example.nirdeshlink`) and configure Android and iOS signing. Android release builds currently use debug keys.
- [ ] Replace the default Flutter launcher icons and web icons with NirdeshLink artwork.
- [ ] Supply production credentials: `DATABASE_URL`, `INTERNAL_KEY`, editorial keys, model, embedding and speech provider settings, `YOUTUBE_API_KEY`.
- [ ] Smoke-test the Docker Compose or hosted deployment, including PostgreSQL row security.
- [ ] Test microphone, playback and Bangla rendering on physical Android and iOS devices.
- [ ] Evaluate speech with Bangladeshi speakers, mixed speech and noisy rooms.
- [ ] Have a second person review the benchmark labels, and add questions the current rules were not tuned on.
- [ ] Publish privacy and terms text approved by the project owner.

## Known limitations

| Area | Limitation |
| --- | --- |
| Content | Guides are short. There are no passport or NID fees. Birth registration covers the Dubai consulate only. |
| Screenshots | None for passport or birth registration. Official pages can change after capture. |
| Retrieval | SQLite uses keyword matching with a small English, Banglish and Bangla word list. Semantic retrieval needs PostgreSQL and an embedding model. |
| Local model | Extractive mode relies on keyword rules to decline fee, document, eligibility and timing questions. Differently worded questions may still receive a related passage. |
| Development assistant | Without a model it answers only a few exact passport questions. |
| Speech | English works locally. Bangla recognition is unreliable on synthetic audio and untested with real speakers. A hosted speech provider is the likely fix. Voice is push-to-talk only. |
| Speed | Bangla questions can take 5 to 35 seconds on a laptop CPU. |
| Accounts | No sign-in or sync. Bookmarks stay on the device. |
| Notifications | In-app updates only. No push delivery. |
| Admin | Documents are imported as text or fetched by the monitor. There is no file upload or topic editor. |
| Redaction | Long numbers and labelled codes are removed from typed questions. Names, addresses and spoken audio are not redacted before the speech provider receives them. |
| Scaling | Rate limits are per process. Run one gateway instance. |
