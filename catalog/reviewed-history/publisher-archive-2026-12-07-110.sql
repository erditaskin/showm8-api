-- TRT 1 broadcast runs. TRT Avaz identifies the Cologne storyline, with 12 episodes in its original broadcast.
-- TRT Nostalji uses the Bir Yastıkta title and combined numbering for a separate archive playlist.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('gurbette-ask-bir-yastikta', 'Gurbette Aşk: Bir Yastıkta', 2013, 'Komedi', 'comedy', 'https://www.trtavaz.com.tr/program/gurbette-ask-bir-yastikta/34270', 'https://www.diziler.com/haber/bir-dizinin-daha-ekran-macerasi-cok-kisa-surdu-12357', ARRAY[12], 'TRT 1'),
  ('gonul-hirsizi', 'Gönül Hırsızı', 2013, 'Komedi', 'comedy', 'https://www.sinematurk.com/film/51198-goenuel-hirsizi', 'https://www.diziler.com/dizi/gonul-hirsizi/videolari', ARRAY[19], 'TRT 1');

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
  ('gurbette-ask-bir-yastikta', 'tvmaze-142225', 'Cezmi Baskın', 'actor', NULL, 'https://www.trtavaz.com.tr/program/gurbette-ask-bir-yastikta/34270'),
  ('gurbette-ask-bir-yastikta', 'tvmaze-136318', 'Gökhan Alkan', 'actor', NULL, 'https://www.trtavaz.com.tr/program/gurbette-ask-bir-yastikta/34270'),
  ('gurbette-ask-bir-yastikta', 'tvmaze-134641', 'Müge Boz', 'actor', NULL, 'https://www.trtavaz.com.tr/program/gurbette-ask-bir-yastikta/34270'),
  ('gurbette-ask-bir-yastikta', 'tvmaze-138986', 'Wilma Elles', 'actor', NULL, 'https://www.trtavaz.com.tr/program/gurbette-ask-bir-yastikta/34270'),
  ('gurbette-ask-bir-yastikta', 'tvmaze-137520', 'Serhat Özcan', 'actor', NULL, 'https://www.trtavaz.com.tr/program/gurbette-ask-bir-yastikta/34270'),
  ('gurbette-ask-bir-yastikta', 'tvmaze-190299', 'Sinan Çalışkanoğlu', 'actor', NULL, 'https://www.trtavaz.com.tr/program/gurbette-ask-bir-yastikta/34270'),
  ('gurbette-ask-bir-yastikta', 'tvmaze-209125', 'Zuhal Yalçın', 'actor', NULL, 'https://www.trtavaz.com.tr/program/gurbette-ask-bir-yastikta/34270'),
  ('gurbette-ask-bir-yastikta', 'tvmaze-143145', 'Bihter Dinçel', 'actor', NULL, 'https://www.trtavaz.com.tr/program/gurbette-ask-bir-yastikta/34270'),
  ('gurbette-ask-bir-yastikta', 'tvmaze-209873', 'Sina Özer', 'actor', NULL, 'https://www.trtavaz.com.tr/program/gurbette-ask-bir-yastikta/34270'),
  ('gurbette-ask-bir-yastikta', 'publisher-erdem-bas', 'Erdem Baş', 'actor', NULL, 'https://www.trtavaz.com.tr/program/gurbette-ask-bir-yastikta/34270'),
  ('gurbette-ask-bir-yastikta', 'publisher-derya-ucar', 'Derya Uçar', 'actor', NULL, 'https://www.trtavaz.com.tr/program/gurbette-ask-bir-yastikta/34270'),
  ('gurbette-ask-bir-yastikta', 'tvmaze-376912', 'Derya Beşerler', 'actor', NULL, 'https://www.trtavaz.com.tr/program/gurbette-ask-bir-yastikta/34270'),
  ('gurbette-ask-bir-yastikta', 'publisher-silay-unal', 'Sılay Ünal', 'actor', NULL, 'https://www.trtavaz.com.tr/program/gurbette-ask-bir-yastikta/34270'),
  ('gurbette-ask-bir-yastikta', 'publisher-emre-cilasun', 'Emre Cilasun', 'actor', NULL, 'https://www.trtavaz.com.tr/program/gurbette-ask-bir-yastikta/34270'),
  ('gurbette-ask-bir-yastikta', 'publisher-metin-yildirim', 'Metin Yıldırım', 'actor', NULL, 'https://www.trtavaz.com.tr/program/gurbette-ask-bir-yastikta/34270'),
  ('gurbette-ask-bir-yastikta', 'publisher-kaan-yilmaz', 'Kaan Yılmaz', 'actor', NULL, 'https://www.trtavaz.com.tr/program/gurbette-ask-bir-yastikta/34270'),
  ('gurbette-ask-bir-yastikta', 'tvmaze-98166', 'Kerem Fırtına', 'actor', NULL, 'https://www.trtavaz.com.tr/program/gurbette-ask-bir-yastikta/34270'),
  ('gurbette-ask-bir-yastikta', 'publisher-hamdi-alkan', 'Hamdi Alkan', 'director', NULL, 'https://www.trtavaz.com.tr/program/gurbette-ask-bir-yastikta/34270'),
  ('gurbette-ask-bir-yastikta', 'pilot-caner-guler', 'Caner Güler', 'writer', NULL, 'https://www.trtavaz.com.tr/program/gurbette-ask-bir-yastikta/34270'),
  ('gurbette-ask-bir-yastikta', 'publisher-omer-pinar', 'Ömer Pınar', 'writer', NULL, 'https://www.trtavaz.com.tr/program/gurbette-ask-bir-yastikta/34270'),
  ('gurbette-ask-bir-yastikta', 'publisher-volkan-girgin', 'Volkan Girgin', 'writer', NULL, 'https://www.trtavaz.com.tr/program/gurbette-ask-bir-yastikta/34270'),
  ('gonul-hirsizi', 'tvmaze-190884', 'Hasan Kaçan', 'actor', 'Nadir', 'https://www.sinematurk.com/film/51198-goenuel-hirsizi'),
  ('gonul-hirsizi', 'tvmaze-139162', 'Cem Kılıç', 'actor', 'Tarık', 'https://www.sinematurk.com/film/51198-goenuel-hirsizi'),
  ('gonul-hirsizi', 'publisher-tugce-kazaz', 'Tuğçe Kazaz', 'actor', 'Hülya', 'https://www.sinematurk.com/film/51198-goenuel-hirsizi'),
  ('gonul-hirsizi', 'publisher-nurcan-eren', 'Nurcan Eren', 'actor', NULL, 'https://www.sinematurk.com/film/51198-goenuel-hirsizi'),
  ('gonul-hirsizi', 'publisher-fatih-kacan', 'Fatih Kaçan', 'actor', NULL, 'https://www.sinematurk.com/film/51198-goenuel-hirsizi'),
  ('gonul-hirsizi', 'tvmaze-154210', 'İpek Tenolcay', 'actor', NULL, 'https://www.sinematurk.com/film/51198-goenuel-hirsizi'),
  ('gonul-hirsizi', 'tvmaze-193585', 'Mehtap Bayrı', 'actor', NULL, 'https://www.sinematurk.com/film/51198-goenuel-hirsizi'),
  ('gonul-hirsizi', 'tvmaze-138252', 'Esin Civangil', 'actor', NULL, 'https://www.sinematurk.com/film/51198-goenuel-hirsizi'),
  ('gonul-hirsizi', 'tvmaze-186335', 'Yıldırım Memişoğlu', 'actor', NULL, 'https://www.sinematurk.com/film/51198-goenuel-hirsizi'),
  ('gonul-hirsizi', 'tvmaze-137901', 'Birsen Dürülü', 'actor', NULL, 'https://www.sinematurk.com/film/51198-goenuel-hirsizi'),
  ('gonul-hirsizi', 'tvmaze-161313', 'Özge Sezince', 'actor', NULL, 'https://www.sinematurk.com/film/51198-goenuel-hirsizi'),
  ('gonul-hirsizi', 'publisher-mesutcan-tomay', 'Mesutcan Tomay', 'actor', NULL, 'https://www.sinematurk.com/film/51198-goenuel-hirsizi'),
  ('gonul-hirsizi', 'tvmaze-136608', 'Gökhan Karacık', 'actor', NULL, 'https://www.sinematurk.com/film/51198-goenuel-hirsizi'),
  ('gonul-hirsizi', 'publisher-ismail-kavrakoglu', 'İsmail Kavrakoğlu', 'actor', NULL, 'https://www.sinematurk.com/film/51198-goenuel-hirsizi'),
  ('gonul-hirsizi', 'publisher-sive-senozen', 'Şive Şenözen', 'actor', NULL, 'https://www.sinematurk.com/film/51198-goenuel-hirsizi'),
  ('gonul-hirsizi', 'publisher-enes-atis', 'Enes Atış', 'actor', NULL, 'https://www.sinematurk.com/film/51198-goenuel-hirsizi'),
  ('gonul-hirsizi', 'publisher-emine-sarikaya', 'Emine Sarıkaya', 'actor', NULL, 'https://www.sinematurk.com/film/51198-goenuel-hirsizi'),
  ('gonul-hirsizi', 'tvmaze-218170', 'Yavuz Çetin', 'actor', NULL, 'https://www.sinematurk.com/film/51198-goenuel-hirsizi'),
  ('gonul-hirsizi', 'publisher-ayhan-ozen', 'Ayhan Özen', 'director', NULL, 'https://www.sinematurk.com/film/51198-goenuel-hirsizi'),
  ('gonul-hirsizi', 'publisher-yahya-samanci', 'Yahya Samancı', 'director', NULL, 'https://www.sinematurk.com/film/51198-goenuel-hirsizi'),
  ('gonul-hirsizi', 'tvmaze-190884', 'Hasan Kaçan', 'writer', NULL, 'https://www.sinematurk.com/film/51198-goenuel-hirsizi'),
  ('gonul-hirsizi', 'publisher-baykut-badem', 'Baykut Badem', 'writer', NULL, 'https://www.sinematurk.com/film/51198-goenuel-hirsizi'),
  ('gonul-hirsizi', 'publisher-filiz-ekinci', 'Filiz Ekinci', 'writer', NULL, 'https://www.sinematurk.com/film/51198-goenuel-hirsizi'),
  ('gonul-hirsizi', 'publisher-ali-ugur-kacan', 'Ali Uğur Kaçan', 'writer', NULL, 'https://www.sinematurk.com/film/51198-goenuel-hirsizi')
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
