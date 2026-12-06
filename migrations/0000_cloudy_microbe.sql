CREATE TABLE "accounts" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"email" text NOT NULL,
	"username" text NOT NULL,
	"password_hash" text NOT NULL,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	CONSTRAINT "accounts_email_unique" UNIQUE("email"),
	CONSTRAINT "accounts_username_unique" UNIQUE("username")
);
--> statement-breakpoint
CREATE TABLE "episodes" (
	"show_slug" text NOT NULL,
	"season" integer NOT NULL,
	"number" integer NOT NULL,
	"title" text NOT NULL,
	CONSTRAINT "episodes_show_slug_season_number_pk" PRIMARY KEY("show_slug","season","number")
);
--> statement-breakpoint
CREATE TABLE "seasons" (
	"show_slug" text NOT NULL,
	"number" integer NOT NULL,
	CONSTRAINT "seasons_show_slug_number_pk" PRIMARY KEY("show_slug","number")
);
--> statement-breakpoint
CREATE TABLE "sessions" (
	"token_hash" text PRIMARY KEY NOT NULL,
	"account_id" uuid NOT NULL,
	"expires_at" timestamp with time zone NOT NULL
);
--> statement-breakpoint
CREATE TABLE "shows" (
	"slug" text PRIMARY KEY NOT NULL,
	"title" text NOT NULL,
	"year" integer NOT NULL,
	"genre" text NOT NULL,
	"rating" text NOT NULL,
	"poster" text NOT NULL,
	"color" text NOT NULL,
	"featured_season" integer NOT NULL,
	"featured_episode" integer NOT NULL,
	"metadata" jsonb NOT NULL
);
--> statement-breakpoint
ALTER TABLE "episodes" ADD CONSTRAINT "episodes_show_slug_shows_slug_fk" FOREIGN KEY ("show_slug") REFERENCES "public"."shows"("slug") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "seasons" ADD CONSTRAINT "seasons_show_slug_shows_slug_fk" FOREIGN KEY ("show_slug") REFERENCES "public"."shows"("slug") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "sessions" ADD CONSTRAINT "sessions_account_id_accounts_id_fk" FOREIGN KEY ("account_id") REFERENCES "public"."accounts"("id") ON DELETE cascade ON UPDATE no action;