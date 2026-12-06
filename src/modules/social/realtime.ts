import type { FastifyInstance } from "fastify";
import websocket, { type WebSocket } from "@fastify/websocket";
import type { connectDb } from "../../db/client.js";
import { findViewer } from "../accounts/routes.js";

export const registerRealtime = async (app: FastifyInstance, db: ReturnType<typeof connectDb>["db"], origin: string) => {
  await app.register(websocket, { options: { maxPayload: 1024 } });
  const connections = new Map<string, Set<{ socket: WebSocket; active: () => Promise<boolean> }>>();
  const heartbeat = setInterval(() => {
    for (const group of connections.values()) {
      for (const { socket } of group) if (socket.readyState === 1) socket.ping();
    }
  }, 25_000).unref();
  app.addHook("onClose", async () => { clearInterval(heartbeat); });
  const findSession = new WeakMap<object, string>();

  app.get("/v1/realtime", {
    websocket: true,
    preValidation: async (request, reply) => {
      if (request.headers.origin !== origin) return reply.code(403).send();
      const viewer = await findViewer(db, request);
      if (!viewer) return reply.code(401).send();
      findSession.set(request, viewer.id);
    },
  }, (socket, request) => {
    const viewer = findSession.get(request);
    if (!viewer) return socket.close(1008);
    const group = connections.get(viewer) ?? new Set();
    if (group.size >= 12) return socket.close(1008);
    const connection = { socket, active: async () => Boolean(await findViewer(db, request)) };
    group.add(connection);
    connections.set(viewer, group);
    socket.on("error", () => socket.terminate());
    socket.once("close", () => {
      group.delete(connection);
      if (group.size === 0) connections.delete(viewer);
    });
    socket.send("sync");
  });

  return (ids: string[]) => {
    for (const id of new Set(ids)) {
      for (const connection of connections.get(id) ?? []) {
        void connection.active().then((active) => {
          if (!active) connection.socket.close(1008);
          else if (connection.socket.readyState === 1) connection.socket.send("sync");
        }).catch(() => connection.socket.terminate());
      }
    }
  };
};
