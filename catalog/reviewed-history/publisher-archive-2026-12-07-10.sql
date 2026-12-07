-- Episodes follow the public Kanal D / D Media archive editions.
-- The 1997 listing for Unutabilsem appears in the 23 September Cumhuriyet schedule.
-- D Media marks Karaoğlan episode 7 as the finale in its published edition.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('karaoglan', 'Karaoğlan', 2002, 'Drama', 'drama', 'https://www.senaristbir.org.tr/movie/karaoglan-1107', 'https://www.d-media.com.tr/diziler/arsiv/karaoglan', ARRAY[7], 'Kanal D'),
  ('unutabilsem', 'Unutabilsem', 1997, 'Drama', 'drama', 'https://sineevren.com/film/7856-unutabilsem', 'https://www.kanald.com.tr/unutabilsem/bolumler/23-bolum-final', ARRAY[23], 'Kanal D'),
  ('besi-bir-yerde', 'Beşi Bir Yerde', 1997, 'Komedi', 'comedy', 'https://egazetetest.cumhuriyet.com.tr/katalog/192/1997/8/2/14', 'https://www.d-media.com.tr/diziler/arsiv/besi-bir-yerde', ARRAY[7], 'Kanal D'),
  ('geceler', 'Geceler', 1996, 'Drama', 'drama', 'https://com.com.tr/dizi/geceler-1996', 'https://www.kanald.com.tr/geceler/bolumler/geceler-ilk-bolum', ARRAY[13], 'Kanal D');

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
  ('karaoglan', 'tvmaze-97611', 'Kaan Urgancıoğlu', 'actor', 'Karaoğlan', 'https://www.senaristbir.org.tr/movie/karaoglan-1107'),
  ('karaoglan', 'tvmaze-164564', 'Tuba Ünsal', 'actor', 'Bayırgülü', 'https://www.senaristbir.org.tr/movie/karaoglan-1107'),
  ('karaoglan', 'tvmaze-138241', 'Serdar Gökhan', 'actor', 'Baybora', 'https://www.senaristbir.org.tr/movie/karaoglan-1107'),
  ('karaoglan', 'publisher-ozlem-tekin', 'Özlem Tekin', 'actor', 'Zenka', 'https://www.senaristbir.org.tr/movie/karaoglan-1107'),
  ('karaoglan', 'tvmaze-137358', 'Şevval Sam', 'actor', 'Ece Hatun', 'https://www.senaristbir.org.tr/movie/karaoglan-1107'),
  ('karaoglan', 'publisher-ipek-tanriyar', 'İpek Tanrıyar', 'actor', 'Ülger', 'https://www.senaristbir.org.tr/movie/karaoglan-1107'),
  ('karaoglan', 'publisher-sumer-tilmac', 'Sümer Tilmaç', 'actor', 'Balaban', 'https://www.senaristbir.org.tr/movie/karaoglan-1107'),
  ('karaoglan', 'tvmaze-134644', 'İştar Gökseven', 'actor', 'Çalık', 'https://www.senaristbir.org.tr/movie/karaoglan-1107'),
  ('karaoglan', 'publisher-evrim-solmaz', 'Evrim Solmaz', 'actor', 'Yeter Sultan', 'https://www.senaristbir.org.tr/movie/karaoglan-1107'),
  ('karaoglan', 'tvmaze-303016', 'Hasan Yalnızoğlu', 'actor', 'Camoka', 'https://www.senaristbir.org.tr/movie/karaoglan-1107'),
  ('karaoglan', 'publisher-aysen-gurler', 'Ayşen Gürler', 'actor', 'Ay Kız', 'https://www.senaristbir.org.tr/movie/karaoglan-1107'),
  ('karaoglan', 'wikidata-q4666047', 'Abdullah Oğuz', 'director', NULL, 'https://www.senaristbir.org.tr/movie/karaoglan-1107'),
  ('karaoglan', 'publisher-cem-akyoldas', 'Cem Akyoldaş', 'director', NULL, 'https://www.senaristbir.org.tr/movie/karaoglan-1107'),
  ('karaoglan', 'publisher-cetin-inanc', 'Çetin İnanç', 'director', NULL, 'https://www.senaristbir.org.tr/movie/karaoglan-1107'),
  ('karaoglan', 'publisher-erdogan-engin', 'Erdoğan Engin', 'director', NULL, 'https://www.senaristbir.org.tr/movie/karaoglan-1107'),
  ('karaoglan', 'pilot-ahmet-yurdakul', 'Ahmet Yurdakul', 'writer', NULL, 'https://www.senaristbir.org.tr/movie/karaoglan-1107'),
  ('karaoglan', 'publisher-arda-uskan', 'Arda Uskan', 'writer', NULL, 'https://www.senaristbir.org.tr/movie/karaoglan-1107'),
  ('karaoglan', 'publisher-selcuk-akman', 'Selçuk Akman', 'writer', NULL, 'https://www.senaristbir.org.tr/movie/karaoglan-1107'),
  ('karaoglan', 'publisher-suat-yalaz', 'Suat Yalaz', 'writer', NULL, 'https://www.senaristbir.org.tr/movie/karaoglan-1107'),
  ('unutabilsem', 'publisher-emrah-ipek', 'Emrah İpek', 'actor', 'Emrah', 'https://sineevren.com/film/7856-unutabilsem'),
  ('unutabilsem', 'publisher-arzu-yanardag', 'Arzu Yanardağ', 'actor', 'Arzu', 'https://sineevren.com/film/7856-unutabilsem'),
  ('unutabilsem', 'publisher-bulent-kayabas', 'Bülent Kayabaş', 'actor', 'Ferit', 'https://sineevren.com/film/7856-unutabilsem'),
  ('unutabilsem', 'publisher-huseyin-ilker', 'Hüseyin İlker', 'actor', 'Cem', 'https://sineevren.com/film/7856-unutabilsem'),
  ('unutabilsem', 'publisher-ebru-salli', 'Ebru Şallı', 'actor', 'Selma', 'https://sineevren.com/film/7856-unutabilsem'),
  ('unutabilsem', 'tvmaze-189499', 'Ebru Destan', 'actor', 'Burçin', 'https://sineevren.com/film/7856-unutabilsem'),
  ('unutabilsem', 'publisher-yildiz-kaplan', 'Yıldız Kaplan', 'actor', 'Ebru', 'https://sineevren.com/film/7856-unutabilsem'),
  ('unutabilsem', 'publisher-suzan-avci', 'Suzan Avcı', 'actor', 'Semra', 'https://sineevren.com/film/7856-unutabilsem'),
  ('unutabilsem', 'publisher-ilknur-soydas', 'İlknur Soydaş', 'actor', 'Seda', 'https://sineevren.com/film/7856-unutabilsem'),
  ('unutabilsem', 'publisher-engin-inal', 'Engin İnal', 'actor', 'Sermet', 'https://sineevren.com/film/7856-unutabilsem'),
  ('unutabilsem', 'tvmaze-122586', 'Saruhan Hünel', 'actor', 'Önder', 'https://sineevren.com/film/7856-unutabilsem'),
  ('unutabilsem', 'publisher-suhan-baydar', 'Sühan Baydar', 'actor', 'Tahir', 'https://sineevren.com/film/7856-unutabilsem'),
  ('unutabilsem', 'publisher-cankat-ergin', 'Cankat Ergin', 'director', NULL, 'https://sineevren.com/film/7856-unutabilsem'),
  ('unutabilsem', 'publisher-kaya-ererez', 'Kaya Ererez', 'director', NULL, 'https://sineevren.com/film/7856-unutabilsem'),
  ('unutabilsem', 'publisher-erdogan-tunas', 'Erdoğan Tünaş', 'writer', NULL, 'https://sineevren.com/film/7856-unutabilsem'),
  ('unutabilsem', 'publisher-filiz-terzi', 'Filiz Terzi', 'writer', NULL, 'https://sineevren.com/film/7856-unutabilsem'),
  ('besi-bir-yerde', 'publisher-yosi-mizrahi', 'Yosi Mizrahi', 'actor', NULL, 'https://egazetetest.cumhuriyet.com.tr/katalog/192/1997/8/2/14'),
  ('besi-bir-yerde', 'tvmaze-378816', 'Nilüfer Açıkalın', 'actor', NULL, 'https://egazetetest.cumhuriyet.com.tr/katalog/192/1997/8/2/14'),
  ('besi-bir-yerde', 'publisher-ayla-algan', 'Ayla Algan', 'actor', NULL, 'https://egazetetest.cumhuriyet.com.tr/katalog/192/1997/8/2/14'),
  ('besi-bir-yerde', 'publisher-bilge-zobu', 'Bilge Zobu', 'actor', NULL, 'https://egazetetest.cumhuriyet.com.tr/katalog/192/1997/8/2/14'),
  ('besi-bir-yerde', 'publisher-nasit-ozcan', 'Naşit Özcan', 'actor', NULL, 'https://egazetetest.cumhuriyet.com.tr/katalog/192/1997/8/2/14'),
  ('besi-bir-yerde', 'publisher-ani-ipekkaya', 'Ani İpekkaya', 'actor', NULL, 'https://egazetetest.cumhuriyet.com.tr/katalog/192/1997/8/2/14'),
  ('besi-bir-yerde', 'tvmaze-193551', 'Günay Karacaoğlu', 'actor', NULL, 'https://egazetetest.cumhuriyet.com.tr/katalog/192/1997/8/2/14'),
  ('besi-bir-yerde', 'publisher-atalay-usanmaz', 'Atalay Usanmaz', 'actor', NULL, 'https://egazetetest.cumhuriyet.com.tr/katalog/192/1997/8/2/14'),
  ('besi-bir-yerde', 'publisher-berk-usanmaz', 'Berk Usanmaz', 'actor', NULL, 'https://egazetetest.cumhuriyet.com.tr/katalog/192/1997/8/2/14'),
  ('besi-bir-yerde', 'publisher-sertan-usanmaz', 'Sertan Usanmaz', 'actor', NULL, 'https://egazetetest.cumhuriyet.com.tr/katalog/192/1997/8/2/14'),
  ('besi-bir-yerde', 'publisher-orcun-usanmaz', 'Orçun Usanmaz', 'actor', NULL, 'https://egazetetest.cumhuriyet.com.tr/katalog/192/1997/8/2/14'),
  ('besi-bir-yerde', 'publisher-umit-volkan', 'Ümit Volkan', 'director', NULL, 'https://egazetetest.cumhuriyet.com.tr/katalog/192/1997/8/2/14'),
  ('besi-bir-yerde', 'publisher-atay-sozer', 'Atay Sözer', 'writer', NULL, 'https://egazetetest.cumhuriyet.com.tr/katalog/192/1997/8/2/14'),
  ('geceler', 'publisher-seda-sayan', 'Seda Sayan', 'actor', 'Seda', 'https://com.com.tr/dizi/geceler-1996'),
  ('geceler', 'publisher-tanju-korel', 'Tanju Korel', 'actor', 'Reha', 'https://com.com.tr/dizi/geceler-1996'),
  ('geceler', 'publisher-diler-sarac', 'Diler Saraç', 'actor', 'Nevin', 'https://com.com.tr/dizi/geceler-1996'),
  ('geceler', 'publisher-tulug-cizgen', 'Tuluğ Çizgen', 'actor', NULL, 'https://com.com.tr/dizi/geceler-1996'),
  ('geceler', 'tvmaze-98146', 'Atilla Saral', 'actor', NULL, 'https://com.com.tr/dizi/geceler-1996'),
  ('geceler', 'publisher-orcun-sonat', 'Orçun Sonat', 'actor', NULL, 'https://com.com.tr/dizi/geceler-1996'),
  ('geceler', 'publisher-bulent-bilgic', 'Bülent Bilgiç', 'actor', NULL, 'https://com.com.tr/dizi/geceler-1996'),
  ('geceler', 'publisher-yusuf-sezgin', 'Yusuf Sezgin', 'actor', NULL, 'https://com.com.tr/dizi/geceler-1996'),
  ('geceler', 'publisher-efgan-efekan', 'Efgan Efekan', 'actor', NULL, 'https://com.com.tr/dizi/geceler-1996'),
  ('geceler', 'publisher-mert-asutay', 'Mert Asutay', 'actor', NULL, 'https://com.com.tr/dizi/geceler-1996'),
  ('geceler', 'publisher-umit-efekan', 'Ümit Efekan', 'director', NULL, 'https://com.com.tr/dizi/geceler-1996'),
  ('geceler', 'publisher-suphi-tekniker', 'Suphi Tekniker', 'writer', NULL, 'https://com.com.tr/dizi/geceler-1996')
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
