-- Turkish series verified against the TRT archive and contemporaneous broadcast sources.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('yildizlar-gece-buyur', 'Yıldızlar Gece Büyür', 1992, 'Drama', 'drama', 'https://egazete.cumhuriyet.com.tr/katalog/192/1992/11/8/10', 'https://www.youtube.com/watch?v=e8u1KVUt6Ek', ARRAY[16], 'TRT 1'),
  ('fatih-harbiye-trt', 'Fatih Harbiye', 1992, 'Drama', 'drama', 'https://www.youtube.com/watch?v=hvAcBuJ9RHA', 'https://www.youtube.com/watch?v=hvAcBuJ9RHA', ARRAY[4], 'TRT 1'),
  ('deniz-gurbetcileri', 'Deniz Gurbetçileri', 1991, 'Drama', 'drama', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/10/24/8', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/10/24/8', ARRAY[7], 'TRT 1'),
  ('yol-palas-cinayeti', 'Yol Palas Cinayeti', 1991, 'Suç', 'crime', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/7/11/6', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/7/11/6', ARRAY[2], 'TRT 1');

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
  ('yildizlar-gece-buyur', 'publisher-yavuzer-cetinkaya', 'Yavuzer Çetinkaya', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1992/11/8/10'),
  ('yildizlar-gece-buyur', 'tvmaze-433618', 'Halil Ergün', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1992/11/8/10'),
  ('yildizlar-gece-buyur', 'publisher-haluk-kurdoglu', 'Haluk Kurdoğlu', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1992/11/8/10'),
  ('yildizlar-gece-buyur', 'publisher-bulent-bilgic', 'Bülent Bilgiç', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1992/11/8/10'),
  ('yildizlar-gece-buyur', 'publisher-colpan-ilhan', 'Çolpan İlhan', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1992/11/8/10'),
  ('yildizlar-gece-buyur', 'publisher-sibel-turnagol', 'Sibel Turnagöl', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1992/11/8/10'),
  ('yildizlar-gece-buyur', 'publisher-okan-uysaler', 'Okan Uysaler', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1992/11/8/10'),
  ('yildizlar-gece-buyur', 'wikidata-q6092464', 'Orhan Oğuz', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1992/11/8/10'),
  ('yildizlar-gece-buyur', 'publisher-attila-ilhan', 'Attilâ İlhan', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1992/11/8/10'),
  ('fatih-harbiye-trt', 'tvmaze-130946', 'Aydan Şener', 'actor', NULL, 'https://www.youtube.com/watch?v=hvAcBuJ9RHA'),
  ('fatih-harbiye-trt', 'publisher-tolga-savaci', 'Tolga Savacı', 'actor', NULL, 'https://www.youtube.com/watch?v=hvAcBuJ9RHA'),
  ('fatih-harbiye-trt', 'publisher-ismail-hakki-sen', 'İsmail Hakkı Şen', 'actor', NULL, 'https://www.youtube.com/watch?v=hvAcBuJ9RHA'),
  ('fatih-harbiye-trt', 'publisher-nur-incegul', 'Nur İncegül', 'actor', NULL, 'https://www.youtube.com/watch?v=hvAcBuJ9RHA'),
  ('fatih-harbiye-trt', 'publisher-efgan-efekan', 'Efgan Efekan', 'actor', NULL, 'https://www.youtube.com/watch?v=hvAcBuJ9RHA'),
  ('fatih-harbiye-trt', 'publisher-hilmi-akyalcin', 'Hilmi Akyalçın', 'director', NULL, 'https://www.youtube.com/watch?v=hvAcBuJ9RHA'),
  ('fatih-harbiye-trt', 'publisher-remzi-ozcelik', 'Remzi Özçelik', 'writer', NULL, 'https://www.youtube.com/watch?v=hvAcBuJ9RHA'),
  ('deniz-gurbetcileri', 'tvmaze-310371', 'Baykal Saran', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/10/24/8'),
  ('deniz-gurbetcileri', 'tvmaze-480500', 'Deniz Türkali', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/10/24/8'),
  ('deniz-gurbetcileri', 'publisher-tuncer-necmioglu', 'Tuncer Necmioğlu', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/10/24/8'),
  ('deniz-gurbetcileri', 'publisher-yildirim-gencer', 'Yıldırım Gencer', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/10/24/8'),
  ('deniz-gurbetcileri', 'tvmaze-138235', 'Levent Öktem', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/10/24/8'),
  ('deniz-gurbetcileri', 'publisher-oktar-durukan', 'Oktar Durukan', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/10/24/8'),
  ('deniz-gurbetcileri', 'publisher-tanju-tuncel', 'Tanju Tuncel', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/10/24/8'),
  ('deniz-gurbetcileri', 'publisher-ejder-akisik', 'Ejder Akışık', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/10/24/8'),
  ('deniz-gurbetcileri', 'publisher-mehmet-ulay', 'Mehmet Ulay', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/10/24/8'),
  ('deniz-gurbetcileri', 'publisher-ismet-ustekin', 'İsmet Üstekin', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/10/24/8'),
  ('deniz-gurbetcileri', 'publisher-burak-onal', 'Burak Önal', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/10/24/8'),
  ('deniz-gurbetcileri', 'publisher-ebru-kutsal', 'Ebru Kutsal', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/10/24/8'),
  ('deniz-gurbetcileri', 'publisher-sevda-ferdag', 'Sevda Ferdağ', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/10/24/8'),
  ('deniz-gurbetcileri', 'publisher-ihsan-devrim', 'İhsan Devrim', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/10/24/8'),
  ('deniz-gurbetcileri', 'publisher-bulent-oran', 'Bülent Oran', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/10/24/8'),
  ('deniz-gurbetcileri', 'publisher-nesrin-akkoc', 'Nesrin Akkoç', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/10/24/8'),
  ('deniz-gurbetcileri', 'tvmaze-137235', 'Altan Erkekli', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/10/24/8'),
  ('deniz-gurbetcileri', 'tvmaze-193451', 'Orhan Aydın', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/10/24/8'),
  ('deniz-gurbetcileri', 'tvmaze-142225', 'Cezmi Baskın', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/10/24/8'),
  ('deniz-gurbetcileri', 'publisher-ayhan-onal', 'Ayhan Önal', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/10/24/8'),
  ('deniz-gurbetcileri', 'tvmaze-136302', 'Macit Koper', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/10/24/8'),
  ('yol-palas-cinayeti', 'tvmaze-130946', 'Aydan Şener', 'actor', 'Nadire', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/7/11/6'),
  ('yol-palas-cinayeti', 'publisher-ismet-ozhan', 'İsmet Özhan', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/7/11/6'),
  ('yol-palas-cinayeti', 'tvmaze-135388', 'Sumru Yavrucuk', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/7/11/6'),
  ('yol-palas-cinayeti', 'publisher-senay-yabar', 'Senay Yabar', 'actor', 'Küçük Nadire', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/7/11/6'),
  ('yol-palas-cinayeti', 'tvmaze-138176', 'Gülben Ergen', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/7/11/6'),
  ('yol-palas-cinayeti', 'publisher-haluk-kurdoglu', 'Haluk Kurdoğlu', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/7/11/6'),
  ('yol-palas-cinayeti', 'publisher-cem-kurdoglu', 'Cem Kurdoğlu', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/7/11/6'),
  ('yol-palas-cinayeti', 'publisher-osman-f-seden', 'Osman F. Seden', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/7/11/6'),
  ('yol-palas-cinayeti', 'publisher-osman-f-seden', 'Osman F. Seden', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/7/11/6'),
  ('yol-palas-cinayeti', 'publisher-osman-f-seden', 'Osman F. Seden', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/7/11/6')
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
