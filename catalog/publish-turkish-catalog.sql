CREATE TEMP VIEW incoming_shows AS
SELECT row.*
FROM catalog_input, jsonb_to_recordset(document->'shows') AS row(
  slug text, title text, year integer, genre text, rating text, poster text, color text,
  featured_season integer, featured_episode integer, metadata jsonb, seasons jsonb, episodes jsonb
);

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM incoming_shows GROUP BY slug HAVING count(*) <> 1)
     OR EXISTS (SELECT 1 FROM incoming_shows GROUP BY metadata->>'providerId' HAVING count(*) <> 1)
     OR EXISTS (
       SELECT 1 FROM shows s JOIN incoming_shows p USING (slug)
       WHERE substring(s.metadata->>'sourceUrl' FROM '/shows/([0-9]+)') IS DISTINCT FROM p.metadata->>'providerId'
     )
     OR EXISTS (
       SELECT 1 FROM shows s JOIN incoming_shows p ON s.slug <> p.slug
         AND substring(s.metadata->>'sourceUrl' FROM '/shows/([0-9]+)') = p.metadata->>'providerId'
     ) THEN
    RAISE EXCEPTION 'Conflicting source identity or show slug';
  END IF;
END
$$;

INSERT INTO shows (slug, title, year, genre, rating, poster, color, featured_season, featured_episode, metadata)
SELECT slug, title, year, genre, rating, poster, color, featured_season, featured_episode, metadata FROM incoming_shows
ON CONFLICT (slug) DO UPDATE SET
  poster = CASE WHEN shows.poster = 'https://s8-media.erdapi.com/catalog/placeholders/show.webp' THEN EXCLUDED.poster ELSE shows.poster END,
  metadata = CASE WHEN shows.poster = 'https://s8-media.erdapi.com/catalog/placeholders/show.webp'
                  THEN (shows.metadata || jsonb_build_object('posterSmall', EXCLUDED.metadata->>'posterSmall'))
                       || coalesce(jsonb_strip_nulls(jsonb_build_object('posterSourceUrl', EXCLUDED.metadata->>'posterSourceUrl')), '{}'::jsonb)
                  ELSE EXCLUDED.metadata || shows.metadata END;

INSERT INTO seasons (show_slug, number)
SELECT slug, entry::integer FROM incoming_shows, jsonb_array_elements_text(seasons) AS entry
ON CONFLICT DO NOTHING;

INSERT INTO episodes (show_slug, season, number, title)
SELECT slug, episode.season, episode.number, episode.title
FROM incoming_shows, jsonb_to_recordset(episodes) AS episode(season integer, number integer, title text)
ON CONFLICT DO NOTHING;

INSERT INTO app_reference (name, value)
SELECT 'credits', document->'credits' FROM catalog_input
ON CONFLICT (name) DO UPDATE SET value = app_reference.value || (
  SELECT coalesce(jsonb_object_agg(incoming.key, (
    SELECT coalesce(jsonb_agg(entry ORDER BY source, position), '[]'::jsonb)
    FROM (
      SELECT CASE WHEN saved.entry ? 'profile' OR fresh.entry ? 'profile'
                  THEN jsonb_set(saved.entry, '{profile}',
                    coalesce(fresh.entry->'profile', '{}'::jsonb) || coalesce(saved.entry->'profile', '{}'::jsonb))
                  ELSE saved.entry END AS entry, 0 AS source, saved.position
      FROM jsonb_array_elements(coalesce(app_reference.value->incoming.key, '[]'::jsonb))
           WITH ORDINALITY AS saved(entry, position)
      LEFT JOIN LATERAL (
        SELECT added.entry FROM jsonb_array_elements(incoming.value) AS added(entry)
        WHERE added.entry->>'id' = saved.entry->>'id' AND added.entry->>'kind' = saved.entry->>'kind'
          AND coalesce(added.entry->>'character','') = coalesce(saved.entry->>'character','') LIMIT 1
      ) AS fresh ON true
      UNION ALL
      SELECT added.entry, 1, added.position
      FROM jsonb_array_elements(incoming.value) WITH ORDINALITY AS added(entry, position)
      WHERE NOT EXISTS (
        SELECT 1 FROM jsonb_array_elements(coalesce(app_reference.value->incoming.key, '[]'::jsonb)) AS saved(entry)
        WHERE added.entry->>'id' = saved.entry->>'id' AND added.entry->>'kind' = saved.entry->>'kind'
          AND coalesce(added.entry->>'character','') = coalesce(saved.entry->>'character','')
      )
    ) AS merged
  )), '{}'::jsonb) FROM jsonb_each(EXCLUDED.value) AS incoming
);

INSERT INTO app_reference (name, value)
SELECT 'stills', document->'stills' FROM catalog_input
ON CONFLICT (name) DO UPDATE SET value = app_reference.value || (
  SELECT coalesce(jsonb_object_agg(incoming.key, incoming.value || coalesce(app_reference.value->incoming.key, '{}'::jsonb)), '{}'::jsonb)
  FROM jsonb_each(EXCLUDED.value) AS incoming
);

INSERT INTO app_reference (name, value)
SELECT 'stillSources', document->'stillSources' FROM catalog_input
ON CONFLICT (name) DO UPDATE SET value = EXCLUDED.value || app_reference.value;

SELECT count(*) AS shows, sum(jsonb_array_length(seasons)) AS seasons,
       sum(jsonb_array_length(episodes)) AS episodes FROM incoming_shows;
COMMIT;
