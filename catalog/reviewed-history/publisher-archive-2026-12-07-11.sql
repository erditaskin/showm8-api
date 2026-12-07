-- Turkish series verified against the Kanal D and D Media archives.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('sil-bastan-2004', 'Sil Baştan', 2004, 'Drama', 'drama', 'https://www.sinematurk.com/film/50903-sil-bastan', 'https://www.kanald.com.tr/sil-bastan/bolumler/sil-bastan-ilk-bolum', ARRAY[19], 'Kanal D'),
  ('dayi', 'Dayı', 2004, 'Komedi', 'comedy', 'https://sineevren.com/film/8593-dayi', 'https://www.d-media.com.tr/diziler/arsiv/dayi', ARRAY[9], 'Kanal D'),
  ('ilk-ask-1997', 'İlk Aşk', 1997, 'Drama', 'drama', 'https://www.sinemalar.com/film/8546/ilk-ask', 'https://www.kanald.com.tr/ilk-ask/bolumler/', ARRAY[13], 'Kanal D'),
  ('bizim-aile-1996', 'Bizim Aile', 1996, 'Komedi', 'comedy', 'https://sinemaz.com/dizi/bizim-aile', 'https://www.kanald.com.tr/bizim-aile/bolumler/bizim-aile-14-bolum', ARRAY[33], 'Kanal D');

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
  ('sil-bastan-2004', 'publisher-hale-soygazi', 'Hale Soygazi', 'actor', 'Gülizar', 'https://www.sinematurk.com/film/50903-sil-bastan'),
  ('sil-bastan-2004', 'publisher-ozlem-tekin', 'Özlem Tekin', 'actor', NULL, 'https://www.sinematurk.com/film/50903-sil-bastan'),
  ('sil-bastan-2004', 'tvmaze-137249', 'Ceyda Düvenci', 'actor', NULL, 'https://www.sinematurk.com/film/50903-sil-bastan'),
  ('sil-bastan-2004', 'publisher-gul-oguz', 'Gül Oğuz', 'director', NULL, 'https://www.sinematurk.com/film/50903-sil-bastan'),
  ('sil-bastan-2004', 'publisher-cuneyt-bolak', 'Cüneyt Bolak', 'writer', NULL, 'https://www.sinematurk.com/film/50903-sil-bastan'),
  ('sil-bastan-2004', 'publisher-nese-cehiz', 'Neşe Cehiz', 'writer', NULL, 'https://www.sinematurk.com/film/50903-sil-bastan'),
  ('sil-bastan-2004', 'publisher-nilgun-ones', 'Nilgün Öneş', 'writer', NULL, 'https://www.sinematurk.com/film/50903-sil-bastan'),
  ('sil-bastan-2004', 'publisher-sertac-ergin', 'Sertaç Ergin', 'writer', NULL, 'https://www.sinematurk.com/film/50903-sil-bastan'),
  ('sil-bastan-2004', 'publisher-pinar-ordu', 'Pınar Ordu', 'writer', NULL, 'https://www.sinematurk.com/film/50903-sil-bastan'),
  ('sil-bastan-2004', 'publisher-bilal-babaoglu', 'Bilal Babaoğlu', 'writer', NULL, 'https://www.sinematurk.com/film/50903-sil-bastan'),
  ('sil-bastan-2004', 'publisher-ayhan-sonyurek', 'Ayhan Sonyürek', 'writer', NULL, 'https://www.sinematurk.com/film/50903-sil-bastan'),
  ('dayi', 'tvmaze-136518', 'Selim Erdoğan', 'actor', 'Ali', 'https://sineevren.com/film/8593-dayi'),
  ('dayi', 'tvmaze-185834', 'Necmi Yapıcı', 'actor', 'Nuri', 'https://sineevren.com/film/8593-dayi'),
  ('dayi', 'tvmaze-137260', 'Asuman Dabak', 'actor', 'Nilgün', 'https://sineevren.com/film/8593-dayi'),
  ('dayi', 'tvmaze-152912', 'Devin Özgür Çınar', 'actor', 'Aylin', 'https://sineevren.com/film/8593-dayi'),
  ('dayi', 'tvmaze-137266', 'Ayşen Gruda', 'actor', 'Muazzez', 'https://sineevren.com/film/8593-dayi'),
  ('dayi', 'tvmaze-134658', 'Köksal Engür', 'actor', 'Binali', 'https://sineevren.com/film/8593-dayi'),
  ('dayi', 'publisher-ozgur-ozgulgun', 'Özgür Özgülgün', 'actor', 'Turgut', 'https://sineevren.com/film/8593-dayi'),
  ('dayi', 'tvmaze-394735', 'Ümit Çırak', 'actor', 'Yılmaz', 'https://sineevren.com/film/8593-dayi'),
  ('dayi', 'publisher-akasya-asilturkmen', 'Akasya Asıltürkmen', 'actor', 'Müge', 'https://sineevren.com/film/8593-dayi'),
  ('dayi', 'publisher-kemal-okur', 'Kemal Okur', 'actor', 'Cevdet', 'https://sineevren.com/film/8593-dayi'),
  ('dayi', 'tvmaze-134879', 'Ceren Moray', 'actor', 'Simge', 'https://sineevren.com/film/8593-dayi'),
  ('dayi', 'tvmaze-134856', 'Begüm Öner', 'actor', 'Özge', 'https://sineevren.com/film/8593-dayi'),
  ('dayi', 'tvmaze-152903', 'Özge Özberk', 'actor', 'Ceyda', 'https://sineevren.com/film/8593-dayi'),
  ('dayi', 'tvmaze-464896', 'Buket Dereoğlu', 'actor', NULL, 'https://sineevren.com/film/8593-dayi'),
  ('dayi', 'publisher-tayfun-guneyer', 'Tayfun Güneyer', 'director', NULL, 'https://sineevren.com/film/8593-dayi'),
  ('dayi', 'publisher-tayfun-guneyer', 'Tayfun Güneyer', 'writer', NULL, 'https://sineevren.com/film/8593-dayi'),
  ('ilk-ask-1997', 'tvmaze-349594', 'Cem Kurtoğlu', 'actor', NULL, 'https://www.sinemalar.com/film/8546/ilk-ask'),
  ('ilk-ask-1997', 'tvmaze-137249', 'Ceyda Düvenci', 'actor', NULL, 'https://www.sinemalar.com/film/8546/ilk-ask'),
  ('ilk-ask-1997', 'tvmaze-182063', 'Levent Özdilek', 'actor', NULL, 'https://www.sinemalar.com/film/8546/ilk-ask'),
  ('ilk-ask-1997', 'publisher-yalcin-dumer', 'Yalçın Dümer', 'actor', NULL, 'https://www.sinemalar.com/film/8546/ilk-ask'),
  ('ilk-ask-1997', 'publisher-muge-oruckaptan', 'Müge Oruçkaptan', 'actor', NULL, 'https://www.sinemalar.com/film/8546/ilk-ask'),
  ('ilk-ask-1997', 'publisher-colpan-ilhan', 'Çolpan İlhan', 'actor', NULL, 'https://www.sinemalar.com/film/8546/ilk-ask'),
  ('ilk-ask-1997', 'publisher-ediz-hun', 'Ediz Hun', 'actor', NULL, 'https://www.sinemalar.com/film/8546/ilk-ask'),
  ('ilk-ask-1997', 'publisher-berna-lacin', 'Berna Laçin', 'actor', NULL, 'https://www.sinemalar.com/film/8546/ilk-ask'),
  ('ilk-ask-1997', 'tvmaze-138230', 'Şencan Güleryüz', 'actor', NULL, 'https://www.sinemalar.com/film/8546/ilk-ask'),
  ('ilk-ask-1997', 'publisher-cenk-sozeri', 'Cenk Sözeri', 'actor', NULL, 'https://www.sinemalar.com/film/8546/ilk-ask'),
  ('ilk-ask-1997', 'publisher-osman-f-seden', 'Osman F. Seden', 'director', NULL, 'https://www.sinemalar.com/film/8546/ilk-ask'),
  ('ilk-ask-1997', 'publisher-naci-celik-berksoy', 'Naci Çelik Berksoy', 'director', NULL, 'https://www.sinemalar.com/film/8546/ilk-ask'),
  ('ilk-ask-1997', 'publisher-osman-f-seden', 'Osman F. Seden', 'writer', NULL, 'https://www.sinemalar.com/film/8546/ilk-ask'),
  ('bizim-aile-1996', 'tvmaze-454031', 'Mine Çayıroğlu', 'actor', 'Zeynep', 'https://sinemaz.com/dizi/bizim-aile'),
  ('bizim-aile-1996', 'tvmaze-98609', 'Serpil Tamur', 'actor', NULL, 'https://sinemaz.com/dizi/bizim-aile'),
  ('bizim-aile-1996', 'publisher-mehmet-cerezcioglu', 'Mehmet Çerezcioğlu', 'actor', 'Asım', 'https://sinemaz.com/dizi/bizim-aile'),
  ('bizim-aile-1996', 'tvmaze-361272', 'Devrim Nas', 'actor', 'Kaya', 'https://sinemaz.com/dizi/bizim-aile'),
  ('bizim-aile-1996', 'tvmaze-210485', 'Aybanu Aykut', 'actor', NULL, 'https://sinemaz.com/dizi/bizim-aile'),
  ('bizim-aile-1996', 'publisher-kaya-akkaya', 'Kaya Akkaya', 'actor', 'Kerim', 'https://sinemaz.com/dizi/bizim-aile'),
  ('bizim-aile-1996', 'tvmaze-101026', 'Sarp Akkaya', 'actor', 'Selim', 'https://sinemaz.com/dizi/bizim-aile'),
  ('bizim-aile-1996', 'tvmaze-351408', 'Toprak Sergen', 'actor', 'Murat', 'https://sinemaz.com/dizi/bizim-aile'),
  ('bizim-aile-1996', 'publisher-kerim-afsar', 'Kerim Afşar', 'actor', 'Metin', 'https://sinemaz.com/dizi/bizim-aile'),
  ('bizim-aile-1996', 'tvmaze-137635', 'Nazan Kesal', 'actor', NULL, 'https://sinemaz.com/dizi/bizim-aile'),
  ('bizim-aile-1996', 'tvmaze-190320', 'Civan Canova', 'actor', 'Ataç', 'https://sinemaz.com/dizi/bizim-aile'),
  ('bizim-aile-1996', 'publisher-ergun-koknar', 'Ergun Köknar', 'actor', 'Sadık', 'https://sinemaz.com/dizi/bizim-aile'),
  ('bizim-aile-1996', 'tvmaze-209343', 'Ferdi Akarnur', 'actor', 'Lütfü', 'https://sinemaz.com/dizi/bizim-aile'),
  ('bizim-aile-1996', 'publisher-kartal-tibet', 'Kartal Tibet', 'director', NULL, 'https://sinemaz.com/dizi/bizim-aile'),
  ('bizim-aile-1996', 'tvmaze-190320', 'Civan Canova', 'writer', NULL, 'https://sinemaz.com/dizi/bizim-aile')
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
