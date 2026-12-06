"""Cache the TVmaze show index or fetch the Turkish scripted catalog details."""
import concurrent.futures
import json
import sys
import threading
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

root = Path(sys.argv[1])
mode = sys.argv[2]
root.mkdir(parents=True, exist_ok=True)
lock = threading.Lock()
last_request = 0.0

def fetch(path, cache):
    global last_request
    if cache.exists():
        return json.loads(cache.read_text())
    for attempt in range(6):
        with lock:
            time.sleep(max(0, 0.53 - (time.monotonic() - last_request)))
            last_request = time.monotonic()
        try:
            request = urllib.request.Request(f"https://api.tvmaze.com{path}", headers={"User-Agent": "Showm8 catalog importer (showm8.erdapi.com)"})
            with urllib.request.urlopen(request, timeout=25) as response:
                value = json.load(response)
            temporary = cache.with_suffix(".tmp")
            temporary.write_text(json.dumps(value, ensure_ascii=False))
            temporary.replace(cache)
            return value
        except urllib.error.HTTPError as error:
            if error.code == 404:
                return None
            if error.code not in (429, 500, 502, 503, 504) or attempt == 5:
                raise
            time.sleep(10 if error.code == 429 else 2 ** attempt)
        except (TimeoutError, urllib.error.URLError):
            if attempt == 5:
                raise
            time.sleep(2 ** attempt)

def index(page):
    return fetch(f"/shows?page={page}", root / f"index-{page}.json")

def matches(show):
    return show["language"] == "Turkish" and show["type"] in {"Scripted", "Animation"}

if mode == "index":
    with concurrent.futures.ThreadPoolExecutor(max_workers=5) as pool:
        page = 0
        while True:
            batch = list(pool.map(index, range(page, page + 10)))
            for offset, entries in enumerate(batch):
                if entries is None:
                    (root / "index-complete.json").write_text(json.dumps({"firstMissingPage": page + offset}))
                    print(f"Indexed {page + offset} pages", flush=True)
                    sys.exit(0)
            page += len(batch)
            if page % 50 == 0:
                print(f"Indexed {page} pages", flush=True)
elif mode in {"details", "priorities", "ids"}:
    def detail(show_id):
        return fetch(f"/shows/{show_id}?embed[]=episodes&embed[]=cast&embed[]=crew&embed[]=seasons", root / f"show-{show_id}.json")
    ids = sorted({show["id"] for file in root.glob("index-*.json") if file.stem.removeprefix("index-").isdigit()
                  for show in json.loads(file.read_text()) if matches(show)})
    if mode == "ids":
        ids = [int(value) for value in Path(sys.argv[3]).read_text().splitlines()]
    if mode == "priorities":
        titles = Path(sys.argv[3]).read_text().splitlines()
        def search(title):
            name = urllib.parse.quote(title)
            options = fetch(f"/search/shows?q={name}", root / f"search-{name}.json") or []
            exact = [item["show"]["id"] for item in options if matches(item["show"])
                     and item["show"]["name"].casefold() == title.casefold()]
            return exact[0] if len(exact) == 1 else None
        with concurrent.futures.ThreadPoolExecutor(max_workers=5) as pool:
            ids = sorted({ident for ident in pool.map(search, titles) if ident})
    with concurrent.futures.ThreadPoolExecutor(max_workers=5) as pool:
        for i, entry in enumerate(pool.map(detail, ids), 1):
            if i % 25 == 0 or i == len(ids):
                print(f"Fetched {i}/{len(ids)} Turkish shows", flush=True)
else:
    raise SystemExit("Expected index or details")
