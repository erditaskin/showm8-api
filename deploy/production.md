# Showm8 production pilot

Check out `showm8-api` and `showm8-web` as sibling directories on the VDS. Run the commands below from `showm8-api` with Docker Engine and Compose v2 installed.

Point the DNS records for `showm8.erdapi.com` and `api-showm8.erdapi.com` to the VDS. The media hostname is managed by Cloudflare R2. Publish AAAA records only if IPv6 is configured and reachable. Allow inbound TCP 80 and 443 and keep SSH restricted to the deployment access path. Start with direct DNS so Nginx can see the client IP. A CDN proxy requires configuring its trusted IP ranges before forwarding client IP or country headers.

Copy the environment template and fill in the database password with `openssl rand -hex 32`.

```sh
cp -n .env.production.example .env.production
chmod 600 .env.production
```

Use a shell function for the production Compose file.

```sh
dc() { docker compose --env-file .env.production -f compose.prod.yml "$@"; }
dc config --quiet
```

Load the locally built Linux amd64 web and API images on the VDS before starting Compose. The browser uses the web host’s `/api` proxy for session cookies. Direct API clients use `https://api-showm8.erdapi.com/v1/`.

Install host Nginx, Certbot and the Nginx plugin. Start the Compose services with loopback bindings. Enable the temporary HTTP vhost for ACME before requesting the certificate.

```sh
sudo apt-get install nginx certbot python3-certbot-nginx
dc up -d --no-build --wait
sudo install -m 0644 deploy/nginx.bootstrap.conf /etc/nginx/sites-available/showm8
sudo ln -sfn /etc/nginx/sites-available/showm8 /etc/nginx/sites-enabled/showm8
sudo nginx -t && sudo systemctl reload nginx
sudo certbot certonly --nginx --non-interactive --agree-tos \
  --email operator@example.com --cert-name showm8.erdapi.com \
  -d showm8.erdapi.com -d api-showm8.erdapi.com
sudo install -d /etc/nginx/showm8-country
# Install the verified TR rules described below before switching to the HTTPS config.
sudo install -m 0644 tr.conf /etc/nginx/showm8-country/dbip-tr.conf
sudo install -m 0644 deploy/nginx.prod.conf /etc/nginx/sites-available/showm8
sudo nginx -t && sudo systemctl reload nginx
sudo systemctl enable --now certbot.timer
sudo certbot renew --dry-run
```

Use the deployment operator's email address. The Nginx Certbot plugin reloads Nginx during renewal.

## Root language redirect

The root path responds with a non-cacheable 302 to `/tr/` for Türkiye and `/en/` elsewhere. It uses the country set by host Nginx. Nginx matches the direct client IP against Türkiye ranges from [DB-IP Country Lite](https://db-ip.com/db/download/ip-to-country-lite) (CC BY 4.0). Download the current CSV gzip, verify the published checksum against the decompressed CSV, and generate the include with `python3 deploy/build-country-geo.py < db.csv > tr.conf`. Refresh the include with a new verified monthly release, then run `nginx -t` before reloading. Keep web DNS direct while this configuration uses the direct client IP.

## Account activation

`app_settings.require_email_activation` defaults to off when no row exists. Registration creates an active account and an authenticated session. Keep the setting off until the email verification flow is implemented. If the setting is enabled early, registration returns HTTP 503.

## Transactional email

Verify the sender domain with the chosen provider. Set `SHOWM8_MAIL_FROM` to a verified address and the display name, for example `Showm8 <bildirim@mail.erdapi.com>`. Keep both values in the protected server environment file.

For Brevo use `smtps://ENCODED_SMTP_LOGIN:ENCODED_SMTP_KEY@smtp-relay.brevo.com:465`. Use the SMTP login shown by Brevo and an SMTP key. For Resend use `smtps://resend:ENCODED_API_KEY@smtp.resend.com:465`. Percent-encode the login and password if they contain URL-reserved characters.

```sh
dc up -d --no-build --wait api
dc exec -T api node --input-type=module - < deploy/verify-smtp.mjs
```

The verification checks TLS and authentication without sending a message. After it passes, test password reset delivery with a designated account. Password recovery returns a service-unavailable response until mail is configured.

## Media on Cloudflare R2

Create a bucket such as `showm8-media` in the Cloudflare account that manages the `erdapi.com` zone. Attach `s8-media.erdapi.com` under the bucket's Custom Domains settings and wait for Active. Cloudflare creates the DNS record and serves HTTPS for that hostname. Leave the public development URL disabled. See the [R2 custom domain documentation](https://developers.cloudflare.com/r2/buckets/public-buckets/#connect-a-bucket-to-a-custom-domain).

For backend uploads, create an R2 Account API token with Object Read & Write restricted to `showm8-media`. Store the S3 Access Key ID and Secret Access Key in the server secret configuration. Public image requests use the custom domain and require no credentials. See [Cloudflare R2 authentication](https://developers.cloudflare.com/r2/api/tokens/).

Keep the public bucket limited to publishable media. Use versioned object keys such as `posters/severance-v1.webp` and set the correct Content-Type and Cache-Control when uploading. To verify the connection, upload a sample image and request it at `https://s8-media.erdapi.com/<object-key>`. The admin panel uploads JPEG, PNG and WebP files up to 8 MiB. The API reads R2 credentials from the optional, protected `/opt/showm8/secrets/r2.env` Compose environment file. It writes versioned WebP files and updates the catalog reference only after the upload succeeds. Replacing an image retains prior R2 versions. Create a new episode before attaching its still.

This deployment performs migrations on an empty production database. Catalog ingestion runs separately.

Back up PostgreSQL off-server before production changes. Use `dc exec -T postgres pg_dump -U showm8 -d showm8_prod -Fc` for a PostgreSQL dump. Test restoration against a separate database. Preserve the named volumes during updates.

Check web HTTPS and the R2 media URL, `/api/ready`, canonical and robots metadata, signup, profile updates, Resend recovery delivery and two-account WebSocket messaging.
