import { registerAdmin } from "./modules/admin/routes.js";
import { registerRecovery } from "./modules/accounts/recovery.js";
import { registerModeration } from "./modules/app-data/moderation.js";
import { registerNotifications } from "./modules/app-data/notifications.js";
import { registerSocial } from "./modules/social/routes.js";
import { registerRealtime } from "./modules/social/realtime.js";
import { registerAppData } from "./modules/app-data/routes.js";
import { registerComments } from "./modules/app-data/comments.js";
import Fastify from "fastify";
import cookie from "@fastify/cookie";
import helmet from "@fastify/helmet";
import rateLimit from "@fastify/rate-limit";
import swagger from "@fastify/swagger";
import { serializerCompiler, validatorCompiler, jsonSchemaTransform } from "fastify-type-provider-zod";
import { z } from "zod";
import { connectDb } from "./db/client.js";
import { findViewer, registerAccounts } from "./modules/accounts/routes.js";
import { registerCatalog } from "./modules/catalog/routes.js";

export const buildApp = async (connection: ReturnType<typeof connectDb>, origin: string) => {
  const app = Fastify({
    trustProxy: process.env.SHOWM8_TRUST_PROXY === "1" ? (_address: string, hop: number) => hop === 0 : false,
    bodyLimit: 64 * 1024,
    logger: { redact: ["req.headers.cookie", "req.headers.authorization", "res.headers.set-cookie", "req.body.password", "req.body.email", "req.body.token"] },
  });
  app.setValidatorCompiler(validatorCompiler);
  app.setSerializerCompiler(serializerCompiler);
  await app.register(cookie);
  await app.register(helmet);
  await app.register(rateLimit, { global: false });
  await app.register(swagger, { openapi: { info: { title: "Showm8 API", version: "1.0.0" } }, transform: jsonSchemaTransform });
  app.addHook("onRequest", async (request, reply) => {
    reply.header("x-request-id", request.id);
    if (!["GET", "HEAD", "OPTIONS"].includes(request.method) && request.headers.origin !== origin) {
      return reply.code(403).send({ error: { code: "origin_rejected", requestId: request.id } });
    }
  });
  app.addHook("preHandler", async (request, reply) => {
    if (["GET", "HEAD", "OPTIONS"].includes(request.method) || !/^\/v1\/(?:comments|messages|members)(?:\/|$)/u.test(request.url)) return;
    const viewer = await findViewer(connection.db, request);
    if (viewer?.state === "limited") return reply.code(403).send({ error: { code: "account_limited", requestId: request.id } });
  });
  app.setErrorHandler((error, request, reply) => {
    const meta = typeof error === "object" && error !== null ? error : {};
    const validation = "validation" in meta && Boolean(meta.validation);
    const supplied = "statusCode" in meta ? meta.statusCode : undefined;
    const status = validation ? 422 : supplied === 429 ? 429 : supplied === 400 || supplied === 413 || supplied === 415 ? supplied : 500;
    if (status === 500) request.log.error({ type: error instanceof Error ? error.name : typeof error }, "request failed");
    reply.code(status).send({ error: { code: status === 422 ? "validation" : status === 429 ? "rate_limited" : status === 413 ? "payload_too_large" : status === 415 ? "unsupported_media_type" : status === 400 ? "bad_request" : "internal", requestId: request.id } });
  });
  const publish = await registerRealtime(app, connection.db, origin);
  app.get("/health", { schema: { response: { 200: z.object({ status: z.literal("ok") }) } } }, async () => ({ status: "ok" }));
  app.get("/ready", async (_, reply) => {
    try {
      await connection.sql`select 1 from shows limit 1`;
      return { status: "ready" };
    } catch {
      return reply.code(503).send({ status: "unavailable" });
    }
  });
  registerAccounts(app, connection.db, new URL(origin).protocol === "https:");
  registerRecovery(app, connection.db, origin);
  registerCatalog(app, connection.db);
  await registerAdmin(app, connection.db);
  registerAppData(app, connection.db);
  registerComments(app, connection.db, publish);
  registerSocial(app, connection.db, publish);
  registerModeration(app, connection.db);
  registerNotifications(app, connection.db);
  app.get("/openapi.json", async () => app.swagger());
  app.addHook("onClose", async () => { await connection.sql.end({ timeout: 5 }); });
  return app;
};
