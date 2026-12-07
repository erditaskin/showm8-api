-- Turkish series verified against the Kanal D broadcast archive.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('lise-defteri', 'Lise Defteri', 2003, 'Drama', 'drama', 'https://www.castmedya.net/projeler/arsiv/lise-defteri/', 'https://www.kanald.com.tr/lise-defteri/bolumler/lise-defteri-28-bolum', ARRAY[28], 'Kanal D'),
  ('evdeki-yabanci', 'Evdeki Yabancı', 2000, 'Komedi', 'comedy', 'https://www.senaristbir.org.tr/movie/evdeki-yabanci-356', 'https://www.kanald.com.tr/evdeki-yabanci/bolumler/evdeki-yabanci-44-bolum', ARRAY[40,15], 'Kanal D'),
  ('akasya-pasaji', 'Akasya Pasajı', 2000, 'Komedi', 'comedy', 'https://sineevren.com/film/7572-akasya-pasaji', 'https://www.kanald.com.tr/akasya-pasaji/bolumler', ARRAY[6], 'Kanal D'),
  ('carli-is-basinda', 'Çarli İş Başında', 2000, 'Komedi', 'comedy', 'https://www.sinematurk.com/film/7489-carli-is-basinda', 'https://www.youtube.com/watch?v=86TyqMOqaEQ', ARRAY[17], 'Kanal D');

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
       (number + coalesce((SELECT sum(size) FROM unnest(season_sizes[1:season-1]) AS size), 0)) || '. Bölüm'
FROM reviewed_series CROSS JOIN LATERAL generate_subscripts(season_sizes, 1) AS season
CROSS JOIN LATERAL generate_series(1, season_sizes[season]) AS number
ON CONFLICT DO NOTHING;

WITH reviewed(slug, id, name, kind, character, credit_source) AS (
VALUES
  ('lise-defteri', 'publisher-ece-erken', 'Ece Erken', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/lise-defteri/'),
  ('lise-defteri', 'tvmaze-384396', 'Emre Altuğ', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/lise-defteri/'),
  ('lise-defteri', 'publisher-arda-kural', 'Arda Kural', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/lise-defteri/'),
  ('lise-defteri', 'tvmaze-137863', 'Selin Demiratar', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/lise-defteri/'),
  ('lise-defteri', 'tvmaze-158207', 'Sarp Levendoğlu', 'actor', 'Mehmet', 'https://www.castmedya.net/projeler/arsiv/lise-defteri/'),
  ('lise-defteri', 'publisher-akasya-asilturkmen', 'Akasya Asıltürkmen', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/lise-defteri/'),
  ('lise-defteri', 'publisher-mustafa-altioklar', 'Mustafa Altıoklar', 'director', NULL, 'https://www.castmedya.net/projeler/arsiv/lise-defteri/'),
  ('lise-defteri', 'publisher-tugba-german', 'Tuğba German', 'director', NULL, 'https://www.castmedya.net/projeler/arsiv/lise-defteri/'),
  ('lise-defteri', 'publisher-tarkan-ceper', 'Tarkan Çeper', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/lise-defteri/'),
  ('lise-defteri', 'publisher-seda-aricioglu', 'Seda Arıcıoğlu', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/lise-defteri/'),
  ('lise-defteri', 'publisher-mustafa-altioklar', 'Mustafa Altıoklar', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/lise-defteri/'),
  ('lise-defteri', 'publisher-mehmet-akif-ebiclioglu', 'Mehmet Akif Ebiçlioğlu', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/lise-defteri/'),
  ('lise-defteri', 'publisher-evrensel-belgin', 'Evrensel Belgin', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/lise-defteri/'),
  ('lise-defteri', 'publisher-deren-sekerciler', 'Deren Şekerciler', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/lise-defteri/'),
  ('lise-defteri', 'publisher-aylin-dogan', 'Aylin Doğan', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/lise-defteri/'),
  ('evdeki-yabanci', 'publisher-berna-lacin', 'Berna Laçin', 'actor', 'Aslı', 'https://www.senaristbir.org.tr/movie/evdeki-yabanci-356'),
  ('evdeki-yabanci', 'tvmaze-138073', 'Tardu Flordun', 'actor', 'Eren', 'https://www.senaristbir.org.tr/movie/evdeki-yabanci-356'),
  ('evdeki-yabanci', 'publisher-oya-aydogan', 'Oya Aydoğan', 'actor', 'Ahu Balkan', 'https://www.senaristbir.org.tr/movie/evdeki-yabanci-356'),
  ('evdeki-yabanci', 'tvmaze-141152', 'Aliye Uzunatağan', 'actor', 'Namigar Sultan', 'https://www.senaristbir.org.tr/movie/evdeki-yabanci-356'),
  ('evdeki-yabanci', 'publisher-alp-oyken', 'Alp Öyken', 'actor', 'Müfit Akel', 'https://www.senaristbir.org.tr/movie/evdeki-yabanci-356'),
  ('evdeki-yabanci', 'publisher-suheyla-zeren', 'Süheyla Zeren', 'actor', 'Sıdıka Hala', 'https://www.senaristbir.org.tr/movie/evdeki-yabanci-356'),
  ('evdeki-yabanci', 'tvmaze-300184', 'Ayşen İnci', 'actor', 'Asuman Cankat', 'https://www.senaristbir.org.tr/movie/evdeki-yabanci-356'),
  ('evdeki-yabanci', 'publisher-mehmet-birkiye', 'Mehmet Birkiye', 'actor', 'Ekrem Cankat', 'https://www.senaristbir.org.tr/movie/evdeki-yabanci-356'),
  ('evdeki-yabanci', 'publisher-aysecan-tatari', 'Ayşecan Tatari', 'actor', 'Nazlı Cankat', 'https://www.senaristbir.org.tr/movie/evdeki-yabanci-356'),
  ('evdeki-yabanci', 'publisher-levent-uzumcu', 'Levent Üzümcü', 'actor', 'Ali Ertan', 'https://www.senaristbir.org.tr/movie/evdeki-yabanci-356'),
  ('evdeki-yabanci', 'publisher-volkan-unal', 'Volkan Ünal', 'actor', 'Tolga Erez', 'https://www.senaristbir.org.tr/movie/evdeki-yabanci-356'),
  ('evdeki-yabanci', 'publisher-ummu-burhan', 'Ümmü Burhan', 'director', NULL, 'https://www.senaristbir.org.tr/movie/evdeki-yabanci-356'),
  ('evdeki-yabanci', 'publisher-erdogan-engin', 'Erdoğan Engin', 'director', NULL, 'https://www.senaristbir.org.tr/movie/evdeki-yabanci-356'),
  ('evdeki-yabanci', 'publisher-nuran-devres', 'Nuran Devres', 'writer', NULL, 'https://www.senaristbir.org.tr/movie/evdeki-yabanci-356'),
  ('akasya-pasaji', 'publisher-funda-sirinkal', 'Funda Şirinkal', 'actor', NULL, 'https://sineevren.com/film/7572-akasya-pasaji'),
  ('akasya-pasaji', 'publisher-derya-baykal', 'Derya Baykal', 'actor', NULL, 'https://sineevren.com/film/7572-akasya-pasaji'),
  ('akasya-pasaji', 'publisher-eray-yumusaker', 'Eray Yumuşaker', 'actor', NULL, 'https://sineevren.com/film/7572-akasya-pasaji'),
  ('akasya-pasaji', 'tvmaze-137997', 'Güven Kıraç', 'actor', NULL, 'https://sineevren.com/film/7572-akasya-pasaji'),
  ('akasya-pasaji', 'tvmaze-134633', 'Zafer Algöz', 'actor', NULL, 'https://sineevren.com/film/7572-akasya-pasaji'),
  ('akasya-pasaji', 'publisher-taner-akvardar', 'Taner Akvardar', 'director', NULL, 'https://sineevren.com/film/7572-akasya-pasaji'),
  ('akasya-pasaji', 'publisher-gani-mujde', 'Gani Müjde', 'writer', NULL, 'https://sineevren.com/film/7572-akasya-pasaji'),
  ('carli-is-basinda', 'tvmaze-134335', 'Hakan Gerçek', 'actor', 'Talat', 'https://www.sinematurk.com/film/7489-carli-is-basinda'),
  ('carli-is-basinda', 'publisher-sebnem-sonmez', 'Şebnem Sönmez', 'actor', 'Nalan', 'https://www.sinematurk.com/film/7489-carli-is-basinda'),
  ('carli-is-basinda', 'tvmaze-137652', 'İlker Aksum', 'actor', 'Afakan', 'https://www.sinematurk.com/film/7489-carli-is-basinda'),
  ('carli-is-basinda', 'tvmaze-181335', 'Durul Bazan', 'actor', 'Tarkan', 'https://www.sinematurk.com/film/7489-carli-is-basinda'),
  ('carli-is-basinda', 'publisher-yeliz-yesilmen', 'Yeliz Yeşilmen', 'actor', 'Cilvenaz', 'https://www.sinematurk.com/film/7489-carli-is-basinda'),
  ('carli-is-basinda', 'publisher-nehir-danis', 'Nehir Danış', 'actor', 'Sibel', 'https://www.sinematurk.com/film/7489-carli-is-basinda'),
  ('carli-is-basinda', 'publisher-semi-hakim', 'Semi Hakim', 'actor', 'Nurican', 'https://www.sinematurk.com/film/7489-carli-is-basinda'),
  ('carli-is-basinda', 'tvmaze-310179', 'Ferhat Yılmaz', 'actor', 'Meksikalı Carlos', 'https://www.sinematurk.com/film/7489-carli-is-basinda'),
  ('carli-is-basinda', 'publisher-jess-molho', 'Jess Molho', 'actor', NULL, 'https://www.sinematurk.com/film/7489-carli-is-basinda'),
  ('carli-is-basinda', 'tvmaze-134858', 'Ayşe Tolga', 'actor', 'Pamuk', 'https://www.sinematurk.com/film/7489-carli-is-basinda'),
  ('carli-is-basinda', 'tvmaze-190300', 'Gül Onat', 'actor', 'Cazgül', 'https://www.sinematurk.com/film/7489-carli-is-basinda'),
  ('carli-is-basinda', 'publisher-bogachan-sozmen', 'Boğaçhan Sözmen', 'actor', 'Emre', 'https://www.sinematurk.com/film/7489-carli-is-basinda'),
  ('carli-is-basinda', 'publisher-filiz-kaynak', 'Filiz Kaynak', 'director', NULL, 'https://www.sinematurk.com/film/7489-carli-is-basinda'),
  ('carli-is-basinda', 'publisher-tayfun-guneyer', 'Tayfun Güneyer', 'writer', NULL, 'https://www.sinematurk.com/film/7489-carli-is-basinda')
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
