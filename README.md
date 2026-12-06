# Showm8 API

## Local server replica

Use Node 24, Fastify, Zod, PostgreSQL 16 and Drizzle. Docker builds non-root runtime images. Nginx serves React SSR, HTTP API requests and WebSocket upgrades from one origin.

Run from this repository with the web repository checked out beside it.

```sh
docker compose up -d --build --wait
docker compose ps -a
```

Open [Showm8](http://127.0.0.1:3201). Set `SHOWM8_PORT` to use a different port. Use the matching loopback origin for authenticated requests.

The setup job applies migrations and loads the local test seed. Seed data is restricted to PostgreSQL databases named `showm8_*_local`. The local demo account is `demo@showm8.test` with password `showm8-local-demo`. It has sample watch history, lists, friendships, messages, notifications and moderation access. Newly registered accounts start with their own data.

Password resets arrive in the [local Mailpit inbox](http://127.0.0.1:8025). Use `SHOWM8_MAIL_PORT` to change the inbox port.

Run `docker compose stop` to stop the stack and keep its PostgreSQL volume.

## API

- API contract at `/api/openapi.json`. Health at `/api/health` and `/api/ready`.
- Accounts and sessions at `/v1/accounts` and `/v1/session`. `GET /v1/bootstrap` returns the supported language set and the account or country default. Save `tr` or `en` with `PATCH /v1/me/language`.
- Comments at `/v1/comments` accept a show, film or episode target. Filter root comments with `language=tr`, `language=en` or `language=all`. Opening a thread includes both permitted levels of replies. Writes use the authenticated member's current language.
- Message history and writes use `/v1/messages/:username`. The authenticated `/v1/realtime` WebSocket sends invalidation signals after committed writes. Clients refetch persisted messages and read receipts on each signal and reconnect.
- Private preferences are validated by resource name and use a revision to detect conflicting saves.
- Password reset requests and confirmations use `/v1/password-resets` and `/v1/password-resets/confirm`.

For deployment, apply migrations explicitly and configure PostgreSQL, a trusted edge country header, an HTTPS public origin and an SMTP URL via `SHOWM8_SMTP_URL` and `SHOWM8_MAIL_FROM`. The local seed and local inbox are development services. The current WebSocket transport is scoped to one API instance.
