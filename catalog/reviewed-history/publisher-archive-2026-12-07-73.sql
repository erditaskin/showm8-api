-- Archive review. Borsa uses the 1993 broadcast year rather than the 1992 production year. Varsayalım İsmail includes the documented 1986 TRT run.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('borsa', 'Borsa', 1993, 'Drama', 'drama', 'https://ekonomiklik.com/borsa-1992-10-bolum/', 'https://dizitakvimi.com.tr/borsa', ARRAY[11], 'Show TV'),
  ('varsayalim-ismail', 'Varsayalım İsmail', 1986, 'Komedi', 'comedy', 'https://www.gastearsivi.com/gazete/tvde7gun/1992-03-01/10', 'https://www.otekisinema.com/varsayalim-ismail/', ARRAY[13], 'TRT 2');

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
  ('borsa', 'tvmaze-137229', 'Nurseli İdiz', 'actor', 'Esen', 'https://ekonomiklik.com/borsa-1992-10-bolum/'),
  ('borsa', 'tvmaze-134334', 'Mahir Günşiray', 'actor', 'Can Bestel', 'https://ekonomiklik.com/borsa-1992-10-bolum/'),
  ('borsa', 'tvmaze-57309', 'Haluk Bilginer', 'actor', 'Reha Çalık', 'https://ekonomiklik.com/borsa-1992-10-bolum/'),
  ('borsa', 'tvmaze-138431', 'Ege Aydan', 'actor', 'Atıl', 'https://ekonomiklik.com/borsa-1992-10-bolum/'),
  ('borsa', 'tvmaze-137537', 'Nejat İşler', 'actor', NULL, 'https://ekonomiklik.com/borsa-1992-10-bolum/'),
  ('borsa', 'publisher-murat-sen', 'Murat Şen', 'actor', NULL, 'https://ekonomiklik.com/borsa-1992-10-bolum/'),
  ('borsa', 'tvmaze-193445', 'Yetkin Dikinciler', 'actor', NULL, 'https://ekonomiklik.com/borsa-1992-10-bolum/'),
  ('borsa', 'publisher-mubeccel-vardar', 'Mübeccel Vardar', 'actor', 'Merve Saatçı', 'https://ekonomiklik.com/borsa-1992-10-bolum/'),
  ('borsa', 'publisher-nihat-ileri', 'Nihat İleri', 'actor', NULL, 'https://ekonomiklik.com/borsa-1992-10-bolum/'),
  ('borsa', 'publisher-burcin-orhon', 'Burçin Orhon', 'actor', 'Banu Çalık', 'https://ekonomiklik.com/borsa-1992-10-bolum/'),
  ('borsa', 'tvmaze-310374', 'İsmail İncekara', 'actor', 'Azmi Koldaş', 'https://ekonomiklik.com/borsa-1992-10-bolum/'),
  ('borsa', 'publisher-ozlem-savas', 'Özlem Savaş', 'actor', 'Serra Bestel', 'https://ekonomiklik.com/borsa-1992-10-bolum/'),
  ('borsa', 'publisher-nesrin-akkoc', 'Nesrin Akkoç', 'actor', 'Filiz', 'https://ekonomiklik.com/borsa-1992-10-bolum/'),
  ('borsa', 'publisher-filiz-bayraktar', 'Filiz Bayraktar', 'actor', 'Azmi''nin karısı', 'https://ekonomiklik.com/borsa-1992-10-bolum/'),
  ('borsa', 'publisher-turgut-arseven', 'Turgut Arseven', 'actor', 'Birinci danışman', 'https://ekonomiklik.com/borsa-1992-10-bolum/'),
  ('borsa', 'publisher-kartal-tibet', 'Kartal Tibet', 'director', NULL, 'https://ekonomiklik.com/borsa-1992-10-bolum/'),
  ('borsa', 'publisher-leyla-ismier', 'Leyla İsmier', 'writer', NULL, 'https://ekonomiklik.com/borsa-1992-10-bolum/'),
  ('borsa', 'publisher-ozcan-yuksek', 'Özcan Yüksek', 'writer', NULL, 'https://ekonomiklik.com/borsa-1992-10-bolum/'),
  ('borsa', 'publisher-melih-sabanoglu', 'Melih Şabanoğlu', 'writer', NULL, 'https://ekonomiklik.com/borsa-1992-10-bolum/'),
  ('borsa', 'publisher-mehmet-yasin', 'Mehmet Yaşin', 'writer', NULL, 'https://ekonomiklik.com/borsa-1992-10-bolum/'),
  ('varsayalim-ismail', 'publisher-ferhan-sensoy', 'Ferhan Şensoy', 'actor', 'İsmail', 'https://www.gastearsivi.com/gazete/tvde7gun/1992-03-01/10'),
  ('varsayalim-ismail', 'publisher-derya-baykal', 'Derya Baykal', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-03-01/10'),
  ('varsayalim-ismail', 'tvmaze-137606', 'Zuhal Olcay', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-03-01/10'),
  ('varsayalim-ismail', 'publisher-bulent-kayabas', 'Bülent Kayabaş', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-03-01/10'),
  ('varsayalim-ismail', 'publisher-sevil-ustekin', 'Sevil Üstekin', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-03-01/10'),
  ('varsayalim-ismail', 'tvmaze-138444', 'Tarık Papuççuoğlu', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-03-01/10'),
  ('varsayalim-ismail', 'tvmaze-134853', 'Rasim Öztekin', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-03-01/10'),
  ('varsayalim-ismail', 'publisher-baykal-kent', 'Baykal Kent', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-03-01/10'),
  ('varsayalim-ismail', 'publisher-erol-gunaydin', 'Erol Günaydın', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-03-01/10'),
  ('varsayalim-ismail', 'publisher-mediha-gokcer', 'Mediha Gökçer', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-03-01/10'),
  ('varsayalim-ismail', 'publisher-ferhan-sensoy', 'Ferhan Şensoy', 'director', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-03-01/10'),
  ('varsayalim-ismail', 'publisher-ferhan-sensoy', 'Ferhan Şensoy', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-03-01/10')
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
