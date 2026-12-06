\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);
CREATE TEMP TABLE catalog_input (document jsonb NOT NULL) ON COMMIT DROP;
\copy catalog_input FROM STDIN
