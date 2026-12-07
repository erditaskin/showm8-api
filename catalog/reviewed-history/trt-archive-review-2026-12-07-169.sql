-- Original 1985–1990 TRT series. Follow-up productions use different titles and are excluded here.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('kuruntu-ailesi', 'Kuruntu Ailesi', 1985, 'Komedi', 'comedy', 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/9/27/10', 'https://yakopedia.yakhub.com.tr/wiki/Kuruntu_Ailesi', ARRAY[12,53,31,13,12], 'TRT 1');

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
       (number + COALESCE((
         SELECT sum(size) FROM unnest(season_sizes) WITH ORDINALITY AS prior(size, position)
         WHERE position < season
       ), 0)) || '. Bölüm'
FROM reviewed_series CROSS JOIN LATERAL generate_subscripts(season_sizes, 1) AS season
CROSS JOIN LATERAL generate_series(1, season_sizes[season]) AS number
ON CONFLICT DO NOTHING;

WITH reviewed(slug, id, name, kind, character, credit_source) AS (
VALUES
  ('kuruntu-ailesi', 'pilot-gazanfer-ozcan', 'Gazanfer Özcan', 'actor', 'Hüsnü Kuruntu', 'https://yakopedia.yakhub.com.tr/wiki/Kuruntu_Ailesi'),
  ('kuruntu-ailesi', 'pilot-gonul-ulku', 'Gönül Ülkü', 'actor', 'Naciye Kuruntu', 'https://yakopedia.yakhub.com.tr/wiki/Kuruntu_Ailesi'),
  ('kuruntu-ailesi', 'publisher-dogu-erkan', 'Doğu Erkan', 'actor', 'Basiret Hala', 'https://yakopedia.yakhub.com.tr/wiki/Kuruntu_Ailesi'),
  ('kuruntu-ailesi', 'tvmaze-137516', 'Gazanfer Ündüz', 'actor', 'Dr. Tarık', 'https://yakopedia.yakhub.com.tr/wiki/Kuruntu_Ailesi'),
  ('kuruntu-ailesi', 'tvmaze-405340', 'Fulya Özcan', 'actor', 'Nihan', 'https://yakopedia.yakhub.com.tr/wiki/Kuruntu_Ailesi'),
  ('kuruntu-ailesi', 'publisher-ruhsar-gultekin', 'Ruhsar Gültekin', 'actor', 'Müjgan', 'https://yakopedia.yakhub.com.tr/wiki/Kuruntu_Ailesi'),
  ('kuruntu-ailesi', 'publisher-zafer-onen', 'Zafer Önen', 'actor', 'Raif Enişte', 'https://yakopedia.yakhub.com.tr/wiki/Kuruntu_Ailesi'),
  ('kuruntu-ailesi', 'publisher-adile-nasit', 'Adile Naşit', 'actor', 'Adile Hanım', 'https://yakopedia.yakhub.com.tr/wiki/Kuruntu_Ailesi'),
  ('kuruntu-ailesi', 'tvmaze-137266', 'Ayşen Gruda', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1986/5/22/4'),
  ('kuruntu-ailesi', 'publisher-ugur-erkir', 'Uğur Erkır', 'director', NULL, 'https://www.renkyapim.com.tr/renk_yapim_katalog.pdf#page=49'),
  ('kuruntu-ailesi', 'publisher-hayati-corbacioglu', 'Hayati Çorbacıoğlu', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1986/5/22/4')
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
