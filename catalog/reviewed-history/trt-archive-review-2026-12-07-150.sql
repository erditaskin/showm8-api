-- Two early TRT novel adaptations, with original episode counts.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('sipsevdi', 'Şıpsevdi', 1977, 'Komedi', 'comedy', 'https://www.youtube.com/watch?v=fpNiCG6wATA', 'https://www.gastearsivi.com/gazete/tvde7gun/1977-05-30/4', ARRAY[4], 'TRT 1'),
  ('denizin-kani', 'Denizin Kanı', 1978, 'Drama', 'drama', 'https://sineevren.com/film/7317-denizin-kani', 'https://www.magazinturkiye.com/dizi/denizin-kani-2766', ARRAY[5], 'TRT 1');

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
  ('sipsevdi', 'tvmaze-411013', 'Mehmet Ali Erbil', 'actor', 'Meftun', 'https://www.youtube.com/watch?v=fpNiCG6wATA'),
  ('sipsevdi', 'tvmaze-214675', 'Sadri Alışık', 'actor', NULL, 'https://www.youtube.com/watch?v=fpNiCG6wATA'),
  ('sipsevdi', 'publisher-sezer-guvenirgil', 'Sezer Güvenirgil', 'actor', NULL, 'https://www.youtube.com/watch?v=fpNiCG6wATA'),
  ('sipsevdi', 'publisher-korhan-abay', 'Korhan Abay', 'actor', NULL, 'https://www.youtube.com/watch?v=fpNiCG6wATA'),
  ('sipsevdi', 'publisher-handan-adali', 'Handan Adalı', 'actor', NULL, 'https://www.youtube.com/watch?v=fpNiCG6wATA'),
  ('sipsevdi', 'tvmaze-501899', 'Nevra Serezli', 'actor', NULL, 'https://www.youtube.com/watch?v=fpNiCG6wATA'),
  ('sipsevdi', 'publisher-feridun-colgecen', 'Feridun Çölgeçen', 'actor', NULL, 'https://www.youtube.com/watch?v=fpNiCG6wATA'),
  ('sipsevdi', 'publisher-ilhan-daner', 'İlhan Daner', 'actor', NULL, 'https://www.youtube.com/watch?v=fpNiCG6wATA'),
  ('sipsevdi', 'publisher-aliye-rona', 'Aliye Rona', 'actor', NULL, 'https://www.youtube.com/watch?v=fpNiCG6wATA'),
  ('sipsevdi', 'publisher-yasemin-esmergul', 'Yasemin Esmergül', 'actor', NULL, 'https://www.youtube.com/watch?v=fpNiCG6wATA'),
  ('sipsevdi', 'publisher-macit-flordun', 'Macit Flordun', 'actor', NULL, 'https://www.youtube.com/watch?v=fpNiCG6wATA'),
  ('sipsevdi', 'publisher-kayhan-yildizoglu', 'Kayhan Yıldızoğlu', 'actor', NULL, 'https://www.youtube.com/watch?v=fpNiCG6wATA'),
  ('sipsevdi', 'publisher-suna-yildizoglu', 'Suna Yıldızoğlu', 'actor', NULL, 'https://www.youtube.com/watch?v=fpNiCG6wATA'),
  ('sipsevdi', 'publisher-ulku-erakalin', 'Ülkü Erakalın', 'director', NULL, 'https://www.youtube.com/watch?v=fpNiCG6wATA'),
  ('sipsevdi', 'publisher-ulku-erakalin', 'Ülkü Erakalın', 'writer', NULL, 'https://wiwizi.com/tv/50196-sipsevdi'),
  ('denizin-kani', 'publisher-bulut-aras', 'Bulut Aras', 'actor', 'Kara Mustafa', 'https://sineevren.com/film/7317-denizin-kani'),
  ('denizin-kani', 'publisher-ahmet-mekin', 'Ahmet Mekin', 'actor', 'Şaban Reis', 'https://sineevren.com/film/7317-denizin-kani'),
  ('denizin-kani', 'publisher-esref-kolcak', 'Eşref Kolçak', 'actor', 'Aşır Reis', 'https://sineevren.com/film/7317-denizin-kani'),
  ('denizin-kani', 'publisher-muhterem-nur', 'Muhterem Nur', 'actor', 'Halime', 'https://sineevren.com/film/7317-denizin-kani'),
  ('denizin-kani', 'publisher-oya-aydogan', 'Oya Aydoğan', 'actor', 'Iraz', 'https://sineevren.com/film/7317-denizin-kani'),
  ('denizin-kani', 'publisher-yildiz-rifat', 'Yıldız Rıfat', 'actor', NULL, 'https://sineevren.com/film/7317-denizin-kani'),
  ('denizin-kani', 'publisher-lutfu-seyfullah', 'Lütfü Seyfullah', 'actor', 'Hacı Gömü', 'https://sineevren.com/film/7317-denizin-kani'),
  ('denizin-kani', 'publisher-kadir-savun', 'Kadir Savun', 'actor', NULL, 'https://sineevren.com/film/7317-denizin-kani'),
  ('denizin-kani', 'publisher-sumer-tilmac', 'Sümer Tilmaç', 'actor', NULL, 'https://sineevren.com/film/7317-denizin-kani'),
  ('denizin-kani', 'publisher-hasan-ceylan', 'Hasan Ceylan', 'actor', 'Çakır', 'https://sineevren.com/film/7317-denizin-kani'),
  ('denizin-kani', 'tvmaze-127887', 'Kenan Bal', 'actor', NULL, 'https://sineevren.com/film/7317-denizin-kani'),
  ('denizin-kani', 'publisher-sedat-demir', 'Sedat Demir', 'actor', 'İsmail', 'https://sineevren.com/film/7317-denizin-kani'),
  ('denizin-kani', 'publisher-turgut-savas', 'Turgut Savaş', 'actor', 'Uzun Ömer', 'https://sineevren.com/film/7317-denizin-kani'),
  ('denizin-kani', 'publisher-ahmet-turgutlu', 'Ahmet Turgutlu', 'actor', NULL, 'https://sineevren.com/film/7317-denizin-kani'),
  ('denizin-kani', 'publisher-tomris-cetinel', 'Tomris Çetinel', 'actor', NULL, 'https://sineevren.com/film/7317-denizin-kani'),
  ('denizin-kani', 'publisher-hasan-yildiz', 'Hasan Yıldız', 'actor', 'Şaşı Nuri', 'https://sineevren.com/film/7317-denizin-kani'),
  ('denizin-kani', 'publisher-metin-demir', 'Metin Demir', 'actor', NULL, 'https://sineevren.com/film/7317-denizin-kani'),
  ('denizin-kani', 'publisher-nezih-tuncay', 'Nezih Tuncay', 'actor', NULL, 'https://sineevren.com/film/7317-denizin-kani'),
  ('denizin-kani', 'publisher-ulker-ergoksel', 'Ülker Ergöksel', 'actor', NULL, 'https://sineevren.com/film/7317-denizin-kani'),
  ('denizin-kani', 'publisher-nedret-cetinel', 'Nedret Çetinel', 'actor', NULL, 'https://sineevren.com/film/7317-denizin-kani'),
  ('denizin-kani', 'publisher-ata-tilmac', 'Ata Tilmaç', 'actor', NULL, 'https://sineevren.com/film/7317-denizin-kani'),
  ('denizin-kani', 'publisher-huseyin-kasif', 'Hüseyin Kaşif', 'actor', NULL, 'https://sineevren.com/film/7317-denizin-kani'),
  ('denizin-kani', 'publisher-yucel-cakmakli', 'Yücel Çakmaklı', 'director', NULL, 'https://sineevren.com/film/7317-denizin-kani'),
  ('denizin-kani', 'publisher-ahmet-bayazid', 'Ahmet Bayazıd', 'writer', NULL, 'https://sineevren.com/film/7317-denizin-kani')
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
