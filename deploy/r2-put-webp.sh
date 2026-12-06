#!/usr/bin/env bash
set -euo pipefail

if [[ $# != 2 || ! $2 =~ ^(catalog|health)/[a-z0-9][a-z0-9/_-]*\.webp$ ]]; then
  printf 'Usage: %s INPUT.webp OBJECT_KEY.webp\n' "$0" >&2
  exit 2
fi

asset=$1
key=$2
test -f "$asset"
[[ $(file -b --mime-type -- "$asset") == image/webp ]]
secret_file=${SHOWM8_R2_SECRET_FILE:-/opt/showm8/secrets/r2.env}
access_key=${R2_ACCESS_KEY_ID:-$(sed -n 's/^R2_ACCESS_KEY_ID=//p' "$secret_file")}
secret_key=${R2_SECRET_ACCESS_KEY:-$(sed -n 's/^R2_SECRET_ACCESS_KEY=//p' "$secret_file")}
[[ $access_key =~ ^[[:alnum:]]+$ && $secret_key =~ ^[[:alnum:]]+$ ]]

endpoint=https://338b2696f62cf2c0595bb74c4ea17ac8.r2.cloudflarestorage.com
printf 'user = "%s:%s"\n' "$access_key" "$secret_key" |
  curl --config - --aws-sigv4 'aws:amz:auto:s3'     --fail-with-body --silent --show-error --max-time 30     --header 'Content-Type: image/webp'     --header 'Cache-Control: public, max-age=31536000, immutable'     --upload-file "$asset" "$endpoint/showm8-media/$key" >/dev/null
printf 'https://s8-media.erdapi.com/%s\n' "$key"
