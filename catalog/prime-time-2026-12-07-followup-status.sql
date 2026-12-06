-- ATV's final broadcast ended Mercan Köşk on 2026-10-17.
-- https://www.youtube.com/watch?v=5NQ6MYpd7i8
UPDATE shows
SET metadata = metadata || jsonb_build_object(
  'status', 'ended', 'statusSourceUrl', 'https://www.youtube.com/watch?v=5NQ6MYpd7i8'
)
WHERE slug = 'mercan-kosk'
  AND metadata->>'providerId' = '92425'
  AND metadata->>'status' IS DISTINCT FROM 'ended';
