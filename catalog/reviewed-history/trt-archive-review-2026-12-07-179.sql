-- Uğurlugiller follows the official tabii season grouping.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('kantodan-tangoya', 'Kantodan Tangoya', 1989, 'Drama', 'drama', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1989/10/5/4', 'https://egazete.cumhuriyet.com.tr/katalog/192/1989/10/19/4', ARRAY[3], 'TRT 1'),
  ('ugurlugiller', 'Uğurlugiller', 1988, 'Komedi', 'comedy', 'https://www.gastearsivi.com/gazete/tvde7gun/1988-07-04/23', 'https://www.tabii.com/tr/detail/4513/ugurlugiller', ARRAY[55,13], 'TRT 1');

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
  ('kantodan-tangoya', 'tvmaze-310185', 'Aytaç Arman', 'actor', 'Mithat', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1989/10/5/4'),
  ('kantodan-tangoya', 'publisher-serap-aksoy', 'Serap Aksoy', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1989/10/5/4'),
  ('kantodan-tangoya', 'publisher-pitircik-akerman', 'Pıtırcık Akerman', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1989/10/5/4'),
  ('kantodan-tangoya', 'tvmaze-365002', 'Meral Çetinkaya', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1989/10/5/4'),
  ('kantodan-tangoya', 'tvmaze-113569', 'Tarık Ünlüoğlu', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1989/10/5/4'),
  ('kantodan-tangoya', 'publisher-filiz-suder', 'Filiz Süder', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1989/10/5/4'),
  ('kantodan-tangoya', 'publisher-tomris-giritlioglu', 'Tomris Giritlioğlu', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1989/10/5/4'),
  ('kantodan-tangoya', 'publisher-tomris-giritlioglu', 'Tomris Giritlioğlu', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1989/10/5/4'),
  ('kantodan-tangoya', 'publisher-ziya-oztan', 'Ziya Öztan', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1989/10/5/4'),
  ('ugurlugiller', 'publisher-yildiz-kenter', 'Yıldız Kenter', 'actor', 'Nebahat Hanım', 'https://www.gastearsivi.com/gazete/tvde7gun/1988-07-04/23'),
  ('ugurlugiller', 'publisher-sukran-gungor', 'Şükran Güngör', 'actor', 'Salim Bey', 'https://www.gastearsivi.com/gazete/tvde7gun/1988-07-04/23'),
  ('ugurlugiller', 'publisher-tevfik-gelenbe', 'Tevfik Gelenbe', 'actor', 'Nurcihan Kalfa', 'https://www.gastearsivi.com/gazete/tvde7gun/1988-07-04/23'),
  ('ugurlugiller', 'publisher-mubeccel-vardar', 'Mübeccel Vardar', 'actor', 'Türkân', 'https://www.gastearsivi.com/gazete/tvde7gun/1988-07-04/23'),
  ('ugurlugiller', 'tvmaze-204166', 'Ayhan Kavas', 'actor', 'Doğan', 'https://www.gastearsivi.com/gazete/tvde7gun/1988-07-04/23'),
  ('ugurlugiller', 'publisher-gurol-gokce', 'Gürol Gökçe', 'director', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1988-07-04/23'),
  ('ugurlugiller', 'publisher-ismet-kur', 'İsmet Kür', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1988-07-04/23'),
  ('ugurlugiller', 'publisher-turgut-ozakman', 'Turgut Özakman', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1988-07-04/23'),
  ('ugurlugiller', 'publisher-idil-yazgan', 'İdil Yazgan', 'actor', NULL, 'https://www.youtube.com/watch?v=bQXR5gkKMUc'),
  ('ugurlugiller', 'publisher-vildan-turkbas', 'Vildan Türkbaş', 'actor', NULL, 'https://www.youtube.com/watch?v=bQXR5gkKMUc'),
  ('ugurlugiller', 'publisher-ismail-yildiz', 'İsmail Yıldız', 'actor', NULL, 'https://www.youtube.com/watch?v=bQXR5gkKMUc'),
  ('ugurlugiller', 'tvmaze-136995', 'Mustafa Alabora', 'actor', NULL, 'https://www.youtube.com/watch?v=bQXR5gkKMUc'),
  ('ugurlugiller', 'publisher-atilla-yigit', 'Atilla Yiğit', 'actor', NULL, 'https://www.youtube.com/watch?v=bQXR5gkKMUc'),
  ('ugurlugiller', 'tvmaze-134335', 'Hakan Gerçek', 'actor', NULL, 'https://www.youtube.com/watch?v=bQXR5gkKMUc'),
  ('ugurlugiller', 'publisher-muhip-arciman', 'Muhip Arcıman', 'actor', NULL, 'https://www.youtube.com/watch?v=bQXR5gkKMUc'),
  ('ugurlugiller', 'publisher-gul-vergon', 'Gül Vergon', 'actor', NULL, 'https://www.youtube.com/watch?v=bQXR5gkKMUc'),
  ('ugurlugiller', 'publisher-ekrem-dumer', 'Ekrem Dümer', 'actor', NULL, 'https://www.youtube.com/watch?v=bQXR5gkKMUc'),
  ('ugurlugiller', 'tvmaze-138231', 'Suzan Aksoy', 'actor', NULL, 'https://www.youtube.com/watch?v=bQXR5gkKMUc'),
  ('ugurlugiller', 'publisher-goksel-kortay', 'Göksel Kortay', 'actor', NULL, 'https://www.youtube.com/watch?v=bQXR5gkKMUc'),
  ('ugurlugiller', 'publisher-filiz-kucuktepe', 'Filiz Küçüktepe', 'actor', NULL, 'https://www.youtube.com/watch?v=bQXR5gkKMUc'),
  ('ugurlugiller', 'publisher-gokhan-mete', 'Gökhan Mete', 'actor', NULL, 'https://www.youtube.com/watch?v=bQXR5gkKMUc'),
  ('ugurlugiller', 'tvmaze-161319', 'Yılmaz Gruda', 'actor', NULL, 'https://www.youtube.com/watch?v=bQXR5gkKMUc'),
  ('ugurlugiller', 'publisher-suna-pekuysal', 'Suna Pekuysal', 'actor', NULL, 'https://www.youtube.com/watch?v=bQXR5gkKMUc'),
  ('ugurlugiller', 'tvmaze-197121', 'Can Kolukısa', 'actor', NULL, 'https://www.youtube.com/watch?v=bQXR5gkKMUc'),
  ('ugurlugiller', 'tvmaze-190300', 'Gül Onat', 'actor', NULL, 'https://www.youtube.com/watch?v=bQXR5gkKMUc'),
  ('ugurlugiller', 'publisher-engin-alkan', 'Engin Alkan', 'actor', NULL, 'https://www.youtube.com/watch?v=bQXR5gkKMUc'),
  ('ugurlugiller', 'publisher-mehmet-birkiye', 'Mehmet Birkiye', 'actor', 'Doğan', 'https://www.youtube.com/watch?v=bQXR5gkKMUc')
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
