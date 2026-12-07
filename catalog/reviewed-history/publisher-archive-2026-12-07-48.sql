-- Kanal D archive and international distribution records confirm the episode totals.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('hayalet', 'Hayalet', 2004, 'Drama', 'drama', 'https://www.senaristbir.org.tr/movie/hayalet-127', 'https://www.kanald.com.tr/hayalet/bolumler', ARRAY[6], 'Kanal D'),
  ('seni-cok-ozledim', 'Seni Çok Özledim', 2005, 'Drama', 'drama', 'https://www.castmedya.net/projeler/arsiv/seni-cok-ozledim/', 'https://www.kanald.com.tr/seni-cok-ozledim', ARRAY[6], 'Kanal D'),
  ('butun-cocuklarim', 'Bütün Çocuklarım', 2004, 'Drama', 'drama', 'https://www.sinematurk.com/film/8519-butun-cocuklarim/', 'https://kanald.international/series/all-my-children/', ARRAY[45], 'Kanal D');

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
  ('hayalet', 'tvmaze-221622', 'Memet Ali Alabora', 'actor', 'Sonat', 'https://www.senaristbir.org.tr/movie/hayalet-127'),
  ('hayalet', 'publisher-ozlem-cinar', 'Özlem Çınar', 'actor', NULL, 'https://www.senaristbir.org.tr/movie/hayalet-127'),
  ('hayalet', 'tvmaze-152977', 'Turgay Aydın', 'actor', NULL, 'https://www.senaristbir.org.tr/movie/hayalet-127'),
  ('hayalet', 'publisher-murat-ozdemir', 'Murat Özdemir', 'actor', NULL, 'https://www.senaristbir.org.tr/movie/hayalet-127'),
  ('hayalet', 'publisher-erol-demiroz', 'Erol Demiröz', 'actor', 'Şefik', 'https://www.senaristbir.org.tr/movie/hayalet-127'),
  ('hayalet', 'publisher-nurinisa-yildirim', 'Nurinisa Yıldırım', 'actor', NULL, 'https://www.senaristbir.org.tr/movie/hayalet-127'),
  ('hayalet', 'publisher-pinar-ogun', 'Pınar Öğün', 'actor', NULL, 'https://www.senaristbir.org.tr/movie/hayalet-127'),
  ('hayalet', 'publisher-ferhat-dogan', 'Ferhat Doğan', 'actor', NULL, 'https://www.senaristbir.org.tr/movie/hayalet-127'),
  ('hayalet', 'publisher-cemal-san', 'Cemal Şan', 'director', NULL, 'https://www.senaristbir.org.tr/movie/hayalet-127'),
  ('hayalet', 'publisher-cem-gorgec', 'Cem Görgeç', 'writer', NULL, 'https://www.senaristbir.org.tr/movie/hayalet-127'),
  ('hayalet', 'publisher-selim-cenk-bogatur', 'Selim Cenk Boğatur', 'writer', NULL, 'https://www.senaristbir.org.tr/movie/hayalet-127'),
  ('hayalet', 'publisher-meric-demiray', 'Meriç Demiray', 'writer', NULL, 'https://www.senaristbir.org.tr/movie/hayalet-127'),
  ('hayalet', 'publisher-baris-erdogan', 'Barış Erdoğan', 'writer', NULL, 'https://www.senaristbir.org.tr/movie/hayalet-127'),
  ('seni-cok-ozledim', 'tvmaze-137606', 'Zuhal Olcay', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/seni-cok-ozledim/'),
  ('seni-cok-ozledim', 'tvmaze-164564', 'Tuba Ünsal', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/seni-cok-ozledim/'),
  ('seni-cok-ozledim', 'tvmaze-97611', 'Kaan Urgancıoğlu', 'actor', 'Ateş Erturç', 'https://www.castmedya.net/projeler/arsiv/seni-cok-ozledim/'),
  ('seni-cok-ozledim', 'tvmaze-138431', 'Ege Aydan', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/seni-cok-ozledim/'),
  ('seni-cok-ozledim', 'tvmaze-136985', 'Emre Kınay', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/seni-cok-ozledim/'),
  ('seni-cok-ozledim', 'tvmaze-134334', 'Mahir Günşiray', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/seni-cok-ozledim/'),
  ('seni-cok-ozledim', 'tvmaze-136305', 'Ali Düşenkalkar', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/seni-cok-ozledim/'),
  ('seni-cok-ozledim', 'tvmaze-133947', 'Erdal Beşikçioğlu', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/seni-cok-ozledim/'),
  ('seni-cok-ozledim', 'publisher-belit-ozukan', 'Belit Özükan', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/seni-cok-ozledim/'),
  ('seni-cok-ozledim', 'tvmaze-136967', 'Bilge Şen', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/seni-cok-ozledim/'),
  ('seni-cok-ozledim', 'publisher-dilek-gokcin', 'Dilek Gökçin', 'director', NULL, 'https://www.castmedya.net/projeler/arsiv/seni-cok-ozledim/'),
  ('seni-cok-ozledim', 'publisher-nihat-durak', 'Nihat Durak', 'director', NULL, 'https://www.castmedya.net/projeler/arsiv/seni-cok-ozledim/'),
  ('seni-cok-ozledim', 'publisher-suheyla-acar-kalyoncu', 'Süheyla Acar Kalyoncu', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/seni-cok-ozledim/'),
  ('seni-cok-ozledim', 'publisher-nihat-durak', 'Nihat Durak', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/seni-cok-ozledim/'),
  ('butun-cocuklarim', 'publisher-kadir-inanir', 'Kadir İnanır', 'actor', 'Ali Yahya', 'https://www.sinematurk.com/film/8519-butun-cocuklarim/'),
  ('butun-cocuklarim', 'publisher-julide-kural', 'Jülide Kural', 'actor', 'Bahşende Aydoğdu', 'https://www.sinematurk.com/film/8519-butun-cocuklarim/'),
  ('butun-cocuklarim', 'tvmaze-190302', 'Filiz Taçbaş', 'actor', 'Heja', 'https://www.sinematurk.com/film/8519-butun-cocuklarim/'),
  ('butun-cocuklarim', 'tvmaze-166067', 'Menderes Samancılar', 'actor', 'Ahmet Kıroğlu', 'https://www.sinematurk.com/film/8519-butun-cocuklarim/'),
  ('butun-cocuklarim', 'publisher-bahar-erdeniz', 'Bahar Erdeniz', 'actor', 'Feryal', 'https://www.sinematurk.com/film/8519-butun-cocuklarim/'),
  ('butun-cocuklarim', 'publisher-almila-uluer', 'Almıla Uluer', 'actor', 'Zührenaz', 'https://www.sinematurk.com/film/8519-butun-cocuklarim/'),
  ('butun-cocuklarim', 'tvmaze-152007', 'Ufuk Özkan', 'actor', NULL, 'https://www.sinematurk.com/film/8519-butun-cocuklarim/'),
  ('butun-cocuklarim', 'publisher-isil-sergen', 'Işıl Sergen', 'actor', 'Ela', 'https://www.sinematurk.com/film/8519-butun-cocuklarim/'),
  ('butun-cocuklarim', 'tvmaze-137847', 'Murat Yıldırım', 'actor', 'Mesut Kıroğlu', 'https://www.sinematurk.com/film/8519-butun-cocuklarim/'),
  ('butun-cocuklarim', 'tvmaze-204982', 'Demet Evgar', 'actor', 'Eyşan', 'https://www.sinematurk.com/film/8519-butun-cocuklarim/'),
  ('butun-cocuklarim', 'publisher-ruzgar-erkoclar', 'Rüzgar Erkoçlar', 'actor', 'Irmak Kıroğlu', 'https://www.sinematurk.com/film/8519-butun-cocuklarim/'),
  ('butun-cocuklarim', 'publisher-nilufer-silsupur', 'Nilüfer Silsüpür', 'actor', 'Mathilda', 'https://www.sinematurk.com/film/8519-butun-cocuklarim/'),
  ('butun-cocuklarim', 'publisher-bersun-gorica', 'Bersun Goriça', 'actor', 'Emine', 'https://www.sinematurk.com/film/8519-butun-cocuklarim/'),
  ('butun-cocuklarim', 'tvmaze-141152', 'Aliye Uzunatağan', 'actor', 'Hülda', 'https://www.sinematurk.com/film/8519-butun-cocuklarim/'),
  ('butun-cocuklarim', 'tvmaze-134644', 'İştar Gökseven', 'actor', 'İsmail Aksu', 'https://www.sinematurk.com/film/8519-butun-cocuklarim/'),
  ('butun-cocuklarim', 'publisher-nevzat-senol', 'Nevzat Şenol', 'actor', 'Cevdet', 'https://www.sinematurk.com/film/8519-butun-cocuklarim/'),
  ('butun-cocuklarim', 'publisher-guzin-coragan', 'Güzin Çorağan', 'actor', 'Fahriye', 'https://www.sinematurk.com/film/8519-butun-cocuklarim/'),
  ('butun-cocuklarim', 'tvmaze-186343', 'Ceren Benderlioğlu', 'actor', NULL, 'https://www.sinematurk.com/film/8519-butun-cocuklarim/'),
  ('butun-cocuklarim', 'tvmaze-127885', 'Barış Kılıç', 'actor', 'Aybars', 'https://www.sinematurk.com/film/8519-butun-cocuklarim/'),
  ('butun-cocuklarim', 'wikidata-q21525123', 'Faruk Teber', 'director', NULL, 'https://www.sinematurk.com/film/8519-butun-cocuklarim/'),
  ('butun-cocuklarim', 'publisher-gamze-ozer', 'Gamze Özer', 'writer', NULL, 'https://www.sinematurk.com/film/8519-butun-cocuklarim/')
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
