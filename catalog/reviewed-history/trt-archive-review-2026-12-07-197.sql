-- Premiere and finale sources date both TRT productions to their 1980 broadcast starts.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('annem-annem', 'Annem Annem', 1980, 'Drama', 'drama', 'https://www.gastearsivi.com/gazete/tvde7gun/1980-12-08/21', 'https://egazete.cumhuriyet.com.tr/katalog/192/1981/1/15/4', ARRAY[6], 'TRT 1'),
  ('cennetlik-kaynana', 'Cennetlik Kaynana', 1980, 'Komedi', 'comedy', 'https://www.gastearsivi.com/gazete/tele_magazin/1980-11-10/8', 'https://www.gastearsivi.com/gazete/tele_magazin/1980-11-17/13', ARRAY[2], 'TRT 1');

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
  ('annem-annem', 'publisher-neslihan-inanli', 'Neslihan İnanlı', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1980-12-08/21'),
  ('annem-annem', 'publisher-senem-duruel', 'Senem Duruel', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1980-12-08/21'),
  ('annem-annem', 'publisher-gokce-karabiyik', 'Gökçe Karabıyık', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1980-12-08/21'),
  ('annem-annem', 'publisher-adile-nasit', 'Adile Naşit', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1980-12-08/21'),
  ('annem-annem', 'publisher-suna-pekuysal', 'Suna Pekuysal', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1980-12-08/21'),
  ('annem-annem', 'publisher-betul-akisik', 'Betül Akışık', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1980-12-08/21'),
  ('annem-annem', 'publisher-gulsen-girginkoc', 'Gülşen Girginkoç', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1980-12-08/21'),
  ('annem-annem', 'tvmaze-433618', 'Halil Ergün', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1980-12-08/21'),
  ('annem-annem', 'publisher-oben-guney', 'Oben Güney', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1980-12-08/21'),
  ('annem-annem', 'publisher-erol-amac', 'Erol Amaç', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1980-12-08/21'),
  ('annem-annem', 'tvmaze-386725', 'Güngör Bayrak', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1980-12-08/21'),
  ('annem-annem', 'publisher-ismet-atalay', 'İsmet Atalay', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1980-12-08/21'),
  ('annem-annem', 'publisher-fethiye-sezer', 'Fethiye Sezer', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1980-12-08/21'),
  ('annem-annem', 'publisher-orhan-aykana', 'Orhan Aykana', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1980-12-08/21'),
  ('annem-annem', 'publisher-kartal-tibet', 'Kartal Tibet', 'director', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1980-12-08/21'),
  ('annem-annem', 'publisher-afet-ilgaz', 'Afet Ilgaz', 'writer', NULL, 'https://www.gastearsivi.com/gazete/milliyet2/1980-12-18/8'),
  ('annem-annem', 'publisher-kartal-tibet', 'Kartal Tibet', 'writer', NULL, 'https://www.gastearsivi.com/gazete/milliyet2/1980-12-18/8'),
  ('annem-annem', 'publisher-sema-okay', 'Sema Okay', 'writer', NULL, 'https://www.gastearsivi.com/gazete/milliyet2/1980-12-18/8'),
  ('cennetlik-kaynana', 'publisher-nisa-serezli', 'Nisa Serezli', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tele_magazin/1980-11-10/8'),
  ('cennetlik-kaynana', 'publisher-tolga-askiner', 'Tolga Aşkıner', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tele_magazin/1980-11-10/8'),
  ('cennetlik-kaynana', 'publisher-kamuran-yuce', 'Kamuran Yüce', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tele_magazin/1980-11-10/8'),
  ('cennetlik-kaynana', 'publisher-goksel-kortay', 'Göksel Kortay', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tele_magazin/1980-11-10/8'),
  ('cennetlik-kaynana', 'publisher-necdet-mahfi-ayral', 'Necdet Mahfi Ayral', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tele_magazin/1980-11-10/8'),
  ('cennetlik-kaynana', 'publisher-kerem-yilmazer', 'Kerem Yılmazer', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tele_magazin/1980-11-10/8'),
  ('cennetlik-kaynana', 'publisher-sevil-ustekin', 'Sevil Üstekin', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tele_magazin/1980-11-10/8'),
  ('cennetlik-kaynana', 'publisher-huseyin-kutman', 'Hüseyin Kutman', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tele_magazin/1980-11-10/8'),
  ('cennetlik-kaynana', 'publisher-demircan-turkdogan', 'Demircan Türkdoğan', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tele_magazin/1980-11-10/8'),
  ('cennetlik-kaynana', 'publisher-yuksel-gozen', 'Yüksel Gözen', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tele_magazin/1980-11-10/8'),
  ('cennetlik-kaynana', 'publisher-suna-keskin', 'Suna Keskin', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tele_magazin/1980-11-10/8'),
  ('cennetlik-kaynana', 'publisher-husamettin-unluoglu', 'Hüsamettin Ünlüoğlu', 'director', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1980-07-26/14'),
  ('cennetlik-kaynana', 'publisher-irma-firner', 'Irma Firner', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tele_magazin/1980-11-10/8'),
  ('cennetlik-kaynana', 'publisher-walter-firner', 'Walter Firner', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tele_magazin/1980-11-10/8')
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
