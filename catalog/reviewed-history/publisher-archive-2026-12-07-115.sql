-- 2009 TRT 1 series documented by an archive-based study with a 13-episode broadcast run.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('aynadaki-dusman', 'Aynadaki Düşman: Teşkilat', 2009, 'Suç', 'crime', 'https://acikerisim.msgsu.edu.tr/xmlui/bitstream/handle/20.500.14124/3615/330953.pdf?sequence=1#page=305', 'https://acikerisim.msgsu.edu.tr/xmlui/bitstream/handle/20.500.14124/3615/330953.pdf?sequence=1#page=299', ARRAY[13], 'TRT 1');

DO $$
BEGIN
  IF EXISTS (
    SELECT 1
    FROM reviewed_series p JOIN shows s ON s.slug = p.slug OR s.metadata->>'sourceUrl' = p.source OR (s.title = p.title AND s.year = p.year)
    WHERE s.slug <> p.slug OR s.year <> p.year OR s.metadata->>'sourceUrl' IS DISTINCT FROM p.source
  ) THEN
    RAISE EXCEPTION 'Existing series conflicts with the reviewed platform identity';
  END IF;
END;
$$;

INSERT INTO shows (slug, title, year, genre, rating, poster, color, featured_season, featured_episode, metadata)
SELECT slug, title, year, genre, '—', 'https://s8-media.erdapi.com/catalog/placeholders/show.webp',
       '#292d3d', 1, 1, jsonb_build_object('country', 'tr', 'language', 'tr', 'platform', platform,
         'genre', genre_id, 'sourceUrl', source, 'episodeSourceUrl', episode_source)
FROM reviewed_series ON CONFLICT (slug) DO NOTHING;

INSERT INTO seasons (show_slug, number)
SELECT slug, season FROM reviewed_series CROSS JOIN LATERAL generate_subscripts(season_sizes, 1) AS season
ON CONFLICT DO NOTHING;

INSERT INTO episodes (show_slug, season, number, title)
SELECT slug, season, number,
       number || '. Bölüm'
FROM reviewed_series CROSS JOIN LATERAL generate_subscripts(season_sizes, 1) AS season
CROSS JOIN LATERAL generate_series(1, season_sizes[season]) AS number
ON CONFLICT DO NOTHING;

WITH reviewed(slug, id, name, kind, character, credit_source) AS (
VALUES
  ('aynadaki-dusman', 'publisher-haluk-piyes', 'Haluk Piyes', 'actor', 'Murat Şahin', 'https://acikerisim.msgsu.edu.tr/xmlui/bitstream/handle/20.500.14124/3615/330953.pdf?sequence=1#page=305'),
  ('aynadaki-dusman', 'tvmaze-110856', 'Mine Tugay', 'actor', 'Nisan Yağmur', 'https://acikerisim.msgsu.edu.tr/xmlui/bitstream/handle/20.500.14124/3615/330953.pdf?sequence=1#page=305'),
  ('aynadaki-dusman', 'tvmaze-180991', 'Mehmet Çevik', 'actor', 'Tahir Baba', 'https://acikerisim.msgsu.edu.tr/xmlui/bitstream/handle/20.500.14124/3615/330953.pdf?sequence=1#page=305'),
  ('aynadaki-dusman', 'publisher-munir-akca', 'Münir Akça', 'actor', 'Servet Yağmur', 'https://acikerisim.msgsu.edu.tr/xmlui/bitstream/handle/20.500.14124/3615/330953.pdf?sequence=1#page=305'),
  ('aynadaki-dusman', 'tvmaze-320746', 'Fadik Sevin Atasoy', 'actor', 'Zerrin Batıkaya', 'https://acikerisim.msgsu.edu.tr/xmlui/bitstream/handle/20.500.14124/3615/330953.pdf?sequence=1#page=305'),
  ('aynadaki-dusman', 'publisher-safak-sezer', 'Şafak Sezer', 'actor', 'Çelebi', 'https://acikerisim.msgsu.edu.tr/xmlui/bitstream/handle/20.500.14124/3615/330953.pdf?sequence=1#page=305'),
  ('aynadaki-dusman', 'publisher-derya-ucar', 'Derya Uçar', 'actor', 'Müjde', 'https://acikerisim.msgsu.edu.tr/xmlui/bitstream/handle/20.500.14124/3615/330953.pdf?sequence=1#page=305'),
  ('aynadaki-dusman', 'publisher-yaren-banu-akba', 'Yaren Banu Akba', 'actor', 'Buket', 'https://acikerisim.msgsu.edu.tr/xmlui/bitstream/handle/20.500.14124/3615/330953.pdf?sequence=1#page=305'),
  ('aynadaki-dusman', 'tvmaze-193553', 'İbrahim Selim', 'actor', 'Zeki', 'https://acikerisim.msgsu.edu.tr/xmlui/bitstream/handle/20.500.14124/3615/330953.pdf?sequence=1#page=305'),
  ('aynadaki-dusman', 'tvmaze-127885', 'Barış Kılıç', 'actor', 'Kaan Candemir', 'https://acikerisim.msgsu.edu.tr/xmlui/bitstream/handle/20.500.14124/3615/330953.pdf?sequence=1#page=305'),
  ('aynadaki-dusman', 'publisher-mahir-akhan', 'Mahir Akhan', 'actor', 'Raci', 'https://acikerisim.msgsu.edu.tr/xmlui/bitstream/handle/20.500.14124/3615/330953.pdf?sequence=1#page=305'),
  ('aynadaki-dusman', 'publisher-cenk-izgoren', 'Cenk İzgören', 'actor', 'Kagir', 'https://acikerisim.msgsu.edu.tr/xmlui/bitstream/handle/20.500.14124/3615/330953.pdf?sequence=1#page=305'),
  ('aynadaki-dusman', 'publisher-ece-sakar', 'Ece Şakar', 'actor', 'Hazal', 'https://acikerisim.msgsu.edu.tr/xmlui/bitstream/handle/20.500.14124/3615/330953.pdf?sequence=1#page=305'),
  ('aynadaki-dusman', 'publisher-haluk-bozgeyikli', 'Haluk Bozgeyikli', 'actor', 'Müsteşar', 'https://acikerisim.msgsu.edu.tr/xmlui/bitstream/handle/20.500.14124/3615/330953.pdf?sequence=1#page=305'),
  ('aynadaki-dusman', 'publisher-yurdaer-tosun', 'Yurdaer Tosun', 'actor', 'Hayri Karaduman', 'https://acikerisim.msgsu.edu.tr/xmlui/bitstream/handle/20.500.14124/3615/330953.pdf?sequence=1#page=305'),
  ('aynadaki-dusman', 'publisher-omer-tumen', 'Ömer Tümen', 'actor', 'Varucan', 'https://acikerisim.msgsu.edu.tr/xmlui/bitstream/handle/20.500.14124/3615/330953.pdf?sequence=1#page=305'),
  ('aynadaki-dusman', 'publisher-kamil-aydin', 'Kamil Aydın', 'director', NULL, 'https://acikerisim.msgsu.edu.tr/xmlui/bitstream/handle/20.500.14124/3615/330953.pdf?sequence=1#page=305'),
  ('aynadaki-dusman', 'publisher-erkan-ciplak', 'Erkan Çıplak', 'writer', NULL, 'https://acikerisim.msgsu.edu.tr/xmlui/bitstream/handle/20.500.14124/3615/330953.pdf?sequence=1#page=305'),
  ('aynadaki-dusman', 'publisher-hakan-kursun', 'Hakan Kurşun', 'writer', NULL, 'https://acikerisim.msgsu.edu.tr/xmlui/bitstream/handle/20.500.14124/3615/330953.pdf?sequence=1#page=305')
), by_series AS (
  SELECT slug, jsonb_agg(jsonb_strip_nulls(jsonb_build_object(
    'id', reviewed.id, 'name', name, 'kind', kind, 'character', character,
    'source', credit_source
  ))) AS credits
  FROM reviewed
  GROUP BY slug
)
INSERT INTO app_reference (name, value)
SELECT 'credits', jsonb_object_agg(slug, credits) FROM by_series
ON CONFLICT (name) DO UPDATE SET value = EXCLUDED.value || app_reference.value;

COMMIT;
