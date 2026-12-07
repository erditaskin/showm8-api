-- Two series from Star TV’s 2006 broadcast schedule.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('karagumruk-yaniyor', 'Karagümrük Yanıyor', 2006, 'Drama', 'drama', 'https://www.sinematurk.com/film/17840-karagumruk-yaniyor/', 'https://www.haber7.com/medya/haber/216444-karagumruk-yanginini-kim-sondurdu', ARRAY[15], 'Star TV'),
  ('umit-milli', 'Ümit Milli', 2006, 'Komedi', 'comedy', 'https://www.sinematurk.com/film/16443-uemit-milli', 'https://dizidepo.com/title/umit-milli-2006', ARRAY[9], 'Star TV');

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
  ('karagumruk-yaniyor', 'tvmaze-137233', 'Özlem Yılmaz', 'actor', 'Elmas', 'https://www.sinematurk.com/film/17840-karagumruk-yaniyor/'),
  ('karagumruk-yaniyor', 'publisher-ugur-arslan', 'Uğur Arslan', 'actor', 'Ramazan', 'https://www.sinematurk.com/film/17840-karagumruk-yaniyor/'),
  ('karagumruk-yaniyor', 'publisher-sinem-oztufan', 'Sinem Öztufan', 'actor', 'Aslı', 'https://www.sinematurk.com/film/17840-karagumruk-yaniyor/'),
  ('karagumruk-yaniyor', 'publisher-cem-kolemenoglu', 'Cem Kölemenoğlu', 'actor', 'İskender', 'https://www.sinematurk.com/film/17840-karagumruk-yaniyor/'),
  ('karagumruk-yaniyor', 'publisher-ayca-inci', 'Ayça İnci', 'actor', 'Nalan', 'https://www.sinematurk.com/film/17840-karagumruk-yaniyor/'),
  ('karagumruk-yaniyor', 'publisher-guzin-coragan', 'Güzin Çorağan', 'actor', 'Hacer', 'https://www.sinematurk.com/film/17840-karagumruk-yaniyor/'),
  ('karagumruk-yaniyor', 'publisher-bersun-gorica', 'Bersun Goriça', 'actor', 'Sultan', 'https://www.sinematurk.com/film/17840-karagumruk-yaniyor/'),
  ('karagumruk-yaniyor', 'publisher-feriha-eyuboglu', 'Feriha Eyüboğlu', 'actor', 'Adviye', 'https://www.sinematurk.com/film/17840-karagumruk-yaniyor/'),
  ('karagumruk-yaniyor', 'publisher-emin-olcay', 'Emin Olcay', 'actor', 'İzzet', 'https://www.sinematurk.com/film/17840-karagumruk-yaniyor/'),
  ('karagumruk-yaniyor', 'tvmaze-134654', 'Cengiz Bozkurt', 'actor', 'Sıtkı', 'https://www.sinematurk.com/film/17840-karagumruk-yaniyor/'),
  ('karagumruk-yaniyor', 'publisher-kamil-sonmez', 'Kamil Sönmez', 'actor', 'Kurban', 'https://www.sinematurk.com/film/17840-karagumruk-yaniyor/'),
  ('karagumruk-yaniyor', 'publisher-baris-aksavas', 'Barış Aksavaş', 'actor', 'Rıdvan', 'https://www.sinematurk.com/film/17840-karagumruk-yaniyor/'),
  ('karagumruk-yaniyor', 'tvmaze-138790', 'Mesut Akusta', 'actor', 'Gafur', 'https://www.sinematurk.com/film/17840-karagumruk-yaniyor/'),
  ('karagumruk-yaniyor', 'publisher-kemal-pekser', 'Kemal Pekser', 'actor', 'Teoman', 'https://www.sinematurk.com/film/17840-karagumruk-yaniyor/'),
  ('karagumruk-yaniyor', 'publisher-gulay-onay', 'Gülay Onay', 'actor', 'Rezzan', 'https://www.sinematurk.com/film/17840-karagumruk-yaniyor/'),
  ('karagumruk-yaniyor', 'publisher-abidin-yerebakan', 'Abidin Yerebakan', 'actor', 'Kamil', 'https://www.sinematurk.com/film/17840-karagumruk-yaniyor/'),
  ('karagumruk-yaniyor', 'pilot-hilal-saral', 'Hilal Saral Ünalan', 'director', NULL, 'https://www.sinematurk.com/film/17840-karagumruk-yaniyor/'),
  ('karagumruk-yaniyor', 'publisher-pinar-uysal', 'Pınar Uysal', 'writer', NULL, 'https://www.sinematurk.com/film/17840-karagumruk-yaniyor/'),
  ('karagumruk-yaniyor', 'publisher-murat-koca', 'Murat Koca', 'writer', NULL, 'https://www.sinematurk.com/film/17840-karagumruk-yaniyor/'),
  ('karagumruk-yaniyor', 'pilot-mehmet-turgut', 'Mehmet Turgut', 'writer', NULL, 'https://www.sinematurk.com/film/17840-karagumruk-yaniyor/'),
  ('umit-milli', 'publisher-alp-kirsan', 'Alp Kırşan', 'actor', 'Mert', 'https://www.sinematurk.com/film/16443-uemit-milli'),
  ('umit-milli', 'publisher-erkan-pekbay', 'Erkan Pekbay', 'actor', 'Alper', 'https://www.sinematurk.com/film/16443-uemit-milli'),
  ('umit-milli', 'publisher-enes-atis', 'Enes Atış', 'actor', 'Bahtiyar', 'https://www.sinematurk.com/film/16443-uemit-milli'),
  ('umit-milli', 'publisher-deniz-gungoren', 'Deniz Güngören', 'actor', 'Zeki', 'https://www.sinematurk.com/film/16443-uemit-milli'),
  ('umit-milli', 'publisher-damla-debre', 'Damla Debre', 'actor', 'Aysun', 'https://www.sinematurk.com/film/16443-uemit-milli'),
  ('umit-milli', 'publisher-pinar-dikici', 'Pınar Dikici', 'actor', 'İlayda', 'https://www.sinematurk.com/film/16443-uemit-milli'),
  ('umit-milli', 'tvmaze-502026', 'Oya Okar', 'actor', 'Elif', 'https://www.sinematurk.com/film/16443-uemit-milli'),
  ('umit-milli', 'tvmaze-137230', 'Sezai Altekin', 'actor', 'Sürmenaj', 'https://www.sinematurk.com/film/16443-uemit-milli'),
  ('umit-milli', 'tvmaze-137516', 'Gazanfer Ündüz', 'actor', 'Ergün', 'https://www.sinematurk.com/film/16443-uemit-milli'),
  ('umit-milli', 'publisher-remzi-evren', 'Remzi Evren', 'actor', 'Esat', 'https://www.sinematurk.com/film/16443-uemit-milli'),
  ('umit-milli', 'tvmaze-136301', 'Lemi Filozof', 'actor', 'Salman', 'https://www.sinematurk.com/film/16443-uemit-milli'),
  ('umit-milli', 'publisher-tevfik-inceoglu', 'Tevfik İnceoğlu', 'actor', NULL, 'https://www.sinematurk.com/film/16443-uemit-milli'),
  ('umit-milli', 'publisher-murat-duzgunoglu', 'Murat Düzgünoğlu', 'director', NULL, 'https://www.sinematurk.com/film/16443-uemit-milli'),
  ('umit-milli', 'publisher-erhan-tursun', 'Erhan Tursun', 'director', NULL, 'https://www.sinematurk.com/film/16443-uemit-milli'),
  ('umit-milli', 'publisher-cem-surucu', 'Cem Sürücü', 'director', NULL, 'https://www.sinematurk.com/film/16443-uemit-milli'),
  ('umit-milli', 'publisher-yigit-guralp', 'Yiğit Güralp', 'writer', NULL, 'https://www.sinematurk.com/film/16443-uemit-milli'),
  ('umit-milli', 'publisher-vasif-kucukoruc', 'Vasıf Küçükoruç', 'writer', NULL, 'https://www.sinematurk.com/film/16443-uemit-milli')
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
