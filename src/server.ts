import { z } from "zod";
import { buildApp } from "./app.js";
import { connectDb, databaseUrl } from "./db/client.js";

const env = z.object({ PORT: z.coerce.number().int().min(1).max(65535).default(4000), PUBLIC_ORIGIN: z.url() }).parse(process.env);
const origin = new URL(env.PUBLIC_ORIGIN).origin;
const app = await buildApp(connectDb(databaseUrl()), origin);

const shutdown = async () => {
  try { await app.close(); }
  catch { process.exitCode = 1; }
};
process.once("SIGINT", () => { void shutdown(); });
process.once("SIGTERM", () => { void shutdown(); });

try { await app.listen({ host: "0.0.0.0", port: env.PORT }); }
catch (error) {
  app.log.error(error);
  await shutdown();
  process.exitCode = 1;
}
