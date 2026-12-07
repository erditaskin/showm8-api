"""Prepare bounded image work or compile an idempotent Turkish TVmaze catalog import."""
import csv
import json
import re
import sys
import unicodedata
from collections import Counter, defaultdict
from pathlib import Path

mode, cache_dir = sys.argv[1:3]
root = Path(__file__).resolve().parent
cache = Path(cache_dir)
pilot = {show["id"] for show in json.loads((root / "turkish-pilot.review.json").read_text())["shows"]}
publisher_file = cache / "publisher-crew.tsv"
publisher_crew = {}
if publisher_file.exists():
    with publisher_file.open() as file:
        publisher_crew = {int(show_id): (source, directors.split("|"), writers.split("|"))
                          for show_id, source, directors, writers in csv.reader(file, delimiter="\t")}
snapshots = [json.loads(file.read_text()) for file in sorted(cache.glob("show-*.json"))]
snapshots = [show for show in snapshots if show["id"] in publisher_crew or show["id"] not in pilot]
snapshots = [show for show in snapshots if (not publisher_crew or show["id"] in publisher_crew)
             and (show["language"] == "Turkish" or (show["id"] in publisher_crew and show["language"] is None))
             and show["type"] in {"Scripted", "Animation"}]

def folded(text):
    return unicodedata.normalize("NFC", text).casefold().replace("i\u0307", "i").strip()

def slug(text):
    base = unicodedata.normalize("NFKD", folded(text).replace("ı", "i")).encode("ascii", "ignore").decode()
    return re.sub(r"[^a-z0-9]+", "-", base).strip("-")[:75].rstrip("-")

def get_episodes(show):
    return [item for item in show["_embedded"]["episodes"] if item["season"] and item["number"] and item.get("name")]

def credited_people(show):
    embedded = show["_embedded"]
    for credit in embedded["cast"]:
        yield (credit["person"], "actor", credit["character"]["name"])
    for credit in embedded["crew"]:
        role = credit["type"].casefold()
        if role == "director" or role.endswith("director"):
            yield (credit["person"], "director", None)
        elif role in {"writer", "screenwriter", "story"}:
            yield (credit["person"], "writer", None)

def image_work():
    images = {}
    def add(key, width, height, image):
        if image and image.get("original") and image.get("medium"):
            images[key] = (width, height, image["original"], image["medium"])
    for show in snapshots:
        sid = show["id"]
        add(f"catalog/shows/{sid}/posters/640", 640, 1600, show.get("image"))
        add(f"catalog/shows/{sid}/posters/320", 320, 800, show.get("image"))
        for person, _, _ in credited_people(show):
            add(f"catalog/people/tvmaze-{person['id']}/portrait", 256, 320, person.get("image"))
        for episode in get_episodes(show):
            add(f"catalog/shows/{sid}/episodes/{episode['id']}", 1280, 720, episode.get("image"))
    for key, values in sorted(images.items()):
        print(key, *values, sep="\t")

if mode == "media":
    image_work()
    sys.exit(0)

if mode != "sql":
    raise SystemExit("Expected media or sql")

catalog = json.loads(Path(sys.argv[3]).read_text())["items"]
current_credits = json.loads(Path(sys.argv[4]).read_text())
media = {}
with Path(sys.argv[5]).open() as file:
    for key, url, source in csv.reader(file, delimiter="\t"):
        if not re.fullmatch(r"catalog/[a-z0-9/-]+", key) or not re.fullmatch(
            rf"https://s8-media\.erdapi\.com/{re.escape(key)}/[0-9a-f]{{16}}\.webp", url
        ):
            raise ValueError(f"Invalid uploaded asset: {key}")
        media[key] = (url, source)
placeholder = "https://s8-media.erdapi.com/catalog/placeholders/show.webp"
# These TVmaze records correspond to the existing Showm8 profiles with sourced credits.
aliases = {378784: "pilot-humeyra", 138608: "pilot-engin-gunaydin", 201860: "pilot-gulse-birsel"}
existing_profiles = {
    entry["id"]: entry["profile"]
    for entries in current_credits.values() for entry in entries if entry.get("profile")
}
existing_crew = defaultdict(set)
for entries in current_credits.values():
    for entry in entries:
        if entry["kind"] in {"director", "writer"}:
            existing_crew[(folded(entry["name"]), entry["kind"])].add(entry["id"])
# Keep the established pilot profile when a reviewed publisher credit also has
# a Wikidata-derived profile from the wider catalog.
reviewed_crew_ids = {
    (93852, "director", "Hilal Saral"): "pilot-hilal-saral",
    (95725, "writer", "Sema Ergenekon"): "pilot-sema-ergenekon",
    (58934, "director", "Serdar Akar"): "pilot-serdar-akar",
    (80830, "writer", "Bahadır Özdener"): "pilot-bahadir-ozdener",
}
used_slugs = {item["slug"] for item in catalog}
by_title = {(folded(item["title"]), item["year"]): item for item in catalog}
existing = {}
for item in catalog:
    match = re.match(r"https://www\.tvmaze\.com/shows/(\d+)(?:/|$)", item["metadata"].get("sourceUrl", ""))
    if match:
        existing[int(match[1])] = item["slug"]
genre_labels = {
    "Drama": ("Drama", "drama"), "Crime": ("Suç", "crime"), "Comedy": ("Komedi", "comedy"),
    "Mystery": ("Gizem", "mystery"), "History": ("Tarih", "history"), "Science-Fiction": ("Bilim kurgu", "sci-fi"),
    "Romance": ("Romantik", "romance"), "Action": ("Aksiyon", "action"), "Fantasy": ("Fantastik", "fantasy"),
}
report = Counter()
publisher_premieres = {}
premieres_file = cache / "publisher-premieres.tsv"
if premieres_file.exists():
    with premieres_file.open() as file:
        publisher_premieres = {int(sid): (date, source) for sid, date, source in csv.reader(file, delimiter="\t")}
publisher_episodes = defaultdict(list)
publisher_cast = defaultdict(list)
cast_file = cache / "publisher-cast.tsv"
if cast_file.exists():
    with cast_file.open() as file:
        for sid, ident, label, character, source in csv.reader(file, delimiter="\t"):
            publisher_cast[int(sid)].append((ident, label, character, source))
episodes_file = cache / "publisher-episodes.tsv"
if episodes_file.exists():
    with episodes_file.open() as file:
        for sid, season, number, title, source in csv.reader(file, delimiter="\t"):
            publisher_episodes[int(sid)].append({"season": int(season), "number": int(number),
                                                "name": title, "source": source})
wikidata_file = cache / "wikidata-crew.json"
wikidata = json.loads(wikidata_file.read_text()) if wikidata_file.exists() else {}
shows, credits, stills, still_sources = [], {}, {}, {}
for show in sorted(snapshots, key=lambda item: item["id"]):
    sid = show["id"]
    source = show["url"]
    if not re.fullmatch(rf"https://www\.tvmaze\.com/shows/{sid}/[a-z0-9-]+", source):
        raise ValueError(f"Invalid show source: {sid}")
    episodes = {}
    for ep in sorted(get_episodes(show), key=lambda item: item["id"]):
        key = (ep["season"], ep["number"])
        if key in episodes:
            report["duplicate episode numbers excluded"] += 1
            continue
        episodes[key] = ep
    for ep in publisher_episodes[sid]:
        key = (ep["season"], ep["number"])
        if key not in episodes:
            episodes[key] = ep
            report["publisher episodes"] += 1
    aired = [item["airdate"] for item in episodes.values() if item.get("airdate")]
    reviewed_date, premiere_source = publisher_premieres.get(sid, ("", ""))
    date = show.get("premiered") or reviewed_date or min(aired, default="")
    if not re.match(r"^\d{4}-", date):
        report["no premiere year"] += 1
        continue
    year = int(date[:4])
    title = show["name"]
    identity = (folded(title), year)
    if sid not in existing and identity in by_title:
        report["same title and year held for review"] += 1
        continue
    name = existing.get(sid)
    if not name:
        name = slug(title) or f"tvmaze-{sid}"
        if name in used_slugs:
            name = f"{name}-tvmaze-{sid}"
        if name in used_slugs:
            raise ValueError(f"Slug already exists: {name}")
    by_title.setdefault(identity, {"slug": name})
    used_slugs.add(name)
    genre, genre_id = next((genre_labels[g] for g in show["genres"] if g in genre_labels), ("—", "other"))
    poster, image_source = media.get(f"catalog/shows/{sid}/posters/640", (placeholder, ""))
    small, _ = media.get(f"catalog/shows/{sid}/posters/320", (poster, ""))
    featured = min(episodes, default=(1, 1))
    seasons = sorted({item["number"] for item in show["_embedded"]["seasons"] if item["number"]}
                     | {key[0] for key in episodes})
    metadata = {"providerId": str(sid), "sourceUrl": source, "sourceLicense": "CC BY-SA",
                "language": "tr", "genre": genre_id, "posterSmall": small}
    if reviewed_date and date == reviewed_date:
        metadata.update({"premiereDate": reviewed_date, "premiereSourceUrl": premiere_source})
    country = ((show.get("network") or show.get("webChannel") or {}).get("country") or {}).get("code")
    if country:
        metadata["country"] = country.lower()
    if show["status"] in {"Ended", "Running"}:
        metadata["status"] = "ended" if show["status"] == "Ended" else "ongoing"
    if image_source:
        metadata["posterSourceUrl"] = image_source
    if year >= 2025:
        metadata["collection"] = "new"
    shows.append({"slug": name, "title": title, "year": year, "genre": genre,
                  "rating": str(show["rating"]["average"] or "—"), "poster": poster, "color": "#292d3d",
                  "featured_season": featured[0], "featured_episode": featured[1], "metadata": metadata,
                  "seasons": seasons, "episodes": [{"season": season, "number": number, "title": ep["name"]}
                                                   for (season, number), ep in episodes.items()]})
    report["shows"] += 1
    report["seasons"] += len(seasons)
    report["episodes"] += len(episodes)
    report["posters"] += bool(image_source)
    if not episodes:
        report["shows without numbered episodes"] += 1
    role_rows = {}
    for person, kind, character in credited_people(show):
        provider_id = f"tvmaze-{person['id']}"
        ident = aliases.get(person["id"], provider_id)
        role = {"id": ident, "name": person["name"], "kind": kind, "source": person["url"]}
        if character:
            role["character"] = character
        profile = dict(existing_profiles.get(ident, {}))
        if person.get("birthday"):
            profile.setdefault("birthDate", person["birthday"])
        asset = media.get(f"catalog/people/{provider_id}/portrait")
        if asset and "portrait" not in profile:
            profile.update({"portrait": asset[0], "portraitSourceUrl": person["url"],
                            "portraitCredit": "TVmaze · CC BY-SA"})
        if profile:
            role["profile"] = profile
        role_rows.setdefault((ident, kind, character or ""), role)
    alternatives = wikidata.get(str(sid), [])
    if len({row["series"] for row in alternatives}) == 1:
        for row in alternatives:
            qid = row["person"].rsplit("/", 1)[-1]
            person_maze = row.get("personMaze", "")
            label = row["personLabel"]
            kind = row["role"]
            if not re.fullmatch(r"Q[1-9][0-9]*", qid) or label == qid or kind not in {"director", "writer"}:
                continue
            if re.fullmatch(r"[1-9][0-9]*", person_maze):
                ident = aliases.get(int(person_maze), f"tvmaze-{person_maze}")
            else:
                matches = {entry["id"] for entry in role_rows.values() if folded(entry["name"]) == folded(label)}
                # The name alone is not a source identifier across unrelated productions.
                # Within this verified show, require a single matching credited person.
                ident = next(iter(matches)) if len(matches) == 1 else f"wikidata-{qid.lower()}"
            key = (ident, kind, "")
            if key not in role_rows:
                role_rows[key] = {"id": ident, "name": label, "kind": kind,
                                  "source": row["series"].replace("http:", "https:")}
                if ident in existing_profiles:
                    role_rows[key]["profile"] = existing_profiles[ident]
                report["Wikidata crew credits"] += 1
    elif alternatives:
        report["Wikidata identity conflicts held"] += 1
    for ident, label, character, publisher in publisher_cast[sid]:
        matching_cast = [entry for entry in role_rows.values()
                         if entry["kind"] == "actor" and folded(entry["name"]) == folded(label)]
        if matching_cast:
            continue
        role = {"id": ident, "kind": "actor", "name": label, "source": publisher}
        if character:
            role["character"] = character
        if ident in existing_profiles:
            role["profile"] = existing_profiles[ident]
        role_rows.setdefault((ident, "actor", character), role)
        report["publisher cast credits"] += 1
    if sid in publisher_crew:
        publisher, directors, writers = publisher_crew[sid]
        for kind, names in (("director", directors), ("writer", writers)):
            for label in filter(None, names):
                matches = {entry["id"] for entry in role_rows.values()
                           if entry["kind"] == kind and folded(entry["name"]) == folded(label)}
                if not matches:
                    matches = {entry["id"] for entry in current_credits.get(name, [])
                               if entry["kind"] == kind and folded(entry["name"]) == folded(label)}
                if not matches:
                    matches = existing_crew[(folded(label), kind)]
                if not matches:
                    matches = {entry["id"] for entry in role_rows.values()
                               if folded(entry["name"]) == folded(label)}
                reviewed_id = reviewed_crew_ids.get((sid, kind, label))
                if reviewed_id in matches:
                    matches = {reviewed_id}
                if len(matches) > 1:
                    report["ambiguous publisher credits held"] += 1
                    print(f"Ambiguous publisher credit: {name}, {kind}, {label}", file=sys.stderr)
                    continue
                ident = next(iter(matches), f"publisher-{slug(label)}")
                role = role_rows.setdefault((ident, kind, ""), {"id": ident, "kind": kind, "name": label})
                role["source"] = publisher
                if ident in existing_profiles:
                    role.setdefault("profile", existing_profiles[ident])
                report["publisher crew credits"] += 1
    roles = list(role_rows.values())
    credits[name] = roles
    report["credits"] += len(roles)
    for kind in ("actor", "director", "writer"):
        if not any(role["kind"] == kind for role in roles):
            report[f"shows without {kind} credits"] += 1
    for (season, number), ep in episodes.items():
        asset = media.get(f"catalog/shows/{sid}/episodes/{ep.get('id')}")
        if asset:
            stills.setdefault(name, {})[f"{season}:{number}"] = asset[0]
            still_sources[f"{name}:{season}:{number}"] = {"episodeId": ep["id"], "sourceUrl": asset[1]}
            report["episode stills"] += 1

if not shows:
    raise ValueError("No qualifying shows to import")
payload = {"shows": shows, "credits": credits, "stills": stills, "stillSources": still_sources}
print((root / "import-turkish-catalog.sql").read_text(), end="")
print(json.dumps(payload, ensure_ascii=False).replace("\\", "\\\\"))
print(r"\.")
print((root / "publish-turkish-catalog.sql").read_text(), end="")
print(json.dumps(report, ensure_ascii=False), file=sys.stderr)
