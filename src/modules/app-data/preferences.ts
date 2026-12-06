import { z } from "zod";

const slug = z.string().max(100).regex(/^[a-z0-9-]+$/u);
const visibility = z.enum(["public", "private"]);
const reaction = z.enum(["happy", "confused", "sad", "scared", "frustrated", "shocked", "excited", "bored"]);
const rating = z.number().int().min(1).max(10);
const episodeKey = z.string().max(24).regex(/^\d+:\d+$/u);
const progress = z.object({
  watched: z.array(episodeKey).max(2000),
  listed: z.boolean(),
  rating: z.number().int().min(0).max(10),
  seasonRatings: z.record(z.string().max(6).regex(/^\d+$/u), z.number().int().min(0).max(10)),
  watchedDates: z.record(episodeKey, z.iso.date()),
});
const feedback = z.object({ rating: z.union([z.literal(2), z.literal(4), z.literal(6), z.literal(8), z.literal(10)]).optional(), reaction: reaction.optional() });
const activityTarget = z.object({ slug, season: z.number().int().positive().optional(), episode: z.number().int().positive().optional() });
const activityBase = z.object({
  id: z.string().max(180),
  target: activityTarget,
  date: z.union([z.iso.date(), z.iso.datetime({ offset: true })]),
});
const activity = z.discriminatedUnion("kind", [
  activityBase.extend({ kind: z.literal("watch") }),
  activityBase.extend({ kind: z.literal("rating"), score: rating }),
  activityBase.extend({ kind: z.literal("reaction"), reaction }),
  activityBase.extend({ kind: z.literal("comment"), body: z.string().max(4000), spoiler: z.boolean(), review: z.boolean().optional() }),
]);
const fields = {
  "watch-status": z.record(slug, z.object({ status: z.enum(["watching", "not-started", "completed", "paused", "dropped", "none"]), manual: z.boolean() })),
  lists: z.array(z.object({ id: z.string().max(100), name: z.string().min(1).max(80), description: z.string().max(300), visibility, shows: z.array(slug).max(300) })).max(100),
  "notification-prefs": z.object({ notifyActivity: z.boolean(), notifyAiring: z.boolean(), notifyMessages: z.boolean() }),
  "notifications-read": z.array(z.string().max(100)).max(2000),
  "correction-draft": z.object({
    show: slug,
    kind: z.enum(["show", "season", "episode", "artwork", "other"]),
    current: z.string().max(4000),
    proposed: z.string().max(4000),
    description: z.string().max(4000),
    evidence: z.string().max(2000),
  }),
  "profile-activity": z.array(activity).max(2000),
  profile: z.object({
    username: z.string().regex(/^[a-z0-9_.]{3,32}$/u),
    shareName: z.boolean(),
    name: z.string().min(1).max(60),
    bio: z.string().max(240),
    photo: z.string().max(1_400_000).regex(/^data:image\/(?:jpeg|png|webp);base64,[a-z0-9+/=]+$/iu).optional(),
    profile: visibility,
    activity: z.enum(["public", "friendsVisibility", "private"]),
    lists: visibility,
  }),
  "feed-likes": z.array(z.string().max(180)).max(2000),
};

export const preferenceName = z.union([
  z.keyof(z.object(fields)),
  z.string().max(130).regex(/^(?:progress:[a-z0-9-]+|feedback:[a-z0-9-]+:[0-9]+:[0-9]+)$/u),
]);

export const parsePreference = (name: string, value: unknown) => {
  if (name.startsWith("progress:")) return progress.safeParse(value);
  if (name.startsWith("feedback:")) return feedback.safeParse(value);
  return fields[name as keyof typeof fields].safeParse(value);
};
