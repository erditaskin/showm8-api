#!/usr/bin/env bash
set -euo pipefail

[[ $# == 2 && $1 =~ ^tvmaze-[0-9]+$ &&
   $2 =~ ^https://static\.tvmaze\.com/uploads/images/(original_untouched|medium_portrait)/[0-9]+/[0-9]+\.(jpg|jpeg|png)$ ]]
id=$1
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
curl --fail --silent --show-error --retry 2 --max-time 30 --max-filesize 12000000 "$2" -o "$tmp/source"
cwebp -quiet -q 82 -metadata none "$tmp/source" -o "$tmp/portrait.webp"
read -r width height < <(webpinfo "$tmp/portrait.webp" | awk '/^  Width:/ {w=$2} /^  Height:/ && w {print w,$2; exit}')
[[ $width =~ ^[1-9][0-9]*$ && $height =~ ^[1-9][0-9]*$ ]]
if (( width > 256 || height > 320 )); then
  size=(256 0)
  if (( width * 320 < height * 256 )); then size=(0 320); fi
  cwebp -quiet -q 82 -metadata none -resize "${size[@]}" "$tmp/source" -o "$tmp/portrait.webp"
fi
version=$(sha256sum "$tmp/portrait.webp" | cut -c1-16)
url=$(bash "$(dirname "$0")/r2-put-webp.sh" "$tmp/portrait.webp" "catalog/people/$id/$version/portrait.webp")
printf '%s\t%s\n' "$id" "$url"
