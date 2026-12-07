-- The two Beybaba broadcast packages comprise six and thirteen episodes.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('beybaba', 'Beybaba', 1990, 'Komedi', 'comedy', 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/11/11/4', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1990/5/8/4', ARRAY[6,13], 'TRT 1'),
  ('bizim-sokagin-ramazan-gazetesi', 'Bizim Sokağın Ramazan Gazetesi', 1990, 'Komedi', 'comedy', 'https://www.gastearsivi.com/gazete/tvde7gun/1990-03-25/13', 'https://www.gastearsivi.com/gazete/tvde7gun/1990-03-25/13', ARRAY[4], 'TRT 2');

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
  ('beybaba', 'publisher-tekin-akmansoy', 'Tekin Akmansoy', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/11/11/4'),
  ('beybaba', 'publisher-gulsen-tunccekic', 'Gülsen Tunççekiç', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/11/11/4'),
  ('beybaba', 'publisher-erol-kardeseci', 'Erol Kardeşeci', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/11/11/4'),
  ('beybaba', 'publisher-aykut-sozeri', 'Aykut Sözeri', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/11/11/4'),
  ('beybaba', 'publisher-nilgun-tan', 'Nilgün Tan', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/11/11/4'),
  ('beybaba', 'publisher-levent-nis', 'Levent Niş', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/11/11/4'),
  ('beybaba', 'publisher-sevinc-nis', 'Sevinç Niş', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/11/11/4'),
  ('beybaba', 'publisher-hepsen-akar', 'Hepşen Akar', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/11/11/4'),
  ('beybaba', 'tvmaze-138431', 'Ege Aydan', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/11/11/4'),
  ('beybaba', 'publisher-arzu-akmansoy', 'Arzu Akmansoy', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/11/11/4'),
  ('beybaba', 'publisher-tekin-akmansoy', 'Tekin Akmansoy', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/11/11/4'),
  ('beybaba', 'publisher-iclal-ozgen', 'İclal Özgen', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-10-14/18'),
  ('beybaba', 'tvmaze-172074', 'Burak Sergen', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-10-14/18'),
  ('beybaba', 'publisher-deniz-baytas', 'Deniz Baytaş', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-10-14/18'),
  ('beybaba', 'publisher-munir-canar', 'Münir Canar', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-10-14/18'),
  ('beybaba', 'publisher-inci-melis', 'İnci Melis', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-10-14/18'),
  ('beybaba', 'tvmaze-413840', 'Melek Baykal', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-10-14/18'),
  ('bizim-sokagin-ramazan-gazetesi', 'publisher-ihsan-yuce', 'İhsan Yüce', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-03-18/43'),
  ('bizim-sokagin-ramazan-gazetesi', 'publisher-tulug-cizgen', 'Tuluğ Çizgen', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-03-18/43'),
  ('bizim-sokagin-ramazan-gazetesi', 'publisher-necdet-yakin', 'Necdet Yakın', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-03-18/43'),
  ('bizim-sokagin-ramazan-gazetesi', 'tvmaze-181212', 'Salih Kalyon', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-03-18/43'),
  ('bizim-sokagin-ramazan-gazetesi', 'publisher-metin-celiker', 'Metin Çeliker', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-03-18/43'),
  ('bizim-sokagin-ramazan-gazetesi', 'publisher-saltuk-kaplangi', 'Saltuk Kaplangı', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-03-18/43'),
  ('bizim-sokagin-ramazan-gazetesi', 'tvmaze-216119', 'Suna Selen', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-03-18/43'),
  ('bizim-sokagin-ramazan-gazetesi', 'publisher-baykal-kent', 'Baykal Kent', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-03-18/43'),
  ('bizim-sokagin-ramazan-gazetesi', 'publisher-ekrem-dumer', 'Ekrem Dümer', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-03-18/43'),
  ('bizim-sokagin-ramazan-gazetesi', 'publisher-tuncer-necmioglu', 'Tuncer Necmioğlu', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-03-18/43'),
  ('bizim-sokagin-ramazan-gazetesi', 'publisher-zihni-goktay', 'Zihni Göktay', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-03-18/43'),
  ('bizim-sokagin-ramazan-gazetesi', 'publisher-neriman-koksal', 'Neriman Köksal', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-03-18/43'),
  ('bizim-sokagin-ramazan-gazetesi', 'publisher-sirri-elitas', 'Sırrı Elitaş', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-03-18/43'),
  ('bizim-sokagin-ramazan-gazetesi', 'publisher-ihsan-yuce', 'İhsan Yüce', 'director', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-03-25/13'),
  ('bizim-sokagin-ramazan-gazetesi', 'publisher-ihsan-yuce', 'İhsan Yüce', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-03-25/13'),
  ('bizim-sokagin-ramazan-gazetesi', 'publisher-metin-celiker', 'Metin Çeliker', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-03-25/13'),
  ('bizim-sokagin-ramazan-gazetesi', 'publisher-erdogan-akduman', 'Erdoğan Akduman', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-03-25/13'),
  ('bizim-sokagin-ramazan-gazetesi', 'publisher-kazim-ozyuksel', 'Kâzım Özyüksel', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-03-25/13')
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
