-- Show TV and Star TV titles from the autumn 2007 schedule.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('fikrimin-ince-gulu', 'Fikrimin İnce Gülü', 2007, 'Drama', 'drama', 'https://www.sinematurk.com/film/19941-fikrimin-ince-gulu/', 'https://www.youtube.com/watch?v=HQnfpec159U', ARRAY[8], 'Show TV'),
  ('sevgili-dunurum', 'Sevgili Dünürüm', 2007, 'Komedi', 'comedy', 'https://www.magazinturkiye.com/dizi/sevgili-dunurum-116', 'https://www.beyazperde.com/diziler/dizi-9899/sezon-19926/', ARRAY[21], 'Star TV');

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
  ('fikrimin-ince-gulu', 'publisher-kenan-isik', 'Kenan Işık', 'actor', 'Mehmet Ali', 'https://www.sinematurk.com/film/19941-fikrimin-ince-gulu/'),
  ('fikrimin-ince-gulu', 'tvmaze-130946', 'Aydan Şener', 'actor', 'Zehra', 'https://www.sinematurk.com/film/19941-fikrimin-ince-gulu/'),
  ('fikrimin-ince-gulu', 'tvmaze-134822', 'Ahmet Kural', 'actor', 'Ali', 'https://www.sinematurk.com/film/19941-fikrimin-ince-gulu/'),
  ('fikrimin-ince-gulu', 'tvmaze-187641', 'Turgay Tanülkü', 'actor', 'Hüseyin', 'https://www.sinematurk.com/film/19941-fikrimin-ince-gulu/'),
  ('fikrimin-ince-gulu', 'tvmaze-134333', 'Başak Parlak', 'actor', 'Gülendam', 'https://www.sinematurk.com/film/19941-fikrimin-ince-gulu/'),
  ('fikrimin-ince-gulu', 'tvmaze-136753', 'Ayşenil Şamlıoğlu', 'actor', 'Arife', 'https://www.sinematurk.com/film/19941-fikrimin-ince-gulu/'),
  ('fikrimin-ince-gulu', 'tvmaze-466624', 'Yavuz Sepetçi', 'actor', 'Cüneyt', 'https://www.sinematurk.com/film/19941-fikrimin-ince-gulu/'),
  ('fikrimin-ince-gulu', 'tvmaze-248889', 'Sezgi Mengi', 'actor', 'Özgür Demir', 'https://www.sinematurk.com/film/19941-fikrimin-ince-gulu/'),
  ('fikrimin-ince-gulu', 'publisher-elvan-boran', 'Elvan Boran', 'actor', 'Bahar', 'https://www.sinematurk.com/film/19941-fikrimin-ince-gulu/'),
  ('fikrimin-ince-gulu', 'publisher-ayse-samlioglu', 'Ayşe Şamlıoğlu', 'actor', NULL, 'https://www.sinematurk.com/film/19941-fikrimin-ince-gulu/'),
  ('fikrimin-ince-gulu', 'publisher-yasemin-balik', 'Yasemin Balık', 'actor', NULL, 'https://www.sinematurk.com/film/19941-fikrimin-ince-gulu/'),
  ('fikrimin-ince-gulu', 'tvmaze-134337', 'Mehmet Esen', 'actor', NULL, 'https://www.sinematurk.com/film/19941-fikrimin-ince-gulu/'),
  ('fikrimin-ince-gulu', 'tvmaze-139417', 'Funda İlhan', 'actor', NULL, 'https://www.sinematurk.com/film/19941-fikrimin-ince-gulu/'),
  ('fikrimin-ince-gulu', 'wikidata-q108783107', 'Merve Girgin', 'director', NULL, 'https://www.sinematurk.com/film/19941-fikrimin-ince-gulu/'),
  ('fikrimin-ince-gulu', 'publisher-meric-demiray', 'Meriç Demiray', 'director', NULL, 'https://www.sinematurk.com/film/19941-fikrimin-ince-gulu/'),
  ('fikrimin-ince-gulu', 'publisher-aysin-akbulut', 'Ayşin Akbulut', 'writer', NULL, 'https://www.sinematurk.com/film/19941-fikrimin-ince-gulu/'),
  ('fikrimin-ince-gulu', 'publisher-cem-gorgec', 'Cem Görgeç', 'writer', NULL, 'https://www.sinematurk.com/film/19941-fikrimin-ince-gulu/'),
  ('fikrimin-ince-gulu', 'publisher-meric-demiray', 'Meriç Demiray', 'writer', NULL, 'https://www.sinematurk.com/film/19941-fikrimin-ince-gulu/'),
  ('sevgili-dunurum', 'tvmaze-57309', 'Haluk Bilginer', 'actor', 'Ahmet Muhtar', 'https://www.magazinturkiye.com/dizi/sevgili-dunurum-116'),
  ('sevgili-dunurum', 'tvmaze-135388', 'Sumru Yavrucuk', 'actor', 'Yıldız Gemici', 'https://www.magazinturkiye.com/dizi/sevgili-dunurum-116'),
  ('sevgili-dunurum', 'tvmaze-501899', 'Nevra Serezli', 'actor', 'Güneş Tüfekçibaşı', 'https://www.magazinturkiye.com/dizi/sevgili-dunurum-116'),
  ('sevgili-dunurum', 'tvmaze-138383', 'Rojda Demirer', 'actor', 'Ayperi Gemici', 'https://www.magazinturkiye.com/dizi/sevgili-dunurum-116'),
  ('sevgili-dunurum', 'tvmaze-136606', 'Engin Altan Düzyatan', 'actor', 'Murat Muhtar', 'https://www.magazinturkiye.com/dizi/sevgili-dunurum-116'),
  ('sevgili-dunurum', 'tvmaze-134654', 'Cengiz Bozkurt', 'actor', 'Osman Satılmış', 'https://www.magazinturkiye.com/dizi/sevgili-dunurum-116'),
  ('sevgili-dunurum', 'publisher-halil-sezai-paracikoglu', 'Halil Sezai Paracıkoğlu', 'actor', 'Cem Tüfekçibaşı', 'https://www.magazinturkiye.com/dizi/sevgili-dunurum-116'),
  ('sevgili-dunurum', 'publisher-mahmut-gokgoz', 'Mahmut Gökgöz', 'actor', 'Akın Hoca', 'https://www.magazinturkiye.com/dizi/sevgili-dunurum-116'),
  ('sevgili-dunurum', 'publisher-ali-sirmen', 'Ali Sirmen', 'actor', 'Ziya Amca', 'https://www.magazinturkiye.com/dizi/sevgili-dunurum-116'),
  ('sevgili-dunurum', 'publisher-eylem-senkal', 'Eylem Şenkal', 'actor', 'Gülbin', 'https://www.magazinturkiye.com/dizi/sevgili-dunurum-116'),
  ('sevgili-dunurum', 'tvmaze-136611', 'Didem Balçın', 'actor', 'Didem Tüfekçibaşı', 'https://www.magazinturkiye.com/dizi/sevgili-dunurum-116'),
  ('sevgili-dunurum', 'publisher-arzu-os', 'Arzu Oş', 'actor', 'Defne', 'https://www.magazinturkiye.com/dizi/sevgili-dunurum-116'),
  ('sevgili-dunurum', 'publisher-sedef-sahin', 'Sedef Şahin', 'actor', 'Mine Gemici', 'https://www.magazinturkiye.com/dizi/sevgili-dunurum-116'),
  ('sevgili-dunurum', 'pilot-hakan-algul', 'Hakan Algül', 'director', NULL, 'https://www.magazinturkiye.com/dizi/sevgili-dunurum-116'),
  ('sevgili-dunurum', 'wikidata-q6087255', 'Mahinur Ergun', 'writer', NULL, 'https://www.magazinturkiye.com/dizi/sevgili-dunurum-116'),
  ('sevgili-dunurum', 'publisher-deniz-ergun', 'Deniz Ergun', 'writer', NULL, 'https://www.magazinturkiye.com/dizi/sevgili-dunurum-116')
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
