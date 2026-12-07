-- Show TV archive review. Gündüzün Karanlığı broadcast record: https://egazete.cumhuriyet.com.tr/katalog/192/1996/6/24/16
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('gunlerden-pazar', 'Günlerden Pazar', 1992, 'Drama', 'drama', 'https://www.gastearsivi.com/gazete/tvde7gun/1992-05-16/30', 'https://www.gastearsivi.com/gazete/tvde7gun/1992-06-06/53', ARRAY[4], 'Show TV'),
  ('gunduzun-karanligi', 'Gündüzün Karanlığı', 1992, 'Drama', 'drama', 'https://www.sinematurk.com/film/7681-guenduezuen-karanligi', 'https://pelingoren33.wordpress.com/page/2/', ARRAY[13], 'Show TV');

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
  ('gunlerden-pazar', 'publisher-levent-inanir', 'Levent İnanır', 'actor', 'Gazeteci', 'https://www.gastearsivi.com/gazete/tvde7gun/1992-05-16/30'),
  ('gunlerden-pazar', 'publisher-gonul-yazar', 'Gönül Yazar', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-05-16/30'),
  ('gunlerden-pazar', 'publisher-sehnaz-dilan', 'Şehnaz Dilan', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-05-16/30'),
  ('gunlerden-pazar', 'publisher-bulent-bilgic', 'Bülent Bilgiç', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-05-16/30'),
  ('gunlerden-pazar', 'publisher-marina-swetlana', 'Marina Swetlana', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-05-16/30'),
  ('gunlerden-pazar', 'tvmaze-413846', 'Bülent Polat', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-05-16/30'),
  ('gunlerden-pazar', 'publisher-erol-sen', 'Erol Şen', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-05-16/30'),
  ('gunlerden-pazar', 'publisher-can-ozer', 'Can Özer', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-05-16/30'),
  ('gunlerden-pazar', 'publisher-demet-akalin', 'Demet Akalın', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-05-16/30'),
  ('gunlerden-pazar', 'publisher-denizhan-demirkol', 'Denizhan Demirkol', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-05-16/30'),
  ('gunlerden-pazar', 'publisher-avni-kutukoglu', 'Avni Kütükoğlu', 'director', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-05-16/30'),
  ('gunlerden-pazar', 'publisher-avni-kutukoglu', 'Avni Kütükoğlu', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-05-16/30'),
  ('gunduzun-karanligi', 'publisher-emrah-ipek', 'Emrah İpek', 'actor', 'Emrah', 'https://www.sinematurk.com/film/7681-guenduezuen-karanligi'),
  ('gunduzun-karanligi', 'publisher-bahadir-tok', 'Bahadır Tok', 'actor', 'Deli Tayyar', 'https://www.sinematurk.com/film/7681-guenduezuen-karanligi'),
  ('gunduzun-karanligi', 'tvmaze-122586', 'Saruhan Hünel', 'actor', 'Taşkın', 'https://www.sinematurk.com/film/7681-guenduezuen-karanligi'),
  ('gunduzun-karanligi', 'publisher-canan-perver', 'Canan Perver', 'actor', NULL, 'https://www.sinematurk.com/film/7681-guenduezuen-karanligi'),
  ('gunduzun-karanligi', 'publisher-kadir-savun', 'Kadir Savun', 'actor', 'Tahsin Baba', 'https://www.sinematurk.com/film/7681-guenduezuen-karanligi'),
  ('gunduzun-karanligi', 'publisher-dilek-pamirtan', 'Dilek Pamirtan', 'actor', 'Nurten', 'https://www.sinematurk.com/film/7681-guenduezuen-karanligi'),
  ('gunduzun-karanligi', 'publisher-hakki-kivanc', 'Hakkı Kıvanç', 'actor', 'Berber Osman', 'https://www.sinematurk.com/film/7681-guenduezuen-karanligi'),
  ('gunduzun-karanligi', 'publisher-nuri-tug', 'Nuri Tuğ', 'actor', 'Hüsrev', 'https://www.sinematurk.com/film/7681-guenduezuen-karanligi'),
  ('gunduzun-karanligi', 'publisher-kazim-kartal', 'Kazım Kartal', 'actor', 'Zülküf', 'https://www.sinematurk.com/film/7681-guenduezuen-karanligi'),
  ('gunduzun-karanligi', 'publisher-ertac-unsal', 'Ertaç Ünsal', 'actor', 'Ömer', 'https://www.sinematurk.com/film/7681-guenduezuen-karanligi'),
  ('gunduzun-karanligi', 'publisher-canan-mutluer', 'Canan Mutluer', 'actor', NULL, 'https://www.sinematurk.com/film/7681-guenduezuen-karanligi'),
  ('gunduzun-karanligi', 'publisher-tahsin-koray', 'Tahsin Koray', 'actor', 'Halil', 'https://www.sinematurk.com/film/7681-guenduezuen-karanligi'),
  ('gunduzun-karanligi', 'publisher-stela-gabriela-canel', 'Stela Gabriela Canel', 'actor', 'Christin', 'https://www.sinematurk.com/film/7681-guenduezuen-karanligi'),
  ('gunduzun-karanligi', 'publisher-jale-oz', 'Jale Öz', 'actor', 'Emine', 'https://www.sinematurk.com/film/7681-guenduezuen-karanligi'),
  ('gunduzun-karanligi', 'publisher-yasar-kutbay', 'Yaşar Kutbay', 'actor', 'Cabbar', 'https://www.sinematurk.com/film/7681-guenduezuen-karanligi'),
  ('gunduzun-karanligi', 'publisher-gulsah-dilek', 'Gülşah Dilek', 'actor', 'Ayla', 'https://www.sinematurk.com/film/7681-guenduezuen-karanligi'),
  ('gunduzun-karanligi', 'publisher-fikret-firtina', 'Fikret Fırtına', 'actor', 'Iraz Hala', 'https://www.sinematurk.com/film/7681-guenduezuen-karanligi'),
  ('gunduzun-karanligi', 'publisher-faruk-savun', 'Faruk Savun', 'actor', 'Cemil', 'https://www.sinematurk.com/film/7681-guenduezuen-karanligi'),
  ('gunduzun-karanligi', 'publisher-gulay-omeroglu', 'Gülay Ömeroğlu', 'actor', 'Christine', 'https://www.sinematurk.com/film/7681-guenduezuen-karanligi'),
  ('gunduzun-karanligi', 'publisher-kaya-ererez', 'Kaya Ererez', 'director', NULL, 'https://www.sinematurk.com/film/7681-guenduezuen-karanligi'),
  ('gunduzun-karanligi', 'publisher-safa-onal', 'Safa Önal', 'writer', NULL, 'https://www.sinematurk.com/film/7681-guenduezuen-karanligi')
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
