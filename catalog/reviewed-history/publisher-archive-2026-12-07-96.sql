-- TRT tabii episode archives verify both totals.
-- Mavi Kelebekler additional credits: https://www.senaristbir.org.tr/movie/mavi-kelebekler-308
-- Mor Menekşeler TRT catalogue: https://cdn-i.pr.trt.com.tr/trtsales/g/trt-sales-drama-2025.pdf#page=54
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('mavi-kelebekler', 'Mavi Kelebekler', 2011, 'Drama', 'drama', 'https://www.sinematurk.com/film/45002-mavi-kelebekler', 'https://www.tabii.com/en/detail/188735/mavi-kelebekler', ARRAY[26], 'TRT 1'),
  ('mor-menekseler', 'Mor Menekşeler', 2011, 'Drama', 'drama', 'https://www.sinematurk.com/film/44906-mor-menekseler', 'https://www.tabii.com/tr/detail/8390/mor-menekseler', ARRAY[29], 'TRT 1');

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
  ('mavi-kelebekler', 'tvmaze-502026', 'Oya Okar', 'actor', NULL, 'https://www.sinematurk.com/film/45002-mavi-kelebekler'),
  ('mavi-kelebekler', 'tvmaze-113567', 'Yunus Emre Yıldırımer', 'actor', NULL, 'https://www.sinematurk.com/film/45002-mavi-kelebekler'),
  ('mavi-kelebekler', 'tvmaze-190931', 'Cahit Gök', 'actor', NULL, 'https://www.sinematurk.com/film/45002-mavi-kelebekler'),
  ('mavi-kelebekler', 'tvmaze-152103', 'Gamze Topuz', 'actor', NULL, 'https://www.sinematurk.com/film/45002-mavi-kelebekler'),
  ('mavi-kelebekler', 'tvmaze-101026', 'Sarp Akkaya', 'actor', NULL, 'https://www.sinematurk.com/film/45002-mavi-kelebekler'),
  ('mavi-kelebekler', 'publisher-fikret-yildirim-urag', 'Fikret Yıldırım Urağ', 'actor', NULL, 'https://www.sinematurk.com/film/45002-mavi-kelebekler'),
  ('mavi-kelebekler', 'tvmaze-137612', 'Itır Esen', 'actor', NULL, 'https://www.sinematurk.com/film/45002-mavi-kelebekler'),
  ('mavi-kelebekler', 'tvmaze-154210', 'İpek Tenolcay', 'actor', NULL, 'https://www.sinematurk.com/film/45002-mavi-kelebekler'),
  ('mavi-kelebekler', 'tvmaze-193601', 'Ruhi Sarı', 'actor', NULL, 'https://www.sinematurk.com/film/45002-mavi-kelebekler'),
  ('mavi-kelebekler', 'publisher-recep-aktug', 'Recep Aktuğ', 'actor', NULL, 'https://www.sinematurk.com/film/45002-mavi-kelebekler'),
  ('mavi-kelebekler', 'publisher-mehmet-ulay', 'Mehmet Ulay', 'actor', NULL, 'https://www.sinematurk.com/film/45002-mavi-kelebekler'),
  ('mavi-kelebekler', 'tvmaze-137657', 'Barış Çakmak', 'actor', NULL, 'https://www.sinematurk.com/film/45002-mavi-kelebekler'),
  ('mavi-kelebekler', 'publisher-munir-akca', 'Münir Akça', 'actor', NULL, 'https://www.sinematurk.com/film/45002-mavi-kelebekler'),
  ('mavi-kelebekler', 'publisher-ozgul-sagdic', 'Özgül Sağdıç', 'actor', NULL, 'https://www.sinematurk.com/film/45002-mavi-kelebekler'),
  ('mavi-kelebekler', 'publisher-bahar-yanilmaz', 'Bahar Yanılmaz', 'actor', NULL, 'https://www.sinematurk.com/film/45002-mavi-kelebekler'),
  ('mavi-kelebekler', 'tvmaze-209336', 'Suzan Kardeş', 'actor', NULL, 'https://www.sinematurk.com/film/45002-mavi-kelebekler'),
  ('mavi-kelebekler', 'publisher-reyhan-ilhan', 'Reyhan İlhan', 'actor', NULL, 'https://www.sinematurk.com/film/45002-mavi-kelebekler'),
  ('mavi-kelebekler', 'publisher-yagiz-atakan-savas', 'Yağız Atakan Savaş', 'actor', NULL, 'https://www.sinematurk.com/film/45002-mavi-kelebekler'),
  ('mavi-kelebekler', 'tvmaze-136319', 'Yiğit Kirazcı', 'actor', NULL, 'https://www.sinematurk.com/film/45002-mavi-kelebekler'),
  ('mavi-kelebekler', 'tvmaze-139226', 'Eren Hacısalihoğlu', 'actor', NULL, 'https://www.sinematurk.com/film/45002-mavi-kelebekler'),
  ('mavi-kelebekler', 'publisher-huban-oztoprak', 'Huban Öztoprak', 'actor', NULL, 'https://www.sinematurk.com/film/45002-mavi-kelebekler'),
  ('mavi-kelebekler', 'publisher-feyza-cipa', 'Feyza Çıpa', 'actor', NULL, 'https://www.sinematurk.com/film/45002-mavi-kelebekler'),
  ('mavi-kelebekler', 'publisher-bigdem-karavus', 'Biğdem Karavus', 'actor', NULL, 'https://www.sinematurk.com/film/45002-mavi-kelebekler'),
  ('mavi-kelebekler', 'tvmaze-158521', 'Taner Turan', 'actor', NULL, 'https://www.sinematurk.com/film/45002-mavi-kelebekler'),
  ('mavi-kelebekler', 'tvmaze-138237', 'Fahri Öztezcan', 'actor', NULL, 'https://www.sinematurk.com/film/45002-mavi-kelebekler'),
  ('mavi-kelebekler', 'publisher-ege-gurel', 'Ege Gürel', 'actor', NULL, 'https://www.sinematurk.com/film/45002-mavi-kelebekler'),
  ('mavi-kelebekler', 'tvmaze-138234', 'Nurettin Sönmez', 'actor', NULL, 'https://www.sinematurk.com/film/45002-mavi-kelebekler'),
  ('mavi-kelebekler', 'publisher-ahsen-yoldemir', 'Ahsen Yoldemir', 'actor', NULL, 'https://www.sinematurk.com/film/45002-mavi-kelebekler'),
  ('mavi-kelebekler', 'publisher-yasemin-turkmenli', 'Yasemin Türkmenli', 'director', NULL, 'https://www.sinematurk.com/film/45002-mavi-kelebekler'),
  ('mavi-kelebekler', 'wikidata-q6047643', 'Metin Balekoğlu', 'director', NULL, 'https://www.sinematurk.com/film/45002-mavi-kelebekler'),
  ('mavi-kelebekler', 'publisher-feza-dogru', 'Feza Doğru', 'writer', NULL, 'https://www.sinematurk.com/film/45002-mavi-kelebekler'),
  ('mavi-kelebekler', 'publisher-mujdan-kayserli', 'Müjdan Kayserli', 'writer', NULL, 'https://www.sinematurk.com/film/45002-mavi-kelebekler'),
  ('mavi-kelebekler', 'publisher-didem-ayberkin', 'Didem Ayberkin', 'writer', NULL, 'https://www.sinematurk.com/film/45002-mavi-kelebekler'),
  ('mavi-kelebekler', 'publisher-ayhan-sonyurek', 'Ayhan Sonyürek', 'writer', NULL, 'https://www.sinematurk.com/film/45002-mavi-kelebekler'),
  ('mavi-kelebekler', 'publisher-aysegul-vizdiklar', 'Ayşegül Vızdıklar', 'writer', NULL, 'https://www.sinematurk.com/film/45002-mavi-kelebekler'),
  ('mavi-kelebekler', 'publisher-funda-cetin', 'Funda Çetin', 'writer', NULL, 'https://www.sinematurk.com/film/45002-mavi-kelebekler'),
  ('mavi-kelebekler', 'publisher-hale-calap', 'Hale Çalap', 'writer', NULL, 'https://www.sinematurk.com/film/45002-mavi-kelebekler'),
  ('mavi-kelebekler', 'publisher-umit-demiray', 'Ümit Demiray', 'writer', NULL, 'https://www.sinematurk.com/film/45002-mavi-kelebekler'),
  ('mor-menekseler', 'tvmaze-158207', 'Sarp Levendoğlu', 'actor', 'Kabadayı Akif', 'https://www.sinematurk.com/film/44906-mor-menekseler'),
  ('mor-menekseler', 'tvmaze-137988', 'Umut Kurt', 'actor', 'Hayali Ömer', 'https://www.sinematurk.com/film/44906-mor-menekseler'),
  ('mor-menekseler', 'publisher-omur-arpaci', 'Ömür Arpacı', 'actor', 'Sarı Fikret', 'https://www.sinematurk.com/film/44906-mor-menekseler'),
  ('mor-menekseler', 'tvmaze-137997', 'Güven Kıraç', 'actor', 'Fakir Şükrü', 'https://www.sinematurk.com/film/44906-mor-menekseler'),
  ('mor-menekseler', 'tvmaze-199148', 'Sinan Tuzcu', 'actor', 'Dedo', 'https://www.sinematurk.com/film/44906-mor-menekseler'),
  ('mor-menekseler', 'tvmaze-134633', 'Zafer Algöz', 'actor', 'Yorgancı İshak', 'https://www.sinematurk.com/film/44906-mor-menekseler'),
  ('mor-menekseler', 'publisher-aycin-inci', 'Ayçin İnci', 'actor', 'Köfte Leman', 'https://www.sinematurk.com/film/44906-mor-menekseler'),
  ('mor-menekseler', 'tvmaze-139615', 'Nilay Deniz', 'actor', 'Cevriye', 'https://www.sinematurk.com/film/44906-mor-menekseler'),
  ('mor-menekseler', 'publisher-elvin-besikcioglu', 'Elvin Beşikçioğlu', 'actor', 'Faika', 'https://www.sinematurk.com/film/44906-mor-menekseler'),
  ('mor-menekseler', 'tvmaze-137993', 'Fatih Koyunoğlu', 'actor', 'Vedat', 'https://www.sinematurk.com/film/44906-mor-menekseler'),
  ('mor-menekseler', 'publisher-nihan-okutucu', 'Nihan Okutucu', 'actor', 'Sabiha', 'https://www.sinematurk.com/film/44906-mor-menekseler'),
  ('mor-menekseler', 'publisher-askin-senol', 'Aşkın Şenol', 'actor', 'Fuat', 'https://www.sinematurk.com/film/44906-mor-menekseler'),
  ('mor-menekseler', 'publisher-arif-piskin', 'Arif Pişkin', 'actor', 'Rüstem', 'https://www.sinematurk.com/film/44906-mor-menekseler'),
  ('mor-menekseler', 'publisher-enis-yildiz', 'Enis Yıldız', 'actor', 'Niyazi', 'https://www.sinematurk.com/film/44906-mor-menekseler'),
  ('mor-menekseler', 'tvmaze-137495', 'Ebru Helvacıoğlu', 'actor', 'Feride', 'https://www.sinematurk.com/film/44906-mor-menekseler'),
  ('mor-menekseler', 'tvmaze-193560', 'Gökhan Kıraç', 'actor', 'Osep', 'https://www.sinematurk.com/film/44906-mor-menekseler'),
  ('mor-menekseler', 'tvmaze-139007', 'İsmail Demirci', 'actor', 'Harun', 'https://www.sinematurk.com/film/44906-mor-menekseler'),
  ('mor-menekseler', 'tvmaze-137623', 'Erdal Özyağcılar', 'actor', 'Sakallı İsrafil', 'https://www.sinematurk.com/film/44906-mor-menekseler'),
  ('mor-menekseler', 'pilot-serdar-akar', 'Serdar Akar', 'director', NULL, 'https://www.sinematurk.com/film/44906-mor-menekseler'),
  ('mor-menekseler', 'publisher-levent-cantek', 'Levent Cantek', 'writer', NULL, 'https://www.sinematurk.com/film/44906-mor-menekseler')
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
