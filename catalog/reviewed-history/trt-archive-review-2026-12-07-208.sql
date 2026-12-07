-- Add credited cast and directors without inferring original episode numbers.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

WITH additions(slug, id, name, kind, character, source) AS (
  VALUES
    ('ana-1991', 'publisher-mehmet-beyazit', 'Mehmet Beyazıt', 'actor', 'İspiyoncu', 'https://www.gastearsivi.com/gazete/tvde7gun/1992-10-03/21'),
    ('ana-1991', 'publisher-reyhan-ayyuzlu', 'Reyhan Ayyüzlü', 'actor', 'Civciv', 'https://www.gastearsivi.com/gazete/tvde7gun/1992-10-03/21'),
    ('ana-1991', 'publisher-askin-enis', 'Aşkın Enis', 'actor', 'Sekreter', 'https://www.gastearsivi.com/gazete/tvde7gun/1992-10-03/21'),
    ('ana-1991', 'publisher-fatih-yildiz', 'Fatih Yıldız', 'actor', 'Kung-Fu', 'https://www.gastearsivi.com/gazete/tvde7gun/1992-10-03/21'),
    ('ana-1991', 'publisher-ahmet-demir', 'Ahmet Demir', 'actor', 'Uşak', 'https://www.gastearsivi.com/gazete/tvde7gun/1992-10-03/21'),
    ('mini-mini-buyukler', 'publisher-ulku-erakalin', 'Ülkü Erakalın', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1993/2/24/10'),
    ('mahmut-mangal', 'publisher-tumay-dane', 'Tümay Dane', 'director', NULL, 'https://avesis.gazi.edu.tr/advisingTheses/details/2ffed59a-d622-4844-bf55-2869f5429816/oai')
), changes AS (
  SELECT a.slug, (r.value->a.slug) || jsonb_agg(jsonb_strip_nulls(to_jsonb(a) - 'slug')) AS entries
  FROM additions a
  JOIN shows s ON s.slug = a.slug
  JOIN app_reference r ON r.name = 'credits' AND r.value ? a.slug
  WHERE NOT EXISTS (
    SELECT 1 FROM jsonb_array_elements(r.value->a.slug) e
    WHERE catalog_canonical_person(e->>'id') = catalog_canonical_person(a.id)
      AND e->>'kind' = a.kind
  )
  GROUP BY a.slug, r.value
), patch AS (
  SELECT jsonb_object_agg(slug, entries) AS value FROM changes
)
UPDATE app_reference r
SET value = r.value || patch.value
FROM patch
WHERE r.name = 'credits' AND patch.value IS NOT NULL;

COMMIT;
