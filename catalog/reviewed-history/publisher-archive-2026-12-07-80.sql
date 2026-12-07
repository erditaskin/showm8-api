-- Erler Film publishes all 18 episodes and identifies episode 18 as the finale.
-- The 1995 broadcast year comes from the contemporary TV listing (https://egazete.cumhuriyet.com.tr/katalog/192/1995/2/21/14).
-- The digital reissue description gives 1994. Screenwriter credits: https://www.sinematurk.com/film/8065-zirvedekiler
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('zirvedekiler', 'Zirvedekiler', 1995, 'Drama', 'drama', 'https://www.youtube.com/watch?v=LGn1XYrW2fk', 'https://www.youtube.com/watch?v=2DZYtecUEHc', ARRAY[18], 'Show TV');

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
  ('zirvedekiler', 'publisher-gulsen-bubikoglu', 'Gülşen Bubikoğlu', 'actor', 'Zeynep Haktan Çınar', 'https://www.youtube.com/watch?v=LGn1XYrW2fk'),
  ('zirvedekiler', 'publisher-cuneyt-arkin', 'Cüneyt Arkın', 'actor', 'Şahin Çınar', 'https://www.youtube.com/watch?v=LGn1XYrW2fk'),
  ('zirvedekiler', 'publisher-yilmaz-zafer', 'Yılmaz Zafer', 'actor', 'Faruk', 'https://www.youtube.com/watch?v=LGn1XYrW2fk'),
  ('zirvedekiler', 'publisher-selen-buke', 'Selen Büke', 'actor', 'Şermin', 'https://www.youtube.com/watch?v=LGn1XYrW2fk'),
  ('zirvedekiler', 'publisher-yalcin-dumer', 'Yalçın Dümer', 'actor', NULL, 'https://www.youtube.com/watch?v=LGn1XYrW2fk'),
  ('zirvedekiler', 'publisher-sermin-karaali', 'Sermin Karaali', 'actor', 'Ebru', 'https://www.youtube.com/watch?v=LGn1XYrW2fk'),
  ('zirvedekiler', 'publisher-esref-kolcak', 'Eşref Kolçak', 'actor', NULL, 'https://www.youtube.com/watch?v=LGn1XYrW2fk'),
  ('zirvedekiler', 'publisher-fatos-sezer', 'Fatoş Sezer', 'actor', 'Çağla', 'https://www.youtube.com/watch?v=LGn1XYrW2fk'),
  ('zirvedekiler', 'publisher-hakan-ural', 'Hakan Ural', 'actor', NULL, 'https://www.youtube.com/watch?v=LGn1XYrW2fk'),
  ('zirvedekiler', 'publisher-yildirim-gencer', 'Yıldırım Gencer', 'actor', NULL, 'https://www.youtube.com/watch?v=LGn1XYrW2fk'),
  ('zirvedekiler', 'publisher-kuzey-vargin', 'Kuzey Vargın', 'actor', NULL, 'https://www.youtube.com/watch?v=LGn1XYrW2fk'),
  ('zirvedekiler', 'publisher-efgan-efekan', 'Efgan Efekan', 'actor', NULL, 'https://www.youtube.com/watch?v=LGn1XYrW2fk'),
  ('zirvedekiler', 'publisher-nilufer-aydan', 'Nilüfer Aydan', 'actor', NULL, 'https://www.youtube.com/watch?v=LGn1XYrW2fk'),
  ('zirvedekiler', 'publisher-sebnem-arda', 'Şebnem Arda', 'actor', NULL, 'https://www.youtube.com/watch?v=LGn1XYrW2fk'),
  ('zirvedekiler', 'tvmaze-134662', 'Murat Parasayar', 'actor', NULL, 'https://www.youtube.com/watch?v=LGn1XYrW2fk'),
  ('zirvedekiler', 'publisher-bulent-ufuk', 'Bülent Ufuk', 'actor', NULL, 'https://www.youtube.com/watch?v=LGn1XYrW2fk'),
  ('zirvedekiler', 'publisher-kayhan-yildizoglu', 'Kayhan Yıldızoğlu', 'actor', NULL, 'https://www.youtube.com/watch?v=LGn1XYrW2fk'),
  ('zirvedekiler', 'publisher-kenan-pars', 'Kenan Pars', 'actor', NULL, 'https://www.youtube.com/watch?v=LGn1XYrW2fk'),
  ('zirvedekiler', 'publisher-gul-vergon', 'Gül Vergon', 'actor', NULL, 'https://www.youtube.com/watch?v=LGn1XYrW2fk'),
  ('zirvedekiler', 'publisher-ulku-aktel', 'Ülkü Aktel', 'actor', NULL, 'https://www.youtube.com/watch?v=LGn1XYrW2fk'),
  ('zirvedekiler', 'publisher-gaye-cankaya', 'Gaye Çankaya', 'actor', NULL, 'https://www.youtube.com/watch?v=LGn1XYrW2fk'),
  ('zirvedekiler', 'publisher-devrim-parscan', 'Devrim Parscan', 'actor', NULL, 'https://www.youtube.com/watch?v=LGn1XYrW2fk'),
  ('zirvedekiler', 'publisher-ekrem-dumer', 'Ekrem Dümer', 'actor', NULL, 'https://www.youtube.com/watch?v=LGn1XYrW2fk'),
  ('zirvedekiler', 'tvmaze-321465', 'Metin Çekmez', 'actor', NULL, 'https://www.youtube.com/watch?v=LGn1XYrW2fk'),
  ('zirvedekiler', 'tvmaze-137340', 'Bekir Aksoy', 'actor', NULL, 'https://www.youtube.com/watch?v=LGn1XYrW2fk'),
  ('zirvedekiler', 'publisher-halit-refig', 'Halit Refiğ', 'director', NULL, 'https://www.youtube.com/watch?v=LGn1XYrW2fk'),
  ('zirvedekiler', 'publisher-erdogan-tunas', 'Erdoğan Tünaş', 'writer', NULL, 'https://www.youtube.com/watch?v=LGn1XYrW2fk'),
  ('zirvedekiler', 'publisher-safa-onal', 'Safa Önal', 'writer', NULL, 'https://www.youtube.com/watch?v=LGn1XYrW2fk')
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
