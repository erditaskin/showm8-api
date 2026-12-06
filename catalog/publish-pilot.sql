CREATE TEMP VIEW pilot_shows AS
SELECT row.*
FROM pilot_input, jsonb_to_recordset(document->'shows') AS row(
  slug text, title text, year integer, genre text, rating text, poster text, color text,
  featured_season integer, featured_episode integer, metadata jsonb, seasons jsonb, episodes jsonb
);

DO $$
BEGIN
  IF (SELECT count(*) FROM pilot_shows) <> 16 THEN
    RAISE EXCEPTION 'Expected exactly 16 pilot shows';
  END IF;
  IF EXISTS (
    SELECT 1 FROM shows s JOIN pilot_shows p USING (slug)
    WHERE s.metadata->>'sourceUrl' IS DISTINCT FROM p.metadata->>'sourceUrl'
  ) THEN
    RAISE EXCEPTION 'Existing catalog record has a different source identity';
  END IF;
END
$$;

INSERT INTO shows (slug, title, year, genre, rating, poster, color, featured_season, featured_episode, metadata)
SELECT slug, title, year, genre, rating, poster, color, featured_season, featured_episode, metadata FROM pilot_shows
ON CONFLICT (slug) DO UPDATE SET poster = EXCLUDED.poster, metadata = shows.metadata || EXCLUDED.metadata;

INSERT INTO seasons (show_slug, number)
SELECT slug, value::integer FROM pilot_shows, jsonb_array_elements_text(seasons)
ON CONFLICT DO NOTHING;

INSERT INTO episodes (show_slug, season, number, title)
SELECT slug, episode.season, episode.number, episode.title
FROM pilot_shows, jsonb_to_recordset(episodes) AS episode(season integer, number integer, title text)
ON CONFLICT DO NOTHING;

INSERT INTO app_reference (name, value)
SELECT 'credits', document->'credits' FROM pilot_input
ON CONFLICT (name) DO UPDATE SET value = app_reference.value || (
    WITH existing_profiles AS (
        SELECT DISTINCT ON (entry->>'id') entry->>'id' AS id, entry->'profile' AS profile
        FROM jsonb_each(app_reference.value) AS credit_group,
             jsonb_array_elements(credit_group.value) AS entry
        WHERE entry ? 'profile'
        ORDER BY entry->>'id', credit_group.key
    )
    SELECT jsonb_object_agg(incoming.key, (
        SELECT jsonb_agg(
            CASE WHEN saved.profile IS NULL THEN current.entry
                 ELSE current.entry || jsonb_build_object('profile', saved.profile) END
            ORDER BY current.position
        )
        FROM jsonb_array_elements(incoming.value) WITH ORDINALITY AS current(entry, position)
        LEFT JOIN existing_profiles AS saved ON saved.id = current.entry->>'id'
    ))
    FROM jsonb_each(EXCLUDED.value) AS incoming
);

SELECT count(*) AS shows,
       (SELECT count(*) FROM seasons s JOIN pilot_shows p ON s.show_slug = p.slug) AS seasons,
       (SELECT count(*) FROM episodes e JOIN pilot_shows p ON e.show_slug = p.slug) AS episodes
FROM pilot_shows;
COMMIT;
