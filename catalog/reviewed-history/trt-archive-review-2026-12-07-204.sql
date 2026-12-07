-- The official TRT Nostalji broadcast archive confirms the six-episode run.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM shows
    WHERE slug = 'sekiz-sutuna-manset' AND year = 1982
      AND metadata->>'sourceUrl' = 'https://ibrahimbasar.wordpress.com/sekiz-sutuna-manset/'
  ) OR (
    SELECT array_agg(number ORDER BY number)
    FROM episodes WHERE show_slug = 'sekiz-sutuna-manset' AND season = 1
  ) IS DISTINCT FROM ARRAY[1, 2, 3, 4, 5, 6] THEN
    RAISE EXCEPTION 'Unexpected Sekiz Sütuna Manşet identity or episode lineup';
  END IF;
END;
$$;

UPDATE shows
SET metadata = metadata || jsonb_build_object(
  'episodeSourceUrl', 'https://www.youtube.com/watch?v=GH2_MA_aTwQ',
  'premiereSourceUrl', 'https://www.youtube.com/watch?v=X867wz5gaSE'
)
WHERE slug = 'sekiz-sutuna-manset'
  AND (
    metadata->>'episodeSourceUrl' IS DISTINCT FROM 'https://www.youtube.com/watch?v=GH2_MA_aTwQ'
    OR metadata->>'premiereSourceUrl' IS DISTINCT FROM 'https://www.youtube.com/watch?v=X867wz5gaSE'
  );

COMMIT;
