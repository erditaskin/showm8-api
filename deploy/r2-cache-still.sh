#!/usr/bin/env bash
set -euo pipefail

[[ $# == 4 && $1 =~ ^[1-9][0-9]*$ && $2 =~ ^[1-9][0-9]*$ &&
   $3 =~ ^https://static\.tvmaze\.com/uploads/images/original_untouched/[0-9]+/[0-9]+\.(jpg|jpeg|png)$ &&
   $4 =~ ^https://static\.tvmaze\.com/uploads/images/medium_landscape/[0-9]+/[0-9]+\.(jpg|jpeg|png)$ ]]
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

source_url=$3
download() {
  curl -fSs --retry 1 --max-time 25 --max-filesize 12000000 "$1" -o "$tmp/source" &&
    test -s "$tmp/source" &&
    cwebp -quiet -q 82 -metadata none "$tmp/source" -o "$tmp/still.webp"
}
if ! download "$source_url"; then
  source_url=$4
  download "$source_url"
fi
read -r width height < <(webpinfo "$tmp/still.webp" | awk '/^  Width:/ {w=$2} /^  Height:/ && w {print w,$2; exit}')
[[ $width =~ ^[1-9][0-9]*$ && $height =~ ^[1-9][0-9]*$ ]]
if (( width > 1280 || height > 720 )); then
  size=(1280 0)
  if (( width * 720 < height * 1280 )); then size=(0 720); fi
  cwebp -quiet -q 82 -metadata none -resize "${size[@]}" "$tmp/source" -o "$tmp/still.webp"
fi
version=$(sha256sum "$tmp/still.webp" | cut -c1-16)
url=$(bash "$(dirname "$0")/r2-put-webp.sh" "$tmp/still.webp" "catalog/shows/$1/episodes/$2/$version/still.webp")
printf '%s\t%s\t%s\t%s\n' "$1" "$2" "$url" "$source_url"
