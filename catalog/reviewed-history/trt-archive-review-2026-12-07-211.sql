-- Preserve the catalogue's single group and use the cumulative TRT broadcast numbering.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

INSERT INTO episodes (show_slug, season, number, title)
SELECT show_slug, 1, episode, episode || '. Bölüm'
FROM seasons CROSS JOIN generate_series(2, 101) AS episode
WHERE show_slug = 'insanlik-hali-1991' AND number = 1
ON CONFLICT DO NOTHING;

UPDATE shows
SET metadata = metadata || '{"episodeNumbering":"cumulative","episodeCountSourceUrl":"https://egazetetest.cumhuriyet.com.tr/katalog/192/1994/6/22/17"}'::jsonb
WHERE slug = 'insanlik-hali-1991' AND metadata->>'episodeCountSourceUrl' IS NULL;

WITH additions(id, name, kind, source) AS (
  VALUES
    ('publisher-ali-poyrazoglu', 'Ali Poyrazoğlu', 'director', 'https://egazete.cumhuriyet.com.tr/katalog/192/1991/4/2/6'),
    ('publisher-ozdemir-ciftcioglu', 'Özdemir Çiftçioğlu', 'actor', 'https://egazete.cumhuriyet.com.tr/katalog/192/1994/2/23/23'),
    ('publisher-nur-gurkan', 'Nur Gürkan', 'actor', 'https://egazete.cumhuriyet.com.tr/katalog/192/1994/2/23/23'),
    ('publisher-suzan-aksoy', 'Suzan Aksoy', 'actor', 'https://egazete.cumhuriyet.com.tr/katalog/192/1994/2/23/23'),
    ('publisher-levent-can', 'Levent Can', 'actor', 'https://egazete.cumhuriyet.com.tr/katalog/192/1994/2/23/23'),
    ('publisher-ebru-avyildiz', 'Ebru Avyıldız', 'actor', 'https://egazete.cumhuriyet.com.tr/katalog/192/1994/2/23/23')
), missing AS (
  SELECT jsonb_agg(to_jsonb(additions) || jsonb_build_object('id', COALESCE(person.id, additions.id))) AS entries
  FROM additions
  CROSS JOIN app_reference r
  LEFT JOIN LATERAL (
    SELECT min(id) AS id FROM catalog_people
    WHERE name = additions.name AND id !~ '^publisher-'
    HAVING count(*) = 1
  ) person ON true
  WHERE r.name = 'credits' AND r.value ? 'insanlik-hali-1991'
    AND NOT EXISTS (
      SELECT 1 FROM jsonb_array_elements(r.value->'insanlik-hali-1991') e
      WHERE e->>'kind' = additions.kind
        AND (e->>'name' = additions.name OR catalog_canonical_person(e->>'id') = catalog_canonical_person(COALESCE(person.id, additions.id)))
    )
)
UPDATE app_reference r
SET value = jsonb_set(r.value, '{insanlik-hali-1991}', (r.value->'insanlik-hali-1991') || missing.entries, false)
FROM missing
WHERE r.name = 'credits' AND missing.entries IS NOT NULL;

COMMIT;
