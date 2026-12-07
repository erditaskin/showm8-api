-- Star TV and atv series from the 2007 television season.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('ask-kapiyi-calinca', 'Aşk Kapıyı Çalınca', 2007, 'Drama', 'drama', 'https://www.sinemalar.com/oyuncular/31659/ask-kapiyi-calinca', 'https://www.youtube.com/watch?v=O32mcNxGX9g', ARRAY[8], 'Star TV'),
  ('benden-baba-olmaz', 'Benden Baba Olmaz', 2007, 'Komedi', 'comedy', 'https://www.castmedya.net/projeler/arsiv/benden-baba-olmaz/', 'https://www.thetvdb.com/series/benden-baba-olmaz/episodes/10392460', ARRAY[16], 'Star TV'),
  ('affedilmeyen', 'Affedilmeyen', 2007, 'Drama', 'drama', 'https://www.sinemalar.com/film/9553/affedilmeyen', 'https://lumovio.app/title/rhcsn5zr-affedilmeyen', ARRAY[5], 'atv');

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
  ('ask-kapiyi-calinca', 'tvmaze-309591', 'Burak Kut', 'actor', NULL, 'https://www.sinemalar.com/oyuncular/31659/ask-kapiyi-calinca'),
  ('ask-kapiyi-calinca', 'publisher-ipek-erdem', 'İpek Erdem', 'actor', 'Ela', 'https://www.sinemalar.com/oyuncular/31659/ask-kapiyi-calinca'),
  ('ask-kapiyi-calinca', 'publisher-asli-yilmaz', 'Aslı Yılmaz', 'actor', 'Duygu', 'https://www.sinemalar.com/oyuncular/31659/ask-kapiyi-calinca'),
  ('ask-kapiyi-calinca', 'publisher-burak-davutoglu', 'Burak Davutoğlu', 'actor', 'Murat', 'https://www.sinemalar.com/oyuncular/31659/ask-kapiyi-calinca'),
  ('ask-kapiyi-calinca', 'publisher-bahar-oztan', 'Bahar Öztan', 'actor', 'Nilgün', 'https://www.sinemalar.com/oyuncular/31659/ask-kapiyi-calinca'),
  ('ask-kapiyi-calinca', 'publisher-humeyra-aydogdu', 'Hümeyra Aydoğdu', 'actor', 'Begüm', 'https://www.sinemalar.com/oyuncular/31659/ask-kapiyi-calinca'),
  ('ask-kapiyi-calinca', 'publisher-bersun-gorica', 'Bersun Goriça', 'actor', 'Atike', 'https://www.sinemalar.com/oyuncular/31659/ask-kapiyi-calinca'),
  ('ask-kapiyi-calinca', 'publisher-nihal-menzil', 'Nihal Menzil', 'actor', 'Meral', 'https://www.sinemalar.com/oyuncular/31659/ask-kapiyi-calinca'),
  ('ask-kapiyi-calinca', 'tvmaze-310177', 'Erdal Küçükkömürcü', 'actor', 'Kamil', 'https://www.sinemalar.com/oyuncular/31659/ask-kapiyi-calinca'),
  ('ask-kapiyi-calinca', 'publisher-aykut-koseler', 'Aykut Köseler', 'actor', NULL, 'https://www.sinemalar.com/oyuncular/31659/ask-kapiyi-calinca'),
  ('ask-kapiyi-calinca', 'publisher-deniz-ozmen', 'Deniz Özmen', 'actor', 'Aytek', 'https://www.sinemalar.com/oyuncular/31659/ask-kapiyi-calinca'),
  ('ask-kapiyi-calinca', 'publisher-selcuk-ozdogan', 'Selçuk Özdoğan', 'actor', 'Hacı Dayı', 'https://www.sinemalar.com/oyuncular/31659/ask-kapiyi-calinca'),
  ('ask-kapiyi-calinca', 'publisher-serap-matyas', 'Serap Matyaş', 'actor', 'İlknur', 'https://www.sinemalar.com/oyuncular/31659/ask-kapiyi-calinca'),
  ('ask-kapiyi-calinca', 'publisher-serkan-uzuner', 'Serkan Uzuner', 'actor', 'Zülküf', 'https://www.sinemalar.com/oyuncular/31659/ask-kapiyi-calinca'),
  ('ask-kapiyi-calinca', 'publisher-caglar-tufekci', 'Çağlar Tüfekçi', 'actor', 'Yusuf', 'https://www.sinemalar.com/oyuncular/31659/ask-kapiyi-calinca'),
  ('ask-kapiyi-calinca', 'publisher-gokhan-ozaras', 'Gökhan Özaras', 'actor', 'Mert', 'https://www.sinemalar.com/oyuncular/31659/ask-kapiyi-calinca'),
  ('ask-kapiyi-calinca', 'publisher-semra-kaygun', 'Semra Kaygun', 'actor', 'Asuman', 'https://www.sinemalar.com/oyuncular/31659/ask-kapiyi-calinca'),
  ('ask-kapiyi-calinca', 'publisher-gokhan-erkut', 'Gökhan Erkut', 'director', NULL, 'https://www.sinemalar.com/oyuncular/31659/ask-kapiyi-calinca'),
  ('ask-kapiyi-calinca', 'publisher-filiz-alpgezmen', 'Filiz Alpgezmen', 'writer', NULL, 'https://www.sinemalar.com/oyuncular/31659/ask-kapiyi-calinca'),
  ('ask-kapiyi-calinca', 'publisher-eylem-akin', 'Eylem Akın', 'writer', NULL, 'https://www.sinemalar.com/oyuncular/31659/ask-kapiyi-calinca'),
  ('benden-baba-olmaz', 'publisher-atilgan-gumus', 'Atılgan Gümüş', 'actor', 'Soner', 'https://www.castmedya.net/projeler/arsiv/benden-baba-olmaz/'),
  ('benden-baba-olmaz', 'tvmaze-113569', 'Tarık Ünlüoğlu', 'actor', 'Sami', 'https://www.castmedya.net/projeler/arsiv/benden-baba-olmaz/'),
  ('benden-baba-olmaz', 'publisher-gulnihal-demir', 'Gülnihal Demir', 'actor', 'Kadife', 'https://www.castmedya.net/projeler/arsiv/benden-baba-olmaz/'),
  ('benden-baba-olmaz', 'publisher-almila-uluer', 'Almila Uluer', 'actor', 'Aylin', 'https://www.castmedya.net/projeler/arsiv/benden-baba-olmaz/'),
  ('benden-baba-olmaz', 'tvmaze-149881', 'Gülenay Kalkan', 'actor', 'Suzan', 'https://www.castmedya.net/projeler/arsiv/benden-baba-olmaz/'),
  ('benden-baba-olmaz', 'tvmaze-209334', 'Volkan Severcan', 'actor', 'Doğan', 'https://www.castmedya.net/projeler/arsiv/benden-baba-olmaz/'),
  ('benden-baba-olmaz', 'tvmaze-110856', 'Mine Tugay', 'actor', 'Sevil', 'https://www.castmedya.net/projeler/arsiv/benden-baba-olmaz/'),
  ('benden-baba-olmaz', 'publisher-okan-tangucu', 'Okan Tangücü', 'actor', 'Efe', 'https://www.castmedya.net/projeler/arsiv/benden-baba-olmaz/'),
  ('benden-baba-olmaz', 'tvmaze-460568', 'Ali Pınar', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/benden-baba-olmaz/'),
  ('benden-baba-olmaz', 'publisher-pelin-yoru', 'Pelin Yoru', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/benden-baba-olmaz/'),
  ('benden-baba-olmaz', 'tvmaze-136953', 'Nur Fettahoğlu', 'actor', 'Tülay Cenk', 'https://www.castmedya.net/projeler/arsiv/benden-baba-olmaz/'),
  ('benden-baba-olmaz', 'publisher-recep-yener', 'Recep Yener', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/benden-baba-olmaz/'),
  ('benden-baba-olmaz', 'publisher-guclu-yalciner', 'Güçlü Yalçıner', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/benden-baba-olmaz/'),
  ('benden-baba-olmaz', 'publisher-tankut-kilinc', 'Tankut Kılınç', 'director', NULL, 'https://www.castmedya.net/projeler/arsiv/benden-baba-olmaz/'),
  ('benden-baba-olmaz', 'publisher-murat-aras', 'Murat Aras', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/benden-baba-olmaz/'),
  ('affedilmeyen', 'publisher-polat-bilgin', 'Polat Bilgin', 'actor', 'Aziz', 'https://www.sinemalar.com/film/9553/affedilmeyen'),
  ('affedilmeyen', 'tvmaze-137827', 'Berrak Tüzünataç', 'actor', 'Duygu', 'https://www.sinemalar.com/film/9553/affedilmeyen'),
  ('affedilmeyen', 'tvmaze-326260', 'Ayfer Dönmez', 'actor', 'Ayşe', 'https://www.sinemalar.com/film/9553/affedilmeyen'),
  ('affedilmeyen', 'publisher-serhat-nalbantoglu', 'Serhat Nalbantoğlu', 'actor', NULL, 'https://www.sinemalar.com/film/9553/affedilmeyen'),
  ('affedilmeyen', 'publisher-aytac-agirlar', 'Aytaç Ağırlar', 'actor', NULL, 'https://www.sinemalar.com/film/9553/affedilmeyen'),
  ('affedilmeyen', 'publisher-dincer-cekmez', 'Dinçer Çekmez', 'actor', NULL, 'https://www.sinemalar.com/film/9553/affedilmeyen'),
  ('affedilmeyen', 'publisher-remzi-evren', 'Remzi Evren', 'actor', NULL, 'https://www.sinemalar.com/film/9553/affedilmeyen'),
  ('affedilmeyen', 'publisher-mehmet-uslu', 'Mehmet Uslu', 'actor', NULL, 'https://www.sinemalar.com/film/9553/affedilmeyen'),
  ('affedilmeyen', 'tvmaze-142229', 'Müge Akyamaç', 'actor', NULL, 'https://www.sinemalar.com/film/9553/affedilmeyen'),
  ('affedilmeyen', 'publisher-mehmet-atay', 'Mehmet Atay', 'actor', NULL, 'https://www.sinemalar.com/film/9553/affedilmeyen'),
  ('affedilmeyen', 'tvmaze-183242', 'Gökhan Bekletenler', 'actor', NULL, 'https://www.sinemalar.com/film/9553/affedilmeyen'),
  ('affedilmeyen', 'publisher-ruhsar-ocal', 'Ruhsar Öcal', 'actor', NULL, 'https://www.sinemalar.com/film/9553/affedilmeyen'),
  ('affedilmeyen', 'tvmaze-136606', 'Engin Altan Düzyatan', 'actor', 'Orhan', 'https://www.sinemalar.com/film/9553/affedilmeyen'),
  ('affedilmeyen', 'tvmaze-310168', 'Damla Özen', 'actor', NULL, 'https://www.sinemalar.com/film/9553/affedilmeyen'),
  ('affedilmeyen', 'publisher-burcak-isimer', 'Burçak Işımer', 'actor', NULL, 'https://www.sinemalar.com/film/9553/affedilmeyen'),
  ('affedilmeyen', 'tvmaze-137619', 'Bahri Beyat', 'actor', NULL, 'https://www.sinemalar.com/film/9553/affedilmeyen'),
  ('affedilmeyen', 'tvmaze-214691', 'Kevork Türker', 'actor', NULL, 'https://www.sinemalar.com/film/9553/affedilmeyen'),
  ('affedilmeyen', 'tvmaze-139161', 'Ahu Sungur', 'actor', NULL, 'https://www.sinemalar.com/film/9553/affedilmeyen'),
  ('affedilmeyen', 'wikidata-q21525123', 'Faruk Teber', 'director', NULL, 'https://www.sinemalar.com/film/9553/affedilmeyen'),
  ('affedilmeyen', 'publisher-elif-usman', 'Elif Usman', 'writer', NULL, 'https://www.sinemalar.com/film/9553/affedilmeyen'),
  ('affedilmeyen', 'publisher-zulkuf-yucel', 'Zülküf Yücel', 'writer', NULL, 'https://www.sinemalar.com/film/9553/affedilmeyen'),
  ('affedilmeyen', 'publisher-can-sinan', 'Can Sinan', 'writer', NULL, 'https://www.sinemalar.com/film/9553/affedilmeyen'),
  ('affedilmeyen', 'publisher-hurer-ebeoglu', 'Hürer Ebeoğlu', 'writer', NULL, 'https://www.sinemalar.com/film/9553/affedilmeyen')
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
