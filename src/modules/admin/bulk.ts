import { sql, type SQL } from "drizzle-orm";
import type { FastifyInstance, FastifyReply } from "fastify";
import type { ZodTypeProvider } from "fastify-type-provider-zod";
import { z } from "zod";
import type { connectDb } from "../../db/client.js";
import { findViewer } from "../accounts/routes.js";

type Db = ReturnType<typeof connectDb>["db"];
const slug = z.string().max(100).regex(/^[a-z0-9-]+$/u);
const seasonKey = z.string().regex(/^[1-9][0-9]{0,3}$/u);
const episodeKey = z.string().regex(/^[1-9][0-9]{0,3}:[1-9][0-9]{0,3}$/u);
const creditKey = z.string().max(1600).transform((value, context) => {
  try {
    const parsed = z.tuple([slug, z.enum(["actor", "director", "writer"]), z.string().max(240)]).safeParse(JSON.parse(value));
    if (parsed.success) return parsed.data;
  } catch { /* Handled by the validation response below. */ }
  context.addIssue({ code: "custom", message: "Invalid credit identity" });
  return z.NEVER;
});
const body = <T extends z.ZodType>(item: T) => z.object({
  ids: z.array(item).min(1).max(300).refine((values) => new Set(values.map((value) => JSON.stringify(value))).size === values.length),
});
const showParams = z.object({ slug });
const conflict = (reply: FastifyReply) => reply.code(409).send({ error: { code: "bulk_selection_changed" } });
class SelectionChanged extends Error {}

export function registerAdminBulk(instance: FastifyInstance, db: Db) {
  const app = instance.withTypeProvider<ZodTypeProvider>();
  const run = async (reply: FastifyReply, selected: number, work: (tx: Parameters<Parameters<Db["transaction"]>[0]>[0]) => Promise<number>) => {
    try {
      await db.transaction(async (tx) => {
        if (await work(tx) !== selected) throw new SelectionChanged();
      });
      return { affected: selected };
    } catch (error) {
      if (error instanceof SelectionChanged) return conflict(reply);
      throw error;
    }
  };
  app.post("/v1/admin/shows/bulk", { schema: { body: body(slug) } }, (request, reply) =>
    run(reply, request.body.ids.length, async (tx) => {
      const ids = request.body.ids;
      const removed = await tx.execute(sql`DELETE FROM shows WHERE slug = ANY(${sql.param(ids)}::text[]) RETURNING slug`);
      await tx.execute(sql`UPDATE app_reference SET value = value - ${sql.param(ids)}::text[] WHERE name IN ('credits', 'stills') AND value ?| ${sql.param(ids)}::text[]`);
      await tx.execute(sql`UPDATE app_reference SET value = (
        SELECT coalesce(jsonb_object_agg(key, entry), '{}'::jsonb) FROM jsonb_each(value) AS entries(key, entry)
        WHERE split_part(key, ':', 1) <> ALL(${sql.param(ids)}::text[])
      ) WHERE name = 'stillSources'`);
      return removed.length;
    }));

  const removeEpisodes = (reply: FastifyReply, show: string, ids: string[], bySeason: boolean) =>
    run(reply, ids.length, async (tx) => {
      if (!(await tx.execute(sql`SELECT slug FROM shows WHERE slug = ${show} FOR NO KEY UPDATE`)).length) return 0;
      const predicate: SQL = bySeason ? sql`season::text = ANY(${sql.param(ids)}::text[])` : sql`(season || ':' || number) = ANY(${sql.param(ids)}::text[])`;
      const removed = await tx.execute<{ key: string }>(sql`
        DELETE FROM episodes WHERE show_slug = ${show} AND ${predicate} RETURNING season || ':' || number AS key
      `);
      const keys = removed.map(({ key }) => key);
      if (keys.length) {
        await tx.execute(sql`UPDATE app_reference SET value = jsonb_set(value, ARRAY[${show}::text], (value->${show}::text) - ${sql.param(keys)}::text[])
          WHERE name = 'stills' AND value ? ${show}`);
        await tx.execute(sql`UPDATE app_reference SET value = value - ${sql.param(keys.map((key) => `${show}:${key}`))}::text[] WHERE name = 'stillSources'`);
        await tx.execute(sql`UPDATE shows SET (featured_season, featured_episode) = (
          SELECT coalesce(next.season, 1), coalesce(next.number, 1)
          FROM (SELECT 1) AS fallback LEFT JOIN LATERAL (
            SELECT season, number FROM episodes WHERE show_slug = ${show} ORDER BY season, number LIMIT 1
          ) AS next ON true
        ) WHERE slug = ${show} AND (featured_season || ':' || featured_episode) = ANY(${sql.param(keys)}::text[])`);
      }
      if (!bySeason) return removed.length;
      const seasons = await tx.execute(sql`DELETE FROM seasons WHERE show_slug = ${show} AND number::text = ANY(${sql.param(ids)}::text[]) RETURNING number`);
      return seasons.length;
    });
  app.post("/v1/admin/shows/:slug/seasons/bulk", { schema: { params: showParams, body: body(seasonKey) } },
    (request, reply) => removeEpisodes(reply, request.params.slug, request.body.ids, true));
  app.post("/v1/admin/shows/:slug/episodes/bulk", { schema: { params: showParams, body: body(episodeKey) } },
    (request, reply) => removeEpisodes(reply, request.params.slug, request.body.ids, false));

  const removeCredits = (reply: FastifyReply, show: string, ids: string[] | [string, string, string][], people: boolean) =>
    run(reply, ids.length, async (tx) => {
      const [reference] = await tx.execute<{ entries: Record<string, unknown>[] | null }>(sql`
        SELECT value->${show}::text AS entries FROM app_reference WHERE name = 'credits' FOR UPDATE
      `);
      const entries = reference?.entries ?? [];
      const keys = new Set(ids.map((id) => people ? id as string : JSON.stringify(id)));
      const removed = new Set<string>();
      const remaining = entries.filter((entry) => {
        const key = people ? String(entry.id) : JSON.stringify([entry.id, entry.kind, entry.character ?? ""]);
        if (!keys.has(key)) return true;
        removed.add(key);
        return false;
      });
      await tx.execute(sql`UPDATE app_reference SET value = jsonb_set(value, ARRAY[${show}::text], ${JSON.stringify(remaining)}::jsonb)
        WHERE name = 'credits' AND value ? ${show}`);
      return removed.size;
    });
  app.post("/v1/admin/shows/:slug/credits/bulk", { schema: { params: showParams, body: body(creditKey) } },
    (request, reply) => removeCredits(reply, request.params.slug, request.body.ids, false));
  app.post("/v1/admin/shows/:slug/people/bulk", { schema: { params: showParams, body: body(slug) } },
    (request, reply) => removeCredits(reply, request.params.slug, request.body.ids, true));

  app.post("/v1/admin/moderation/:resource/bulk", { schema: {
    params: z.object({ resource: z.enum(["corrections", "reports", "members"]) }), body: body(z.uuid()),
  } }, async (request, reply) => {
    const viewer = await findViewer(db, request);
    if (!viewer?.moderator) return reply.code(403).send({ error: { code: "moderation_required" } });
    const { resource } = request.params;
    const ids = request.body.ids;
    return run(reply, ids.length, async (tx) => {
      if (resource !== "members") {
        const deleted = await tx.execute(sql`DELETE FROM ${sql.identifier(resource)} WHERE id = ANY(${sql.param(ids)}::uuid[]) RETURNING id`);
        return deleted.length;
      }
      const closed = await tx.execute(sql`UPDATE accounts SET state = 'closed'
        WHERE id = ANY(${sql.param(ids)}::uuid[]) AND id <> ${viewer.id}::uuid AND NOT moderator AND NOT admin AND username NOT LIKE 'seed.%' RETURNING id`);
      await tx.execute(sql`DELETE FROM sessions WHERE account_id = ANY(${sql.param(ids)}::uuid[])`);
      return closed.length;
    });
  });
}
