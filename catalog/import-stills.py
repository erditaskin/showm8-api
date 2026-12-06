"""Compile an atomic episode still update from verified R2 uploads."""
import csv
import json
import re
import sys
from pathlib import Path

draft = json.loads(Path(__file__).with_name("turkish-pilot.review.json").read_text())
episodes = {
    (str(show["id"]), str(episode["id"])): (show["source"], episode["season"], episode["number"])
    for show in draft["shows"]
    for episode in show["episodes"]
}
rows = {}
with Path(sys.argv[1]).open() as uploads:
    for show_id, episode_id, url, source_url in csv.reader(uploads, delimiter="\t"):
        key = (show_id, episode_id)
        source, season, number = episodes[key]
        if key in rows:
            raise ValueError(f"Duplicate still for {key}")
        if not re.fullmatch(
            rf"https://s8-media\.erdapi\.com/catalog/shows/{show_id}/episodes/{episode_id}/[0-9a-f]{{16}}/still\.webp",
            url,
        ):
            raise ValueError(f"Unexpected uploaded URL for {key}")
        if not re.fullmatch(
            r"https://static\.tvmaze\.com/uploads/images/(original_untouched|medium_landscape)/[0-9]+/[0-9]+\.(jpg|jpeg|png)",
            source_url,
        ):
            raise ValueError(f"Unexpected source URL for {key}")
        rows[key] = {
            "show_source": source, "season": season, "number": number,
            "tvmaze_episode_id": int(episode_id), "url": url, "source_url": source_url,
        }

if not rows:
    raise ValueError("No verified uploads to publish")

print("""BEGIN;
CREATE TEMP TABLE still_input (document jsonb NOT NULL) ON COMMIT DROP;
COPY still_input FROM STDIN;""")
print(json.dumps(list(rows.values())).replace("\\", "\\\\"))
print(r"\.")
print("""
CREATE TEMP VIEW matched_stills AS
SELECT show.slug, source.*
FROM still_input,
     jsonb_to_recordset(document) AS source(show_source text, season integer, number integer,
                                            tvmaze_episode_id integer, url text, source_url text)
JOIN shows AS show ON show.metadata->>'sourceUrl' = source.show_source
JOIN episodes AS episode ON episode.show_slug = show.slug
                        AND episode.season = source.season AND episode.number = source.number;

DO $$
BEGIN
    IF (SELECT count(*) FROM matched_stills) <> (SELECT jsonb_array_length(document) FROM still_input)
       OR EXISTS (
           SELECT 1 FROM matched_stills GROUP BY slug, season, number HAVING count(*) <> 1
       ) THEN
        RAISE EXCEPTION 'Episode stills do not match unique live catalog episodes';
    END IF;
END
$$;

WITH per_show AS (
    SELECT slug, jsonb_object_agg(season || ':' || number, url) AS mapping
    FROM matched_stills GROUP BY slug
)
INSERT INTO app_reference (name, value)
SELECT 'stills', jsonb_object_agg(slug, mapping) FROM per_show
ON CONFLICT (name) DO UPDATE SET value = (
    SELECT jsonb_object_agg(show_slug,
                           COALESCE(app_reference.value->show_slug, '{}'::jsonb) ||
                           COALESCE(EXCLUDED.value->show_slug, '{}'::jsonb))
    FROM jsonb_object_keys(app_reference.value || EXCLUDED.value) AS keys(show_slug)
);

INSERT INTO app_reference (name, value)
SELECT 'stillSources', jsonb_object_agg(slug || ':' || season || ':' || number, jsonb_build_object(
    'episodeId', tvmaze_episode_id, 'sourceUrl', source_url
))
FROM matched_stills
ON CONFLICT (name) DO UPDATE SET value = app_reference.value || EXCLUDED.value;

SELECT slug, count(*) AS stills FROM matched_stills GROUP BY slug ORDER BY slug;
COMMIT;""")
