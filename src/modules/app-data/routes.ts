import { parsePreference, preferenceName } from "./preferences.js";
import { and, asc, eq, inArray, or, like, sql } from "drizzle-orm";
import type { FastifyInstance } from "fastify";
import type { ZodTypeProvider } from "fastify-type-provider-zod";
import { z } from "zod";
import type { connectDb } from "../../db/client.js";
import { appReference, episodes, shows, viewerPreferences } from "../../db/schema.js";
import { findViewer } from "../accounts/routes.js";

export const referenceNames = ["home", "calendar", "credits", "films", "episodeRatings", "episodeReactions", "stills"] as const;

export const registerAppData = (instance: FastifyInstance, db: ReturnType<typeof connectDb>["db"]) => {
  const app = instance.withTypeProvider<ZodTypeProvider>();
  const referenceKey = z.string().max(100).regex(/^[a-z0-9-]+$/u);
  app.get("/v1/reference/:name", { schema: {
    params: z.object({ name: z.enum(referenceNames) }),
    querystring: z.object({ slug: referenceKey.optional(), person: referenceKey.optional() }),
  } }, async (request, reply) => {
    const { name } = request.params;
    const { slug, person } = request.query;
    if (name === "credits") {
      const requestedPerson = slug ? undefined : person;
      const filters = and(
        slug ? sql`credit.show_slug = ${slug}` : undefined,
        requestedPerson ? sql`credit.person_id = catalog_canonical_person(${requestedPerson})` : undefined,
      );
      const [catalog] = await db.execute<{ value: unknown }>(sql`
        SELECT coalesce(jsonb_object_agg(show_slug, matches), '{}'::jsonb) AS value
        FROM (
          SELECT credit.show_slug, jsonb_agg(jsonb_strip_nulls(jsonb_build_object(
            'id', coalesce(${requestedPerson ?? null}::text, person.id), 'name', person.name, 'kind', credit.kind,
            'character', nullif(credit.character, ''), 'source', credit.source,
            'profile', nullif(person.profile, '{}'::jsonb)
          )) ORDER BY credit.position, credit.person_id, credit.kind) AS matches
          FROM catalog_credits AS credit
          JOIN catalog_people AS person ON person.id = credit.person_id
          ${filters ? sql`WHERE ${filters}` : sql``}
          GROUP BY credit.show_slug
        ) AS filmography
      `);
      return catalog?.value ?? {};
    }
    if (slug && name === "stills") {
      const [cached] = await db.execute<{ value: unknown }>(sql`
        SELECT jsonb_build_object(${slug}::text, value->${slug}::text) AS value
        FROM app_reference WHERE name=${name} AND value ? ${slug}
      `);
      return cached?.value ?? {};
    }
    const [result] = await db.select({ value: appReference.value }).from(appReference).where(eq(appReference.name, request.params.name));
    if (!result) return reply.code(404).send({ error: { code: "reference_missing", requestId: request.id } });
    return result.value;
  });

  app.get("/v1/catalog/:slug/episodes/:season/:number/feedback", {
    schema: { params: z.object({
      slug: z.string().regex(/^[a-z0-9-]+$/u), season: z.coerce.number().int().positive(), number: z.coerce.number().int().positive(),
    }) },
  }, async (request, reply) => {
    const { slug, season, number } = request.params;
    const [episode] = await db.select({ slug: episodes.showSlug }).from(episodes)
      .where(and(eq(episodes.showSlug, slug), eq(episodes.season, season), eq(episodes.number, number)));
    if (!episode) return reply.code(404).send({ error: { code: "target_missing", requestId: request.id } });
    const [fixtures, votes] = await Promise.all([
      db.select().from(appReference).where(inArray(appReference.name, ["episodeRatings", "episodeReactions"])),
      db.select({ value: viewerPreferences.value }).from(viewerPreferences).where(eq(viewerPreferences.name, `feedback:${slug}:${season}:${number}`)),
    ]);
    const ratings = z.array(z.object({ score: z.number(), key: z.string(), share: z.number() })).safeParse(fixtures.find(({ name }) => name === "episodeRatings")?.value).data ??
      ["poor", "okay", "good", "great", "wow"].map((key, index) => ({ score: (index + 1) * 2, key, share: 0 }));
    const reactions = z.array(z.object({ key: z.string(), emoji: z.string(), share: z.number() })).safeParse(fixtures.find(({ name }) => name === "episodeReactions")?.value).data ??
      [["happy", "😄"], ["confused", "😕"], ["sad", "😢"], ["scared", "😨"], ["frustrated", "😡"], ["shocked", "😮"], ["excited", "😆"], ["bored", "😒"]]
        .map(([key, emoji]) => ({ key, emoji, share: 0 }));
    const validVotes = votes.flatMap(({ value }) => {
      const parsed = z.object({ rating: z.number().optional(), reaction: z.string().optional() }).safeParse(value);
      return parsed.success ? [parsed.data] : [];
    });
    const shares = <T>(rows: Array<T & { share: number }>, count: (item: T) => number) => {
      const ballots = rows.map((row) => row.share + count(row));
      const total = ballots.reduce((sum, value) => sum + value, 0);
      return rows.map((row, index) => ({ ...row, share: total ? Math.round(ballots[index] * 100 / total) : 0 }));
    };
    return {
      ratings: shares(ratings, (option) => validVotes.filter((vote) => vote.rating === option.score).length),
      reactions: shares(reactions, (option) => validVotes.filter((vote) => vote.reaction === option.key).length),
    };
  });

  app.get("/v1/me/home", async (request, reply) => {
    reply.header("Cache-Control", "private, no-store");
    const viewer = await findViewer(db, request);
    if (!viewer) return reply.code(401).send({ error: { code: "authentication_required", requestId: request.id } });
    const preferences = await db.select().from(viewerPreferences).where(and(eq(viewerPreferences.accountId, viewer.id), or(
      eq(viewerPreferences.name, "watch-status"), like(viewerPreferences.name, "progress:%"),
    )));
    const choices = z.record(z.string(), z.object({ status: z.string() })).safeParse(preferences.find((item) => item.name === "watch-status")?.value).data ?? {};
    const slugs = Object.keys(choices).filter((slug) => ["watching", "not-started"].includes(choices[slug].status));
    if (!slugs.length) return { watchNext: [], notStarted: [] };
    const [catalog, installments, [metadata]] = await Promise.all([
      db.select().from(shows).where(inArray(shows.slug, slugs)).orderBy(asc(shows.title)),
      db.select().from(episodes).where(inArray(episodes.showSlug, slugs)).orderBy(asc(episodes.season), asc(episodes.number)),
      db.select({ value: appReference.value }).from(appReference).where(eq(appReference.name, "calendar")),
    ]);
    const airings = z.array(z.object({ slug: z.string(), network: z.string() })).safeParse(metadata?.value).data ?? [];
    const cards = catalog.flatMap((show) => {
      const progress = z.object({ watched: z.array(z.string()) }).safeParse(preferences.find((item) => item.name === `progress:${show.slug}`)?.value).data;
      const next = installments.find((item) => item.showSlug === show.slug && !progress?.watched.includes(`${item.season}:${item.number}`));
      if (!next) return [];
      const { slug, title, year, genre, rating, poster, color } = show;
      return [{ show: { slug, title, year, genre, rating, poster, color, episode: next.title, season: next.season, number: next.number }, network: airings.find((item) => item.slug === slug)?.network ?? "" }];
    });
    return {
      watchNext: cards.filter((item) => choices[item.show.slug].status === "watching"),
      notStarted: cards.filter((item) => choices[item.show.slug].status === "not-started"),
    };
  });

  app.get("/v1/me/diary", async (request, reply) => {
    reply.header("Cache-Control", "private, no-store");
    const viewer = await findViewer(db, request);
    if (!viewer) return reply.code(401).send({ error: { code: "authentication_required", requestId: request.id } });
    const [stored] = await db.select({ value: viewerPreferences.value }).from(viewerPreferences)
      .where(and(eq(viewerPreferences.accountId, viewer.id), eq(viewerPreferences.name, "diary")));
    return stored?.value ?? [];
  });

  const params = z.object({ name: preferenceName });
  app.get("/v1/me/preferences/:name", { schema: { params } }, async (request, reply) => {
    reply.header("Cache-Control", "private, no-store");
    const viewer = await findViewer(db, request);
    if (!viewer) return reply.code(401).send({ error: { code: "authentication_required", requestId: request.id } });
    const [saved] = await db.select({ value: viewerPreferences.value, revision: viewerPreferences.revision }).from(viewerPreferences)
      .where(and(eq(viewerPreferences.accountId, viewer.id), eq(viewerPreferences.name, request.params.name)));
    return saved ?? { value: null, revision: 0 };
  });
  app.put("/v1/me/preferences/:name", {
    bodyLimit: 1_410_000,
    schema: { params, body: z.object({ value: z.union([z.array(z.json()), z.record(z.string(), z.json())]), revision: z.number().int().nonnegative() }) },
  }, async (request, reply) => {
    const viewer = await findViewer(db, request);
    if (!viewer) return reply.code(401).send({ error: { code: "authentication_required", requestId: request.id } });
    const { name } = request.params;
    const { revision } = request.body;
    const candidate = name === "profile" && !Array.isArray(request.body.value)
      ? { ...request.body.value, username: viewer.username } : request.body.value;
    const parsed = parsePreference(name, candidate);
    if (!parsed.success) return reply.code(422).send({ error: { code: "invalid_preference", requestId: request.id } });
    const value = parsed.data;
    const [saved] = revision === 0
      ? await db.insert(viewerPreferences).values({ accountId: viewer.id, name, value }).onConflictDoNothing().returning()
      : await db.update(viewerPreferences).set({ value, revision: revision + 1 }).where(and(
          eq(viewerPreferences.accountId, viewer.id), eq(viewerPreferences.name, name), eq(viewerPreferences.revision, revision),
        )).returning();
    if (!saved) return reply.code(409).send({ error: { code: "revision_conflict", requestId: request.id } });
    return { value: saved.value, revision: saved.revision };
  });
};
