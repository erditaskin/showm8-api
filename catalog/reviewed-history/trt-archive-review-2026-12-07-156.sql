-- https://www.gastearsivi.com/gazete/tele_magazin/1982-05-10/5
-- https://egazete.cumhuriyet.com.tr/katalog/192/1982/5/27/4
-- https://www.gastearsivi.com/gazete/milliyet2/1982-06-02/10
-- The 1982 continuation planned six episodes, but the second aired before TRT pulled the series.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

INSERT INTO seasons (show_slug, number)
SELECT slug, 2 FROM shows WHERE slug = 'senlikgiller' AND year = 1978
ON CONFLICT DO NOTHING;

INSERT INTO episodes (show_slug, season, number, title)
SELECT show_slug, season.number, episode.number, episode.number || '. Bölüm'
FROM seasons AS season
CROSS JOIN (VALUES (1), (2)) AS episode(number)
WHERE show_slug = 'senlikgiller' AND season.number = 2
ON CONFLICT DO NOTHING;

UPDATE shows SET metadata = metadata - 'continuationSourceUrls'
WHERE slug = 'senlikgiller' AND metadata ? 'continuationSourceUrls';

COMMIT;
