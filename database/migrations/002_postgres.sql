CREATE EXTENSION IF NOT EXISTS vector;
ALTER TABLE document_chunks ADD COLUMN IF NOT EXISTS embedding vector;
CREATE INDEX IF NOT EXISTS chunk_terms ON document_chunks USING gin(to_tsvector('simple',body));
DO $$
DECLARE tbl text;
BEGIN
 FOREACH tbl IN ARRAY ARRAY['services','official_sources','versions','document_chunks','videos','review_events','source_checks'] LOOP
  EXECUTE format('ALTER TABLE %I ENABLE ROW LEVEL SECURITY',tbl);
 END LOOP;
END $$;
