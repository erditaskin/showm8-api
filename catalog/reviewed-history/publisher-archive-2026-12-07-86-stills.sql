-- Episode artwork from the five individual Kanal D archive pages.
BEGIN;
SELECT pg_advisory_xact_lock(hashtext('showm8-catalog-hastayim-doktor-stills'));
CREATE TEMP TABLE reviewed_stills (episode integer PRIMARY KEY, url text NOT NULL, source_url text NOT NULL) ON COMMIT DROP;
INSERT INTO reviewed_stills VALUES
  (1, 'https://s8-media.erdapi.com/catalog/shows/hastayim-doktor/episodes/1/1/4dcc1f369613419d29e7ff5b.webp', 'https://image.kanald.com.tr/i/kanald/100/1200x630/67f7c3357c2f3b2e95cfda68.jpg'),
  (2, 'https://s8-media.erdapi.com/catalog/shows/hastayim-doktor/episodes/1/2/82ffeb0352d0f26090974380.webp', 'https://image.kanald.com.tr/i/kanald/100/1200x630/67f7c38d7c2f3b2e95cfda6f.jpg'),
  (3, 'https://s8-media.erdapi.com/catalog/shows/hastayim-doktor/episodes/1/3/eec5b558f13395a6fab4ad69.webp', 'https://image.kanald.com.tr/i/kanald/100/1200x630/67f7c3de7c2f3b2e95cfda76.jpg'),
  (4, 'https://s8-media.erdapi.com/catalog/shows/hastayim-doktor/episodes/1/4/c90f174136ea4398d9c7af49.webp', 'https://image.kanald.com.tr/i/kanald/100/1200x630/67f7c4507c2f3b2e95cfda7d.jpg'),
  (5, 'https://s8-media.erdapi.com/catalog/shows/hastayim-doktor/episodes/1/5/b3df3f8c224c8dd774dcd8c1.webp', 'https://image.kanald.com.tr/i/kanald/100/1200x630/67f7c4aa7c2f3b2e95cfda84.jpg');
DO $$
BEGIN
  IF (SELECT count(*) FROM episodes WHERE show_slug = 'hastayim-doktor' AND season = 1 AND number IN (SELECT episode FROM reviewed_stills)) <> 5 THEN
    RAISE EXCEPTION 'Expected five previously imported Hastayım Doktor episodes';
  END IF;
END
$$;
INSERT INTO app_reference (name, value)
SELECT 'stills', jsonb_build_object('hastayim-doktor', jsonb_object_agg('1:' || episode, url)) FROM reviewed_stills
ON CONFLICT (name) DO UPDATE SET value = app_reference.value || jsonb_build_object(
  'hastayim-doktor', EXCLUDED.value->'hastayim-doktor' || COALESCE(app_reference.value->'hastayim-doktor', '{}'::jsonb))
WHERE NOT (COALESCE(app_reference.value->'hastayim-doktor', '{}'::jsonb) ?& ARRAY(SELECT '1:' || episode FROM reviewed_stills));
INSERT INTO app_reference (name, value)
SELECT 'stillSources', jsonb_object_agg('hastayim-doktor:1:' || episode, jsonb_build_object('sourceUrl', source_url)) FROM reviewed_stills
ON CONFLICT (name) DO UPDATE SET value = EXCLUDED.value || app_reference.value
WHERE NOT (app_reference.value ?& ARRAY(SELECT 'hastayim-doktor:1:' || episode FROM reviewed_stills));
COMMIT;
