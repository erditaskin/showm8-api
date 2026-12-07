-- Historical TRT and FOX series verified through broadcast records and contemporary reporting.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('kucuk-adimlar', 'Küçük Adımlar', 2007, 'Drama', 'drama', 'https://dizifilmleri.blogspot.com/2007/12/', 'https://www5.tbmm.gov.tr/tutanaklar/TUTANAK/TBMM/d23/c045/tbmm23045093.pdf#page=84', ARRAY[3], 'TRT 1'),
  ('ask-eski-bir-yalan', 'Aşk Eski Bir Yalan', 2007, 'Drama', 'drama', 'https://www.gazetevatan.com/magazin/hic-yataga-atilacak-bir-kadin-olmadim-143654', 'https://seenorio.com/tr/dizi/ask-eski-bir-yalan', ARRAY[4], 'FOX');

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
  ('kucuk-adimlar', 'tvmaze-137396', 'Uğur Polat', 'actor', NULL, 'https://dizifilmleri.blogspot.com/2007/12/'),
  ('kucuk-adimlar', 'tvmaze-197107', 'Meltem Pamirtan', 'actor', NULL, 'https://dizifilmleri.blogspot.com/2007/12/'),
  ('kucuk-adimlar', 'tvmaze-386436', 'Sait Genay', 'actor', NULL, 'https://dizifilmleri.blogspot.com/2007/12/'),
  ('kucuk-adimlar', 'publisher-cavidan-polatkan', 'Cavidan Polatkan', 'actor', NULL, 'https://dizifilmleri.blogspot.com/2007/12/'),
  ('kucuk-adimlar', 'publisher-binnur-isik', 'Binnur Işık', 'actor', NULL, 'https://dizifilmleri.blogspot.com/2007/12/'),
  ('kucuk-adimlar', 'tvmaze-136306', 'Sema Atalay', 'actor', NULL, 'https://dizifilmleri.blogspot.com/2007/12/'),
  ('kucuk-adimlar', 'publisher-iskender-altin', 'İskender Altın', 'actor', NULL, 'https://dizifilmleri.blogspot.com/2007/12/'),
  ('kucuk-adimlar', 'publisher-yagiz-ozal', 'Yağız Özal', 'actor', NULL, 'https://dizifilmleri.blogspot.com/2007/12/'),
  ('kucuk-adimlar', 'publisher-ilayda-yanat', 'İlayda Yanat', 'actor', NULL, 'https://dizifilmleri.blogspot.com/2007/12/'),
  ('kucuk-adimlar', 'tvmaze-152914', 'Güzin Usta', 'actor', NULL, 'https://dizifilmleri.blogspot.com/2007/12/'),
  ('kucuk-adimlar', 'publisher-nevin-efe', 'Nevin Efe', 'actor', NULL, 'https://dizifilmleri.blogspot.com/2007/12/'),
  ('kucuk-adimlar', 'publisher-nesrin-isci', 'Nesrin İşçi', 'actor', NULL, 'https://dizifilmleri.blogspot.com/2007/12/'),
  ('kucuk-adimlar', 'publisher-firat-berk-konya', 'Fırat Berk Konya', 'actor', NULL, 'https://dizifilmleri.blogspot.com/2007/12/'),
  ('kucuk-adimlar', 'publisher-ozlem-sarac', 'Özlem Saraç', 'actor', NULL, 'https://dizifilmleri.blogspot.com/2007/12/'),
  ('kucuk-adimlar', 'publisher-mert-donmez', 'Mert Dönmez', 'actor', NULL, 'https://dizifilmleri.blogspot.com/2007/12/'),
  ('kucuk-adimlar', 'publisher-umut-gelgor', 'Umut Gelgör', 'director', NULL, 'https://dizifilmleri.blogspot.com/2007/12/'),
  ('kucuk-adimlar', 'publisher-erkan-birgoren', 'Erkan Birgören', 'writer', NULL, 'https://dizifilmleri.blogspot.com/2007/12/'),
  ('ask-eski-bir-yalan', 'publisher-hulya-kocyigit', 'Hülya Koçyiğit', 'actor', 'Zümrüt', 'https://www.gazetevatan.com/magazin/hic-yataga-atilacak-bir-kadin-olmadim-143654'),
  ('ask-eski-bir-yalan', 'tvmaze-137000', 'Ali İl', 'actor', 'Sinan', 'https://www.gazetevatan.com/magazin/hic-yataga-atilacak-bir-kadin-olmadim-143654'),
  ('ask-eski-bir-yalan', 'tvmaze-205653', 'Billur Yazgan', 'actor', 'Zeyno', 'https://www.gazetevatan.com/magazin/hic-yataga-atilacak-bir-kadin-olmadim-143654'),
  ('ask-eski-bir-yalan', 'tvmaze-181212', 'Salih Kalyon', 'actor', NULL, 'https://www.gazetevatan.com/magazin/hic-yataga-atilacak-bir-kadin-olmadim-143654'),
  ('ask-eski-bir-yalan', 'publisher-kamil-guler', 'Kamil Güler', 'actor', NULL, 'https://www.gazetevatan.com/magazin/hic-yataga-atilacak-bir-kadin-olmadim-143654'),
  ('ask-eski-bir-yalan', 'publisher-damla-cercisoglu', 'Damla Cercisoğlu', 'actor', NULL, 'https://www.gazetevatan.com/magazin/hic-yataga-atilacak-bir-kadin-olmadim-143654'),
  ('ask-eski-bir-yalan', 'tvmaze-182516', 'İnci Şen', 'actor', NULL, 'https://www.gazetevatan.com/magazin/hic-yataga-atilacak-bir-kadin-olmadim-143654'),
  ('ask-eski-bir-yalan', 'tvmaze-162687', 'Ferit Kaya', 'actor', NULL, 'https://www.gazetevatan.com/magazin/hic-yataga-atilacak-bir-kadin-olmadim-143654'),
  ('ask-eski-bir-yalan', 'tvmaze-411494', 'Güner Özkul', 'actor', NULL, 'https://www.gazetevatan.com/magazin/hic-yataga-atilacak-bir-kadin-olmadim-143654'),
  ('ask-eski-bir-yalan', 'publisher-seyfettin-karadayi', 'Seyfettin Karadayı', 'actor', NULL, 'https://www.gazetevatan.com/magazin/hic-yataga-atilacak-bir-kadin-olmadim-143654'),
  ('ask-eski-bir-yalan', 'publisher-turkan-kilic', 'Türkan Kılıç', 'actor', NULL, 'https://www.gazetevatan.com/magazin/hic-yataga-atilacak-bir-kadin-olmadim-143654'),
  ('ask-eski-bir-yalan', 'publisher-emre-aksoy', 'Emre Aksoy', 'actor', NULL, 'https://www.gazetevatan.com/magazin/hic-yataga-atilacak-bir-kadin-olmadim-143654'),
  ('ask-eski-bir-yalan', 'publisher-caner-kadayifci', 'Caner Kadayıfçı', 'actor', NULL, 'https://www.gazetevatan.com/magazin/hic-yataga-atilacak-bir-kadin-olmadim-143654'),
  ('ask-eski-bir-yalan', 'publisher-basak-zebil', 'Başak Zebil', 'actor', NULL, 'https://www.gazetevatan.com/magazin/hic-yataga-atilacak-bir-kadin-olmadim-143654'),
  ('ask-eski-bir-yalan', 'publisher-mesut-kaytan', 'Mesut Kaytan', 'actor', NULL, 'https://www.gazetevatan.com/magazin/hic-yataga-atilacak-bir-kadin-olmadim-143654'),
  ('ask-eski-bir-yalan', 'publisher-yildirim-ocek', 'Yıldırım Öcek', 'actor', NULL, 'https://www.gazetevatan.com/magazin/hic-yataga-atilacak-bir-kadin-olmadim-143654'),
  ('ask-eski-bir-yalan', 'publisher-levend-yilmaz', 'Levend Yılmaz', 'actor', NULL, 'https://www.gazetevatan.com/magazin/hic-yataga-atilacak-bir-kadin-olmadim-143654'),
  ('ask-eski-bir-yalan', 'publisher-kaan-iscil', 'Kaan İşçil', 'actor', NULL, 'https://www.gazetevatan.com/magazin/hic-yataga-atilacak-bir-kadin-olmadim-143654'),
  ('ask-eski-bir-yalan', 'publisher-turan-celik', 'Turan Çelik', 'actor', NULL, 'https://www.gazetevatan.com/magazin/hic-yataga-atilacak-bir-kadin-olmadim-143654'),
  ('ask-eski-bir-yalan', 'publisher-osin-sakaryan', 'Oşin Şakaryan', 'actor', NULL, 'https://www.gazetevatan.com/magazin/hic-yataga-atilacak-bir-kadin-olmadim-143654'),
  ('ask-eski-bir-yalan', 'wikidata-q131753394', 'Feride Kaytan', 'director', NULL, 'https://www.gazetevatan.com/magazin/hic-yataga-atilacak-bir-kadin-olmadim-143654'),
  ('ask-eski-bir-yalan', 'tvmaze-137612', 'Itır Esen', 'writer', NULL, 'https://www.gazetevatan.com/magazin/hic-yataga-atilacak-bir-kadin-olmadim-143654')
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
