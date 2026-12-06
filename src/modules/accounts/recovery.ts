import { createHash, randomBytes } from "node:crypto";
import nodemailer from "nodemailer";
import { and, eq, gt } from "drizzle-orm";
import type { FastifyInstance } from "fastify";
import type { ZodTypeProvider } from "fastify-type-provider-zod";
import { z } from "zod";
import type { connectDb } from "../../db/client.js";
import { accounts, passwordResets, sessions } from "../../db/schema.js";
import { hashPassword } from "../../core/password.js";

const digest = (token: string) => createHash("sha256").update(token).digest("hex");
const rateLimit = { rateLimit: { max: 6, timeWindow: "1 minute" } };

export const registerRecovery = (instance: FastifyInstance, db: ReturnType<typeof connectDb>["db"], origin: string) => {
  const app = instance.withTypeProvider<ZodTypeProvider>();
  const smtp = process.env.SHOWM8_SMTP_URL;
  const sender = process.env.SHOWM8_MAIL_FROM;
  const mail = smtp && sender ? nodemailer.createTransport(smtp) : undefined;
  app.post("/v1/password-resets", {
    config: rateLimit,
    schema: { body: z.object({ email: z.email().max(254).transform((value) => value.toLowerCase()) }) },
  }, async (request, reply) => {
    if (!mail) return reply.code(503).send({ error: { code: "recovery_unavailable", requestId: request.id } });
    const { email } = request.body;
    const logger = request.log;
    void (async () => {
      const [account] = await db.select({ id: accounts.id, locale: accounts.locale }).from(accounts).where(eq(accounts.email, email));
      if (!account) return;
      const token = randomBytes(32).toString("base64url");
      const record = { tokenHash: digest(token), expiresAt: new Date(Date.now() + 30 * 60_000) };
      await db.insert(passwordResets).values({ accountId: account.id, ...record })
        .onConflictDoUpdate({ target: passwordResets.accountId, set: record });
      const url = new URL("/reset-password", origin);
      url.searchParams.set("token", token);
      await mail.sendMail({
        from: sender, to: email,
        subject: account.locale === "tr" ? "Showm8 şifre sıfırlama" : "Reset your Showm8 password",
        text: account.locale === "tr" ? `Şifreni 30 dakika içinde bu bağlantıdan sıfırla.\n${url}` : `Use this link within 30 minutes to reset your password.\n${url}`,
      });
    })().catch(() => logger.error("Password reset delivery failed"));
    return reply.code(202).send();
  });
  app.post("/v1/password-resets/confirm", {
    config: rateLimit,
    schema: { body: z.object({ token: z.string().regex(/^[A-Za-z0-9_-]{43}$/u), password: z.string().min(8).max(128) }) },
  }, async (request, reply) => {
    const match = and(eq(passwordResets.tokenHash, digest(request.body.token)), gt(passwordResets.expiresAt, new Date()));
    const passwordHash = await hashPassword(request.body.password);
    const used = await db.transaction(async (tx) => {
      const [row] = await tx.delete(passwordResets).where(match).returning({ accountId: passwordResets.accountId });
      if (!row) return false;
      await tx.update(accounts).set({ passwordHash }).where(eq(accounts.id, row.accountId));
      await tx.delete(sessions).where(eq(sessions.accountId, row.accountId));
      return true;
    });
    if (!used) return reply.code(422).send({ error: { code: "invalid_reset_token", requestId: request.id } });
    return reply.code(204).send();
  });
};
