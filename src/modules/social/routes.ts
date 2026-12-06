import { and, asc, desc, eq, inArray, isNull, ne, or, sql } from "drizzle-orm";
import type { FastifyInstance } from "fastify";
import type { ZodTypeProvider } from "fastify-type-provider-zod";
import { z } from "zod";
import type { connectDb } from "../../db/client.js";
import { accounts, appReference, blocks, comments, friendships, messages, notifications, viewerPreferences } from "../../db/schema.js";
import { findViewer } from "../accounts/routes.js";

type Db = ReturnType<typeof connectDb>["db"];
const participant = z.object({ username: z.string().regex(/^[a-z0-9_.]{3,32}$/u) });
const publicProfile = z.object({
  photo: z.string().max(1_400_000).regex(/^data:image\/(?:jpeg|png|webp);base64,[a-z0-9+/=]+$/iu).optional(),
  name: z.string().max(60).optional(),
  shareName: z.boolean().optional(),
  bio: z.string().max(240).optional(),
  profile: z.enum(["public", "private"]).optional(),
});
const pair = (left: string, right: string) => [left, right].sort() as [string, string];
const between = (left: string, right: string) => {
  const [first, second] = pair(left, right);
  return and(eq(friendships.firstId, first), eq(friendships.secondId, second));
};
const blocked = (left: string, right: string) => or(
  and(eq(blocks.accountId, left), eq(blocks.blockedId, right)),
  and(eq(blocks.accountId, right), eq(blocks.blockedId, left)),
);
const chatBetween = (left: string, right: string) => or(
  and(eq(messages.senderId, left), eq(messages.recipientId, right)),
  and(eq(messages.senderId, right), eq(messages.recipientId, left)),
);

export const registerSocial = (instance: FastifyInstance, db: Db, publish: (ids: string[]) => void) => {
  const app = instance.withTypeProvider<ZodTypeProvider>();
  const memberFor = async (username: string, self: string) => {
    const [member] = await db.select({ id: accounts.id }).from(accounts)
      .where(and(eq(accounts.username, username), ne(accounts.id, self), sql`${accounts.state} not in ('blocked', 'closed')`)).limit(1);
    return member;
  };
  const mayChat = async (db: Pick<Db, "select">, self: string, other: string) => {
    const [relation] = await db.select().from(friendships).where(between(self, other));
    if (!relation?.accepted) return false;
    return (await db.select().from(blocks).where(blocked(self, other))).length === 0;
  };
  const lockPair = (tx: Pick<Db, "execute">, self: string, other: string) =>
    tx.execute(sql`select pg_advisory_xact_lock(hashtextextended(${pair(self, other).join(":")}, 0))`);

  app.get("/v1/members", { schema: { querystring: participant.partial() } }, async (request, reply) => {
    reply.header("Cache-Control", "private, no-store");
    const viewer = await findViewer(db, request);
    const [fixture] = await db.select({ value: appReference.value }).from(appReference).where(eq(appReference.name, "people"));
    const aliases = z.array(z.object({ id: z.string(), name: z.string() })).safeParse(fixture?.value).data ?? [];
    const seedName = aliases.find((item) => item.id === request.query.username)?.name;
    const records = await db.select({ id: accounts.id, username: accounts.username }).from(accounts)
      .where(and(sql`${accounts.username} not like 'seed.%'`, sql`${accounts.state} not in ('blocked', 'closed')`, request.query.username ? inArray(accounts.username, [request.query.username, ...(seedName ? [seedName] : [])]) : viewer ? ne(accounts.id, viewer.id) : undefined))
      .orderBy(asc(accounts.username)).limit(200);
    if (request.query.username) records.sort((left, right) => Number(right.username === request.query.username) - Number(left.username === request.query.username));
    const ids = records.map((row) => row.id);
    const [relations, restrictions, profiles] = await Promise.all([
      viewer ? db.select().from(friendships).where(or(eq(friendships.firstId, viewer.id), eq(friendships.secondId, viewer.id))) : [],
      viewer ? db.select().from(blocks).where(or(eq(blocks.accountId, viewer.id), eq(blocks.blockedId, viewer.id))) : [],
      ids.length ? db.select().from(viewerPreferences).where(and(eq(viewerPreferences.name, "profile"), inArray(viewerPreferences.accountId, ids))) : [],
    ]);
    return records.flatMap(({ id, username }) => {
      const blockedBy = restrictions.some((row) => row.accountId === id && row.blockedId === viewer?.id);
      const blockedByMe = restrictions.some((row) => row.accountId === viewer?.id && row.blockedId === id);
      if (blockedBy && !blockedByMe) return [];
      const relation = relations.find((row) => row.firstId === id || row.secondId === id);
      const state = blockedByMe ? "blocked" : relation?.accepted ? "friend" : relation ? relation.requesterId === viewer?.id ? "outgoing" : "incoming" : undefined;
      const profile = publicProfile.safeParse(profiles.find((row) => row.accountId === id)?.value).data;
      const visible = !blockedByMe && profile?.profile !== "private";
      return [{
        id: username, alias: aliases.find((item) => item.name === username)?.id, name: username, handle: `@${username}`, initials: username.slice(0, 2).toUpperCase(), tone: "lavender",
        bio: visible ? profile?.bio ?? "" : "", photo: visible ? profile?.photo : undefined,
        fullName: request.query.username && visible && profile?.shareName ? profile.name ?? "" : "", shareName: Boolean(request.query.username && visible && profile?.shareName), state,
      }];
    });
  });

  app.get("/v1/members/:username/activity", { schema: { params: participant } }, async (request, reply) => {
    reply.header("Cache-Control", "private, no-store");
    const viewer = await findViewer(db, request);
    const [member] = await db.select({ id: accounts.id }).from(accounts).where(eq(accounts.username, request.params.username));
    if (!member) return reply.code(404).send({ error: { code: "member_missing", requestId: request.id } });
    const [profile] = await db.select({ value: viewerPreferences.value }).from(viewerPreferences)
      .where(and(eq(viewerPreferences.accountId, member.id), eq(viewerPreferences.name, "profile")));
    const preferences = publicProfile.extend({ activity: z.enum(["public", "friendsVisibility", "private"]).optional() }).safeParse(profile?.value).data;
    const own = viewer?.id === member.id;
    const allowed = own || (preferences?.profile !== "private" && (preferences?.activity === "public"
      ? !viewer || !(await db.select().from(blocks).where(blocked(viewer.id, member.id))).length
      : preferences?.activity === "friendsVisibility" && !!viewer && await mayChat(db, viewer.id, member.id)));
    if (!allowed) return { visible: false, entries: [] };
    const [[activity], authored, [lists]] = await Promise.all([
      db.select({ value: viewerPreferences.value }).from(viewerPreferences)
        .where(and(eq(viewerPreferences.accountId, member.id), eq(viewerPreferences.name, "profile-activity"))),
      db.select().from(comments).where(eq(comments.accountId, member.id)).orderBy(desc(comments.createdAt)).limit(100),
      db.select({ value: viewerPreferences.value }).from(viewerPreferences)
        .where(and(eq(viewerPreferences.accountId, member.id), eq(viewerPreferences.name, "lists"))),
    ]);
    const socialEntries = authored.map((row) => {
      const [slug, season, episode] = row.target.split(":");
      return { id: row.id, kind: "comment", target: { slug, season: season ? Number(season) : undefined, episode: episode ? Number(episode) : undefined },
        date: row.createdAt, body: row.body, spoiler: row.spoiler, review: row.review };
    });
    const publicLists = z.array(z.object({ name: z.string(), shows: z.array(z.string()), visibility: z.enum(["public", "private"]) })).safeParse(lists?.value).data ?? [];
    return {
      visible: true,
      entries: [...socialEntries, ...(z.array(z.json()).safeParse(activity?.value).data ?? [])],
      lists: publicLists.filter((item) => item.visibility === "public").map(({ name, shows }) => ({ title: name, slugs: shows })),
    };
  });

  app.put("/v1/members/:username/relationship", {
    schema: { params: participant, body: z.object({ state: z.enum(["outgoing", "friend", "blocked", "none"]) }) },
  }, async (request, reply) => {
    const viewer = await findViewer(db, request);
    if (!viewer) return reply.code(401).send({ error: { code: "authentication_required", requestId: request.id } });
    const member = await memberFor(request.params.username, viewer.id);
    if (!member) return reply.code(404).send({ error: { code: "member_missing", requestId: request.id } });
    const { state } = request.body;
    const updated = await db.transaction(async (tx) => {
      await lockPair(tx, viewer.id, member.id);
      const relationKey = between(viewer.id, member.id);
      if (state === "blocked" || state === "none") {
        await tx.delete(friendships).where(relationKey);
        if (state === "blocked") await tx.insert(blocks).values({ accountId: viewer.id, blockedId: member.id }).onConflictDoNothing();
        else await tx.delete(blocks).where(and(eq(blocks.accountId, viewer.id), eq(blocks.blockedId, member.id)));
        return true;
      }
      if ((await tx.select().from(blocks).where(blocked(viewer.id, member.id))).length) return false;
      if (state === "friend") {
        const rows = await tx.update(friendships).set({ accepted: true }).where(and(relationKey, eq(friendships.requesterId, member.id))).returning();
        return rows.length > 0;
      }
      const [firstId, secondId] = pair(viewer.id, member.id);
      const [created] = await tx.insert(friendships).values({ firstId, secondId, requesterId: viewer.id }).onConflictDoNothing().returning();
      if (created) await tx.insert(notifications).values({
        accountId: member.id, payload: {
          actor: viewer.username, title: `@${viewer.username} arkadaşlık isteği gönderdi.`,
          titleEn: `@${viewer.username} sent you a friend request.`, href: "/friends?section=requests",
        },
      });
      return true;
    });
    if (!updated) return reply.code(409).send({ error: { code: "relationship_unavailable", requestId: request.id } });
    publish([viewer.id, member.id]);
    return reply.code(204).send();
  });

  app.get("/v1/messages/:username", { schema: { params: participant } }, async (request, reply) => {
    reply.header("Cache-Control", "private, no-store");
    const viewer = await findViewer(db, request);
    if (!viewer) return reply.code(401).send({ error: { code: "authentication_required", requestId: request.id } });
    const member = await memberFor(request.params.username, viewer.id);
    if (!member || !await mayChat(db, viewer.id, member.id)) return reply.code(403).send({ error: { code: "chat_unavailable", requestId: request.id } });
    const rows = await db.select().from(messages).where(chatBetween(viewer.id, member.id)).orderBy(desc(messages.createdAt), desc(messages.id)).limit(200);
    return rows.reverse().map((row) => ({ id: row.id, body: row.body, from: row.senderId === viewer.id ? "me" : "member", at: row.createdAt, readAt: row.readAt }));
  });

  app.post("/v1/messages/:username", {
    config: { rateLimit: { max: 60, timeWindow: "1 minute" } },
    schema: { params: participant, body: z.object({ id: z.uuid(), body: z.string().trim().min(1).max(500) }) },
  }, async (request, reply) => {
    const viewer = await findViewer(db, request);
    if (!viewer) return reply.code(401).send({ error: { code: "authentication_required", requestId: request.id } });
    const member = await memberFor(request.params.username, viewer.id);
    if (!member) return reply.code(403).send({ error: { code: "chat_unavailable", requestId: request.id } });
    const outcome = await db.transaction(async (tx) => {
      await lockPair(tx, viewer.id, member.id);
      if (!await mayChat(tx, viewer.id, member.id)) return 403;
      const [record] = await tx.insert(messages).values({ id: request.body.id, body: request.body.body, senderId: viewer.id, recipientId: member.id }).onConflictDoNothing().returning({ id: messages.id });
      if (record) {
        const [preferences] = await tx.select({ value: viewerPreferences.value }).from(viewerPreferences)
          .where(and(eq(viewerPreferences.accountId, member.id), eq(viewerPreferences.name, "notification-prefs")));
        if (z.object({ notifyMessages: z.boolean() }).safeParse(preferences?.value).data?.notifyMessages !== false) {
          await tx.insert(notifications).values({
            accountId: member.id, payload: {
              actor: viewer.username, title: `@${viewer.username} mesaj gönderdi.`,
              titleEn: `@${viewer.username} sent you a message.`, href: `/messages?member=${viewer.username}`,
            },
          });
        }
        return 201;
      }
      const [existing] = await tx.select().from(messages).where(and(eq(messages.id, request.body.id), eq(messages.senderId, viewer.id), eq(messages.recipientId, member.id)));
      return existing?.body === request.body.body ? 200 : 409;
    });
    if (outcome >= 400) return reply.code(outcome).send({ error: { code: "chat_unavailable", requestId: request.id } });
    if (outcome === 201) publish([viewer.id, member.id]);
    return reply.code(outcome).send({ id: request.body.id });
  });

  app.put("/v1/messages/:username/read", {
    schema: { params: participant, body: z.object({ through: z.uuid() }) },
  }, async (request, reply) => {
    const viewer = await findViewer(db, request);
    if (!viewer) return reply.code(401).send({ error: { code: "authentication_required", requestId: request.id } });
    const member = await memberFor(request.params.username, viewer.id);
    if (!member) return reply.code(403).send({ error: { code: "chat_unavailable", requestId: request.id } });
    const updated = await db.transaction(async (tx) => {
      await lockPair(tx, viewer.id, member.id);
      if (!await mayChat(tx, viewer.id, member.id)) return null;
      const checkpoint = tx.select({ at: messages.createdAt }).from(messages).where(and(
        eq(messages.id, request.body.through), eq(messages.senderId, member.id), eq(messages.recipientId, viewer.id),
      ));
      return tx.update(messages).set({ readAt: new Date() }).where(and(
        eq(messages.senderId, member.id), eq(messages.recipientId, viewer.id), isNull(messages.readAt),
        sql`${messages.createdAt} <= (${checkpoint})`,
      )).returning({ id: messages.id });
    });
    if (!updated) return reply.code(403).send({ error: { code: "chat_unavailable", requestId: request.id } });
    if (updated.length) publish([viewer.id, member.id]);
    return reply.code(204).send();
  });
};
