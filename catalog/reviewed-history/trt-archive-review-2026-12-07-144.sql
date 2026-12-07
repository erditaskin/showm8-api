-- Two 1985 TRT adaptations documented in contemporary television schedules.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('alis-ile-zeynep', 'Aliş ile Zeynep', 1985, 'Drama', 'drama', 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/3/3/4', 'https://www.tabii.com/tr/detail/190694/alis-ile-zeynep', ARRAY[5], 'TRT 1'),
  ('dolap-beygiri-1985', 'Dolap Beygiri', 1985, 'Komedi', 'comedy', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1985/2/3/4', 'https://www.gastearsivi.com/gazete/tvde7gun/1985-02-10/19', ARRAY[3], 'TRT 1');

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
  ('alis-ile-zeynep', 'publisher-ahmet-ozhan', 'Ahmet Özhan', 'actor', 'Aliş', 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/3/3/4'),
  ('alis-ile-zeynep', 'publisher-sonia-vejnovic', 'Sonia Vejnović', 'actor', 'Zeynep', 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/3/3/4'),
  ('alis-ile-zeynep', 'publisher-ahmet-mekin', 'Ahmet Mekin', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/3/3/4'),
  ('alis-ile-zeynep', 'publisher-kenan-pars', 'Kenan Pars', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/3/3/4'),
  ('alis-ile-zeynep', 'publisher-neriman-koksal', 'Neriman Köksal', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/3/3/4'),
  ('alis-ile-zeynep', 'publisher-reyhan-demirdzic', 'Reyhan Demirdžić', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/3/3/4'),
  ('alis-ile-zeynep', 'publisher-adem-cejvan', 'Adem Čejvan', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/3/3/4'),
  ('alis-ile-zeynep', 'publisher-zlata-petkovic', 'Zlata Petković', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/3/3/4'),
  ('alis-ile-zeynep', 'publisher-milena-dravic', 'Milena Dravić', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/3/3/4'),
  ('alis-ile-zeynep', 'publisher-ali-sen', 'Ali Şen', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/3/3/4'),
  ('alis-ile-zeynep', 'publisher-agah-hun', 'Agâh Hün', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/3/3/4'),
  ('alis-ile-zeynep', 'publisher-kadir-savun', 'Kadir Savun', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/3/3/4'),
  ('alis-ile-zeynep', 'publisher-huseyin-peyda', 'Hüseyin Peyda', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/3/3/4'),
  ('alis-ile-zeynep', 'publisher-muhip-arciman', 'Muhip Arcıman', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/3/3/4'),
  ('alis-ile-zeynep', 'publisher-nuri-alco', 'Nuri Alço', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/3/3/4'),
  ('alis-ile-zeynep', 'publisher-ferdi-atuner', 'Ferdi Atuner', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/3/3/4'),
  ('alis-ile-zeynep', 'publisher-haluk-kurtoglu', 'Haluk Kurtoğlu', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/3/3/4'),
  ('alis-ile-zeynep', 'publisher-ihsan-devrim', 'İhsan Devrim', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/3/3/4'),
  ('alis-ile-zeynep', 'publisher-osman-alyanak', 'Osman Alyanak', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/3/3/4'),
  ('alis-ile-zeynep', 'publisher-ihsan-baysal', 'İhsan Baysal', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/3/3/4'),
  ('alis-ile-zeynep', 'publisher-kazim-kartal', 'Kazım Kartal', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/3/3/4'),
  ('alis-ile-zeynep', 'publisher-suheyl-egriboz', 'Süheyl Eğriboz', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/3/3/4'),
  ('alis-ile-zeynep', 'publisher-yucel-cakmakli', 'Yücel Çakmaklı', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/3/3/4'),
  ('alis-ile-zeynep', 'publisher-tarik-dursun-k', 'Tarık Dursun K.', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/3/3/4'),
  ('dolap-beygiri-1985', 'publisher-yildiz-kenter', 'Yıldız Kenter', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1985/2/3/4'),
  ('dolap-beygiri-1985', 'publisher-sukran-gungor', 'Şükran Güngör', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1985/2/3/4'),
  ('dolap-beygiri-1985', 'publisher-mubeccel-vardar', 'Mübeccel Vardar', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1985/2/3/4'),
  ('dolap-beygiri-1985', 'tvmaze-204166', 'Ayhan Kavas', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1985/2/3/4'),
  ('dolap-beygiri-1985', 'tvmaze-138231', 'Suzan Aksoy', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1985/2/3/4'),
  ('dolap-beygiri-1985', 'publisher-mehmet-birkiye', 'Mehmet Birkiye', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1985/2/3/4'),
  ('dolap-beygiri-1985', 'publisher-guler-kipcak', 'Güler Kıpçak', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1985/2/3/4'),
  ('dolap-beygiri-1985', 'publisher-ugur-erkir', 'Uğur Erkır', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1985/2/3/4'),
  ('dolap-beygiri-1985', 'publisher-selcuk-kaskan', 'Selçuk Kaskan', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1985/2/3/4')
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
