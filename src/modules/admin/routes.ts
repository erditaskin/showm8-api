import { and, eq, sql } from "drizzle-orm";
import type { FastifyInstance, FastifyReply } from "fastify";
import type { ZodTypeProvider } from "fastify-type-provider-zod";
import { z } from "zod";
import type { connectDb } from "../../db/client.js";
import { appReference, episodes, seasons, shows } from "../../db/schema.js";
import { InvalidImage, mediaLimit, mediaTypes, publishImage } from "./media.js";
import { registerAdminBulk } from "./bulk.js";
import { registerAdminLists } from "./lists.js";
import { findViewer } from "../accounts/routes.js";

const slug = z.string().max(100).regex(/^[a-z0-9-]+$/u);
const number = z.coerce.number().int().min(1).max(9999);
const title = z.string().trim().min(1).max(240);
const profile = z.object({
    birthDate: z.iso.date().optional(),
    bio: z.object({ tr: z.string().max(1500), en: z.string().max(1500) }).optional(),
    sourceUrl: z.url({ protocol: /^https$/u }).optional(),
    sourceLabel: title.optional(),
});
const credit = z.object({
  id: slug, name: title, kind: z.enum(["actor", "director", "writer"]),
  character: z.string().trim().max(240).optional(),
  source: z.url({ protocol: /^https$/u }).optional(),
});

export const registerAdmin = (instance: FastifyInstance, db: ReturnType<typeof connectDb>["db"]) =>
  instance.register(async (scope) => {
    const app = scope.withTypeProvider<ZodTypeProvider>();
    app.addHook("onRequest", async (request, reply) => {
      reply.header("Cache-Control", "private, no-store");
      const viewer = await findViewer(db, request);
      if (!viewer) return reply.code(401).send({ error: { code: "authentication_required", requestId: request.id } });
      if (!viewer.admin || viewer.state !== "active") {
        return reply.code(403).send({ error: { code: "admin_required", requestId: request.id } });
      }
    });
    registerAdminLists(scope, db);
    registerAdminBulk(scope, db);
    app.addContentTypeParser(mediaTypes, { parseAs: "buffer" }, (_request, body, done) => done(null, body));
    app.addContentTypeParser("multipart/form-data", { parseAs: "buffer" }, (_request, body, done) => done(null, body));
    const upload = async (body: unknown, path: string, sizes: readonly (readonly [number, number])[], reply: FastifyReply) => {
      try {
        return await publishImage(body as Buffer, path, sizes);
      } catch (error) {
        if (!(error instanceof InvalidImage)) throw error;
        await reply.code(422).send({ error: { code: "invalid_image" } });
      }
    };
    const notFound = (reply: FastifyReply) => reply.code(404).send({ error: { code: "not_found" } });
    const uploadOptions = { bodyLimit: mediaLimit, config: { rateLimit: { max: 12, timeWindow: "1 minute" } } };
    const personExists = (id: string) => sql`${appReference.name} = 'credits' AND EXISTS (
      SELECT 1 FROM jsonb_each(${appReference.value}) AS groups,
        jsonb_array_elements(groups.value) AS entry WHERE entry->>'id' = ${id}
    )`;
    const updatePerson = async (id: string, fields: Record<string, unknown>, changes: Record<string, unknown>) => {
      const [saved] = await db.update(appReference).set({ value: sql`(
        SELECT jsonb_object_agg(group_key, (
          SELECT COALESCE(jsonb_agg(CASE WHEN entry->>'id' = ${id}
            THEN entry || ${JSON.stringify(fields)}::jsonb || jsonb_build_object('profile',
              jsonb_strip_nulls(COALESCE(entry->'profile', '{}'::jsonb) || ${JSON.stringify(changes)}::jsonb))
            ELSE entry END ORDER BY position), '[]'::jsonb)
          FROM jsonb_array_elements(group_value) WITH ORDINALITY AS credits(entry, position)
        )) FROM jsonb_each(${appReference.value}) AS groups(group_key, group_value)
      )` }).where(personExists(id)).returning({ name: appReference.name });
      return !!saved;
    };
    const showParams = z.object({ slug });
    const createShow = z.object({
      slug, title, year: z.coerce.number().int().min(1800).max(2200), genre: title,
      language: z.string().regex(/^[a-z]{2}$/u),
      synopsis: z.string().max(5000), synopsisEn: z.string().max(5000),
    });
    app.post("/v1/admin/shows", { ...uploadOptions, bodyLimit: mediaLimit + 32 * 1024 }, async (request, reply) => {
      const invalid = () => reply.code(422).send({ error: { code: "validation" } });
      const conflict = () => reply.code(409).send({ error: { code: "slug_unavailable" } });
      if (!Buffer.isBuffer(request.body)) return invalid();
      const form = await new Response(new Uint8Array(request.body), {
        headers: { "Content-Type": request.headers["content-type"] ?? "" },
      }).formData().catch(() => undefined);
      if (!form) return invalid();
      const parsed = createShow.safeParse(Object.fromEntries(form));
      const file = form.get("poster");
      if (!parsed.success || !file || typeof file === "string" || file.size > mediaLimit) return invalid();
      const { slug, title, year, genre, language, synopsis, synopsisEn } = parsed.data;
      if ((await db.select({ slug: shows.slug }).from(shows).where(eq(shows.slug, slug))).length) return conflict();
      const urls = await upload(Buffer.from(await file.arrayBuffer()), `shows/${slug}/poster`, [[640, 1600], [320, 800]], reply);
      if (!urls) return;
      const [poster, posterSmall] = urls;
      const [saved] = await db.insert(shows).values({ slug, title, year, genre, poster, rating: "—",
        color: "#292d3d", featuredSeason: 1, featuredEpisode: 1,
        metadata: { language, synopsis, synopsisEn, posterSmall },
      }).onConflictDoNothing().returning({ slug: shows.slug });
      return saved ? reply.code(201).send(saved) : conflict();
    });

    app.put("/v1/admin/shows/:slug/seasons/:season", {
      schema: { params: showParams.extend({ season: number }) },
    }, async (request, reply) => {
      const { slug: showSlug, season } = request.params;
      const saved = await db.transaction(async (tx) => {
        if (!(await tx.select({ slug: shows.slug }).from(shows).where(eq(shows.slug, showSlug)).for("key share")).length) return false;
        await tx.insert(seasons).values({ showSlug, number: season }).onConflictDoNothing();
        return true;
      });
      return saved ? reply.code(204).send() : notFound(reply);
    });

    app.patch("/v1/admin/shows/:slug", {
      schema: { params: showParams, body: z.object({
        title, year: z.number().int().min(1800).max(2200), genre: title,
        synopsis: z.string().max(5000), synopsisEn: z.string().max(5000),
      }) },
    }, async (request, reply) => {
      const { synopsis, synopsisEn, ...fields } = request.body;
      const [saved] = await db.update(shows).set({
        ...fields,
        metadata: sql`${shows.metadata} || ${JSON.stringify({ synopsis, synopsisEn })}::jsonb`,
      }).where(eq(shows.slug, request.params.slug)).returning();
      if (!saved) return reply.code(404).send({ error: { code: "not_found" } });
      return saved;
    });

    const episodeParams = showParams.extend({ season: number, number });
    app.put("/v1/admin/shows/:slug/seasons/:season/episodes/:number", {
      schema: { params: episodeParams, body: z.object({ title }) },
    }, async (request, reply) => {
      const { slug: showSlug, season, number } = request.params;
      const { title } = request.body;
      const saved = await db.transaction(async (tx) => {
        const [show] = await tx.select({ slug: shows.slug }).from(shows).where(eq(shows.slug, showSlug)).for("no key update");
        if (!show) return false;
        const [first] = await tx.select({ number: episodes.number }).from(episodes).where(eq(episodes.showSlug, showSlug)).limit(1);
        if (!first) await tx.update(shows).set({ featuredSeason: season, featuredEpisode: number }).where(eq(shows.slug, showSlug));
        await tx.insert(seasons).values({ showSlug, number: season }).onConflictDoNothing();
        await tx.insert(episodes).values({ showSlug, season, number, title }).onConflictDoUpdate({
          target: [episodes.showSlug, episodes.season, episodes.number], set: { title },
        });
        return true;
      });
      if (!saved) return reply.code(404).send({ error: { code: "not_found" } });
      return reply.code(204).send();
    });

    app.patch("/v1/admin/people/:id", {
      schema: { params: z.object({ id: slug }), body: z.object({ name: title,
        profile,
      }) },
    }, async (request, reply) => {
      const { name, profile } = request.body;
      const saved = await updatePerson(request.params.id, { name }, {
        birthDate: profile.birthDate ?? null, bio: profile.bio ?? null,
        sourceLabel: profile.sourceLabel ?? null, sourceUrl: profile.sourceUrl ?? null,
      });
      return saved ? reply.code(204).send() : notFound(reply);
    });

    app.put("/v1/admin/shows/:slug/poster", { ...uploadOptions, schema: { params: showParams } }, async (request, reply) => {
      const { slug } = request.params;
      if (!(await db.select({ slug: shows.slug }).from(shows).where(eq(shows.slug, slug))).length) return notFound(reply);
      const urls = await upload(request.body, `shows/${slug}/poster`, [[640, 1600], [320, 800]], reply);
      if (!urls) return;
      const [poster, posterSmall] = urls;
      const [saved] = await db.update(shows).set({ poster,
        metadata: sql`(${shows.metadata} - 'posterSourceUrl') || jsonb_build_object('posterSmall', ${posterSmall}::text)`,
      }).where(eq(shows.slug, slug)).returning({ slug: shows.slug });
      return saved ? { url: poster } : notFound(reply);
    });

    app.put("/v1/admin/shows/:slug/seasons/:season/episodes/:number/still", {
      ...uploadOptions, schema: { params: episodeParams },
    }, async (request, reply) => {
      const { slug, season, number } = request.params;
      const target = and(eq(episodes.showSlug, slug), eq(episodes.season, season), eq(episodes.number, number));
      if (!(await db.select({ number: episodes.number }).from(episodes).where(target)).length) return notFound(reply);
      const urls = await upload(request.body, `shows/${slug}/seasons/${season}/episodes/${number}`, [[1280, 720]], reply);
      if (!urls) return;
      const [still] = urls;
      const key = `${season}:${number}`;
      const saved = await db.transaction(async (tx) => {
        if (!(await tx.select({ number: episodes.number }).from(episodes).where(target).for("key share")).length) return false;
        await tx.insert(appReference).values({ name: "stills", value: { [slug]: { [key]: still } } }).onConflictDoUpdate({
          target: appReference.name,
          set: { value: sql`jsonb_set(${appReference.value}, ARRAY[${slug}::text],
            COALESCE(${appReference.value}->${slug}::text, '{}'::jsonb) || jsonb_build_object(${key}::text, ${still}::text))` },
        });
        await tx.update(appReference).set({ value: sql`${appReference.value} - ${slug + ":" + key}::text` })
          .where(eq(appReference.name, "stillSources"));
        return true;
      });
      return saved ? { url: still } : notFound(reply);
    });

    app.put("/v1/admin/people/:id/portrait", {
      ...uploadOptions, schema: { params: z.object({ id: slug }) },
    }, async (request, reply) => {
      const { id } = request.params;
      if (!(await db.select({ name: appReference.name }).from(appReference).where(personExists(id))).length) return notFound(reply);
      const urls = await upload(request.body, `people/${id}/portrait`, [[256, 320]], reply);
      if (!urls) return;
      const [portrait] = urls;
      return await updatePerson(id, {}, { portrait, portraitSourceUrl: null, portraitCredit: null, portraitLicenseUrl: null }) ? { url: portrait } : notFound(reply);
    });

    const creditKey = credit.pick({ id: true, kind: true, character: true });
    const identity = (value: z.infer<typeof creditKey>) => JSON.stringify([value.id, value.kind, value.character ?? ""]);
    type StoredCredit = z.infer<typeof credit> & { profile?: unknown };
    const updateCredits = async (showSlug: string, reply: FastifyReply,
      update: (entries: StoredCredit[]) => StoredCredit[] | undefined) => {
      const status = await db.transaction(async (tx) => {
        const [show] = await tx.select({ slug: shows.slug }).from(shows).where(eq(shows.slug, showSlug)).for("key share");
        if (!show) return 404;
        await tx.insert(appReference).values({ name: "credits", value: {} }).onConflictDoNothing();
        const [reference] = await tx.select({ value: appReference.value }).from(appReference)
          .where(eq(appReference.name, "credits")).for("update");
        const data = reference.value as Record<string, StoredCredit[]>;
        const entries = data[showSlug] ?? [];
        const changed = update(entries);
        if (!changed) return 404;
        if (changed.length > 300 || new Set(changed.map(identity)).size !== changed.length) return 409;
        const profiles = new Map(Object.values(data).flat().filter((entry) => entry.profile)
          .map(({ id, profile }) => [id, profile]));
        const body = changed.map((entry) => ({ ...entry, profile: profiles.get(entry.id) }));
        await tx.update(appReference).set({
          value: sql`jsonb_set(${appReference.value}, ARRAY[${showSlug}::text], ${JSON.stringify(body)}::jsonb)`,
        }).where(eq(appReference.name, "credits"));
        return 204;
      });
      if (status === 204) return reply.code(204).send();
      if (status === 404) return notFound(reply);
      return reply.code(409).send({ error: { code: "credit_conflict" } });
    };
    app.put("/v1/admin/shows/:slug/credits", {
      schema: { params: showParams, body: z.array(credit).max(300) },
    }, (request, reply) => updateCredits(request.params.slug, reply, () => request.body));
    app.post("/v1/admin/shows/:slug/credits", {
      schema: { params: showParams, body: credit },
    }, (request, reply) => updateCredits(request.params.slug, reply, (entries) => [...entries, request.body]));
    app.patch("/v1/admin/shows/:slug/credits", {
      schema: { params: showParams, body: z.object({ previous: creditKey, credit }) },
    }, (request, reply) => updateCredits(request.params.slug, reply, (entries) => {
      const index = entries.findIndex((entry) => identity(entry) === identity(request.body.previous));
      return index < 0 ? undefined : entries.map((entry, position) => position === index ? request.body.credit : entry);
    }));
    app.delete("/v1/admin/shows/:slug/credits", {
      schema: { params: showParams, body: creditKey },
    }, (request, reply) => updateCredits(request.params.slug, reply, (entries) => {
      const index = entries.findIndex((entry) => identity(entry) === identity(request.body));
      return index < 0 ? undefined : entries.filter((_, position) => position !== index);
    }));
  });
