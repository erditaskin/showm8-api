-- Original 2007 runs checked against the broadcaster archive and original season schedule.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('sana-mecburum', 'Sana Mecburum', 2007, 'Drama', 'drama', 'https://www.senaristbir.org.tr/movie/sana-mecburum-147', 'https://www.kanald.com.tr/sana-mecburum/bolum/11-bolum', ARRAY[11], 'Kanal D'),
  ('yersiz-yurtsuz', 'Yersiz Yurtsuz', 2007, 'Drama', 'drama', 'https://www.castmedya.net/projeler/arsiv/yersiz-yurtsuz/', 'https://yakopedia.yakhub.com.tr/wiki/Yersiz_Yurtsuz', ARRAY[14,4], 'atv');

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
       (number + CASE WHEN slug = 'yersiz-yurtsuz' AND season = 2 THEN 14 ELSE 0 END) || '. Bölüm'
FROM reviewed_series CROSS JOIN LATERAL generate_subscripts(season_sizes, 1) AS season
CROSS JOIN LATERAL generate_series(1, season_sizes[season]) AS number
ON CONFLICT DO NOTHING;

UPDATE episodes
SET title = (number + 14) || '. Bölüm'
WHERE show_slug = 'yersiz-yurtsuz' AND season = 2
  AND title = number || '. Bölüm';

WITH reviewed(slug, id, name, kind, character, credit_source) AS (
VALUES
  ('sana-mecburum', 'publisher-dogus', 'Doğuş', 'actor', 'Sertan', 'https://www.senaristbir.org.tr/movie/sana-mecburum-147'),
  ('sana-mecburum', 'tvmaze-134824', 'Seda Bakan', 'actor', 'Leyla', 'https://www.senaristbir.org.tr/movie/sana-mecburum-147'),
  ('sana-mecburum', 'tvmaze-193585', 'Mehtap Bayri', 'actor', 'Saadet', 'https://www.senaristbir.org.tr/movie/sana-mecburum-147'),
  ('sana-mecburum', 'publisher-tibet-celik', 'Tibet Çelik', 'actor', 'Muharrem', 'https://www.senaristbir.org.tr/movie/sana-mecburum-147'),
  ('sana-mecburum', 'tvmaze-290248', 'Ozan Dağgez', 'actor', 'Erol', 'https://www.senaristbir.org.tr/movie/sana-mecburum-147'),
  ('sana-mecburum', 'publisher-hande-eti', 'Hande Eti', 'actor', NULL, 'https://www.senaristbir.org.tr/movie/sana-mecburum-147'),
  ('sana-mecburum', 'publisher-deniz-guzelmeric', 'Deniz Güzelmeriç', 'actor', NULL, 'https://www.senaristbir.org.tr/movie/sana-mecburum-147'),
  ('sana-mecburum', 'tvmaze-310365', 'Nihat Nikerel', 'actor', 'Şükrü', 'https://www.senaristbir.org.tr/movie/sana-mecburum-147'),
  ('sana-mecburum', 'publisher-diler-sarac', 'Diler Saraç', 'actor', NULL, 'https://www.senaristbir.org.tr/movie/sana-mecburum-147'),
  ('sana-mecburum', 'tvmaze-182516', 'İnci Şen', 'actor', 'Hayriye', 'https://www.senaristbir.org.tr/movie/sana-mecburum-147'),
  ('sana-mecburum', 'publisher-ali-sunal', 'Ali Sunal', 'actor', 'Berat', 'https://www.senaristbir.org.tr/movie/sana-mecburum-147'),
  ('sana-mecburum', 'tvmaze-200614', 'Berke Üzrek', 'actor', NULL, 'https://www.senaristbir.org.tr/movie/sana-mecburum-147'),
  ('sana-mecburum', 'publisher-hakan-arslan', 'Hakan Arslan', 'director', NULL, 'https://www.senaristbir.org.tr/movie/sana-mecburum-147'),
  ('sana-mecburum', 'publisher-cem-gorgec', 'Cem Görgeç', 'writer', NULL, 'https://www.senaristbir.org.tr/movie/sana-mecburum-147'),
  ('sana-mecburum', 'publisher-ilker-arslan', 'İlker Arslan', 'writer', NULL, 'https://www.senaristbir.org.tr/movie/sana-mecburum-147'),
  ('sana-mecburum', 'publisher-selim-cenk-bogatur', 'Selim Cenk Boğatur', 'writer', NULL, 'https://www.senaristbir.org.tr/movie/sana-mecburum-147'),
  ('sana-mecburum', 'publisher-meric-demiray', 'Meriç Demiray', 'writer', NULL, 'https://www.senaristbir.org.tr/movie/sana-mecburum-147'),
  ('sana-mecburum', 'publisher-baris-erdogan', 'Barış Erdoğan', 'writer', NULL, 'https://www.senaristbir.org.tr/movie/sana-mecburum-147'),
  ('yersiz-yurtsuz', 'publisher-ferdi-tayfur', 'Ferdi Tayfur', 'actor', 'Emrullah', 'https://www.castmedya.net/projeler/arsiv/yersiz-yurtsuz/'),
  ('yersiz-yurtsuz', 'tvmaze-182522', 'Şerif Sezer', 'actor', 'Meryem', 'https://www.castmedya.net/projeler/arsiv/yersiz-yurtsuz/'),
  ('yersiz-yurtsuz', 'tvmaze-107046', 'Nesrin Cavadzade', 'actor', 'Suna', 'https://www.castmedya.net/projeler/arsiv/yersiz-yurtsuz/'),
  ('yersiz-yurtsuz', 'tvmaze-139158', 'Sinan Albayrak', 'actor', 'İshak', 'https://www.castmedya.net/projeler/arsiv/yersiz-yurtsuz/'),
  ('yersiz-yurtsuz', 'tvmaze-137538', 'Mert Fırat', 'actor', 'Hüseyin', 'https://www.castmedya.net/projeler/arsiv/yersiz-yurtsuz/'),
  ('yersiz-yurtsuz', 'tvmaze-310366', 'Müge Ulusoy', 'actor', 'Günay', 'https://www.castmedya.net/projeler/arsiv/yersiz-yurtsuz/'),
  ('yersiz-yurtsuz', 'tvmaze-199189', 'Zuhal Gencer', 'actor', 'Nurgül', 'https://www.castmedya.net/projeler/arsiv/yersiz-yurtsuz/'),
  ('yersiz-yurtsuz', 'tvmaze-162687', 'Ferit Kaya', 'actor', 'Veysel', 'https://www.castmedya.net/projeler/arsiv/yersiz-yurtsuz/'),
  ('yersiz-yurtsuz', 'publisher-turker-tekin', 'Türker Tekin', 'actor', 'Hoca', 'https://www.castmedya.net/projeler/arsiv/yersiz-yurtsuz/'),
  ('yersiz-yurtsuz', 'tvmaze-137628', 'Mustafa Üstündağ', 'actor', 'Mehmet Emin', 'https://www.castmedya.net/projeler/arsiv/yersiz-yurtsuz/'),
  ('yersiz-yurtsuz', 'tvmaze-98600', 'Cengiz Sezici', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/yersiz-yurtsuz/'),
  ('yersiz-yurtsuz', 'tvmaze-152902', 'Necmettin Çobanoğlu', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/yersiz-yurtsuz/'),
  ('yersiz-yurtsuz', 'publisher-volga-sorgu', 'Volga Sorgu', 'actor', 'Kazım', 'https://www.castmedya.net/projeler/arsiv/yersiz-yurtsuz/'),
  ('yersiz-yurtsuz', 'publisher-ozan-bilen', 'Ozan Bilen', 'actor', 'Güven', 'https://www.castmedya.net/projeler/arsiv/yersiz-yurtsuz/'),
  ('yersiz-yurtsuz', 'tvmaze-184702', 'Uğur Çavuşoğlu', 'actor', 'Dr. Ali', 'https://www.castmedya.net/projeler/arsiv/yersiz-yurtsuz/'),
  ('yersiz-yurtsuz', 'publisher-arzu-tan-bayraktutan', 'Arzu Tan Bayraktutan', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/yersiz-yurtsuz/'),
  ('yersiz-yurtsuz', 'publisher-songul-bayoglu', 'Songül Bayoğlu', 'actor', 'Saniye', 'https://www.castmedya.net/projeler/arsiv/yersiz-yurtsuz/'),
  ('yersiz-yurtsuz', 'publisher-ugur-cinar', 'Uğur Çınar', 'actor', 'İrfan', 'https://www.castmedya.net/projeler/arsiv/yersiz-yurtsuz/'),
  ('yersiz-yurtsuz', 'publisher-oner-ates', 'Öner Ateş', 'actor', 'Mesut', 'https://www.castmedya.net/projeler/arsiv/yersiz-yurtsuz/'),
  ('yersiz-yurtsuz', 'publisher-cemal-san', 'Cemal Şan', 'director', NULL, 'https://www.castmedya.net/projeler/arsiv/yersiz-yurtsuz/'),
  ('yersiz-yurtsuz', 'wikidata-q6082082', 'Cevdet Mercan', 'director', NULL, 'https://www.castmedya.net/projeler/arsiv/yersiz-yurtsuz/'),
  ('yersiz-yurtsuz', 'wikidata-q106416325', 'Şafak Bal', 'director', NULL, 'https://www.castmedya.net/projeler/arsiv/yersiz-yurtsuz/'),
  ('yersiz-yurtsuz', 'publisher-ali-ulvi-hunkar', 'Ali Ulvi Hünkar', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/yersiz-yurtsuz/'),
  ('yersiz-yurtsuz', 'publisher-nese-cehiz', 'Neşe Cehiz', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/yersiz-yurtsuz/'),
  ('yersiz-yurtsuz', 'publisher-ayse-teker', 'Ayşe Teker', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/yersiz-yurtsuz/'),
  ('yersiz-yurtsuz', 'publisher-nur-kiymac', 'Nur Kıymaç', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/yersiz-yurtsuz/')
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
