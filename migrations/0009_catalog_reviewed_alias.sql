-- The director's own filmography links Kara Kutu and the existing Behzat Ç. profile.
-- https://www.serdarakar.com.tr/blank-4
CREATE OR REPLACE FUNCTION catalog_canonical_person(person text) RETURNS text
LANGUAGE sql IMMUTABLE STRICT AS $$
  SELECT CASE person
    WHEN 'wikidata-q20474918' THEN 'pilot-hilal-saral'
    WHEN 'wikidata-q111303821' THEN 'pilot-sema-ergenekon'
    WHEN 'tvmaze-378784' THEN 'pilot-humeyra'
    WHEN 'tvmaze-138608' THEN 'pilot-engin-gunaydin'
    WHEN 'tvmaze-201860' THEN 'pilot-gulse-birsel'
    WHEN 'wikidata-q3479126' THEN 'pilot-serdar-akar'
    ELSE person
  END;
$$;
--> statement-breakpoint
UPDATE app_reference SET value = value WHERE name = 'credits';
