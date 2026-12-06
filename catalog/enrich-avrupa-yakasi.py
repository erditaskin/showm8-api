"""Publish verified Avrupa Yakası character labels and uploaded portrait metadata."""
import csv
import json
import re
import sys
from pathlib import Path

characters = {
    "pilot-gazanfer-ozcan": "Tahsin",
    "pilot-humeyra": "İffet",
    "pilot-gulse-birsel": "Aslı",
    "pilot-engin-gunaydin": "Burhan Altıntop",
    "pilot-ata-demirer": "Volkan",
    "pilot-gonul-ulku": "Hamiyet",
    "pilot-musfik-kenter": "Tevfik",
}
manifest = Path(__file__).with_name("avrupa-yakasi.portraits.tsv")
sources = {row[0]: row[2:] for row in csv.reader(manifest.open(), delimiter="\t")}
profiles = {}
with Path(sys.argv[1]).open() as uploaded:
    for ident, portrait, source, credit, license_url in csv.reader(uploaded, delimiter="\t"):
        if not re.fullmatch(rf"https://s8-media\.erdapi\.com/catalog/people/{re.escape(ident)}/portrait/[0-9a-f]{{16}}\.webp", portrait):
            raise ValueError(f"Unexpected portrait URL for {ident}")
        if sources[ident] != [source, credit, license_url]:
            raise ValueError(f"Unexpected portrait attribution for {ident}")
        profiles[ident] = {"portrait": portrait, "portraitSourceUrl": source, "portraitCredit": credit}
        if license_url:
            profiles[ident]["portraitLicenseUrl"] = license_url
if profiles.keys() != sources.keys():
    raise ValueError("All reviewed portraits must be uploaded before publishing")

print("BEGIN;\nCREATE TEMP TABLE avrupa_input (document jsonb NOT NULL) ON COMMIT DROP;\nCOPY avrupa_input FROM STDIN;")
print(json.dumps({"profiles": profiles, "characters": characters}, ensure_ascii=False))
print(r"\.")
print("""
UPDATE app_reference
SET value = (
  SELECT jsonb_object_agg(group_key, (
    SELECT coalesce(jsonb_agg(
      credit
      || CASE WHEN group_key = 'avrupa-yakasi' AND credit->>'kind' = 'actor'
                    AND NOT credit ? 'character'
                    AND (document->'characters') ? (credit->>'id')
              THEN jsonb_build_object('character', document->'characters'->(credit->>'id'),
                      'source', 'https://www.atv.com.tr/avrupa-yakasi/kadro')
              ELSE '{}'::jsonb END
      || CASE WHEN (document->'profiles') ? (credit->>'id') AND NOT coalesce(credit->'profile', '{}'::jsonb) ? 'portrait'
              THEN jsonb_build_object('profile', coalesce(credit->'profile', '{}'::jsonb) || document->'profiles'->(credit->>'id'))
              ELSE '{}'::jsonb END
    ORDER BY position), '[]'::jsonb)
    FROM jsonb_array_elements(group_value) WITH ORDINALITY AS entries(credit, position)
  )) FROM jsonb_each(app_reference.value) AS groups(group_key, group_value)
)
FROM avrupa_input
WHERE name = 'credits';
COMMIT;""")
