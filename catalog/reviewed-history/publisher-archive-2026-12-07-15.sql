-- Turkish series verified against the TRT archive and contemporaneous broadcast sources.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('dudaktan-kalbe-1988', 'Dudaktan Kalbe', 1988, 'Drama', 'drama', 'https://www.gastearsivi.com/gazete/tvde7gun/1988-10-03/18', 'https://www.trt.net.tr/vizyondergisi/wp-content/uploads/2015/07/temmuzdergi.pdf#page=61', ARRAY[4], 'TRT 1'),
  ('belene', 'Belene', 1987, 'Drama', 'drama', 'https://ibrahimbasar.wordpress.com/belene/', 'https://www.tabii.com/tr/detail/6877/belene', ARRAY[4], 'TRT 1'),
  ('atesten-gunler', 'Ateşten Günler', 1988, 'Drama', 'drama', 'https://egazetetest.cumhuriyet.com.tr/en/catalog/192/1988/8/30/4', 'https://www.youtube.com/watch?v=6uucnj_nhho', ARRAY[4], 'TRT 1'),
  ('yeniden-dogmak', 'Yeniden Doğmak', 1987, 'Drama', 'drama', 'https://www.youtube.com/watch?v=AQbnaVWPORk', 'https://www.trtturk.com.tr/diziler/yeniden-dogmak/4-bolum_9059', ARRAY[4], 'TRT 1');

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
  ('dudaktan-kalbe-1988', 'publisher-tarik-tarcan', 'Tarık Tarcan', 'actor', 'Kenan', 'https://www.gastearsivi.com/gazete/tvde7gun/1988-10-03/18'),
  ('dudaktan-kalbe-1988', 'tvmaze-152102', 'Lale Başar', 'actor', 'Lamia', 'https://www.gastearsivi.com/gazete/tvde7gun/1988-10-03/18'),
  ('dudaktan-kalbe-1988', 'publisher-erdinc-akbas', 'Erdinç Akbaş', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1988-10-03/18'),
  ('dudaktan-kalbe-1988', 'publisher-orhan-cagman', 'Orhan Çağman', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1988-10-03/18'),
  ('dudaktan-kalbe-1988', 'publisher-okan-uysaler', 'Okan Uysaler', 'director', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1988-10-03/18'),
  ('dudaktan-kalbe-1988', 'publisher-okan-uysaler', 'Okan Uysaler', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1988-10-03/18'),
  ('dudaktan-kalbe-1988', 'publisher-dilek-gokcin', 'Dilek Gökçin', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1988-10-03/18'),
  ('dudaktan-kalbe-1988', 'publisher-recep-bilginer', 'Recep Bilginer', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1988-10-03/18'),
  ('belene', 'publisher-erkmen-senan', 'Erkmen Şenan', 'actor', 'Jean', 'https://ibrahimbasar.wordpress.com/belene/'),
  ('belene', 'publisher-huseyin-karakas', 'Hüseyin Karakaş', 'director', NULL, 'https://ibrahimbasar.wordpress.com/belene/'),
  ('belene', 'publisher-avni-ozgurel', 'Avni Özgürel', 'writer', NULL, 'https://ibrahimbasar.wordpress.com/belene/'),
  ('atesten-gunler', 'tvmaze-137606', 'Zuhal Olcay', 'actor', 'Ayşe', 'https://egazetetest.cumhuriyet.com.tr/en/catalog/192/1988/8/30/4'),
  ('atesten-gunler', 'tvmaze-137501', 'Can Gürzap', 'actor', 'İhsan', 'https://egazetetest.cumhuriyet.com.tr/en/catalog/192/1988/8/30/4'),
  ('atesten-gunler', 'tvmaze-137236', 'Ahmet Levendoğlu', 'actor', 'Peyami', 'https://egazetetest.cumhuriyet.com.tr/en/catalog/192/1988/8/30/4'),
  ('atesten-gunler', 'tvmaze-182194', 'Macit Sonkan', 'actor', NULL, 'https://egazetetest.cumhuriyet.com.tr/en/catalog/192/1988/8/30/4'),
  ('atesten-gunler', 'publisher-metin-belgin', 'Metin Belgin', 'actor', NULL, 'https://egazetetest.cumhuriyet.com.tr/en/catalog/192/1988/8/30/4'),
  ('atesten-gunler', 'publisher-erdinc-bora', 'Erdinç Bora', 'actor', NULL, 'https://egazetetest.cumhuriyet.com.tr/en/catalog/192/1988/8/30/4'),
  ('atesten-gunler', 'pilot-musfik-kenter', 'Müşfik Kenter', 'actor', NULL, 'https://egazetetest.cumhuriyet.com.tr/en/catalog/192/1988/8/30/4'),
  ('atesten-gunler', 'publisher-erol-keskin', 'Erol Keskin', 'actor', NULL, 'https://egazetetest.cumhuriyet.com.tr/en/catalog/192/1988/8/30/4'),
  ('atesten-gunler', 'publisher-haluk-kurdoglu', 'Haluk Kurdoğlu', 'actor', NULL, 'https://egazetetest.cumhuriyet.com.tr/en/catalog/192/1988/8/30/4'),
  ('atesten-gunler', 'publisher-dincer-sumer', 'Dinçer Sümer', 'actor', NULL, 'https://egazetetest.cumhuriyet.com.tr/en/catalog/192/1988/8/30/4'),
  ('atesten-gunler', 'tvmaze-136089', 'Zafer Ergin', 'actor', NULL, 'https://egazetetest.cumhuriyet.com.tr/en/catalog/192/1988/8/30/4'),
  ('atesten-gunler', 'publisher-selim-nasit', 'Selim Naşit', 'actor', NULL, 'https://egazetetest.cumhuriyet.com.tr/en/catalog/192/1988/8/30/4'),
  ('atesten-gunler', 'publisher-muhip-arciman', 'Muhip Arcıman', 'actor', NULL, 'https://egazetetest.cumhuriyet.com.tr/en/catalog/192/1988/8/30/4'),
  ('atesten-gunler', 'publisher-nuvit-ozdogru', 'Nüvit Özdoğru', 'actor', NULL, 'https://egazetetest.cumhuriyet.com.tr/en/catalog/192/1988/8/30/4'),
  ('atesten-gunler', 'publisher-zihni-kucumen', 'Zihni Küçümen', 'actor', NULL, 'https://egazetetest.cumhuriyet.com.tr/en/catalog/192/1988/8/30/4'),
  ('atesten-gunler', 'tvmaze-216119', 'Suna Selen', 'actor', NULL, 'https://egazetetest.cumhuriyet.com.tr/en/catalog/192/1988/8/30/4'),
  ('atesten-gunler', 'publisher-ziya-oztan', 'Ziya Öztan', 'director', NULL, 'https://egazetetest.cumhuriyet.com.tr/en/catalog/192/1988/8/30/4'),
  ('atesten-gunler', 'publisher-ziya-oztan', 'Ziya Öztan', 'writer', NULL, 'https://egazetetest.cumhuriyet.com.tr/en/catalog/192/1988/8/30/4'),
  ('yeniden-dogmak', 'tvmaze-130946', 'Aydan Şener', 'actor', NULL, 'https://www.youtube.com/watch?v=AQbnaVWPORk'),
  ('yeniden-dogmak', 'tvmaze-138241', 'Serdar Gökhan', 'actor', NULL, 'https://www.youtube.com/watch?v=AQbnaVWPORk'),
  ('yeniden-dogmak', 'tvmaze-454031', 'Mine Çayıroğlu', 'actor', NULL, 'https://www.youtube.com/watch?v=AQbnaVWPORk'),
  ('yeniden-dogmak', 'publisher-belgin-guven', 'Belgin Güven', 'actor', NULL, 'https://www.youtube.com/watch?v=AQbnaVWPORk'),
  ('yeniden-dogmak', 'publisher-ismet-ozhan', 'İsmet Özhan', 'actor', NULL, 'https://www.youtube.com/watch?v=AQbnaVWPORk'),
  ('yeniden-dogmak', 'publisher-kenan-pars', 'Kenan Pars', 'actor', NULL, 'https://www.youtube.com/watch?v=AQbnaVWPORk'),
  ('yeniden-dogmak', 'tvmaze-101025', 'Burçin Terzioğlu', 'actor', NULL, 'https://www.youtube.com/watch?v=AQbnaVWPORk'),
  ('yeniden-dogmak', 'publisher-osman-f-seden', 'Osman F. Seden', 'director', NULL, 'https://www.youtube.com/watch?v=AQbnaVWPORk'),
  ('yeniden-dogmak', 'publisher-osman-f-seden', 'Osman F. Seden', 'writer', NULL, 'https://www.youtube.com/watch?v=AQbnaVWPORk'),
  ('yeniden-dogmak', 'publisher-sevinc-cokum', 'Sevinç Çokum', 'writer', NULL, 'https://www.youtube.com/watch?v=AQbnaVWPORk')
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
