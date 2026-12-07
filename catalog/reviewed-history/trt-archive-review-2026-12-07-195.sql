-- tabii's release confirms four episodes and supplies the official series page.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM shows
    WHERE slug = 'sipsevdi' AND year = 1977
      AND metadata->>'sourceUrl' = 'https://www.youtube.com/watch?v=fpNiCG6wATA'
  ) OR (
    SELECT array_agg(number ORDER BY number)
    FROM episodes WHERE show_slug = 'sipsevdi' AND season = 1
  ) IS DISTINCT FROM ARRAY[1, 2, 3, 4] THEN
    RAISE EXCEPTION 'Unexpected Şıpsevdi series identity or episode lineup';
  END IF;
END;
$$;

UPDATE shows
SET metadata = metadata || jsonb_build_object(
  'episodeSourceUrl', 'https://www.tabii.com/tr/detail/115763/sipsevdi',
  'broadcastArchiveUrl', 'https://www.gastearsivi.com/gazete/tvde7gun/1977-05-30/4'
)
WHERE slug = 'sipsevdi'
  AND metadata->>'episodeSourceUrl' IS DISTINCT FROM 'https://www.tabii.com/tr/detail/115763/sipsevdi';

COMMIT;
