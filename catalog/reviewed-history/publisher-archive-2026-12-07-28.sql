-- Turkish series verified against TRT broadcast records.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('son-yaprak', 'Son Yaprak', 2004, 'Drama', 'drama', 'https://www.sinemalar.com/dizi/13544/son-yaprak', 'https://www5.tbmm.gov.tr/tutanaklar/TUTANAK/TBMM/d22/c089/tbmm22089118.pdf#page=92', ARRAY[10], 'TRT 1'),
  ('kinali-kuzular', 'Kınalı Kuzular', 2006, 'Drama', 'drama', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/2006/11/28/15', 'https://www.tabii.com/tr/detail/189086/kinali-kuzular', ARRAY[13], 'TRT 1'),
  ('pertev-beyin-uc-kizi', 'Pertev Bey''in Üç Kızı', 2006, 'Drama', 'drama', 'https://www.sinemalar.com/dizi/13548/pertev-beyin-uc-kizi', 'https://dergipark.org.tr/tr/download/article-file/1642461#page=8', ARRAY[6], 'TRT 1');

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
  ('son-yaprak', 'tvmaze-166068', 'Aysun Metiner', 'actor', NULL, 'https://www.sinemalar.com/dizi/13544/son-yaprak'),
  ('son-yaprak', 'publisher-aysegul-aldinc', 'Ayşegül Aldinç', 'actor', NULL, 'https://www.sinemalar.com/dizi/13544/son-yaprak'),
  ('son-yaprak', 'publisher-canan-ciftel', 'Canan Çiftel', 'actor', NULL, 'https://www.sinemalar.com/dizi/13544/son-yaprak'),
  ('son-yaprak', 'publisher-yusuf-sezgin', 'Yusuf Sezgin', 'actor', NULL, 'https://www.sinemalar.com/dizi/13544/son-yaprak'),
  ('son-yaprak', 'publisher-dursun-ali-sarioglu', 'Dursun Ali Sarıoğlu', 'actor', NULL, 'https://www.sinemalar.com/dizi/13544/son-yaprak'),
  ('son-yaprak', 'tvmaze-138230', 'Şencan Güleryüz', 'actor', NULL, 'https://www.sinemalar.com/dizi/13544/son-yaprak'),
  ('son-yaprak', 'tvmaze-218170', 'Yavuz Çetin', 'actor', NULL, 'https://www.sinemalar.com/dizi/13544/son-yaprak'),
  ('son-yaprak', 'publisher-secil-mutlu', 'Seçil Mutlu', 'actor', NULL, 'https://www.sinemalar.com/dizi/13544/son-yaprak'),
  ('son-yaprak', 'publisher-umut-sezgin', 'Umut Sezgin', 'actor', NULL, 'https://www.sinemalar.com/dizi/13544/son-yaprak'),
  ('son-yaprak', 'publisher-alev-gurzap', 'Alev Gürzap', 'actor', NULL, 'https://www.sinemalar.com/dizi/13544/son-yaprak'),
  ('son-yaprak', 'publisher-halil-kumova', 'Halil Kumova', 'actor', NULL, 'https://www.sinemalar.com/dizi/13544/son-yaprak'),
  ('son-yaprak', 'publisher-alpaslan-bozkurt', 'Alpaslan Bozkurt', 'director', NULL, 'https://www.sinemalar.com/dizi/13544/son-yaprak'),
  ('son-yaprak', 'publisher-omer-lutfi-mete', 'Ömer Lütfi Mete', 'writer', NULL, 'https://www.sinemalar.com/dizi/13544/son-yaprak'),
  ('son-yaprak', 'publisher-burak-zeybek', 'Burak Zeybek', 'writer', NULL, 'https://www.sinemalar.com/dizi/13544/son-yaprak'),
  ('kinali-kuzular', 'tvmaze-348640', 'Serdar Yeğin', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/2006/11/28/15'),
  ('kinali-kuzular', 'tvmaze-134656', 'Ahmet Mümtaz Taylan', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/2006/11/28/15'),
  ('kinali-kuzular', 'tvmaze-458555', 'Ziya Kürküt', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/2006/11/28/15'),
  ('kinali-kuzular', 'tvmaze-349594', 'Cem Kurtoğlu', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/2006/11/28/15'),
  ('kinali-kuzular', 'publisher-erol-keskin', 'Erol Keskin', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/2006/11/28/15'),
  ('kinali-kuzular', 'publisher-erol-gunaydin', 'Erol Günaydın', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/2006/11/28/15'),
  ('kinali-kuzular', 'tvmaze-178468', 'Fatma Karanfil', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/2006/11/28/15'),
  ('kinali-kuzular', 'tvmaze-137285', 'Demir Karahan', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/2006/11/28/15'),
  ('kinali-kuzular', 'tvmaze-464932', 'Burak Sarımola', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/2006/11/28/15'),
  ('kinali-kuzular', 'publisher-kurtulus-sakiragaoglu', 'Kurtuluş Şakirağaoğlu', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/2006/11/28/15'),
  ('kinali-kuzular', 'tvmaze-193590', 'Emin Gürsoy', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/2006/11/28/15'),
  ('kinali-kuzular', 'publisher-ihsan-ustaoglu', 'İhsan Ustaoğlu', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/2006/11/28/15'),
  ('kinali-kuzular', 'tvmaze-98606', 'Levent Can', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/2006/11/28/15'),
  ('kinali-kuzular', 'publisher-hikmet-karagoz', 'Hikmet Karagöz', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/2006/11/28/15'),
  ('kinali-kuzular', 'publisher-tunc-davut', 'Tunç Davut', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/2006/11/28/15'),
  ('kinali-kuzular', 'publisher-erkan-akin', 'Erkan Akın', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/2006/11/28/15'),
  ('kinali-kuzular', 'publisher-ercan-akin', 'Ercan Akın', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/2006/11/28/15'),
  ('kinali-kuzular', 'publisher-deniz-bilgen', 'Deniz Bilgen', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/2006/11/28/15'),
  ('pertev-beyin-uc-kizi', 'tvmaze-193451', 'Orhan Aydın', 'actor', NULL, 'https://www.sinemalar.com/dizi/13548/pertev-beyin-uc-kizi'),
  ('pertev-beyin-uc-kizi', 'tvmaze-137240', 'Başak Daşman', 'actor', NULL, 'https://www.sinemalar.com/dizi/13548/pertev-beyin-uc-kizi'),
  ('pertev-beyin-uc-kizi', 'publisher-deniz-gokcer', 'Deniz Gökçer', 'actor', NULL, 'https://www.sinemalar.com/dizi/13548/pertev-beyin-uc-kizi'),
  ('pertev-beyin-uc-kizi', 'tvmaze-138241', 'Serdar Gökhan', 'actor', NULL, 'https://www.sinemalar.com/dizi/13548/pertev-beyin-uc-kizi'),
  ('pertev-beyin-uc-kizi', 'tvmaze-137356', 'Damla Sönmez', 'actor', NULL, 'https://www.sinemalar.com/dizi/13548/pertev-beyin-uc-kizi'),
  ('pertev-beyin-uc-kizi', 'publisher-tunc-basaran', 'Tunç Başaran', 'director', NULL, 'https://www.sinemalar.com/dizi/13548/pertev-beyin-uc-kizi'),
  ('pertev-beyin-uc-kizi', 'publisher-zulkuf-yucel', 'Zülküf Yücel', 'writer', NULL, 'https://www.sinemalar.com/dizi/13548/pertev-beyin-uc-kizi'),
  ('pertev-beyin-uc-kizi', 'publisher-cem-hamamci', 'Cem Hamamcı', 'writer', NULL, 'https://www.sinemalar.com/dizi/13548/pertev-beyin-uc-kizi')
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
