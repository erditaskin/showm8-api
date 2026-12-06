import { desc, eq } from "drizzle-orm";
import type { FastifyInstance } from "fastify";
import type { connectDb } from "../../db/client.js";
import { notifications } from "../../db/schema.js";
import { findViewer } from "../accounts/routes.js";

export const registerNotifications = (app: FastifyInstance, db: ReturnType<typeof connectDb>["db"]) => {
  app.get("/v1/me/notifications", async (request, reply) => {
    reply.header("Cache-Control", "private, no-store");
    const viewer = await findViewer(db, request);
    if (!viewer) return reply.code(401).send({ error: { code: "authentication_required", requestId: request.id } });
    const rows = await db.select().from(notifications).where(eq(notifications.accountId, viewer.id))
      .orderBy(desc(notifications.createdAt)).limit(100);
    return rows.map((row) => ({ id: row.id, at: row.createdAt, ...row.payload }));
  });
};
