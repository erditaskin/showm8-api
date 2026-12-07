-- Two atv series from 2006 with corroborated episode totals.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('kadin-severse', 'Kadın Severse', 2006, 'Komedi', 'comedy', 'https://www.sinemalar.com/oyuncular/83623/kadin-severse', 'https://www.youtube.com/watch?v=etArpHa6fck', ARRAY[6], 'atv'),
  ('kus-dili', 'Kuş Dili', 2006, 'Drama', 'drama', 'https://www.sinemalar.com/dizi/95672/kus-dili', 'https://sinemaz.com/dizi/kus-dili', ARRAY[12], 'atv');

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
  ('kadin-severse', 'tvmaze-123016', 'Hülya Avşar', 'actor', 'Deniz Ertekin', 'https://www.sinemalar.com/oyuncular/83623/kadin-severse'),
  ('kadin-severse', 'tvmaze-139158', 'Sinan Albayrak', 'actor', 'Murat', 'https://www.sinemalar.com/oyuncular/83623/kadin-severse'),
  ('kadin-severse', 'publisher-altan-gunbay', 'Altan Günbay', 'actor', NULL, 'https://www.sinemalar.com/oyuncular/83623/kadin-severse'),
  ('kadin-severse', 'publisher-sevinc-aktansel', 'Sevinç Aktansel', 'actor', NULL, 'https://www.sinemalar.com/oyuncular/83623/kadin-severse'),
  ('kadin-severse', 'publisher-ahmet-bilgin', 'Ahmet Bilgin', 'actor', NULL, 'https://www.sinemalar.com/oyuncular/83623/kadin-severse'),
  ('kadin-severse', 'publisher-ahmet-tanik', 'Ahmet Tanık', 'actor', NULL, 'https://www.sinemalar.com/oyuncular/83623/kadin-severse'),
  ('kadin-severse', 'publisher-dursun-ali-sarioglu', 'Dursun Ali Sarıoğlu', 'actor', NULL, 'https://www.sinemalar.com/oyuncular/83623/kadin-severse'),
  ('kadin-severse', 'publisher-deniz-arcak', 'Deniz Arcak', 'actor', NULL, 'https://www.sinemalar.com/oyuncular/83623/kadin-severse'),
  ('kadin-severse', 'publisher-husnu-senlendirici', 'Hüsnü Şenlendirici', 'actor', NULL, 'https://www.sinemalar.com/oyuncular/83623/kadin-severse'),
  ('kadin-severse', 'publisher-nami-esatgil', 'Nami Esatgil', 'actor', NULL, 'https://www.sinemalar.com/oyuncular/83623/kadin-severse'),
  ('kadin-severse', 'publisher-selin-yildirim', 'Selin Yıldırım', 'actor', NULL, 'https://www.sinemalar.com/oyuncular/83623/kadin-severse'),
  ('kadin-severse', 'publisher-esra-harmanda', 'Esra Harmanda', 'actor', NULL, 'https://www.sinemalar.com/oyuncular/83623/kadin-severse'),
  ('kadin-severse', 'publisher-nejat-birecik', 'Nejat Birecik', 'actor', NULL, 'https://www.sinemalar.com/oyuncular/83623/kadin-severse'),
  ('kadin-severse', 'publisher-muzaffer-demirel', 'Muzaffer Demirel', 'actor', NULL, 'https://www.sinemalar.com/oyuncular/83623/kadin-severse'),
  ('kadin-severse', 'publisher-caner-candarli', 'Caner Candarlı', 'actor', NULL, 'https://www.sinemalar.com/oyuncular/83623/kadin-severse'),
  ('kadin-severse', 'publisher-eda-akman', 'Eda Akman', 'actor', NULL, 'https://www.sinemalar.com/oyuncular/83623/kadin-severse'),
  ('kadin-severse', 'tvmaze-491959', 'Haki Biçici', 'actor', NULL, 'https://www.sinemalar.com/oyuncular/83623/kadin-severse'),
  ('kadin-severse', 'publisher-bora-tekay', 'Bora Tekay', 'director', NULL, 'https://www.sinemalar.com/oyuncular/83623/kadin-severse'),
  ('kadin-severse', 'publisher-birol-guven', 'Birol Güven', 'writer', NULL, 'https://www.sinemalar.com/oyuncular/83623/kadin-severse'),
  ('kadin-severse', 'publisher-inan-gungoren', 'İnan Güngören', 'writer', NULL, 'https://www.sinemalar.com/oyuncular/83623/kadin-severse'),
  ('kadin-severse', 'publisher-sinan-bicici', 'Sinan Biçici', 'writer', NULL, 'https://www.sinemalar.com/oyuncular/83623/kadin-severse'),
  ('kus-dili', 'publisher-mujde-ar', 'Müjde Ar', 'actor', 'Asiye', 'https://www.sinemalar.com/dizi/95672/kus-dili'),
  ('kus-dili', 'tvmaze-137634', 'Selçuk Yöntem', 'actor', 'Şükrü', 'https://www.sinemalar.com/dizi/95672/kus-dili'),
  ('kus-dili', 'tvmaze-138239', 'Hande Subaşı', 'actor', 'Fidan', 'https://www.sinemalar.com/dizi/95672/kus-dili'),
  ('kus-dili', 'tvmaze-463325', 'Uğur Pektaş', 'actor', 'Yunus', 'https://www.sinemalar.com/dizi/95672/kus-dili'),
  ('kus-dili', 'publisher-hilmi-erdem', 'Hilmi Erdem', 'actor', 'Davut', 'https://www.sinemalar.com/dizi/95672/kus-dili'),
  ('kus-dili', 'publisher-baris-aksavas', 'Barış Aksavaş', 'actor', 'İrfan', 'https://www.sinemalar.com/dizi/95672/kus-dili'),
  ('kus-dili', 'publisher-maral-uner', 'Maral Üner', 'actor', 'Koca Nene', 'https://www.sinemalar.com/dizi/95672/kus-dili'),
  ('kus-dili', 'publisher-sureyya-davulcuoglu', 'Süreyya Davulcuoğlu', 'actor', 'Hatice Ana', 'https://www.sinemalar.com/dizi/95672/kus-dili'),
  ('kus-dili', 'publisher-gafur-uzuner', 'Gafur Uzuner', 'actor', 'Muhtar', 'https://www.sinemalar.com/dizi/95672/kus-dili'),
  ('kus-dili', 'publisher-koray-ergun', 'Koray Ergun', 'actor', 'Mahmut', 'https://www.sinemalar.com/dizi/95672/kus-dili'),
  ('kus-dili', 'publisher-burcin-ucuncuoglu', 'Burçin Üçüncüoğlu', 'actor', 'Kadir', 'https://www.sinemalar.com/dizi/95672/kus-dili'),
  ('kus-dili', 'tvmaze-310179', 'Ferhat Yılmaz', 'actor', 'Pancar Hamdi', 'https://www.sinemalar.com/dizi/95672/kus-dili'),
  ('kus-dili', 'publisher-cemil-ozbayer', 'Cemil Özbayer', 'actor', 'Adem', 'https://www.sinemalar.com/dizi/95672/kus-dili'),
  ('kus-dili', 'publisher-sahnaz-cakiralp', 'Şahnaz Çakıralp', 'actor', 'Güllü', 'https://www.sinemalar.com/dizi/95672/kus-dili'),
  ('kus-dili', 'tvmaze-321465', 'Metin Çekmez', 'actor', 'Temel Reis', 'https://www.sinemalar.com/dizi/95672/kus-dili'),
  ('kus-dili', 'publisher-idil-celiker', 'İdil Çeliker', 'actor', 'Fatoş Seğmen', 'https://www.sinemalar.com/dizi/95672/kus-dili'),
  ('kus-dili', 'tvmaze-98421', 'Aleyna Solaker', 'actor', NULL, 'https://www.sinemalar.com/dizi/95672/kus-dili'),
  ('kus-dili', 'tvmaze-98606', 'Levent Can', 'actor', NULL, 'https://www.sinemalar.com/dizi/95672/kus-dili'),
  ('kus-dili', 'publisher-kemal-iskender', 'Kemal İskender', 'actor', NULL, 'https://www.sinemalar.com/dizi/95672/kus-dili'),
  ('kus-dili', 'publisher-cem-akyoldas', 'Cem Akyoldaş', 'director', NULL, 'https://www.sinemalar.com/dizi/95672/kus-dili'),
  ('kus-dili', 'publisher-gulin-tokat', 'Gülin Tokat', 'writer', NULL, 'https://www.sinemalar.com/dizi/95672/kus-dili'),
  ('kus-dili', 'publisher-safak-ersavas', 'Şafak Ersavaş', 'writer', NULL, 'https://www.sinemalar.com/dizi/95672/kus-dili')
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
