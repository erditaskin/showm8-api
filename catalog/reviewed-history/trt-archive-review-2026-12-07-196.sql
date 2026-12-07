-- The Balaban Ağa finale and withdrawal of Kırkından Sonra are documented in contemporary listings.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('balaban-aga', 'Balaban Ağa', 1980, 'Komedi', 'comedy', 'https://www.gastearsivi.com/gazete/tele_magazin/1980-11-17/14', 'https://www.gastearsivi.com/gazete/milliyet2/1980-12-04/4', ARRAY[3], 'TRT 1'),
  ('kirkindan-sonra-1980', 'Kırkından Sonra', 1980, 'Komedi', 'comedy', 'https://www.gastearsivi.com/gazete/milliyet2/1980-03-19/8', 'https://www.gastearsivi.com/gazete/tvde7gun/1980-03-31/24', ARRAY[1], 'TRT 1');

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
  ('balaban-aga', 'publisher-feridun-karakaya', 'Feridun Karakaya', 'actor', 'Balaban Ağa', 'https://www.gastearsivi.com/gazete/tele_magazin/1980-11-17/14'),
  ('balaban-aga', 'publisher-nazan-soray', 'Nazan Şoray', 'actor', 'Mehveş', 'https://www.gastearsivi.com/gazete/tele_magazin/1980-11-17/14'),
  ('balaban-aga', 'publisher-nuri-ergun', 'Nuri Ergün', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tele_magazin/1980-11-17/14'),
  ('balaban-aga', 'publisher-yalcin-boratap', 'Yalçın Boratap', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tele_magazin/1980-11-17/14'),
  ('balaban-aga', 'publisher-nuvit-ozdogru', 'Nüvit Özdoğru', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tele_magazin/1980-11-17/14'),
  ('balaban-aga', 'publisher-necmi-oy', 'Necmi Oy', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tele_magazin/1980-11-17/14'),
  ('balaban-aga', 'publisher-erdinc-akbas', 'Erdinç Akbaş', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tele_magazin/1980-11-17/14'),
  ('balaban-aga', 'publisher-neriman-koksal', 'Neriman Köksal', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tele_magazin/1980-11-17/14'),
  ('balaban-aga', 'publisher-ulku-ulker', 'Ülkü Ülker', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tele_magazin/1980-11-17/14'),
  ('balaban-aga', 'publisher-hikmet-eldek', 'Hikmet Eldek', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tele_magazin/1980-11-17/14'),
  ('balaban-aga', 'publisher-osman-alyanak', 'Osman Alyanak', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tele_magazin/1980-11-17/14'),
  ('balaban-aga', 'publisher-aslan-altin', 'Aslan Altın', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tele_magazin/1980-11-17/14'),
  ('balaban-aga', 'publisher-gulistan-guzey', 'Gülistan Güzey', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tele_magazin/1980-11-17/14'),
  ('balaban-aga', 'publisher-bilge-zobu', 'Bilge Zobu', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tele_magazin/1980-11-17/14'),
  ('balaban-aga', 'publisher-serpil-cakmakli', 'Serpil Çakmaklı', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tele_magazin/1980-11-17/14'),
  ('balaban-aga', 'publisher-mine-sun', 'Mine Sun', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tele_magazin/1980-11-17/14'),
  ('balaban-aga', 'publisher-cevat-kurtulus', 'Cevat Kurtuluş', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tele_magazin/1980-11-17/14'),
  ('balaban-aga', 'publisher-vural-canturk', 'Vural Cantürk', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tele_magazin/1980-11-17/14'),
  ('balaban-aga', 'publisher-burhan-ince', 'Burhan İnce', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tele_magazin/1980-11-17/14'),
  ('balaban-aga', 'publisher-ilknur-tacbas', 'İlknur Taçbaş', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tele_magazin/1980-11-17/14'),
  ('balaban-aga', 'publisher-unal-gurel', 'Ünal Gürel', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tele_magazin/1980-11-17/14'),
  ('balaban-aga', 'publisher-gulen-kipcak', 'Gülen Kıpçak', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tele_magazin/1980-11-17/14'),
  ('balaban-aga', 'publisher-necdet-mahfi-ayral', 'Necdet Mahfi Ayral', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tele_magazin/1980-11-17/14'),
  ('balaban-aga', 'publisher-husamettin-unluoglu', 'Hüsamettin Ünlüoğlu', 'director', NULL, 'https://www.gastearsivi.com/gazete/tele_magazin/1980-11-17/14'),
  ('balaban-aga', 'publisher-musahipzade-celal', 'Musahipzade Celal', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tele_magazin/1980-11-17/14'),
  ('kirkindan-sonra-1980', 'publisher-adile-nasit', 'Adile Naşit', 'actor', 'Dide Hanım', 'https://www.gastearsivi.com/gazete/milliyet2/1980-03-19/8'),
  ('kirkindan-sonra-1980', 'publisher-mete-inselel', 'Mete İnselel', 'actor', 'Müştak Bey', 'https://www.gastearsivi.com/gazete/milliyet2/1980-03-19/8'),
  ('kirkindan-sonra-1980', 'tvmaze-137230', 'Sezai Altekin', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tele_magazin/1980-03-17/11'),
  ('kirkindan-sonra-1980', 'publisher-aydogan-ergezen', 'Aydoğan Ergezen', 'director', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1980-03-24/34'),
  ('kirkindan-sonra-1980', 'publisher-atilla-candemir', 'Atilla Candemir', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1980-03-31/24')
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
