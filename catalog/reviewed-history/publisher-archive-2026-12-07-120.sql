-- 1992 TRT broadcasts documented in contemporary television listings and credits.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('at-kestanesi', 'At Kestanesi', 1992, 'Drama', 'drama', 'https://www.gastearsivi.com/gazete/tvde7gun/1992-03-29/67', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1992/4/9/12', ARRAY[4], 'TRT 1'),
  ('emret-muhtarim', 'Emret Muhtarım', 1992, 'Komedi', 'comedy', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1992/2/9/12', 'https://www.gastearsivi.com/gazete/tvde7gun/1992-04-12/30', ARRAY[13], 'TRT 1');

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
  ('at-kestanesi', 'publisher-ahmet-gulhan', 'Ahmet Gülhan', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-03-29/67'),
  ('at-kestanesi', 'publisher-meral-orhonsay', 'Meral Orhonsay', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-03-29/67'),
  ('at-kestanesi', 'publisher-aydemir-akbas', 'Aydemir Akbaş', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-03-29/67'),
  ('at-kestanesi', 'publisher-suna-pekuysal', 'Suna Pekuysal', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-03-29/67'),
  ('at-kestanesi', 'publisher-ozlem-selanik', 'Özlem Selanik', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-03-29/67'),
  ('at-kestanesi', 'publisher-erdinc-akbas', 'Erdinç Akbaş', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-03-29/67'),
  ('at-kestanesi', 'publisher-zeynel-karaca', 'Zeynel Karaca', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-03-29/67'),
  ('at-kestanesi', 'publisher-ani-ipekkaya', 'Ani İpekkaya', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-03-29/67'),
  ('at-kestanesi', 'publisher-ali-erdogan', 'Ali Erdoğan', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-03-29/67'),
  ('at-kestanesi', 'publisher-osman-yagmurdereli', 'Osman Yağmurdereli', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-03-29/67'),
  ('at-kestanesi', 'publisher-unal-kupeli', 'Ünal Küpeli', 'director', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-03-29/67'),
  ('at-kestanesi', 'publisher-zafer-yavuz', 'Zafer Yavuz', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-03-29/67'),
  ('emret-muhtarim', 'publisher-tekin-akmansoy', 'Tekin Akmansoy', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1992/2/9/12'),
  ('emret-muhtarim', 'publisher-osman-gidisoglu', 'Osman Gidişoğlu', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1992/2/9/12'),
  ('emret-muhtarim', 'publisher-sefika-umit-tolun', 'Şefika Ümit Tolun', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1992/2/9/12'),
  ('emret-muhtarim', 'publisher-senay-aksoy', 'Şenay Aksoy', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1992/2/9/12'),
  ('emret-muhtarim', 'publisher-sedat-demir', 'Sedat Demir', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1992/2/9/12'),
  ('emret-muhtarim', 'tvmaze-138443', 'Erol Aksoy', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1992/2/9/12'),
  ('emret-muhtarim', 'publisher-sahap-sayilgan', 'Şahap Sayılgan', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1992/2/9/12'),
  ('emret-muhtarim', 'publisher-recep-ayyildiz', 'Recep Ayyıldız', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1992/2/9/12'),
  ('emret-muhtarim', 'publisher-arzu-akmansoy', 'Arzu Akmansoy', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1992/2/9/12'),
  ('emret-muhtarim', 'publisher-tekin-akmansoy', 'Tekin Akmansoy', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1992/2/9/12')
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
