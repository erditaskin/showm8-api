-- TRT archive review. The year follows the documented broadcast, while the TRT festival biography lists the 1997 production year.
-- https://www.trtbelgesel.com/webimage/file/Katalog.pdf#page=51
-- https://lapsusdergi.com/2020/05/07/biket-ilhan/
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('kurtlar-sofrasi', 'Kurtlar Sofrası', 1999, 'Drama', 'drama', 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1999/3/28/16', ARRAY[8], 'TRT 1');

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
  ('kurtlar-sofrasi', 'tvmaze-137289', 'Deniz Uğur', 'actor', 'Ümit', 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'tvmaze-138236', 'Hakan Vanlı', 'actor', 'Mahmut', 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'publisher-mazlum-kiper', 'Mazlum Kiper', 'actor', NULL, 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'tvmaze-101021', 'Tuncel Kurtiz', 'actor', 'Beygir Kazım', 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'tvmaze-166068', 'Aysun Metiner', 'actor', 'Gilda', 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'publisher-murat-karasu', 'Murat Karasu', 'actor', 'Komiser', 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'publisher-mahmut-gokgoz', 'Mahmut Gökgöz', 'actor', NULL, 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'publisher-sukran-gungor', 'Şükran Güngör', 'actor', NULL, 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'publisher-metin-belgin', 'Metin Belgin', 'actor', NULL, 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'tvmaze-134335', 'Hakan Gerçek', 'actor', 'Bekir', 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'publisher-devlet-devrim', 'Devlet Devrim', 'actor', 'Zehra', 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'publisher-suna-yildizoglu', 'Suna Yıldızoğlu', 'actor', NULL, 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'publisher-tunca-yonder', 'Tunca Yönder', 'actor', NULL, 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'tvmaze-142229', 'Müge Akyamaç', 'actor', 'Aysel', 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'publisher-vala-onengut', 'Vala Önengüt', 'actor', NULL, 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'publisher-cuneyt-caliskur', 'Cüneyt Çalışkur', 'actor', NULL, 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'publisher-naci-celik-berksoy', 'Naci Çelik Berksoy', 'actor', NULL, 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'publisher-suzan-avci', 'Suzan Avcı', 'actor', NULL, 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'publisher-emin-gumuskaya', 'Emin Gümüşkaya', 'actor', 'Suzi''nin babası', 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'publisher-sahin-erguney', 'Şahin Ergüney', 'actor', NULL, 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'publisher-tayfun-eraslan', 'Tayfun Eraslan', 'actor', NULL, 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'publisher-baykal-kent', 'Baykal Kent', 'actor', NULL, 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'tvmaze-137340', 'Bekir Aksoy', 'actor', NULL, 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'publisher-kenan-pars', 'Kenan Pars', 'actor', 'Niko', 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'publisher-goksenin-ucarer', 'Göksenin Uçarer', 'actor', NULL, 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'publisher-can-basak', 'Can Başak', 'actor', NULL, 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'tvmaze-133859', 'Mustafa Avkıran', 'actor', NULL, 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'publisher-sehnaz-bolen', 'Şehnaz Bölen', 'actor', NULL, 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'tvmaze-98605', 'Yılmaz Meydaneri', 'actor', NULL, 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'publisher-recai-topac', 'Recai Topaç', 'actor', NULL, 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'publisher-mustafa-aslan', 'Mustafa Aslan', 'actor', NULL, 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'publisher-turgut-arseven', 'Turgut Arseven', 'actor', NULL, 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'publisher-mursit-aga-bag', 'Mürşit Ağa Bağ', 'actor', NULL, 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'publisher-okay-senol', 'Okay Şenol', 'actor', NULL, 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'publisher-iskender-bagcilar', 'İskender Bağcılar', 'actor', NULL, 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'publisher-birtanem', 'Birtanem', 'actor', NULL, 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'publisher-olcay-kavuzlu', 'Olcay Kavuzlu', 'actor', NULL, 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'tvmaze-335706', 'Berrin Arısoy', 'actor', NULL, 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'publisher-erdogan-seren', 'Erdoğan Seren', 'actor', NULL, 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'publisher-fuat-onan', 'Fuat Onan', 'actor', NULL, 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'publisher-cenap-kucuksu', 'Cenap Küçüksu', 'actor', NULL, 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'publisher-mustafa-dinc', 'Mustafa Dinç', 'actor', NULL, 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'publisher-zafer-atli', 'Zafer Atlı', 'actor', NULL, 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'publisher-erdogan-uckaya', 'Erdoğan Üçkaya', 'actor', NULL, 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'publisher-ebru-vardar', 'Ebru Vardar', 'actor', NULL, 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'publisher-pekcan-turkes', 'Pekcan Türkeş', 'actor', NULL, 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'publisher-emel-pala', 'Emel Pala', 'actor', NULL, 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'tvmaze-310366', 'Müge Ulusoy', 'actor', NULL, 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'tvmaze-152919', 'Yeşim Ceren Bozoğlu', 'actor', NULL, 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'publisher-sinan-divrik', 'Sinan Divrik', 'actor', NULL, 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'publisher-muhlis-asan', 'Muhlis Asan', 'actor', NULL, 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'publisher-akin-erozan', 'Akın Erozan', 'actor', NULL, 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'publisher-seyfettin-karadayi', 'Seyfettin Karadayı', 'actor', NULL, 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'publisher-ibrahim-kul', 'İbrahim Kul', 'actor', NULL, 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'publisher-mehmet-akdil', 'Mehmet Akdil', 'actor', NULL, 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'publisher-nihan-belgin', 'Nihan Belgin', 'actor', NULL, 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'publisher-gulsen-tuncer', 'Gülsen Tuncer', 'actor', NULL, 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'publisher-bulent-oran', 'Bülent Oran', 'actor', NULL, 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'publisher-hadi-caman', 'Hadi Çaman', 'actor', NULL, 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'tvmaze-458555', 'Ziya Kürküt', 'actor', NULL, 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'publisher-biket-ilhan', 'Biket İlhan', 'director', NULL, 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi'),
  ('kurtlar-sofrasi', 'publisher-attila-ilhan', 'Attila İlhan', 'writer', NULL, 'https://www.sinematurk.com/film/7771-kurtlar-sofrasi')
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
