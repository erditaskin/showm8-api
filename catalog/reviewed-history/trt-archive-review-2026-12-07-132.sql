-- Original TRT series, with episode count from the verified ATV rebroadcast.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('bir-milyara-bir-cocuk', 'Bir Milyara Bir Çocuk', 1990, 'Komedi', 'comedy', 'https://egazete.cumhuriyet.com.tr/katalog/192/1994/6/5/15', 'https://egazete.cumhuriyet.com.tr/katalog/192/1994/6/5/15', ARRAY[5], 'TRT 1');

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
  ('bir-milyara-bir-cocuk', 'publisher-ercan-yazgan', 'Ercan Yazgan', 'actor', NULL, 'https://www.tvarchiwum.pl/bir-milyara-bir-cocuk-1990'),
  ('bir-milyara-bir-cocuk', 'publisher-mujdat-gezen', 'Müjdat Gezen', 'actor', NULL, 'https://www.tvarchiwum.pl/bir-milyara-bir-cocuk-1990'),
  ('bir-milyara-bir-cocuk', 'tvmaze-137266', 'Ayşen Gruda', 'actor', NULL, 'https://www.tvarchiwum.pl/bir-milyara-bir-cocuk-1990'),
  ('bir-milyara-bir-cocuk', 'tvmaze-142229', 'Müge Akyamaç', 'actor', NULL, 'https://www.tvarchiwum.pl/bir-milyara-bir-cocuk-1990'),
  ('bir-milyara-bir-cocuk', 'pilot-humeyra', 'Hümeyra', 'actor', NULL, 'https://www.tvarchiwum.pl/bir-milyara-bir-cocuk-1990'),
  ('bir-milyara-bir-cocuk', 'publisher-ekrem-dumer', 'Ekrem Dümer', 'actor', NULL, 'https://www.tvarchiwum.pl/bir-milyara-bir-cocuk-1990'),
  ('bir-milyara-bir-cocuk', 'publisher-selcuk-yula', 'Selçuk Yula', 'actor', NULL, 'https://www.tvarchiwum.pl/bir-milyara-bir-cocuk-1990'),
  ('bir-milyara-bir-cocuk', 'publisher-orhan-cagman', 'Orhan Çağman', 'actor', NULL, 'https://www.tvarchiwum.pl/bir-milyara-bir-cocuk-1990'),
  ('bir-milyara-bir-cocuk', 'publisher-belkis-dilligil', 'Belkıs Dilligil', 'actor', NULL, 'https://www.tvarchiwum.pl/bir-milyara-bir-cocuk-1990'),
  ('bir-milyara-bir-cocuk', 'publisher-aykut-oray', 'Aykut Oray', 'actor', NULL, 'https://www.tvarchiwum.pl/bir-milyara-bir-cocuk-1990'),
  ('bir-milyara-bir-cocuk', 'publisher-aydemir-akbas', 'Aydemir Akbaş', 'actor', NULL, 'https://www.tvarchiwum.pl/bir-milyara-bir-cocuk-1990'),
  ('bir-milyara-bir-cocuk', 'tvmaze-189502', 'Güler Ökten', 'actor', NULL, 'https://www.tvarchiwum.pl/bir-milyara-bir-cocuk-1990'),
  ('bir-milyara-bir-cocuk', 'publisher-gulsen-tuncer', 'Gülsen Tuncer', 'actor', NULL, 'https://www.tvarchiwum.pl/bir-milyara-bir-cocuk-1990'),
  ('bir-milyara-bir-cocuk', 'publisher-guzin-ozipek', 'Güzin Özipek', 'actor', NULL, 'https://www.tvarchiwum.pl/bir-milyara-bir-cocuk-1990'),
  ('bir-milyara-bir-cocuk', 'publisher-erdinc-akbas', 'Erdinç Akbaş', 'actor', NULL, 'https://www.tvarchiwum.pl/bir-milyara-bir-cocuk-1990'),
  ('bir-milyara-bir-cocuk', 'publisher-evin-esen', 'Evin Esen', 'actor', NULL, 'https://www.tvarchiwum.pl/bir-milyara-bir-cocuk-1990'),
  ('bir-milyara-bir-cocuk', 'publisher-ugurtan-sayiner', 'Uğurtan Sayıner', 'actor', NULL, 'https://www.tvarchiwum.pl/bir-milyara-bir-cocuk-1990'),
  ('bir-milyara-bir-cocuk', 'publisher-umit-yesin', 'Ümit Yesin', 'actor', NULL, 'https://www.tvarchiwum.pl/bir-milyara-bir-cocuk-1990'),
  ('bir-milyara-bir-cocuk', 'publisher-arif-erkin-guzelbeyoglu', 'Arif Erkin Güzelbeyoğlu', 'actor', NULL, 'https://www.tvarchiwum.pl/bir-milyara-bir-cocuk-1990'),
  ('bir-milyara-bir-cocuk', 'publisher-cem-karaca', 'Cem Karaca', 'actor', NULL, 'https://www.tvarchiwum.pl/bir-milyara-bir-cocuk-1990'),
  ('bir-milyara-bir-cocuk', 'publisher-cezmi-sezer', 'Cezmi Sezer', 'actor', NULL, 'https://www.tvarchiwum.pl/bir-milyara-bir-cocuk-1990'),
  ('bir-milyara-bir-cocuk', 'publisher-ulku-tamer', 'Ülkü Tamer', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1994/6/5/15'),
  ('bir-milyara-bir-cocuk', 'publisher-ulku-tamer', 'Ülkü Tamer', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1994/6/5/15')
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
