-- TRT Nostalji provides Elde Var Hayat episode 72 and its cast and director credits: https://www.youtube.com/watch?v=ZwKyy8vxfGM
-- Kayıp Aranıyor count comes from TRT programming data cited in the study.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('elde-var-hayat', 'Elde Var Hayat', 2010, 'Drama', 'drama', 'https://www.sinematurk.com/film/36818-elde-var-hayat-1-sezon', 'https://www.tabii.com/tr/detail/8450/elde-var-hayat', ARRAY[41,31], 'TRT 1'),
  ('kayip-araniyor', 'Kayıp Aranıyor', 2011, 'Suç', 'crime', 'https://www.sinefil.com/index.php/title/z8pg7x8/oyuncular', 'https://www.academia.edu/43943918/TRT_Genel_M%C3%BCd%C3%BCrleri_D%C3%B6nemlerinde_Modernle%C5%9Fme_ve_Hegemonya_Ba%C4%9Flam%C4%B1nda_Tarih_Dizilerinin_D%C3%B6n%C3%BC%C5%9F%C3%BCm%C3%BC_The_Transformation_of_Historical_TV_Series_in_the_Context_of_Modernization_and_Hegemony_Under_the_Governance_of_TRT_General_Managers_', ARRAY[8], 'TRT 1');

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
  ('elde-var-hayat', 'tvmaze-384396', 'Emre Altuğ', 'actor', 'Kenan', 'https://www.sinematurk.com/film/36818-elde-var-hayat-1-sezon'),
  ('elde-var-hayat', 'tvmaze-138383', 'Rojda Demirer', 'actor', NULL, 'https://www.sinematurk.com/film/36818-elde-var-hayat-1-sezon'),
  ('elde-var-hayat', 'tvmaze-134822', 'Ahmet Kural', 'actor', NULL, 'https://www.sinematurk.com/film/36818-elde-var-hayat-1-sezon'),
  ('elde-var-hayat', 'tvmaze-137989', 'Erdem Akakçe', 'actor', NULL, 'https://www.sinematurk.com/film/36818-elde-var-hayat-1-sezon'),
  ('elde-var-hayat', 'tvmaze-138702', 'Merve Hazer', 'actor', NULL, 'https://www.sinematurk.com/film/36818-elde-var-hayat-1-sezon'),
  ('elde-var-hayat', 'publisher-efe-karaman', 'Efe Karaman', 'actor', NULL, 'https://www.sinematurk.com/film/36818-elde-var-hayat-1-sezon'),
  ('elde-var-hayat', 'tvmaze-138240', 'Burcu Kıratlı', 'actor', NULL, 'https://www.sinematurk.com/film/36818-elde-var-hayat-1-sezon'),
  ('elde-var-hayat', 'tvmaze-209295', 'Özgün Karaman', 'actor', NULL, 'https://www.sinematurk.com/film/36818-elde-var-hayat-1-sezon'),
  ('elde-var-hayat', 'publisher-sirin-yildirim', 'Şirin Yıldırım', 'actor', NULL, 'https://www.sinematurk.com/film/36818-elde-var-hayat-1-sezon'),
  ('elde-var-hayat', 'publisher-koray-ergun', 'Koray Ergün', 'actor', NULL, 'https://www.sinematurk.com/film/36818-elde-var-hayat-1-sezon'),
  ('elde-var-hayat', 'publisher-emre-buyukpinar', 'Emre Büyükpınar', 'actor', NULL, 'https://www.sinematurk.com/film/36818-elde-var-hayat-1-sezon'),
  ('elde-var-hayat', 'publisher-huban-oztoprak', 'Huban Öztoprak', 'actor', NULL, 'https://www.sinematurk.com/film/36818-elde-var-hayat-1-sezon'),
  ('elde-var-hayat', 'publisher-okan-albayrak', 'Okan Albayrak', 'actor', NULL, 'https://www.sinematurk.com/film/36818-elde-var-hayat-1-sezon'),
  ('elde-var-hayat', 'publisher-bagis-angigun', 'Bağış Angigün', 'actor', NULL, 'https://www.sinematurk.com/film/36818-elde-var-hayat-1-sezon'),
  ('elde-var-hayat', 'wikidata-q25476061', 'Şadullah Şentürk', 'director', NULL, 'https://www.sinematurk.com/film/36818-elde-var-hayat-1-sezon'),
  ('elde-var-hayat', 'publisher-cem-tabak', 'Cem Tabak', 'director', NULL, 'https://www.sinematurk.com/film/36818-elde-var-hayat-1-sezon'),
  ('elde-var-hayat', 'publisher-basak-angigun', 'Başak Angigün', 'writer', NULL, 'https://www.sinematurk.com/film/36818-elde-var-hayat-1-sezon'),
  ('elde-var-hayat', 'publisher-alphan-dikmen', 'Alphan Dikmen', 'writer', NULL, 'https://www.sinematurk.com/film/36818-elde-var-hayat-1-sezon'),
  ('elde-var-hayat', 'publisher-erkan-birgoren', 'Erkan Birgören', 'writer', NULL, 'https://www.sinematurk.com/film/36818-elde-var-hayat-1-sezon'),
  ('kayip-araniyor', 'publisher-levent-uzumcu', 'Levent Üzümcü', 'actor', 'Yakup Aydın', 'https://www.sinefil.com/index.php/title/z8pg7x8/oyuncular'),
  ('kayip-araniyor', 'tvmaze-209298', 'İrem Altuğ', 'actor', 'Asya', 'https://www.sinefil.com/index.php/title/z8pg7x8/oyuncular'),
  ('kayip-araniyor', 'tvmaze-138432', 'Fırat Albayram', 'actor', 'Hasan', 'https://www.sinefil.com/index.php/title/z8pg7x8/oyuncular'),
  ('kayip-araniyor', 'tvmaze-236058', 'Tuncay Beyazıt', 'actor', 'Halis', 'https://www.sinefil.com/index.php/title/z8pg7x8/oyuncular'),
  ('kayip-araniyor', 'publisher-serhat-yigit', 'Serhat Yiğit', 'actor', NULL, 'https://www.sinefil.com/index.php/title/z8pg7x8/oyuncular'),
  ('kayip-araniyor', 'publisher-ayhan-eroglu', 'Ayhan Eroğlu', 'actor', NULL, 'https://www.sinefil.com/index.php/title/z8pg7x8/oyuncular'),
  ('kayip-araniyor', 'publisher-irmak-cig-erlerturk', 'Irmak Çığ Erlertürk', 'director', NULL, 'https://www.sinefil.com/index.php/title/z8pg7x8/oyuncular'),
  ('kayip-araniyor', 'publisher-mahmut-bengi', 'Mahmut Bengi', 'writer', NULL, 'https://www.sinefil.com/index.php/title/z8pg7x8/oyuncular'),
  ('kayip-araniyor', 'publisher-ozge-aras', 'Özge Aras', 'writer', NULL, 'https://www.sinefil.com/index.php/title/z8pg7x8/oyuncular')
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
