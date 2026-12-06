import { and, eq, sql } from "drizzle-orm";
import { readFile } from "node:fs/promises";
import { z } from "zod";
import { connectDb, databaseUrl } from "./client.js";
import { createHash, randomBytes } from "node:crypto";
import { hashPassword } from "../core/password.js";
import { accounts, appReference, comments, corrections, episodes, friendships, messages, notifications, reports, seasons, shows, viewerPreferences } from "./schema.js";

const schema = z.array(z.object({
  slug: z.string(), title: z.string(), year: z.number().int(), genre: z.string(), rating: z.string(),
  poster: z.url(), color: z.string(), featuredSeason: z.number().int(), featuredEpisode: z.number().int(),
  metadata: z.object({ synopsis: z.string().optional(), synopsisEn: z.string().optional(), genre: z.string().optional(), country: z.string().optional(), status: z.string().optional(), collection: z.string().optional(), language: z.string().optional() }),
  seasons: z.array(z.object({ number: z.number().int(), episodes: z.array(z.object({ number: z.number().int(), title: z.string() })) })),
}));
const url = databaseUrl();
if (!new URL(url).pathname.endsWith("_local")) throw new Error("Catalog fixtures require a showm8_*_local database");
const data = schema.parse(JSON.parse(await readFile("./seed/catalog.json", "utf8")));
const fixture = z.object({
  reference: z.record(z.string(), z.json()),
  viewer: z.record(z.string(), z.json()),
  social: z.record(z.string(), z.json()),
  comments: z.record(z.enum(["tr", "en"]), z.record(z.string(), z.string())),
}).parse(JSON.parse(await readFile("./seed/app.json", "utf8")));
const seedId = (value: string) => {
  const hex = createHash("sha256").update(value).digest("hex");
  return `${hex.slice(0, 8)}-${hex.slice(8, 12)}-4${hex.slice(13, 16)}-8${hex.slice(17, 20)}-${hex.slice(20, 32)}`;
};
const { sql: client, db } = connectDb(url, 1);
try {
  const demoHash = await hashPassword("showm8-local-demo");
  const sampleHash = await hashPassword(randomBytes(32).toString("hex"));
  await db.transaction(async (tx) => {
    for (const [name, value] of Object.entries({ ...fixture.reference, ...fixture.social })) {
      await tx.insert(appReference).values({ name, value }).onConflictDoNothing();
    }
    const demoId = seedId("showm8-local-demo");
    await tx.insert(accounts).values({
      id: demoId, username: "showm8.demo", email: "demo@showm8.test", locale: "tr", passwordHash: demoHash,
    }).onConflictDoNothing();
    const [demo] = await tx.select({ id: accounts.id }).from(accounts).where(eq(accounts.id, demoId));
    const [socialSeed] = await tx.insert(appReference).values({ name: "_social_seed_v1", value: true }).onConflictDoNothing().returning();
    const memberSchema = z.object({ id: z.string(), name: z.string(), fullName: z.string(), shareName: z.boolean(), bio: z.string() });
    const members = z.array(memberSchema).parse(fixture.reference.people);
    const memberIds = new Map<string, string>();
    const memberVisibility = z.record(z.string(), z.enum(["public", "friendsVisibility"])).parse(fixture.reference.memberActivityVisibility);
    const listsByMember = z.record(z.string(), z.array(z.object({ title: z.string(), slugs: z.array(z.string()) }))).parse(fixture.reference.memberLists);
    const activityByMember = z.record(z.string(), z.json()).parse(fixture.reference.memberActivity);
    for (const member of members) {
      const id = seedId(`showm8-member:${member.id}`);
      memberIds.set(member.id, id);
      const [created] = await tx.insert(accounts).values({ id, username: member.name, email: `${member.name}@showm8.test`, locale: "tr", passwordHash: sampleHash })
        .onConflictDoNothing().returning();
      if (created) await tx.insert(viewerPreferences).values([{
        accountId: id, name: "profile", value: { username: member.name, name: member.fullName, shareName: member.shareName, bio: member.bio, profile: "public", activity: memberVisibility[member.id] ?? "friendsVisibility", lists: "public" },
      }, {
        accountId: id, name: "profile-activity", value: activityByMember[member.id] ?? [],
      }]).onConflictDoNothing();
      const lists = listsByMember[member.id]?.map((list, index) => ({
        id: seedId(`list:${member.id}:${index}`), name: list.title, description: "", visibility: "public", shows: list.slugs,
      }));
      if (lists?.length && (created || (await tx.select({ id: accounts.id }).from(accounts).where(eq(accounts.id, id))).length)) await tx.insert(viewerPreferences).values({ accountId: id, name: "lists", value: lists })
        .onConflictDoNothing();
    }
    if (demo && socialSeed) {
      for (const [name, value] of Object.entries(fixture.viewer)) {
        await tx.insert(viewerPreferences).values({ accountId: demo.id, name, value }).onConflictDoNothing();
      }
      const relations = z.record(z.string(), z.enum(["friend", "incoming", "outgoing"])).parse(fixture.social.relationships);
      for (const [key, state] of Object.entries(relations)) {
        const id = memberIds.get(key);
        if (!id || !(await tx.select({ id: accounts.id }).from(accounts).where(eq(accounts.id, id))).length) continue;
        const [firstId, secondId] = [id, demo.id].sort();
        await tx.insert(friendships).values({ firstId, secondId, requesterId: state === "incoming" ? id : demo.id, accepted: state === "friend" }).onConflictDoNothing();
      }
      const chats = z.record(z.string(), z.array(z.object({ id: z.string(), at: z.iso.datetime(), from: z.enum(["me", "member"]), body: z.string() }))).parse(fixture.social.chats);
      for (const [key, entries] of Object.entries(chats)) {
        const id = memberIds.get(key);
        if (!id || !(await tx.select({ id: accounts.id }).from(accounts).where(eq(accounts.id, id))).length) continue;
        await tx.insert(messages).values(entries.map((entry) => ({
          id: seedId(`message:${key}:${entry.id}`), senderId: entry.from === "me" ? demo.id : id,
          recipientId: entry.from === "me" ? id : demo.id, createdAt: new Date(entry.at), body: entry.body,
        }))).onConflictDoNothing();
      }
    }
    const [extraSeed] = await tx.insert(appReference).values({ name: "_extra_seed_v1", value: true }).onConflictDoNothing().returning();
    if (demo && extraSeed) {
      await tx.update(accounts).set({ moderator: true }).where(eq(accounts.id, demo.id));
      const fixtures = z.array(z.object({ id: z.string(), title: z.string(), titleEn: z.string(), href: z.string() })).parse(fixture.social.notifications);
      for (const [index, item] of fixtures.entries()) {
        const actors: Record<string, string> = { mention: "mertk", friend: "denizar", comment: "eceizliyor", rating: "mertk", message: "eceizliyor", list: "mertk" };
        const titles: Record<string, string> = { mention: "the-bear", episode: "severance", comment: "severance", correction: "dark", rating: "the-bear" };
        const href = item.href.replace("member=ece", "member=eceizliyor").replace("/members/mert", "/members/mertk");
        await tx.insert(notifications).values({
          id: seedId(`notification:${item.id}`), accountId: demo.id,
          payload: { title: item.title, titleEn: item.titleEn, href, actor: actors[item.id], show: titles[item.id] },
          createdAt: new Date(Date.UTC(2026, 11, 5, 19 - index)),
        }).onConflictDoNothing();
      }
      const proposals = z.array(z.object({ id: z.string(), status: z.string(), show: z.string(), kind: z.string(), current: z.string(), proposed: z.string(), description: z.string(), evidence: z.string() })).parse(fixture.viewer.corrections);
      for (const { id, status, ...content } of proposals) {
        await tx.insert(corrections).values({ id: seedId(`correction:${id}`), accountId: demo.id, status, content }).onConflictDoNothing();
      }
      const flags = z.array(z.object({ id: z.string(), subject: z.string(), reason: z.string(), resolved: z.boolean() })).parse(fixture.viewer.reports);
      for (const { id, ...flag } of flags) {
        await tx.insert(reports).values({ ...flag, id: seedId(`report:${id}`), accountId: demo.id }).onConflictDoNothing();
      }
      await tx.insert(viewerPreferences).values({ accountId: demo.id, name: "diary", value: fixture.reference.diary }).onConflictDoNothing();
    }
    for (const { seasons: groups, ...show } of data) {
      await tx.insert(shows).values(show).onConflictDoNothing();
      if (show.metadata.synopsisEn) await tx.update(shows)
        .set({ metadata: sql`${shows.metadata} || jsonb_build_object('synopsisEn', ${show.metadata.synopsisEn}::text)` })
        .where(and(eq(shows.slug, show.slug), sql`not (${shows.metadata} ? 'synopsisEn')`));
      for (const group of groups) {
        await tx.insert(seasons).values({ showSlug: show.slug, number: group.number }).onConflictDoNothing();
        await tx.insert(episodes).values(group.episodes.map((episode) => ({
          showSlug: show.slug, season: group.number, ...episode,
        }))).onConflictDoNothing();
      }
    }
    const targets = [...data.map((show) => show.slug), ...data.flatMap((show) =>
      show.seasons.flatMap((season) => season.episodes.map((episode) => `${show.slug}:${season.number}:${episode.number}`))),
      ...z.array(z.object({ slug: z.string() })).parse(fixture.reference.films).map((film) => film.slug),
    ];
    for (const locale of ["tr", "en"] as const) {
      for (const spoiler of [false, true]) {
        const username = `seed.${locale}.${spoiler ? "mert" : "ece"}`;
        const accountId = seedId(username);
        await tx.insert(accounts).values({ id: accountId, username, email: `${username}@showm8.test`, locale, passwordHash: sampleHash })
          .onConflictDoNothing({ target: accounts.id });
        const rows = targets.map((target) => {
          const key = target.includes(":")
            ? spoiler ? "episodeExampleSpoiler" : "episodeExampleComment"
            : spoiler ? "exampleSpoiler" : "exampleComment";
          return { id: seedId(`${username}:${target}`), accountId, target, locale, spoiler, body: fixture.comments[locale][key] };
        });
        await tx.insert(comments).values(rows).onConflictDoNothing();
      }
    }
  });
  console.info("Showm8 local catalog fixtures ready");
} finally {
  await client.end({ timeout: 5 });
}
