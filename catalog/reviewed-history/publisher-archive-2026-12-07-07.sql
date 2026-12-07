-- Turkish series verified against the Kanal D broadcast archive.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('dugun-sarkicisi', 'Düğün Şarkıcısı', 2008, 'Komedi', 'comedy', 'https://www.castmedya.net/projeler/arsiv/dugun-sarkicisi/', 'https://www.kanald.com.tr/dugunsarkicisi/21-bolum/3692', ARRAY[21], 'Kanal D'),
  ('bir-dilim-ask', 'Bir Dilim Aşk', 2004, 'Komedi', 'comedy', 'https://sineevren.com/film/8588-bir-dilim-ask', 'https://www.kanald.com.tr/bir-dilim-ask/bolumler/bir-dilim-ask-18-bolum-final', ARRAY[18], 'Kanal D'),
  ('bayanlar-baylar', 'Bayanlar Baylar', 2002, 'Komedi', 'comedy', 'https://www.youtube.com/watch?v=oPx77emUf7k', 'https://www.kanald.com.tr/bayanlar-baylar/bolumler/bayanlar-baylar-6-bolum', ARRAY[13], 'Kanal D');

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
  ('dugun-sarkicisi', 'tvmaze-137988', 'Umut Kurt', 'actor', 'Bayram Bülbül', 'https://www.castmedya.net/projeler/arsiv/dugun-sarkicisi/'),
  ('dugun-sarkicisi', 'tvmaze-502026', 'Oya Okar', 'actor', 'Çiçek', 'https://www.castmedya.net/projeler/arsiv/dugun-sarkicisi/'),
  ('dugun-sarkicisi', 'tvmaze-137259', 'Erkan Can', 'actor', 'Kudret', 'https://www.castmedya.net/projeler/arsiv/dugun-sarkicisi/'),
  ('dugun-sarkicisi', 'tvmaze-138178', 'Hatice Aslan', 'actor', 'Şükran', 'https://www.castmedya.net/projeler/arsiv/dugun-sarkicisi/'),
  ('dugun-sarkicisi', 'publisher-senay-aydin', 'Şenay Aydın', 'actor', 'Dilan', 'https://www.castmedya.net/projeler/arsiv/dugun-sarkicisi/'),
  ('dugun-sarkicisi', 'publisher-arda-kural', 'Arda Kural', 'actor', 'Yıldıray', 'https://www.castmedya.net/projeler/arsiv/dugun-sarkicisi/'),
  ('dugun-sarkicisi', 'tvmaze-206068', 'Erdal Tosun', 'actor', 'Suphi', 'https://www.castmedya.net/projeler/arsiv/dugun-sarkicisi/'),
  ('dugun-sarkicisi', 'tvmaze-136942', 'Selen Uçer', 'actor', 'Burcu', 'https://www.castmedya.net/projeler/arsiv/dugun-sarkicisi/'),
  ('dugun-sarkicisi', 'tvmaze-193587', 'Füsun Kostak', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/dugun-sarkicisi/'),
  ('dugun-sarkicisi', 'tvmaze-197121', 'Can Kolukısa', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/dugun-sarkicisi/'),
  ('dugun-sarkicisi', 'tvmaze-137230', 'Sezai Altekin', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/dugun-sarkicisi/'),
  ('dugun-sarkicisi', 'pilot-onur-tan', 'Onur Tan', 'director', NULL, 'https://www.castmedya.net/projeler/arsiv/dugun-sarkicisi/'),
  ('dugun-sarkicisi', 'publisher-elif-ayan', 'Elif Ayan', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/dugun-sarkicisi/'),
  ('dugun-sarkicisi', 'publisher-yasemin-ozek', 'Yasemin Özek', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/dugun-sarkicisi/'),
  ('dugun-sarkicisi', 'publisher-aybike-erturk', 'Aybike Ertürk', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/dugun-sarkicisi/'),
  ('dugun-sarkicisi', 'publisher-kubilay-zerener', 'Kubilay Zerener', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/dugun-sarkicisi/'),
  ('dugun-sarkicisi', 'publisher-duygu-nisanci', 'Duygu Nişancı', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/dugun-sarkicisi/'),
  ('bir-dilim-ask', 'publisher-berna-lacin', 'Berna Laçin', 'actor', 'Nehir', 'https://sineevren.com/film/8588-bir-dilim-ask'),
  ('bir-dilim-ask', 'tvmaze-137286', 'Mustafa Uğurlu', 'actor', 'Ferit', 'https://sineevren.com/film/8588-bir-dilim-ask'),
  ('bir-dilim-ask', 'publisher-esra-akkaya', 'Esra Akkaya', 'actor', 'Oya', 'https://sineevren.com/film/8588-bir-dilim-ask'),
  ('bir-dilim-ask', 'tvmaze-137259', 'Erkan Can', 'actor', NULL, 'https://sineevren.com/film/8588-bir-dilim-ask'),
  ('bir-dilim-ask', 'publisher-sermiyan-midyat', 'Sermiyan Midyat', 'actor', 'Muzaffer', 'https://sineevren.com/film/8588-bir-dilim-ask'),
  ('bir-dilim-ask', 'wikidata-q6070966', 'Yüksel Aksu', 'director', NULL, 'https://sineevren.com/film/8588-bir-dilim-ask'),
  ('bir-dilim-ask', 'publisher-ummu-burhan', 'Ümmü Burhan', 'director', NULL, 'https://sineevren.com/film/8588-bir-dilim-ask'),
  ('bir-dilim-ask', 'publisher-yilmaz-okumus', 'Yılmaz Okumuş', 'writer', NULL, 'https://sineevren.com/film/8588-bir-dilim-ask'),
  ('bayanlar-baylar', 'tvmaze-356765', 'Hande Ataizi', 'actor', 'Şahane', 'https://www.youtube.com/watch?v=oPx77emUf7k'),
  ('bayanlar-baylar', 'tvmaze-412343', 'Emine Ün', 'actor', 'Şahane', 'https://www.youtube.com/watch?v=oPx77emUf7k'),
  ('bayanlar-baylar', 'tvmaze-137288', 'Yavuz Bingöl', 'actor', 'Ozan', 'https://www.youtube.com/watch?v=oPx77emUf7k'),
  ('bayanlar-baylar', 'publisher-askin-nur-yengi', 'Aşkın Nur Yengi', 'actor', 'Lale', 'https://www.youtube.com/watch?v=oPx77emUf7k'),
  ('bayanlar-baylar', 'tvmaze-113563', 'Oktay Kaynarca', 'actor', 'Melih', 'https://www.youtube.com/watch?v=oPx77emUf7k'),
  ('bayanlar-baylar', 'tvmaze-193551', 'Günay Karacaoğlu', 'actor', 'Zakkum', 'https://www.youtube.com/watch?v=oPx77emUf7k'),
  ('bayanlar-baylar', 'publisher-sumer-tilmac', 'Sümer Tilmaç', 'actor', 'Seracettin', 'https://www.youtube.com/watch?v=oPx77emUf7k'),
  ('bayanlar-baylar', 'tvmaze-136850', 'Nükhet Duru', 'actor', 'Veresiye', 'https://www.youtube.com/watch?v=oPx77emUf7k'),
  ('bayanlar-baylar', 'publisher-ozlem-yildiz', 'Özlem Yıldız', 'actor', 'Cemile', 'https://www.youtube.com/watch?v=oPx77emUf7k'),
  ('bayanlar-baylar', 'publisher-levent-uzumcu', 'Levent Üzümcü', 'actor', 'Cemil', 'https://www.youtube.com/watch?v=oPx77emUf7k'),
  ('bayanlar-baylar', 'publisher-mansur-ark', 'Mansur Ark', 'actor', 'Zambo', 'https://www.youtube.com/watch?v=oPx77emUf7k'),
  ('bayanlar-baylar', 'tvmaze-181334', 'Belma Canciğer', 'actor', 'Hamiyet', 'https://www.youtube.com/watch?v=oPx77emUf7k'),
  ('bayanlar-baylar', 'publisher-erdogan-engin', 'Erdoğan Engin', 'director', NULL, 'https://www.youtube.com/watch?v=oPx77emUf7k'),
  ('bayanlar-baylar', 'publisher-gani-mujde', 'Gani Müjde', 'writer', NULL, 'https://www.youtube.com/watch?v=oPx77emUf7k')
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
