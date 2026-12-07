-- One TRT anthology with three five-episode groups.
-- https://www.trt1.com.tr/diziler/yuzyillik-muhur-kadin-kahramanlar
-- https://www.trt1.com.tr/diziler/yuzyillik-muhur-gayrimuslim-kahramanlar
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('yuzyillik-muhur', 'Yüzyıllık Mühür', 2016, 'Drama', 'drama', 'https://www.trt.net.tr/pdfs/event-reports/2016.pdf#page=25', 'https://www.trt1.com.tr/diziler/yuzyillik-muhur-genc-kahramanlar', ARRAY[15], 'TRT 1');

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
       CASE WHEN number <= 5 THEN 'Genç Kahramanlar'
            WHEN number <= 10 THEN 'Kadın Kahramanlar'
            ELSE 'Gayrimüslim Kahramanlar' END
       || ' · ' || ((number - 1) % 5 + 1) || '. Bölüm'
FROM reviewed_series CROSS JOIN LATERAL generate_subscripts(season_sizes, 1) AS season
CROSS JOIN LATERAL generate_series(1, season_sizes[season]) AS number
ON CONFLICT DO NOTHING;

WITH reviewed(slug, id, name, kind, character, credit_source) AS (
VALUES
  ('yuzyillik-muhur', 'tvmaze-101019', 'Yiğit Özşener', 'actor', 'Binbaşı Hilmi', 'https://www.trt.net.tr/pdfs/event-reports/2016.pdf#page=25'),
  ('yuzyillik-muhur', 'tvmaze-193450', 'Serkan Kuru', 'actor', 'Vedat', 'https://www.trt.net.tr/pdfs/event-reports/2016.pdf#page=25'),
  ('yuzyillik-muhur', 'publisher-yusuf-guney', 'Yusuf Güney', 'actor', 'İbrahim', 'https://www.trt.net.tr/pdfs/event-reports/2016.pdf#page=25'),
  ('yuzyillik-muhur', 'tvmaze-101027', 'Kemal Uçar', 'actor', 'Durmuş', 'https://www.trt.net.tr/pdfs/event-reports/2016.pdf#page=25'),
  ('yuzyillik-muhur', 'publisher-baris-kucukguller', 'Barış Küçükgüller', 'actor', 'Küçük Ali', 'https://www.trt.net.tr/pdfs/event-reports/2016.pdf#page=25'),
  ('yuzyillik-muhur', 'tvmaze-212841', 'Ali Akdal', 'actor', 'Aleko', 'https://www.trt.net.tr/pdfs/event-reports/2016.pdf#page=25'),
  ('yuzyillik-muhur', 'tvmaze-411038', 'Selda Alkor', 'actor', 'Dudu', 'https://www.trt.net.tr/pdfs/event-reports/2016.pdf#page=25'),
  ('yuzyillik-muhur', 'publisher-ecem-okcular', 'Ecem Okçular', 'actor', 'Hatice', 'https://www.trt.net.tr/pdfs/event-reports/2016.pdf#page=25'),
  ('yuzyillik-muhur', 'tvmaze-204990', 'Onuryay Evrentan Atasalihi', 'actor', 'Zeliha', 'https://www.trt.net.tr/pdfs/event-reports/2016.pdf#page=25'),
  ('yuzyillik-muhur', 'publisher-gokcan-gokmen-kuru', 'Gökcan Gökmen Kuru', 'actor', 'Elizabeth', 'https://www.trt.net.tr/pdfs/event-reports/2016.pdf#page=25'),
  ('yuzyillik-muhur', 'tvmaze-107046', 'Nesrin Cavadzade', 'actor', 'Ayşe', 'https://www.trt.net.tr/pdfs/event-reports/2016.pdf#page=25'),
  ('yuzyillik-muhur', 'publisher-hayal-kahraman-ozalp', 'Hayal Kahraman Özalp', 'actor', 'Perihan', 'https://www.trt.net.tr/pdfs/event-reports/2016.pdf#page=25'),
  ('yuzyillik-muhur', 'publisher-hayal-mehmet-ali-nuroglu', 'Hayal Mehmet Ali Nuroğlu', 'actor', 'Vardvan', 'https://www.trt.net.tr/pdfs/event-reports/2016.pdf#page=25'),
  ('yuzyillik-muhur', 'tvmaze-183857', 'Cemal Toktaş', 'actor', 'Artaki', 'https://www.trt.net.tr/pdfs/event-reports/2016.pdf#page=25'),
  ('yuzyillik-muhur', 'publisher-ruchan-caliskur', 'Rüçhan Çalışkur', 'actor', 'Eleni', 'https://www.trt.net.tr/pdfs/event-reports/2016.pdf#page=25'),
  ('yuzyillik-muhur', 'tvmaze-134337', 'Mehmet Esen', 'actor', 'Moris', 'https://www.trt.net.tr/pdfs/event-reports/2016.pdf#page=25'),
  ('yuzyillik-muhur', 'tvmaze-138229', 'Mehmetcan Mincinozlu', 'actor', 'Davíd', 'https://www.trt.net.tr/pdfs/event-reports/2016.pdf#page=25'),
  ('yuzyillik-muhur', 'publisher-mehmet-bahadir-er', 'Mehmet Bahadır Er', 'director', NULL, 'https://www.trt.net.tr/pdfs/event-reports/2016.pdf#page=25'),
  ('yuzyillik-muhur', 'publisher-taylan-isiklar', 'Taylan Işıklar', 'writer', NULL, 'https://www.trt.net.tr/pdfs/event-reports/2016.pdf#page=25'),
  ('yuzyillik-muhur', 'publisher-volkan-girgin', 'Volkan Girgin', 'writer', NULL, 'https://www.trt.net.tr/pdfs/event-reports/2016.pdf#page=25'),
  ('yuzyillik-muhur', 'publisher-ramazan-sengul', 'Ramazan Şengül', 'writer', NULL, 'https://www.trt.net.tr/pdfs/event-reports/2016.pdf#page=25'),
  ('yuzyillik-muhur', 'publisher-yasin-kaya', 'Yasin Kaya', 'writer', NULL, 'https://www.trt.net.tr/pdfs/event-reports/2016.pdf#page=25')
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
