CREATE TABLE "catalog_credits" (
	"show_slug" text NOT NULL,
	"person_id" text NOT NULL,
	"kind" text NOT NULL,
	"character" text DEFAULT '' NOT NULL,
	"source" text,
	"position" integer NOT NULL,
	CONSTRAINT "catalog_credits_show_slug_person_id_kind_character_pk" PRIMARY KEY("show_slug","person_id","kind","character")
);
--> statement-breakpoint
CREATE TABLE "catalog_people" (
	"id" text PRIMARY KEY NOT NULL,
	"name" text NOT NULL,
	"profile" jsonb NOT NULL
);
--> statement-breakpoint
CREATE TABLE "catalog_person_aliases" (
	"alias" text PRIMARY KEY NOT NULL,
	"person_id" text NOT NULL
);
--> statement-breakpoint
ALTER TABLE "catalog_credits" ADD CONSTRAINT "catalog_credits_show_slug_shows_slug_fk" FOREIGN KEY ("show_slug") REFERENCES "public"."shows"("slug") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "catalog_credits" ADD CONSTRAINT "catalog_credits_person_id_catalog_people_id_fk" FOREIGN KEY ("person_id") REFERENCES "public"."catalog_people"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "catalog_person_aliases" ADD CONSTRAINT "catalog_person_aliases_person_id_catalog_people_id_fk" FOREIGN KEY ("person_id") REFERENCES "public"."catalog_people"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
CREATE INDEX "catalog_credits_person_idx" ON "catalog_credits" USING btree ("person_id","show_slug");--> statement-breakpoint
ALTER TABLE "episodes" ADD CONSTRAINT "episodes_show_slug_season_seasons_show_slug_number_fk" FOREIGN KEY ("show_slug","season") REFERENCES "public"."seasons"("show_slug","number") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
CREATE UNIQUE INDEX "shows_tvmaze_id_unique" ON "shows" USING btree (substring("metadata"->>'sourceUrl' from '^https://www\.tvmaze\.com/shows/([0-9]+)'));
--> statement-breakpoint
CREATE FUNCTION catalog_canonical_person(person text) RETURNS text
LANGUAGE sql IMMUTABLE STRICT AS $$
  SELECT CASE person
    WHEN 'wikidata-q20474918' THEN 'pilot-hilal-saral'
    WHEN 'wikidata-q111303821' THEN 'pilot-sema-ergenekon'
    WHEN 'tvmaze-378784' THEN 'pilot-humeyra'
    WHEN 'tvmaze-138608' THEN 'pilot-engin-gunaydin'
    WHEN 'tvmaze-201860' THEN 'pilot-gulse-birsel'
    ELSE person
  END;
$$;
--> statement-breakpoint
CREATE VIEW catalog_credit_input AS
SELECT show.slug AS show_slug, credit.entry->>'id' AS original_id,
       catalog_canonical_person(credit.entry->>'id') AS person_id,
       credit.entry->>'name' AS name, credit.entry->>'kind' AS kind,
       coalesce(credit.entry->>'character', '') AS character,
       credit.entry->>'source' AS source, credit.position::integer AS position,
       CASE WHEN jsonb_typeof(credit.entry->'profile') = 'object'
            THEN credit.entry->'profile' ELSE '{}'::jsonb END AS profile
FROM (SELECT value FROM app_reference WHERE name = 'credits') AS reference
CROSS JOIN LATERAL jsonb_each(reference.value) AS groups
JOIN shows AS show ON show.slug = groups.key
CROSS JOIN LATERAL jsonb_array_elements(groups.value) WITH ORDINALITY AS credit(entry, position)
WHERE nullif(credit.entry->>'id', '') IS NOT NULL
  AND nullif(credit.entry->>'name', '') IS NOT NULL
  AND credit.entry->>'kind' IN ('actor', 'director', 'writer');
--> statement-breakpoint
CREATE FUNCTION sync_catalog_credit_relations() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  DELETE FROM catalog_credits;
  DELETE FROM catalog_person_aliases;
  DELETE FROM catalog_people;

  WITH names AS (
    SELECT DISTINCT ON (person_id) person_id, name
    FROM catalog_credit_input
    ORDER BY person_id, (original_id = person_id) DESC, show_slug, position
  ), fields AS (
    SELECT DISTINCT ON (person_id, field.key) person_id, field.key, field.value
    FROM catalog_credit_input
    CROSS JOIN LATERAL jsonb_each(profile) AS field
    WHERE field.value <> 'null'::jsonb AND field.value <> '""'::jsonb
    ORDER BY person_id, field.key, (original_id = person_id) DESC, show_slug, position
  ), profiles AS (
    SELECT person_id, jsonb_object_agg(key, value) AS profile FROM fields GROUP BY person_id
  )
  INSERT INTO catalog_people (id, name, profile)
  SELECT person_id, name, coalesce(profile, '{}'::jsonb) FROM names LEFT JOIN profiles USING (person_id);

  INSERT INTO catalog_person_aliases (alias, person_id)
  SELECT DISTINCT original_id, person_id FROM catalog_credit_input WHERE original_id <> person_id;

  INSERT INTO catalog_credits (show_slug, person_id, kind, character, source, position)
  SELECT DISTINCT ON (show_slug, person_id, kind, character)
         show_slug, person_id, kind, character, source, position
  FROM catalog_credit_input
  ORDER BY show_slug, person_id, kind, character, (source IS NOT NULL) DESC, position;

  RETURN NULL;
END;
$$;
--> statement-breakpoint
CREATE TRIGGER sync_catalog_credit_relations
AFTER INSERT OR UPDATE ON app_reference
FOR EACH ROW WHEN (NEW.name = 'credits') EXECUTE FUNCTION sync_catalog_credit_relations();
--> statement-breakpoint
CREATE TRIGGER clear_catalog_credit_relations
AFTER DELETE ON app_reference
FOR EACH ROW WHEN (OLD.name = 'credits') EXECUTE FUNCTION sync_catalog_credit_relations();
--> statement-breakpoint
UPDATE app_reference SET value = value WHERE name = 'credits';
