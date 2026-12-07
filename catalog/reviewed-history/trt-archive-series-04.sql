\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[]
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('yarin-artik-bugundur', 'Yarın Artık Bugündür', 1986, 'Drama', 'drama', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1986/10/12/4', 'https://tdk.gov.tr/wp-content/uploads/2025/07/Ismail-Surucuoglu_-OZEL-_-Atilla-Ilhanda-Sinema-ve-Gorsellik-_5.pdf#page=1', ARRAY[12]),
  ('sekiz-sutuna-manset', 'Sekiz Sütuna Manşet', 1982, 'Suç', 'crime', 'https://ibrahimbasar.wordpress.com/sekiz-sutuna-manset/', 'https://ibrahimbasar.wordpress.com/sekiz-sutuna-manset/', ARRAY[6]),
  ('annemi-hatirliyorum', 'Annemi Hatırlıyorum', 1976, 'Drama', 'drama', 'https://www.gastearsivi.com/gazete/milliyet2/1976-10-07/8', 'https://www.gastearsivi.com/gazete/milliyet2/1976-10-07/8', ARRAY[6]);

DO $$
BEGIN
  IF EXISTS (
    SELECT 1
    FROM reviewed_series p JOIN shows s ON s.slug = p.slug OR (s.title = p.title AND s.year = p.year)
    WHERE s.slug <> p.slug OR s.year <> p.year OR s.metadata->>'sourceUrl' IS DISTINCT FROM p.source
  ) THEN
    RAISE EXCEPTION 'Existing series conflicts with the reviewed TRT identity';
  END IF;
END;
$$;

INSERT INTO shows (slug, title, year, genre, rating, poster, color, featured_season, featured_episode, metadata)
SELECT slug, title, year, genre, '—', 'https://s8-media.erdapi.com/catalog/placeholders/show.webp',
       '#292d3d', 1, 1, jsonb_build_object('country', 'tr', 'language', 'tr', 'status', 'ended',
         'genre', genre_id, 'sourceUrl', source, 'episodeSourceUrl', episode_source)
FROM reviewed_series ON CONFLICT (slug) DO NOTHING;

INSERT INTO seasons (show_slug, number)
SELECT slug, season FROM reviewed_series CROSS JOIN LATERAL generate_subscripts(season_sizes, 1) AS season
ON CONFLICT DO NOTHING;

INSERT INTO episodes (show_slug, season, number, title)
SELECT slug, season, number,
       CASE WHEN slug = 'sekiz-sutuna-manset' THEN (ARRAY['Kefenin Cebi – 1', 'Kefenin Cebi – 2', 'Köstebeğin Gözleri – 1', 'Köstebeğin Gözleri – 2', 'İpin İnceldiği Yer – 1', 'İpin İnceldiği Yer – 2'])[number] ELSE number || '. Bölüm' END
FROM reviewed_series CROSS JOIN LATERAL generate_subscripts(season_sizes, 1) AS season
CROSS JOIN LATERAL generate_series(1, season_sizes[season]) AS number
ON CONFLICT DO NOTHING;

WITH reviewed(slug, id, name, kind, character, credit_source) AS (
VALUES
  ('yarin-artik-bugundur', 'publisher-necla-nazir', 'Necla Nazır', 'actor', 'Zeynep', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1986/10/12/4'),
  ('yarin-artik-bugundur', 'tvmaze-138431', 'Ege Aydan', 'actor', 'Uğur', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1986/10/12/4'),
  ('yarin-artik-bugundur', 'publisher-huseyin-karakas', 'Hüseyin Karakaş', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1986/10/12/4'),
  ('yarin-artik-bugundur', 'publisher-attila-ilhan', 'Attila İlhan', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1986/10/12/4'),
  ('sekiz-sutuna-manset', 'publisher-senem-kayra', 'Senem Kayra', 'actor', 'Gazeteci Ümit', 'https://ibrahimbasar.wordpress.com/sekiz-sutuna-manset/'),
  ('sekiz-sutuna-manset', 'publisher-erol-tas', 'Erol Taş', 'actor', 'Komiser Ali Rıza', 'https://ibrahimbasar.wordpress.com/sekiz-sutuna-manset/'),
  ('sekiz-sutuna-manset', 'publisher-semra-boyacioglu', 'Semra Boyacıoğlu', 'actor', 'Suat', 'https://ibrahimbasar.wordpress.com/sekiz-sutuna-manset/'),
  ('sekiz-sutuna-manset', 'publisher-ali-sen', 'Ali Şen', 'actor', 'Fırfır Baba', 'https://ibrahimbasar.wordpress.com/sekiz-sutuna-manset/'),
  ('sekiz-sutuna-manset', 'publisher-nubar-terziyan', 'Nubar Terziyan', 'actor', 'Hüsnü Faik', 'https://ibrahimbasar.wordpress.com/sekiz-sutuna-manset/'),
  ('sekiz-sutuna-manset', 'publisher-osman-gorgen', 'Osman Görgen', 'actor', 'Foto Muhabiri Erol', 'https://ibrahimbasar.wordpress.com/sekiz-sutuna-manset/'),
  ('sekiz-sutuna-manset', 'publisher-yonca-avcioglu', 'Yonca Avcıoğlu', 'actor', 'Kadın Polis', 'https://ibrahimbasar.wordpress.com/sekiz-sutuna-manset/'),
  ('sekiz-sutuna-manset', 'publisher-huseyin-karakas', 'Hüseyin Karakaş', 'director', NULL, 'https://ibrahimbasar.wordpress.com/sekiz-sutuna-manset/'),
  ('sekiz-sutuna-manset', 'publisher-attila-ilhan', 'Attila İlhan', 'writer', NULL, 'https://ibrahimbasar.wordpress.com/sekiz-sutuna-manset/'),
  ('annemi-hatirliyorum', 'publisher-derya-baykal', 'Derya Baykal', 'actor', 'Katrin', 'https://www.gastearsivi.com/gazete/milliyet2/1976-10-07/8'),
  ('annemi-hatirliyorum', 'publisher-elcin-sanal', 'Elçin Şanal', 'actor', 'Anne', 'https://www.gastearsivi.com/gazete/milliyet2/1976-10-07/8'),
  ('annemi-hatirliyorum', 'publisher-yalin-tolga', 'Yalın Tolga', 'actor', 'Baba', 'https://www.gastearsivi.com/gazete/milliyet2/1976-10-07/8'),
  ('annemi-hatirliyorum', 'publisher-serap-buyukagaoglu', 'Serap Büyükağaoğlu', 'actor', 'Christine', 'https://www.gastearsivi.com/gazete/milliyet2/1976-10-07/8'),
  ('annemi-hatirliyorum', 'publisher-can-odabasi', 'Can Odabaşı', 'actor', 'Nels', 'https://www.gastearsivi.com/gazete/milliyet2/1976-10-07/8'),
  ('annemi-hatirliyorum', 'publisher-defne-onural', 'Defne Onural', 'actor', 'Dagmar', 'https://www.gastearsivi.com/gazete/milliyet2/1976-10-07/8'),
  ('annemi-hatirliyorum', 'publisher-nurtekin-odabasi', 'Nurtekin Odabaşı', 'director', NULL, 'https://www.sinematurk.com/film/8291-annemi-hatirliyorum'),
  ('annemi-hatirliyorum', 'publisher-nurtekin-odabasi', 'Nurtekin Odabaşı', 'writer', NULL, 'https://www.sinematurk.com/film/8291-annemi-hatirliyorum')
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
