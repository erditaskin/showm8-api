-- TRT daily drama. The tabii episode archive and TRT Nostalji finale confirm 193 episodes.
-- https://www.youtube.com/watch?v=BgpJjt5dz3k
-- https://f.aa.com.tr/tr/kultur-sanat/turkan-hanimin-konagi-14-eylulde-ilk-bolumuyle-ekrana-geliyor/1970198
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('turkan-hanimin-konagi', 'Türkan Hanım''ın Konağı', 2020, 'Drama', 'drama', 'https://www.trt1.com.tr/diziler/turkan-hanimin-konagi', 'https://www.tabii.com/tr/detail/189085/turkan-hanimin-konagi', ARRAY[193], 'TRT 1');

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
  ('turkan-hanimin-konagi', 'publisher-almira-tuggul-kucukoglu', 'Almira Tuğgül Küçükoğlu', 'actor', 'Zehra', 'https://www.trt1.com.tr/diziler/turkan-hanimin-konagi'),
  ('turkan-hanimin-konagi', 'publisher-sevgi-temel', 'Sevgi Temel', 'actor', 'Berna', 'https://www.trt1.com.tr/diziler/turkan-hanimin-konagi'),
  ('turkan-hanimin-konagi', 'tvmaze-218143', 'Günce Mutlu', 'actor', 'Gökçe', 'https://www.trt1.com.tr/diziler/turkan-hanimin-konagi'),
  ('turkan-hanimin-konagi', 'publisher-egemen-duman', 'Egemen Duman', 'actor', 'Batuhan', 'https://www.trt1.com.tr/diziler/turkan-hanimin-konagi'),
  ('turkan-hanimin-konagi', 'publisher-munibe-millet', 'Münibe Millet', 'actor', 'Nurhayat', 'https://www.trt1.com.tr/diziler/turkan-hanimin-konagi'),
  ('turkan-hanimin-konagi', 'publisher-kenan-ciniviz', 'Kenan Ciniviz', 'actor', 'Orhan', 'https://www.trt1.com.tr/diziler/turkan-hanimin-konagi'),
  ('turkan-hanimin-konagi', 'publisher-okan-yigit', 'Okan Yiğit', 'actor', 'Metehan', 'https://www.trt1.com.tr/diziler/turkan-hanimin-konagi'),
  ('turkan-hanimin-konagi', 'publisher-hasan-demirtas', 'Hasan Demirtaş', 'actor', 'Cem', 'https://www.trt1.com.tr/diziler/turkan-hanimin-konagi'),
  ('turkan-hanimin-konagi', 'tvmaze-464896', 'Buket Dereoğlu', 'actor', 'İdil', 'https://www.trt1.com.tr/diziler/turkan-hanimin-konagi'),
  ('turkan-hanimin-konagi', 'publisher-arzu-yanardag', 'Arzu Yanardağ', 'actor', 'Rabia', 'https://www.trt1.com.tr/diziler/turkan-hanimin-konagi'),
  ('turkan-hanimin-konagi', 'publisher-mursit-aga-bag', 'Mürşit Ağa Bağ', 'actor', 'Ömer', 'https://www.trt1.com.tr/diziler/turkan-hanimin-konagi'),
  ('turkan-hanimin-konagi', 'tvmaze-300184', 'Ayşen İnci', 'actor', 'Türkan', 'https://www.trt1.com.tr/diziler/turkan-hanimin-konagi'),
  ('turkan-hanimin-konagi', 'publisher-mehmet-atan', 'Mehmet Atan', 'director', NULL, 'https://www.trt1.com.tr/diziler/turkan-hanimin-konagi'),
  ('turkan-hanimin-konagi', 'publisher-necip-gulecer', 'Necip Güleçer', 'writer', NULL, 'https://www.trt1.com.tr/diziler/turkan-hanimin-konagi'),
  ('turkan-hanimin-konagi', 'publisher-selim-piraye-hasbal', 'Selim Piraye Hasbal', 'writer', NULL, 'https://www.trt1.com.tr/diziler/turkan-hanimin-konagi')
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
