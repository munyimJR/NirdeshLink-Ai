CREATE TABLE IF NOT EXISTS services (
 slug text PRIMARY KEY, en text NOT NULL, bn text NOT NULL, category_en text NOT NULL, category_bn text NOT NULL,
 authority_en text NOT NULL, authority_bn text NOT NULL, portal text NOT NULL, aliases text NOT NULL
);
CREATE TABLE IF NOT EXISTS official_sources (
 id text PRIMARY KEY, service text NOT NULL REFERENCES services(slug), title text NOT NULL, authority text NOT NULL,
 url text NOT NULL UNIQUE, kind text NOT NULL CHECK(kind IN ('html','pdf','api','manual')), created_at text NOT NULL
);
CREATE TABLE IF NOT EXISTS versions (
 id text PRIMARY KEY, source_id text NOT NULL REFERENCES official_sources(id), digest text NOT NULL,
 section text NOT NULL, body_en text NOT NULL, body_bn text NOT NULL, locator text NOT NULL, publication_date text NOT NULL,
 created_at text NOT NULL, reviewed_at text, status text NOT NULL DEFAULT 'pending'
 CHECK(status IN ('pending','approved','rejected','superseded'))
);
CREATE UNIQUE INDEX IF NOT EXISTS one_active_guide ON versions(source_id, section) WHERE status='approved';
CREATE INDEX IF NOT EXISTS versions_by_source ON versions(source_id,section,created_at);
CREATE TABLE IF NOT EXISTS document_chunks (
 id text PRIMARY KEY, version_id text NOT NULL REFERENCES versions(id), ordinal integer NOT NULL, body text NOT NULL,
 embedding_json text, embedding_model text, UNIQUE(version_id,ordinal)
);
CREATE TABLE IF NOT EXISTS videos (
 id text PRIMARY KEY, service text NOT NULL REFERENCES services(slug), youtube_id text NOT NULL,
 title text NOT NULL, channel text NOT NULL, language text NOT NULL, topic text NOT NULL,
 classification text NOT NULL CHECK(classification IN ('official','independent')), status text NOT NULL DEFAULT 'pending',
 availability text NOT NULL DEFAULT 'unknown', created_at text NOT NULL, reviewed_at text, checked_at text
);
CREATE TABLE IF NOT EXISTS review_events (
 id text PRIMARY KEY, entity text NOT NULL, target text NOT NULL, action text NOT NULL, actor text NOT NULL, at text NOT NULL
);
CREATE TABLE IF NOT EXISTS source_checks (
 id text PRIMARY KEY, source_id text NOT NULL REFERENCES official_sources(id), outcome text NOT NULL, at text NOT NULL
);
