\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[]
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('incir-agaci', 'İncir Ağacı', 2019, 'Drama', 'drama',
   'https://www.trt1.com.tr/haber/diziler/incir-agaci-trt1de-26426923',
   'https://www.tabii.com/tr/detail/188736/incir-agaci', ARRAY[140]),
  ('yesil-deniz', 'Yeşil Deniz', 2014, 'Komedi', 'comedy',
   'https://www.trt1.com.tr/diziler/yesil-deniz',
   'https://www.tabii.com/tr/detail/2890/yesil-deniz', ARRAY[33, 42]),
  ('kartallar-yuksek-ucar', 'Kartallar Yüksek Uçar', 1984, 'Drama', 'drama',
   'https://www.youtube.com/watch?v=LeAYFoXk1vY',
   'https://www.tabii.com/tr/detail/4387/kartallar-yuksek-ucar', ARRAY[12]),
  ('kucuk-aga-1984', 'Küçük Ağa', 1984, 'Tarih', 'history',
   'https://www.youtube.com/watch?v=o8M3YO4rpno',
   'https://www.tabii.com/tr/detail/4572/kucuk-aga', ARRAY[8]);

DO $$
BEGIN
  IF EXISTS (
    SELECT 1
    FROM reviewed_series p JOIN shows s ON s.slug = p.slug OR (s.title = p.title AND s.year = p.year)
    WHERE s.slug <> p.slug OR s.year <> p.year OR s.metadata->>'sourceUrl' IS DISTINCT FROM p.source
  ) THEN
    RAISE EXCEPTION 'Existing series conflicts with the reviewed TRT identity';
  END IF;
END;
$$;

INSERT INTO shows (slug, title, year, genre, rating, poster, color, featured_season, featured_episode, metadata)
SELECT slug, title, year, genre, '—', 'https://s8-media.erdapi.com/catalog/placeholders/show.webp',
       '#292d3d', 1, 1, jsonb_build_object('country', 'tr', 'language', 'tr', 'status', 'ended',
         'genre', genre_id, 'sourceUrl', source, 'episodeSourceUrl', episode_source)
FROM reviewed_series ON CONFLICT (slug) DO NOTHING;

INSERT INTO seasons (show_slug, number)
SELECT slug, season FROM reviewed_series CROSS JOIN LATERAL generate_subscripts(season_sizes, 1) AS season
ON CONFLICT DO NOTHING;

INSERT INTO episodes (show_slug, season, number, title)
SELECT slug, season, number,
       number + coalesce((SELECT sum(size) FROM unnest(season_sizes[1:season-1]) AS size), 0) || '. Bölüm'
FROM reviewed_series CROSS JOIN LATERAL generate_subscripts(season_sizes, 1) AS season
CROSS JOIN LATERAL generate_series(1, season_sizes[season]) AS number
ON CONFLICT DO NOTHING;

WITH reviewed(slug, id, name, kind, character) AS (
  VALUES ('incir-agaci', 'publisher-ozlem-guveli', 'Özlem Güveli', 'actor', 'Neriman'),
         ('incir-agaci', 'publisher-arif-nazim', 'Arif Nazım', 'actor', 'Cemal'),
         ('incir-agaci', 'tvmaze-381492', 'Burakhan Yılmaz', 'actor', 'Orhan'),
         ('incir-agaci', 'publisher-buket-kurtez', 'Buket Kurtez', 'actor', 'Suzan'),
         ('incir-agaci', 'publisher-damla-tombak', 'Damla Tombak', 'actor', 'Belgin'),
         ('incir-agaci', 'publisher-faruk-pakis', 'Faruk Pakiş', 'actor', 'Yavuz'),
         ('incir-agaci', 'publisher-ece-balic', 'Ece Baliç', 'actor', 'Perihan'),
         ('incir-agaci', 'tvmaze-411192', 'Sidal Damar', 'actor', 'Kerime'),
         ('incir-agaci', 'publisher-fatih-hurkan', 'Fatih Hürkan', 'actor', 'İpsiz Vefa'),
         ('incir-agaci', 'publisher-mina-derman', 'Mina Derman', 'actor', 'İnci'),
         ('incir-agaci', 'publisher-nuh-sen', 'Nuh Şen', 'director', NULL),
         ('incir-agaci', 'publisher-hamit-coskun', 'Hamit Coşkun', 'director', NULL),
         ('incir-agaci', 'publisher-ayla-haciogullari', 'Ayla Hacıoğulları', 'writer', NULL),
         ('yesil-deniz', 'tvmaze-142224', 'Burak Serdar Şanal', 'actor', NULL),
         ('yesil-deniz', 'tvmaze-136296', 'Öykü Çelik', 'actor', NULL),
         ('yesil-deniz', 'tvmaze-386440', 'Melis Babadağ', 'actor', NULL),
         ('yesil-deniz', 'tvmaze-137991', 'Mert Turak', 'actor', NULL),
         ('yesil-deniz', 'tvmaze-309615', 'Burak Alkaş', 'actor', NULL),
         ('yesil-deniz', 'tvmaze-190297', 'Ali Barkın', 'actor', NULL),
         ('yesil-deniz', 'tvmaze-190561', 'Cemre Baysel', 'actor', 'Gonca'),
         ('yesil-deniz', 'publisher-yahya-samanci', 'Yahya Samancı', 'director', NULL),
         ('yesil-deniz', 'publisher-ali-kara', 'Ali Kara', 'writer', NULL),
         ('kartallar-yuksek-ucar', 'tvmaze-214675', 'Sadri Alışık', 'actor', 'Banazlı İsmail'),
         ('kartallar-yuksek-ucar', 'tvmaze-411038', 'Selda Alkor', 'actor', NULL),
         ('kartallar-yuksek-ucar', 'tvmaze-137501', 'Can Gürzap', 'actor', NULL),
         ('kartallar-yuksek-ucar', 'publisher-serap-aksoy', 'Serap Aksoy', 'actor', 'Mebrure'),
         ('kartallar-yuksek-ucar', 'publisher-bulent-bilgic', 'Bülent Bilgiç', 'actor', NULL),
         ('kartallar-yuksek-ucar', 'tvmaze-152902', 'Necmettin Çobanoğlu', 'actor', NULL),
         ('kartallar-yuksek-ucar', 'publisher-huseyin-karakas', 'Hüseyin Karakaş', 'director', NULL),
         ('kartallar-yuksek-ucar', 'publisher-attila-ilhan', 'Attila İlhan', 'writer', NULL),
         ('kucuk-aga-1984', 'tvmaze-133856', 'Çetin Tekindor', 'actor', NULL),
         ('kucuk-aga-1984', 'tvmaze-122588', 'Fikret Hakan', 'actor', 'Çolak Salih'),
         ('kucuk-aga-1984', 'publisher-ahmet-mekin', 'Ahmet Mekin', 'actor', 'Reis Bey'),
         ('kucuk-aga-1984', 'tvmaze-130946', 'Aydan Şener', 'actor', NULL),
         ('kucuk-aga-1984', 'publisher-esref-kolcak', 'Eşref Kolçak', 'actor', NULL),
         ('kucuk-aga-1984', 'publisher-kadir-savun', 'Kadir Savun', 'actor', NULL),
         ('kucuk-aga-1984', 'publisher-erol-tas', 'Erol Taş', 'actor', NULL),
         ('kucuk-aga-1984', 'publisher-yucel-cakmakli', 'Yücel Çakmaklı', 'director', NULL),
         ('kucuk-aga-1984', 'publisher-tarik-bugra', 'Tarık Buğra', 'writer', NULL)
), by_series AS (
  SELECT slug, jsonb_agg(jsonb_strip_nulls(jsonb_build_object(
    'id', reviewed.id, 'name', name, 'kind', kind, 'character', character,
    'source', CASE WHEN slug='yesil-deniz' AND character IS NULL
                   THEN 'https://www.trt1.com.tr/diziler/yesil-deniz/bolum/7' ELSE series.source END
  ))) AS credits
  FROM reviewed JOIN reviewed_series series USING (slug)
  GROUP BY slug
)
INSERT INTO app_reference (name, value)
SELECT 'credits', jsonb_object_agg(slug, credits) FROM by_series
ON CONFLICT (name) DO UPDATE SET value = EXCLUDED.value || app_reference.value;

COMMIT;
