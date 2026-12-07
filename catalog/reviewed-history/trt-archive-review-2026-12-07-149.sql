-- Original TRT broadcast counts for two televised stage adaptations.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('bir-adam-yaratmak', 'Bir Adam Yaratmak', 1977, 'Drama', 'drama', 'https://sineevren.com/film/7308-bir-adam-yaratmak', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1984/5/27/4', ARRAY[3], 'TRT 1'),
  ('deli-1982', 'Deli', 1982, 'Komedi', 'comedy', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1982/4/15/4', 'https://www.gastearsivi.com/gazete/tele_magazin/1982-05-10/14', ARRAY[3], 'TRT 1');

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
  ('bir-adam-yaratmak', 'publisher-ahmet-mekin', 'Ahmet Mekin', 'actor', 'Hüsrev', 'https://sineevren.com/film/7308-bir-adam-yaratmak'),
  ('bir-adam-yaratmak', 'publisher-saziye-moral', 'Şaziye Moral', 'actor', 'Ulviye', 'https://sineevren.com/film/7308-bir-adam-yaratmak'),
  ('bir-adam-yaratmak', 'publisher-turgut-borali', 'Turgut Boralı', 'actor', 'Doktor Nevzat', 'https://sineevren.com/film/7308-bir-adam-yaratmak'),
  ('bir-adam-yaratmak', 'publisher-kenan-pars', 'Kenan Pars', 'actor', 'Şeref', 'https://sineevren.com/film/7308-bir-adam-yaratmak'),
  ('bir-adam-yaratmak', 'publisher-suna-yildizoglu', 'Suna Yıldızoğlu', 'actor', NULL, 'https://sineevren.com/film/7308-bir-adam-yaratmak'),
  ('bir-adam-yaratmak', 'tvmaze-310169', 'Süleyman Turan', 'actor', 'Mansur', 'https://sineevren.com/film/7308-bir-adam-yaratmak'),
  ('bir-adam-yaratmak', 'publisher-lutfu-seyfullah', 'Lütfü Seyfullah', 'actor', 'Osman', 'https://sineevren.com/film/7308-bir-adam-yaratmak'),
  ('bir-adam-yaratmak', 'publisher-feridun-colgecen', 'Feridun Çölgeçen', 'actor', NULL, 'https://sineevren.com/film/7308-bir-adam-yaratmak'),
  ('bir-adam-yaratmak', 'publisher-sema-kocak', 'Sema Koçak', 'actor', 'Selma', 'https://sineevren.com/film/7308-bir-adam-yaratmak'),
  ('bir-adam-yaratmak', 'publisher-erkan-aktas', 'Erkan Aktaş', 'actor', NULL, 'https://sineevren.com/film/7308-bir-adam-yaratmak'),
  ('bir-adam-yaratmak', 'publisher-cevdet-arikan', 'Cevdet Arıkan', 'actor', NULL, 'https://sineevren.com/film/7308-bir-adam-yaratmak'),
  ('bir-adam-yaratmak', 'publisher-cetin-tolbas', 'Çetin Tolbas', 'actor', NULL, 'https://sineevren.com/film/7308-bir-adam-yaratmak'),
  ('bir-adam-yaratmak', 'publisher-ali-demir', 'Ali Demir', 'actor', NULL, 'https://sineevren.com/film/7308-bir-adam-yaratmak'),
  ('bir-adam-yaratmak', 'publisher-yucel-cakmakli', 'Yücel Çakmaklı', 'director', NULL, 'https://sineevren.com/film/7308-bir-adam-yaratmak'),
  ('bir-adam-yaratmak', 'publisher-yucel-cakmakli', 'Yücel Çakmaklı', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1977/10/31/10'),
  ('bir-adam-yaratmak', 'publisher-necip-fazil-kisakurek', 'Necip Fazıl Kısakürek', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1977/10/31/10'),
  ('deli-1982', 'pilot-gazanfer-ozcan', 'Gazanfer Özcan', 'actor', 'Veli', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1982/4/15/4'),
  ('deli-1982', 'pilot-gonul-ulku', 'Gönül Ülkü', 'actor', 'Samiye', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1982/4/15/4'),
  ('deli-1982', 'tvmaze-405340', 'Fulya Özcan', 'actor', 'Nermin', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1982/4/15/4'),
  ('deli-1982', 'publisher-selim-nasit-ozcan', 'Selim Naşit Özcan', 'actor', 'Hamit', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1982/4/15/4'),
  ('deli-1982', 'publisher-nasit-ozcan', 'Naşit Özcan', 'actor', 'Can', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1982/4/15/4'),
  ('deli-1982', 'publisher-aliye-tolak', 'Aliye Tolak', 'actor', 'Hayriye', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1982/4/15/4'),
  ('deli-1982', 'publisher-toygun-ates', 'Toygun Ateş', 'actor', 'Tarık', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1982/4/15/4'),
  ('deli-1982', 'publisher-atacan-arseven', 'Atacan Arseven', 'actor', 'Ömer Reis', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1982/4/15/4'),
  ('deli-1982', 'publisher-unal-gurel', 'Ünal Gürel', 'actor', 'İlyas', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1982/4/15/4'),
  ('deli-1982', 'publisher-orhan-aydinbas', 'Orhan Aydınbaş', 'actor', 'Daniş', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1982/4/15/4'),
  ('deli-1982', 'publisher-riza-pekkutsal', 'Rıza Pekkutsal', 'actor', 'Nafi', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1982/4/15/4'),
  ('deli-1982', 'publisher-atilla-yigit', 'Atilla Yiğit', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1982/4/15/4'),
  ('deli-1982', 'publisher-gul-gulgun', 'Gül Gülgün', 'actor', 'Perihan', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1982/4/15/4'),
  ('deli-1982', 'publisher-can-kurtaran', 'Can Kurtaran', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1982/4/15/4'),
  ('deli-1982', 'publisher-refik-erduran', 'Refik Erduran', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1982/4/15/4')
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
ON CONFLICT (name) DO UPDATE SET value = EXCLUDED.value || app_reference.value;

COMMIT;
