"""Supplement director and screenwriter credits using exact provider identifiers."""
import json
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from collections import defaultdict
from pathlib import Path

cache = Path(sys.argv[1])
output = Path(sys.argv[2])
progress = output.with_suffix(".batches")
progress.mkdir(exist_ok=True)
indexed = {}
for file in cache.glob("index-*.json"):
    if not file.stem.removeprefix("index-").isdigit():
        continue
    for row in json.loads(file.read_text()):
        if row["language"] == "Turkish" and row["type"] in {"Scripted", "Animation"}:
            indexed[row["id"]] = (row["externals"] or {}).get("imdb")
ids = sorted(indexed)
results = defaultdict(list)
for start in range(0, len(ids), 60):
    keyset = ids[start:start + 60]
    table = " ".join(f'("{id}" "{indexed[id] or ""}")' for id in keyset)
    sparql = f"""
SELECT DISTINCT ?tvmaze ?series ?person ?personLabel ?personMaze ?role WHERE {{
  VALUES (?tvmaze ?imdb) {{ {table} }}
  {{ ?series wdt:P8600 ?tvmaze. }} UNION
  {{ ?series wdt:P345 ?imdb. FILTER(?imdb != "") }}
  VALUES (?property ?role) {{ (wdt:P57 "director") (wdt:P58 "writer") }}
  ?series ?property ?person.
  OPTIONAL {{ ?person wdt:P11449 ?personMaze. }}
  SERVICE wikibase:label {{ bd:serviceParam wikibase:language "tr,en,mul". }}
}}
"""
    cache_file = progress / f"{start:04}.json"
    if cache_file.exists():
        data = json.loads(cache_file.read_text())
    else:
        query = urllib.parse.urlencode({"query": sparql, "format": "json"})
        req = urllib.request.Request(f"https://query.wikidata.org/sparql?{query}", headers={
            "Accept": "application/sparql-results+json",
            "User-Agent": "Showm8 catalog import (https://showm8.erdapi.com)",
        })
        for attempt in range(3):
            try:
                with urllib.request.urlopen(req, timeout=35) as response:
                    data = json.load(response)
                cache_file.write_text(json.dumps(data))
                break
            except (urllib.error.URLError, TimeoutError):
                if attempt == 2:
                    raise
                time.sleep(3 ** (attempt + 1))
    for row in data["results"]["bindings"]:
        value = {key: entry["value"] for key, entry in row.items()}
        results[value["tvmaze"]].append(value)
    output.write_text(json.dumps(results, ensure_ascii=False))
    print(f"Wikidata: checked {start + len(keyset)}/{len(ids)}, {len(results)} shows with credits", flush=True)
