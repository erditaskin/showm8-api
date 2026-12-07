-- Two TRT stage adaptations matched to their original television runs.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('parkta-bir-sonbahar-gunuydu', 'Parkta Bir Sonbahar Günüydü', 1982, 'Drama', 'drama', 'https://www.gastearsivi.com/gazete/tvde7gun/1981-12-07/4', 'https://www.gastearsivi.com/gazete/tele_magazin/1982-02-08/7', ARRAY[4], 'TRT 1'),
  ('tas-bademleri', 'Taş Bademleri', 1984, 'Drama', 'drama', 'https://www.gastearsivi.com/gazete/tvde7gun/1984-10-22/4', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1984/10/25/4', ARRAY[3], 'TRT 1');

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
  ('parkta-bir-sonbahar-gunuydu', 'publisher-gulistan-guzey', 'Gülistan Güzey', 'actor', 'Meserret', 'https://www.gastearsivi.com/gazete/tvde7gun/1981-12-07/4'),
  ('parkta-bir-sonbahar-gunuydu', 'publisher-hulusi-kentmen', 'Hulusi Kentmen', 'actor', 'Şadi', 'https://www.gastearsivi.com/gazete/tvde7gun/1981-12-07/4'),
  ('parkta-bir-sonbahar-gunuydu', 'publisher-gulsen-tunccekic', 'Gülsen Tunççekiç', 'actor', 'Zerrin', 'https://www.gastearsivi.com/gazete/tvde7gun/1981-12-07/4'),
  ('parkta-bir-sonbahar-gunuydu', 'publisher-tunc-oral', 'Tunç Oral', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1981-12-07/4'),
  ('parkta-bir-sonbahar-gunuydu', 'publisher-suna-keskin', 'Suna Keskin', 'actor', 'Belma', 'https://www.gastearsivi.com/gazete/tvde7gun/1981-12-07/4'),
  ('parkta-bir-sonbahar-gunuydu', 'publisher-bilge-zobu', 'Bilge Zobu', 'actor', 'Şakir', 'https://www.gastearsivi.com/gazete/tvde7gun/1981-12-07/4'),
  ('parkta-bir-sonbahar-gunuydu', 'publisher-sevda-demirel', 'Sevda Demirel', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1981-12-07/4'),
  ('parkta-bir-sonbahar-gunuydu', 'tvmaze-166270', 'Uğur Yücel', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1981-12-07/4'),
  ('parkta-bir-sonbahar-gunuydu', 'publisher-selen-buke', 'Selen Büke', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1981-12-07/4'),
  ('parkta-bir-sonbahar-gunuydu', 'publisher-cevat-koray', 'Cevat Koray', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1981-12-07/4'),
  ('parkta-bir-sonbahar-gunuydu', 'publisher-mine-sun', 'Mine Sun', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1981-12-07/4'),
  ('parkta-bir-sonbahar-gunuydu', 'publisher-muruvvet-tuna', 'Mürüvvet Tuna', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1981-12-07/4'),
  ('parkta-bir-sonbahar-gunuydu', 'publisher-seref-cokseker', 'Şeref Çokşeker', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1981-12-07/4'),
  ('parkta-bir-sonbahar-gunuydu', 'publisher-husamettin-unluoglu', 'Hüsamettin Ünlüoğlu', 'director', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1981-12-07/4'),
  ('parkta-bir-sonbahar-gunuydu', 'publisher-ismail-konca', 'İsmail Konca', 'director', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1981-12-07/4'),
  ('parkta-bir-sonbahar-gunuydu', 'publisher-recep-bilginer', 'Recep Bilginer', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1981-12-07/4'),
  ('tas-bademleri', 'publisher-gul-akelli', 'Gül Akelli', 'actor', 'Kezban', 'https://www.gastearsivi.com/gazete/tvde7gun/1984-10-22/4'),
  ('tas-bademleri', 'publisher-ani-ipekkaya', 'Ani İpekkaya', 'actor', 'Minik Kızı', 'https://www.gastearsivi.com/gazete/tvde7gun/1984-10-22/4'),
  ('tas-bademleri', 'publisher-nilgun-ozhan', 'Nilgün Özhan', 'actor', 'Nevin', 'https://www.gastearsivi.com/gazete/tvde7gun/1984-10-22/4'),
  ('tas-bademleri', 'tvmaze-136937', 'Erhan Yazıcıoğlu', 'actor', 'Aziz', 'https://www.gastearsivi.com/gazete/tvde7gun/1984-10-22/4'),
  ('tas-bademleri', 'publisher-kenan-yalim', 'Kenan Yalım', 'actor', 'Ulvi', 'https://www.gastearsivi.com/gazete/tvde7gun/1984-10-22/4'),
  ('tas-bademleri', 'publisher-agah-hun', 'Agâh Hün', 'actor', 'Hatip Dayı', 'https://www.gastearsivi.com/gazete/tvde7gun/1984-10-22/4'),
  ('tas-bademleri', 'publisher-argun-kinal', 'Argun Kınal', 'actor', 'Cevat', 'https://www.gastearsivi.com/gazete/tvde7gun/1984-10-22/4'),
  ('tas-bademleri', 'publisher-tanju-tuncel', 'Tanju Tuncel', 'actor', 'Şehrinaz', 'https://www.gastearsivi.com/gazete/tvde7gun/1984-10-22/4'),
  ('tas-bademleri', 'publisher-turgut-arseven', 'Turgut Arseven', 'actor', 'Muhtar', 'https://www.gastearsivi.com/gazete/tvde7gun/1984-10-22/4'),
  ('tas-bademleri', 'publisher-asli-icozu', 'Aslı İçözü', 'actor', 'Genç Kezban', 'https://www.gastearsivi.com/gazete/tvde7gun/1984-10-22/4'),
  ('tas-bademleri', 'publisher-bulent-ozdural', 'Bülent Özdural', 'director', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1984-10-22/4'),
  ('tas-bademleri', 'publisher-remzi-ozcelik', 'Remzi Özçelik', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1984-10-22/4')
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
