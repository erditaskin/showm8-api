-- Short-running atv and Star TV productions from autumn 2007.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('leylan', 'Leylan', 2007, 'Drama', 'drama', 'https://baseproductions.wordpress.com/home/', 'https://www.haberler.com/magazin/diziler-tek-tek-dokuluyor-haberi/', ARRAY[5], 'Star TV'),
  ('ertelenmis-hayatlar', 'Ertelenmiş Hayatlar', 2007, 'Drama', 'drama', 'https://www.kadinlarkulubu.com/konu/ertelenmis-hayatlar-atv.88423/', 'https://www.haberler.com/magazin/diziler-tek-tek-dokuluyor-haberi/', ARRAY[4], 'atv'),
  ('tilsim-adasi', 'Tılsım Adası', 2007, 'Fantastik', 'fantasy', 'https://www.diziler.com/haber/uc-boyutlu-animasyon-dizisi-tilsim-adasi-geliyor-680', 'https://www.haberler.com/magazin/diziler-tek-tek-dokuluyor-haberi/', ARRAY[1], 'atv');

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
  ('leylan', 'publisher-sinem-oztufan', 'Sinem Öztufan', 'actor', 'Leylan', 'https://baseproductions.wordpress.com/home/'),
  ('leylan', 'publisher-sermin-hurmeric', 'Sermin Hürmeriç', 'actor', 'Şiraz', 'https://baseproductions.wordpress.com/home/'),
  ('leylan', 'tvmaze-127885', 'Barış Kılıç', 'actor', 'Yaman', 'https://baseproductions.wordpress.com/home/'),
  ('leylan', 'tvmaze-152930', 'Saydam Yeniay', 'actor', 'Ayhan', 'https://baseproductions.wordpress.com/home/'),
  ('leylan', 'publisher-fulya-ozcan-unduz', 'Fulya Özcan Ündüz', 'actor', 'Adalet', 'https://baseproductions.wordpress.com/home/'),
  ('leylan', 'tvmaze-204374', 'Kaan Çakır', 'actor', 'Güven', 'https://baseproductions.wordpress.com/home/'),
  ('leylan', 'publisher-adalet-cimen', 'Adalet Çimen', 'actor', 'Derya', 'https://baseproductions.wordpress.com/home/'),
  ('leylan', 'publisher-nesrin-akdag', 'Nesrin Akdağ', 'actor', 'Hayal', 'https://baseproductions.wordpress.com/home/'),
  ('leylan', 'publisher-ece-naz-kiziltan', 'Ece Naz Kızıltan', 'actor', 'Yonca', 'https://baseproductions.wordpress.com/home/'),
  ('leylan', 'publisher-semra-dincer', 'Semra Dinçer', 'actor', 'Sebahat', 'https://baseproductions.wordpress.com/home/'),
  ('leylan', 'publisher-arife-gemlik', 'Arife Gemlik', 'actor', 'Yakut', 'https://baseproductions.wordpress.com/home/'),
  ('leylan', 'publisher-metin-yildirim', 'Metin Yıldırım', 'actor', 'Osman', 'https://baseproductions.wordpress.com/home/'),
  ('leylan', 'publisher-sahin-erturk', 'Şahin Ertürk', 'actor', 'Hasan', 'https://baseproductions.wordpress.com/home/'),
  ('leylan', 'publisher-seval-gokce', 'Seval Gökçe', 'actor', 'Seher', 'https://baseproductions.wordpress.com/home/'),
  ('leylan', 'publisher-ecem-altindoken', 'Ecem Altındöken', 'actor', 'Sedef', 'https://baseproductions.wordpress.com/home/'),
  ('leylan', 'publisher-ceyda-demir-lale', 'Ceyda Demir', 'director', NULL, 'https://baseproductions.wordpress.com/home/'),
  ('leylan', 'publisher-cemile-kirmizi-karadas', 'Cemile Kırmızı Karadaş', 'director', NULL, 'https://baseproductions.wordpress.com/home/'),
  ('leylan', 'publisher-sergin-akyaz', 'Sergin Akyaz', 'writer', NULL, 'https://baseproductions.wordpress.com/home/'),
  ('ertelenmis-hayatlar', 'tvmaze-137289', 'Deniz Uğur', 'actor', NULL, 'https://www.kadinlarkulubu.com/konu/ertelenmis-hayatlar-atv.88423/'),
  ('ertelenmis-hayatlar', 'publisher-gokhan-atalay', 'Gökhan Atalay', 'actor', NULL, 'https://www.kadinlarkulubu.com/konu/ertelenmis-hayatlar-atv.88423/'),
  ('ertelenmis-hayatlar', 'publisher-mesut-cakarli', 'Mesut Çakarlı', 'actor', NULL, 'https://www.kadinlarkulubu.com/konu/ertelenmis-hayatlar-atv.88423/'),
  ('ertelenmis-hayatlar', 'publisher-selda-ozer', 'Selda Özer', 'actor', NULL, 'https://www.kadinlarkulubu.com/konu/ertelenmis-hayatlar-atv.88423/'),
  ('ertelenmis-hayatlar', 'publisher-mehmet-cepic', 'Mehmet Çepiç', 'actor', NULL, 'https://www.kadinlarkulubu.com/konu/ertelenmis-hayatlar-atv.88423/'),
  ('ertelenmis-hayatlar', 'publisher-yeliz-dogramacilar', 'Yeliz Doğramacılar', 'actor', NULL, 'https://www.kadinlarkulubu.com/konu/ertelenmis-hayatlar-atv.88423/'),
  ('ertelenmis-hayatlar', 'publisher-hakan-buyuktopcu', 'Hakan Büyüktopçu', 'actor', NULL, 'https://www.kadinlarkulubu.com/konu/ertelenmis-hayatlar-atv.88423/'),
  ('ertelenmis-hayatlar', 'publisher-can-kahraman', 'Can Kahraman', 'actor', NULL, 'https://www.kadinlarkulubu.com/konu/ertelenmis-hayatlar-atv.88423/'),
  ('ertelenmis-hayatlar', 'tvmaze-101026', 'Sarp Akkaya', 'actor', NULL, 'https://www.kadinlarkulubu.com/konu/ertelenmis-hayatlar-atv.88423/'),
  ('ertelenmis-hayatlar', 'publisher-volkan-kocaturk', 'Volkan Kocatürk', 'director', NULL, 'https://www.kadinlarkulubu.com/konu/ertelenmis-hayatlar-atv.88423/'),
  ('ertelenmis-hayatlar', 'publisher-mine-kayaoglu-oz', 'Mine Kayaoğlu Öz', 'writer', NULL, 'https://www.kadinlarkulubu.com/konu/ertelenmis-hayatlar-atv.88423/'),
  ('ertelenmis-hayatlar', 'publisher-tarik-tufan', 'Tarık Tufan', 'writer', NULL, 'https://www.kadinlarkulubu.com/konu/ertelenmis-hayatlar-atv.88423/'),
  ('tilsim-adasi', 'tvmaze-303016', 'Hasan Yalnızoğlu', 'actor', NULL, 'https://www.diziler.com/haber/uc-boyutlu-animasyon-dizisi-tilsim-adasi-geliyor-680'),
  ('tilsim-adasi', 'publisher-semih-sergen', 'Semih Sergen', 'actor', NULL, 'https://www.diziler.com/haber/uc-boyutlu-animasyon-dizisi-tilsim-adasi-geliyor-680'),
  ('tilsim-adasi', 'tvmaze-385421', 'Serhan Ernak', 'actor', NULL, 'https://www.diziler.com/haber/uc-boyutlu-animasyon-dizisi-tilsim-adasi-geliyor-680'),
  ('tilsim-adasi', 'publisher-yildiz-asyali', 'Yıldız Asyalı', 'actor', NULL, 'https://www.diziler.com/haber/uc-boyutlu-animasyon-dizisi-tilsim-adasi-geliyor-680'),
  ('tilsim-adasi', 'publisher-selen-gorguzel', 'Selen Görgüzel', 'actor', NULL, 'https://www.diziler.com/haber/uc-boyutlu-animasyon-dizisi-tilsim-adasi-geliyor-680'),
  ('tilsim-adasi', 'tvmaze-134856', 'Begüm Öner', 'actor', NULL, 'https://www.diziler.com/haber/uc-boyutlu-animasyon-dizisi-tilsim-adasi-geliyor-680'),
  ('tilsim-adasi', 'publisher-mukadder-kizilca', 'Mukadder Kızılca', 'director', NULL, 'https://www.diziler.com/haber/uc-boyutlu-animasyon-dizisi-tilsim-adasi-geliyor-680'),
  ('tilsim-adasi', 'publisher-sevda-firat-ak', 'Sevda Fırat Ak', 'writer', NULL, 'https://www.diziler.com/haber/uc-boyutlu-animasyon-dizisi-tilsim-adasi-geliyor-680')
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
