-- Episode totals are corroborated by TRT 1 programming data.
-- Hayata Beş Kala premiere and cast: https://www.haberturk.com/medya/haber/625024-yeni-bir-arkasi-yarin-dizisi-geliyor
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('hayata-bes-kala', 'Hayata Beş Kala', 2011, 'Drama', 'drama', 'https://www.youtube.com/watch?v=g7Kg2u1cFJY', 'https://www.academia.edu/43943918/TRT_Genel_M%C3%BCd%C3%BCrleri_D%C3%B6nemlerinde_Modernle%C5%9Fme_ve_Hegemonya_Ba%C4%9Flam%C4%B1nda_Tarih_Dizilerinin_D%C3%B6n%C3%BC%C5%9F%C3%BCm%C3%BC_The_Transformation_of_Historical_TV_Series_in_the_Context_of_Modernization_and_Hegemony_Under_the_Governance_of_TRT_General_Managers_', ARRAY[35], 'TRT 1'),
  ('adim-bayram-bayram', 'Adım Bayram Bayram', 2011, 'Komedi', 'comedy', 'https://sineevren.com/film/43682-adim-bayram-bayram', 'https://www.diziler.com/dizi/adim-bayram-bayram', ARRAY[4], 'TRT 1');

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
  ('hayata-bes-kala', 'publisher-cemil-tuna-orhan', 'Cemil Tuna Orhan', 'actor', NULL, 'https://www.youtube.com/watch?v=g7Kg2u1cFJY'),
  ('hayata-bes-kala', 'publisher-haluk-comert', 'Haluk Cömert', 'actor', NULL, 'https://www.youtube.com/watch?v=g7Kg2u1cFJY'),
  ('hayata-bes-kala', 'publisher-dogukan-ozman', 'Doğukan Özman', 'actor', NULL, 'https://www.youtube.com/watch?v=g7Kg2u1cFJY'),
  ('hayata-bes-kala', 'publisher-ozgun-aydin', 'Özgün Aydın', 'actor', NULL, 'https://www.youtube.com/watch?v=g7Kg2u1cFJY'),
  ('hayata-bes-kala', 'publisher-deniz-baytas', 'Deniz Baytaş', 'actor', NULL, 'https://www.youtube.com/watch?v=g7Kg2u1cFJY'),
  ('hayata-bes-kala', 'tvmaze-180146', 'Servet Pandur', 'actor', NULL, 'https://www.youtube.com/watch?v=g7Kg2u1cFJY'),
  ('hayata-bes-kala', 'publisher-atilla-cengiz', 'Atilla Cengiz', 'director', NULL, 'https://www.youtube.com/watch?v=g7Kg2u1cFJY'),
  ('hayata-bes-kala', 'publisher-sebnem-top', 'Şebnem Top', 'director', NULL, 'https://www.youtube.com/watch?v=g7Kg2u1cFJY'),
  ('hayata-bes-kala', 'publisher-zehra-celenk', 'Zehra Çelenk', 'writer', NULL, 'https://www.youtube.com/watch?v=g7Kg2u1cFJY'),
  ('adim-bayram-bayram', 'publisher-gokhan-yikilkan', 'Gökhan Yıkılkan', 'actor', 'Bayram Bayram', 'https://sineevren.com/film/43682-adim-bayram-bayram'),
  ('adim-bayram-bayram', 'publisher-zihni-goktay', 'Zihni Göktay', 'actor', 'Cemşit Dede', 'https://sineevren.com/film/43682-adim-bayram-bayram'),
  ('adim-bayram-bayram', 'tvmaze-193600', 'Hakan Bilgin', 'actor', 'Süleyman', 'https://sineevren.com/film/43682-adim-bayram-bayram'),
  ('adim-bayram-bayram', 'publisher-parla-senol', 'Parla Şenol', 'actor', 'Kiraz Bayram', 'https://sineevren.com/film/43682-adim-bayram-bayram'),
  ('adim-bayram-bayram', 'tvmaze-139162', 'Cem Kılıç', 'actor', 'Vehbi Azimli', 'https://sineevren.com/film/43682-adim-bayram-bayram'),
  ('adim-bayram-bayram', 'tvmaze-152914', 'Güzin Usta', 'actor', 'Mürüvvet Ana', 'https://sineevren.com/film/43682-adim-bayram-bayram'),
  ('adim-bayram-bayram', 'publisher-suat-guzey', 'Suat Güzey', 'actor', 'Aziz Toroslu', 'https://sineevren.com/film/43682-adim-bayram-bayram'),
  ('adim-bayram-bayram', 'publisher-belgin-erdogan', 'Belgin Erdoğan', 'actor', 'Ceyda Güneş', 'https://sineevren.com/film/43682-adim-bayram-bayram'),
  ('adim-bayram-bayram', 'publisher-derya-aslan', 'Derya Aslan', 'actor', 'Nilgün Toroslu', 'https://sineevren.com/film/43682-adim-bayram-bayram'),
  ('adim-bayram-bayram', 'publisher-incilay-sahin', 'İncilay Şahin', 'actor', 'Elmas', 'https://sineevren.com/film/43682-adim-bayram-bayram'),
  ('adim-bayram-bayram', 'publisher-batuhan-ergun', 'Batuhan Ergün', 'actor', 'Berk Toroslu', 'https://sineevren.com/film/43682-adim-bayram-bayram'),
  ('adim-bayram-bayram', 'publisher-mufit-aytekin', 'Müfit Aytekin', 'actor', 'Erdal', 'https://sineevren.com/film/43682-adim-bayram-bayram'),
  ('adim-bayram-bayram', 'publisher-suna-sancaktar', 'Suna Sancaktar', 'actor', 'Azade', 'https://sineevren.com/film/43682-adim-bayram-bayram'),
  ('adim-bayram-bayram', 'publisher-yavuz-topoyan', 'Yavuz Topoyan', 'actor', 'Cemal', 'https://sineevren.com/film/43682-adim-bayram-bayram'),
  ('adim-bayram-bayram', 'tvmaze-209332', 'Tamer Karadağlı', 'actor', NULL, 'https://sineevren.com/film/43682-adim-bayram-bayram'),
  ('adim-bayram-bayram', 'publisher-enise-utuk', 'Enise Ütük', 'actor', 'Emel', 'https://sineevren.com/film/43682-adim-bayram-bayram'),
  ('adim-bayram-bayram', 'publisher-meltem-yilmazkaya', 'Meltem Yılmazkaya', 'actor', 'Arife', 'https://sineevren.com/film/43682-adim-bayram-bayram'),
  ('adim-bayram-bayram', 'publisher-ebru-yalcin', 'Ebru Yalçın', 'director', NULL, 'https://sineevren.com/film/43682-adim-bayram-bayram'),
  ('adim-bayram-bayram', 'publisher-yilmaz-okumus', 'Yılmaz Okumuş', 'writer', NULL, 'https://sineevren.com/film/43682-adim-bayram-bayram'),
  ('adim-bayram-bayram', 'publisher-inan-gungoren', 'İnan Güngören', 'writer', NULL, 'https://sineevren.com/film/43682-adim-bayram-bayram')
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
