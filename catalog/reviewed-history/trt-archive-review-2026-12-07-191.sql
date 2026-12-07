-- Macide Öğretmen covers the first commissioned run; the continuation remains unverified.
-- Can Şenliği premiered in January 1990 after production in 1989.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('macide-ogretmen', 'Macide Öğretmen', 1988, 'Drama', 'drama', 'https://egazete.cumhuriyet.com.tr/katalog/192/1988/6/19/4', 'https://www.gastearsivi.com/gazete/tvde7gun/1988-02-22/15', ARRAY[13], 'TRT 1'),
  ('can-senligi', 'Can Şenliği', 1990, 'Drama', 'drama', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1990/1/18/4', 'https://www.gastearsivi.com/gazete/tvde7gun/1990-01-14/12', ARRAY[4], 'TRT 1');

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
  ('macide-ogretmen', 'publisher-hulya-kocyigit', 'Hülya Koçyiğit', 'actor', 'Macide Öğretmen', 'https://www.gastearsivi.com/gazete/tvde7gun/1988-02-22/15'),
  ('macide-ogretmen', 'publisher-can-dogan', 'Can Doğan', 'actor', NULL, 'https://www.beyazperde.com/diziler/dizi-25941/'),
  ('macide-ogretmen', 'tvmaze-458555', 'Ziya Kürküt', 'actor', NULL, 'https://www.beyazperde.com/diziler/dizi-25941/'),
  ('macide-ogretmen', 'publisher-leyla-ermaya', 'Leyla Ermaya', 'actor', NULL, 'https://www.beyazperde.com/diziler/dizi-25941/'),
  ('macide-ogretmen', 'publisher-kemal-kocaturk', 'Kemal Kocatürk', 'actor', NULL, 'https://www.beyazperde.com/diziler/dizi-25941/'),
  ('macide-ogretmen', 'publisher-orsel-sonat', 'Orsel Sonat', 'actor', NULL, 'https://www.beyazperde.com/diziler/dizi-25941/'),
  ('macide-ogretmen', 'publisher-naci-celik-berksoy', 'Naci Çelik Berksoy', 'director', NULL, 'https://setem.org.tr/uyeler/naci-celik-berksoy/'),
  ('can-senligi', 'publisher-cetin-oner', 'Çetin Öner', 'actor', 'Hüseyin Ağa', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1990/1/18/4'),
  ('can-senligi', 'publisher-ejder-akisik', 'Ejder Akışık', 'actor', 'Nail Bey', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1990/1/18/4'),
  ('can-senligi', 'publisher-gulsen-tuncer', 'Gülsen Tuncer', 'actor', 'Fadik', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1990/1/18/4'),
  ('can-senligi', 'publisher-tunca-yonder', 'Tunca Yönder', 'director', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-01-14/12'),
  ('can-senligi', 'publisher-ayberk-colok', 'Ayberk Çölok', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-01-14/12')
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
