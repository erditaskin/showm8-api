-- Three 1983 TRT runs, checked against contemporary premiere and finale coverage.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('kanun-adami-1983', 'Kanun Adamı', 1983, 'Suç', 'crime', 'https://egazete.cumhuriyet.com.tr/katalog/192/1983/11/13/4', 'https://www.gastearsivi.com/gazete/tvde7gun/1983-11-14/29', ARRAY[2], 'TRT 1'),
  ('yalanci-dunya-1983', 'Yalancı Dünya', 1983, 'Drama', 'drama', 'https://www.gastearsivi.com/gazete/tele_magazin/1983-10-03/10', 'https://egazete.cumhuriyet.com.tr/katalog/192/1983/11/13/4', ARRAY[4], 'TRT 1'),
  ('kacaklar-1983', 'Kaçaklar', 1983, 'Drama', 'drama', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1983/12/18/4', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1983/12/25/4', ARRAY[2], 'TRT 1');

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
       CASE WHEN slug = 'kanun-adami-1983' THEN 'Can Pazarı · ' || number || '. Bölüm' ELSE number || '. Bölüm' END
FROM reviewed_series CROSS JOIN LATERAL generate_subscripts(season_sizes, 1) AS season
CROSS JOIN LATERAL generate_series(1, season_sizes[season]) AS number
ON CONFLICT DO NOTHING;

WITH reviewed(slug, id, name, kind, character, credit_source) AS (
VALUES
  ('kanun-adami-1983', 'pilot-musfik-kenter', 'Müşfik Kenter', 'actor', 'Komiser Murat', 'https://www.gastearsivi.com/gazete/tvde7gun/1983-11-21/19'),
  ('kanun-adami-1983', 'publisher-orcun-sonat', 'Orçun Sonat', 'actor', 'Kenan', 'https://www.gastearsivi.com/gazete/tvde7gun/1983-11-21/19'),
  ('kanun-adami-1983', 'publisher-kamran-yuce', 'Kâmran Yüce', 'actor', 'Fikret', 'https://www.gastearsivi.com/gazete/tvde7gun/1983-11-21/19'),
  ('kanun-adami-1983', 'publisher-nil-burak', 'Nil Burak', 'actor', 'Ayten', 'https://www.gastearsivi.com/gazete/tvde7gun/1983-11-21/19'),
  ('yalanci-dunya-1983', 'publisher-alev-sayin', 'Alev Sayın', 'actor', 'Neriman', 'https://www.gastearsivi.com/gazete/tele_magazin/1983-10-03/10'),
  ('yalanci-dunya-1983', 'publisher-eray-ozbal', 'Eray Özbal', 'actor', 'Bülent Nejat', 'https://www.gastearsivi.com/gazete/tele_magazin/1983-10-03/10'),
  ('yalanci-dunya-1983', 'publisher-hamit-yildirim', 'Hamit Yıldırım', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tele_magazin/1983-10-03/10'),
  ('yalanci-dunya-1983', 'publisher-diler-sarac', 'Diler Saraç', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tele_magazin/1983-10-03/10'),
  ('yalanci-dunya-1983', 'publisher-dilaver-uyanik', 'Dilaver Uyanık', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tele_magazin/1983-10-03/10'),
  ('yalanci-dunya-1983', 'publisher-ihsan-yuce', 'İhsan Yüce', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tele_magazin/1983-10-03/10'),
  ('yalanci-dunya-1983', 'publisher-nilgun-dizdar', 'Nilgün Dizdar', 'actor', 'Fatma', 'https://www.gastearsivi.com/gazete/tele_magazin/1983-10-03/10'),
  ('kacaklar-1983', 'publisher-oguz-karaoglu', 'Oğuz Karaoğlu', 'actor', 'İhsan', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1983/12/18/4'),
  ('kacaklar-1983', 'publisher-esra-akpinarli', 'Esra Akpınarlı', 'actor', 'Necla', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1983/12/18/4'),
  ('kacaklar-1983', 'publisher-feridun-cakarel', 'Feridun Çakarel', 'actor', 'Sadi Bey', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1983/12/18/4'),
  ('kacaklar-1983', 'publisher-suna-keskin', 'Suna Keskin', 'actor', 'İclal Hanım', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1983/12/18/4'),
  ('kacaklar-1983', 'publisher-sami-hazinses', 'Sami Hazinses', 'actor', 'Pertavsız', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1983/12/18/4'),
  ('kanun-adami-1983', 'publisher-orhan-elmas', 'Orhan Elmas', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1983/11/13/4'),
  ('kanun-adami-1983', 'publisher-orhan-elmas', 'Orhan Elmas', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1983/11/13/4'),
  ('yalanci-dunya-1983', 'publisher-unal-kupeli', 'Ünal Küpeli', 'director', NULL, 'https://www.gastearsivi.com/gazete/tele_magazin/1983-10-03/10'),
  ('yalanci-dunya-1983', 'publisher-unal-kupeli', 'Ünal Küpeli', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1983-12-12/29'),
  ('kacaklar-1983', 'publisher-unal-kupeli', 'Ünal Küpeli', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1983/12/18/4'),
  ('kacaklar-1983', 'publisher-unal-kupeli', 'Ünal Küpeli', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1983/12/18/4')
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
