-- TRT serials documented in contemporary listings. Hayırlı Bir Konu originally aired in 1982.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('bir-gonul-perdesi', 'Bir Gönül Perdesi', 1985, 'Drama', 'drama', 'https://egazetetest.cumhuriyet.com.tr/katalog/192/1985/5/27/4', 'https://www.gastearsivi.com/gazete/milliyet2/1985-05-27/12', ARRAY[4], 'TRT 1'),
  ('hayirli-bir-konu', 'Hayırlı Bir Konu', 1982, 'Drama', 'drama', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1985/8/1/4', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1985/8/1/4', ARRAY[4], 'TRT 1');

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
  ('bir-gonul-perdesi', 'publisher-aysen-demirsoy', 'Ayşen Demirsoy', 'actor', 'Pervin', 'https://egazetetest.cumhuriyet.com.tr/katalog/192/1985/5/27/4'),
  ('bir-gonul-perdesi', 'publisher-mumtaz-sevinc', 'Mümtaz Sevinç', 'actor', 'Ekrem', 'https://egazetetest.cumhuriyet.com.tr/katalog/192/1985/5/27/4'),
  ('bir-gonul-perdesi', 'publisher-kadir-savun', 'Kadir Savun', 'actor', 'Rüstem', 'https://egazetetest.cumhuriyet.com.tr/katalog/192/1985/5/27/4'),
  ('bir-gonul-perdesi', 'publisher-sadettin-erbil', 'Sadettin Erbil', 'actor', 'Temenna Baba', 'https://egazetetest.cumhuriyet.com.tr/katalog/192/1985/5/27/4'),
  ('bir-gonul-perdesi', 'tvmaze-320861', 'Bedia Ener', 'actor', 'Dilruba', 'https://egazetetest.cumhuriyet.com.tr/katalog/192/1985/5/27/4'),
  ('bir-gonul-perdesi', 'publisher-muhip-arciman', 'Muhip Arcıman', 'actor', 'Paşa', 'https://egazetetest.cumhuriyet.com.tr/katalog/192/1985/5/27/4'),
  ('bir-gonul-perdesi', 'publisher-gul-gulgun', 'Gül Gülgün', 'actor', 'Seyyare', 'https://egazetetest.cumhuriyet.com.tr/katalog/192/1985/5/27/4'),
  ('bir-gonul-perdesi', 'publisher-atacan-arseven', 'Atacan Arseven', 'actor', 'Seyit', 'https://egazetetest.cumhuriyet.com.tr/katalog/192/1985/5/27/4'),
  ('bir-gonul-perdesi', 'publisher-ani-ipekkaya', 'Ani İpekkaya', 'actor', NULL, 'https://egazetetest.cumhuriyet.com.tr/katalog/192/1985/5/27/4'),
  ('bir-gonul-perdesi', 'publisher-renan-fosforoglu', 'Renan Fosforoğlu', 'actor', 'Müfit', 'https://egazetetest.cumhuriyet.com.tr/katalog/192/1985/5/27/4'),
  ('bir-gonul-perdesi', 'publisher-ekrem-dumer', 'Ekrem Dümer', 'actor', 'Halit', 'https://egazetetest.cumhuriyet.com.tr/katalog/192/1985/5/27/4'),
  ('bir-gonul-perdesi', 'tvmaze-321465', 'Metin Çekmez', 'actor', 'Ferruh', 'https://egazetetest.cumhuriyet.com.tr/katalog/192/1985/5/27/4'),
  ('bir-gonul-perdesi', 'publisher-emel-tumer', 'Emel Tümer', 'actor', 'Eleni', 'https://egazetetest.cumhuriyet.com.tr/katalog/192/1985/5/27/4'),
  ('bir-gonul-perdesi', 'publisher-aytac-yorukaslan', 'Aytaç Yörükaslan', 'actor', 'Tevfik', 'https://egazetetest.cumhuriyet.com.tr/katalog/192/1985/5/27/4'),
  ('bir-gonul-perdesi', 'publisher-necdet-yakin', 'Necdet Yakın', 'actor', 'Hüsrev', 'https://egazetetest.cumhuriyet.com.tr/katalog/192/1985/5/27/4'),
  ('bir-gonul-perdesi', 'publisher-ersun-kazancel', 'Ersun Kazançel', 'actor', NULL, 'https://egazetetest.cumhuriyet.com.tr/katalog/192/1985/5/27/4'),
  ('bir-gonul-perdesi', 'publisher-osman-gidisoglu', 'Osman Gidişoğlu', 'actor', NULL, 'https://egazetetest.cumhuriyet.com.tr/katalog/192/1985/5/27/4'),
  ('bir-gonul-perdesi', 'publisher-dincer-cekmez', 'Dinçer Çekmez', 'actor', 'Kopuk', 'https://egazetetest.cumhuriyet.com.tr/katalog/192/1985/5/27/4'),
  ('bir-gonul-perdesi', 'publisher-bilgen-bengu', 'Bilgen Bengü', 'actor', NULL, 'https://egazetetest.cumhuriyet.com.tr/katalog/192/1985/5/27/4'),
  ('bir-gonul-perdesi', 'publisher-mustafa-aslan', 'Mustafa Aslan', 'actor', NULL, 'https://egazetetest.cumhuriyet.com.tr/katalog/192/1985/5/27/4'),
  ('bir-gonul-perdesi', 'tvmaze-138443', 'Erol Aksoy', 'director', NULL, 'https://egazetetest.cumhuriyet.com.tr/katalog/192/1985/5/27/4'),
  ('bir-gonul-perdesi', 'tvmaze-138443', 'Erol Aksoy', 'writer', NULL, 'https://egazetetest.cumhuriyet.com.tr/katalog/192/1985/5/27/4'),
  ('hayirli-bir-konu', 'publisher-beyhan-saran', 'Beyhan Saran', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1985/8/1/4'),
  ('hayirli-bir-konu', 'publisher-ergun-ucucu', 'Ergun Uçucu', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1985/8/1/4'),
  ('hayirli-bir-konu', 'publisher-tulay-unluoglu', 'Tülay Ünlüoğlu', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1985/8/1/4'),
  ('hayirli-bir-konu', 'tvmaze-466626', 'Nuri Gökaşan', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1985/8/1/4'),
  ('hayirli-bir-konu', 'publisher-guven-culhaoglu', 'Güven Çulhaoğlu', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1985/8/1/4'),
  ('hayirli-bir-konu', 'publisher-adsiz-karaduman', 'Adsız Karaduman', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1985/8/1/4'),
  ('hayirli-bir-konu', 'publisher-ali-gul', 'Ali Gül', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1985/8/1/4'),
  ('hayirli-bir-konu', 'publisher-mujgan-aydin', 'Müjgân Aydın', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1985/8/1/4'),
  ('hayirli-bir-konu', 'publisher-ilhan-ersoy', 'İlhan Ersoy', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1985/8/1/4'),
  ('hayirli-bir-konu', 'publisher-muammer-ersoy', 'Muammer Ersoy', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1985/8/1/4'),
  ('hayirli-bir-konu', 'publisher-ilyas-aksu', 'İlyas Aksu', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1985/8/1/4'),
  ('hayirli-bir-konu', 'publisher-okan-uysaler', 'Okan Uysaler', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1985/8/1/4'),
  ('hayirli-bir-konu', 'publisher-yesim-muderrisoglu', 'Yeşim Müderrisoğlu', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1985/8/1/4')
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
