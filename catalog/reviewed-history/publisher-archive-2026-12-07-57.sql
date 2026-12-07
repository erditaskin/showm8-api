-- TRT archive review. Ablam Böyle İstedi includes only the five individually documented broadcasts. TRT documents production of 39 episodes and credits director Nurtaç Erimer (https://www.trtbelgesel.com/webimage/file/Katalog.pdf#page=176).
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('ablam-boyle-istedi', 'Ablam Böyle İstedi', 2003, 'Komedi', 'comedy', 'https://www.sinematurk.com/film/8526-ablam-boeyle-istedi', 'https://www.nrmagazine.com/cinema/titles/359596/ablam-boeyle-istedi', ARRAY[5], 'TRT 1'),
  ('cinaralti-2004', 'Çınaraltı', 2004, 'Drama', 'drama', 'https://www.yenisafak.com/arsiv/2003/aralik/08/televizyon.html', 'https://feelm.org/series/cinaralti-2004', ARRAY[13], 'TRT 1');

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
  ('ablam-boyle-istedi', 'tvmaze-134632', 'Zeynep Eronat', 'actor', 'Nermin', 'https://www.sinematurk.com/film/8526-ablam-boeyle-istedi'),
  ('ablam-boyle-istedi', 'tvmaze-142574', 'Emre Karayel', 'actor', 'Murat', 'https://www.sinematurk.com/film/8526-ablam-boeyle-istedi'),
  ('ablam-boyle-istedi', 'tvmaze-152102', 'Lale Başar', 'actor', 'Ayfer', 'https://www.sinematurk.com/film/8526-ablam-boeyle-istedi'),
  ('ablam-boyle-istedi', 'tvmaze-190934', 'Hakan Salınmış', 'actor', 'Hulki', 'https://www.sinematurk.com/film/8526-ablam-boeyle-istedi'),
  ('ablam-boyle-istedi', 'publisher-mirac-eronat', 'Miraç Eronat', 'actor', 'Alev', 'https://www.sinematurk.com/film/8526-ablam-boeyle-istedi'),
  ('ablam-boyle-istedi', 'publisher-alican-yoganci', 'Alican Yogancı', 'actor', 'Engin', 'https://www.sinematurk.com/film/8526-ablam-boeyle-istedi'),
  ('ablam-boyle-istedi', 'publisher-ihsan-sanivar', 'İhsan Sanıvar', 'actor', NULL, 'https://www.sinematurk.com/film/8526-ablam-boeyle-istedi'),
  ('ablam-boyle-istedi', 'publisher-cetin-azer-aras', 'Çetin Azer Aras', 'actor', NULL, 'https://www.sinematurk.com/film/8526-ablam-boeyle-istedi'),
  ('ablam-boyle-istedi', 'tvmaze-137257', 'Hüseyin Avni Danyal', 'actor', 'Azmi İnce', 'https://www.sinematurk.com/film/8526-ablam-boeyle-istedi'),
  ('ablam-boyle-istedi', 'publisher-koray-ergun', 'Koray Ergun', 'actor', 'Rıza', 'https://www.sinematurk.com/film/8526-ablam-boeyle-istedi'),
  ('ablam-boyle-istedi', 'publisher-serhat-tatar', 'Serhat Tatar', 'actor', NULL, 'https://www.sinematurk.com/film/8526-ablam-boeyle-istedi'),
  ('ablam-boyle-istedi', 'publisher-nurtac-erimer', 'Nurtaç Erimer', 'director', NULL, 'https://www.sinematurk.com/film/8526-ablam-boeyle-istedi'),
  ('ablam-boyle-istedi', 'publisher-hayrettin-demirbas', 'Hayrettin Demirbaş', 'writer', NULL, 'https://www.sinematurk.com/film/8526-ablam-boeyle-istedi'),
  ('cinaralti-2004', 'publisher-arda-kural', 'Arda Kural', 'actor', 'Kenan', 'https://www.yenisafak.com/arsiv/2003/aralik/08/televizyon.html'),
  ('cinaralti-2004', 'tvmaze-158207', 'Sarp Levendoğlu', 'actor', 'İbrahim', 'https://www.yenisafak.com/arsiv/2003/aralik/08/televizyon.html'),
  ('cinaralti-2004', 'tvmaze-134660', 'Ali Atay', 'actor', 'Serhan', 'https://www.yenisafak.com/arsiv/2003/aralik/08/televizyon.html'),
  ('cinaralti-2004', 'tvmaze-204982', 'Demet Evgar', 'actor', 'Nilüfer', 'https://www.yenisafak.com/arsiv/2003/aralik/08/televizyon.html'),
  ('cinaralti-2004', 'tvmaze-138225', 'Aslı Tandoğan', 'actor', 'Gizem', 'https://www.yenisafak.com/arsiv/2003/aralik/08/televizyon.html'),
  ('cinaralti-2004', 'publisher-akasya-asilturkmen', 'Akasya Asıltürkmen', 'actor', 'Esin', 'https://www.yenisafak.com/arsiv/2003/aralik/08/televizyon.html'),
  ('cinaralti-2004', 'tvmaze-138248', 'Simge Selçuk', 'actor', 'Feyza', 'https://www.yenisafak.com/arsiv/2003/aralik/08/televizyon.html'),
  ('cinaralti-2004', 'tvmaze-193600', 'Hakan Bilgin', 'actor', 'Nuri', 'https://www.yenisafak.com/arsiv/2003/aralik/08/televizyon.html'),
  ('cinaralti-2004', 'publisher-metin-belgin', 'Metin Belgin', 'actor', 'Nihat', 'https://www.yenisafak.com/arsiv/2003/aralik/08/televizyon.html'),
  ('cinaralti-2004', 'publisher-ugurkan-erez', 'Uğurkan Erez', 'actor', NULL, 'https://www.yenisafak.com/arsiv/2003/aralik/08/televizyon.html'),
  ('cinaralti-2004', 'publisher-andac-haznedaroglu', 'Andaç Haznedaroğlu', 'director', NULL, 'https://www.yenisafak.com/arsiv/2003/aralik/08/televizyon.html'),
  ('cinaralti-2004', 'publisher-ilkay-akdagli', 'İlkay Akdağlı', 'writer', NULL, 'https://www.yenisafak.com/arsiv/2003/aralik/08/televizyon.html'),
  ('cinaralti-2004', 'publisher-elif-aktug', 'Elif Aktuğ', 'writer', NULL, 'https://www.yenisafak.com/arsiv/2003/aralik/08/televizyon.html'),
  ('cinaralti-2004', 'tvmaze-178467', 'Ali Çoban', 'writer', NULL, 'https://www.yenisafak.com/arsiv/2003/aralik/08/televizyon.html'),
  ('cinaralti-2004', 'publisher-andac-haznedaroglu', 'Andaç Haznedaroğlu', 'writer', NULL, 'https://www.yenisafak.com/arsiv/2003/aralik/08/televizyon.html')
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
