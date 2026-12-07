-- Erler Film final episodes establish totals. Tatlı Kaçıklar season boundaries follow TheTVDB and the broadcast table.
-- Anne Babamla Evlensene channel and director: https://www.senaristbir.org.tr/movie/anne-babamla-evlensene-312
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('tatli-kaciklar', 'Tatlı Kaçıklar', 1996, 'Komedi', 'comedy', 'https://www.youtube.com/watch?v=DDlZZqicfNI', 'https://thetvdb.com/series/tatli-kaciklar/allseasons/official', ARRAY[32,39,36,35,23], 'atv'),
  ('anne-babamla-evlensene', 'Anne Babamla Evlensene', 2002, 'Komedi', 'comedy', 'https://www.sinematurk.com/film/8084-anne-babamla-evlensene', 'https://www.youtube.com/watch?v=YCJ-QE4eeNg', ARRAY[19], 'atv');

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
       (number + COALESCE((SELECT sum(size) FROM unnest(season_sizes[1:season-1]) AS size), 0)) || '. Bölüm'
FROM reviewed_series CROSS JOIN LATERAL generate_subscripts(season_sizes, 1) AS season
CROSS JOIN LATERAL generate_series(1, season_sizes[season]) AS number
ON CONFLICT DO NOTHING;

WITH reviewed(slug, id, name, kind, character, credit_source) AS (
VALUES
  ('tatli-kaciklar', 'tvmaze-411013', 'Mehmet Ali Erbil', 'actor', 'Rafet Ertem', 'https://www.youtube.com/watch?v=DDlZZqicfNI'),
  ('tatli-kaciklar', 'publisher-yalcin-mentes', 'Yalçın Menteş', 'actor', 'Saffet Çakmaktaş', 'https://www.youtube.com/watch?v=DDlZZqicfNI'),
  ('tatli-kaciklar', 'tvmaze-464896', 'Buket Dereoğlu', 'actor', 'Aysu', 'https://www.youtube.com/watch?v=DDlZZqicfNI'),
  ('tatli-kaciklar', 'publisher-ismet-ay', 'İsmet Ay', 'actor', 'Dürdane', 'https://www.youtube.com/watch?v=DDlZZqicfNI'),
  ('tatli-kaciklar', 'publisher-erol-gunaydin', 'Erol Günaydın', 'actor', 'Beton Raziye', 'https://www.youtube.com/watch?v=DDlZZqicfNI'),
  ('tatli-kaciklar', 'publisher-kayhan-yildizoglu', 'Kayhan Yıldızoğlu', 'actor', 'Selim Saygın', 'https://www.youtube.com/watch?v=DDlZZqicfNI'),
  ('tatli-kaciklar', 'publisher-pelin-kormukcu', 'Pelin Körmükçü', 'actor', 'Serap', 'https://www.youtube.com/watch?v=DDlZZqicfNI'),
  ('tatli-kaciklar', 'tvmaze-98152', 'Neslihan Yeldan', 'actor', 'Serap', 'https://www.youtube.com/watch?v=DDlZZqicfNI'),
  ('tatli-kaciklar', 'tvmaze-138248', 'Simge Selçuk', 'actor', 'Serap', 'https://www.youtube.com/watch?v=DDlZZqicfNI'),
  ('tatli-kaciklar', 'publisher-yildiz-kaplan', 'Yıldız Kaplan', 'actor', 'Afitap', 'https://www.youtube.com/watch?v=DDlZZqicfNI'),
  ('tatli-kaciklar', 'publisher-dursun-ali-sarioglu', 'Dursun Ali Sarıoğlu', 'actor', 'Tarumar Kırbaç', 'https://www.youtube.com/watch?v=DDlZZqicfNI'),
  ('tatli-kaciklar', 'tvmaze-310164', 'Meltem Cumbul', 'actor', NULL, 'https://www.youtube.com/watch?v=DDlZZqicfNI'),
  ('tatli-kaciklar', 'tvmaze-138421', 'Gürkan Uygun', 'actor', 'Tolgahan', 'https://www.youtube.com/watch?v=DDlZZqicfNI'),
  ('tatli-kaciklar', 'publisher-nevzat-okcugil', 'Nevzat Okçugil', 'actor', 'Evin Ana', 'https://www.youtube.com/watch?v=DDlZZqicfNI'),
  ('tatli-kaciklar', 'publisher-ayten-erman', 'Ayten Erman', 'actor', 'Evin Ana', 'https://www.youtube.com/watch?v=DDlZZqicfNI'),
  ('tatli-kaciklar', 'publisher-omer-duran', 'Ömer Duran', 'actor', 'Hilkat', 'https://www.youtube.com/watch?v=DDlZZqicfNI'),
  ('tatli-kaciklar', 'publisher-funda-sirinkal', 'Funda Şirinkal', 'actor', NULL, 'https://www.youtube.com/watch?v=DDlZZqicfNI'),
  ('tatli-kaciklar', 'tvmaze-205652', 'Levent Sülün', 'actor', NULL, 'https://www.youtube.com/watch?v=DDlZZqicfNI'),
  ('tatli-kaciklar', 'publisher-tevfik-inceoglu', 'Tevfik İnceoğlu', 'actor', 'Hıdır', 'https://www.youtube.com/watch?v=DDlZZqicfNI'),
  ('tatli-kaciklar', 'publisher-evin-esen', 'Evin Esen', 'actor', 'Şirin Ana', 'https://www.youtube.com/watch?v=DDlZZqicfNI'),
  ('tatli-kaciklar', 'publisher-enver-demirkan', 'Enver Demirkan', 'actor', NULL, 'https://www.youtube.com/watch?v=DDlZZqicfNI'),
  ('tatli-kaciklar', 'publisher-eylem-senkal', 'Eylem Şenkal', 'actor', NULL, 'https://www.youtube.com/watch?v=DDlZZqicfNI'),
  ('tatli-kaciklar', 'publisher-umit-yesin', 'Ümit Yesin', 'actor', NULL, 'https://www.youtube.com/watch?v=DDlZZqicfNI'),
  ('tatli-kaciklar', 'publisher-janset', 'Janset', 'actor', 'Figen', 'https://www.youtube.com/watch?v=DDlZZqicfNI'),
  ('tatli-kaciklar', 'tvmaze-137249', 'Ceyda Düvenci', 'actor', 'Deniz', 'https://www.youtube.com/watch?v=DDlZZqicfNI'),
  ('tatli-kaciklar', 'publisher-nefise-karatay', 'Nefise Karatay', 'actor', 'Karanfil / Melek', 'https://www.youtube.com/watch?v=DDlZZqicfNI'),
  ('tatli-kaciklar', 'publisher-billur-kalkavan', 'Billur Kalkavan', 'actor', NULL, 'https://www.youtube.com/watch?v=DDlZZqicfNI'),
  ('tatli-kaciklar', 'tvmaze-193600', 'Hakan Bilgin', 'actor', NULL, 'https://www.youtube.com/watch?v=DDlZZqicfNI'),
  ('tatli-kaciklar', 'publisher-yosi-mizrahi', 'Yosi Mizrahi', 'actor', NULL, 'https://www.youtube.com/watch?v=DDlZZqicfNI'),
  ('tatli-kaciklar', 'publisher-gaffur-uzuner', 'Gaffur Uzuner', 'actor', NULL, 'https://www.youtube.com/watch?v=DDlZZqicfNI'),
  ('tatli-kaciklar', 'publisher-umut-tabak', 'Umut Tabak', 'actor', NULL, 'https://www.youtube.com/watch?v=DDlZZqicfNI'),
  ('tatli-kaciklar', 'publisher-bahadir-tok', 'Bahadır Tok', 'actor', NULL, 'https://www.youtube.com/watch?v=DDlZZqicfNI'),
  ('tatli-kaciklar', 'tvmaze-137082', 'Bahtiyar Engin', 'actor', NULL, 'https://www.youtube.com/watch?v=DDlZZqicfNI'),
  ('tatli-kaciklar', 'tvmaze-190890', 'Zeynep Gülmez', 'actor', NULL, 'https://www.youtube.com/watch?v=DDlZZqicfNI'),
  ('tatli-kaciklar', 'publisher-iskender-bagcilar', 'İskender Bağcılar', 'actor', NULL, 'https://www.youtube.com/watch?v=DDlZZqicfNI'),
  ('tatli-kaciklar', 'publisher-aram-gulyuz', 'Aram Gülyüz', 'director', NULL, 'https://www.youtube.com/watch?v=DDlZZqicfNI'),
  ('tatli-kaciklar', 'publisher-temel-gursu', 'Temel Gürsu', 'director', NULL, 'https://www.youtube.com/watch?v=DDlZZqicfNI'),
  ('tatli-kaciklar', 'publisher-ihsan-aydin', 'İhsan Aydın', 'writer', NULL, 'https://www.youtube.com/watch?v=DDlZZqicfNI'),
  ('anne-babamla-evlensene', 'tvmaze-356765', 'Hande Ataizi', 'actor', 'Sema', 'https://www.sinematurk.com/film/8084-anne-babamla-evlensene'),
  ('anne-babamla-evlensene', 'publisher-ilker-inanoglu', 'İlker İnanoğlu', 'actor', 'Orhan', 'https://www.sinematurk.com/film/8084-anne-babamla-evlensene'),
  ('anne-babamla-evlensene', 'tvmaze-501899', 'Nevra Serezli', 'actor', 'Leman', 'https://www.sinematurk.com/film/8084-anne-babamla-evlensene'),
  ('anne-babamla-evlensene', 'tvmaze-137626', 'Zeki Alasya', 'actor', 'Sermet', 'https://www.sinematurk.com/film/8084-anne-babamla-evlensene'),
  ('anne-babamla-evlensene', 'publisher-gizem-kaksi', 'Gizem Kakşi', 'actor', 'Elif', 'https://www.sinematurk.com/film/8084-anne-babamla-evlensene'),
  ('anne-babamla-evlensene', 'tvmaze-137626', 'Zeki Alasya', 'director', NULL, 'https://www.sinematurk.com/film/8084-anne-babamla-evlensene'),
  ('anne-babamla-evlensene', 'publisher-yilmaz-okumus', 'Yılmaz Okumuş', 'writer', NULL, 'https://www.sinematurk.com/film/8084-anne-babamla-evlensene'),
  ('anne-babamla-evlensene', 'publisher-metin-koc', 'Metin Koç', 'writer', NULL, 'https://www.sinematurk.com/film/8084-anne-babamla-evlensene'),
  ('anne-babamla-evlensene', 'publisher-cuneyt-bolak', 'Cüneyt Bolak', 'writer', NULL, 'https://www.sinematurk.com/film/8084-anne-babamla-evlensene'),
  ('anne-babamla-evlensene', 'publisher-selim-cenk-bogatur', 'Selim Cenk Boğatur', 'writer', NULL, 'https://www.sinematurk.com/film/8084-anne-babamla-evlensene'),
  ('anne-babamla-evlensene', 'publisher-cem-gorgec', 'Cem Görgeç', 'writer', NULL, 'https://www.sinematurk.com/film/8084-anne-babamla-evlensene'),
  ('anne-babamla-evlensene', 'publisher-berrin-tekdemir', 'Berrin Tekdemir', 'writer', NULL, 'https://www.sinematurk.com/film/8084-anne-babamla-evlensene'),
  ('anne-babamla-evlensene', 'publisher-baris-erdogan', 'Barış Erdoğan', 'writer', NULL, 'https://www.sinematurk.com/film/8084-anne-babamla-evlensene'),
  ('anne-babamla-evlensene', 'publisher-ayhan-sonyurek', 'Ayhan Sonyürek', 'writer', NULL, 'https://www.sinematurk.com/film/8084-anne-babamla-evlensene'),
  ('anne-babamla-evlensene', 'publisher-erdogan-tunas', 'Erdoğan Tünaş', 'writer', NULL, 'https://www.sinematurk.com/film/8084-anne-babamla-evlensene')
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
