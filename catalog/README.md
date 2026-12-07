# Turkish catalog pilot

The review snapshot records 16 candidate series, TVmaze identifiers for the series, seasons, episodes and cast, and a first set of publisher-verified crew credits. TVmaze records are attributed to TVmaze and subject to [its CC BY-SA terms](https://www.tvmaze.com/api#licensing). The snapshot and publisher credits are inputs to the production loader.

Join the candidate cast by TVmaze person ID. Keep publisher credits as sourced assertions. Confirm cross-source identity by matching external identifiers or reviewing the person's work before merging. Verify missing cast and crew, episode numbering and season totals with broadcaster or publisher sources before publishing the imported titles.

## Media standard

Serve approved public artwork from Cloudflare R2 at `https://s8-media.erdapi.com`. Use WebP for posters, covers, episode stills and person photos. Use proportional resizing and avoid upscaling. Initial width variants are 320 and 640 px for posters, 640 and 1280 px for landscape artwork, and 256 and 512 px for portrait photos. Keep artwork proportions and crop only for a product layout that requires it.

Use versioned object keys such as `catalog/shows/<id>/poster/<version>/640.webp`. Store object keys, dimensions, source URL and rights provenance in the catalog. Upload with `Content-Type: image/webp` and immutable caching for versioned keys. Publish only images with documented permission for redistribution. Use placeholders for other artwork. Keep source URLs for audit purposes, separate from the public delivery URLs.

## Pilot import

1. Use `deploy/r2-cache-poster.sh` on the VDS with its protected R2 configuration to build the poster TSV. The input contains TVmaze show IDs and original poster URLs. Verify the emitted public URLs.
2. Compile SQL with `python3 catalog/compile-pilot.py <tvmaze-snapshot-directory> <poster-tsv>`. The snapshot directory contains the TVmaze show JSON files with embedded seasons, episodes, cast and crew.
3. Review the counts and run the SQL through PostgreSQL with `ON_ERROR_STOP`. For a dry run, replace the final `COMMIT;` with `ROLLBACK;`. Verify the catalog and credits endpoints after publishing.

The publisher credits record sources per role in `turkish-pilot.credits.json`. The pilot uploader publishes series posters. Episode stills and person photos require their own source and media pass.

## Person enrichment

Use public TVmaze person records matched by ID, with explicit reviewed mappings for supplemental credits. Use `deploy/r2-cache-portrait.sh` on the VDS for portraits. It preserves proportions, caps dimensions at 256 × 320 px, and avoids upscaling. Save successful original and medium source uploads separately as `portraits.tsv` and `portraits.medium.tsv`.

Run `python3 catalog/enrich-people.py <people-cache-directory>` with the cached person responses named by TVmaze ID and the live public credits saved as `credits.json`. It compiles a transactional update that enriches existing credits in place. The application uses the catalog filmography as a short summary when a separately sourced biography is unavailable. Keep publisher-sourced biographies and attribution in `turkish-pilot.person-profiles.json`.

## Episode stills

Match the TVmaze show's embedded episodes to the reviewed episode IDs. Require matching season and episode numbers before preparing the upload manifest. Pass the TVmaze show ID, episode ID, original still URL and medium still URL to `deploy/r2-cache-still.sh` on the VDS. It prefers the original, retries with the medium variant if needed, and preserves the original proportions within 1280 × 720 px without upscaling.

Save successful uploader output as a TSV and run `python3 catalog/import-stills.py <uploads.tsv>`. The SQL verifies each match against the live catalog and preserves other stills. It stores the TVmaze episode ID and downloaded source URL in `stillSources`, alongside the public URL mapping in `stills`. Episode pages use the series poster where an episode still is unavailable.

## Turkish TVmaze index import

`fetch-turkish-catalog.py` caches the TVmaze show index up to its end-of-index response. It selects scripted and animated series whose source language is Turkish. The `ids` subcommand accepts reviewed provider IDs for a resumable details pass. Provider requests are throttled and use the local cache on retries.

Use `compile-turkish-catalog.py media <snapshot-directory>` to build media work from the source snapshots. Cache publicly reusable TVmaze posters, portraits and numbered episode stills through `deploy/r2-cache-catalog-image.sh` on the VDS. Its output contains the object key, published WebP URL and downloaded source URL. Keep the fallback for series without a source poster. The existing show poster and reviewed source records take precedence over importer defaults.

Run `python3 catalog/compile-turkish-catalog.py sql <snapshot-directory> <live-catalog.json> <live-credits.json> <media.tsv>` to build the PostgreSQL stream. The import preserves the pilot, reuses TVmaze IDs and explicit reviewed person aliases, and leaves previously edited records in place. It rejects source collisions, holds ambiguous title/year matches, and reports metadata and media coverage. A rollback run validates the stream before publishing. TVmaze's archive determines coverage. Empty provider cast and crew fields remain empty.

### Reviewed prime-time refresh

The 2026-12-07 list records 21 reviewed series by TVmaze ID, with director and
writer credits sourced from their broadcasters. Fetch fresh snapshots for
only those IDs in a dedicated directory and copy the reviewed TSV files there
as `publisher-crew.tsv` and `publisher-episodes.tsv`. With a publisher crew file,
the compiler limits both the media manifest and SQL to the IDs in that file.
This permits an explicit refresh of an existing pilot series. The episode
supplement fills gaps by season and episode number. Gönül Dağı's season boundary
is confirmed by [TRT 1's season-six finale](https://www.trt1.com.tr/haber/diziler/gonul-dagi-6-haziran-cumartesi-aksami-sezon-finaliyle-izleyici-karsisina-cikacak-31530912).

### Historical batches

`reviewed-history` records the sources used when TVmaze lacks a release date,
episodes, or credits. The compiler accepts reviewed premiere and cast TSV
files alongside the existing crew and episode supplements. Only the scoped
publisher-reviewed list admits records whose TVmaze language is unset.
The standalone TRT archive transactions cover verified series without a
usable TVmaze record.

The public credits API reads the catalog relationship tables. PostgreSQL
enforces unique TVmaze series IDs, season-to-episode foreign keys, and one
credit for each show, person, role and character. Existing administration
writes are reflected in the relational catalog within the same transaction.
Verified cross-source person links keep their evidence in
`catalog_identity_links`. A matching name alone cannot establish a new alias.
