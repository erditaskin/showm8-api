-- Kanal 6 archive review. Emret Başkanım uses the contemporary thirteen-episode listing.
-- Hadi Gel Bar uses the production company for principal credits, and https://sineevren.com/film/7506-hadi-gel-bar for supplemental credits.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('kucuk-seyler-1992', 'Küçük Şeyler', 1992, 'Komedi', 'comedy', 'https://www.sinematurk.com/film/7550-kuecuek-seyler', 'https://www.gastearsivi.com/gazete/tvde7gun/1992-10-03/19', ARRAY[13], 'Kanal 6'),
  ('emret-baskanim', 'Emret Başkanım', 1992, 'Komedi', 'comedy', 'https://www.gastearsivi.com/gazete/tvde7gun/1992-10-03/21', 'https://www.gastearsivi.com/gazete/tvde7gun/1992-10-24/73', ARRAY[13], 'Kanal 6'),
  ('hadi-gel-bar', 'Hadi Gel Bar', 1992, 'Komedi', 'comedy', 'https://www.alfafilm.tr/portfolyo', 'https://www.kameraarkasi.org/yonetmenler/omerkavur.html', ARRAY[13], 'Kanal 6');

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
  ('kucuk-seyler-1992', 'tvmaze-387788', 'Selma Güneri', 'actor', NULL, 'https://www.sinematurk.com/film/7550-kuecuek-seyler'),
  ('kucuk-seyler-1992', 'publisher-emin-gumuskaya', 'Emin Gümüşkaya', 'actor', 'Mucit dede', 'https://www.sinematurk.com/film/7550-kuecuek-seyler'),
  ('kucuk-seyler-1992', 'publisher-yesim-tozan', 'Yeşim Tozan', 'actor', NULL, 'https://www.sinematurk.com/film/7550-kuecuek-seyler'),
  ('kucuk-seyler-1992', 'publisher-bora-ozkula', 'Bora Özkula', 'actor', NULL, 'https://www.sinematurk.com/film/7550-kuecuek-seyler'),
  ('kucuk-seyler-1992', 'publisher-cihan-buyukisik', 'Cihan Büyükışık', 'actor', NULL, 'https://www.sinematurk.com/film/7550-kuecuek-seyler'),
  ('kucuk-seyler-1992', 'publisher-siyami-sumer', 'Siyami Sümer', 'actor', NULL, 'https://www.sinematurk.com/film/7550-kuecuek-seyler'),
  ('kucuk-seyler-1992', 'publisher-umran-kucuksiler', 'Ümran Küçüksiler', 'actor', 'Yaşlı Komşu', 'https://www.sinematurk.com/film/7550-kuecuek-seyler'),
  ('kucuk-seyler-1992', 'publisher-naci-celik-berksoy', 'Naci Çelik Berksoy', 'director', NULL, 'https://www.sinematurk.com/film/7550-kuecuek-seyler'),
  ('kucuk-seyler-1992', 'publisher-umit-elci', 'Ümit Elçi', 'director', NULL, 'https://www.sinematurk.com/film/7550-kuecuek-seyler'),
  ('kucuk-seyler-1992', 'publisher-giray-karanlik', 'Giray Karanlık', 'writer', NULL, 'https://www.sinematurk.com/film/7550-kuecuek-seyler'),
  ('emret-baskanim', 'publisher-tekin-akmansoy', 'Tekin Akmansoy', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-10-03/21'),
  ('emret-baskanim', 'publisher-osman-gidisoglu', 'Osman Gidişoğlu', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-10-03/21'),
  ('emret-baskanim', 'publisher-senay-aksoy', 'Şenay Aksoy', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-10-03/21'),
  ('emret-baskanim', 'publisher-erol-kardeseci', 'Erol Kardeşeci', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-10-03/21'),
  ('emret-baskanim', 'publisher-sefika-umit-tolun', 'Şefika Ümit Tolun', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-10-03/21'),
  ('emret-baskanim', 'tvmaze-138443', 'Erol Aksoy', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-10-03/21'),
  ('emret-baskanim', 'publisher-aykut-sozeri', 'Aykut Sözeri', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-10-03/21'),
  ('emret-baskanim', 'publisher-arzu-akmansoy', 'Arzu Akmansoy', 'director', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-10-03/21'),
  ('emret-baskanim', 'publisher-tekin-akmansoy', 'Tekin Akmansoy', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-10-03/21'),
  ('hadi-gel-bar', 'pilot-musfik-kenter', 'Müşfik Kenter', 'actor', NULL, 'https://www.alfafilm.tr/portfolyo'),
  ('hadi-gel-bar', 'publisher-mucap-ofluoglu', 'Mücap Ofluoğlu', 'actor', NULL, 'https://www.alfafilm.tr/portfolyo'),
  ('hadi-gel-bar', 'tvmaze-141148', 'Taner Barlas', 'actor', NULL, 'https://www.alfafilm.tr/portfolyo'),
  ('hadi-gel-bar', 'publisher-nurettin-sen', 'Nurettin Şen', 'actor', NULL, 'https://www.alfafilm.tr/portfolyo'),
  ('hadi-gel-bar', 'tvmaze-197121', 'Can Kolukısa', 'actor', NULL, 'https://www.alfafilm.tr/portfolyo'),
  ('hadi-gel-bar', 'publisher-sermin-karaali', 'Sermin Karaali', 'actor', NULL, 'https://www.alfafilm.tr/portfolyo'),
  ('hadi-gel-bar', 'tvmaze-444619', 'Füsun Demirel', 'actor', NULL, 'https://www.alfafilm.tr/portfolyo'),
  ('hadi-gel-bar', 'publisher-ali-yayli', 'Ali Yaylı', 'actor', 'Garson', 'https://www.alfafilm.tr/portfolyo'),
  ('hadi-gel-bar', 'tvmaze-209124', 'Gülçin Hatıhan', 'actor', NULL, 'https://www.alfafilm.tr/portfolyo'),
  ('hadi-gel-bar', 'publisher-nevzat-kucuk', 'Nevzat Küçük', 'actor', NULL, 'https://www.alfafilm.tr/portfolyo'),
  ('hadi-gel-bar', 'publisher-yaman-okay', 'Yaman Okay', 'actor', NULL, 'https://www.alfafilm.tr/portfolyo'),
  ('hadi-gel-bar', 'publisher-tunc-basaran', 'Tunç Başaran', 'director', NULL, 'https://www.alfafilm.tr/portfolyo'),
  ('hadi-gel-bar', 'publisher-jale-basaran', 'Jale Başaran', 'director', NULL, 'https://www.alfafilm.tr/portfolyo'),
  ('hadi-gel-bar', 'publisher-nuran-devres', 'Nuran Devres', 'writer', NULL, 'https://www.alfafilm.tr/portfolyo')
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
