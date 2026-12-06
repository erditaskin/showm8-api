#!/usr/bin/env bash
set -euo pipefail
[[ $# == 2 && $1 =~ ^[0-9]+$ && $2 =~ ^https://static\.tvmaze\.com/uploads/images/original_untouched/[0-9]+/[0-9]+\.(jpg|jpeg|png)$ ]]
id=$1
source_url=$2
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
curl --fail --silent --show-error --retry 2 --max-time 30 --max-filesize 12000000 "$source_url" -o "$tmp/source"
cwebp -quiet -q 82 -metadata none "$tmp/source" -o "$tmp/original.webp"
width=$(webpinfo "$tmp/original.webp" | awk '/Width:/ && !seen {print $2; seen=1}')
[[ $width =~ ^[1-9][0-9]*$ ]]
for size in 320 640; do
  actual=$((width < size ? width : size))
  output="$tmp/$actual.webp"
  if [[ ! -f "$output" ]]; then
    if [[ $actual == "$width" ]]; then
      cp "$tmp/original.webp" "$output"
    else
      cwebp -quiet -q 82 -metadata none -resize "$actual" 0 "$tmp/source" -o "$output"
    fi
    version=$(sha256sum "$output" | cut -c1-16)
    url=$(bash "$(dirname "$0")/r2-put-webp.sh" "$output" "catalog/shows/$id/poster/$version/$actual.webp")
  fi
  printf '%s\t%s\t%s\n' "$id" "$size" "$url"
done
