-- TRT archive series. 6 Mantı season two: https://www.beyazperde.com/diziler/dizi-11520/sezon-25885/
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('kuslarla-yolculuk', 'Kuşlarla Yolculuk', 2020, 'Drama', 'drama', 'https://www.trthaber.com/trtden-haberler/kuslarla-yolculuk-ramazan-boyunca-her-gun-trt1de-18.html', 'https://www.youtube.com/watch?v=RqecLMZamqs', ARRAY[30], 'TRT 1'),
  ('6-manti', '6 Mantı', 2012, 'Komedi', 'comedy', 'https://www.sinematurk.com/film/48287-6-manti', 'https://www.trt1.com.tr/diziler/6-manti/bolum', ARRAY[27,25], 'TRT 1');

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

-- TRT uses continuous episode titles while the API numbers episodes within each season.
UPDATE episodes
SET title = (number + 27) || '. Bölüm'
WHERE show_slug = '6-manti' AND season = 2 AND number BETWEEN 1 AND 25
  AND title = number || '. Bölüm';

WITH reviewed(slug, id, name, kind, character, credit_source) AS (
VALUES
  ('kuslarla-yolculuk', 'publisher-erdinc-gulener', 'Erdinç Gülener', 'actor', 'Şeyh', 'https://www.trthaber.com/trtden-haberler/kuslarla-yolculuk-ramazan-boyunca-her-gun-trt1de-18.html'),
  ('kuslarla-yolculuk', 'tvmaze-98608', 'Tuncer Salman', 'actor', 'Seyyah', 'https://www.trthaber.com/trtden-haberler/kuslarla-yolculuk-ramazan-boyunca-her-gun-trt1de-18.html'),
  ('kuslarla-yolculuk', 'publisher-derda-yasir-yanal', 'Derda Yasir Yanal', 'actor', 'Derviş Süleyman', 'https://www.trthaber.com/trtden-haberler/kuslarla-yolculuk-ramazan-boyunca-her-gun-trt1de-18.html'),
  ('kuslarla-yolculuk', 'tvmaze-312428', 'Sabahattin Yakut', 'actor', 'Derviş Fazıl', 'https://www.trthaber.com/trtden-haberler/kuslarla-yolculuk-ramazan-boyunca-her-gun-trt1de-18.html'),
  ('kuslarla-yolculuk', 'publisher-hamdi-alp', 'Hamdi Alp', 'actor', 'Derviş Sami', 'https://www.trthaber.com/trtden-haberler/kuslarla-yolculuk-ramazan-boyunca-her-gun-trt1de-18.html'),
  ('kuslarla-yolculuk', 'publisher-halit-can-unal', 'Halit Can Ünal', 'actor', 'Derviş Kerem', 'https://www.trthaber.com/trtden-haberler/kuslarla-yolculuk-ramazan-boyunca-her-gun-trt1de-18.html'),
  ('kuslarla-yolculuk', 'tvmaze-482790', 'Mehmet Emin Kadıhan', 'actor', 'Derviş Bahri', 'https://www.trthaber.com/trtden-haberler/kuslarla-yolculuk-ramazan-boyunca-her-gun-trt1de-18.html'),
  ('kuslarla-yolculuk', 'publisher-musa-evren', 'Musa Evren', 'actor', 'Derviş Atıf', 'https://www.trthaber.com/trtden-haberler/kuslarla-yolculuk-ramazan-boyunca-her-gun-trt1de-18.html'),
  ('kuslarla-yolculuk', 'publisher-fatih-altun', 'Fatih Altun', 'actor', 'Derviş Enes', 'https://www.trthaber.com/trtden-haberler/kuslarla-yolculuk-ramazan-boyunca-her-gun-trt1de-18.html'),
  ('kuslarla-yolculuk', 'publisher-anil-ates', 'Anıl Ateş', 'actor', 'Derviş Cihan', 'https://www.trthaber.com/trtden-haberler/kuslarla-yolculuk-ramazan-boyunca-her-gun-trt1de-18.html'),
  ('kuslarla-yolculuk', 'publisher-sakir-guler', 'Şakir Güler', 'actor', 'Derviş Yunus', 'https://www.trthaber.com/trtden-haberler/kuslarla-yolculuk-ramazan-boyunca-her-gun-trt1de-18.html'),
  ('kuslarla-yolculuk', 'publisher-sedat-inci', 'Sedat İnci', 'director', NULL, 'https://www.trthaber.com/trtden-haberler/kuslarla-yolculuk-ramazan-boyunca-her-gun-trt1de-18.html'),
  ('kuslarla-yolculuk', 'publisher-serdar-ozonalan', 'Serdar Özönalan', 'writer', NULL, 'https://www.trthaber.com/trtden-haberler/kuslarla-yolculuk-ramazan-boyunca-her-gun-trt1de-18.html'),
  ('kuslarla-yolculuk', 'publisher-hasan-erimez', 'Hasan Erimez', 'writer', NULL, 'https://www.trthaber.com/trtden-haberler/kuslarla-yolculuk-ramazan-boyunca-her-gun-trt1de-18.html'),
  ('6-manti', 'tvmaze-137339', 'Burcu Binici', 'actor', 'Ayla', 'https://www.sinematurk.com/film/48287-6-manti'),
  ('6-manti', 'tvmaze-195764', 'İnan Ulaş Torun', 'actor', 'Murat', 'https://www.sinematurk.com/film/48287-6-manti'),
  ('6-manti', 'tvmaze-139163', 'Didem İnselel', 'actor', 'Leyla', 'https://www.sinematurk.com/film/48287-6-manti'),
  ('6-manti', 'tvmaze-157648', 'Burak Tamdoğan', 'actor', 'Kadir', 'https://www.sinematurk.com/film/48287-6-manti'),
  ('6-manti', 'tvmaze-182060', 'Betül Arım', 'actor', NULL, 'https://www.sinematurk.com/film/48287-6-manti'),
  ('6-manti', 'publisher-ortans-kivanc', 'Ortans Kıvanç', 'actor', NULL, 'https://www.sinematurk.com/film/48287-6-manti'),
  ('6-manti', 'publisher-ali-hurol', 'Ali Hürol', 'actor', NULL, 'https://www.sinematurk.com/film/48287-6-manti'),
  ('6-manti', 'publisher-ali-uyandiran', 'Ali Uyandıran', 'actor', NULL, 'https://www.sinematurk.com/film/48287-6-manti'),
  ('6-manti', 'tvmaze-190935', 'Benian Dönmez', 'actor', NULL, 'https://www.sinematurk.com/film/48287-6-manti'),
  ('6-manti', 'publisher-ayca-yagcioglu', 'Ayça Yağcıoğlu', 'actor', NULL, 'https://www.sinematurk.com/film/48287-6-manti'),
  ('6-manti', 'tvmaze-138429', 'Atilla Doğukan Türkyılmaz', 'actor', NULL, 'https://www.sinematurk.com/film/48287-6-manti'),
  ('6-manti', 'publisher-ipek-nutyali', 'İpek Nutyalı', 'actor', NULL, 'https://www.sinematurk.com/film/48287-6-manti'),
  ('6-manti', 'publisher-mert-oner', 'Mert Öner', 'actor', NULL, 'https://www.sinematurk.com/film/48287-6-manti'),
  ('6-manti', 'tvmaze-138447', 'Dilek Çelebi', 'actor', NULL, 'https://www.sinematurk.com/film/48287-6-manti'),
  ('6-manti', 'publisher-caner-kadayifci', 'Caner Kadayıfçı', 'actor', NULL, 'https://www.sinematurk.com/film/48287-6-manti'),
  ('6-manti', 'tvmaze-137341', 'Nihan Balyalı', 'actor', NULL, 'https://www.sinematurk.com/film/48287-6-manti'),
  ('6-manti', 'wikidata-q21523923', 'Ahmet Katıksız', 'director', NULL, 'https://www.sinematurk.com/film/48287-6-manti'),
  ('6-manti', 'publisher-yahya-samanci', 'Yahya Samancı', 'director', NULL, 'https://www.sinematurk.com/film/48287-6-manti'),
  ('6-manti', 'publisher-hakan-haksun', 'Hakan Haksun', 'writer', NULL, 'https://www.sinematurk.com/film/48287-6-manti'),
  ('6-manti', 'publisher-mert-mericli', 'Mert Meriçli', 'writer', NULL, 'https://www.sinematurk.com/film/48287-6-manti'),
  ('6-manti', 'publisher-deniz-buyukkirli', 'Deniz Büyükkırlı', 'writer', NULL, 'https://www.sinematurk.com/film/48287-6-manti'),
  ('6-manti', 'publisher-gokhan-seker', 'Gökhan Şeker', 'writer', NULL, 'https://www.sinematurk.com/film/48287-6-manti'),
  ('6-manti', 'publisher-ibrahim-sever', 'İbrahim Sever', 'writer', NULL, 'https://www.sinematurk.com/film/48287-6-manti'),
  ('6-manti', 'publisher-eda-karakoc', 'Eda Karakoç', 'writer', NULL, 'https://www.sinematurk.com/film/48287-6-manti')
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
