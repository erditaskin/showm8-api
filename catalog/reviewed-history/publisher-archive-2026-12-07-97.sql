-- TRT programming data corroborate both totals. Yerden Yüksek season split follows https://sinemaz.com/dizi/yerden-yuksek/bolumler.
-- TRT Nostalji credits: https://www.youtube.com/watch?v=XBC0ibajGsE
-- Halil İbrahim Sofrası launch credits: https://www.medyatava.com.tr/haber/pana-filmden-trtye-yeni-dizi-halil-ibrahim-sofrasi_53853
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('halil-ibrahim-sofrasi', 'Halil İbrahim Sofrası', 2010, 'Komedi', 'comedy', 'https://www.sinematurk.com/film/37179-halil-ibrahim-sofrasi', 'https://sinematurkiye.com/dizi/halil-ibrahim-sofrasi', ARRAY[39], 'TRT 1'),
  ('yerden-yuksek', 'Yerden Yüksek', 2010, 'Komedi', 'comedy', 'https://www.castmedya.net/projeler/arsiv/yerden-yuksek/', 'https://www.tabii.com/tr/detail/4271/yerden-yuksek', ARRAY[37,11], 'TRT 1');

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
  ('halil-ibrahim-sofrasi', 'tvmaze-190884', 'Hasan Kaçan', 'actor', 'Ali', 'https://www.sinematurk.com/film/37179-halil-ibrahim-sofrasi'),
  ('halil-ibrahim-sofrasi', 'tvmaze-190885', 'Kadir Çöpdemir', 'actor', 'Nuri', 'https://www.sinematurk.com/film/37179-halil-ibrahim-sofrasi'),
  ('halil-ibrahim-sofrasi', 'publisher-ahmet-yenilmez', 'Ahmet Yenilmez', 'actor', 'Kömür', 'https://www.sinematurk.com/film/37179-halil-ibrahim-sofrasi'),
  ('halil-ibrahim-sofrasi', 'tvmaze-137543', 'Seray Gözler', 'actor', 'Gönül', 'https://www.sinematurk.com/film/37179-halil-ibrahim-sofrasi'),
  ('halil-ibrahim-sofrasi', 'publisher-ayce-abana', 'Ayçe Abana', 'actor', 'Füsun', 'https://www.sinematurk.com/film/37179-halil-ibrahim-sofrasi'),
  ('halil-ibrahim-sofrasi', 'tvmaze-321464', 'Burak Satıbol', 'actor', 'Münir', 'https://www.sinematurk.com/film/37179-halil-ibrahim-sofrasi'),
  ('halil-ibrahim-sofrasi', 'tvmaze-137662', 'Özlem Turay', 'actor', 'Ayşegül', 'https://www.sinematurk.com/film/37179-halil-ibrahim-sofrasi'),
  ('halil-ibrahim-sofrasi', 'publisher-ulas-torun', 'Ulaş Torun', 'actor', 'Kerem', 'https://www.sinematurk.com/film/37179-halil-ibrahim-sofrasi'),
  ('halil-ibrahim-sofrasi', 'tvmaze-98596', 'Ali Buhara Mete', 'actor', 'Şener', 'https://www.sinematurk.com/film/37179-halil-ibrahim-sofrasi'),
  ('halil-ibrahim-sofrasi', 'publisher-erdogan-kapisiz', 'Erdoğan Kapısız', 'actor', 'Tarık', 'https://www.sinematurk.com/film/37179-halil-ibrahim-sofrasi'),
  ('halil-ibrahim-sofrasi', 'tvmaze-98594', 'Necati Şaşmaz', 'actor', NULL, 'https://www.sinematurk.com/film/37179-halil-ibrahim-sofrasi'),
  ('halil-ibrahim-sofrasi', 'wikidata-q21523923', 'Ahmet Katıksız', 'director', NULL, 'https://www.sinematurk.com/film/37179-halil-ibrahim-sofrasi'),
  ('halil-ibrahim-sofrasi', 'wikidata-q107368556', 'Ali Demirel', 'writer', NULL, 'https://www.sinematurk.com/film/37179-halil-ibrahim-sofrasi'),
  ('halil-ibrahim-sofrasi', 'publisher-emre-ozdur', 'Emre Özdür', 'writer', NULL, 'https://www.sinematurk.com/film/37179-halil-ibrahim-sofrasi'),
  ('halil-ibrahim-sofrasi', 'publisher-volkan-sumbul', 'Volkan Sümbül', 'writer', NULL, 'https://www.sinematurk.com/film/37179-halil-ibrahim-sofrasi'),
  ('yerden-yuksek', 'tvmaze-137235', 'Altan Erkekli', 'actor', 'Ziya Fikret Tamyol', 'https://www.castmedya.net/projeler/arsiv/yerden-yuksek/'),
  ('yerden-yuksek', 'tvmaze-201863', 'Hasibe Eren', 'actor', 'Gülizar Tamyol', 'https://www.castmedya.net/projeler/arsiv/yerden-yuksek/'),
  ('yerden-yuksek', 'tvmaze-137360', 'Toprak Sağlam', 'actor', 'Cennet Tamyol', 'https://www.castmedya.net/projeler/arsiv/yerden-yuksek/'),
  ('yerden-yuksek', 'tvmaze-126320', 'Alper Saldıran', 'actor', 'Feyyaz', 'https://www.castmedya.net/projeler/arsiv/yerden-yuksek/'),
  ('yerden-yuksek', 'tvmaze-193601', 'Ruhi Sarı', 'actor', 'Cumali Tamyol', 'https://www.castmedya.net/projeler/arsiv/yerden-yuksek/'),
  ('yerden-yuksek', 'publisher-yasemin-kay-allen', 'Yasemin Kay Allen', 'actor', 'Juliette', 'https://www.castmedya.net/projeler/arsiv/yerden-yuksek/'),
  ('yerden-yuksek', 'tvmaze-138444', 'Tarık Papuççuoğlu', 'actor', 'Cezmi Cezzar', 'https://www.castmedya.net/projeler/arsiv/yerden-yuksek/'),
  ('yerden-yuksek', 'tvmaze-201864', 'Enis Arıkan', 'actor', 'Sabit Cezzar', 'https://www.castmedya.net/projeler/arsiv/yerden-yuksek/'),
  ('yerden-yuksek', 'publisher-zeynep-copur', 'Zeynep Çopur', 'actor', 'Hasret Tamyol', 'https://www.castmedya.net/projeler/arsiv/yerden-yuksek/'),
  ('yerden-yuksek', 'tvmaze-137505', 'Deniz Özerman', 'actor', 'Birgül Tamyol', 'https://www.castmedya.net/projeler/arsiv/yerden-yuksek/'),
  ('yerden-yuksek', 'publisher-ali-tutal', 'Ali Tutal', 'actor', 'Şecaattin', 'https://www.castmedya.net/projeler/arsiv/yerden-yuksek/'),
  ('yerden-yuksek', 'tvmaze-101022', 'Güray Kip', 'actor', 'Lokman Baba', 'https://www.castmedya.net/projeler/arsiv/yerden-yuksek/'),
  ('yerden-yuksek', 'publisher-sevil-ustekin', 'Sevil Üstekin', 'actor', 'Ülfet Tamyol', 'https://www.castmedya.net/projeler/arsiv/yerden-yuksek/'),
  ('yerden-yuksek', 'tvmaze-180144', 'Ahmet Varlı', 'actor', 'Garip', 'https://www.castmedya.net/projeler/arsiv/yerden-yuksek/'),
  ('yerden-yuksek', 'publisher-sevket-capkinoglu', 'Şevket Çapkınoğlu', 'actor', 'Mori Kante', 'https://www.castmedya.net/projeler/arsiv/yerden-yuksek/'),
  ('yerden-yuksek', 'publisher-orcun-kaptan', 'Orçun Kaptan', 'actor', 'İnce Canip', 'https://www.castmedya.net/projeler/arsiv/yerden-yuksek/'),
  ('yerden-yuksek', 'publisher-gamze-gozalan', 'Gamze Gözalan', 'actor', 'Fotosel', 'https://www.castmedya.net/projeler/arsiv/yerden-yuksek/'),
  ('yerden-yuksek', 'publisher-alay-cihan', 'Alay Cihan', 'actor', 'Hızır', 'https://www.castmedya.net/projeler/arsiv/yerden-yuksek/'),
  ('yerden-yuksek', 'tvmaze-153666', 'Ragıp Gülen', 'actor', 'Kuzey', 'https://www.castmedya.net/projeler/arsiv/yerden-yuksek/'),
  ('yerden-yuksek', 'publisher-nur-tuzun', 'Nur Tüzün', 'actor', 'Fikret', 'https://www.castmedya.net/projeler/arsiv/yerden-yuksek/'),
  ('yerden-yuksek', 'pilot-jale-atabey', 'Jale Atabey', 'director', NULL, 'https://www.castmedya.net/projeler/arsiv/yerden-yuksek/'),
  ('yerden-yuksek', 'publisher-taner-akvardar', 'Taner Akvardar', 'director', NULL, 'https://www.castmedya.net/projeler/arsiv/yerden-yuksek/'),
  ('yerden-yuksek', 'publisher-cuneyt-inay', 'Cüneyt İnay', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/yerden-yuksek/'),
  ('yerden-yuksek', 'publisher-kamuran-suner', 'Kamuran Süner', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/yerden-yuksek/')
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
