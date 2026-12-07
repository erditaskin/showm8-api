-- Confirm the published Ahmet Soner serial and the next documented Tatlı Çarşamba broadcast.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM shows WHERE title = 'Çocukların Dünyası' AND year = 1990 AND slug <> 'cocuklarin-dunyasi'
  ) OR EXISTS (
    SELECT 1 FROM shows WHERE slug = 'cocuklarin-dunyasi'
    AND (year <> 1990 OR metadata->>'sourceUrl' IS DISTINCT FROM 'https://catalogues.iksv.org/film_katalog_1996_high_res.pdf#page=70')
  ) THEN
    RAISE EXCEPTION 'Conflicting Çocukların Dünyası identity';
  END IF;
END;
$$;

INSERT INTO shows (slug, title, year, genre, rating, poster, color, featured_season, featured_episode, metadata)
VALUES ('cocuklarin-dunyasi', 'Çocukların Dünyası', 1990, '', '—',
  'https://s8-media.erdapi.com/catalog/placeholders/show.webp', '#292d3d', 1, 1,
  jsonb_build_object('country', 'tr', 'language', 'tr', 'platform', 'TRT',
    'sourceUrl', 'https://catalogues.iksv.org/film_katalog_1996_high_res.pdf#page=70',
    'episodeSourceUrl', 'https://portal.arsivakurd.org/wp-content/uploads/2021/08/Welate-me_043.pdf#page=8'))
ON CONFLICT (slug) DO NOTHING;

INSERT INTO seasons (show_slug, number) VALUES ('cocuklarin-dunyasi', 1)
ON CONFLICT DO NOTHING;

INSERT INTO episodes (show_slug, season, number, title)
SELECT 'cocuklarin-dunyasi', 1, number, number || '. Bölüm' FROM generate_series(1, 6) AS number
UNION ALL
SELECT 'tatli-carsamba', 2, 2, '2. Bölüm'
FROM seasons WHERE show_slug = 'tatli-carsamba' AND number = 2
ON CONFLICT DO NOTHING;

UPDATE shows SET metadata = metadata || '{"seasonTwoFollowupSourceUrl":"https://www.gastearsivi.com/gazete/tele_magazin/1980-10-20/16"}'::jsonb
WHERE slug = 'tatli-carsamba' AND metadata->>'seasonTwoFollowupSourceUrl' IS NULL;

INSERT INTO app_reference (name, value)
VALUES ('credits', '{"cocuklarin-dunyasi":[{"id":"publisher-ahmet-soner","name":"Ahmet Soner","kind":"writer","source":"https://www.tersninja.com/bir-senarist-ve-turk-sinemasi-2-ahmet-soner-bolum-2/"}]}'::jsonb)
ON CONFLICT (name) DO UPDATE SET value = EXCLUDED.value || app_reference.value
WHERE NOT (app_reference.value ? 'cocuklarin-dunyasi');

COMMIT;
