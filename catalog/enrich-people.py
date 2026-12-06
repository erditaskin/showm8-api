"""Compile a PostgreSQL update from reviewed profiles and cached TVmaze responses."""
import json
import re
import sys
from datetime import date
from pathlib import Path

cache = Path(sys.argv[1])
catalog = Path(__file__).parent
credits = json.loads((cache / "credits.json").read_text())
ids = {credit["id"] for rows in credits.values() for credit in rows}
portraits = dict(line.split("\t") for line in (cache / "portraits.tsv").read_text().splitlines())
medium_portraits = dict(line.split("\t") for line in (cache / "portraits.medium.tsv").read_text().splitlines())
portraits |= medium_portraits
profiles = json.loads((catalog / "turkish-pilot.person-profiles.json").read_text())

for ident in sorted(ids):
    source_id = {"pilot-gokhan-horzum": "tvmaze-310716"}.get(ident, ident)
    if not re.fullmatch(r"tvmaze-[0-9]+", source_id):
        continue
    record = cache / f"{source_id[7:]}.json"
    if not record.exists():
        continue
    person = json.loads(record.read_text())
    if person["id"] != int(source_id[7:]) or not person["url"].startswith(f"https://www.tvmaze.com/people/{source_id[7:]}/"):
        raise ValueError(f"Unexpected TVmaze identity for {ident}")
    profile = {"sourceUrl": person["url"], "sourceLabel": "TVmaze · CC BY-SA"}
    if person.get("birthday"):
        profile["birthDate"] = date.fromisoformat(person["birthday"]).isoformat()
    if source_id in portraits:
        portrait = portraits[source_id]
        if not re.fullmatch(rf"https://s8-media\.erdapi\.com/catalog/people/{source_id}/[0-9a-f]{{16}}/portrait\.webp", portrait):
            raise ValueError(f"Unexpected portrait URL for {ident}")
        profile["portrait"] = portrait
        profile["portraitSourceUrl"] = person["image"][
            "medium" if source_id in medium_portraits else "original"
        ]
    if "birthDate" in profile or "portrait" in profile:
        profiles[ident] = profile

profiles = {ident: profile for ident, profile in profiles.items() if ident in ids}
print("""BEGIN;
CREATE TEMP TABLE profiles (document jsonb NOT NULL) ON COMMIT DROP;
COPY profiles FROM STDIN;""")
print(json.dumps(profiles, ensure_ascii=False).replace("\\", "\\\\"))
print(r"\.")
print("""
UPDATE app_reference AS reference
SET value = (
    SELECT jsonb_object_agg(credits.key, (
        SELECT COALESCE(jsonb_agg(
            CASE WHEN profiles.document ? (credit.entry->>'id')
                 THEN credit.entry || jsonb_build_object('profile',
                      COALESCE(credit.entry->'profile', '{}'::jsonb) ||
                      (profiles.document -> (credit.entry->>'id')))
                 ELSE credit.entry END
            ORDER BY credit.position), '[]'::jsonb)
        FROM jsonb_array_elements(credits.value) WITH ORDINALITY AS credit(entry, position)
    ))
    FROM jsonb_each(reference.value) AS credits
)
FROM profiles
WHERE reference.name = 'credits';
COMMIT;""")
print(f"{len(ids)} people, {sum('birthDate' in p for p in profiles.values())} dates of birth, "
      f"{sum('portrait' in p for p in profiles.values())} portraits", file=sys.stderr)
