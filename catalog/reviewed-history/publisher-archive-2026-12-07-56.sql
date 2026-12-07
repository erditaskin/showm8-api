-- Two TRT dramas from the 2002 lineup with corroborated episode totals.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('mihriban', 'Mihriban', 2002, 'Drama', 'drama', 'https://www.castmedya.net/projeler/arsiv/mihriban/', 'https://sinematurkiye.com/dizi/mihriban', ARRAY[12], 'TRT 1'),
  ('sapkadan-babam-cikti', 'Şapkadan Babam Çıktı', 2002, 'Drama', 'drama', 'https://socinety.com/tr/show/sapkadan-babam-cikti-2002', 'https://sinemaz.com/dizi/sapkadan-babam-cikti', ARRAY[13], 'TRT 1');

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
  ('mihriban', 'wikidata-q17046103', 'Murat Taşkent', 'actor', 'Aliş', 'https://sineevren.com/film/8403-mihriban'),
  ('mihriban', 'publisher-hulya-kocyigit', 'Hülya Koçyiğit', 'actor', 'Mihriban', 'https://www.castmedya.net/projeler/arsiv/mihriban/'),
  ('mihriban', 'tvmaze-137623', 'Erdal Özyağcılar', 'actor', 'Necmi', 'https://www.castmedya.net/projeler/arsiv/mihriban/'),
  ('mihriban', 'publisher-arif-erkin-guzelbeyoglu', 'Arif Erkin Güzelbeyoğlu', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/mihriban/'),
  ('mihriban', 'publisher-tarik-koksal', 'Tarık Köksal', 'actor', 'Erdinç', 'https://www.castmedya.net/projeler/arsiv/mihriban/'),
  ('mihriban', 'publisher-ugur-tasdemir', 'Uğur Taşdemir', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/mihriban/'),
  ('mihriban', 'tvmaze-152108', 'Okday Korunan', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/mihriban/'),
  ('mihriban', 'tvmaze-136301', 'Lemi Filozof', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/mihriban/'),
  ('mihriban', 'publisher-cevdet-aricilar', 'Cevdet Arıcılar', 'actor', 'Yusuf', 'https://www.castmedya.net/projeler/arsiv/mihriban/'),
  ('mihriban', 'publisher-ebru-gediz', 'Ebru Gediz', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/mihriban/'),
  ('mihriban', 'publisher-nevin-efe', 'Nevin Efe', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/mihriban/'),
  ('mihriban', 'publisher-ugur-armutcu', 'Uğur Armutçu', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/mihriban/'),
  ('mihriban', 'publisher-seren-fosforoglu', 'Seren Fosforoğlu', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/mihriban/'),
  ('mihriban', 'publisher-yakup-yavru', 'Yakup Yavru', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/mihriban/'),
  ('mihriban', 'publisher-hakan-gulsevin', 'Hakan Gülsevin', 'actor', 'Emlakçı', 'https://www.castmedya.net/projeler/arsiv/mihriban/'),
  ('mihriban', 'publisher-nazim-yilmaz', 'Nazım Yılmaz', 'actor', 'Mahmut', 'https://www.castmedya.net/projeler/arsiv/mihriban/'),
  ('mihriban', 'tvmaze-134868', 'Münis Düşenkalkar', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/mihriban/'),
  ('mihriban', 'publisher-ebru-vardal', 'Ebru Vardal', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/mihriban/'),
  ('mihriban', 'publisher-yalcin-yelence', 'Yalçın Yelence', 'director', NULL, 'https://www.castmedya.net/projeler/arsiv/mihriban/'),
  ('mihriban', 'publisher-ilker-arslan', 'İlker Arslan', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/mihriban/'),
  ('mihriban', 'publisher-berrin-tekdemir', 'Berrin Tekdemir', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/mihriban/'),
  ('sapkadan-babam-cikti', 'pilot-musfik-kenter', 'Müşfik Kenter', 'actor', NULL, 'https://socinety.com/tr/show/sapkadan-babam-cikti-2002'),
  ('sapkadan-babam-cikti', 'tvmaze-114316', 'Bennu Yıldırımlar', 'actor', NULL, 'https://socinety.com/tr/show/sapkadan-babam-cikti-2002'),
  ('sapkadan-babam-cikti', 'tvmaze-158231', 'Fikret Kuşkan', 'actor', NULL, 'https://socinety.com/tr/show/sapkadan-babam-cikti-2002'),
  ('sapkadan-babam-cikti', 'tvmaze-134660', 'Ali Atay', 'actor', 'Maksut', 'https://socinety.com/tr/show/sapkadan-babam-cikti-2002'),
  ('sapkadan-babam-cikti', 'tvmaze-136754', 'Kerem Atabeyoğlu', 'actor', NULL, 'https://socinety.com/tr/show/sapkadan-babam-cikti-2002'),
  ('sapkadan-babam-cikti', 'publisher-gunes-berberoglu', 'Güneş Berberoğlu', 'actor', NULL, 'https://socinety.com/tr/show/sapkadan-babam-cikti-2002'),
  ('sapkadan-babam-cikti', 'publisher-almila-uluer', 'Almıla Uluer', 'actor', NULL, 'https://socinety.com/tr/show/sapkadan-babam-cikti-2002'),
  ('sapkadan-babam-cikti', 'tvmaze-138421', 'Gürkan Uygun', 'actor', NULL, 'https://socinety.com/tr/show/sapkadan-babam-cikti-2002'),
  ('sapkadan-babam-cikti', 'publisher-tan-tuncag', 'Tan Tunçağ', 'actor', NULL, 'https://socinety.com/tr/show/sapkadan-babam-cikti-2002'),
  ('sapkadan-babam-cikti', 'tvmaze-98152', 'Neslihan Yeldan', 'actor', NULL, 'https://socinety.com/tr/show/sapkadan-babam-cikti-2002'),
  ('sapkadan-babam-cikti', 'tvmaze-386436', 'Sait Genay', 'actor', NULL, 'https://socinety.com/tr/show/sapkadan-babam-cikti-2002'),
  ('sapkadan-babam-cikti', 'publisher-ergun-uglu', 'Ergun Üğlü', 'actor', NULL, 'https://socinety.com/tr/show/sapkadan-babam-cikti-2002'),
  ('sapkadan-babam-cikti', 'tvmaze-136945', 'Halit Ergenç', 'actor', NULL, 'https://socinety.com/tr/show/sapkadan-babam-cikti-2002'),
  ('sapkadan-babam-cikti', 'publisher-ruyam-dirin', 'Rüyam Dirin', 'actor', NULL, 'https://socinety.com/tr/show/sapkadan-babam-cikti-2002'),
  ('sapkadan-babam-cikti', 'publisher-ismail-un', 'İsmail Ün', 'actor', NULL, 'https://socinety.com/tr/show/sapkadan-babam-cikti-2002'),
  ('sapkadan-babam-cikti', 'tvmaze-162160', 'Kadriye Kenter', 'actor', NULL, 'https://socinety.com/tr/show/sapkadan-babam-cikti-2002'),
  ('sapkadan-babam-cikti', 'publisher-ali-sirmen', 'Ali Sirmen', 'actor', NULL, 'https://socinety.com/tr/show/sapkadan-babam-cikti-2002'),
  ('sapkadan-babam-cikti', 'publisher-zekai-muftuoglu', 'Zekai Müftüoğlu', 'actor', NULL, 'https://socinety.com/tr/show/sapkadan-babam-cikti-2002'),
  ('sapkadan-babam-cikti', 'publisher-deniz-oral', 'Deniz Oral', 'actor', NULL, 'https://socinety.com/tr/show/sapkadan-babam-cikti-2002'),
  ('sapkadan-babam-cikti', 'tvmaze-137506', 'Cengiz Tangör', 'actor', NULL, 'https://socinety.com/tr/show/sapkadan-babam-cikti-2002'),
  ('sapkadan-babam-cikti', 'tvmaze-460213', 'Esra Kızıldoğan', 'actor', NULL, 'https://socinety.com/tr/show/sapkadan-babam-cikti-2002'),
  ('sapkadan-babam-cikti', 'publisher-ahmet-somers', 'Ahmet Somers', 'actor', NULL, 'https://socinety.com/tr/show/sapkadan-babam-cikti-2002'),
  ('sapkadan-babam-cikti', 'tvmaze-454028', 'İsrafil Köse', 'actor', NULL, 'https://socinety.com/tr/show/sapkadan-babam-cikti-2002'),
  ('sapkadan-babam-cikti', 'tvmaze-134863', 'Berat Yenilmez', 'actor', NULL, 'https://socinety.com/tr/show/sapkadan-babam-cikti-2002'),
  ('sapkadan-babam-cikti', 'publisher-cahit-kasikcilar', 'Cahit Kaşıkçılar', 'actor', NULL, 'https://socinety.com/tr/show/sapkadan-babam-cikti-2002'),
  ('sapkadan-babam-cikti', 'publisher-haluk-bener', 'Haluk Bener', 'director', NULL, 'https://socinety.com/tr/show/sapkadan-babam-cikti-2002'),
  ('sapkadan-babam-cikti', 'pilot-berkun-oya', 'Berkun Oya', 'writer', NULL, 'https://socinety.com/tr/show/sapkadan-babam-cikti-2002')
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
