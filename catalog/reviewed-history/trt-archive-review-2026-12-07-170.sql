-- Two continuations released under their own titles. Hüsnü Bey Amca uses continuous numbering.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('husnu-bey-amca', 'Hüsnü Bey Amca', 1994, 'Komedi', 'comedy', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1994/1/9/23', 'https://www.aa.com.tr/tr/kultur/husnu-kuruntudan-tahsin-beye-uzanan-bir-omur-gazanfer-ozcan/3831287', ARRAY[155], 'TRT 1'),
  ('bizim-kuruntu-ailesi', 'Bizim Kuruntu Ailesi', 1997, 'Komedi', 'comedy', 'https://egazete.cumhuriyet.com.tr/katalog/192/1997/10/23/14', 'https://www.aa.com.tr/tr/kultur/husnu-kuruntudan-tahsin-beye-uzanan-bir-omur-gazanfer-ozcan/3831287', ARRAY[34,13], 'TGRT');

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
  ('husnu-bey-amca', 'pilot-gazanfer-ozcan', 'Gazanfer Özcan', 'actor', 'Hüsnü Kuruntu', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1994/1/9/23'),
  ('husnu-bey-amca', 'pilot-gonul-ulku', 'Gönül Ülkü', 'actor', 'Naciye Kuruntu', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1994/1/9/23'),
  ('husnu-bey-amca', 'publisher-ulku-erakalin', 'Ülkü Erakalın', 'director', NULL, 'https://setem.org.tr/uyeler/ulku-erakalin/'),
  ('husnu-bey-amca', 'publisher-zihni-kucumen', 'Zihni Küçümen', 'writer', NULL, 'https://setem.org.tr/uyeler/ulku-erakalin/'),
  ('bizim-kuruntu-ailesi', 'pilot-gazanfer-ozcan', 'Gazanfer Özcan', 'actor', 'Hüsnü Kuruntu', 'https://egazete.cumhuriyet.com.tr/katalog/192/1997/10/23/14'),
  ('bizim-kuruntu-ailesi', 'pilot-gonul-ulku', 'Gönül Ülkü', 'actor', 'Naciye Kuruntu', 'https://egazete.cumhuriyet.com.tr/katalog/192/1997/10/23/14'),
  ('bizim-kuruntu-ailesi', 'tvmaze-137516', 'Gazanfer Ündüz', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1997/10/23/14'),
  ('bizim-kuruntu-ailesi', 'tvmaze-405340', 'Fulya Özcan', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1997/10/23/14'),
  ('bizim-kuruntu-ailesi', 'publisher-bulent-ozdural', 'Bülent Özdural', 'director', NULL, 'https://normalsozluk.com/b/bizim-kuruntu-ailesi--297518'),
  ('bizim-kuruntu-ailesi', 'publisher-nedim-dogan', 'Nedim Doğan', 'writer', NULL, 'https://normalsozluk.com/b/bizim-kuruntu-ailesi--297518'),
  ('bizim-kuruntu-ailesi', 'publisher-dogu-erkan', 'Doğu Erkan', 'actor', NULL, 'https://normalsozluk.com/b/bizim-kuruntu-ailesi--297518'),
  ('bizim-kuruntu-ailesi', 'publisher-saltuk-kaplangi', 'Saltuk Kaplangı', 'actor', NULL, 'https://normalsozluk.com/b/bizim-kuruntu-ailesi--297518'),
  ('bizim-kuruntu-ailesi', 'publisher-tomris-oguzalp', 'Tomris Oğuzalp', 'actor', NULL, 'https://normalsozluk.com/b/bizim-kuruntu-ailesi--297518'),
  ('bizim-kuruntu-ailesi', 'publisher-ferdi-atuner', 'Ferdi Atuner', 'actor', NULL, 'https://normalsozluk.com/b/bizim-kuruntu-ailesi--297518')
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
