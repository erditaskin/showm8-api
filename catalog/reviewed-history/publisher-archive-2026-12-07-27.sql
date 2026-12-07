-- Turkish series verified against TRT archives and broadcast records.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('azize-2004', 'Azize', 2004, 'Drama', 'drama', 'https://cdn.tbmm.gov.tr/KKBSPublicFile/D22/Y3/T7/WebOnergeMetni/a11a231d-829b-45b2-978d-b47b33781850.pdf#page=10', 'https://www.tabii.com/tr/detail/189155/azize', ARRAY[13], 'TRT 1'),
  ('sular-durulmuyor', 'Sular Durulmuyor', 2004, 'Drama', 'drama', 'https://www5.tbmm.gov.tr/tutanaklar/TUTANAK/TBMM/d22/c077/tbmm22077070.pdf#page=218', 'https://www5.tbmm.gov.tr/tutanaklar/TUTANAK/TBMM/d22/c077/b070/tbmm220770700655.pdf#page=1', ARRAY[13], 'TRT 1'),
  ('buyuk-umutlar', 'Büyük Umutlar', 2004, 'Drama', 'drama', 'https://www.sinematurk.com/film/8825-bueyuek-umutlar', 'https://cdn.tbmm.gov.tr/KKBSPublicFile/D22/Y3/T7/WebOnergeMetni/a11a231d-829b-45b2-978d-b47b33781850.pdf#page=27', ARRAY[10], 'TRT 1'),
  ('ask-mahkumu-2004', 'Aşk Mahkumu', 2004, 'Drama', 'drama', 'https://www.yenisafak.com/arsiv/2004/ekim/02/televizyon.html', 'https://www5.tbmm.gov.tr/tutanaklar/TUTANAK/TBMM/d22/c077/b070/tbmm220770700655.pdf#page=1', ARRAY[4], 'TRT 1');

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
  ('azize-2004', 'publisher-ediz-hun', 'Ediz Hun', 'actor', NULL, 'https://cdn.tbmm.gov.tr/KKBSPublicFile/D22/Y3/T7/WebOnergeMetni/a11a231d-829b-45b2-978d-b47b33781850.pdf#page=10'),
  ('azize-2004', 'tvmaze-136606', 'Engin Altan Düzyatan', 'actor', NULL, 'https://cdn.tbmm.gov.tr/KKBSPublicFile/D22/Y3/T7/WebOnergeMetni/a11a231d-829b-45b2-978d-b47b33781850.pdf#page=10'),
  ('azize-2004', 'publisher-ruhsar-ocal', 'Ruhsar Öcal', 'actor', NULL, 'https://cdn.tbmm.gov.tr/KKBSPublicFile/D22/Y3/T7/WebOnergeMetni/a11a231d-829b-45b2-978d-b47b33781850.pdf#page=10'),
  ('azize-2004', 'publisher-ilkay-saran', 'İlkay Saran', 'actor', 'Hayruş', 'https://cdn.tbmm.gov.tr/KKBSPublicFile/D22/Y3/T7/WebOnergeMetni/a11a231d-829b-45b2-978d-b47b33781850.pdf#page=10'),
  ('azize-2004', 'tvmaze-136309', 'Yeliz Akkaya', 'actor', NULL, 'https://cdn.tbmm.gov.tr/KKBSPublicFile/D22/Y3/T7/WebOnergeMetni/a11a231d-829b-45b2-978d-b47b33781850.pdf#page=10'),
  ('azize-2004', 'tvmaze-126317', 'Vildan Atasever', 'actor', NULL, 'https://cdn.tbmm.gov.tr/KKBSPublicFile/D22/Y3/T7/WebOnergeMetni/a11a231d-829b-45b2-978d-b47b33781850.pdf#page=10'),
  ('azize-2004', 'tvmaze-181212', 'Salih Kalyon', 'actor', NULL, 'https://cdn.tbmm.gov.tr/KKBSPublicFile/D22/Y3/T7/WebOnergeMetni/a11a231d-829b-45b2-978d-b47b33781850.pdf#page=10'),
  ('azize-2004', 'publisher-bengu-hun', 'Bengü Hun', 'actor', NULL, 'https://cdn.tbmm.gov.tr/KKBSPublicFile/D22/Y3/T7/WebOnergeMetni/a11a231d-829b-45b2-978d-b47b33781850.pdf#page=10'),
  ('azize-2004', 'publisher-gulen-karaman', 'Gülen Karaman', 'actor', NULL, 'https://cdn.tbmm.gov.tr/KKBSPublicFile/D22/Y3/T7/WebOnergeMetni/a11a231d-829b-45b2-978d-b47b33781850.pdf#page=10'),
  ('azize-2004', 'publisher-harun-ozakinci', 'Harun Özakıncı', 'actor', NULL, 'https://cdn.tbmm.gov.tr/KKBSPublicFile/D22/Y3/T7/WebOnergeMetni/a11a231d-829b-45b2-978d-b47b33781850.pdf#page=10'),
  ('azize-2004', 'publisher-gokcer-genc', 'Gökçer Genç', 'actor', NULL, 'https://cdn.tbmm.gov.tr/KKBSPublicFile/D22/Y3/T7/WebOnergeMetni/a11a231d-829b-45b2-978d-b47b33781850.pdf#page=10'),
  ('azize-2004', 'tvmaze-204373', 'Ertan Saban', 'actor', NULL, 'https://cdn.tbmm.gov.tr/KKBSPublicFile/D22/Y3/T7/WebOnergeMetni/a11a231d-829b-45b2-978d-b47b33781850.pdf#page=10'),
  ('azize-2004', 'publisher-figen-evren', 'Figen Evren', 'actor', NULL, 'https://cdn.tbmm.gov.tr/KKBSPublicFile/D22/Y3/T7/WebOnergeMetni/a11a231d-829b-45b2-978d-b47b33781850.pdf#page=10'),
  ('azize-2004', 'publisher-sevgi-birsel', 'Sevgi Birsel', 'director', NULL, 'https://cdn.tbmm.gov.tr/KKBSPublicFile/D22/Y3/T7/WebOnergeMetni/a11a231d-829b-45b2-978d-b47b33781850.pdf#page=10'),
  ('azize-2004', 'publisher-sevgi-saygi', 'Sevgi Saygı', 'writer', NULL, 'https://cdn.tbmm.gov.tr/KKBSPublicFile/D22/Y3/T7/WebOnergeMetni/a11a231d-829b-45b2-978d-b47b33781850.pdf#page=10'),
  ('sular-durulmuyor', 'publisher-hulya-kocyigit', 'Hülya Koçyiğit', 'actor', 'Dilşat', 'https://www5.tbmm.gov.tr/tutanaklar/TUTANAK/TBMM/d22/c077/tbmm22077070.pdf#page=218'),
  ('sular-durulmuyor', 'tvmaze-137863', 'Selin Demiratar', 'actor', 'Gülçin', 'https://www5.tbmm.gov.tr/tutanaklar/TUTANAK/TBMM/d22/c077/tbmm22077070.pdf#page=218'),
  ('sular-durulmuyor', 'publisher-mahmut-gokgoz', 'Mahmut Gökgöz', 'actor', NULL, 'https://www5.tbmm.gov.tr/tutanaklar/TUTANAK/TBMM/d22/c077/tbmm22077070.pdf#page=218'),
  ('sular-durulmuyor', 'publisher-enis-aybar', 'Enis Aybar', 'actor', NULL, 'https://www5.tbmm.gov.tr/tutanaklar/TUTANAK/TBMM/d22/c077/tbmm22077070.pdf#page=218'),
  ('sular-durulmuyor', 'publisher-seda-fettahoglu', 'Seda Fettahoğlu', 'actor', NULL, 'https://www5.tbmm.gov.tr/tutanaklar/TUTANAK/TBMM/d22/c077/tbmm22077070.pdf#page=218'),
  ('sular-durulmuyor', 'publisher-umit-tombak', 'Ümit Tombak', 'actor', 'Demir', 'https://www5.tbmm.gov.tr/tutanaklar/TUTANAK/TBMM/d22/c077/tbmm22077070.pdf#page=218'),
  ('sular-durulmuyor', 'publisher-buket-yanmaz', 'Buket Yanmaz', 'actor', NULL, 'https://www5.tbmm.gov.tr/tutanaklar/TUTANAK/TBMM/d22/c077/tbmm22077070.pdf#page=218'),
  ('sular-durulmuyor', 'publisher-mehmet-ulay', 'Mehmet Ulay', 'actor', NULL, 'https://www5.tbmm.gov.tr/tutanaklar/TUTANAK/TBMM/d22/c077/tbmm22077070.pdf#page=218'),
  ('sular-durulmuyor', 'publisher-cigdem-tunc', 'Çiğdem Tunç', 'actor', NULL, 'https://www5.tbmm.gov.tr/tutanaklar/TUTANAK/TBMM/d22/c077/tbmm22077070.pdf#page=218'),
  ('sular-durulmuyor', 'publisher-iskender-bagcilar', 'İskender Bağcılar', 'actor', NULL, 'https://www5.tbmm.gov.tr/tutanaklar/TUTANAK/TBMM/d22/c077/tbmm22077070.pdf#page=218'),
  ('sular-durulmuyor', 'publisher-bahar-turk', 'Bahar Türk', 'actor', NULL, 'https://www5.tbmm.gov.tr/tutanaklar/TUTANAK/TBMM/d22/c077/tbmm22077070.pdf#page=218'),
  ('sular-durulmuyor', 'publisher-huseyin-karakas', 'Hüseyin Karakaş', 'director', NULL, 'https://www5.tbmm.gov.tr/tutanaklar/TUTANAK/TBMM/d22/c077/tbmm22077070.pdf#page=218'),
  ('sular-durulmuyor', 'publisher-huseyin-karakas', 'Hüseyin Karakaş', 'writer', NULL, 'https://www5.tbmm.gov.tr/tutanaklar/TUTANAK/TBMM/d22/c077/tbmm22077070.pdf#page=218'),
  ('buyuk-umutlar', 'tvmaze-181213', 'Murat Akkoyunlu', 'actor', NULL, 'https://www.sinematurk.com/film/8825-bueyuek-umutlar'),
  ('buyuk-umutlar', 'publisher-emre-turkun', 'Emre Türkün', 'actor', NULL, 'https://www.sinematurk.com/film/8825-bueyuek-umutlar'),
  ('buyuk-umutlar', 'tvmaze-192238', 'Arda Öziri', 'actor', NULL, 'https://www.sinematurk.com/film/8825-bueyuek-umutlar'),
  ('buyuk-umutlar', 'tvmaze-138225', 'Aslı Tandoğan', 'actor', NULL, 'https://www.sinematurk.com/film/8825-bueyuek-umutlar'),
  ('buyuk-umutlar', 'tvmaze-335705', 'Erkan Bektaş', 'actor', NULL, 'https://www.sinematurk.com/film/8825-bueyuek-umutlar'),
  ('buyuk-umutlar', 'publisher-didem-uzel', 'Didem Uzel', 'actor', NULL, 'https://www.sinematurk.com/film/8825-bueyuek-umutlar'),
  ('buyuk-umutlar', 'publisher-selin-dilmen', 'Selin Dilmen', 'actor', NULL, 'https://www.sinematurk.com/film/8825-bueyuek-umutlar'),
  ('buyuk-umutlar', 'publisher-erkavim-yildirim', 'Erkavim Yıldırım', 'director', NULL, 'https://www.sinematurk.com/film/8825-bueyuek-umutlar'),
  ('buyuk-umutlar', 'wikidata-q6068114', 'Umur Bugay', 'writer', NULL, 'https://www.sinematurk.com/film/8825-bueyuek-umutlar'),
  ('buyuk-umutlar', 'publisher-sulhi-dolek', 'Sulhi Dölek', 'writer', NULL, 'https://www.sinematurk.com/film/8825-bueyuek-umutlar'),
  ('buyuk-umutlar', 'publisher-engin-elgun', 'Engin Elgün', 'writer', NULL, 'https://www.sinematurk.com/film/8825-bueyuek-umutlar'),
  ('buyuk-umutlar', 'publisher-serdar-bordanaci', 'Serdar Bordanacı', 'writer', NULL, 'https://www.sinematurk.com/film/8825-bueyuek-umutlar'),
  ('buyuk-umutlar', 'publisher-erkavim-yildirim', 'Erkavim Yıldırım', 'writer', NULL, 'https://www.sinematurk.com/film/8825-bueyuek-umutlar'),
  ('ask-mahkumu-2004', 'tvmaze-181223', 'Kerem Alışık', 'actor', NULL, 'https://www.yenisafak.com/arsiv/2004/ekim/02/televizyon.html'),
  ('ask-mahkumu-2004', 'publisher-sahnaz-cakiralp', 'Şahnaz Çakıralp', 'actor', NULL, 'https://www.yenisafak.com/arsiv/2004/ekim/02/televizyon.html'),
  ('ask-mahkumu-2004', 'publisher-ahmet-mekin', 'Ahmet Mekin', 'actor', NULL, 'https://www.yenisafak.com/arsiv/2004/ekim/02/televizyon.html'),
  ('ask-mahkumu-2004', 'publisher-akrep-nalan', 'Akrep Nalan', 'actor', NULL, 'https://www.yenisafak.com/arsiv/2004/ekim/02/televizyon.html'),
  ('ask-mahkumu-2004', 'publisher-ceren-ozturk', 'Ceren Öztürk', 'actor', NULL, 'https://www.yenisafak.com/arsiv/2004/ekim/02/televizyon.html'),
  ('ask-mahkumu-2004', 'tvmaze-142228', 'Turgut Tunçalp', 'actor', NULL, 'https://www.yenisafak.com/arsiv/2004/ekim/02/televizyon.html'),
  ('ask-mahkumu-2004', 'publisher-hakan-korkmazyurek', 'Hakan Korkmazyürek', 'actor', NULL, 'https://www.yenisafak.com/arsiv/2004/ekim/02/televizyon.html'),
  ('ask-mahkumu-2004', 'publisher-cetin-yeltekin', 'Çetin Yeltekin', 'actor', 'Cafer', 'https://www.yenisafak.com/arsiv/2004/ekim/02/televizyon.html'),
  ('ask-mahkumu-2004', 'publisher-erdogan-kapisiz', 'Erdoğan Kapısız', 'actor', NULL, 'https://www.yenisafak.com/arsiv/2004/ekim/02/televizyon.html'),
  ('ask-mahkumu-2004', 'publisher-huseyin-elmalipinar', 'Hüseyin Elmalıpınar', 'actor', NULL, 'https://www.yenisafak.com/arsiv/2004/ekim/02/televizyon.html'),
  ('ask-mahkumu-2004', 'publisher-unal-kupeli', 'Ünal Küpeli', 'director', NULL, 'https://www.yenisafak.com/arsiv/2004/ekim/02/televizyon.html'),
  ('ask-mahkumu-2004', 'publisher-unal-kupeli', 'Ünal Küpeli', 'writer', NULL, 'https://www.yenisafak.com/arsiv/2004/ekim/02/televizyon.html')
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
