import { and, asc, desc, eq, ne, sql } from "drizzle-orm";
import type { FastifyInstance } from "fastify";
import type { ZodTypeProvider } from "fastify-type-provider-zod";
import { z } from "zod";
import type { connectDb } from "../../db/client.js";
import { accounts, comments, corrections, memberStates, reports, sessions, shows } from "../../db/schema.js";
import { findViewer } from "../accounts/routes.js";

const statuses = ["pending", "reviewing", "approved", "rejected", "info"] as const;
const draft = z.object({
  show: z.string().max(100),
  kind: z.enum(["show", "season", "episode", "artwork", "other"]),
  current: z.string().max(4000),
  proposed: z.string().trim().min(1).max(4000),
  description: z.string().trim().min(1).max(4000),
  evidence: z.string().max(2000),
});
const params = z.object({ id: z.uuid() });

export const registerModeration = (instance: FastifyInstance, db: ReturnType<typeof connectDb>["db"]) => {
  const app = instance.withTypeProvider<ZodTypeProvider>();
  const correctionWire = ({ id, status, content }: typeof corrections.$inferSelect) => ({ id, status, ...content });
  app.get("/v1/me/corrections", async (request, reply) => {
    reply.header("Cache-Control", "private, no-store");
    const viewer = await findViewer(db, request);
    if (!viewer) return reply.code(401).send({ error: { code: "authentication_required", requestId: request.id } });
    return (await db.select().from(corrections).where(eq(corrections.accountId, viewer.id)).orderBy(desc(corrections.createdAt)).limit(100)).map(correctionWire);
  });
  app.post("/v1/me/corrections", { schema: { body: draft } }, async (request, reply) => {
    const viewer = await findViewer(db, request);
    if (!viewer) return reply.code(401).send({ error: { code: "authentication_required", requestId: request.id } });
    const [show] = await db.select({ slug: shows.slug }).from(shows).where(eq(shows.slug, request.body.show));
    if (!show) return reply.code(422).send({ error: { code: "target_missing", requestId: request.id } });
    const [created] = await db.insert(corrections).values({ accountId: viewer.id, content: request.body }).returning();
    return reply.code(201).send(correctionWire(created));
  });
  app.post("/v1/comments/:id/report", {
    schema: { params, body: z.object({ reason: z.string().trim().min(1).max(300) }) },
    config: { rateLimit: { max: 10, timeWindow: "1 minute" } },
  }, async (request, reply) => {
    const viewer = await findViewer(db, request);
    if (!viewer) return reply.code(401).send({ error: { code: "authentication_required", requestId: request.id } });
    const [comment] = await db.select({ accountId: comments.accountId, username: accounts.username }).from(comments)
      .innerJoin(accounts, eq(accounts.id, comments.accountId)).where(eq(comments.id, request.params.id));
    if (!comment || comment.accountId === viewer.id) return reply.code(404).send({ error: { code: "comment_missing", requestId: request.id } });
    await db.insert(reports).values({ accountId: viewer.id, commentId: request.params.id, reason: request.body.reason, subject: `@${comment.username}` });
    return reply.code(204).send();
  });
  app.get("/v1/moderation", async (request, reply) => {
    const viewer = await findViewer(db, request);
    if (!viewer?.moderator) return reply.code(403).send({ error: { code: "moderation_required", requestId: request.id } });
    reply.header("Cache-Control", "private, no-store");
    const [items, flags, members] = await Promise.all([
      db.select().from(corrections).orderBy(desc(corrections.createdAt)).limit(100),
      db.select({ id: reports.id, subject: reports.subject, reason: reports.reason, resolved: reports.resolved }).from(reports).limit(100),
      db.select({ id: accounts.id, username: accounts.username, state: accounts.state }).from(accounts)
        .where(and(eq(accounts.moderator, false), sql`${accounts.username} not like 'seed.%'`)).orderBy(asc(accounts.username)).limit(100),
    ]);
    return { corrections: items.map(correctionWire), reports: flags, members };
  });
  app.patch("/v1/moderation/corrections/:id", { schema: { params, body: z.object({ status: z.enum(statuses) }) } }, async (request, reply) => {
    const viewer = await findViewer(db, request);
    if (!viewer?.moderator) return reply.code(403).send({ error: { code: "moderation_required", requestId: request.id } });
    const [saved] = await db.update(corrections).set({ status: request.body.status }).where(eq(corrections.id, request.params.id)).returning();
    if (!saved) return reply.code(404).send({ error: { code: "correction_missing", requestId: request.id } });
    return correctionWire(saved);
  });
  app.patch("/v1/moderation/reports/:id", { schema: { params, body: z.object({ resolved: z.boolean() }) } }, async (request, reply) => {
    const viewer = await findViewer(db, request);
    if (!viewer?.moderator) return reply.code(403).send({ error: { code: "moderation_required", requestId: request.id } });
    const [saved] = await db.update(reports).set({ resolved: request.body.resolved }).where(eq(reports.id, request.params.id)).returning({ id: reports.id });
    if (!saved) return reply.code(404).send({ error: { code: "report_missing", requestId: request.id } });
    return reply.code(204).send();
  });
  app.patch("/v1/moderation/members/:id", { schema: { params, body: z.object({ state: z.enum(memberStates) }) } }, async (request, reply) => {
    const viewer = await findViewer(db, request);
    if (!viewer?.moderator) return reply.code(403).send({ error: { code: "moderation_required", requestId: request.id } });
    const { state } = request.body;
    const saved = await db.transaction(async (tx) => {
      const [member] = await tx.update(accounts).set({ state }).where(and(eq(accounts.id, request.params.id), ne(accounts.id, viewer.id), eq(accounts.moderator, false)))
        .returning({ id: accounts.id });
      if (member && (state === "blocked" || state === "closed")) await tx.delete(sessions).where(eq(sessions.accountId, member.id));
      return member;
    });
    if (!saved) return reply.code(404).send({ error: { code: "member_missing", requestId: request.id } });
    return reply.code(204).send();
  });

};
