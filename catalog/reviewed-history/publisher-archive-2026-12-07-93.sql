-- Episode totals use programming data supplied by TRT 1 to the cited study.
-- Contemporary Küstüm Çiçeği listing: https://egazete.cumhuriyet.com.tr/katalog/192/2010/11/27/19
-- TRT 1 first episode of Tanıklar: https://www.youtube.com/watch?v=z1VDC_R4Kzk
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('kustum-cicegi', 'Küstüm Çiçeği', 2010, 'Komedi', 'comedy', 'https://www.turkcewiki.tr-tr.nina.az/K%C3%BCst%C3%BCm_%C3%87i%C3%A7e%C4%9Fi.html', 'https://katalog.marmara.edu.tr/veriler/yordambt/cokluortam/3C/10347814SAM%C4%B0%20OKUMU%C5%9E.pdf#page=261', ARRAY[13], 'TRT 1'),
  ('taniklar', 'Tanıklar', 2014, 'Drama', 'drama', 'https://www.sinematurk.com/film/52043-taniklar', 'https://www.academia.edu/43943918/TRT_Genel_M%C3%BCd%C3%BCrleri_D%C3%B6nemlerinde_Modernle%C5%9Fme_ve_Hegemonya_Ba%C4%9Flam%C4%B1nda_Tarih_Dizilerinin_D%C3%B6n%C3%BC%C5%9F%C3%BCm%C3%BC_The_Transformation_of_Historical_TV_Series_in_the_Context_of_Modernization_and_Hegemony_Under_the_Governance_of_TRT_General_Managers_', ARRAY[5], 'TRT 1');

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
  ('kustum-cicegi', 'tvmaze-181212', 'Salih Kalyon', 'actor', NULL, 'https://www.turkcewiki.tr-tr.nina.az/K%C3%BCst%C3%BCm_%C3%87i%C3%A7e%C4%9Fi.html'),
  ('kustum-cicegi', 'tvmaze-444619', 'Füsun Demirel', 'actor', NULL, 'https://www.turkcewiki.tr-tr.nina.az/K%C3%BCst%C3%BCm_%C3%87i%C3%A7e%C4%9Fi.html'),
  ('kustum-cicegi', 'tvmaze-136303', 'Ali Erkazan', 'actor', NULL, 'https://www.turkcewiki.tr-tr.nina.az/K%C3%BCst%C3%BCm_%C3%87i%C3%A7e%C4%9Fi.html'),
  ('kustum-cicegi', 'tvmaze-206068', 'Erdal Tosun', 'actor', NULL, 'https://www.turkcewiki.tr-tr.nina.az/K%C3%BCst%C3%BCm_%C3%87i%C3%A7e%C4%9Fi.html'),
  ('kustum-cicegi', 'tvmaze-139010', 'Sezin Akbaşoğulları', 'actor', NULL, 'https://www.turkcewiki.tr-tr.nina.az/K%C3%BCst%C3%BCm_%C3%87i%C3%A7e%C4%9Fi.html'),
  ('kustum-cicegi', 'publisher-kemal-uzun', 'Kemal Uzun', 'director', NULL, 'https://www.turkcewiki.tr-tr.nina.az/K%C3%BCst%C3%BCm_%C3%87i%C3%A7e%C4%9Fi.html'),
  ('kustum-cicegi', 'publisher-guliz-kucur', 'Güliz Kucur', 'writer', NULL, 'https://www.turkcewiki.tr-tr.nina.az/K%C3%BCst%C3%BCm_%C3%87i%C3%A7e%C4%9Fi.html'),
  ('kustum-cicegi', 'publisher-yunus-emre-gumus', 'Yunus Emre Gümüş', 'writer', NULL, 'https://www.turkcewiki.tr-tr.nina.az/K%C3%BCst%C3%BCm_%C3%87i%C3%A7e%C4%9Fi.html'),
  ('taniklar', 'publisher-burcin-isik', 'Burçin Işık', 'actor', 'Fatma Şahin', 'https://www.sinematurk.com/film/52043-taniklar'),
  ('taniklar', 'tvmaze-158231', 'Fikret Kuşkan', 'actor', 'Adnan Kahveci', 'https://www.sinematurk.com/film/52043-taniklar'),
  ('taniklar', 'publisher-sezai-aydin', 'Sezai Aydın', 'actor', 'Turgut Özal', 'https://www.sinematurk.com/film/52043-taniklar'),
  ('taniklar', 'tvmaze-134833', 'Ayşe Kökçü', 'actor', 'Semra Özal', 'https://www.sinematurk.com/film/52043-taniklar'),
  ('taniklar', 'publisher-ozden-ozgurdal', 'Özden Özgürdal', 'actor', 'Papyon', 'https://www.sinematurk.com/film/52043-taniklar'),
  ('taniklar', 'publisher-cetin-oncu', 'Çetin Öncü', 'actor', NULL, 'https://www.sinematurk.com/film/52043-taniklar'),
  ('taniklar', 'publisher-ahmet-akin-canalioglu', 'Ahmet Akın Canalioğlu', 'actor', 'Melih', 'https://www.sinematurk.com/film/52043-taniklar'),
  ('taniklar', 'tvmaze-199148', 'Sinan Tuzcu', 'actor', 'Can Bozan', 'https://www.sinematurk.com/film/52043-taniklar'),
  ('taniklar', 'publisher-yasemin-turkmenli', 'Yasemin Türkmenli', 'director', NULL, 'https://www.sinematurk.com/film/52043-taniklar'),
  ('taniklar', 'publisher-zeliha-orman', 'Zeliha Orman', 'director', NULL, 'https://www.sinematurk.com/film/52043-taniklar'),
  ('taniklar', 'publisher-ozgur-ozbalik', 'Özgür Özbalık', 'director', NULL, 'https://www.sinematurk.com/film/52043-taniklar'),
  ('taniklar', 'publisher-inci-balabanoglu-ahiska', 'İnci Balabanoğlu Ahıska', 'director', NULL, 'https://www.sinematurk.com/film/52043-taniklar'),
  ('taniklar', 'publisher-elif-tuna-kiygi', 'Elif Tuna Kıygı', 'writer', NULL, 'https://www.sinematurk.com/film/52043-taniklar'),
  ('taniklar', 'publisher-asli-gonulay', 'Aslı Gönülay', 'writer', NULL, 'https://www.sinematurk.com/film/52043-taniklar'),
  ('taniklar', 'publisher-mustafa-burak-dogu', 'Mustafa Burak Doğu', 'writer', NULL, 'https://www.sinematurk.com/film/52043-taniklar')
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
