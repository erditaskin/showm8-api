-- Turkish series verified against production and broadcast archives.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('daglar-delisi', 'Dağlar Delisi', 2007, 'Drama', 'drama', 'https://www.sinematurk.com/film/20341-daglar-delisi', 'https://www.youtube.com/watch?v=pA5KIkn9psU', ARRAY[5], 'Star TV'),
  ('sir-gibi', 'Sır Gibi', 2007, 'Drama', 'drama', 'https://www.sinematurk.com/film/20298-sir-gibi', 'https://www.castmedya.net/projeler/arsiv/sir-gibi/', ARRAY[5], 'Star TV'),
  ('beni-unutma-2008', 'Beni Unutma', 2008, 'Drama', 'drama', 'https://kolibafilm.com.tr/hakkinda/', 'https://www.imdb.com/title/tt26468847/', ARRAY[13], 'TRT 1');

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
  ('daglar-delisi', 'publisher-merve-sevi', 'Merve Sevi', 'actor', NULL, 'https://www.sinematurk.com/film/20341-daglar-delisi'),
  ('daglar-delisi', 'tvmaze-170617', 'Volkan Keskin', 'actor', 'Melik', 'https://www.sinematurk.com/film/20341-daglar-delisi'),
  ('daglar-delisi', 'tvmaze-98611', 'Hakan Boyav', 'actor', NULL, 'https://www.sinematurk.com/film/20341-daglar-delisi'),
  ('daglar-delisi', 'tvmaze-502026', 'Oya Okar', 'actor', NULL, 'https://www.sinematurk.com/film/20341-daglar-delisi'),
  ('daglar-delisi', 'tvmaze-170615', 'Sedat Mert', 'actor', NULL, 'https://www.sinematurk.com/film/20341-daglar-delisi'),
  ('daglar-delisi', 'tvmaze-454032', 'Burçin Oraloğlu', 'actor', NULL, 'https://www.sinematurk.com/film/20341-daglar-delisi'),
  ('daglar-delisi', 'tvmaze-136517', 'Uğur Demirpehlivan', 'actor', NULL, 'https://www.sinematurk.com/film/20341-daglar-delisi'),
  ('daglar-delisi', 'tvmaze-211242', 'Haldun Boysan', 'actor', NULL, 'https://www.sinematurk.com/film/20341-daglar-delisi'),
  ('daglar-delisi', 'publisher-caglar-tufekci', 'Çağlar Tüfekçi', 'actor', NULL, 'https://www.sinematurk.com/film/20341-daglar-delisi'),
  ('daglar-delisi', 'tvmaze-137993', 'Fatih Koyunoğlu', 'actor', NULL, 'https://www.sinematurk.com/film/20341-daglar-delisi'),
  ('daglar-delisi', 'publisher-aykut-koseler', 'Aykut Köseler', 'actor', NULL, 'https://www.sinematurk.com/film/20341-daglar-delisi'),
  ('daglar-delisi', 'publisher-osman-soykut', 'Osman Soykut', 'actor', NULL, 'https://www.sinematurk.com/film/20341-daglar-delisi'),
  ('daglar-delisi', 'publisher-taner-akvardar', 'Taner Akvardar', 'director', NULL, 'https://www.sinematurk.com/film/20341-daglar-delisi'),
  ('daglar-delisi', 'publisher-derya-izbul', 'Derya İzbul', 'writer', NULL, 'https://www.sinematurk.com/film/20341-daglar-delisi'),
  ('daglar-delisi', 'publisher-arda-uskan', 'Arda Uskan', 'writer', NULL, 'https://www.sinematurk.com/film/20341-daglar-delisi'),
  ('sir-gibi', 'tvmaze-139010', 'Sezin Akbaşoğulları', 'actor', 'Deniz', 'https://www.sinematurk.com/film/20298-sir-gibi'),
  ('sir-gibi', 'tvmaze-182192', 'Murat Ünalmış', 'actor', NULL, 'https://www.sinematurk.com/film/20298-sir-gibi'),
  ('sir-gibi', 'tvmaze-149881', 'Gülenay Kalkan', 'actor', NULL, 'https://www.sinematurk.com/film/20298-sir-gibi'),
  ('sir-gibi', 'publisher-aysegul-cidamli', 'Ayşegül Çıdamlı', 'actor', NULL, 'https://www.sinematurk.com/film/20298-sir-gibi'),
  ('sir-gibi', 'publisher-ismet-ustekin', 'İsmet Üstekin', 'actor', NULL, 'https://www.sinematurk.com/film/20298-sir-gibi'),
  ('sir-gibi', 'tvmaze-134862', 'Aylin Kontente', 'actor', NULL, 'https://www.sinematurk.com/film/20298-sir-gibi'),
  ('sir-gibi', 'publisher-hikmet-karagoz', 'Hikmet Karagöz', 'actor', NULL, 'https://www.sinematurk.com/film/20298-sir-gibi'),
  ('sir-gibi', 'publisher-burak-davutoglu', 'Burak Davutoğlu', 'actor', NULL, 'https://www.sinematurk.com/film/20298-sir-gibi'),
  ('sir-gibi', 'publisher-aysegul-uygurer', 'Ayşegül Uygurer', 'actor', 'Fatma', 'https://www.sinematurk.com/film/20298-sir-gibi'),
  ('sir-gibi', 'publisher-sengul-halat', 'Şengül Halat', 'director', NULL, 'https://www.sinematurk.com/film/20298-sir-gibi'),
  ('sir-gibi', 'publisher-neslihan-eyuboglu', 'Neslihan Eyüboğlu', 'writer', NULL, 'https://www.sinematurk.com/film/20298-sir-gibi'),
  ('beni-unutma-2008', 'tvmaze-137606', 'Zuhal Olcay', 'actor', 'Peride', 'https://kolibafilm.com.tr/hakkinda/'),
  ('beni-unutma-2008', 'tvmaze-137396', 'Uğur Polat', 'actor', 'Recep', 'https://kolibafilm.com.tr/hakkinda/'),
  ('beni-unutma-2008', 'tvmaze-137352', 'Tilbe Saran', 'actor', 'Havva', 'https://kolibafilm.com.tr/hakkinda/'),
  ('beni-unutma-2008', 'tvmaze-211242', 'Haldun Boysan', 'actor', 'Kadir', 'https://kolibafilm.com.tr/hakkinda/'),
  ('beni-unutma-2008', 'tvmaze-199191', 'Ayşe Tunaboylu', 'actor', 'Hafize', 'https://kolibafilm.com.tr/hakkinda/'),
  ('beni-unutma-2008', 'publisher-jale-aylanc', 'Jale Aylanç', 'actor', 'Cennet', 'https://kolibafilm.com.tr/hakkinda/'),
  ('beni-unutma-2008', 'publisher-birol-uzunyayla', 'Birol Uzunyayla', 'actor', 'Türker', 'https://kolibafilm.com.tr/hakkinda/'),
  ('beni-unutma-2008', 'publisher-deniz-ozmen', 'Deniz Özmen', 'actor', 'Nihat', 'https://kolibafilm.com.tr/hakkinda/'),
  ('beni-unutma-2008', 'tvmaze-137993', 'Fatih Koyunoğlu', 'actor', 'Selahattin', 'https://kolibafilm.com.tr/hakkinda/'),
  ('beni-unutma-2008', 'publisher-baris-kucukguler', 'Barış Küçükgüler', 'actor', NULL, 'https://kolibafilm.com.tr/hakkinda/'),
  ('beni-unutma-2008', 'publisher-ozgur-cankaya', 'Özgür Çankaya', 'actor', 'Yunus', 'https://kolibafilm.com.tr/hakkinda/'),
  ('beni-unutma-2008', 'publisher-caglar-tufekci', 'Çağlar Tüfekçi', 'actor', 'Yusuf', 'https://kolibafilm.com.tr/hakkinda/'),
  ('beni-unutma-2008', 'publisher-ayla-kaymak', 'Ayla Kaymak', 'actor', 'Şerife', 'https://kolibafilm.com.tr/hakkinda/'),
  ('beni-unutma-2008', 'publisher-harika-ozovali', 'Harika Özovalı', 'actor', 'Asiye', 'https://kolibafilm.com.tr/hakkinda/'),
  ('beni-unutma-2008', 'publisher-guzide-balci', 'Güzide Balcı', 'director', NULL, 'https://kolibafilm.com.tr/hakkinda/'),
  ('beni-unutma-2008', 'publisher-ozer-zafer-cetinel', 'Özer Zafer Çetinel', 'writer', NULL, 'https://kolibafilm.com.tr/hakkinda/'),
  ('beni-unutma-2008', 'publisher-gulsev-karagoz', 'Gülsev Karagöz', 'writer', NULL, 'https://kolibafilm.com.tr/hakkinda/')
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
