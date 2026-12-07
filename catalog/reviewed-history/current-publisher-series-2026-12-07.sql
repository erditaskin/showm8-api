-- Published episodes checked on 7 December 2026.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('rafiklar', 'Rafıklar', 2026, 'Komedi', 'comedy', 'https://www.kanal7.com/dizi/dizi-rafiklar', 'https://www.kanal7.com/dizi/dizi-rafiklar', ARRAY[10], 'Kanal 7'),
  ('bas-basa', 'Baş Başa', 2026, 'Komedi', 'comedy', 'https://www.youtube.com/watch?v=xG_JD2ipaLI', 'https://televizyongazetesi.com/dizi/bas-basa/', ARRAY[13], 'TOD'),
  ('harman-yeri', 'Harman Yeri', 2026, 'Drama', 'drama', 'https://www.tabii.com/tr/detail/666678', 'https://www.tabii.com/tr/detail/666678', ARRAY[10], 'tabii'),
  ('kiz-babasi', 'Kız Babası', 2025, 'Komedi', 'comedy', 'https://www.tabii.com/tr/detail/520109/kiz-babasi', 'https://www.tabii.com/tr/detail/520109/kiz-babasi', ARRAY[10], 'tabii');

DO $$
BEGIN
  IF EXISTS (
    SELECT 1
    FROM reviewed_series p JOIN shows s ON s.slug = p.slug OR s.metadata->>'sourceUrl' = p.source OR (s.title = p.title AND s.year = p.year)
    WHERE s.slug <> p.slug OR s.year <> p.year OR s.metadata->>'sourceUrl' IS DISTINCT FROM p.source
  ) THEN
    RAISE EXCEPTION 'Existing series conflicts with the reviewed publisher identity';
  END IF;
END;
$$;

INSERT INTO shows (slug, title, year, genre, rating, poster, color, featured_season, featured_episode, metadata)
SELECT slug, title, year, genre, '—', 'https://s8-media.erdapi.com/catalog/placeholders/show.webp',
       '#292d3d', 1, 1, jsonb_strip_nulls(jsonb_build_object('country', 'tr', 'language', 'tr', 'platform', platform,
         'status', CASE WHEN slug = 'rafiklar' THEN 'ongoing' END, 'genre', genre_id, 'sourceUrl', source,
         'episodeSourceUrl', episode_source))
FROM reviewed_series ON CONFLICT (slug) DO NOTHING;

UPDATE shows s SET metadata = s.metadata - 'status'
FROM reviewed_series p
WHERE s.slug = p.slug AND s.metadata->>'sourceUrl' = p.source AND s.metadata->'status' = 'null'::jsonb;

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
  ('rafiklar', 'publisher-mustafa-ugur', 'Mustafa Uğur', 'actor', NULL, 'https://castajans.pro/projeler/dizi/rafiklar'),
  ('rafiklar', 'publisher-orhan-uslu', 'Orhan Uslu', 'actor', NULL, 'https://castajans.pro/projeler/dizi/rafiklar'),
  ('rafiklar', 'publisher-ayse-sevil-atici', 'Ayşe Sevil Atıcı', 'actor', NULL, 'https://castajans.pro/projeler/dizi/rafiklar'),
  ('rafiklar', 'tvmaze-138986', 'Wilma Elles', 'actor', NULL, 'https://castajans.pro/projeler/dizi/rafiklar'),
  ('rafiklar', 'publisher-mahmut-ceyhun-dayan', 'Mahmut Ceyhun Dayan', 'actor', NULL, 'https://castajans.pro/projeler/dizi/rafiklar'),
  ('rafiklar', 'publisher-ahmet-karaagac', 'Ahmet Karaağaç', 'director', NULL, 'https://www.kutahyapostasigazetesi.com.tr/kutahyali-yonetmenden-yeni-basari-rafiklar-ekrana-geliyor/'),
  ('rafiklar', 'publisher-orhan-uslu', 'Orhan Uslu', 'writer', NULL, 'https://www.kutahyapostasigazetesi.com.tr/kutahyali-yonetmenden-yeni-basari-rafiklar-ekrana-geliyor/'),
  ('bas-basa', 'tvmaze-137254', 'Selin Şekerci', 'actor', 'Melahat Güler', 'https://22dakika.org/tod-turkiyeden-5-yeni-dizi/'),
  ('bas-basa', 'tvmaze-137235', 'Altan Erkekli', 'actor', 'Mesut', 'https://22dakika.org/tod-turkiyeden-5-yeni-dizi/'),
  ('bas-basa', 'tvmaze-152105', 'Devrim Yakut', 'actor', 'Muazzez', 'https://22dakika.org/tod-turkiyeden-5-yeni-dizi/'),
  ('bas-basa', 'publisher-ozgun-bayraktar', 'Özgün Bayraktar', 'actor', 'Hülya', 'https://22dakika.org/tod-turkiyeden-5-yeni-dizi/'),
  ('bas-basa', 'tvmaze-151471', 'Ünal Yeter', 'actor', 'Kamil', 'https://22dakika.org/tod-turkiyeden-5-yeni-dizi/'),
  ('bas-basa', 'publisher-kerem-alan', 'Kerem Alan', 'actor', 'Arda', 'https://22dakika.org/tod-turkiyeden-5-yeni-dizi/'),
  ('bas-basa', 'tvmaze-237650', 'Ali Yoğurtçuoğlu', 'actor', 'Rüzgar', 'https://22dakika.org/tod-turkiyeden-5-yeni-dizi/'),
  ('bas-basa', 'publisher-bora-tekay', 'Bora Tekay', 'director', NULL, 'https://www.youtube.com/watch?v=xG_JD2ipaLI'),
  ('bas-basa', 'tvmaze-134864', 'Eray Yasin Işık', 'writer', NULL, 'https://www.youtube.com/watch?v=xG_JD2ipaLI'),
  ('bas-basa', 'publisher-oyku-tekay', 'Öykü Tekay', 'writer', NULL, 'https://www.youtube.com/watch?v=xG_JD2ipaLI'),
  ('harman-yeri', 'tvmaze-128790', 'Berk Oktay', 'actor', NULL, 'https://www.tabii.com/tr/detail/666678'),
  ('harman-yeri', 'publisher-gulsim-ali', 'Gülsim Ali', 'actor', NULL, 'https://www.tabii.com/tr/detail/666678'),
  ('harman-yeri', 'tvmaze-137277', 'Burç Kümbetlioğlu', 'actor', NULL, 'https://www.tabii.com/tr/detail/666678'),
  ('harman-yeri', 'tvmaze-190883', 'İpek Tuzcuoğlu', 'actor', NULL, 'https://www.tabii.com/tr/detail/666678'),
  ('harman-yeri', 'tvmaze-127886', 'Serhat Tutumluer', 'actor', NULL, 'https://www.tabii.com/tr/detail/666678'),
  ('harman-yeri', 'publisher-melis-kizilaslan', 'Melis Kızılaslan', 'actor', NULL, 'https://www.tabii.com/tr/detail/666678'),
  ('harman-yeri', 'publisher-serkan-rutkay-ayikoz', 'Serkan Rutkay Ayıköz', 'actor', NULL, 'https://www.tabii.com/tr/detail/666678'),
  ('harman-yeri', 'tvmaze-136307', 'Sennur Nogaylar', 'actor', NULL, 'https://www.tabii.com/tr/detail/666678'),
  ('harman-yeri', 'publisher-zeynep-elcin-ozdemir', 'Zeynep Elçin Özdemir', 'actor', NULL, 'https://www.tabii.com/tr/detail/666678'),
  ('harman-yeri', 'publisher-harun-korkmaz', 'Harun Korkmaz', 'director', NULL, 'https://www.tabii.com/tr/detail/666678'),
  ('harman-yeri', 'publisher-harun-korkmaz', 'Harun Korkmaz', 'writer', NULL, 'https://www.tabii.com/tr/detail/666678'),
  ('harman-yeri', 'publisher-necip-gulecer', 'Necip Güleçer', 'writer', NULL, 'https://www.tabii.com/tr/detail/666678'),
  ('kiz-babasi', 'publisher-furkan-emir', 'Furkan Emir', 'actor', NULL, 'https://www.tabii.com/tr/detail/520109/kiz-babasi'),
  ('kiz-babasi', 'publisher-gorkem-ipek', 'Görkem İpek', 'actor', NULL, 'https://www.tabii.com/tr/detail/520109/kiz-babasi'),
  ('kiz-babasi', 'publisher-ahmet-kapusuzoglu', 'Ahmet Kapusuzoğlu', 'actor', NULL, 'https://www.tabii.com/tr/detail/520109/kiz-babasi'),
  ('kiz-babasi', 'publisher-almila-yaman', 'Almila Yaman', 'actor', NULL, 'https://www.tabii.com/tr/detail/520109/kiz-babasi'),
  ('kiz-babasi', 'publisher-merve-candar', 'Merve Çandar', 'actor', NULL, 'https://www.tabii.com/tr/detail/520109/kiz-babasi'),
  ('kiz-babasi', 'tvmaze-214710', 'Erdeniz Kurucan', 'actor', NULL, 'https://www.tabii.com/tr/detail/520109/kiz-babasi'),
  ('kiz-babasi', 'publisher-safa-tabur', 'Safa Tabur', 'actor', NULL, 'https://www.tabii.com/tr/detail/520109/kiz-babasi'),
  ('kiz-babasi', 'publisher-alper-saylik', 'Alper Saylık', 'actor', NULL, 'https://www.tabii.com/tr/detail/520109/kiz-babasi'),
  ('kiz-babasi', 'publisher-musa-evren', 'Musa Evren', 'actor', NULL, 'https://www.tabii.com/tr/detail/520109/kiz-babasi'),
  ('kiz-babasi', 'tvmaze-482790', 'Mehmet Emin Kadıhan', 'actor', NULL, 'https://www.tabii.com/tr/detail/520109/kiz-babasi'),
  ('kiz-babasi', 'tvmaze-137987', 'Burcu Altın', 'actor', NULL, 'https://www.tabii.com/tr/detail/520109/kiz-babasi'),
  ('kiz-babasi', 'tvmaze-370699', 'Hasan Küçükçetin', 'actor', NULL, 'https://www.tabii.com/tr/detail/520109/kiz-babasi'),
  ('kiz-babasi', 'publisher-almina-keskin', 'Almina Keskin', 'actor', NULL, 'https://www.tabii.com/tr/detail/520109/kiz-babasi'),
  ('kiz-babasi', 'tvmaze-143151', 'Gülper Özdemir', 'actor', NULL, 'https://www.tabii.com/tr/detail/520109/kiz-babasi'),
  ('kiz-babasi', 'tvmaze-98607', 'Görkem Sevindik', 'actor', NULL, 'https://www.tabii.com/tr/detail/520109/kiz-babasi'),
  ('kiz-babasi', 'publisher-cuneyt-inay', 'Cüneyt İnay', 'director', NULL, 'https://www.tabii.com/tr/detail/520109/kiz-babasi'),
  ('kiz-babasi', 'publisher-mustafa-burak-dogu', 'Mustafa Burak Doğu', 'writer', NULL, 'https://www.tabii.com/tr/detail/520109/kiz-babasi')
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
