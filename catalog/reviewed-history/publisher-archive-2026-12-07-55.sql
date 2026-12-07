-- Two TRT dramas verified against contemporary reporting and official records.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('nisan-yagmuru', 'Nisan Yağmuru', 2000, 'Drama', 'drama', 'https://egazete.cumhuriyet.com.tr/katalog/192/2000/10/11/16', 'https://www.kameraarkasi.org/makaleler/makaleler/turksinemasi.pdf#page=43', ARRAY[26], 'TRT 1'),
  ('aynalar', 'Aynalar', 2004, 'Drama', 'drama', 'https://sineevren.com/film/8727-aynalar', 'https://cdn.tbmm.gov.tr/KKBSPublicFile/D22/Y3/T7/WebOnergeMetni/a11a231d-829b-45b2-978d-b47b33781850.pdf#page=28', ARRAY[13], 'TRT 1');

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
  ('aynalar', 'tvmaze-183237', 'Kürşat Alnıaçık', 'actor', 'Dursun', 'https://sineevren.com/film/8727-aynalar'),
  ('nisan-yagmuru', 'publisher-hulya-kocyigit', 'Hülya Koçyiğit', 'actor', 'Nisan', 'https://egazete.cumhuriyet.com.tr/katalog/192/2000/10/11/16'),
  ('nisan-yagmuru', 'tvmaze-205630', 'Cihan Ünal', 'actor', 'Tuna', 'https://egazete.cumhuriyet.com.tr/katalog/192/2000/10/11/16'),
  ('nisan-yagmuru', 'publisher-tomris-oguzalp', 'Tomris Oğuzalp', 'actor', 'Emine', 'https://egazete.cumhuriyet.com.tr/katalog/192/2000/10/11/16'),
  ('nisan-yagmuru', 'publisher-mazlum-kiper', 'Mazlum Kiper', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/2000/10/11/16'),
  ('nisan-yagmuru', 'publisher-mustafa-kandirab', 'Mustafa Kandırab', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/2000/10/11/16'),
  ('nisan-yagmuru', 'publisher-evrim-akin', 'Evrim Akın', 'actor', 'Kiraz', 'https://egazete.cumhuriyet.com.tr/katalog/192/2000/10/11/16'),
  ('nisan-yagmuru', 'tvmaze-182060', 'Betül Arım', 'actor', 'Münevver', 'https://egazete.cumhuriyet.com.tr/katalog/192/2000/10/11/16'),
  ('nisan-yagmuru', 'tvmaze-211242', 'Haldun Boysan', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/2000/10/11/16'),
  ('nisan-yagmuru', 'tvmaze-170616', 'Taner Ertürkler', 'actor', 'Nihat', 'https://egazete.cumhuriyet.com.tr/katalog/192/2000/10/11/16'),
  ('nisan-yagmuru', 'publisher-acelya-elmas', 'Açelya Elmas', 'actor', 'Rüya', 'https://egazete.cumhuriyet.com.tr/katalog/192/2000/10/11/16'),
  ('nisan-yagmuru', 'publisher-ercument-balakoglu', 'Ercüment Balakoğlu', 'actor', 'Niko', 'https://egazete.cumhuriyet.com.tr/katalog/192/2000/10/11/16'),
  ('nisan-yagmuru', 'tvmaze-137268', 'Melisa Sözen', 'actor', 'Nilüfer', 'https://egazete.cumhuriyet.com.tr/katalog/192/2000/10/11/16'),
  ('nisan-yagmuru', 'tvmaze-209343', 'Ferdi Akarnur', 'actor', 'Davut', 'https://egazete.cumhuriyet.com.tr/katalog/192/2000/10/11/16'),
  ('nisan-yagmuru', 'tvmaze-139162', 'Cem Kılıç', 'actor', 'Tarık', 'https://egazete.cumhuriyet.com.tr/katalog/192/2000/10/11/16'),
  ('nisan-yagmuru', 'publisher-gokhan-mete', 'Gökhan Mete', 'actor', 'Muhittin', 'https://egazete.cumhuriyet.com.tr/katalog/192/2000/10/11/16'),
  ('nisan-yagmuru', 'tvmaze-136998', 'Murat Daltaban', 'actor', 'Murat', 'https://egazete.cumhuriyet.com.tr/katalog/192/2000/10/11/16'),
  ('nisan-yagmuru', 'publisher-murat-prosciler', 'Murat Prosçiler', 'actor', 'Sedat', 'https://egazete.cumhuriyet.com.tr/katalog/192/2000/10/11/16'),
  ('nisan-yagmuru', 'publisher-turgut-yasalar', 'Turgut Yasalar', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/2000/10/11/16'),
  ('nisan-yagmuru', 'publisher-vasif-kucukoruc', 'Vasıf Küçükoruç', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/2000/10/11/16'),
  ('aynalar', 'tvmaze-114316', 'Bennu Yıldırımlar', 'actor', 'Gül', 'https://sineevren.com/film/8727-aynalar'),
  ('aynalar', 'tvmaze-211242', 'Haldun Boysan', 'actor', NULL, 'https://sineevren.com/film/8727-aynalar'),
  ('aynalar', 'publisher-ahmet-yenilmez', 'Ahmet Yenilmez', 'actor', NULL, 'https://sineevren.com/film/8727-aynalar'),
  ('aynalar', 'tvmaze-310376', 'Sönmez Atasoy', 'actor', NULL, 'https://sineevren.com/film/8727-aynalar'),
  ('aynalar', 'tvmaze-185340', 'Mutlu Güney', 'actor', NULL, 'https://sineevren.com/film/8727-aynalar'),
  ('aynalar', 'tvmaze-137079', 'Meriç Başaran', 'actor', NULL, 'https://sineevren.com/film/8727-aynalar'),
  ('aynalar', 'tvmaze-98606', 'Levent Can', 'actor', NULL, 'https://sineevren.com/film/8727-aynalar'),
  ('aynalar', 'tvmaze-137543', 'Seray Gözler', 'actor', 'Sevda', 'https://sineevren.com/film/8727-aynalar'),
  ('aynalar', 'publisher-kurtulus-sakiragaoglu', 'Kurtuluş Şakirağaoğlu', 'actor', NULL, 'https://sineevren.com/film/8727-aynalar'),
  ('aynalar', 'publisher-deniz-salman', 'Deniz Salman', 'actor', NULL, 'https://sineevren.com/film/8727-aynalar'),
  ('aynalar', 'tvmaze-134643', 'Beste Bereket', 'actor', NULL, 'https://sineevren.com/film/8727-aynalar'),
  ('aynalar', 'publisher-mustafa-simsek', 'Mustafa Şimşek', 'actor', NULL, 'https://sineevren.com/film/8727-aynalar'),
  ('aynalar', 'tvmaze-123019', 'Tülin Özen', 'actor', 'Melda', 'https://sineevren.com/film/8727-aynalar'),
  ('aynalar', 'publisher-seval-ersu', 'Seval Ersu', 'actor', 'Doktor', 'https://sineevren.com/film/8727-aynalar'),
  ('aynalar', 'publisher-aydogan-temel', 'Aydoğan Temel', 'actor', 'Kamil', 'https://sineevren.com/film/8727-aynalar'),
  ('aynalar', 'tvmaze-137237', 'Gülçin Santırcıoğlu', 'actor', NULL, 'https://sineevren.com/film/8727-aynalar'),
  ('aynalar', 'publisher-fethi-bayram', 'Fethi Bayram', 'actor', 'Teoman', 'https://sineevren.com/film/8727-aynalar'),
  ('aynalar', 'wikidata-q31189670', 'Metin Günay', 'director', NULL, 'https://sineevren.com/film/8727-aynalar'),
  ('aynalar', 'publisher-omer-erbil', 'Ömer Erbil', 'writer', NULL, 'https://sineevren.com/film/8727-aynalar')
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
