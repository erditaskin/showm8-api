-- TRT archive series verified against period broadcasts and production records.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('caylar-sirketten', 'Çaylar Şirketten', 1989, 'Drama', 'drama', 'https://sineevren.com/film/8155-caylar-sirketten', 'https://www.afyon.bel.tr/upload/tr/dosya/icerikyonetimi/480/19032016171605-2.pdf#page=9', ARRAY[2], 'TRT 1'),
  ('eski-toprak', 'Eski Toprak', 1987, 'Drama', 'drama', 'https://egazetetest.cumhuriyet.com.tr/en/catalog/192/1989/8/4/4', 'https://www.gastearsivi.com/gazete/tvde7gun/1989-07-30/37', ARRAY[2], 'TRT 2'),
  ('el-kizi-1989', 'El Kızı', 1989, 'Drama', 'drama', 'https://www.sinematurk.com/film/7807-el-kizi', 'https://egazetetest.cumhuriyet.com.tr/en/catalog/192/1989/5/14/4', ARRAY[6], 'TRT 1');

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
  ('caylar-sirketten', 'publisher-nilgun-akcaoglu', 'Nilgün Akçaoğlu', 'actor', NULL, 'https://sineevren.com/film/8155-caylar-sirketten'),
  ('caylar-sirketten', 'tvmaze-433618', 'Halil Ergün', 'actor', NULL, 'https://sineevren.com/film/8155-caylar-sirketten'),
  ('caylar-sirketten', 'publisher-yalcin-gulhan', 'Yalçın Gülhan', 'actor', NULL, 'https://sineevren.com/film/8155-caylar-sirketten'),
  ('caylar-sirketten', 'publisher-meral-oguz', 'Meral Oğuz', 'actor', NULL, 'https://sineevren.com/film/8155-caylar-sirketten'),
  ('caylar-sirketten', 'publisher-aydemir-akbas', 'Aydemir Akbaş', 'actor', NULL, 'https://sineevren.com/film/8155-caylar-sirketten'),
  ('caylar-sirketten', 'publisher-nurhan-nur', 'Nurhan Nur', 'actor', NULL, 'https://sineevren.com/film/8155-caylar-sirketten'),
  ('caylar-sirketten', 'publisher-zuhal-ustuntas', 'Zuhal Üstüntaş', 'actor', NULL, 'https://sineevren.com/film/8155-caylar-sirketten'),
  ('caylar-sirketten', 'publisher-selahattin-firat', 'Selahattin Fırat', 'actor', NULL, 'https://sineevren.com/film/8155-caylar-sirketten'),
  ('caylar-sirketten', 'publisher-hulya-karakas', 'Hülya Karakaş', 'actor', NULL, 'https://sineevren.com/film/8155-caylar-sirketten'),
  ('caylar-sirketten', 'publisher-erol-ozkok', 'Erol Özkök', 'actor', NULL, 'https://sineevren.com/film/8155-caylar-sirketten'),
  ('caylar-sirketten', 'publisher-kemal-inci', 'Kemal İnci', 'actor', NULL, 'https://sineevren.com/film/8155-caylar-sirketten'),
  ('caylar-sirketten', 'publisher-nevin-buket', 'Nevin Buket', 'actor', NULL, 'https://sineevren.com/film/8155-caylar-sirketten'),
  ('caylar-sirketten', 'publisher-mehmet-beyazit', 'Mehmet Beyazıt', 'actor', NULL, 'https://sineevren.com/film/8155-caylar-sirketten'),
  ('caylar-sirketten', 'publisher-erdogan-tokatli', 'Erdoğan Tokatlı', 'director', NULL, 'https://sineevren.com/film/8155-caylar-sirketten'),
  ('caylar-sirketten', 'publisher-erdogan-tokatli', 'Erdoğan Tokatlı', 'writer', NULL, 'https://sineevren.com/film/8155-caylar-sirketten'),
  ('caylar-sirketten', 'tvmaze-329381', 'Yasemin Yazıcı', 'writer', NULL, 'https://sineevren.com/film/8155-caylar-sirketten'),
  ('eski-toprak', 'publisher-resit-gurzap', 'Reşit Gürzap', 'actor', NULL, 'https://egazetetest.cumhuriyet.com.tr/en/catalog/192/1989/8/4/4'),
  ('eski-toprak', 'publisher-nuvit-ozdogru', 'Nüvit Özdoğru', 'actor', NULL, 'https://egazetetest.cumhuriyet.com.tr/en/catalog/192/1989/8/4/4'),
  ('eski-toprak', 'publisher-mediha-gokcer', 'Mediha Gökçer', 'actor', NULL, 'https://egazetetest.cumhuriyet.com.tr/en/catalog/192/1989/8/4/4'),
  ('eski-toprak', 'publisher-mehmet-birkiye', 'Mehmet Birkiye', 'actor', NULL, 'https://egazetetest.cumhuriyet.com.tr/en/catalog/192/1989/8/4/4'),
  ('eski-toprak', 'publisher-bulent-ozdural', 'Bülent Özdural', 'director', NULL, 'https://egazetetest.cumhuriyet.com.tr/en/catalog/192/1989/8/4/4'),
  ('eski-toprak', 'tvmaze-137501', 'Can Gürzap', 'writer', NULL, 'https://egazetetest.cumhuriyet.com.tr/en/catalog/192/1989/8/4/4'),
  ('el-kizi-1989', 'tvmaze-190714', 'Perihan Savaş', 'actor', 'Nazan', 'https://www.sinematurk.com/film/7807-el-kizi'),
  ('el-kizi-1989', 'publisher-engin-caglar', 'Engin Çağlar', 'actor', 'Mazhar', 'https://www.sinematurk.com/film/7807-el-kizi'),
  ('el-kizi-1989', 'publisher-sibel-tan', 'Sibel Tan', 'actor', 'Neriman', 'https://www.sinematurk.com/film/7807-el-kizi'),
  ('el-kizi-1989', 'publisher-erdinc-akbas', 'Erdinç Akbaş', 'actor', 'Rıza', 'https://www.sinematurk.com/film/7807-el-kizi'),
  ('el-kizi-1989', 'publisher-saime-bekbay', 'Saime Bekbay', 'actor', 'Hacer', 'https://www.sinematurk.com/film/7807-el-kizi'),
  ('el-kizi-1989', 'publisher-tulay-arda', 'Tülay Arda', 'actor', 'Naciye', 'https://www.sinematurk.com/film/7807-el-kizi'),
  ('el-kizi-1989', 'publisher-zeynel-karaca', 'Zeynel Karaca', 'actor', 'Sami', 'https://www.sinematurk.com/film/7807-el-kizi'),
  ('el-kizi-1989', 'publisher-yusuf-sezgin', 'Yusuf Sezgin', 'actor', 'Nihat', 'https://www.sinematurk.com/film/7807-el-kizi'),
  ('el-kizi-1989', 'publisher-unal-kupeli', 'Ünal Küpeli', 'director', NULL, 'https://www.sinematurk.com/film/7807-el-kizi'),
  ('el-kizi-1989', 'publisher-unal-kupeli', 'Ünal Küpeli', 'writer', NULL, 'https://www.sinematurk.com/film/7807-el-kizi')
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
