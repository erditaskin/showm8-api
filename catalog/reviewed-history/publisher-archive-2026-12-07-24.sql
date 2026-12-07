-- Turkish series verified against the TRT archive and contemporaneous broadcast sources.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('hayat-turkusu', 'Hayat Türküsü', 2006, 'Drama', 'drama', 'https://www.trt1.com.tr/diziler/hayat-turkusu/bolum/4', 'https://www.youtube.com/watch?v=8L7jxBDpcWY', ARRAY[23,38], 'TRT 1'),
  ('ters-kose', 'Ters Köşe', 2005, 'Komedi', 'comedy', 'https://www.youtube.com/watch?v=TzaXYhYTu30', 'https://www.youtube.com/watch?v=TzaXYhYTu30', ARRAY[20,20,20], 'TRT 1'),
  ('hisarbuselik', 'Hisarbuselik', 2006, 'Drama', 'drama', 'https://www.castmedya.net/projeler/arsiv/hisarbuselik/', 'https://www.yenisafak.com/arsiv/2006/mart/04/televizyon.html', ARRAY[13], 'TRT 1'),
  ('gencler-1989', 'Gençler', 1989, 'Komedi', 'comedy', 'https://www.tabii.com/tr/detail/4541/gencler', 'https://www.youtube.com/watch?v=n1MzvRRW9Zc', ARRAY[23], 'TRT 1');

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
       (number + coalesce((SELECT sum(size) FROM unnest(season_sizes[1:season-1]) AS size), 0)) || '. Bölüm'
FROM reviewed_series CROSS JOIN LATERAL generate_subscripts(season_sizes, 1) AS season
CROSS JOIN LATERAL generate_series(1, season_sizes[season]) AS number
ON CONFLICT DO NOTHING;

WITH reviewed(slug, id, name, kind, character, credit_source) AS (
VALUES
  ('hayat-turkusu', 'tvmaze-152912', 'Devin Özgür Çınar', 'actor', 'Hayat', 'https://www.trt1.com.tr/diziler/hayat-turkusu/bolum/4'),
  ('hayat-turkusu', 'publisher-melih-gorgun', 'Melih Görgün', 'actor', NULL, 'https://www.trt1.com.tr/diziler/hayat-turkusu/bolum/4'),
  ('hayat-turkusu', 'publisher-tolga-evren', 'Tolga Evren', 'actor', NULL, 'https://www.trt1.com.tr/diziler/hayat-turkusu/bolum/4'),
  ('hayat-turkusu', 'publisher-canan-guven', 'Canan Güven', 'actor', NULL, 'https://www.trt1.com.tr/diziler/hayat-turkusu/bolum/4'),
  ('hayat-turkusu', 'tvmaze-184702', 'Uğur Çavuşoğlu', 'actor', NULL, 'https://www.trt1.com.tr/diziler/hayat-turkusu/bolum/4'),
  ('hayat-turkusu', 'publisher-ozlem-gur', 'Özlem Gür', 'actor', NULL, 'https://www.trt1.com.tr/diziler/hayat-turkusu/bolum/4'),
  ('hayat-turkusu', 'publisher-sermin-hurmeric', 'Sermin Hürmeriç', 'actor', NULL, 'https://www.trt1.com.tr/diziler/hayat-turkusu/bolum/4'),
  ('hayat-turkusu', 'publisher-jale-aylanc', 'Jale Aylanç', 'actor', NULL, 'https://www.trt1.com.tr/diziler/hayat-turkusu/bolum/4'),
  ('hayat-turkusu', 'tvmaze-182060', 'Betül Arım', 'actor', NULL, 'https://www.trt1.com.tr/diziler/hayat-turkusu/bolum/4'),
  ('hayat-turkusu', 'publisher-hakan-gurtop', 'Hakan Gürtop', 'director', NULL, 'https://www.trt1.com.tr/diziler/hayat-turkusu/bolum/4'),
  ('hayat-turkusu', 'publisher-grup-flamingo', 'Grup Flamingo', 'writer', NULL, 'https://www.trt1.com.tr/diziler/hayat-turkusu/bolum/4'),
  ('ters-kose', 'publisher-tuba-erdem', 'Tuba Erdem', 'actor', 'Deniz / Devin', 'https://www.youtube.com/watch?v=TzaXYhYTu30'),
  ('ters-kose', 'tvmaze-170616', 'Taner Ertürkler', 'actor', 'Emre', 'https://www.youtube.com/watch?v=TzaXYhYTu30'),
  ('ters-kose', 'tvmaze-454026', 'Gülden Güney', 'actor', 'Nilüfer', 'https://www.youtube.com/watch?v=TzaXYhYTu30'),
  ('ters-kose', 'tvmaze-134341', 'Okan Selvi', 'actor', 'Taner', 'https://www.youtube.com/watch?v=TzaXYhYTu30'),
  ('ters-kose', 'tvmaze-201858', 'Çağlar Çorumlu', 'actor', 'Sinan', 'https://www.youtube.com/watch?v=TzaXYhYTu30'),
  ('ters-kose', 'publisher-cenk-tunali', 'Cenk Tunalı', 'actor', 'Mehmet', 'https://www.youtube.com/watch?v=TzaXYhYTu30'),
  ('ters-kose', 'tvmaze-134854', 'Özlem Türkad', 'actor', 'Zeliha', 'https://www.youtube.com/watch?v=TzaXYhYTu30'),
  ('ters-kose', 'publisher-sedef-pehlivanoglu', 'Sedef Pehlivanoğlu', 'actor', 'Gül', 'https://www.youtube.com/watch?v=TzaXYhYTu30'),
  ('ters-kose', 'publisher-haluk-yuce', 'Haluk Yüce', 'actor', 'Tayfun', 'https://www.youtube.com/watch?v=TzaXYhYTu30'),
  ('ters-kose', 'publisher-kayhan-teker', 'Kayhan Teker', 'actor', 'Burak', 'https://www.youtube.com/watch?v=TzaXYhYTu30'),
  ('ters-kose', 'publisher-bora-topcubasi', 'Bora Topçubaşı', 'actor', 'Ömür', 'https://www.youtube.com/watch?v=TzaXYhYTu30'),
  ('ters-kose', 'tvmaze-139181', 'Aslı Altaylar', 'actor', NULL, 'https://www.youtube.com/watch?v=TzaXYhYTu30'),
  ('ters-kose', 'publisher-murat-orkun-cerci', 'Murat Orkun Çerçi', 'actor', NULL, 'https://www.youtube.com/watch?v=TzaXYhYTu30'),
  ('ters-kose', 'publisher-fatmanur-sevinc', 'Fatmanur Sevinç', 'director', NULL, 'https://www.youtube.com/watch?v=TzaXYhYTu30'),
  ('ters-kose', 'publisher-ayca-mutlugil', 'Ayça Mutlugil', 'writer', NULL, 'https://www.youtube.com/watch?v=TzaXYhYTu30'),
  ('ters-kose', 'publisher-alev-toprakoglu', 'Alev Toprakoğlu', 'writer', NULL, 'https://www.youtube.com/watch?v=TzaXYhYTu30'),
  ('hisarbuselik', 'tvmaze-458555', 'Ziya Kürküt', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/hisarbuselik/'),
  ('hisarbuselik', 'tvmaze-138383', 'Rojda Demirer', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/hisarbuselik/'),
  ('hisarbuselik', 'wikidata-q6094037', 'Onur Saylak', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/hisarbuselik/'),
  ('hisarbuselik', 'publisher-samet-polat', 'Samet Polat', 'director', NULL, 'https://www.castmedya.net/projeler/arsiv/hisarbuselik/'),
  ('hisarbuselik', 'publisher-sevgi-gul', 'Sevgi Gül', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/hisarbuselik/'),
  ('hisarbuselik', 'tvmaze-158522', 'Serpil Gül', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/hisarbuselik/'),
  ('gencler-1989', 'tvmaze-158231', 'Fikret Kuşkan', 'actor', 'Sinan', 'https://www.tabii.com/tr/detail/4541/gencler'),
  ('gencler-1989', 'tvmaze-113563', 'Oktay Kaynarca', 'actor', 'Ferhat', 'https://www.tabii.com/tr/detail/4541/gencler'),
  ('gencler-1989', 'tvmaze-458555', 'Ziya Kürküt', 'actor', 'Namık', 'https://www.tabii.com/tr/detail/4541/gencler'),
  ('gencler-1989', 'publisher-cetin-etili', 'Çetin Etili', 'actor', 'Zafer', 'https://www.tabii.com/tr/detail/4541/gencler'),
  ('gencler-1989', 'publisher-ertugrul-ilgin', 'Ertuğrul İlgin', 'actor', 'Nizamettin', 'https://www.tabii.com/tr/detail/4541/gencler'),
  ('gencler-1989', 'tvmaze-216119', 'Suna Selen', 'actor', 'Kevser', 'https://www.tabii.com/tr/detail/4541/gencler'),
  ('gencler-1989', 'tvmaze-137259', 'Erkan Can', 'actor', 'Hüsam', 'https://www.tabii.com/tr/detail/4541/gencler'),
  ('gencler-1989', 'publisher-zeynep-ozden-ayyildiz', 'Zeynep Özden Ayyıldız', 'actor', 'Şükran', 'https://www.tabii.com/tr/detail/4541/gencler'),
  ('gencler-1989', 'publisher-atacan-arseven', 'Atacan Arseven', 'actor', NULL, 'https://www.tabii.com/tr/detail/4541/gencler'),
  ('gencler-1989', 'publisher-isik-aras', 'Işık Aras', 'actor', NULL, 'https://www.tabii.com/tr/detail/4541/gencler'),
  ('gencler-1989', 'tvmaze-134855', 'Şoray Uzun', 'actor', NULL, 'https://www.tabii.com/tr/detail/4541/gencler'),
  ('gencler-1989', 'publisher-adem-kilic', 'Adem Kılıç', 'director', NULL, 'https://www.tabii.com/tr/detail/4541/gencler'),
  ('gencler-1989', 'publisher-sitki-tekmen', 'Sıtkı Tekmen', 'writer', NULL, 'https://www.tabii.com/tr/detail/4541/gencler')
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
