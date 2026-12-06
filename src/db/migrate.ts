import { migrate } from "drizzle-orm/postgres-js/migrator";
import { connectDb, databaseUrl } from "./client.js";

const { sql, db } = connectDb(databaseUrl(), 1);
try {
  await migrate(db, { migrationsFolder: "./migrations" });
  console.info("Showm8 migrations applied");
} finally {
  await sql.end({ timeout: 5 });
}
