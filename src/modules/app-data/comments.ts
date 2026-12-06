import { and, desc, eq, inArray, isNull, notInArray, or, type SQL } from "drizzle-orm";
import type { FastifyInstance } from "fastify";
import type { ZodTypeProvider } from "fastify-type-provider-zod";
import { z } from "zod";
import type { connectDb } from "../../db/client.js";
import { accounts, appReference, blocks, commentLikes, comments, episodes, notifications, shows, viewerPreferences } from "../../db/schema.js";
import { findViewer, localeSchema } from "../accounts/routes.js";

const parts = z.object({
  slug: z.string().regex(/^[a-z0-9-]+$/u).max(100),
  season: z.coerce.number().int().positive().optional(),
  episode: z.coerce.number().int().positive().optional(),
});
const text = z.object({ body: z.string().trim().min(1).max(4000), spoiler: z.boolean(), review: z.boolean() });
const targetKey = ({ slug, season, episode }: z.infer<typeof parts>) => season && episode ? `${slug}:${season}:${episode}` : slug;

export const registerComments = (instance: FastifyInstance, db: ReturnType<typeof connectDb>["db"], publish: (ids: string[]) => void) => {
  const app = instance.withTypeProvider<ZodTypeProvider>();
  const validShow = async (slug: string) => (await db.select({ slug: shows.slug }).from(shows).where(eq(shows.slug, slug)).limit(1)).length > 0;
  const validTarget = async ({ slug, season, episode }: z.infer<typeof parts>) => {
    if (season && episode) return (await db.select({ slug: episodes.showSlug }).from(episodes).where(and(
      eq(episodes.showSlug, slug), eq(episodes.season, season), eq(episodes.number, episode),
    )).limit(1)).length > 0;
    if (season || episode) return false;
    if (await validShow(slug)) return true;
    const [films] = await db.select({ value: appReference.value }).from(appReference).where(eq(appReference.name, "films"));
    const parsed = z.array(z.object({ slug: z.string() })).safeParse(films?.value);
    return parsed.success && parsed.data.some((film) => film.slug === slug);
  };
  app.get("/v1/comments", {
    schema: { querystring: parts.extend({ language: z.union([localeSchema, z.literal("all")]).optional() }) },
  }, async (request, reply) => {
    reply.header("Cache-Control", "private, no-store");
    const viewer = await findViewer(db, request);
    const locale = request.query.language ?? viewer?.locale ?? "en";
    const target = targetKey(request.query);
    const restrictions = viewer ? await db.select().from(blocks).where(or(eq(blocks.accountId, viewer.id), eq(blocks.blockedId, viewer.id))) : [];
    const excluded = viewer ? restrictions.map((row) => row.accountId === viewer.id ? row.blockedId : row.accountId) : [];
    const getRows = (filter: SQL | undefined, limit: number) => db
      .select({ comment: comments, username: accounts.username }).from(comments)
      .innerJoin(accounts, eq(accounts.id, comments.accountId)).where(and(
        eq(comments.target, target), filter,
        excluded.length ? notInArray(comments.accountId, excluded) : undefined,
      )).orderBy(desc(comments.createdAt), desc(comments.id)).limit(limit);
    const language = locale === "all" ? undefined : eq(comments.locale, locale);
    const roots = await getRows(and(isNull(comments.parentId), language), 100);
    const replies = roots.length ? await getRows(and(inArray(comments.parentId, roots.map(({ comment }) => comment.id)), language), 1000) : [];
    const nested = replies.length ? await getRows(and(inArray(comments.parentId, replies.map(({ comment }) => comment.id)), language), 1000) : [];
    const selected = [...roots, ...replies, ...nested];
    const likes = selected.length ? await db.select().from(commentLikes).where(inArray(commentLikes.commentId, selected.map(({ comment }) => comment.id))) : [];
    const counts = new Map<string, { count: number; liked: boolean }>();
    for (const vote of likes) {
      const tally = counts.get(vote.commentId) ?? { count: 0, liked: false };
      counts.set(vote.commentId, { count: tally.count + 1, liked: tally.liked || vote.accountId === viewer?.id });
    }
    return selected.map(({ comment, username }) => {
      const { accountId, ...publicComment } = comment;
      const tally = counts.get(comment.id);
      return { ...publicComment, author: `@${username}`, own: accountId === viewer?.id, likes: tally?.count ?? 0, liked: tally?.liked ?? false };
    });
  });
  app.post("/v1/comments", {
    config: { rateLimit: { max: 30, timeWindow: "1 minute" } },
    schema: { body: parts.extend(text.shape).extend({ parentId: z.uuid().optional(), locale: localeSchema.optional() }) },
  }, async (request, reply) => {
    const viewer = await findViewer(db, request);
    if (!viewer) return reply.code(401).send({ error: { code: "authentication_required", requestId: request.id } });
    const input = request.body;
    if (!await validTarget(input)) return reply.code(404).send({ error: { code: "target_missing", requestId: request.id } });
    const target = targetKey(input);
    const area = input.episode || await validShow(input.slug) ? "/shows" : "/films";
    const href = `${area}/${input.slug}${input.season && input.episode ? `/seasons/${input.season}/episodes/${input.episode}` : ""}#discussion-title`;
    const created = await db.transaction(async (tx) => {
      let recipient: string | undefined;
      let locale = input.locale ?? viewer.locale;
      if (input.parentId) {
        const [parent] = await tx.select().from(comments).where(and(eq(comments.id, input.parentId), eq(comments.target, target))).for("share");
        if (!parent || (input.locale && input.locale !== parent.locale)) return undefined;
        locale = parent.locale;
        recipient = parent.accountId;
        if (parent.parentId) {
          const [root] = await tx.select().from(comments).where(eq(comments.id, parent.parentId)).for("share");
          if (!root || root.parentId || root.locale !== locale) return undefined;
        }
      }
      const [row] = await tx.insert(comments).values({
        accountId: viewer.id, locale, target, parentId: input.parentId,
        body: input.body, spoiler: input.spoiler, review: !input.parentId && !input.episode && input.review,
      }).returning({ id: comments.id });
      const handles = [...new Set(Array.from(input.body.matchAll(/(?:^|\s)@([a-z0-9_.]{3,32})(?=[\s,!?;:]|$)/giu), (match) => match[1].toLowerCase()))].slice(0, 10);
      const people = handles.length ? await tx.select({ id: accounts.id }).from(accounts).where(inArray(accounts.username, handles)) : [];
      const ids = [...new Set([...people.map((person) => person.id), ...(recipient ? [recipient] : [])])].filter((id) => id !== viewer.id);
      const recipients: string[] = [];
      for (const id of ids) {
        const [restriction] = await tx.select().from(blocks).where(or(
          and(eq(blocks.accountId, viewer.id), eq(blocks.blockedId, id)), and(eq(blocks.accountId, id), eq(blocks.blockedId, viewer.id)),
        ));
        if (restriction) continue;
        const [prefs] = await tx.select({ value: viewerPreferences.value }).from(viewerPreferences)
          .where(and(eq(viewerPreferences.accountId, id), eq(viewerPreferences.name, "notification-prefs")));
        if (z.object({ notifyActivity: z.boolean() }).safeParse(prefs?.value).data?.notifyActivity === false) continue;
        recipients.push(id);
        await tx.insert(notifications).values({
          accountId: id, payload: {
            actor: viewer.username, show: input.slug, href,
            title: recipient === id ? `@${viewer.username} yorumuna yanıt verdi.` : `@${viewer.username} yorumda senden bahsetti.`,
            titleEn: recipient === id ? `@${viewer.username} replied to your comment.` : `@${viewer.username} mentioned you in a comment.`,
          },
        });
      }
      return { row, recipients };
    });
    if (!created) return reply.code(422).send({ error: { code: "invalid_parent", requestId: request.id } });
    publish(created.recipients);
    return reply.code(201).send(created.row);
  });
  const params = z.object({ id: z.uuid() });
  app.patch("/v1/comments/:id", { schema: { params, body: text } }, async (request, reply) => {
    const viewer = await findViewer(db, request);
    if (!viewer) return reply.code(401).send({ error: { code: "authentication_required", requestId: request.id } });
    const [updated] = await db.update(comments).set({ body: request.body.body, spoiler: request.body.spoiler })
      .where(and(eq(comments.id, request.params.id), eq(comments.accountId, viewer.id))).returning({ id: comments.id });
    if (!updated) return reply.code(404).send({ error: { code: "comment_missing", requestId: request.id } });
    return updated;
  });
  app.delete("/v1/comments/:id", { schema: { params } }, async (request, reply) => {
    const viewer = await findViewer(db, request);
    if (!viewer) return reply.code(401).send({ error: { code: "authentication_required", requestId: request.id } });
    await db.delete(comments).where(and(eq(comments.id, request.params.id), eq(comments.accountId, viewer.id)));
    return reply.code(204).send();
  });
  app.put("/v1/comments/:id/like", { schema: { params, body: z.object({ liked: z.boolean() }) } }, async (request, reply) => {
    const viewer = await findViewer(db, request);
    if (!viewer) return reply.code(401).send({ error: { code: "authentication_required", requestId: request.id } });
    const commentId = request.params.id;
    const exists = await db.transaction(async (tx) => {
      const [comment] = await tx.select({ id: comments.id }).from(comments).where(eq(comments.id, commentId)).for("share");
      if (!comment) return false;
      if (request.body.liked) await tx.insert(commentLikes).values({ commentId, accountId: viewer.id }).onConflictDoNothing();
      else await tx.delete(commentLikes).where(and(eq(commentLikes.commentId, commentId), eq(commentLikes.accountId, viewer.id)));
      return true;
    });
    if (!exists) return reply.code(404).send({ error: { code: "comment_missing", requestId: request.id } });
    return reply.code(204).send();
  });
};
