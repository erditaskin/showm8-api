-- TRT and Show TV archive review. Sonradan Görmeler includes episodes 1–41 attested by the screenwriters association. Payment records do not establish airtime or season splits.
-- https://www5.tbmm.gov.tr/tutanaklar/TUTANAK/TBMM/d19/c094/tbmm19094001.pdf#page=82
-- https://sineevren.com/film/8075-sonradan-goermeler
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('sonradan-gormeler', 'Sonradan Görmeler', 1994, 'Komedi', 'comedy', 'https://www.senaristbir.org.tr/movie/sonradan-gormeler-468', 'https://egazete.cumhuriyet.com.tr/katalog/192/1994/4/10/23', ARRAY[41], 'TRT 1'),
  ('hemserim', 'Hemşerim', 1997, 'Drama', 'drama', 'https://www.youtube.com/watch?v=afjHn39-HY4', 'https://www.change.org/p/show-tv-90-l%C4%B1-y%C4%B1llardaki-dizilerini-youtube-a-y%C3%BCklesin-showtv', ARRAY[26], 'Show TV');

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
  ('sonradan-gormeler', 'publisher-tekin-akmansoy', 'Tekin Akmansoy', 'actor', 'Nuh Partal', 'https://www.senaristbir.org.tr/movie/sonradan-gormeler-468'),
  ('sonradan-gormeler', 'tvmaze-501899', 'Nevra Serezli', 'actor', 'Şükran Partal', 'https://www.senaristbir.org.tr/movie/sonradan-gormeler-468'),
  ('sonradan-gormeler', 'tvmaze-351408', 'Toprak Sergen', 'actor', 'Taner Partal', 'https://www.senaristbir.org.tr/movie/sonradan-gormeler-468'),
  ('sonradan-gormeler', 'publisher-sehnaz-bolen', 'Şehnaz Bölen', 'actor', 'Kiraz Toprak', 'https://www.senaristbir.org.tr/movie/sonradan-gormeler-468'),
  ('sonradan-gormeler', 'publisher-yunus-guner', 'Yunus Güner', 'actor', NULL, 'https://www.senaristbir.org.tr/movie/sonradan-gormeler-468'),
  ('sonradan-gormeler', 'publisher-billur-kalkavan', 'Billur Kalkavan', 'actor', 'Tuğba', 'https://www.senaristbir.org.tr/movie/sonradan-gormeler-468'),
  ('sonradan-gormeler', 'publisher-erol-kardeseci', 'Erol Kardeşeci', 'actor', 'Adem Kuş', 'https://www.senaristbir.org.tr/movie/sonradan-gormeler-468'),
  ('sonradan-gormeler', 'tvmaze-190301', 'Cengiz Küçükayvaz', 'actor', NULL, 'https://www.senaristbir.org.tr/movie/sonradan-gormeler-468'),
  ('sonradan-gormeler', 'publisher-sebnem-ozinal', 'Şebnem Özinal', 'actor', 'Şebnem Kuş', 'https://www.senaristbir.org.tr/movie/sonradan-gormeler-468'),
  ('sonradan-gormeler', 'publisher-bahadir-tokmak', 'Bahadır Tokmak', 'actor', 'Nurettin', 'https://www.senaristbir.org.tr/movie/sonradan-gormeler-468'),
  ('sonradan-gormeler', 'publisher-zuhal-yunga', 'Zuhal Yunga', 'actor', 'Aybike Kuş', 'https://www.senaristbir.org.tr/movie/sonradan-gormeler-468'),
  ('sonradan-gormeler', 'publisher-levent-eryuzlu', 'Levent Eryüzlü', 'actor', NULL, 'https://www.senaristbir.org.tr/movie/sonradan-gormeler-468'),
  ('sonradan-gormeler', 'publisher-belgin-guven', 'Belgin Güven', 'actor', NULL, 'https://www.senaristbir.org.tr/movie/sonradan-gormeler-468'),
  ('sonradan-gormeler', 'publisher-ramazan-karakas', 'Ramazan Karakaş', 'actor', NULL, 'https://www.senaristbir.org.tr/movie/sonradan-gormeler-468'),
  ('sonradan-gormeler', 'tvmaze-197522', 'Aslı Aybars', 'actor', 'Tayyibe', 'https://www.senaristbir.org.tr/movie/sonradan-gormeler-468'),
  ('sonradan-gormeler', 'publisher-ali-yayli', 'Ali Yaylı', 'actor', NULL, 'https://www.senaristbir.org.tr/movie/sonradan-gormeler-468'),
  ('sonradan-gormeler', 'publisher-toron-karacaoglu', 'Toron Karacaoğlu', 'actor', NULL, 'https://www.senaristbir.org.tr/movie/sonradan-gormeler-468'),
  ('sonradan-gormeler', 'publisher-erdal-ugurlu', 'Erdal Uğurlu', 'actor', 'Ali Kuş', 'https://www.senaristbir.org.tr/movie/sonradan-gormeler-468'),
  ('sonradan-gormeler', 'publisher-berke-hurcan', 'Berke Hürcan', 'actor', 'Cecey', 'https://www.senaristbir.org.tr/movie/sonradan-gormeler-468'),
  ('sonradan-gormeler', 'publisher-engin-koc', 'Engin Koç', 'actor', NULL, 'https://www.senaristbir.org.tr/movie/sonradan-gormeler-468'),
  ('sonradan-gormeler', 'publisher-yesim-isenlik', 'Yeşim İsenlik', 'actor', 'Merve', 'https://www.senaristbir.org.tr/movie/sonradan-gormeler-468'),
  ('sonradan-gormeler', 'publisher-nursel-sonmez', 'Nursel Sönmez', 'actor', 'Gül', 'https://www.senaristbir.org.tr/movie/sonradan-gormeler-468'),
  ('sonradan-gormeler', 'publisher-hakan-hekimoglu', 'Hakan Hekimoğlu', 'actor', 'Ercü', 'https://www.senaristbir.org.tr/movie/sonradan-gormeler-468'),
  ('sonradan-gormeler', 'publisher-leyla-ermaya', 'Leyla Ermaya', 'actor', NULL, 'https://www.senaristbir.org.tr/movie/sonradan-gormeler-468'),
  ('sonradan-gormeler', 'tvmaze-138789', 'Ece Uslu', 'actor', NULL, 'https://www.senaristbir.org.tr/movie/sonradan-gormeler-468'),
  ('sonradan-gormeler', 'publisher-arzu-akmansoy', 'Arzu Akmansoy', 'director', NULL, 'https://www.senaristbir.org.tr/movie/sonradan-gormeler-468'),
  ('sonradan-gormeler', 'publisher-ilker-baris', 'İlker Barış', 'writer', NULL, 'https://www.senaristbir.org.tr/movie/sonradan-gormeler-468'),
  ('hemserim', 'tvmaze-137620', 'Mahsun Kırmızıgül', 'actor', NULL, 'https://www.youtube.com/watch?v=afjHn39-HY4'),
  ('hemserim', 'tvmaze-154210', 'İpek Tenolcay', 'actor', NULL, 'https://www.youtube.com/watch?v=afjHn39-HY4'),
  ('hemserim', 'publisher-bulent-bilgic', 'Bülent Bilgiç', 'actor', NULL, 'https://www.youtube.com/watch?v=afjHn39-HY4'),
  ('hemserim', 'publisher-mehmet-ulay', 'Mehmet Ulay', 'actor', NULL, 'https://www.youtube.com/watch?v=afjHn39-HY4'),
  ('hemserim', 'publisher-orsel-sonat', 'Orsel Sonat', 'actor', NULL, 'https://www.youtube.com/watch?v=afjHn39-HY4'),
  ('hemserim', 'tvmaze-127887', 'Kenan Bal', 'actor', NULL, 'https://www.youtube.com/watch?v=afjHn39-HY4'),
  ('hemserim', 'tvmaze-137280', 'Melih Çardak', 'actor', NULL, 'https://www.youtube.com/watch?v=afjHn39-HY4'),
  ('hemserim', 'tvmaze-412347', 'Ali Nuri Türkoğlu', 'actor', NULL, 'https://www.youtube.com/watch?v=afjHn39-HY4'),
  ('hemserim', 'publisher-diler-sarac', 'Diler Saraç', 'actor', NULL, 'https://www.youtube.com/watch?v=afjHn39-HY4'),
  ('hemserim', 'publisher-perim-amac', 'Perim Amaç', 'actor', NULL, 'https://www.youtube.com/watch?v=afjHn39-HY4'),
  ('hemserim', 'tvmaze-463428', 'Mihriban Er', 'actor', NULL, 'https://www.youtube.com/watch?v=afjHn39-HY4'),
  ('hemserim', 'publisher-hasan-yildiz', 'Hasan Yıldız', 'actor', NULL, 'https://www.youtube.com/watch?v=afjHn39-HY4'),
  ('hemserim', 'publisher-bilal-inci', 'Bilal İnci', 'actor', NULL, 'https://www.youtube.com/watch?v=afjHn39-HY4'),
  ('hemserim', 'publisher-atilla-ergun', 'Atilla Ergün', 'actor', NULL, 'https://www.youtube.com/watch?v=afjHn39-HY4'),
  ('hemserim', 'publisher-selahattin-firat', 'Selahattin Fırat', 'actor', NULL, 'https://www.youtube.com/watch?v=afjHn39-HY4'),
  ('hemserim', 'publisher-tugba-ozay', 'Tuğba Özay', 'actor', NULL, 'https://www.youtube.com/watch?v=afjHn39-HY4'),
  ('hemserim', 'publisher-huseyin-karakas', 'Hüseyin Karakaş', 'director', NULL, 'https://www.youtube.com/watch?v=afjHn39-HY4'),
  ('hemserim', 'publisher-zeynep-tor', 'Zeynep Tor', 'writer', NULL, 'https://www.youtube.com/watch?v=afjHn39-HY4')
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
