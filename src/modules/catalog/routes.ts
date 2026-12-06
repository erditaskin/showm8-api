import { errorEnvelope } from "../../core/errors.js";
import { and, asc, eq, sql } from "drizzle-orm";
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

export const registerCatalog = (instance: FastifyInstance, db: Db) => {
  const app = instance.withTypeProvider<ZodTypeProvider>();
  app.get("/v1/catalog", { schema: { response: { 200: z.object({ items: z.array(fields) }) } } }, async () => ({
    items: await db.select().from(shows).orderBy(asc(shows.title)),
  }));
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
