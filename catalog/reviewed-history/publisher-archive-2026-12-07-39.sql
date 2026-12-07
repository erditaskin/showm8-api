-- Show TV and Star TV drama series from the 2007 television season.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('ayrilik-2007', 'Ayrılık', 2007, 'Drama', 'drama', 'https://www.sinematurk.com/film/18949-ayrilik', 'https://com.com.tr/dizi/ayrilik', ARRAY[6], 'Show TV'),
  ('fedai', 'Fedai', 2007, 'Drama', 'drama', 'https://www.sinemalar.com/film/4569/fedai', 'https://dizitakvimi.com.tr/fedai', ARRAY[8], 'Star TV');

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
  ('ayrilik-2007', 'tvmaze-320746', 'Fadik Sevin Atasoy', 'actor', 'Aslı', 'https://www.sinematurk.com/film/18949-ayrilik'),
  ('ayrilik-2007', 'tvmaze-98613', 'Kenan Çoban', 'actor', 'Kerem', 'https://www.sinematurk.com/film/18949-ayrilik'),
  ('ayrilik-2007', 'publisher-oktay-aytekin', 'Oktay Aytekin', 'actor', 'Karakin Yanıkyan', 'https://www.sinematurk.com/film/18949-ayrilik'),
  ('ayrilik-2007', 'tvmaze-310376', 'Sönmez Atasoy', 'actor', 'Agah Reis', 'https://www.sinematurk.com/film/18949-ayrilik'),
  ('ayrilik-2007', 'publisher-gulseren-gurtunca', 'Gülseren Gürtunca', 'actor', 'Sylvia', 'https://www.sinematurk.com/film/18949-ayrilik'),
  ('ayrilik-2007', 'publisher-alpay-izbirak', 'Alpay İzbırak', 'actor', 'Ferruh Bey', 'https://www.sinematurk.com/film/18949-ayrilik'),
  ('ayrilik-2007', 'publisher-onur-san', 'Onur Şan', 'actor', 'Asım', 'https://www.sinematurk.com/film/18949-ayrilik'),
  ('ayrilik-2007', 'publisher-kurtulus-sakiragaoglu', 'Kurtuluş Şakirağaoğlu', 'actor', 'Artin', 'https://www.sinematurk.com/film/18949-ayrilik'),
  ('ayrilik-2007', 'tvmaze-154210', 'İpek Tenolcay', 'actor', 'Merve', 'https://www.sinematurk.com/film/18949-ayrilik'),
  ('ayrilik-2007', 'publisher-nihan-asli-elmas', 'Nihan Aslı Elmas', 'actor', 'Yeliz', 'https://www.sinematurk.com/film/18949-ayrilik'),
  ('ayrilik-2007', 'publisher-hidayet-erdinc', 'Hidayet Erdinç', 'actor', 'Beşir', 'https://www.sinematurk.com/film/18949-ayrilik'),
  ('ayrilik-2007', 'publisher-ozan-okay', 'Ozan Okay', 'actor', NULL, 'https://www.sinematurk.com/film/18949-ayrilik'),
  ('ayrilik-2007', 'tvmaze-399930', 'Esra Ruşan', 'actor', 'Ela', 'https://www.sinematurk.com/film/18949-ayrilik'),
  ('ayrilik-2007', 'publisher-muge-wober', 'Müge Wöber', 'actor', 'Vildan', 'https://www.sinematurk.com/film/18949-ayrilik'),
  ('ayrilik-2007', 'publisher-ozer-tunca', 'Özer Tunca', 'actor', 'Aşan', 'https://www.sinematurk.com/film/18949-ayrilik'),
  ('ayrilik-2007', 'publisher-okan-kara', 'Okan Kara', 'actor', NULL, 'https://www.sinematurk.com/film/18949-ayrilik'),
  ('ayrilik-2007', 'publisher-halil-kures', 'Halil Küreş', 'actor', 'Binbaşı', 'https://www.sinematurk.com/film/18949-ayrilik'),
  ('ayrilik-2007', 'tvmaze-160258', 'Deniz Bolışık', 'actor', 'Meryem', 'https://www.sinematurk.com/film/18949-ayrilik'),
  ('ayrilik-2007', 'publisher-gokhan-celebi', 'Gökhan Çelebi', 'actor', 'Christophe Yanıkyan', 'https://www.sinematurk.com/film/18949-ayrilik'),
  ('ayrilik-2007', 'publisher-tarik-koksal', 'Tarık Köksal', 'actor', 'Sarkis Berberyan', 'https://www.sinematurk.com/film/18949-ayrilik'),
  ('ayrilik-2007', 'publisher-zeynep-aktug', 'Zeynep Aktuğ', 'actor', 'Tuğçe', 'https://www.sinematurk.com/film/18949-ayrilik'),
  ('ayrilik-2007', 'tvmaze-152104', 'Erkan Avcı', 'actor', 'Yunus', 'https://www.sinematurk.com/film/18949-ayrilik'),
  ('ayrilik-2007', 'publisher-ferit-yuksek', 'Ferit Yüksek', 'actor', 'Kemal', 'https://www.sinematurk.com/film/18949-ayrilik'),
  ('ayrilik-2007', 'pilot-zubeyr-sasmaz', 'Zübeyr Şaşmaz', 'director', NULL, 'https://www.sinematurk.com/film/18949-ayrilik'),
  ('ayrilik-2007', 'tvmaze-310376', 'Sönmez Atasoy', 'writer', NULL, 'https://www.sinematurk.com/film/18949-ayrilik'),
  ('ayrilik-2007', 'pilot-raci-sasmaz', 'Raci Şaşmaz', 'writer', NULL, 'https://www.sinematurk.com/film/18949-ayrilik'),
  ('ayrilik-2007', 'publisher-cuneyt-aysan', 'Cüneyt Aysan', 'writer', NULL, 'https://www.sinematurk.com/film/18949-ayrilik'),
  ('ayrilik-2007', 'publisher-ahmet-turgut', 'Ahmet Turgut', 'writer', NULL, 'https://www.sinematurk.com/film/18949-ayrilik'),
  ('fedai', 'publisher-seda-sayan', 'Seda Sayan', 'actor', 'Yıldız Akar', 'https://www.sinemalar.com/film/4569/fedai'),
  ('fedai', 'tvmaze-209332', 'Tamer Karadağlı', 'actor', 'Emin Bora', 'https://www.sinemalar.com/film/4569/fedai'),
  ('fedai', 'publisher-metin-belgin', 'Metin Belgin', 'actor', 'Aziz Hamza', 'https://www.sinemalar.com/film/4569/fedai'),
  ('fedai', 'tvmaze-135997', 'Nurşim Demir', 'actor', 'Şerife', 'https://www.sinemalar.com/film/4569/fedai'),
  ('fedai', 'publisher-ali-catalbas', 'Ali Çatalbaş', 'actor', 'Bekir', 'https://www.sinemalar.com/film/4569/fedai'),
  ('fedai', 'publisher-ali-karagoz', 'Ali Karagöz', 'actor', NULL, 'https://www.sinemalar.com/film/4569/fedai'),
  ('fedai', 'publisher-atilla-yigit', 'Atilla Yiğit', 'actor', 'İsmail', 'https://www.sinemalar.com/film/4569/fedai'),
  ('fedai', 'tvmaze-185340', 'Mutlu Güney', 'actor', 'Hüzzam Ahmet', 'https://www.sinemalar.com/film/4569/fedai'),
  ('fedai', 'publisher-enginay-gultekin', 'Enginay Gültekin', 'actor', NULL, 'https://www.sinemalar.com/film/4569/fedai'),
  ('fedai', 'tvmaze-136942', 'Selen Uçer', 'actor', 'Gülşen', 'https://www.sinemalar.com/film/4569/fedai'),
  ('fedai', 'publisher-seyda-sasmaz', 'Şeyda Şaşmaz', 'actor', 'Nazlı', 'https://www.sinemalar.com/film/4569/fedai'),
  ('fedai', 'tvmaze-134645', 'Güliz Gençoğlu', 'actor', NULL, 'https://www.sinemalar.com/film/4569/fedai'),
  ('fedai', 'publisher-ipek-tanriyar', 'İpek Tanrıyar', 'actor', NULL, 'https://www.sinemalar.com/film/4569/fedai'),
  ('fedai', 'publisher-guzide-balci', 'Güzide Balcı', 'director', NULL, 'https://www.sinemalar.com/film/4569/fedai'),
  ('fedai', 'wikidata-q3306251', 'Meral Okay', 'writer', NULL, 'https://www.sinemalar.com/film/4569/fedai'),
  ('fedai', 'publisher-murat-koca', 'Murat Koca', 'writer', NULL, 'https://www.sinemalar.com/film/4569/fedai')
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
