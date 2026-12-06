CREATE TYPE "public"."member_state" AS ENUM('active', 'limited', 'blocked', 'closed');--> statement-breakpoint
ALTER TABLE "accounts" ADD COLUMN "state" "member_state" DEFAULT 'active' NOT NULL;