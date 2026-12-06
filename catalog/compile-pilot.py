"""Build the reviewed pilot SQL stream from provider metadata and uploaded poster URLs."""
import csv
import json
from pathlib import Path
import re
import sys
import unicodedata

root = Path(__file__).resolve().parent
source_dir, poster_file = map(Path, sys.argv[1:])
draft = json.loads((root / "turkish-pilot.review.json").read_text())
official = json.loads((root / "turkish-pilot.credits.json").read_text())
people = {person["id"]: person["name"] for person in draft["people"]}
posters = {}
with poster_file.open() as rows:
    for show_id, size, url in csv.reader(rows, delimiter="\t"):
        if not re.fullmatch(rf"https://s8-media\.erdapi\.com/catalog/shows/{int(show_id)}/poster/[a-f0-9]{{16}}/[1-9][0-9]*\.webp", url):
            raise ValueError(f"Invalid uploaded URL for {show_id}")
        posters[int(show_id), int(size)] = url

def slug(text):
    ascii_text = unicodedata.normalize("NFKD", text.lower().replace("ı", "i")).encode("ascii", "ignore").decode()
    return re.sub("[^a-z0-9]+", "-", ascii_text).strip("-")

def person_key(name):
    return unicodedata.normalize("NFC", name).casefold().replace("i\u0307", "i").strip()

# Only aliases verified as the same person are normalized.
aliases = {"ketche": "Hakan Kırvavaç"}
matches = {}
for person_id, name in people.items():
    matches.setdefault(person_key(name), []).append(person_id)

def sourced_person(name):
    name = aliases.get(person_key(name), name)
    options = matches.get(person_key(name), [])
    if len(options) > 1:
        raise ValueError(f"Ambiguous person: {name}")
    return f"tvmaze-{options[0]}" if options else f"pilot-{slug(name)}", name

supplemental_cast = {
    32307: ("https://www.youtube.com/watch?v=Vi4jdj6H5y0", [
        "Haluk Bilginer", "Nur Sürer", "Ali Atay", "Okan Yalabık", "Serkan Keskin", "Tülin Özen", "Bartu Küçükçağlayan",
    ]),
    35824: ("https://www.atv.com.tr/avrupa-yakasi/hakkinda", [
        "Gazanfer Özcan", "Hümeyra", "Müşfik Kenter", "Gönül Ülkü", "Ata Demirer", "Gülse Birsel", "Engin Günaydın",
    ]),
}
genres = {"Drama": ("Drama", "drama"), "Crime": ("Suç", "crime"), "Comedy": ("Komedi", "comedy"),
          "Mystery": ("Gizem", "mystery"), "History": ("Tarih", "history"),
          "Science-Fiction": ("Bilim kurgu", "sci-fi")}
shows, credits = [], {}
for show in draft["shows"]:
    sid = show["id"]
    meta = json.loads((source_dir / f"{sid}.json").read_text())
    show_slug = slug(show["title"])
    if sid == 17856:
        show_slug = "behzat-c"
    episodes = [{k: entry[k] for k in ("season", "number", "title")} for entry in show["episodes"]]
    episode_keys = {(episode["season"], episode["number"]) for episode in episodes}
    if len(episode_keys) != len(episodes) or not episodes:
        raise ValueError(f"Duplicate or empty episode list for {sid}")
    featured = min(episode_keys)
    seasons = sorted({season["number"] for season in show["seasons"]} | {season for season, _ in episode_keys})
    genre, genre_key = next((genres[g] for g in meta["genres"] if g in genres), ("Drama", "drama"))
    source_url = show["source"]
    assert source_url.startswith("https://www.tvmaze.com/")
    shows.append({
        "slug": show_slug, "title": show["title"], "year": int(show["premiered"][:4]),
        "genre": genre, "rating": str(meta["rating"]["average"] or "—"), "color": "#292d3d",
        "poster": posters[sid, 640], "featured_season": featured[0], "featured_episode": featured[1],
        "metadata": {"language": "tr", "country": "tr", "genre": genre_key,
                     "status": "ended" if show["status"] == "Ended" else "ongoing",
                     "collection": "popular", "sourceUrl": source_url,
                     "sourceLicense": "CC BY-SA", "posterSmall": posters[sid, 320],
                     "posterSourceUrl": meta["image"]["original"]},
        "seasons": seasons, "episodes": episodes,
    })
    roles = [{"id": f'tvmaze-{entry["personId"]}', "name": people[entry["personId"]], "kind": "actor",
              "character": entry["character"], "source": source_url} for entry in show["cast"]]
    if sid in supplemental_cast:
        source, names = supplemental_cast[sid]
        roles.extend({"id": ident, "name": name, "kind": "actor", "source": source}
                     for ident, name in map(sourced_person, names))
    for credit_show, source, directors, writers in official:
        if credit_show != sid:
            continue
        for names, kind in ((directors, "director"), (writers, "writer")):
            for ident, name in map(sourced_person, names):
                if not any(role["id"] == ident and role["kind"] == kind for role in roles):
                    roles.append({"id": ident, "name": name, "kind": kind, "source": source})
    if {role["kind"] for role in roles} != {"actor", "director", "writer"}:
        raise ValueError(f"Missing actor, director or writer for {sid}")
    credits[show_slug] = roles

if len({show["slug"] for show in shows}) != 16:
    raise ValueError("Expected 16 unique pilot slugs")

print((root / "import-pilot.sql").read_text(), end="")
print(json.dumps({"shows": shows, "credits": credits}, ensure_ascii=False).replace("\\", "\\\\"))
print(r"\.")
print((root / "publish-pilot.sql").read_text(), end="")
print(f"{len(shows)} shows, {sum(len(s['seasons']) for s in shows)} seasons, "
      f"{sum(len(s['episodes']) for s in shows)} episodes, {sum(len(x) for x in credits.values())} credits",
      file=sys.stderr)
