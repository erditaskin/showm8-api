-- Turkish series verified against the Kanal D and TRT archives.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('gulbeyaz', 'Gülbeyaz', 2002, 'Drama', 'drama', 'https://www.castmedya.net/projeler/arsiv/gulbeyaz/', 'https://www.youtube.com/watch?v=pk7c2KPY4FE', ARRAY[26], 'Kanal D'),
  ('esir-sehrin-insanlari', 'Esir Şehrin İnsanları', 2003, 'Drama', 'drama', 'https://www.onkajans.com/tv-dizileri', 'https://www.youtube.com/watch?v=m9ogdROlFvs', ARRAY[8], 'TRT 1'),
  ('seytan-ayrintida-gizlidir', 'Şeytan Ayrıntıda Gizlidir', 2004, 'Suç', 'crime', 'https://www.kulefilm.com/%C5%9Feytan-ayr%C4%B1nt%C4%B1da-gizlidir-1', 'https://www5.tbmm.gov.tr/tutanaklar/TUTANAK/TBMM/d22/c063/tbmm22063015.pdf#page=169', ARRAY[13], 'TRT 1');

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
  ('gulbeyaz', 'tvmaze-137358', 'Şevval Sam', 'actor', 'Gülbeyaz Dursunoğlu', 'https://www.castmedya.net/projeler/arsiv/gulbeyaz/'),
  ('gulbeyaz', 'tvmaze-137537', 'Nejat İşler', 'actor', 'Kadir Demiroğlu', 'https://www.castmedya.net/projeler/arsiv/gulbeyaz/'),
  ('gulbeyaz', 'tvmaze-365002', 'Meral Çetinkaya', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/gulbeyaz/'),
  ('gulbeyaz', 'publisher-kamran-usluer', 'Kamran Usluer', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/gulbeyaz/'),
  ('gulbeyaz', 'tvmaze-110856', 'Mine Tugay', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/gulbeyaz/'),
  ('gulbeyaz', 'publisher-kazim-koyuncu', 'Kâzım Koyuncu', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/gulbeyaz/'),
  ('gulbeyaz', 'publisher-ozer-kiziltan', 'Özer Kızıltan', 'director', NULL, 'https://www.castmedya.net/projeler/arsiv/gulbeyaz/'),
  ('gulbeyaz', 'publisher-baris-erdogan', 'Barış Erdoğan', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/gulbeyaz/'),
  ('gulbeyaz', 'publisher-cem-gorgec', 'Cem Görgeç', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/gulbeyaz/'),
  ('gulbeyaz', 'publisher-cenk-bogatur', 'Cenk Boğatur', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/gulbeyaz/'),
  ('gulbeyaz', 'publisher-meric-demiray', 'Meriç Demiray', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/gulbeyaz/'),
  ('esir-sehrin-insanlari', 'tvmaze-139008', 'Mehmet Aslantuğ', 'actor', 'Kamil Bey', 'https://www.onkajans.com/tv-dizileri'),
  ('esir-sehrin-insanlari', 'publisher-arzum-onan', 'Arzum Onan', 'actor', 'Nermin', 'https://www.onkajans.com/tv-dizileri'),
  ('esir-sehrin-insanlari', 'tvmaze-310365', 'Nihat Nikerel', 'actor', NULL, 'https://www.onkajans.com/tv-dizileri'),
  ('esir-sehrin-insanlari', 'publisher-kenan-isik', 'Kenan Işık', 'actor', NULL, 'https://www.onkajans.com/tv-dizileri'),
  ('esir-sehrin-insanlari', 'publisher-aytac-yorukaslan', 'Aytaç Yörükaslan', 'actor', NULL, 'https://www.onkajans.com/tv-dizileri'),
  ('esir-sehrin-insanlari', 'publisher-sevda-ferdag', 'Sevda Ferdağ', 'actor', NULL, 'https://www.onkajans.com/tv-dizileri'),
  ('esir-sehrin-insanlari', 'publisher-ahmet-yenilmez', 'Ahmet Yenilmez', 'actor', 'Zekeriya', 'https://www.onkajans.com/tv-dizileri'),
  ('esir-sehrin-insanlari', 'tvmaze-137257', 'Hüseyin Avni Danyal', 'actor', 'Ramiz', 'https://www.onkajans.com/tv-dizileri'),
  ('esir-sehrin-insanlari', 'publisher-cafer-ozgul', 'Cafer Özgül', 'director', NULL, 'https://www.onkajans.com/tv-dizileri'),
  ('esir-sehrin-insanlari', 'pilot-ahmet-yurdakul', 'Ahmet Yurdakul', 'writer', NULL, 'https://www.onkajans.com/tv-dizileri'),
  ('seytan-ayrintida-gizlidir', 'tvmaze-133856', 'Çetin Tekindor', 'actor', 'Nevzat', 'https://www.kulefilm.com/%C5%9Feytan-ayr%C4%B1nt%C4%B1da-gizlidir-1'),
  ('seytan-ayrintida-gizlidir', 'tvmaze-137537', 'Nejat İşler', 'actor', 'Ali', 'https://www.kulefilm.com/%C5%9Feytan-ayr%C4%B1nt%C4%B1da-gizlidir-1'),
  ('seytan-ayrintida-gizlidir', 'publisher-kagan-daldal', 'Kağan Daldal', 'director', NULL, 'https://www.kulefilm.com/%C5%9Feytan-ayr%C4%B1nt%C4%B1da-gizlidir-1'),
  ('seytan-ayrintida-gizlidir', 'wikidata-q6082082', 'Cevdet Mercan', 'director', NULL, 'https://www.kulefilm.com/%C5%9Feytan-ayr%C4%B1nt%C4%B1da-gizlidir-1'),
  ('seytan-ayrintida-gizlidir', 'publisher-turgut-yasalar', 'Turgut Yasalar', 'writer', NULL, 'https://www.kulefilm.com/%C5%9Feytan-ayr%C4%B1nt%C4%B1da-gizlidir-1'),
  ('seytan-ayrintida-gizlidir', 'publisher-ahmet-umit', 'Ahmet Ümit', 'writer', NULL, 'https://www.kulefilm.com/%C5%9Feytan-ayr%C4%B1nt%C4%B1da-gizlidir-1')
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
