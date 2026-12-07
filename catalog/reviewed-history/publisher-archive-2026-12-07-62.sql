-- TRT 1 broadcasts with documented credits and unresolved episode numbering.
-- Kısa Devre had a 13-episode production plan: https://www.yenisafak.com/arsiv/2002/eylul/13/televizyon.html
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('kisa-devre', 'Kısa Devre', 2002, 'Komedi', 'comedy', 'https://www.sinematurk.com/film/8931-kisa-devre', 'https://egazete.cumhuriyet.com.tr/katalog/192/2002/10/2/16', ARRAY[0], 'TRT 1'),
  ('her-sey-ask-icin-2002', 'Her Şey Aşk İçin', 2002, 'Drama', 'drama', 'https://www.castmedya.net/projeler/arsiv/hersey-ask-icin/', 'https://egazete.cumhuriyet.com.tr/katalog/192/2002/12/3/16', ARRAY[0], 'TRT 1');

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
  ('kisa-devre', 'publisher-engin-alkan', 'Engin Alkan', 'actor', 'Sadullah', 'https://www.sinematurk.com/film/8931-kisa-devre'),
  ('kisa-devre', 'publisher-nazli-tosunoglu', 'Nazlı Tosunoğlu', 'actor', 'Fevriye', 'https://www.sinematurk.com/film/8931-kisa-devre'),
  ('kisa-devre', 'publisher-tuba-erdem', 'Tuba Erdem', 'actor', 'Hırsız', 'https://www.sinematurk.com/film/8931-kisa-devre'),
  ('kisa-devre', 'tvmaze-454026', 'Gülden Güney', 'actor', NULL, 'https://www.sinematurk.com/film/8931-kisa-devre'),
  ('kisa-devre', 'tvmaze-161318', 'Ceren Soylu', 'actor', NULL, 'https://www.sinematurk.com/film/8931-kisa-devre'),
  ('kisa-devre', 'publisher-okan-albayrak', 'Okan Albayrak', 'actor', 'Asrın', 'https://www.sinematurk.com/film/8931-kisa-devre'),
  ('kisa-devre', 'publisher-askin-senol', 'Aşkın Şenol', 'actor', 'Zabıta', 'https://www.sinematurk.com/film/8931-kisa-devre'),
  ('kisa-devre', 'publisher-halil-ibrahim-aras', 'Halil İbrahim Aras', 'actor', NULL, 'https://www.sinematurk.com/film/8931-kisa-devre'),
  ('kisa-devre', 'publisher-mine-teber', 'Mine Teber', 'actor', NULL, 'https://www.sinematurk.com/film/8931-kisa-devre'),
  ('kisa-devre', 'tvmaze-137238', 'Hale Akınlı', 'actor', NULL, 'https://www.sinematurk.com/film/8931-kisa-devre'),
  ('kisa-devre', 'publisher-orhan-eskin', 'Orhan Eşkin', 'actor', 'Serseri', 'https://www.sinematurk.com/film/8931-kisa-devre'),
  ('kisa-devre', 'tvmaze-178467', 'Ali Çoban', 'actor', 'Serseri', 'https://www.sinematurk.com/film/8931-kisa-devre'),
  ('kisa-devre', 'publisher-asli-yilmaz', 'Aslı Yılmaz', 'actor', NULL, 'https://www.sinematurk.com/film/8931-kisa-devre'),
  ('kisa-devre', 'tvmaze-182206', 'Mert Yavuzcan', 'actor', 'Kurban', 'https://www.sinematurk.com/film/8931-kisa-devre'),
  ('kisa-devre', 'publisher-ercin-sicakkan', 'Erçin Sıcakkan', 'actor', 'Çaycı Ali', 'https://www.sinematurk.com/film/8931-kisa-devre'),
  ('kisa-devre', 'publisher-sadullah-celen', 'Sadullah Celen', 'director', NULL, 'https://www.sinematurk.com/film/8931-kisa-devre'),
  ('kisa-devre', 'publisher-hakan-eser', 'Hakan Eser', 'director', NULL, 'https://www.sinematurk.com/film/8931-kisa-devre'),
  ('kisa-devre', 'publisher-oya-yuce', 'Oya Yüce', 'writer', NULL, 'https://www.sinematurk.com/film/8931-kisa-devre'),
  ('kisa-devre', 'publisher-nuray-uslu', 'Nuray Uslu', 'writer', NULL, 'https://www.sinematurk.com/film/8931-kisa-devre'),
  ('her-sey-ask-icin-2002', 'tvmaze-411015', 'Doğa Rutkay', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/hersey-ask-icin/'),
  ('her-sey-ask-icin-2002', 'tvmaze-348640', 'Serdar Yeğin', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/hersey-ask-icin/'),
  ('her-sey-ask-icin-2002', 'publisher-cuneyt-turel', 'Cüneyt Türel', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/hersey-ask-icin/'),
  ('her-sey-ask-icin-2002', 'publisher-rutkay-aziz', 'Rutkay Aziz', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/hersey-ask-icin/'),
  ('her-sey-ask-icin-2002', 'publisher-erol-keskin', 'Erol Keskin', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/hersey-ask-icin/'),
  ('her-sey-ask-icin-2002', 'publisher-ali-yayli', 'Ali Yaylı', 'actor', 'Laz', 'https://www.castmedya.net/projeler/arsiv/hersey-ask-icin/'),
  ('her-sey-ask-icin-2002', 'tvmaze-480500', 'Deniz Türkali', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/hersey-ask-icin/'),
  ('her-sey-ask-icin-2002', 'publisher-lale-oraloglu', 'Lale Oraloğlu', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/hersey-ask-icin/'),
  ('her-sey-ask-icin-2002', 'tvmaze-149881', 'Gülenay Kalkan', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/hersey-ask-icin/'),
  ('her-sey-ask-icin-2002', 'publisher-ozgur-efe-ozyesilpinar', 'Özgür Efe Özyeşilpınar', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/hersey-ask-icin/'),
  ('her-sey-ask-icin-2002', 'publisher-levent-akkok', 'Levent Akkök', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/hersey-ask-icin/'),
  ('her-sey-ask-icin-2002', 'publisher-cankat-ergin', 'Cankat Ergin', 'director', NULL, 'https://www.castmedya.net/projeler/arsiv/hersey-ask-icin/'),
  ('her-sey-ask-icin-2002', 'publisher-baris-pirhasan', 'Barış Pirhasan', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/hersey-ask-icin/'),
  ('her-sey-ask-icin-2002', 'publisher-aylin-dogan', 'Aylin Doğan', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/hersey-ask-icin/')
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
