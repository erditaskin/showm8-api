-- All seven episodes premiered together on GAİN.
UPDATE shows
SET metadata = metadata || jsonb_build_object('status', 'ended',
  'statusSourceUrl', 'https://yapimlar.com/hamlet/')
WHERE slug = 'hamlet' AND metadata->>'providerId' = '56232'
  AND metadata->>'status' IS DISTINCT FROM 'ended';
