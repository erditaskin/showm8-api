-- Two 1990 TRT television dramas documented in contemporary listings.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('yalanci-safak', 'Yalancı Şafak', 1990, 'Drama', 'drama', 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/6/7/4', 'https://nek.istanbul.edu.tr/ekos/TEZ/42523.pdf#page=102', ARRAY[2], 'TRT 1'),
  ('vurguna-inmek', 'Vurguna İnmek', 1990, 'Drama', 'drama', 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/10/7/4', 'https://www.gastearsivi.com/gazete/tvde7gun/1990-10-07/78', ARRAY[3], 'TRT 1');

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
  ('yalanci-safak', 'tvmaze-189250', 'Nur Sürer', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/6/7/4'),
  ('yalanci-safak', 'publisher-taner-birsel', 'Taner Birsel', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/6/7/4'),
  ('yalanci-safak', 'publisher-songul-ulku', 'Songül Ülkü', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/6/7/4'),
  ('yalanci-safak', 'publisher-ilkay-saran', 'İlkay Saran', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/6/7/4'),
  ('yalanci-safak', 'publisher-sermin-sever', 'Sermin Sever', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/6/7/4'),
  ('yalanci-safak', 'pilot-osman-sinav', 'Osman Sınav', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/6/7/4'),
  ('yalanci-safak', 'publisher-selim-ileri', 'Selim İleri', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/6/7/4'),
  ('vurguna-inmek', 'tvmaze-139008', 'Mehmet Aslantuğ', 'actor', 'Rıza', 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/10/7/4'),
  ('vurguna-inmek', 'publisher-sema-yunak', 'Sema Yunak', 'actor', 'Sevgi', 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/10/7/4'),
  ('vurguna-inmek', 'publisher-huseyin-koroglu', 'Hüseyin Köroğlu', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/10/7/4'),
  ('vurguna-inmek', 'publisher-esref-kolcak', 'Eşref Kolçak', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/10/7/4'),
  ('vurguna-inmek', 'publisher-kadir-savun', 'Kadir Savun', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/10/7/4'),
  ('vurguna-inmek', 'publisher-murat-bolucek', 'Murat Bölücek', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/10/7/4'),
  ('vurguna-inmek', 'publisher-nedim-dogan', 'Nedim Doğan', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/10/7/4'),
  ('vurguna-inmek', 'publisher-ahmet-acikgoz', 'Ahmet Açıkgöz', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/10/7/4'),
  ('vurguna-inmek', 'publisher-can-yakarlar', 'Can Yakarlar', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/10/7/4'),
  ('vurguna-inmek', 'publisher-altug-savasal', 'Altuğ Savaşal', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/10/7/4'),
  ('vurguna-inmek', 'pilot-ahmet-yurdakul', 'Ahmet Yurdakul', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/10/7/4')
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
