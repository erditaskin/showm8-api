import { drizzle } from "drizzle-orm/postgres-js";
import postgres from "postgres";

export const connectDb = (url: string, max = 5) => {
  const sql = postgres(url, { max, idle_timeout: 30, connect_timeout: 10, connection: { statement_timeout: 10_000 } });
  return { sql, db: drizzle(sql) };
};

export const databaseUrl = () => {
  const url = process.env.DATABASE_URL;
  if (!url) throw new Error("DATABASE_URL is required");
  const parsed = new URL(url);
  if (!["postgres:", "postgresql:"].includes(parsed.protocol) || !/^\/showm8_[a-z0-9_]+$/u.test(parsed.pathname)) {
    throw new Error("Expected a PostgreSQL database named showm8_*");
  }
  return url;
};
