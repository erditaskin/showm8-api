-- Erler Film lists 169 atv episodes and 198 TRT episodes.
-- Original broadcast seasons: https://newikis.com/tr/%C3%87i%C3%A7ek_Taksi
-- TRT restarted the broadcast numbering, as shown on https://www.tabii.com/tr/detail/8585/cicek-taksi.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('cicek-taksi', 'Çiçek Taksi', 1995, 'Komedi', 'comedy', 'https://www.castmedya.net/projeler/arsiv/cicek-taksi/', 'https://www.turkerinanoglu.com/tr/diziler', ARRAY[39,40,26,64,146,39,13], 'atv / TRT 1');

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
       (number + COALESCE((SELECT sum(size) FROM unnest(season_sizes[(CASE WHEN season <= 4 THEN 1 ELSE 5 END):season-1]) AS size), 0)) || '. Bölüm'
FROM reviewed_series CROSS JOIN LATERAL generate_subscripts(season_sizes, 1) AS season
CROSS JOIN LATERAL generate_series(1, season_sizes[season]) AS number
ON CONFLICT DO NOTHING;

WITH reviewed(slug, id, name, kind, character, credit_source) AS (
VALUES
  ('cicek-taksi', 'publisher-erol-gunaydin', 'Erol Günaydın', 'actor', 'Ramazan Ay', 'https://www.castmedya.net/projeler/arsiv/cicek-taksi/'),
  ('cicek-taksi', 'tvmaze-190320', 'Civan Canova', 'actor', 'Celal Kıraç', 'https://www.castmedya.net/projeler/arsiv/cicek-taksi/'),
  ('cicek-taksi', 'publisher-kamil-guler', 'Kâmil Güler', 'actor', 'Erdal', 'https://www.castmedya.net/projeler/arsiv/cicek-taksi/'),
  ('cicek-taksi', 'tvmaze-181212', 'Salih Kalyon', 'actor', 'Sefer Hamsioğlu', 'https://www.castmedya.net/projeler/arsiv/cicek-taksi/'),
  ('cicek-taksi', 'publisher-aykut-oray', 'Aykut Oray', 'actor', 'Haydar', 'https://www.castmedya.net/projeler/arsiv/cicek-taksi/'),
  ('cicek-taksi', 'tvmaze-181227', 'Zeyno Eracar', 'actor', 'Esin Niyaz', 'https://www.castmedya.net/projeler/arsiv/cicek-taksi/'),
  ('cicek-taksi', 'tvmaze-101025', 'Burçin Terzioğlu', 'actor', 'Sinem', 'https://www.castmedya.net/projeler/arsiv/cicek-taksi/'),
  ('cicek-taksi', 'tvmaze-190925', 'Arzu Gamze Kılınç', 'actor', 'Selen', 'https://www.castmedya.net/projeler/arsiv/cicek-taksi/'),
  ('cicek-taksi', 'tvmaze-137664', 'Ahmet Saraçoğlu', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/cicek-taksi/'),
  ('cicek-taksi', 'tvmaze-134653', 'Atilla Şendil', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/cicek-taksi/'),
  ('cicek-taksi', 'tvmaze-134647', 'Nalan Kuruçim', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/cicek-taksi/'),
  ('cicek-taksi', 'tvmaze-138248', 'Simge Selçuk', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/cicek-taksi/'),
  ('cicek-taksi', 'publisher-timur-olkebas', 'Timur Ölkebaş', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/cicek-taksi/'),
  ('cicek-taksi', 'publisher-tulug-cizgen', 'Tuluğ Çizgen', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/cicek-taksi/'),
  ('cicek-taksi', 'publisher-umit-yesin', 'Ümit Yesin', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/cicek-taksi/'),
  ('cicek-taksi', 'publisher-volkan-unal', 'Volkan Ünal', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/cicek-taksi/'),
  ('cicek-taksi', 'tvmaze-137340', 'Bekir Aksoy', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/cicek-taksi/'),
  ('cicek-taksi', 'tvmaze-190301', 'Cengiz Küçükayvaz', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/cicek-taksi/'),
  ('cicek-taksi', 'publisher-esref-kolcak', 'Eşref Kolçak', 'actor', 'Fırtına Murat', 'https://www.castmedya.net/projeler/arsiv/cicek-taksi/'),
  ('cicek-taksi', 'publisher-nilgun-belgun', 'Nilgün Belgün', 'actor', 'Aysel', 'https://www.castmedya.net/projeler/arsiv/cicek-taksi/'),
  ('cicek-taksi', 'publisher-enver-demirkan', 'Enver Demirkan', 'actor', 'Sebati', 'https://www.castmedya.net/projeler/arsiv/cicek-taksi/'),
  ('cicek-taksi', 'publisher-asuman-arsan', 'Asuman Arsan', 'actor', 'Naciye', 'https://www.castmedya.net/projeler/arsiv/cicek-taksi/'),
  ('cicek-taksi', 'publisher-necati-bilgic', 'Necati Bilgiç', 'actor', 'Niyazi Niyaz', 'https://www.castmedya.net/projeler/arsiv/cicek-taksi/'),
  ('cicek-taksi', 'publisher-dursun-ali-sarioglu', 'Dursun Ali Sarıoğlu', 'actor', 'Temel', 'https://www.castmedya.net/projeler/arsiv/cicek-taksi/'),
  ('cicek-taksi', 'publisher-deniz-erkanat', 'Deniz Erkanat', 'actor', 'Pakize Yıldırım', 'https://www.castmedya.net/projeler/arsiv/cicek-taksi/'),
  ('cicek-taksi', 'publisher-sebnem-ozinal', 'Şebnem Özinal', 'actor', 'Aslı Çelen', 'https://www.castmedya.net/projeler/arsiv/cicek-taksi/'),
  ('cicek-taksi', 'publisher-zuhal-topal', 'Zuhal Topal', 'actor', 'Bihter', 'https://www.castmedya.net/projeler/arsiv/cicek-taksi/'),
  ('cicek-taksi', 'tvmaze-188223', 'Şevket Çoruh', 'actor', 'Şevket', 'https://www.castmedya.net/projeler/arsiv/cicek-taksi/'),
  ('cicek-taksi', 'publisher-yasar-seriner', 'Yaşar Seriner', 'director', NULL, 'https://www.castmedya.net/projeler/arsiv/cicek-taksi/'),
  ('cicek-taksi', 'publisher-umit-efekan', 'Ümit Efekan', 'director', NULL, 'https://www.castmedya.net/projeler/arsiv/cicek-taksi/'),
  ('cicek-taksi', 'wikidata-q6076918', 'Murat Saraçoğlu', 'director', NULL, 'https://www.castmedya.net/projeler/arsiv/cicek-taksi/'),
  ('cicek-taksi', 'publisher-mehmet-bozkus', 'Mehmet Bozkuş', 'director', NULL, 'https://www.castmedya.net/projeler/arsiv/cicek-taksi/'),
  ('cicek-taksi', 'publisher-erdogan-tokatli', 'Erdoğan Tokatlı', 'director', NULL, 'https://www.castmedya.net/projeler/arsiv/cicek-taksi/'),
  ('cicek-taksi', 'publisher-yilmaz-okumus', 'Yılmaz Okumuş', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/cicek-taksi/'),
  ('cicek-taksi', 'publisher-serap-gazel', 'Serap Gazel', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/cicek-taksi/'),
  ('cicek-taksi', 'publisher-sedat-bilgin', 'Sedat Bilgin', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/cicek-taksi/'),
  ('cicek-taksi', 'publisher-gulsum-oz', 'Gülsüm Öz', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/cicek-taksi/'),
  ('cicek-taksi', 'publisher-gulsum-kaplan', 'Gülsüm Kaplan', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/cicek-taksi/'),
  ('cicek-taksi', 'publisher-goktug-kara', 'Göktuğ Kara', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/cicek-taksi/'),
  ('cicek-taksi', 'publisher-erdogan-tunas', 'Erdoğan Tünaş', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/cicek-taksi/'),
  ('cicek-taksi', 'publisher-atay-sozer', 'Atay Sözer', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/cicek-taksi/')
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
