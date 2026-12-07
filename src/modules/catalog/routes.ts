import { errorEnvelope } from "../../core/errors.js";
import { and, asc, desc, eq, gt, lt, or, sql } from "drizzle-orm";
import type { FastifyInstance } from "fastify";
import type { ZodTypeProvider } from "fastify-type-provider-zod";
import { z } from "zod";
import type { connectDb } from "../../db/client.js";
import { episodes, seasons, shows } from "../../db/schema.js";

type Db = ReturnType<typeof connectDb>["db"];
const fields = z.object({
  slug: z.string(), title: z.string(), year: z.number(), genre: z.string(), rating: z.string(),
  poster: z.string(), color: z.string(), featuredSeason: z.number(), featuredEpisode: z.number(),
  metadata: z.record(z.string(), z.string()),
});
const season = z.object({ number: z.number(), episodes: z.array(z.object({ number: z.number(), title: z.string() })) });
const catalogSlug = z.string().max(100).regex(/^[a-z0-9-]+$/u);
const browseQuery = z.object({
  mode: z.enum(["home", "popular", "new", "results", "suggestions"]).default("results"),
  q: z.string().trim().max(100).default(""),
  genre: z.string().max(32).optional(), country: z.string().max(32).optional(),
  audio: z.string().max(32).optional(), status: z.string().max(32).optional(),
  page: z.coerce.number().int().min(1).max(100_000).default(1),
  size: z.coerce.number().int().min(1).max(36).default(36),
  cursor: z.string().regex(/^\d{1,4}:[a-z0-9-]{1,100}$/u).optional(),
});

export const registerCatalog = (instance: FastifyInstance, db: Db) => {
  const app = instance.withTypeProvider<ZodTypeProvider>();
  app.get("/v1/catalog", { schema: { response: { 200: z.object({ items: z.array(fields) }) } } }, async () => ({
    items: await db.select().from(shows).orderBy(asc(shows.title)),
  }));
  app.get("/v1/catalog/browse", { schema: { querystring: browseQuery } }, async ({ query }, reply) => {
    const { mode, q, genre, country, audio, status, cursor, page, size } = query;
    const term = q.toLocaleLowerCase("tr").normalize("NFD").replace(/\p{M}/gu, "").replace(/ı/gu, "i");
    const searchableTitle = sql`translate(lower(normalize(${shows.title}, NFD)), 'ı̧̇̆̈̂́̀̃̄̇', 'i')`;
    const collection = sql`coalesce(${shows.metadata}->>'collection', 'popular')`;
    const filters = and(
      term ? sql`strpos(${searchableTitle}, ${term}) > 0` : undefined,
      genre ? sql`${shows.metadata}->>'genre' = ${genre}` : undefined,
      country ? sql`${shows.metadata}->>'country' = ${country}` : undefined,
      audio ? sql`${shows.metadata}->>'language' = ${audio}` : undefined,
      status ? sql`${shows.metadata}->>'status' = ${status}` : undefined,
      mode === "new" || mode === "popular" ? sql`${collection} = ${mode}` : undefined,
    );
    reply.header("Cache-Control", "public, max-age=30");
    if (mode === "home") {
      const [year, slug] = cursor?.split(":") ?? [];
      const after = cursor ? or(lt(shows.year, Number(year)), and(eq(shows.year, Number(year)), gt(shows.slug, slug))) : undefined;
      const rows = await db.select().from(shows).where(and(filters, after)).orderBy(desc(shows.year), asc(shows.slug)).limit(25);
      const items = rows.slice(0, 24);
      const last = items.at(-1);
      return { items, nextCursor: rows.length > items.length && last ? `${last.year}:${last.slug}` : null };
    }
    if (mode === "suggestions") {
      if (!term) return { items: [] };
      const items = await db.select({ slug: shows.slug, title: shows.title, year: shows.year })
        .from(shows).where(filters)
        .orderBy(sql`strpos(${searchableTitle}, ${term})`, asc(shows.title), desc(shows.year), asc(shows.slug)).limit(8);
      return { items };
    }
    return db.transaction(async (tx) => {
      const total = await tx.$count(shows, filters);
      const pages = Math.max(1, Math.ceil(total / size));
      const current = Math.min(page, pages);
      const order = mode === "new" ? [desc(shows.year), asc(shows.title)] : [asc(shows.title), desc(shows.year)];
      const items = await tx.select().from(shows).where(filters).orderBy(...order, asc(shows.slug)).limit(size).offset((current - 1) * size);
      return { items, total, page: current, pages };
    }, { isolationLevel: "repeatable read", accessMode: "read only" });
  });
  app.get("/v1/catalog/:slug/card", { schema: { params: z.object({ slug: catalogSlug }) } }, async (request, reply) => {
    const [show] = await db.select().from(shows).where(eq(shows.slug, request.params.slug)).limit(1);
    if (!show) return reply.code(404).send({ error: { code: "not_found", requestId: request.id } });
    return reply.header("Cache-Control", "public, max-age=300").send(show);
  });
  app.get("/v1/catalog/episode-titles", async () => {
    const rows = await db.select().from(episodes);
    return Object.fromEntries(rows.map(({ showSlug, season, number, title }) => [`${showSlug}:${season}:${number}`, title]));
  });
  app.get("/v1/catalog/:slug/episodes/:season/:number/presentation", { schema: { params: z.object({
    slug: z.string().max(100).regex(/^[a-z0-9-]+$/u),
    season: z.coerce.number().int().positive(), number: z.coerce.number().int().positive(),
  }) } }, async (request, reply) => {
    const { slug, season, number } = request.params;
    const [episode] = await db.select({
      title: episodes.title,
      still: sql<string | null>`(SELECT value->${slug}::text->>${`${season}:${number}`}::text FROM app_reference WHERE name = 'stills')`,
    }).from(episodes).where(and(eq(episodes.showSlug, slug), eq(episodes.season, season), eq(episodes.number, number)));
    if (!episode) return reply.code(404).send({ error: { code: "not_found", requestId: request.id } });
    return reply.header("Cache-Control", "public, max-age=300").send(episode);
  });
  app.get("/v1/catalog/:slug", { schema: {
    params: z.object({ slug: z.string().regex(/^[a-z0-9-]+$/u) }),
    response: { 200: fields.extend({ seasons: z.array(season) }), 404: errorEnvelope },
  } }, async (request, reply) => {
    const { slug } = request.params;
    const [show] = await db.select().from(shows).where(eq(shows.slug, slug)).limit(1);
    if (!show) return reply.code(404).send({ error: { code: "not_found", requestId: request.id } });
    const groups = await db.select().from(seasons).where(eq(seasons.showSlug, slug)).orderBy(asc(seasons.number));
    const entries = await db.select().from(episodes).where(eq(episodes.showSlug, slug)).orderBy(asc(episodes.number));
    return { ...show, seasons: groups.map((group) => ({ number: group.number, episodes: entries.filter((entry) => entry.season === group.number) })) };
  });
};
