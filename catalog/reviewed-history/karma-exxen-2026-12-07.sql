-- Exxen season 1, episode 7: Noel Babba, published 26 December 2025.
-- https://www.exxen.com/tr/izle/karma-sezon-1-7-bolum-noel-babba-26-12-25/1310830
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM seasons WHERE show_slug = 'karma' AND number = 1
  ) THEN
    RAISE EXCEPTION 'Karma season 1 is required';
  END IF;
END;
$$;

INSERT INTO episodes (show_slug, season, number, title) VALUES
  ('karma', 1, 1, 'Makaron'),
  ('karma', 1, 2, 'Golf Sopasının Sapı'),
  ('karma', 1, 3, 'Yirmi Altı'),
  ('karma', 1, 4, 'EX Machine'),
  ('karma', 1, 5, 'Canım Dostum'),
  ('karma', 1, 6, 'Lan Çık Git'),
  ('karma', 1, 7, 'Noel Babba'),
  ('karma', 2, 1, 'Direkten Döndük'),
  ('karma', 2, 2, 'French Kiss'),
  ('karma', 2, 3, 'Asıl Mesele'),
  ('karma', 2, 4, 'Sen Başkasın'),
  ('karma', 2, 5, 'Dur Şimdi Berivan'),
  ('karma', 2, 6, 'Prenses Erkek'),
  ('karma', 2, 7, '51 Numara'),
  ('karma', 2, 8, 'Çoklu Evrenler')
ON CONFLICT (show_slug, season, number) DO UPDATE SET title = EXCLUDED.title
WHERE episodes.title = EXCLUDED.number || '. Bölüm';

UPDATE shows
SET metadata = metadata || jsonb_build_object(
  'episodeSourceUrl', 'https://www.exxen.com/tr/detay/Dizi/karma/1309054')
WHERE slug = 'karma'
  AND metadata->>'episodeSourceUrl' IS DISTINCT FROM 'https://www.exxen.com/tr/detay/Dizi/karma/1309054';

COMMIT;
