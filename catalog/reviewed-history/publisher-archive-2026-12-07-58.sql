-- TRT 1 archive review. Contemporary broadcast and writing credits: https://www.yenisafak.com/arsiv/2003/ekim/26/televizyon.html
-- Limon Yapım confirms Kasabanın İncisi: https://www.limonproduction.com/hakkimizda
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('ask-buraya-ugramiyor', 'Aşk Buraya Uğramıyor', 2003, 'Komedi', 'comedy', 'https://www.sinematurk.com/film/8430-ask-buraya-ugramiyor', 'https://www.trtbelgesel.com/webimage/file/Katalog.pdf#page=72', ARRAY[13], 'TRT 1'),
  ('kasabanin-incisi', 'Kasabanın İncisi', 2004, 'Drama', 'drama', 'https://seenorio.com/tr/dizi/kasabanin-incisi', 'https://debriefr.app/shows/kasabanin-incisi-2004', ARRAY[8], 'TRT 1');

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
  ('ask-buraya-ugramiyor', 'tvmaze-98599', 'Kaan Girgin', 'actor', 'Çağatay', 'https://www.sinematurk.com/film/8430-ask-buraya-ugramiyor'),
  ('ask-buraya-ugramiyor', 'publisher-mirac-eronat', 'Miraç Eronat', 'actor', 'Burcu', 'https://www.sinematurk.com/film/8430-ask-buraya-ugramiyor'),
  ('ask-buraya-ugramiyor', 'publisher-cetin-azer-aras', 'Çetin Azer Aras', 'actor', NULL, 'https://www.sinematurk.com/film/8430-ask-buraya-ugramiyor'),
  ('ask-buraya-ugramiyor', 'publisher-ozge-erdas', 'Özge Erdaş', 'actor', 'Biricik', 'https://www.sinematurk.com/film/8430-ask-buraya-ugramiyor'),
  ('ask-buraya-ugramiyor', 'publisher-sabri-arafatoglu', 'Sabri Arafatoğlu', 'actor', NULL, 'https://www.sinematurk.com/film/8430-ask-buraya-ugramiyor'),
  ('ask-buraya-ugramiyor', 'publisher-nalan-erkovan', 'Nalan Erkovan', 'actor', NULL, 'https://www.sinematurk.com/film/8430-ask-buraya-ugramiyor'),
  ('ask-buraya-ugramiyor', 'tvmaze-410493', 'Hülya Aydın', 'actor', NULL, 'https://www.sinematurk.com/film/8430-ask-buraya-ugramiyor'),
  ('ask-buraya-ugramiyor', 'publisher-sezen-unal', 'Sezen Ünal', 'actor', NULL, 'https://www.sinematurk.com/film/8430-ask-buraya-ugramiyor'),
  ('ask-buraya-ugramiyor', 'publisher-dilara-keyf-gunuc', 'Dilara Keyf Günüç', 'actor', NULL, 'https://www.sinematurk.com/film/8430-ask-buraya-ugramiyor'),
  ('ask-buraya-ugramiyor', 'wikidata-q6094037', 'Onur Saylak', 'actor', NULL, 'https://www.sinematurk.com/film/8430-ask-buraya-ugramiyor'),
  ('ask-buraya-ugramiyor', 'publisher-nurtac-erimer', 'Nurtaç Erimer', 'director', NULL, 'https://www.sinematurk.com/film/8430-ask-buraya-ugramiyor'),
  ('ask-buraya-ugramiyor', 'publisher-leyla-c-karaloglu', 'Leyla C. Karaloğlu', 'writer', NULL, 'https://www.sinematurk.com/film/8430-ask-buraya-ugramiyor'),
  ('ask-buraya-ugramiyor', 'publisher-seval-bozkurt', 'Seval Bozkurt', 'writer', NULL, 'https://www.sinematurk.com/film/8430-ask-buraya-ugramiyor'),
  ('kasabanin-incisi', 'publisher-yelda-reynaud', 'Yelda Reynaud', 'actor', 'İnci', 'https://seenorio.com/tr/dizi/kasabanin-incisi'),
  ('kasabanin-incisi', 'tvmaze-158231', 'Fikret Kuşkan', 'actor', 'Sedat', 'https://seenorio.com/tr/dizi/kasabanin-incisi'),
  ('kasabanin-incisi', 'tvmaze-138177', 'Ali Sürmeli', 'actor', 'Salih', 'https://seenorio.com/tr/dizi/kasabanin-incisi'),
  ('kasabanin-incisi', 'publisher-ozay-fecht', 'Özay Fecht', 'actor', 'Cheyenne', 'https://seenorio.com/tr/dizi/kasabanin-incisi'),
  ('kasabanin-incisi', 'publisher-ani-ipekkaya', 'Ani İpekkaya', 'actor', 'Müzeyyen', 'https://seenorio.com/tr/dizi/kasabanin-incisi'),
  ('kasabanin-incisi', 'publisher-sebnem-gursoy', 'Şebnem Gürsoy', 'actor', 'Yıldız', 'https://seenorio.com/tr/dizi/kasabanin-incisi'),
  ('kasabanin-incisi', 'tvmaze-134860', 'İlker Ayrık', 'actor', 'Gökhan', 'https://seenorio.com/tr/dizi/kasabanin-incisi'),
  ('kasabanin-incisi', 'tvmaze-136514', 'Ali İpin', 'actor', 'Nihat', 'https://seenorio.com/tr/dizi/kasabanin-incisi'),
  ('kasabanin-incisi', 'publisher-ceyhan-golcek', 'Ceyhan Gölçek', 'actor', 'Handan', 'https://seenorio.com/tr/dizi/kasabanin-incisi'),
  ('kasabanin-incisi', 'publisher-aydin-sigali', 'Aydın Sigalı', 'actor', NULL, 'https://seenorio.com/tr/dizi/kasabanin-incisi'),
  ('kasabanin-incisi', 'publisher-omur-arpaci', 'Ömür Arpacı', 'actor', NULL, 'https://seenorio.com/tr/dizi/kasabanin-incisi'),
  ('kasabanin-incisi', 'publisher-hale-caneroglu', 'Hale Caneroğlu', 'actor', NULL, 'https://seenorio.com/tr/dizi/kasabanin-incisi'),
  ('kasabanin-incisi', 'publisher-haluk-bener', 'Haluk Bener', 'director', NULL, 'https://seenorio.com/tr/dizi/kasabanin-incisi'),
  ('kasabanin-incisi', 'publisher-huseyin-kuzu', 'Hüseyin Kuzu', 'writer', NULL, 'https://seenorio.com/tr/dizi/kasabanin-incisi'),
  ('kasabanin-incisi', 'publisher-gulin-tokat', 'Gülin Tokat', 'writer', NULL, 'https://seenorio.com/tr/dizi/kasabanin-incisi')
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
