-- Show TV dramas documented in İbrahim Erkal’s filmography. The Sırılsıklam restoration confirms the 32-episode total: https://www.youtube.com/channel/UCCx2kSw4vhCwGX-uAcbmf5w
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('canisi', 'Canısı', 1997, 'Drama', 'drama', 'https://ibrahimerkal.com.tr/filmografi/canisi-dizi-film/', 'https://turkipedia.com/Can%C4%B1s%C4%B1_%28dizi%29', ARRAY[26], 'Show TV'),
  ('sirilsiklam', 'Sırılsıklam', 1998, 'Drama', 'drama', 'https://ibrahimerkal.com.tr/filmografi/sirilsiklam-dizi-film/', 'https://yakopedia.yakhub.com.tr/wiki/S%C4%B1r%C4%B1ls%C4%B1klam_%28dizi%29', ARRAY[21,11], 'Show TV');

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
       (number + CASE WHEN slug = 'sirilsiklam' AND season = 2 THEN season_sizes[1] ELSE 0 END) || '. Bölüm'
FROM reviewed_series CROSS JOIN LATERAL generate_subscripts(season_sizes, 1) AS season
CROSS JOIN LATERAL generate_series(1, season_sizes[season]) AS number
ON CONFLICT DO NOTHING;

WITH reviewed(slug, id, name, kind, character, credit_source) AS (
VALUES
  ('canisi', 'publisher-ibrahim-erkal', 'İbrahim Erkal', 'actor', 'İbrahim', 'https://ibrahimerkal.com.tr/filmografi/canisi-dizi-film/'),
  ('canisi', 'tvmaze-412343', 'Emine Ün', 'actor', 'Mine', 'https://ibrahimerkal.com.tr/filmografi/canisi-dizi-film/'),
  ('canisi', 'publisher-yusuf-cetin', 'Yusuf Çetin', 'actor', NULL, 'https://ibrahimerkal.com.tr/filmografi/canisi-dizi-film/'),
  ('canisi', 'publisher-sevtap-parman', 'Sevtap Parman', 'actor', NULL, 'https://ibrahimerkal.com.tr/filmografi/canisi-dizi-film/'),
  ('canisi', 'publisher-tanju-gursu', 'Tanju Gürsu', 'actor', NULL, 'https://ibrahimerkal.com.tr/filmografi/canisi-dizi-film/'),
  ('canisi', 'publisher-sedef-bildik', 'Sedef Bildik', 'actor', 'Cansel', 'https://ibrahimerkal.com.tr/filmografi/canisi-dizi-film/'),
  ('canisi', 'publisher-canan-perver', 'Canan Perver', 'actor', NULL, 'https://ibrahimerkal.com.tr/filmografi/canisi-dizi-film/'),
  ('canisi', 'publisher-kuzey-vargin', 'Kuzey Vargın', 'actor', NULL, 'https://ibrahimerkal.com.tr/filmografi/canisi-dizi-film/'),
  ('canisi', 'publisher-nur-subasi', 'Nur Subaşı', 'actor', NULL, 'https://ibrahimerkal.com.tr/filmografi/canisi-dizi-film/'),
  ('canisi', 'publisher-murat-soydan', 'Murat Soydan', 'actor', NULL, 'https://ibrahimerkal.com.tr/filmografi/canisi-dizi-film/'),
  ('canisi', 'publisher-engin-koc', 'Engin Koç', 'actor', 'Cem', 'https://ibrahimerkal.com.tr/filmografi/canisi-dizi-film/'),
  ('canisi', 'publisher-yaman-tarcan', 'Yaman Tarcan', 'actor', NULL, 'https://ibrahimerkal.com.tr/filmografi/canisi-dizi-film/'),
  ('canisi', 'tvmaze-349594', 'Cem Kurtoğlu', 'actor', 'Sefa', 'https://ibrahimerkal.com.tr/filmografi/canisi-dizi-film/'),
  ('canisi', 'publisher-akin-ardan', 'Akın Ardan', 'actor', NULL, 'https://ibrahimerkal.com.tr/filmografi/canisi-dizi-film/'),
  ('canisi', 'publisher-sahin-sekman', 'Şahin Sekman', 'actor', NULL, 'https://ibrahimerkal.com.tr/filmografi/canisi-dizi-film/'),
  ('canisi', 'publisher-tolga-rangavis', 'Tolga Rangavis', 'actor', NULL, 'https://ibrahimerkal.com.tr/filmografi/canisi-dizi-film/'),
  ('canisi', 'publisher-yalcin-avsar', 'Yalçın Avşar', 'actor', 'Yalçın', 'https://ibrahimerkal.com.tr/filmografi/canisi-dizi-film/'),
  ('canisi', 'publisher-acelya-kardel-soy', 'Açelya Kardel Soy', 'actor', NULL, 'https://ibrahimerkal.com.tr/filmografi/canisi-dizi-film/'),
  ('canisi', 'publisher-dogan-aybay', 'Doğan Aybay', 'actor', NULL, 'https://ibrahimerkal.com.tr/filmografi/canisi-dizi-film/'),
  ('canisi', 'publisher-temel-gursu', 'Temel Gürsu', 'director', NULL, 'https://ibrahimerkal.com.tr/filmografi/canisi-dizi-film/'),
  ('canisi', 'publisher-safa-onal', 'Safa Önal', 'writer', NULL, 'https://ibrahimerkal.com.tr/filmografi/canisi-dizi-film/'),
  ('canisi', 'publisher-arda-uskan', 'Arda Uskan', 'writer', NULL, 'https://ibrahimerkal.com.tr/filmografi/canisi-dizi-film/'),
  ('sirilsiklam', 'publisher-ibrahim-erkal', 'İbrahim Erkal', 'actor', 'İbrahim', 'https://ibrahimerkal.com.tr/filmografi/sirilsiklam-dizi-film/'),
  ('sirilsiklam', 'tvmaze-310169', 'Süleyman Turan', 'actor', NULL, 'https://ibrahimerkal.com.tr/filmografi/sirilsiklam-dizi-film/'),
  ('sirilsiklam', 'publisher-engin-koc', 'Engin Koç', 'actor', NULL, 'https://ibrahimerkal.com.tr/filmografi/sirilsiklam-dizi-film/'),
  ('sirilsiklam', 'publisher-melis-yamalioglu', 'Melis Yamalıoğlu', 'actor', 'Mine', 'https://ibrahimerkal.com.tr/filmografi/sirilsiklam-dizi-film/'),
  ('sirilsiklam', 'publisher-canan-perver', 'Canan Perver', 'actor', 'Lale', 'https://ibrahimerkal.com.tr/filmografi/sirilsiklam-dizi-film/'),
  ('sirilsiklam', 'publisher-deniz-eroglu', 'Deniz Eroğlu', 'actor', 'Ayten', 'https://ibrahimerkal.com.tr/filmografi/sirilsiklam-dizi-film/'),
  ('sirilsiklam', 'publisher-yosi-mizrahi', 'Yosi Mizrahi', 'actor', 'Metin', 'https://ibrahimerkal.com.tr/filmografi/sirilsiklam-dizi-film/'),
  ('sirilsiklam', 'publisher-esref-kolcak', 'Eşref Kolçak', 'actor', NULL, 'https://ibrahimerkal.com.tr/filmografi/sirilsiklam-dizi-film/'),
  ('sirilsiklam', 'publisher-kuzey-vargin', 'Kuzey Vargın', 'actor', NULL, 'https://ibrahimerkal.com.tr/filmografi/sirilsiklam-dizi-film/'),
  ('sirilsiklam', 'tvmaze-134649', 'Engin Günay', 'actor', 'Recep', 'https://ibrahimerkal.com.tr/filmografi/sirilsiklam-dizi-film/'),
  ('sirilsiklam', 'publisher-sener-gezgen', 'Şener Gezgen', 'actor', 'Süleyman', 'https://ibrahimerkal.com.tr/filmografi/sirilsiklam-dizi-film/'),
  ('sirilsiklam', 'publisher-melisa-pirlant', 'Melisa Pırlant', 'actor', 'Küçük Lale', 'https://ibrahimerkal.com.tr/filmografi/sirilsiklam-dizi-film/'),
  ('sirilsiklam', 'publisher-sinem-cinshan', 'Sinem Cinshan', 'actor', 'Küçük Mine', 'https://ibrahimerkal.com.tr/filmografi/sirilsiklam-dizi-film/'),
  ('sirilsiklam', 'publisher-mehmet-soydan', 'Mehmet Soydan', 'actor', 'Küçük İbrahim', 'https://ibrahimerkal.com.tr/filmografi/sirilsiklam-dizi-film/'),
  ('sirilsiklam', 'publisher-arzu-yildirim', 'Arzu Yıldırım', 'actor', NULL, 'https://ibrahimerkal.com.tr/filmografi/sirilsiklam-dizi-film/'),
  ('sirilsiklam', 'tvmaze-101025', 'Burçin Terzioğlu', 'actor', NULL, 'https://ibrahimerkal.com.tr/filmografi/sirilsiklam-dizi-film/'),
  ('sirilsiklam', 'tvmaze-412343', 'Emine Ün', 'actor', NULL, 'https://ibrahimerkal.com.tr/filmografi/sirilsiklam-dizi-film/'),
  ('sirilsiklam', 'publisher-seda-sevin', 'Seda Sevin', 'actor', NULL, 'https://ibrahimerkal.com.tr/filmografi/sirilsiklam-dizi-film/'),
  ('sirilsiklam', 'publisher-petek-dincoz', 'Petek Dinçöz', 'actor', NULL, 'https://ibrahimerkal.com.tr/filmografi/sirilsiklam-dizi-film/'),
  ('sirilsiklam', 'publisher-sahin-sekman', 'Şahin Sekman', 'actor', NULL, 'https://ibrahimerkal.com.tr/filmografi/sirilsiklam-dizi-film/'),
  ('sirilsiklam', 'publisher-ramazan-akboga', 'Ramazan Akboğa', 'actor', 'Gardiyan', 'https://ibrahimerkal.com.tr/filmografi/sirilsiklam-dizi-film/'),
  ('sirilsiklam', 'publisher-mert-kutlug', 'Mert Kutluğ', 'actor', NULL, 'https://ibrahimerkal.com.tr/filmografi/sirilsiklam-dizi-film/'),
  ('sirilsiklam', 'tvmaze-188224', 'Özgür Ozan', 'actor', 'Patron', 'https://ibrahimerkal.com.tr/filmografi/sirilsiklam-dizi-film/'),
  ('sirilsiklam', 'publisher-turgut-ozatay', 'Turgut Özatay', 'actor', NULL, 'https://ibrahimerkal.com.tr/filmografi/sirilsiklam-dizi-film/'),
  ('sirilsiklam', 'publisher-funda-gurdag', 'Funda Gürdağ', 'actor', NULL, 'https://ibrahimerkal.com.tr/filmografi/sirilsiklam-dizi-film/'),
  ('sirilsiklam', 'publisher-muzaffer-turan', 'Muzaffer Turan', 'actor', NULL, 'https://ibrahimerkal.com.tr/filmografi/sirilsiklam-dizi-film/'),
  ('sirilsiklam', 'publisher-cemal-tezer', 'Cemal Tezer', 'actor', NULL, 'https://ibrahimerkal.com.tr/filmografi/sirilsiklam-dizi-film/'),
  ('sirilsiklam', 'publisher-osman-cavci', 'Osman Cavcı', 'actor', NULL, 'https://ibrahimerkal.com.tr/filmografi/sirilsiklam-dizi-film/'),
  ('sirilsiklam', 'publisher-tuncer-necmioglu', 'Tuncer Necmioğlu', 'actor', NULL, 'https://ibrahimerkal.com.tr/filmografi/sirilsiklam-dizi-film/'),
  ('sirilsiklam', 'publisher-esra-balamir', 'Esra Balamir', 'actor', NULL, 'https://ibrahimerkal.com.tr/filmografi/sirilsiklam-dizi-film/'),
  ('sirilsiklam', 'publisher-temel-gursu', 'Temel Gürsu', 'director', NULL, 'https://ibrahimerkal.com.tr/filmografi/sirilsiklam-dizi-film/'),
  ('sirilsiklam', 'publisher-arda-uskan', 'Arda Uskan', 'writer', NULL, 'https://ibrahimerkal.com.tr/filmografi/sirilsiklam-dizi-film/'),
  ('sirilsiklam', 'publisher-kubilay-zerener', 'Kubilay Zerener', 'writer', NULL, 'https://ibrahimerkal.com.tr/filmografi/sirilsiklam-dizi-film/'),
  ('sirilsiklam', 'publisher-selcuk-akman', 'Selçuk Akman', 'writer', NULL, 'https://ibrahimerkal.com.tr/filmografi/sirilsiklam-dizi-film/')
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
