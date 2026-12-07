-- TRT programming data corroborate both totals.
-- TRT Nostalji finale for Küçük Hanımefendi: https://www.youtube.com/watch?v=fwBwfdhD3w8
-- Additional writing credit: https://www.senaristbir.org.tr/movie/kucuk-hanimefendi-67
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('sen-de-gitme', 'Sen de Gitme', 2011, 'Drama', 'drama', 'https://www.castmedya.net/projeler/arsiv/sen-de-gitme/', 'https://turkipedia.com/Sen_de_Gitme_%28dizi%29', ARRAY[18,36], 'TRT 1'),
  ('kucuk-hanimefendi', 'Küçük Hanımefendi', 2011, 'Drama', 'drama', 'https://www.sinematurk.com/film/43606-kuecuek-hanimefendi-1-sezon', 'https://www.tabii.com/tr/detail/189295/kucuk-hanimefendi', ARRAY[16,24], 'TRT 1');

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
       (number + COALESCE((SELECT sum(size) FROM unnest(season_sizes[1:season-1]) AS size), 0)) || '. Bölüm'
FROM reviewed_series CROSS JOIN LATERAL generate_subscripts(season_sizes, 1) AS season
CROSS JOIN LATERAL generate_series(1, season_sizes[season]) AS number
ON CONFLICT DO NOTHING;

WITH reviewed(slug, id, name, kind, character, credit_source) AS (
VALUES
  ('sen-de-gitme', 'tvmaze-139158', 'Sinan Albayrak', 'actor', 'Mehmet Salihoğlu', 'https://www.castmedya.net/projeler/arsiv/sen-de-gitme/'),
  ('sen-de-gitme', 'tvmaze-139010', 'Sezin Akbaşoğulları', 'actor', 'Ceyda Sevi', 'https://www.castmedya.net/projeler/arsiv/sen-de-gitme/'),
  ('sen-de-gitme', 'tvmaze-136226', 'Alican Yücesoy', 'actor', 'İlker', 'https://www.castmedya.net/projeler/arsiv/sen-de-gitme/'),
  ('sen-de-gitme', 'tvmaze-139163', 'Didem İnselel', 'actor', 'Neşe', 'https://www.castmedya.net/projeler/arsiv/sen-de-gitme/'),
  ('sen-de-gitme', 'tvmaze-137267', 'Serdar Orçin', 'actor', 'Alper', 'https://www.castmedya.net/projeler/arsiv/sen-de-gitme/'),
  ('sen-de-gitme', 'tvmaze-134653', 'Atilla Şendil', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/sen-de-gitme/'),
  ('sen-de-gitme', 'tvmaze-142229', 'Müge Akyamaç', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/sen-de-gitme/'),
  ('sen-de-gitme', 'tvmaze-101027', 'Kemal Uçar', 'actor', 'Kerem', 'https://www.castmedya.net/projeler/arsiv/sen-de-gitme/'),
  ('sen-de-gitme', 'tvmaze-92254', 'Hande Doğandemir', 'actor', 'Aslı', 'https://www.castmedya.net/projeler/arsiv/sen-de-gitme/'),
  ('sen-de-gitme', 'tvmaze-204992', 'Eslem Akar', 'actor', 'Elif Salihoğlu', 'https://www.castmedya.net/projeler/arsiv/sen-de-gitme/'),
  ('sen-de-gitme', 'publisher-halil-ruzgar-aksoy', 'Halil Rüzgar Aksoy', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/sen-de-gitme/'),
  ('sen-de-gitme', 'tvmaze-206074', 'Şinasi Yurtsever', 'actor', 'Halil', 'https://www.castmedya.net/projeler/arsiv/sen-de-gitme/'),
  ('sen-de-gitme', 'publisher-mirac-eronat', 'Miraç Eronat', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/sen-de-gitme/'),
  ('sen-de-gitme', 'tvmaze-183243', 'Batuhan Karacakaya', 'actor', 'Selim', 'https://www.castmedya.net/projeler/arsiv/sen-de-gitme/'),
  ('sen-de-gitme', 'tvmaze-138432', 'Fırat Albayram', 'actor', 'Hakan', 'https://www.castmedya.net/projeler/arsiv/sen-de-gitme/'),
  ('sen-de-gitme', 'tvmaze-183241', 'Fırat Topkorur', 'actor', 'Cemal', 'https://www.castmedya.net/projeler/arsiv/sen-de-gitme/'),
  ('sen-de-gitme', 'publisher-merve-dagli', 'Merve Dağlı', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/sen-de-gitme/'),
  ('sen-de-gitme', 'publisher-kaan-yilmaz', 'Kaan Yılmaz', 'actor', 'Arda Ergin', 'https://www.castmedya.net/projeler/arsiv/sen-de-gitme/'),
  ('sen-de-gitme', 'publisher-turkan-derya', 'Türkan Derya', 'director', NULL, 'https://www.castmedya.net/projeler/arsiv/sen-de-gitme/'),
  ('sen-de-gitme', 'publisher-nuran-evren-sit', 'Nuran Evren Şit', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/sen-de-gitme/'),
  ('kucuk-hanimefendi', 'tvmaze-137636', 'Cansu Tosun', 'actor', 'Neriman', 'https://www.sinematurk.com/film/43606-kuecuek-hanimefendi-1-sezon'),
  ('kucuk-hanimefendi', 'tvmaze-183853', 'Barış Bağcı', 'actor', 'Ömer', 'https://www.sinematurk.com/film/43606-kuecuek-hanimefendi-1-sezon'),
  ('kucuk-hanimefendi', 'tvmaze-206256', 'Arsen Gürzap', 'actor', NULL, 'https://www.sinematurk.com/film/43606-kuecuek-hanimefendi-1-sezon'),
  ('kucuk-hanimefendi', 'tvmaze-181337', 'Derya Alabora', 'actor', NULL, 'https://www.sinematurk.com/film/43606-kuecuek-hanimefendi-1-sezon'),
  ('kucuk-hanimefendi', 'publisher-zeynep-irgat', 'Zeynep Irgat', 'actor', NULL, 'https://www.sinematurk.com/film/43606-kuecuek-hanimefendi-1-sezon'),
  ('kucuk-hanimefendi', 'tvmaze-170616', 'Taner Ertürkler', 'actor', NULL, 'https://www.sinematurk.com/film/43606-kuecuek-hanimefendi-1-sezon'),
  ('kucuk-hanimefendi', 'tvmaze-152406', 'Ece Özdikici', 'actor', NULL, 'https://www.sinematurk.com/film/43606-kuecuek-hanimefendi-1-sezon'),
  ('kucuk-hanimefendi', 'publisher-baris-hayta', 'Barış Hayta', 'actor', NULL, 'https://www.sinematurk.com/film/43606-kuecuek-hanimefendi-1-sezon'),
  ('kucuk-hanimefendi', 'publisher-beyazid-gulercan', 'Beyazıd Gülercan', 'actor', NULL, 'https://www.sinematurk.com/film/43606-kuecuek-hanimefendi-1-sezon'),
  ('kucuk-hanimefendi', 'publisher-deniz-evrenol', 'Deniz Evrenol', 'actor', NULL, 'https://www.sinematurk.com/film/43606-kuecuek-hanimefendi-1-sezon'),
  ('kucuk-hanimefendi', 'publisher-kazim-aksar', 'Kazım Akşar', 'actor', NULL, 'https://www.sinematurk.com/film/43606-kuecuek-hanimefendi-1-sezon'),
  ('kucuk-hanimefendi', 'publisher-riza-sonmez', 'Rıza Sönmez', 'actor', NULL, 'https://www.sinematurk.com/film/43606-kuecuek-hanimefendi-1-sezon'),
  ('kucuk-hanimefendi', 'publisher-serena-yapaoz', 'Serena Yapaöz', 'actor', NULL, 'https://www.sinematurk.com/film/43606-kuecuek-hanimefendi-1-sezon'),
  ('kucuk-hanimefendi', 'publisher-ozer-kiziltan', 'Özer Kızıltan', 'director', NULL, 'https://www.sinematurk.com/film/43606-kuecuek-hanimefendi-1-sezon'),
  ('kucuk-hanimefendi', 'publisher-serpil-kurtca', 'Serpil Kurtça', 'director', NULL, 'https://www.sinematurk.com/film/43606-kuecuek-hanimefendi-1-sezon'),
  ('kucuk-hanimefendi', 'publisher-yelda-eroglu', 'Yelda Eroğlu', 'writer', NULL, 'https://www.sinematurk.com/film/43606-kuecuek-hanimefendi-1-sezon'),
  ('kucuk-hanimefendi', 'publisher-mert-mericli', 'Mert Meriçli', 'writer', NULL, 'https://www.sinematurk.com/film/43606-kuecuek-hanimefendi-1-sezon'),
  ('kucuk-hanimefendi', 'publisher-hakan-haksun', 'Hakan Haksun', 'writer', NULL, 'https://www.sinematurk.com/film/43606-kuecuek-hanimefendi-1-sezon'),
  ('kucuk-hanimefendi', 'publisher-meric-demiray', 'Meriç Demiray', 'writer', NULL, 'https://www.sinematurk.com/film/43606-kuecuek-hanimefendi-1-sezon'),
  ('kucuk-hanimefendi', 'publisher-cem-gorgec', 'Cem Görgeç', 'writer', NULL, 'https://www.sinematurk.com/film/43606-kuecuek-hanimefendi-1-sezon'),
  ('kucuk-hanimefendi', 'publisher-aysin-akbulut', 'Ayşin Akbulut', 'writer', NULL, 'https://www.sinematurk.com/film/43606-kuecuek-hanimefendi-1-sezon')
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
