-- Consecutive Thursday broadcast listings establish the third and fourth installments.
-- https://www.gastearsivi.com/gazete/milliyet2/1981-02-05/8
-- https://www.gastearsivi.com/gazete/milliyet2/1981-02-12/8
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

UPDATE episodes
SET title = verified.title
FROM (VALUES (3, 'İki Kadın'), (4, 'Kuş Yemi')) AS verified(number, title)
WHERE show_slug = 'hikayelerden-biri' AND season = 1
  AND episodes.number = verified.number
  AND episodes.title = episodes.number || '. Bölüm';

COMMIT;
