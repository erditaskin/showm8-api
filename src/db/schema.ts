import { sql } from "drizzle-orm";
import { type AnyPgColumn, boolean, foreignKey, index, integer, jsonb, pgEnum, pgTable, primaryKey, text, timestamp, uniqueIndex, uuid } from "drizzle-orm/pg-core";

export const supportedLanguages = ["tr", "en"] as const;
export const language = pgEnum("supported_language", supportedLanguages);

export const memberStates = ["active", "limited", "blocked", "closed"] as const;
export const memberState = pgEnum("member_state", memberStates);

export const accounts = pgTable("accounts", {
  id: uuid().primaryKey().defaultRandom(),
  email: text().notNull().unique(),
  username: text().notNull().unique(),
  locale: language().notNull().default("en"),
  admin: boolean().notNull().default(false),
  moderator: boolean().notNull().default(false),
  state: memberState().notNull().default("active"),
  passwordHash: text("password_hash").notNull(),
  createdAt: timestamp("created_at", { withTimezone: true }).notNull().defaultNow(),
});

export const sessions = pgTable("sessions", {
  tokenHash: text("token_hash").primaryKey(),
  accountId: uuid("account_id").notNull().references(() => accounts.id, { onDelete: "cascade" }),
  expiresAt: timestamp("expires_at", { withTimezone: true }).notNull(),
});

export const shows = pgTable("shows", {
  slug: text().primaryKey(),
  title: text().notNull(),
  year: integer().notNull(),
  genre: text().notNull(),
  rating: text().notNull(),
  poster: text().notNull(),
  color: text().notNull(),
  featuredSeason: integer("featured_season").notNull(),
  featuredEpisode: integer("featured_episode").notNull(),
  metadata: jsonb().$type<{ synopsis?: string; synopsisEn?: string; posterSmall?: string; genre?: string; country?: string; status?: string; collection?: string; language?: string }>().notNull(),
}, (table) => [uniqueIndex("shows_tvmaze_id_unique").on(sql`substring(${table.metadata}->>'sourceUrl' from '^https://www\\.tvmaze\\.com/shows/([0-9]+)')`)]);

export const seasons = pgTable("seasons", {
  showSlug: text("show_slug").notNull().references(() => shows.slug, { onDelete: "cascade" }),
  number: integer().notNull(),
}, (table) => [primaryKey({ columns: [table.showSlug, table.number] })]);

export const episodes = pgTable("episodes", {
  showSlug: text("show_slug").notNull().references(() => shows.slug, { onDelete: "cascade" }),
  season: integer().notNull(),
  number: integer().notNull(),
  title: text().notNull(),
}, (table) => [
  primaryKey({ columns: [table.showSlug, table.season, table.number] }),
  foreignKey({ columns: [table.showSlug, table.season], foreignColumns: [seasons.showSlug, seasons.number] }).onDelete("cascade"),
]);

export const catalogPeople = pgTable("catalog_people", {
  id: text().primaryKey(),
  name: text().notNull(),
  profile: jsonb().notNull(),
});

export const catalogPersonAliases = pgTable("catalog_person_aliases", {
  alias: text().primaryKey(),
  personId: text("person_id").notNull().references(() => catalogPeople.id, { onDelete: "cascade" }),
});

export const catalogIdentityLinks = pgTable("catalog_identity_links", {
  alias: text().primaryKey(),
  personId: text("person_id").notNull(),
  source: text().notNull(),
});

export const catalogCredits = pgTable("catalog_credits", {
  showSlug: text("show_slug").notNull().references(() => shows.slug, { onDelete: "cascade" }),
  personId: text("person_id").notNull().references(() => catalogPeople.id, { onDelete: "cascade" }),
  kind: text().notNull(),
  character: text().notNull().default(""),
  source: text(),
  position: integer().notNull(),
}, (table) => [
  primaryKey({ columns: [table.showSlug, table.personId, table.kind, table.character] }),
  index("catalog_credits_person_idx").on(table.personId, table.showSlug),
]);

export const appSettings = pgTable("app_settings", {
  name: text().primaryKey(),
  enabled: boolean().notNull().default(false),
});

export const appReference = pgTable("app_reference", {
  name: text().primaryKey(),
  value: jsonb().notNull(),
});

export const viewerPreferences = pgTable("viewer_preferences", {
  accountId: uuid("account_id").notNull().references(() => accounts.id, { onDelete: "cascade" }),
  name: text().notNull(),
  value: jsonb().notNull(),
  revision: integer().notNull().default(1),
}, (table) => [primaryKey({ columns: [table.accountId, table.name] })]);

export const comments = pgTable("comments", {
  id: uuid().primaryKey().defaultRandom(),
  accountId: uuid("account_id").notNull().references(() => accounts.id, { onDelete: "cascade" }),
  target: text().notNull(),
  parentId: uuid("parent_id").references((): AnyPgColumn => comments.id, { onDelete: "cascade" }),
  locale: language().notNull(),
  body: text().notNull(),
  spoiler: boolean().notNull().default(false),
  review: boolean().notNull().default(false),
  createdAt: timestamp("created_at", { withTimezone: true }).notNull().defaultNow(),
}, (table) => [index("comments_target_date").on(table.target, table.createdAt)]);

export const commentLikes = pgTable("comment_likes", {
  commentId: uuid("comment_id").notNull().references(() => comments.id, { onDelete: "cascade" }),
  accountId: uuid("account_id").notNull().references(() => accounts.id, { onDelete: "cascade" }),
}, (table) => [primaryKey({ columns: [table.commentId, table.accountId] })]);

export const friendships = pgTable("friendships", {
  firstId: uuid("first_id").notNull().references(() => accounts.id, { onDelete: "cascade" }),
  secondId: uuid("second_id").notNull().references(() => accounts.id, { onDelete: "cascade" }),
  requesterId: uuid("requester_id").notNull().references(() => accounts.id, { onDelete: "cascade" }),
  accepted: boolean().notNull().default(false),
}, (table) => [primaryKey({ columns: [table.firstId, table.secondId] })]);

export const blocks = pgTable("blocks", {
  accountId: uuid("account_id").notNull().references(() => accounts.id, { onDelete: "cascade" }),
  blockedId: uuid("blocked_id").notNull().references(() => accounts.id, { onDelete: "cascade" }),
}, (table) => [primaryKey({ columns: [table.accountId, table.blockedId] })]);

export const messages = pgTable("messages", {
  id: uuid().primaryKey().defaultRandom(),
  senderId: uuid("sender_id").notNull().references(() => accounts.id, { onDelete: "cascade" }),
  recipientId: uuid("recipient_id").notNull().references(() => accounts.id, { onDelete: "cascade" }),
  body: text().notNull(),
  createdAt: timestamp("created_at", { withTimezone: true }).notNull().defaultNow(),
  readAt: timestamp("read_at", { withTimezone: true }),
}, (table) => [index("messages_participants_date").on(table.senderId, table.recipientId, table.createdAt)]);

export const notifications = pgTable("notifications", {
  id: uuid().primaryKey().defaultRandom(),
  accountId: uuid("account_id").notNull().references(() => accounts.id, { onDelete: "cascade" }),
  createdAt: timestamp("created_at", { withTimezone: true }).notNull().defaultNow(),
  payload: jsonb().$type<{
    title: string; titleEn: string; href: string; actor?: string; show?: string;
  }>().notNull(),
}, (table) => [index("notifications_account_date").on(table.accountId, table.createdAt)]);

export const corrections = pgTable("corrections", {
  id: uuid().primaryKey().defaultRandom(),
  accountId: uuid("account_id").notNull().references(() => accounts.id, { onDelete: "cascade" }),
  status: text().notNull().default("pending"),
  content: jsonb().$type<{ show: string; kind: string; current: string; proposed: string; description: string; evidence: string }>().notNull(),
  createdAt: timestamp("created_at", { withTimezone: true }).notNull().defaultNow(),
});

export const reports = pgTable("reports", {
  id: uuid().primaryKey().defaultRandom(),
  accountId: uuid("account_id").notNull().references(() => accounts.id, { onDelete: "cascade" }),
  commentId: uuid("comment_id").references(() => comments.id, { onDelete: "set null" }),
  subject: text().notNull(),
  reason: text().notNull(),
  resolved: boolean().notNull().default(false),
});

export const passwordResets = pgTable("password_resets", {
  accountId: uuid("account_id").primaryKey().references(() => accounts.id, { onDelete: "cascade" }),
  tokenHash: text("token_hash").notNull().unique(),
  expiresAt: timestamp("expires_at", { withTimezone: true }).notNull(),
});
