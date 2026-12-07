CREATE TABLE "catalog_identity_links" (
	"alias" text PRIMARY KEY NOT NULL,
	"person_id" text NOT NULL,
	"source" text NOT NULL
);

--> statement-breakpoint
INSERT INTO catalog_identity_links (alias, person_id, source) VALUES
  ('wikidata-q20474918', 'pilot-hilal-saral', 'https://www.ayyapim.com/ask-i-memnu'),
  ('wikidata-q111303821', 'pilot-sema-ergenekon', 'https://eurod.kanald.com.tr/yargi/hikaye-ve-kunye'),
  ('wikidata-q3479126', 'pilot-serdar-akar', 'https://www.serdarakar.com.tr/blank-4'),
  ('wikidata-q6028985', 'pilot-bahadir-ozdener', 'https://www.atv.com.tr/haberler/2015/08/29/eskiya-dunyaya-hukumdar-olmaz-basliyor'),
  ('tvmaze-378784', 'pilot-humeyra', 'https://www.tvmaze.com/people/378784'),
  ('tvmaze-138608', 'pilot-engin-gunaydin', 'https://www.tvmaze.com/people/138608'),
  ('tvmaze-201860', 'pilot-gulse-birsel', 'https://www.tvmaze.com/people/201860');
--> statement-breakpoint
CREATE OR REPLACE FUNCTION catalog_canonical_person(person text) RETURNS text
LANGUAGE sql STABLE STRICT AS $$
  SELECT coalesce((SELECT person_id FROM catalog_identity_links WHERE alias = person), person);
$$;
--> statement-breakpoint
UPDATE app_reference SET value = (
  SELECT coalesce(jsonb_object_agg(groups.key, (
    SELECT coalesce(jsonb_agg(entry ORDER BY position), '[]'::jsonb)
    FROM (
      SELECT entry, min(position) AS position
      FROM jsonb_array_elements(groups.value) WITH ORDINALITY AS saved(entry, position)
      GROUP BY entry
    ) AS distinct_entries
  )), '{}'::jsonb)
  FROM jsonb_each(app_reference.value) AS groups
) WHERE name = 'credits';
