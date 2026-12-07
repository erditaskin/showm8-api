-- Two original prime-time Kanal D runs from 2004 and 2005.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('odunc-hayat', 'Ödünç Hayat', 2005, 'Drama', 'drama', 'https://www.sinematurk.com/film/9475-oeduenc-hayat', 'https://www.kanald.com.tr/odunchayat', ARRAY[5], 'Kanal D'),
  ('omuz-omuza', 'Omuz Omuza', 2004, 'Drama', 'drama', 'https://www.sinematurk.com/film/8499-omuz-omuza', 'https://www.beyazperde.com/diziler/dizi-9880/', ARRAY[39], 'Kanal D');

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
  ('odunc-hayat', 'tvmaze-133856', 'Çetin Tekindor', 'actor', 'Edip', 'https://www.sinematurk.com/film/9475-oeduenc-hayat'),
  ('odunc-hayat', 'tvmaze-411038', 'Selda Alkor', 'actor', 'Saadet', 'https://www.sinematurk.com/film/9475-oeduenc-hayat'),
  ('odunc-hayat', 'tvmaze-417758', 'Settar Tanrıöğen', 'actor', 'Nusret', 'https://www.sinematurk.com/film/9475-oeduenc-hayat'),
  ('odunc-hayat', 'publisher-cosku-cem-akkaya', 'Coşku Cem Akkaya', 'actor', 'Cem', 'https://www.sinematurk.com/film/9475-oeduenc-hayat'),
  ('odunc-hayat', 'tvmaze-452174', 'Melike Güner', 'actor', 'Mine', 'https://www.sinematurk.com/film/9475-oeduenc-hayat'),
  ('odunc-hayat', 'tvmaze-138231', 'Suzan Aksoy', 'actor', 'Melek', 'https://www.sinematurk.com/film/9475-oeduenc-hayat'),
  ('odunc-hayat', 'tvmaze-137827', 'Berrak Tüzünataç', 'actor', 'Feyzan', 'https://www.sinematurk.com/film/9475-oeduenc-hayat'),
  ('odunc-hayat', 'publisher-selda-ozbek', 'Selda Özbek', 'actor', 'Afet', 'https://www.sinematurk.com/film/9475-oeduenc-hayat'),
  ('odunc-hayat', 'tvmaze-136305', 'Ali Düşenkalkar', 'actor', 'Taner', 'https://www.sinematurk.com/film/9475-oeduenc-hayat'),
  ('odunc-hayat', 'tvmaze-137852', 'Cenk Ertan', 'actor', 'Cemal', 'https://www.sinematurk.com/film/9475-oeduenc-hayat'),
  ('odunc-hayat', 'publisher-yesim-gul-aksar', 'Yeşim Gül Akşar', 'actor', 'Jale', 'https://www.sinematurk.com/film/9475-oeduenc-hayat'),
  ('odunc-hayat', 'tvmaze-312427', 'Kubilay Tunçer', 'actor', 'Fatih', 'https://www.sinematurk.com/film/9475-oeduenc-hayat'),
  ('odunc-hayat', 'publisher-yesim-kocak', 'Yeşim Koçak', 'actor', 'Dilara', 'https://www.sinematurk.com/film/9475-oeduenc-hayat'),
  ('odunc-hayat', 'tvmaze-152404', 'Hare Sürel', 'actor', 'Maria', 'https://www.sinematurk.com/film/9475-oeduenc-hayat'),
  ('odunc-hayat', 'publisher-turkan-avci', 'Türkan Avcı', 'actor', NULL, 'https://www.sinematurk.com/film/9475-oeduenc-hayat'),
  ('odunc-hayat', 'tvmaze-138233', 'Cavit Çetin Güner', 'actor', 'Hakan', 'https://www.sinematurk.com/film/9475-oeduenc-hayat'),
  ('odunc-hayat', 'tvmaze-460568', 'Ali Pınar', 'actor', 'Hüsnü', 'https://www.sinematurk.com/film/9475-oeduenc-hayat'),
  ('odunc-hayat', 'publisher-seniz-kurultay', 'Şeniz Kurultay', 'actor', 'Zeynep', 'https://www.sinematurk.com/film/9475-oeduenc-hayat'),
  ('odunc-hayat', 'publisher-ilhami-adsal', 'İlhami Adsal', 'actor', 'Kenan', 'https://www.sinematurk.com/film/9475-oeduenc-hayat'),
  ('odunc-hayat', 'tvmaze-377618', 'Tolga Karel', 'actor', 'Renan', 'https://www.sinematurk.com/film/9475-oeduenc-hayat'),
  ('odunc-hayat', 'tvmaze-133947', 'Erdal Beşikçioğlu', 'actor', 'Mustafa', 'https://www.sinematurk.com/film/9475-oeduenc-hayat'),
  ('odunc-hayat', 'publisher-nihat-durak', 'Nihat Durak', 'director', NULL, 'https://www.sinematurk.com/film/9475-oeduenc-hayat'),
  ('odunc-hayat', 'wikidata-q6087255', 'Mahinur Ergun', 'writer', NULL, 'https://www.sinematurk.com/film/9475-oeduenc-hayat'),
  ('odunc-hayat', 'publisher-deniz-ergun', 'Deniz Ergun', 'writer', NULL, 'https://www.sinematurk.com/film/9475-oeduenc-hayat'),
  ('odunc-hayat', 'publisher-deniz-aksoyer', 'Deniz Aksoyer', 'writer', NULL, 'https://www.sinematurk.com/film/9475-oeduenc-hayat'),
  ('omuz-omuza', 'tvmaze-209333', 'Pınar Altuğ', 'actor', 'Nisan Öz', 'https://www.sinematurk.com/film/8499-omuz-omuza'),
  ('omuz-omuza', 'tvmaze-199188', 'Ebru Cündübeyoğlu', 'actor', 'Sevilay Şen', 'https://www.sinematurk.com/film/8499-omuz-omuza'),
  ('omuz-omuza', 'tvmaze-310170', 'Betül Şahin', 'actor', 'Halide Sürmeli', 'https://www.sinematurk.com/film/8499-omuz-omuza'),
  ('omuz-omuza', 'tvmaze-129263', 'Dolunay Soysert', 'actor', 'Firdevs Alpaslan', 'https://www.sinematurk.com/film/8499-omuz-omuza'),
  ('omuz-omuza', 'publisher-tolga-savaci', 'Tolga Savacı', 'actor', 'Murat Gültekin', 'https://www.sinematurk.com/film/8499-omuz-omuza'),
  ('omuz-omuza', 'tvmaze-137340', 'Bekir Aksoy', 'actor', 'Ali Karlı', 'https://www.sinematurk.com/film/8499-omuz-omuza'),
  ('omuz-omuza', 'publisher-sennur-kaya', 'Sennur Kaya', 'actor', 'Fitnat Öz', 'https://www.sinematurk.com/film/8499-omuz-omuza'),
  ('omuz-omuza', 'tvmaze-138230', 'Şencan Güleryüz', 'actor', 'Kemal Alemdağ', 'https://www.sinematurk.com/film/8499-omuz-omuza'),
  ('omuz-omuza', 'tvmaze-138236', 'Hakan Vanlı', 'actor', 'Mustafa Alpaslan', 'https://www.sinematurk.com/film/8499-omuz-omuza'),
  ('omuz-omuza', 'publisher-kayra-senocak', 'Kayra Şenocak', 'actor', 'Onur', 'https://www.sinematurk.com/film/8499-omuz-omuza'),
  ('omuz-omuza', 'tvmaze-190339', 'Başay Okay', 'actor', 'Berrin Aydoğdu', 'https://www.sinematurk.com/film/8499-omuz-omuza'),
  ('omuz-omuza', 'publisher-hilmi-erdem', 'Hilmi Erdem', 'actor', 'Cemgil Çopuroğlu', 'https://www.sinematurk.com/film/8499-omuz-omuza'),
  ('omuz-omuza', 'publisher-gulen-karaman', 'Gülen Karaman', 'actor', 'Seval Arslan', 'https://www.sinematurk.com/film/8499-omuz-omuza'),
  ('omuz-omuza', 'publisher-ankarali-turgut', 'Ankaralı Turgut', 'actor', 'Bahtiyar Uludağ', 'https://www.sinematurk.com/film/8499-omuz-omuza'),
  ('omuz-omuza', 'publisher-gizem-terzioglu', 'Gizem Terzioğlu', 'actor', 'Özge Alparslan', 'https://www.sinematurk.com/film/8499-omuz-omuza'),
  ('omuz-omuza', 'publisher-nihal-karatas', 'Nihal Karataş', 'actor', 'Buse Gültekin', 'https://www.sinematurk.com/film/8499-omuz-omuza'),
  ('omuz-omuza', 'publisher-merve-sevi', 'Merve Sevi', 'actor', 'Burcu Öz', 'https://www.sinematurk.com/film/8499-omuz-omuza'),
  ('omuz-omuza', 'tvmaze-139158', 'Sinan Albayrak', 'actor', 'Cem', 'https://www.sinematurk.com/film/8499-omuz-omuza'),
  ('omuz-omuza', 'tvmaze-134860', 'İlker Ayrık', 'actor', 'Tufan Türe', 'https://www.sinematurk.com/film/8499-omuz-omuza'),
  ('omuz-omuza', 'publisher-didem-erol', 'Didem Erol', 'actor', 'Olcay', 'https://www.sinematurk.com/film/8499-omuz-omuza'),
  ('omuz-omuza', 'tvmaze-137356', 'Damla Sönmez', 'actor', 'Pelin', 'https://www.sinematurk.com/film/8499-omuz-omuza'),
  ('omuz-omuza', 'publisher-damla-debre', 'Damla Debre', 'actor', 'Aydan Gültekin', 'https://www.sinematurk.com/film/8499-omuz-omuza'),
  ('omuz-omuza', 'publisher-berke-hurcan', 'Berke Hürcan', 'actor', 'Mehmet', 'https://www.sinematurk.com/film/8499-omuz-omuza'),
  ('omuz-omuza', 'tvmaze-245405', 'Can Verel', 'actor', 'Batu', 'https://www.sinematurk.com/film/8499-omuz-omuza'),
  ('omuz-omuza', 'wikidata-q31189612', 'Ersoy Güler', 'director', NULL, 'https://www.sinematurk.com/film/8499-omuz-omuza'),
  ('omuz-omuza', 'publisher-deniz-akcay', 'Deniz Akçay', 'writer', NULL, 'https://www.sinematurk.com/film/8499-omuz-omuza'),
  ('omuz-omuza', 'publisher-mustafa-ugur-yagcioglu', 'Mustafa Uğur Yağcıoğlu', 'writer', NULL, 'https://www.sinematurk.com/film/8499-omuz-omuza')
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
