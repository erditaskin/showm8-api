import { errorEnvelope } from "../../core/errors.js";
import { createHash, randomBytes } from "node:crypto";
import { and, eq, gt } from "drizzle-orm";
import type { FastifyInstance, FastifyRequest } from "fastify";
import type { ZodTypeProvider } from "fastify-type-provider-zod";
import { z } from "zod";
import { accounts, appSettings, memberStates, sessions, supportedLanguages } from "../../db/schema.js";
import type { connectDb } from "../../db/client.js";
import { hashPassword, verifyPassword } from "../../core/password.js";

type Db = ReturnType<typeof connectDb>["db"];
const password = z.string().min(8).max(128);
export const localeSchema = z.enum(supportedLanguages);
const identity = z.object({ id: z.uuid(), username: z.string(), locale: localeSchema, moderator: z.boolean(), admin: z.boolean(), state: z.enum(memberStates) });
const credential = z.object({ email: z.email().max(254).transform((value) => value.toLowerCase()), password });
const cookie = "showm8_session";
const lifespan = 30 * 24 * 60 * 60;
const digest = (value: string) => createHash("sha256").update(value).digest("hex");
const cookieToken = (request: FastifyRequest) => {
  const value = request.cookies[cookie];
  return value && /^[A-Za-z0-9_-]{43}$/u.test(value) ? digest(value) : undefined;
};
const cookieOptions = (secure: boolean) => ({ httpOnly: true, secure, sameSite: "lax" as const, path: "/" });
const fields = { id: accounts.id, username: accounts.username, locale: accounts.locale, moderator: accounts.moderator, admin: accounts.admin, state: accounts.state };

export const findViewer = async (db: Db, request: FastifyRequest) => {
  const tokenHash = cookieToken(request);
  if (!tokenHash) return undefined;
  const [viewer] = await db.select(fields).from(sessions).innerJoin(accounts, eq(accounts.id, sessions.accountId))
    .where(and(eq(sessions.tokenHash, tokenHash), gt(sessions.expiresAt, new Date()))).limit(1);
  return viewer?.state === "blocked" || viewer?.state === "closed" ? undefined : viewer;
};

export const registerAccounts = (instance: FastifyInstance, db: Db, secure: boolean) => {
  const app = instance.withTypeProvider<ZodTypeProvider>();
  const rateLimit = { rateLimit: { max: 10, timeWindow: "1 minute" } };
  const insertSession = async (accountId: string) => {
    const raw = randomBytes(32).toString("base64url");
    await db.insert(sessions).values({ accountId, tokenHash: digest(raw), expiresAt: new Date(Date.now() + lifespan * 1000) });
    return raw;
  };
  app.post("/v1/accounts", {
    config: rateLimit,
    schema: { body: credential.extend({ locale: localeSchema.default("en"), username: z.string().trim().toLowerCase().regex(/^[a-z0-9_.]{3,32}$/u) }), response: { 201: identity, 409: errorEnvelope, 503: errorEnvelope } },
  }, async (request, reply) => {
    const [activation] = await db.select({ enabled: appSettings.enabled }).from(appSettings)
      .where(eq(appSettings.name, "require_email_activation"));
    if (activation?.enabled) {
      // Registration requires a working activation flow before this setting can be enabled.
      return reply.code(503).send({ error: { code: "registration_unavailable", requestId: request.id } });
    }
    const { email, username, password, locale } = request.body;
    const passwordHash = await hashPassword(password);
    const raw = randomBytes(32).toString("base64url");
    const user = await db.transaction(async (tx) => {
      const [created] = await tx.insert(accounts).values({ email, username, passwordHash, locale, state: "active" }).onConflictDoNothing().returning(fields);
      if (!created) return undefined;
      await tx.insert(sessions).values({ accountId: created.id, tokenHash: digest(raw), expiresAt: new Date(Date.now() + lifespan * 1000) });
      return created;
    });
    if (!user) return reply.code(409).send({ error: { code: "account_unavailable", requestId: request.id } });
    return reply.setCookie(cookie, raw, { ...cookieOptions(secure), maxAge: lifespan }).code(201).send(user);
  });
  app.post("/v1/session", { config: rateLimit, schema: { body: credential, response: { 200: identity, 401: errorEnvelope } } }, async (request, reply) => {
    const [record] = await db.select({ ...fields, hash: accounts.passwordHash }).from(accounts).where(eq(accounts.email, request.body.email)).limit(1);
    const matched = await verifyPassword(request.body.password, record?.hash);
    if (!matched || !record || record.state === "blocked" || record.state === "closed") return reply.code(401).send({ error: { code: "invalid_credentials", requestId: request.id } });
    const session = await insertSession(record.id);
    return reply.setCookie(cookie, session, { ...cookieOptions(secure), maxAge: lifespan }).send({ id: record.id, username: record.username, locale: record.locale, moderator: record.moderator, admin: record.admin, state: record.state });
  });
  app.get("/v1/bootstrap", {
    schema: { response: { 200: z.object({ viewer: identity.nullable(), locale: localeSchema, supportedLanguages: z.array(localeSchema) }) } },
  }, async (request, reply) => {
    reply.header("Cache-Control", "private, no-store");
    const countryHeader = (process.env.SHOWM8_COUNTRY_HEADER ?? "cf-ipcountry").toLowerCase();
    const country = request.headers[countryHeader] ?? process.env.SHOWM8_DEFAULT_COUNTRY;
    const defaultLocale = String(country).trim().toUpperCase() === "TR" ? "tr" : "en";
    const viewer = await findViewer(db, request);
    return { viewer: viewer ?? null, locale: viewer?.locale ?? defaultLocale, supportedLanguages: [...supportedLanguages] };
  });
  app.get("/v1/session", { schema: { response: { 200: identity.nullable() } } }, async (request, reply) => {
    reply.header("Cache-Control", "no-store");
    return (await findViewer(db, request)) ?? null;
  });
  app.patch("/v1/me/language", {
    schema: { body: z.object({ locale: localeSchema }), response: { 200: identity, 401: errorEnvelope } },
  }, async (request, reply) => {
    const viewer = await findViewer(db, request);
    if (!viewer) return reply.code(401).send({ error: { code: "authentication_required", requestId: request.id } });
    const [updated] = await db.update(accounts).set({ locale: request.body.locale }).where(eq(accounts.id, viewer.id)).returning(fields);
    return updated;
  });
  app.delete("/v1/session", async (request, reply) => {
    const tokenHash = cookieToken(request);
    if (tokenHash) await db.delete(sessions).where(eq(sessions.tokenHash, tokenHash));
    return reply.clearCookie(cookie, cookieOptions(secure)).code(204).send();
  });
};
