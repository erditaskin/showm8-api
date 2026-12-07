-- First seasons listed on the tabii title pages on 7 December 2026.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[]
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('ayse-2026', 'Ayşe', 2026, 'Drama', 'drama', 'https://www.tabii.com/tr/detail/613371', 'https://www.tabii.com/tr/detail/613371', ARRAY[10]),
  ('antrenor', 'Antrenör', 2025, 'Drama', 'drama', 'https://www.tabii.com/tr/detail/527983', 'https://www.tabii.com/tr/detail/527983', ARRAY[10]),
  ('cihangir-cumhuriyeti', 'Cihangir Cumhuriyeti', 2025, 'Drama', 'drama', 'https://www.tabii.com/tr/detail/490953', 'https://www.tabii.com/tr/detail/490953', ARRAY[10]),
  ('seytan-adasinda-esir-turk-polis-cemil', 'Şeytan Adası’nda Esir Türk: Polis Cemil', 2025, 'Drama', 'drama', 'https://www.tabii.com/tr/detail/513194', 'https://www.tabii.com/tr/detail/513194', ARRAY[4]);

DO $$
BEGIN
  IF EXISTS (
    SELECT 1
    FROM reviewed_series p JOIN shows s ON s.slug = p.slug OR s.metadata->>'sourceUrl' = p.source OR (s.title = p.title AND s.year = p.year)
    WHERE s.slug <> p.slug OR s.year <> p.year OR s.metadata->>'sourceUrl' IS DISTINCT FROM p.source
  ) THEN
    RAISE EXCEPTION 'Existing series conflicts with the reviewed tabii identity';
  END IF;
END;
$$;

INSERT INTO shows (slug, title, year, genre, rating, poster, color, featured_season, featured_episode, metadata)
SELECT slug, title, year, genre, '—', 'https://s8-media.erdapi.com/catalog/placeholders/show.webp',
       '#292d3d', 1, 1, jsonb_build_object('country', 'tr', 'language', 'tr', 'platform', 'tabii',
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
  ('ayse-2026', 'tvmaze-138428', 'Deniz Baysal', 'actor', 'Ayşe Şasa', 'https://www.tabii.com/tr/detail/613371'),
  ('ayse-2026', 'publisher-saadet-isil-aksoy', 'Saadet Işıl Aksoy', 'actor', NULL, 'https://www.tabii.com/tr/detail/613371'),
  ('ayse-2026', 'tvmaze-126320', 'Alper Saldıran', 'actor', NULL, 'https://www.tabii.com/tr/detail/613371'),
  ('ayse-2026', 'tvmaze-134657', 'Osman Sonant', 'actor', NULL, 'https://www.tabii.com/tr/detail/613371'),
  ('ayse-2026', 'tvmaze-408603', 'Meriç Rakalar', 'actor', NULL, 'https://www.tabii.com/tr/detail/613371'),
  ('ayse-2026', 'publisher-osman-nail-dogan', 'Osman Nail Doğan', 'director', NULL, 'https://www.tabii.com/tr/detail/613371'),
  ('ayse-2026', 'publisher-idris-meydi', 'İdris Meydi', 'writer', NULL, 'https://www.trt.net.tr/tabii/ayse-dizisinin-tum-bolumleri-tabiide-29859595'),
  ('ayse-2026', 'publisher-furkan-caliskan', 'Furkan Çalışkan', 'writer', NULL, 'https://www.trt.net.tr/tabii/ayse-dizisinin-tum-bolumleri-tabiide-29859595'),
  ('ayse-2026', 'publisher-osman-nail-dogan', 'Osman Nail Doğan', 'writer', NULL, 'https://www.trt.net.tr/tabii/ayse-dizisinin-tum-bolumleri-tabiide-29859595'),
  ('antrenor', 'tvmaze-154444', 'Öznur Serçeler', 'actor', NULL, 'https://www.tabii.com/tr/detail/527983'),
  ('antrenor', 'tvmaze-137736', 'Güven Murat Akpınar', 'actor', NULL, 'https://www.tabii.com/tr/detail/527983'),
  ('antrenor', 'tvmaze-191084', 'Ferit Aktuğ', 'actor', NULL, 'https://www.tabii.com/tr/detail/527983'),
  ('antrenor', 'publisher-selda-ozbek', 'Selda Özbek', 'actor', NULL, 'https://www.tabii.com/tr/detail/527983'),
  ('antrenor', 'tvmaze-382435', 'Bedir Bedir', 'actor', NULL, 'https://www.tabii.com/tr/detail/527983'),
  ('antrenor', 'publisher-gulhan-tekin', 'Gülhan Tekin', 'actor', NULL, 'https://www.tabii.com/tr/detail/527983'),
  ('antrenor', 'publisher-ozan-yigit', 'Ozan Yiğit', 'actor', NULL, 'https://www.tabii.com/tr/detail/527983'),
  ('antrenor', 'publisher-hakan-inan', 'Hakan İnan', 'director', NULL, 'https://www.tabii.com/tr/detail/527983'),
  ('antrenor', 'publisher-haluk-ozenc', 'Haluk Özenç', 'writer', NULL, 'https://www.tabii.com/tr/detail/527983'),
  ('antrenor', 'publisher-betul-ozenc', 'Betül Özenç', 'writer', NULL, 'https://www.tabii.com/tr/detail/527983'),
  ('cihangir-cumhuriyeti', 'tvmaze-129267', 'Kaan Taşaner', 'actor', NULL, 'https://www.tabii.com/tr/detail/490953'),
  ('cihangir-cumhuriyeti', 'tvmaze-136514', 'Ali İpin', 'actor', NULL, 'https://www.tabii.com/tr/detail/490953'),
  ('cihangir-cumhuriyeti', 'tvmaze-164564', 'Tuba Ünsal', 'actor', NULL, 'https://www.tabii.com/tr/detail/490953'),
  ('cihangir-cumhuriyeti', 'tvmaze-137009', 'Seda Akman', 'actor', NULL, 'https://www.tabii.com/tr/detail/490953'),
  ('cihangir-cumhuriyeti', 'publisher-mustafa-kara', 'Mustafa Kara', 'director', NULL, 'https://www.tabii.com/tr/detail/490953'),
  ('cihangir-cumhuriyeti', 'publisher-akin-aksu', 'Akın Aksu', 'writer', NULL, 'https://www.tabii.com/tr/detail/490953'),
  ('seytan-adasinda-esir-turk-polis-cemil', 'publisher-hanifi-koc', 'Hanifi Koç', 'actor', NULL, 'https://www.tabii.com/tr/detail/513194'),
  ('seytan-adasinda-esir-turk-polis-cemil', 'tvmaze-411190', 'Betigül Ceylan', 'actor', NULL, 'https://www.tabii.com/tr/detail/513194'),
  ('seytan-adasinda-esir-turk-polis-cemil', 'tvmaze-205652', 'Levent Sülün', 'actor', NULL, 'https://www.tabii.com/tr/detail/513194'),
  ('seytan-adasinda-esir-turk-polis-cemil', 'tvmaze-319635', 'Melisa Berberoğlu', 'actor', NULL, 'https://www.tabii.com/tr/detail/513194'),
  ('seytan-adasinda-esir-turk-polis-cemil', 'tvmaze-136957', 'Gürbey İleri', 'actor', NULL, 'https://www.tabii.com/tr/detail/513194'),
  ('seytan-adasinda-esir-turk-polis-cemil', 'publisher-nihal-agirbas-sarikaya', 'Nihal Ağırbaş Sarıkaya', 'director', NULL, 'https://www.tabii.com/tr/detail/513194'),
  ('seytan-adasinda-esir-turk-polis-cemil', 'publisher-omer-erbil', 'Ömer Erbil', 'writer', NULL, 'https://www.tabii.com/tr/detail/513194')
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
