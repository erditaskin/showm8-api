-- Show TV archive review. Darbukatör Baryam uses the available eight-episode archive listing.
-- Director: https://sinematek.tv/wp-content/uploads/2015/01/Directors.pdf#page=120
-- Writer: https://www.senaristbir.org.tr/uyedetay/6037e871e5e6c
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('hangimiz-esek', 'Hangimiz Eşek', 1994, 'Komedi', 'comedy', 'https://egazete.cumhuriyet.com.tr/katalog/192/1994/10/2/17', 'https://yerlidizi.com.tr/dizi/hangimiz-esek-hangimiz-esek/', ARRAY[36], 'Show TV'),
  ('darbukator-baryam', 'Darbukatör Baryam', 1993, 'Komedi', 'comedy', 'https://www.sinematurk.com/film/18950-darbukatoer-baryam', 'https://www.change.org/p/show-tv-90-l%C4%B1-y%C4%B1llardaki-dizilerini-youtube-a-y%C3%BCklesin-showtv', ARRAY[8], 'Show TV');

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
  ('hangimiz-esek', 'publisher-yunus-bulbul', 'Yunus Bülbül', 'actor', 'Keko', 'https://egazete.cumhuriyet.com.tr/katalog/192/1994/10/2/17'),
  ('hangimiz-esek', 'publisher-atilla-yigit', 'Atilla Yiğit', 'actor', 'Eşeko / Haydar', 'https://egazete.cumhuriyet.com.tr/katalog/192/1994/10/2/17'),
  ('hangimiz-esek', 'publisher-sezer-guvenirgil', 'Sezer Güvenirgil', 'actor', 'Ayşe', 'https://egazete.cumhuriyet.com.tr/katalog/192/1994/10/2/17'),
  ('hangimiz-esek', 'publisher-kadir-savun', 'Kadir Savun', 'actor', 'Pamuk Dede', 'https://egazete.cumhuriyet.com.tr/katalog/192/1994/10/2/17'),
  ('hangimiz-esek', 'publisher-zafer-onen', 'Zafer Önen', 'actor', 'Doktor', 'https://egazete.cumhuriyet.com.tr/katalog/192/1994/10/2/17'),
  ('hangimiz-esek', 'publisher-erdinc-dincer', 'Erdinç Dinçer', 'actor', 'Aşçı', 'https://egazete.cumhuriyet.com.tr/katalog/192/1994/10/2/17'),
  ('hangimiz-esek', 'publisher-melahat-ozekit', 'Melahat Özekit', 'actor', 'Keko''nun kaynanası', 'https://egazete.cumhuriyet.com.tr/katalog/192/1994/10/2/17'),
  ('hangimiz-esek', 'publisher-ismet-erten', 'İsmet Erten', 'actor', 'Menajer', 'https://egazete.cumhuriyet.com.tr/katalog/192/1994/10/2/17'),
  ('hangimiz-esek', 'publisher-serpil-barlas', 'Serpil Barlas', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1994/10/2/17'),
  ('hangimiz-esek', 'publisher-nazan-ayas', 'Nazan Ayas', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1994/10/2/17'),
  ('hangimiz-esek', 'publisher-kazim-kartal', 'Kazım Kartal', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1994/10/2/17'),
  ('hangimiz-esek', 'publisher-hulya-tuglu', 'Hülya Tuğlu', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1994/10/2/17'),
  ('hangimiz-esek', 'publisher-arif-erkus', 'Arif Erkuş', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1994/10/2/17'),
  ('darbukator-baryam', 'publisher-mujdat-gezen', 'Müjdat Gezen', 'actor', 'Baryam', 'https://www.sinematurk.com/film/18950-darbukatoer-baryam'),
  ('darbukator-baryam', 'publisher-ahmet-basimoglu', 'Ahmet Başımoğlu', 'actor', NULL, 'https://www.sinematurk.com/film/18950-darbukatoer-baryam'),
  ('darbukator-baryam', 'publisher-yavuz-topoyan', 'Yavuz Topoyan', 'actor', NULL, 'https://www.sinematurk.com/film/18950-darbukatoer-baryam'),
  ('darbukator-baryam', 'publisher-zinnur-karaca', 'Zinnur Karaca', 'actor', NULL, 'https://www.sinematurk.com/film/18950-darbukatoer-baryam'),
  ('darbukator-baryam', 'publisher-nilgun-belgun', 'Nilgün Belgün', 'actor', 'Baryam''ın eşi', 'https://www.sinematurk.com/film/18950-darbukatoer-baryam'),
  ('darbukator-baryam', 'publisher-cenk-koray', 'Cenk Koray', 'actor', NULL, 'https://www.sinematurk.com/film/18950-darbukatoer-baryam'),
  ('darbukator-baryam', 'publisher-asuman-arsan', 'Asuman Arsan', 'actor', 'Diken Remziye', 'https://www.sinematurk.com/film/18950-darbukatoer-baryam'),
  ('darbukator-baryam', 'publisher-leman-cidamli', 'Leman Çıdamlı', 'actor', 'Baryam''ın annesi', 'https://www.sinematurk.com/film/18950-darbukatoer-baryam'),
  ('darbukator-baryam', 'publisher-ilhan-daner', 'İlhan Daner', 'actor', NULL, 'https://www.sinematurk.com/film/18950-darbukatoer-baryam'),
  ('darbukator-baryam', 'publisher-pinar-elice', 'Pınar Eliçe', 'actor', NULL, 'https://www.sinematurk.com/film/18950-darbukatoer-baryam'),
  ('darbukator-baryam', 'publisher-levent-eryuzlu', 'Levent Eryüzlü', 'actor', NULL, 'https://www.sinematurk.com/film/18950-darbukatoer-baryam'),
  ('darbukator-baryam', 'publisher-temel-gursu', 'Temel Gürsu', 'director', NULL, 'https://www.sinematurk.com/film/18950-darbukatoer-baryam'),
  ('darbukator-baryam', 'publisher-ihsan-aydin', 'İhsan Aydın', 'writer', NULL, 'https://www.sinematurk.com/film/18950-darbukatoer-baryam')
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
