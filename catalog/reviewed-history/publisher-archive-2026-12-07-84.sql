-- Erler Film lists the episode counts. Sarah ile Musa aired on atv as confirmed by https://egazete.cumhuriyet.com.tr/en/catalog/192/1996/5/8/16.
-- Sarah ile Musa writer credit remains unverified. Bizim Otel programming: https://www.yenisafak.com/arsiv/2001/eylul/11/televizyon.html
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('sarah-ile-musa', 'Sarah ile Musa', 1996, 'Drama', 'drama', 'https://sesam.org.tr/uyeler/erler-film/', 'https://www.turkerinanoglu.com/tr/diziler', ARRAY[5], 'atv'),
  ('affet-bizi-hocam', 'Affet Bizi Hocam', 1998, 'Drama', 'drama', 'https://www.sinematurk.com/film/7610-affet-bizi-hocam', 'https://www.turkerinanoglu.com/tr/diziler', ARRAY[16], 'atv'),
  ('bizim-otel', 'Bizim Otel', 2001, 'Komedi', 'comedy', 'https://www.sinematurk.com/film/7830-bizim-otel', 'https://www.turkerinanoglu.com/tr/diziler', ARRAY[5], 'atv');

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
  ('sarah-ile-musa', 'publisher-musa-komagac', 'Musa Kömağaç', 'actor', 'Musa', 'https://sesam.org.tr/uyeler/erler-film/'),
  ('sarah-ile-musa', 'publisher-banu-kaptanogullari', 'Banu Kaptanoğulları', 'actor', 'Sarah', 'https://sesam.org.tr/uyeler/erler-film/'),
  ('sarah-ile-musa', 'publisher-halit-refig', 'Halit Refiğ', 'director', NULL, 'https://sesam.org.tr/uyeler/erler-film/'),
  ('affet-bizi-hocam', 'publisher-gulsen-bubikoglu', 'Gülşen Bubikoğlu', 'actor', 'Zeynep Aktan', 'https://www.sinematurk.com/film/7610-affet-bizi-hocam'),
  ('affet-bizi-hocam', 'publisher-tarik-tarcan', 'Tarık Tarcan', 'actor', 'Kemal', 'https://www.sinematurk.com/film/7610-affet-bizi-hocam'),
  ('affet-bizi-hocam', 'tvmaze-141148', 'Taner Barlas', 'actor', NULL, 'https://www.sinematurk.com/film/7610-affet-bizi-hocam'),
  ('affet-bizi-hocam', 'tvmaze-138790', 'Mesut Akusta', 'actor', NULL, 'https://www.sinematurk.com/film/7610-affet-bizi-hocam'),
  ('affet-bizi-hocam', 'tvmaze-138230', 'Şencan Güleryüz', 'actor', NULL, 'https://www.sinematurk.com/film/7610-affet-bizi-hocam'),
  ('affet-bizi-hocam', 'tvmaze-182063', 'Levent Özdilek', 'actor', 'Murat Aktan', 'https://www.sinematurk.com/film/7610-affet-bizi-hocam'),
  ('affet-bizi-hocam', 'publisher-alev-gurzap', 'Alev Gürzap', 'actor', NULL, 'https://www.sinematurk.com/film/7610-affet-bizi-hocam'),
  ('affet-bizi-hocam', 'publisher-bulut-aras', 'Bulut Aras', 'actor', 'Şevket', 'https://www.sinematurk.com/film/7610-affet-bizi-hocam'),
  ('affet-bizi-hocam', 'tvmaze-137249', 'Ceyda Düvenci', 'actor', 'Ceyda', 'https://www.sinematurk.com/film/7610-affet-bizi-hocam'),
  ('affet-bizi-hocam', 'publisher-umut-sezgin', 'Umut Sezgin', 'actor', NULL, 'https://www.sinematurk.com/film/7610-affet-bizi-hocam'),
  ('affet-bizi-hocam', 'tvmaze-188223', 'Şevket Çoruh', 'actor', NULL, 'https://www.sinematurk.com/film/7610-affet-bizi-hocam'),
  ('affet-bizi-hocam', 'publisher-mursit-aga-bag', 'Mürşit Ağa Bağ', 'actor', NULL, 'https://www.sinematurk.com/film/7610-affet-bizi-hocam'),
  ('affet-bizi-hocam', 'publisher-yalcin-avsar', 'Yalçın Avşar', 'actor', 'Ercüment', 'https://www.sinematurk.com/film/7610-affet-bizi-hocam'),
  ('affet-bizi-hocam', 'publisher-canan-ciftel', 'Canan Çiftel', 'actor', NULL, 'https://www.sinematurk.com/film/7610-affet-bizi-hocam'),
  ('affet-bizi-hocam', 'tvmaze-137627', 'Özgü Namal', 'actor', NULL, 'https://www.sinematurk.com/film/7610-affet-bizi-hocam'),
  ('affet-bizi-hocam', 'publisher-nuvit-ozdogru', 'Nüvit Özdoğru', 'actor', NULL, 'https://www.sinematurk.com/film/7610-affet-bizi-hocam'),
  ('affet-bizi-hocam', 'publisher-turgut-arseven', 'Turgut Arseven', 'actor', NULL, 'https://www.sinematurk.com/film/7610-affet-bizi-hocam'),
  ('affet-bizi-hocam', 'publisher-sahnaz-cakiralp', 'Şahnaz Çakıralp', 'actor', NULL, 'https://www.sinematurk.com/film/7610-affet-bizi-hocam'),
  ('affet-bizi-hocam', 'tvmaze-394634', 'Feri Baycu Güler', 'actor', NULL, 'https://www.sinematurk.com/film/7610-affet-bizi-hocam'),
  ('affet-bizi-hocam', 'publisher-gul-vergon', 'Gül Vergon', 'actor', NULL, 'https://www.sinematurk.com/film/7610-affet-bizi-hocam'),
  ('affet-bizi-hocam', 'publisher-aydan-kalinaga', 'Aydan Kalınağa', 'actor', NULL, 'https://www.sinematurk.com/film/7610-affet-bizi-hocam'),
  ('affet-bizi-hocam', 'tvmaze-138421', 'Gürkan Uygun', 'actor', NULL, 'https://www.sinematurk.com/film/7610-affet-bizi-hocam'),
  ('affet-bizi-hocam', 'publisher-zafer-onen', 'Zafer Önen', 'actor', NULL, 'https://www.sinematurk.com/film/7610-affet-bizi-hocam'),
  ('affet-bizi-hocam', 'publisher-nilufer-aydan', 'Nilüfer Aydan', 'actor', NULL, 'https://www.sinematurk.com/film/7610-affet-bizi-hocam'),
  ('affet-bizi-hocam', 'publisher-halit-refig', 'Halit Refiğ', 'director', NULL, 'https://www.sinematurk.com/film/7610-affet-bizi-hocam'),
  ('affet-bizi-hocam', 'publisher-safa-onal', 'Safa Önal', 'writer', NULL, 'https://www.sinematurk.com/film/7610-affet-bizi-hocam'),
  ('affet-bizi-hocam', 'publisher-serpil-akillioglu', 'Serpil Akıllıoğlu', 'writer', NULL, 'https://www.sinematurk.com/film/7610-affet-bizi-hocam'),
  ('bizim-otel', 'tvmaze-138444', 'Tarık Papuççuoğlu', 'actor', 'Vakkas', 'https://www.sinematurk.com/film/7830-bizim-otel'),
  ('bizim-otel', 'tvmaze-135388', 'Sumru Yavrucuk', 'actor', 'Eva', 'https://www.sinematurk.com/film/7830-bizim-otel'),
  ('bizim-otel', 'publisher-tugba-ozay', 'Tuğba Özay', 'actor', 'Natalia', 'https://www.sinematurk.com/film/7830-bizim-otel'),
  ('bizim-otel', 'publisher-ipek-deger', 'İpek Değer', 'actor', NULL, 'https://www.sinematurk.com/film/7830-bizim-otel'),
  ('bizim-otel', 'tvmaze-138446', 'Nilgün Karababa', 'actor', 'Halime', 'https://www.sinematurk.com/film/7830-bizim-otel'),
  ('bizim-otel', 'tvmaze-182509', 'Serhan Arslan', 'actor', NULL, 'https://www.sinematurk.com/film/7830-bizim-otel'),
  ('bizim-otel', 'publisher-sermiyan-midyat', 'Sermiyan Midyat', 'actor', NULL, 'https://www.sinematurk.com/film/7830-bizim-otel'),
  ('bizim-otel', 'tvmaze-193551', 'Günay Karacaoğlu', 'actor', 'Naciye', 'https://www.sinematurk.com/film/7830-bizim-otel'),
  ('bizim-otel', 'tvmaze-138230', 'Şencan Güleryüz', 'actor', NULL, 'https://www.sinematurk.com/film/7830-bizim-otel'),
  ('bizim-otel', 'tvmaze-427230', 'Şahin Çelik', 'actor', NULL, 'https://www.sinematurk.com/film/7830-bizim-otel'),
  ('bizim-otel', 'publisher-umit-dasdogen', 'Ümit Daşdöğen', 'actor', NULL, 'https://www.sinematurk.com/film/7830-bizim-otel'),
  ('bizim-otel', 'tvmaze-136606', 'Engin Altan Düzyatan', 'actor', 'Altan', 'https://www.sinematurk.com/film/7830-bizim-otel'),
  ('bizim-otel', 'publisher-yildiz-kaplan', 'Yıldız Kaplan', 'actor', NULL, 'https://www.sinematurk.com/film/7830-bizim-otel'),
  ('bizim-otel', 'publisher-mine-soydan', 'Mine Soydan', 'actor', NULL, 'https://www.sinematurk.com/film/7830-bizim-otel'),
  ('bizim-otel', 'publisher-ugur-kivilcim', 'Uğur Kıvılcım', 'actor', NULL, 'https://www.sinematurk.com/film/7830-bizim-otel'),
  ('bizim-otel', 'publisher-fatos-tez', 'Fatoş Tez', 'actor', NULL, 'https://www.sinematurk.com/film/7830-bizim-otel'),
  ('bizim-otel', 'publisher-serpil-ugurlu', 'Serpil Uğurlu', 'actor', NULL, 'https://www.sinematurk.com/film/7830-bizim-otel'),
  ('bizim-otel', 'tvmaze-410093', 'Muhammed Cangören', 'actor', NULL, 'https://www.sinematurk.com/film/7830-bizim-otel'),
  ('bizim-otel', 'publisher-aram-gulyuz', 'Aram Gülyüz', 'director', NULL, 'https://www.sinematurk.com/film/7830-bizim-otel'),
  ('bizim-otel', 'publisher-vasif-kucukoruc', 'Vasıf Küçükoruç', 'writer', NULL, 'https://www.sinematurk.com/film/7830-bizim-otel')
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
