\set ON_ERROR_STOP on
BEGIN;

CREATE TEMP TABLE pilot_input (document jsonb NOT NULL) ON COMMIT DROP;
\copy pilot_input FROM STDIN
