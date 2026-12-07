-- Turkish series verified against the TRT archive and contemporaneous broadcast sources.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('catalli-koy', 'Çatallı Köy', 1989, 'Drama', 'drama', 'https://www.gastearsivi.com/gazete/tvde7gun/1989-07-23/10', 'https://www.emirdagvakfi.org/uploads/content/21f2b12bac.pdf#page=75', ARRAY[3], 'TRT 1'),
  ('bay-alkolu-takdimimdir', 'Bay Alkolü Takdimimdir', 1985, 'Drama', 'drama', 'https://sineevren.com/film/7469-bay-alkolue-takdimimdir', 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/4/7/4', ARRAY[3], 'TRT 1'),
  ('fosforlu-cevriye-1989', 'Fosforlu Cevriye', 1989, 'Drama', 'drama', 'https://www.gastearsivi.com/gazete/milliyet2/1989-10-30/18', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/2001/1/17/16', ARRAY[4], 'TRT 1'),
  ('gecmis-bahar-mimozalari', 'Geçmiş Bahar Mimozaları', 1989, 'Drama', 'drama', 'https://www.sinemalar.com/film/5840/gecmis-bahar-mimozalari', 'https://www.youtube.com/watch?v=_ie81IYiTSM', ARRAY[9], 'TRT 1');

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
  ('catalli-koy', 'publisher-reha-yeprem', 'Reha Yeprem', 'actor', 'Veli', 'https://www.gastearsivi.com/gazete/tvde7gun/1989-07-23/10'),
  ('catalli-koy', 'publisher-nergis-tekin', 'Nergis Tekin', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1989-07-23/10'),
  ('catalli-koy', 'publisher-atilla-yigit', 'Atilla Yiğit', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1989-07-23/10'),
  ('catalli-koy', 'publisher-esref-kolcak', 'Eşref Kolçak', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1989-07-23/10'),
  ('catalli-koy', 'publisher-tulay-ilden', 'Tülay İlden', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1989-07-23/10'),
  ('catalli-koy', 'publisher-savas-taner', 'Savaş Taner', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1989-07-23/10'),
  ('catalli-koy', 'publisher-engin-inal', 'Engin İnal', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1989-07-23/10'),
  ('catalli-koy', 'publisher-asuman-arsan', 'Asuman Arsan', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1989-07-23/10'),
  ('catalli-koy', 'publisher-adem-ayral', 'Adem Ayral', 'director', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1989-07-23/10'),
  ('catalli-koy', 'publisher-cetin-izzet-ozkaya', 'Çetin İzzet Özkaya', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1989-07-23/10'),
  ('bay-alkolu-takdimimdir', 'publisher-engin-cezzar', 'Engin Cezzar', 'actor', 'Halit Çapın', 'https://sineevren.com/film/7469-bay-alkolue-takdimimdir'),
  ('bay-alkolu-takdimimdir', 'tvmaze-130946', 'Aydan Şener', 'actor', 'Derya', 'https://sineevren.com/film/7469-bay-alkolue-takdimimdir'),
  ('bay-alkolu-takdimimdir', 'tvmaze-189250', 'Nur Sürer', 'actor', 'Gül', 'https://sineevren.com/film/7469-bay-alkolue-takdimimdir'),
  ('bay-alkolu-takdimimdir', 'tvmaze-142229', 'Müge Akyamaç', 'actor', 'Günay', 'https://sineevren.com/film/7469-bay-alkolue-takdimimdir'),
  ('bay-alkolu-takdimimdir', 'publisher-kutay-kokturk', 'Kutay Köktürk', 'actor', 'Fikret', 'https://sineevren.com/film/7469-bay-alkolue-takdimimdir'),
  ('bay-alkolu-takdimimdir', 'publisher-lara-sayilgan', 'Lara Sayılgan', 'actor', 'Melis', 'https://sineevren.com/film/7469-bay-alkolue-takdimimdir'),
  ('bay-alkolu-takdimimdir', 'tvmaze-181212', 'Salih Kalyon', 'actor', 'Haluk', 'https://sineevren.com/film/7469-bay-alkolue-takdimimdir'),
  ('bay-alkolu-takdimimdir', 'publisher-nuran-aksoy', 'Nuran Aksoy', 'actor', NULL, 'https://sineevren.com/film/7469-bay-alkolue-takdimimdir'),
  ('bay-alkolu-takdimimdir', 'publisher-ertugrul-bilda', 'Ertuğrul Bilda', 'actor', NULL, 'https://sineevren.com/film/7469-bay-alkolue-takdimimdir'),
  ('bay-alkolu-takdimimdir', 'publisher-aydan-burhan', 'Aydan Burhan', 'actor', NULL, 'https://sineevren.com/film/7469-bay-alkolue-takdimimdir'),
  ('bay-alkolu-takdimimdir', 'publisher-orhan-cagman', 'Orhan Çağman', 'actor', 'Beton Salih', 'https://sineevren.com/film/7469-bay-alkolue-takdimimdir'),
  ('bay-alkolu-takdimimdir', 'publisher-yasar-seriner', 'Yaşar Seriner', 'director', NULL, 'https://sineevren.com/film/7469-bay-alkolue-takdimimdir'),
  ('bay-alkolu-takdimimdir', 'publisher-yalcin-yelence', 'Yalçın Yelence', 'writer', NULL, 'https://sineevren.com/film/7469-bay-alkolue-takdimimdir'),
  ('bay-alkolu-takdimimdir', 'publisher-hasmet-zeybek', 'Haşmet Zeybek', 'writer', NULL, 'https://sineevren.com/film/7469-bay-alkolue-takdimimdir'),
  ('fosforlu-cevriye-1989', 'publisher-mujgan-ozsan', 'Müjgân Özsan', 'actor', 'Cevriye', 'https://www.gastearsivi.com/gazete/milliyet2/1989-10-30/18'),
  ('fosforlu-cevriye-1989', 'tvmaze-138431', 'Ege Aydan', 'actor', 'Adam', 'https://www.gastearsivi.com/gazete/milliyet2/1989-10-30/18'),
  ('fosforlu-cevriye-1989', 'publisher-aydan-burhan', 'Aydan Burhan', 'actor', 'Marika', 'https://www.gastearsivi.com/gazete/milliyet2/1989-10-30/18'),
  ('fosforlu-cevriye-1989', 'tvmaze-321465', 'Metin Çekmez', 'actor', 'Cafcaf Ömer', 'https://www.gastearsivi.com/gazete/milliyet2/1989-10-30/18'),
  ('fosforlu-cevriye-1989', 'publisher-ahmet-acan', 'Ahmet Açan', 'actor', 'Madrabaz Nuri', 'https://www.gastearsivi.com/gazete/milliyet2/1989-10-30/18'),
  ('fosforlu-cevriye-1989', 'publisher-sait-sokmen', 'Sait Sökmen', 'actor', 'Zombi Recep', 'https://www.gastearsivi.com/gazete/milliyet2/1989-10-30/18'),
  ('fosforlu-cevriye-1989', 'publisher-atacan-arseven', 'Atacan Arseven', 'actor', NULL, 'https://www.gastearsivi.com/gazete/milliyet2/1989-10-30/18'),
  ('fosforlu-cevriye-1989', 'publisher-umit-elci', 'Ümit Elçi', 'director', NULL, 'https://www.gastearsivi.com/gazete/milliyet2/1989-10-30/18'),
  ('fosforlu-cevriye-1989', 'publisher-umit-elci', 'Ümit Elçi', 'writer', NULL, 'https://www.gastearsivi.com/gazete/milliyet2/1989-10-30/18'),
  ('gecmis-bahar-mimozalari', 'publisher-filiz-akin', 'Filiz Akın', 'actor', 'Hümeyra', 'https://www.sinemalar.com/film/5840/gecmis-bahar-mimozalari'),
  ('gecmis-bahar-mimozalari', 'publisher-rutkay-aziz', 'Rutkay Aziz', 'actor', 'Önder', 'https://www.sinemalar.com/film/5840/gecmis-bahar-mimozalari'),
  ('gecmis-bahar-mimozalari', 'publisher-ceylan-palay', 'Ceylan Palay', 'actor', 'Esen', 'https://www.sinemalar.com/film/5840/gecmis-bahar-mimozalari'),
  ('gecmis-bahar-mimozalari', 'pilot-musfik-kenter', 'Müşfik Kenter', 'actor', 'Feridun', 'https://www.sinemalar.com/film/5840/gecmis-bahar-mimozalari'),
  ('gecmis-bahar-mimozalari', 'tvmaze-136990', 'Musa Uzunlar', 'actor', NULL, 'https://www.sinemalar.com/film/5840/gecmis-bahar-mimozalari'),
  ('gecmis-bahar-mimozalari', 'publisher-atil-inac', 'Atıl İnaç', 'actor', NULL, 'https://www.sinemalar.com/film/5840/gecmis-bahar-mimozalari'),
  ('gecmis-bahar-mimozalari', 'tvmaze-137229', 'Nurseli İdiz', 'actor', NULL, 'https://www.sinemalar.com/film/5840/gecmis-bahar-mimozalari'),
  ('gecmis-bahar-mimozalari', 'tvmaze-136950', 'Mehmet Günsür', 'actor', NULL, 'https://www.sinemalar.com/film/5840/gecmis-bahar-mimozalari'),
  ('gecmis-bahar-mimozalari', 'publisher-oya-sensev', 'Oya Sensev', 'actor', NULL, 'https://www.sinemalar.com/film/5840/gecmis-bahar-mimozalari'),
  ('gecmis-bahar-mimozalari', 'tvmaze-197121', 'Can Kolukısa', 'actor', NULL, 'https://www.sinemalar.com/film/5840/gecmis-bahar-mimozalari'),
  ('gecmis-bahar-mimozalari', 'tvmaze-127887', 'Kenan Bal', 'actor', NULL, 'https://www.sinemalar.com/film/5840/gecmis-bahar-mimozalari'),
  ('gecmis-bahar-mimozalari', 'publisher-okan-uysaler', 'Okan Uysaler', 'director', NULL, 'https://www.sinemalar.com/film/5840/gecmis-bahar-mimozalari'),
  ('gecmis-bahar-mimozalari', 'publisher-nevin-inac', 'Nevin İnaç', 'writer', NULL, 'https://www.sinemalar.com/film/5840/gecmis-bahar-mimozalari')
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
