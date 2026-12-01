CREATE TABLE IF NOT EXISTS source_snapshots (
 source_id text PRIMARY KEY REFERENCES official_sources(id), digest text NOT NULL, retrieved_at text NOT NULL
);
CREATE TABLE IF NOT EXISTS source_options (
 source_id text PRIMARY KEY REFERENCES official_sources(id), enabled integer NOT NULL CHECK(enabled IN (0,1))
);
