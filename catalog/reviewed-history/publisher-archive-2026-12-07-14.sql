-- Turkish series verified against the TRT archive and contemporaneous broadcast sources.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('karanlikta-kosanlar', 'Karanlıkta Koşanlar', 2001, 'Suç', 'crime', 'https://www.youtube.com/watch?v=afS4Jdvv8N0', 'https://www.youtube.com/watch?v=afS4Jdvv8N0', ARRAY[10], 'TRT 1'),
  ('iz-pesinde', 'İz Peşinde', 1990, 'Suç', 'crime', 'https://www.youtube.com/watch?v=L2UuaywjZfE', 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/10/4/4', ARRAY[10,13], 'TRT 1'),
  ('kucuk-dunya', 'Küçük Dünya', 1990, 'Drama', 'drama', 'https://files.surkav.org.tr/2/197.pdf#page=221', 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/8/30/4', ARRAY[4], 'TRT 1');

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
       (number + coalesce((SELECT sum(size) FROM unnest(season_sizes[1:season-1]) AS size), 0)) || '. Bölüm'
FROM reviewed_series CROSS JOIN LATERAL generate_subscripts(season_sizes, 1) AS season
CROSS JOIN LATERAL generate_series(1, season_sizes[season]) AS number
ON CONFLICT DO NOTHING;

WITH reviewed(slug, id, name, kind, character, credit_source) AS (
VALUES
  ('karanlikta-kosanlar', 'tvmaze-166270', 'Uğur Yücel', 'actor', NULL, 'https://www.youtube.com/watch?v=afS4Jdvv8N0'),
  ('karanlikta-kosanlar', 'tvmaze-57309', 'Haluk Bilginer', 'actor', NULL, 'https://www.youtube.com/watch?v=afS4Jdvv8N0'),
  ('karanlikta-kosanlar', 'publisher-altan-karindas', 'Altan Karındaş', 'actor', NULL, 'https://www.youtube.com/watch?v=afS4Jdvv8N0'),
  ('karanlikta-kosanlar', 'publisher-ergun-koknar', 'Ergun Köknar', 'actor', NULL, 'https://www.youtube.com/watch?v=afS4Jdvv8N0'),
  ('karanlikta-kosanlar', 'tvmaze-152912', 'Devin Özgür Çınar', 'actor', NULL, 'https://www.youtube.com/watch?v=afS4Jdvv8N0'),
  ('karanlikta-kosanlar', 'publisher-parkan-ozturan', 'Parkan Özturan', 'actor', NULL, 'https://www.youtube.com/watch?v=afS4Jdvv8N0'),
  ('karanlikta-kosanlar', 'publisher-levend-yilmaz', 'Levend Yılmaz', 'actor', NULL, 'https://www.youtube.com/watch?v=afS4Jdvv8N0'),
  ('karanlikta-kosanlar', 'tvmaze-101019', 'Yiğit Özşener', 'actor', NULL, 'https://www.youtube.com/watch?v=afS4Jdvv8N0'),
  ('karanlikta-kosanlar', 'tvmaze-138678', 'Bülent İnal', 'actor', NULL, 'https://www.youtube.com/watch?v=afS4Jdvv8N0'),
  ('karanlikta-kosanlar', 'tvmaze-139158', 'Sinan Albayrak', 'actor', NULL, 'https://www.youtube.com/watch?v=afS4Jdvv8N0'),
  ('karanlikta-kosanlar', 'publisher-levent-yilmaz', 'Levent Yılmaz', 'actor', NULL, 'https://www.youtube.com/watch?v=afS4Jdvv8N0'),
  ('karanlikta-kosanlar', 'tvmaze-134658', 'Köksal Engür', 'actor', NULL, 'https://www.youtube.com/watch?v=afS4Jdvv8N0'),
  ('karanlikta-kosanlar', 'tvmaze-166270', 'Uğur Yücel', 'director', NULL, 'https://www.youtube.com/watch?v=afS4Jdvv8N0'),
  ('karanlikta-kosanlar', 'tvmaze-166270', 'Uğur Yücel', 'writer', NULL, 'https://www.youtube.com/watch?v=afS4Jdvv8N0'),
  ('karanlikta-kosanlar', 'publisher-ahmet-umit', 'Ahmet Ümit', 'writer', NULL, 'https://www.youtube.com/watch?v=afS4Jdvv8N0'),
  ('iz-pesinde', 'tvmaze-139008', 'Mehmet Aslantuğ', 'actor', NULL, 'https://www.youtube.com/watch?v=L2UuaywjZfE'),
  ('iz-pesinde', 'publisher-erol-tas', 'Erol Taş', 'actor', NULL, 'https://www.youtube.com/watch?v=L2UuaywjZfE'),
  ('iz-pesinde', 'publisher-gulen-karaman', 'Gülen Karaman', 'actor', NULL, 'https://www.youtube.com/watch?v=L2UuaywjZfE'),
  ('iz-pesinde', 'publisher-osman-yagmurdereli', 'Osman Yağmurdereli', 'actor', NULL, 'https://www.youtube.com/watch?v=L2UuaywjZfE'),
  ('iz-pesinde', 'publisher-serdar-bostanci', 'Serdar Bostancı', 'actor', NULL, 'https://www.youtube.com/watch?v=L2UuaywjZfE'),
  ('iz-pesinde', 'publisher-bensu-orhunoz', 'Bensu Orhunöz', 'actor', NULL, 'https://www.youtube.com/watch?v=L2UuaywjZfE'),
  ('iz-pesinde', 'publisher-orsel-sonat', 'Orsel Sonat', 'actor', NULL, 'https://www.youtube.com/watch?v=L2UuaywjZfE'),
  ('iz-pesinde', 'publisher-isik-aras', 'Işık Aras', 'actor', NULL, 'https://www.youtube.com/watch?v=L2UuaywjZfE'),
  ('iz-pesinde', 'publisher-munir-akca', 'Münir Akça', 'actor', NULL, 'https://www.youtube.com/watch?v=L2UuaywjZfE'),
  ('iz-pesinde', 'publisher-selma-tarcan', 'Selma Tarcan', 'actor', NULL, 'https://www.youtube.com/watch?v=L2UuaywjZfE'),
  ('iz-pesinde', 'publisher-serap-akincioglu', 'Serap Akıncıoğlu', 'actor', NULL, 'https://www.youtube.com/watch?v=L2UuaywjZfE'),
  ('iz-pesinde', 'publisher-ozden-ozgurdal', 'Özden Özgürdal', 'actor', NULL, 'https://www.youtube.com/watch?v=L2UuaywjZfE'),
  ('iz-pesinde', 'publisher-belgin-guven', 'Belgin Güven', 'actor', NULL, 'https://www.youtube.com/watch?v=L2UuaywjZfE'),
  ('iz-pesinde', 'publisher-umran-inceoglu', 'Ümran İnceoğlu', 'actor', NULL, 'https://www.youtube.com/watch?v=L2UuaywjZfE'),
  ('iz-pesinde', 'publisher-dogan-aybay', 'Doğan Aybay', 'actor', NULL, 'https://www.youtube.com/watch?v=L2UuaywjZfE'),
  ('iz-pesinde', 'tvmaze-138789', 'Ece Uslu', 'actor', NULL, 'https://www.youtube.com/watch?v=L2UuaywjZfE'),
  ('iz-pesinde', 'publisher-ceyda-tokcuoglu', 'Ceyda Tokçuoğlu', 'actor', NULL, 'https://www.youtube.com/watch?v=L2UuaywjZfE'),
  ('iz-pesinde', 'publisher-ugur-tasdemir', 'Uğur Taşdemir', 'actor', NULL, 'https://www.youtube.com/watch?v=L2UuaywjZfE'),
  ('iz-pesinde', 'publisher-nihat-oktay', 'Nihat Oktay', 'actor', NULL, 'https://www.youtube.com/watch?v=L2UuaywjZfE'),
  ('iz-pesinde', 'tvmaze-137082', 'Bahtiyar Engin', 'actor', NULL, 'https://www.youtube.com/watch?v=L2UuaywjZfE'),
  ('iz-pesinde', 'publisher-ali-yayli', 'Ali Yaylı', 'actor', NULL, 'https://www.youtube.com/watch?v=L2UuaywjZfE'),
  ('iz-pesinde', 'publisher-dilaver-uyanik', 'Dilaver Uyanık', 'actor', NULL, 'https://www.youtube.com/watch?v=L2UuaywjZfE'),
  ('iz-pesinde', 'publisher-duygu-ankara', 'Duygu Ankara', 'actor', NULL, 'https://www.youtube.com/watch?v=L2UuaywjZfE'),
  ('iz-pesinde', 'publisher-pelin-kormukcu', 'Pelin Körmükçü', 'actor', NULL, 'https://www.youtube.com/watch?v=L2UuaywjZfE'),
  ('iz-pesinde', 'publisher-nilgun-belgun', 'Nilgün Belgün', 'actor', NULL, 'https://www.youtube.com/watch?v=L2UuaywjZfE'),
  ('iz-pesinde', 'tvmaze-181212', 'Salih Kalyon', 'actor', NULL, 'https://www.youtube.com/watch?v=L2UuaywjZfE'),
  ('iz-pesinde', 'publisher-ali-tutal', 'Ali Tutal', 'actor', NULL, 'https://www.youtube.com/watch?v=L2UuaywjZfE'),
  ('iz-pesinde', 'tvmaze-134855', 'Şoray Uzun', 'actor', NULL, 'https://www.youtube.com/watch?v=L2UuaywjZfE'),
  ('iz-pesinde', 'publisher-huseyin-karakas', 'Hüseyin Karakaş', 'director', NULL, 'https://www.youtube.com/watch?v=L2UuaywjZfE'),
  ('iz-pesinde', 'publisher-avni-ozgurel', 'Avni Özgürel', 'writer', NULL, 'https://www.youtube.com/watch?v=L2UuaywjZfE'),
  ('kucuk-dunya', 'publisher-alev-baymur', 'Alev Baymur', 'actor', 'Nur', 'https://files.surkav.org.tr/2/197.pdf#page=221'),
  ('kucuk-dunya', 'tvmaze-138431', 'Ege Aydan', 'actor', 'Murat', 'https://files.surkav.org.tr/2/197.pdf#page=221'),
  ('kucuk-dunya', 'publisher-adsiz-karaduman', 'Adsız Karaduman', 'actor', 'Ferit', 'https://files.surkav.org.tr/2/197.pdf#page=221'),
  ('kucuk-dunya', 'pilot-osman-sinav', 'Osman Sınav', 'director', NULL, 'https://files.surkav.org.tr/2/197.pdf#page=221'),
  ('kucuk-dunya', 'publisher-emine-isinsu', 'Emine Işınsu', 'writer', NULL, 'https://files.surkav.org.tr/2/197.pdf#page=221'),
  ('kucuk-dunya', 'publisher-salih-diriklik', 'Salih Diriklik', 'writer', NULL, 'https://files.surkav.org.tr/2/197.pdf#page=221'),
  ('kucuk-dunya', 'publisher-tangul-sinav', 'Tangül Sınav', 'writer', NULL, 'https://files.surkav.org.tr/2/197.pdf#page=221')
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
