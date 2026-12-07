-- TRT verifies both totals. Avrupa Avrupa season boundaries: https://sinemaz.com/dizi/avrupa-avrupa/bolumler.
-- Yol Ayrımı finale and cast: https://www.youtube.com/watch?v=riquFtYBaWA
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('avrupa-avrupa', 'Avrupa Avrupa', 2011, 'Komedi', 'comedy', 'https://www.castmedya.net/projeler/arsiv/avrupa-avrupa/', 'https://www.trt1.com.tr/diziler/avrupa-avrupa/bolum', ARRAY[34,45,12], 'TRT 1'),
  ('yol-ayrimi', 'Yol Ayrımı', 2012, 'Drama', 'drama', 'https://www.sinematurk.com/film/48332-yol-ayrimi', 'https://www.tabii.com/tr/detail/7906/yol-ayrimi', ARRAY[28], 'TRT 1');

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
       (number + COALESCE((SELECT sum(size) FROM unnest(season_sizes[1:season-1]) AS size), 0)) || '. Bölüm'
FROM reviewed_series CROSS JOIN LATERAL generate_subscripts(season_sizes, 1) AS season
CROSS JOIN LATERAL generate_series(1, season_sizes[season]) AS number
ON CONFLICT DO NOTHING;

WITH reviewed(slug, id, name, kind, character, credit_source) AS (
VALUES
  ('avrupa-avrupa', 'tvmaze-113569', 'Tarık Ünlüoğlu', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/avrupa-avrupa/'),
  ('avrupa-avrupa', 'tvmaze-139018', 'Selen Seyven', 'actor', 'Gül Koparan', 'https://www.castmedya.net/projeler/arsiv/avrupa-avrupa/'),
  ('avrupa-avrupa', 'tvmaze-142224', 'Burak Serdar Şanal', 'actor', 'Can Beceren', 'https://www.castmedya.net/projeler/arsiv/avrupa-avrupa/'),
  ('avrupa-avrupa', 'publisher-zuhal-topal', 'Zuhal Topal', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/avrupa-avrupa/'),
  ('avrupa-avrupa', 'tvmaze-186321', 'Şehsuvar Aktaş', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/avrupa-avrupa/'),
  ('avrupa-avrupa', 'tvmaze-190885', 'Kadir Çöpdemir', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/avrupa-avrupa/'),
  ('avrupa-avrupa', 'tvmaze-193551', 'Günay Karacaoğlu', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/avrupa-avrupa/'),
  ('avrupa-avrupa', 'tvmaze-137664', 'Ahmet Saraçoğlu', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/avrupa-avrupa/'),
  ('avrupa-avrupa', 'tvmaze-138444', 'Tarık Papuççuoğlu', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/avrupa-avrupa/'),
  ('avrupa-avrupa', 'publisher-cevriye-demir', 'Cevriye Demir', 'director', NULL, 'https://www.castmedya.net/projeler/arsiv/avrupa-avrupa/'),
  ('avrupa-avrupa', 'publisher-barkin-senuren', 'Barkın Şenüren', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/avrupa-avrupa/'),
  ('yol-ayrimi', 'tvmaze-136606', 'Engin Altan Düzyatan', 'actor', 'Murat', 'https://www.sinematurk.com/film/48332-yol-ayrimi'),
  ('yol-ayrimi', 'publisher-ahmet-ugurlu', 'Ahmet Uğurlu', 'actor', NULL, 'https://www.sinematurk.com/film/48332-yol-ayrimi'),
  ('yol-ayrimi', 'tvmaze-137385', 'İlker Kızmaz', 'actor', NULL, 'https://www.sinematurk.com/film/48332-yol-ayrimi'),
  ('yol-ayrimi', 'tvmaze-129263', 'Dolunay Soysert', 'actor', NULL, 'https://www.sinematurk.com/film/48332-yol-ayrimi'),
  ('yol-ayrimi', 'publisher-haluk-comert', 'Haluk Cömert', 'actor', 'İsmet İnönü', 'https://www.sinematurk.com/film/48332-yol-ayrimi'),
  ('yol-ayrimi', 'tvmaze-466624', 'Yavuz Sepetçi', 'actor', 'Mustafa Kemal Atatürk', 'https://www.sinematurk.com/film/48332-yol-ayrimi'),
  ('yol-ayrimi', 'publisher-seda-yildiz', 'Seda Yıldız', 'actor', NULL, 'https://www.sinematurk.com/film/48332-yol-ayrimi'),
  ('yol-ayrimi', 'tvmaze-139453', 'İbrahim Kendirci', 'actor', NULL, 'https://www.sinematurk.com/film/48332-yol-ayrimi'),
  ('yol-ayrimi', 'tvmaze-138177', 'Ali Sürmeli', 'actor', NULL, 'https://www.sinematurk.com/film/48332-yol-ayrimi'),
  ('yol-ayrimi', 'publisher-mina-ozlem-sagdic', 'Mina Özlem Sağdıç', 'actor', NULL, 'https://www.sinematurk.com/film/48332-yol-ayrimi'),
  ('yol-ayrimi', 'publisher-yasin-uslu', 'Yasin Uslu', 'director', NULL, 'https://www.sinematurk.com/film/48332-yol-ayrimi'),
  ('yol-ayrimi', 'publisher-basar-basaran', 'Başar Başaran', 'writer', NULL, 'https://www.sinematurk.com/film/48332-yol-ayrimi'),
  ('yol-ayrimi', 'publisher-alev-alatli', 'Alev Alatlı', 'writer', NULL, 'https://www.sinematurk.com/film/48332-yol-ayrimi'),
  ('yol-ayrimi', 'pilot-bahadir-ozdener', 'Bahadır Özdener', 'writer', NULL, 'https://www.sinematurk.com/film/48332-yol-ayrimi')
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
ON CONFLICT (name) DO UPDATE SET value = EXCLUDED.value || app_reference.value
WHERE NOT (app_reference.value ?& ARRAY(SELECT slug FROM by_series));

COMMIT;
