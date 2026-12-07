-- Add cast and writing credits documented in the March 1982 TRT premiere listings.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

WITH additions(id, name, kind, source) AS (
  VALUES
    ('publisher-cetin-karamanbey', 'Çetin Karamanbey', 'writer', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1982/3/25/4'),
    ('publisher-neriman-koksal', 'Neriman Köksal', 'actor', 'https://www.gastearsivi.com/gazete/milliyet2/1982-03-25/10'),
    ('publisher-nuri-alco', 'Nuri Alço', 'actor', 'https://www.gastearsivi.com/gazete/milliyet2/1982-03-25/10'),
    ('publisher-aynur-gokce', 'Aynur Gökçe', 'actor', 'https://www.gastearsivi.com/gazete/milliyet2/1982-03-25/10'),
    ('publisher-deniz-uysal', 'Deniz Uysal', 'actor', 'https://www.gastearsivi.com/gazete/milliyet2/1982-03-25/10'),
    ('publisher-sevinc-aslansoy', 'Sevinç Aslansoy', 'actor', 'https://www.gastearsivi.com/gazete/milliyet2/1982-03-25/10'),
    ('publisher-ufuk-tezeren', 'Ufuk Tezeren', 'actor', 'https://www.gastearsivi.com/gazete/milliyet2/1982-03-25/10')
), missing AS (
  SELECT jsonb_agg(to_jsonb(additions)) AS entries
  FROM additions, app_reference r
  WHERE r.name = 'credits' AND r.value ? 'sultanhisar-destani'
    AND NOT EXISTS (
      SELECT 1
      FROM jsonb_array_elements(r.value->'sultanhisar-destani') e
      WHERE e->>'id' = additions.id AND e->>'kind' = additions.kind
    )
)
UPDATE app_reference r
SET value = jsonb_set(r.value, '{sultanhisar-destani}', (r.value->'sultanhisar-destani') || missing.entries, false)
FROM missing
WHERE r.name = 'credits' AND missing.entries IS NOT NULL;

COMMIT;
