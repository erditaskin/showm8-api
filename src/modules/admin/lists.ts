import { sql, type SQL } from "drizzle-orm";
import type { FastifyInstance, FastifyReply } from "fastify";
import type { ZodTypeProvider } from "fastify-type-provider-zod";
import { z } from "zod";
import type { connectDb } from "../../db/client.js";
import { findViewer } from "../accounts/routes.js";

type Db = ReturnType<typeof connectDb>["db"];
type Kind = "text" | "number" | "select";
type Fields = Record<string, Kind>;
const listQuery = z.object({
  page: z.coerce.number().int().min(1).max(1_000_000).default(1),
  size: z.coerce.number().int().min(1).max(50).default(25),
  sort: z.string().max(24).optional(),
  direction: z.enum(["asc", "desc"]).default("asc"),
  search: z.string().trim().max(200).optional(),
  filters: z.string().max(3500).default("[]"),
  locale: z.enum(["tr", "en"]).default("en"),
});
const filtersSchema = z.array(z.object({
  field: z.string().max(24), operator: z.enum(["contains", "eq", "gte", "lte", "between"]),
  value: z.string().trim().min(1).max(120), to: z.string().trim().max(120).optional(),
})).max(8);
const slugParams = z.object({ slug: z.string().max(100).regex(/^[a-z0-9-]+$/u) });
const episodeParams = slugParams.extend({
  season: z.coerce.number().int().min(1).max(9999), number: z.coerce.number().int().min(1).max(9999),
});
const operators = {
  text: ["eq", "contains"], number: ["eq", "gte", "lte", "between"], select: ["eq"],
};
const safeField = (fields: Fields, field: string) => Object.hasOwn(fields, field) ? fields[field] : undefined;
const normalize = (expression: SQL, locale: string) =>
  locale === "tr" ? sql`lower(translate(${expression}, 'Iİ', 'ıi'))` : sql`lower(${expression})`;

async function readList(db: Db, source: SQL, fields: Fields, query: z.infer<typeof listQuery>, fallback: string,
  reply: FastifyReply, searchField?: string) {
  const invalid = () => reply.code(422).send({ error: { code: "invalid_list_query" } });
  let input: unknown;
  try { input = JSON.parse(query.filters); } catch { return invalid(); }
  const parsed = filtersSchema.safeParse(input);
  const sort = query.sort ?? fallback;
  if (!parsed.success || !safeField(fields, sort)) return invalid();
  const conditions: SQL[] = [];
  for (const filter of parsed.data) {
    const kind = safeField(fields, filter.field);
    if (!kind || !operators[kind].includes(filter.operator)) return invalid();
    const column = sql.identifier(filter.field);
    const { operator, value } = filter;
    if (kind === "number") {
      const from = Number(value);
      const to = Number(filter.to);
      if (!Number.isSafeInteger(from) || (operator === "between" && (!filter.to || !Number.isSafeInteger(to) || to < from))) return invalid();
      if (operator === "between") conditions.push(sql`${column} BETWEEN ${from} AND ${to}`);
      else if (operator === "gte") conditions.push(sql`${column} >= ${from}`);
      else if (operator === "lte") conditions.push(sql`${column} <= ${from}`);
      else conditions.push(sql`${column} = ${from}`);
    } else if (kind === "select") {
      conditions.push(sql`${column} = ${value}`);
    } else {
      const field = normalize(sql`${column}`, query.locale);
      const search = normalize(sql`${value}::text`, query.locale);
      conditions.push(operator === "contains" ? sql`strpos(${field}, ${search}) > 0` : sql`${field} = ${search}`);
    }
  }
  if (searchField && query.search) {
    conditions.push(sql`strpos(${normalize(sql`${sql.identifier(searchField)}`, query.locale)}, ${normalize(sql`${query.search}::text`, query.locale)}) > 0`);
  }
  const where = conditions.length ? sql`WHERE ${sql.join(conditions, sql` AND `)}` : sql``;
  const direction = query.direction === "desc" ? sql`DESC` : sql`ASC`;
  const order = sql`${sql.identifier(sort)} ${direction} NULLS LAST, "_key" ASC`;
  const [result] = await db.execute<{ items: unknown[]; total: number; page: number }>(sql`
    WITH records AS (${source}),
    filtered AS (SELECT * FROM records ${where}),
    tally AS (
      SELECT count(*)::int AS total, least(${query.page}, greatest(1, ceil(count(*)::numeric / ${query.size}::int)::int)) AS page
      FROM filtered
    ),
    selected AS (
      SELECT *, row_number() OVER (ORDER BY ${order}) AS "_position" FROM filtered
      ORDER BY ${order} LIMIT ${query.size} OFFSET (SELECT (page - 1) * ${query.size}::int FROM tally)
    )
    SELECT tally.*, coalesce((SELECT jsonb_agg(to_jsonb(selected) - '_key' - '_position' ORDER BY "_position") FROM selected), '[]'::jsonb) AS items
    FROM tally
  `);
  return result;
}

export function registerAdminLists(instance: FastifyInstance, db: Db) {
  const app = instance.withTypeProvider<ZodTypeProvider>();
  app.get("/v1/admin/shows", { schema: { querystring: listQuery } }, (request, reply) =>
    readList(db, sql`SELECT slug AS "_key", slug, title, year, genre, poster FROM shows`,
      { title: "text", year: "number", genre: "select" }, request.query, "title", reply, "title"));

  app.get("/v1/admin/catalog/options/genres", async () => db.execute<{ value: string }>(sql`
    SELECT DISTINCT genre AS value FROM shows WHERE genre <> '' ORDER BY genre
  `));

  app.get("/v1/admin/shows/:slug", { schema: { params: slugParams } }, async (request, reply) => {
    const [row] = await db.execute(sql`SELECT slug, title, year, genre, poster, metadata FROM shows WHERE slug = ${request.params.slug}`);
    return row ?? reply.code(404).send({ error: { code: "not_found" } });
  });

  app.get("/v1/admin/shows/:slug/seasons", { schema: { params: slugParams, querystring: listQuery } }, (request, reply) =>
    readList(db, sql`SELECT s.number AS "_key", s.number, count(e.number)::int AS count
      FROM seasons s LEFT JOIN episodes e ON e.show_slug = s.show_slug AND e.season = s.number
      WHERE s.show_slug = ${request.params.slug} GROUP BY s.number`,
      { number: "number", count: "number" }, request.query, "number", reply));

  app.get("/v1/admin/shows/:slug/episodes", { schema: { params: slugParams, querystring: listQuery.extend({
    season: z.coerce.number().int().min(1).max(9999).optional(),
  }) } }, (request, reply) =>
    readList(db, sql`SELECT season * 10000 + number AS "_key", season, number, title FROM episodes
      WHERE show_slug = ${request.params.slug} ${request.query.season ? sql`AND season = ${request.query.season}` : sql``}`,
      { season: "number", number: "number", title: "text" }, request.query, "season", reply));

  app.get("/v1/admin/shows/:slug/seasons/:season/episodes/:number/still", { schema: { params: episodeParams } }, async (request) => {
    const { slug, season, number } = request.params;
    const [row] = await db.execute<{ url: string | null }>(sql`SELECT value->${slug}::text->>${`${season}:${number}`}::text AS url FROM app_reference WHERE name = 'stills'`);
    return { url: row?.url ?? null };
  });

  const creditSource = (slug: string) => sql`SELECT entry AS credit, entry->>'name' AS name, entry->>'kind' AS role,
      coalesce(entry->>'character', '') AS character, ord AS "_key"
    FROM app_reference, jsonb_array_elements(value->${slug}::text) WITH ORDINALITY AS entries(entry, ord)
    WHERE name = 'credits'`;
  app.get("/v1/admin/shows/:slug/credits", { schema: { params: slugParams, querystring: listQuery } }, (request, reply) =>
    readList(db, creditSource(request.params.slug), { name: "text", role: "select", character: "text" }, request.query, "name", reply));
  app.get("/v1/admin/shows/:slug/people", { schema: { params: slugParams, querystring: listQuery } }, (request, reply) =>
    readList(db, sql`SELECT DISTINCT ON (credit->>'id') credit, name, "_key" FROM (${creditSource(request.params.slug)}) AS credits
      ORDER BY credit->>'id', (credit ? 'profile') DESC, "_key"`, { name: "text" }, request.query, "name", reply));

  app.get("/v1/admin/moderation/:resource", { schema: {
    params: z.object({ resource: z.enum(["corrections", "reports", "members"]) }), querystring: listQuery,
  } }, async (request, reply) => {
    const viewer = await findViewer(db, request);
    if (!viewer?.moderator) return reply.code(403).send({ error: { code: "moderation_required" } });
    const { resource } = request.params;
    if (resource === "corrections") return readList(db, sql`
      SELECT c.id AS "_key", c.id, c.status,
        c.content->>'description' AS description, c.content->>'current' AS "current",
        c.content->>'proposed' AS proposed, c.content->>'evidence' AS evidence,
        coalesce(s.title, c.content->>'show') AS title
      FROM corrections c LEFT JOIN shows s ON s.slug = c.content->>'show'`,
      { title: "text", status: "select" }, request.query, "title", reply);
    if (resource === "reports") return readList(db, sql`
      SELECT id AS "_key", id, subject AS title, subject, reason, resolved, resolved::text AS status FROM reports`,
      { title: "text", status: "select" }, request.query, "title", reply);
    return readList(db, sql`SELECT id AS "_key", id, username, username AS name, state::text AS state
      FROM accounts WHERE NOT moderator AND username NOT LIKE 'seed.%'`,
      { name: "text", state: "select" }, request.query, "name", reply);
  });
}
