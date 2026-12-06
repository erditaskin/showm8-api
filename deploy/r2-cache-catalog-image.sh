#!/usr/bin/env bash
set -euo pipefail

[[ $# == 5 && $1 =~ ^catalog/[a-z0-9/-]+$ && $2 =~ ^[1-9][0-9]*$ && $3 =~ ^[1-9][0-9]*$ ]]
key=$1
width_limit=$2
height_limit=$3
provider_image='^https://static\.tvmaze\.com/uploads/images/(original_untouched|medium_portrait|medium_landscape)/[0-9]+/[0-9]+\.(jpg|jpeg|png)$'
[[ $4 =~ $provider_image && $5 =~ $provider_image ]]
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
convert() {
  curl -fsS --max-time 20 --retry 1 --max-filesize 12000000 "$1" -o "$work/source" &&
    test -s "$work/source" &&
    cwebp -quiet -q 82 -metadata none "$work/source" -o "$work/image.webp"
}
source=$4
if ! convert "$source"; then
  source=$5
  convert "$source"
fi
read -r width height < <(webpinfo "$work/image.webp" | awk '/^  Width:/ {w=$2} /^  Height:/ && w {print w,$2; exit}')
[[ $width =~ ^[1-9][0-9]*$ && $height =~ ^[1-9][0-9]*$ ]]
if (( width > width_limit || height > height_limit )); then
  resize=("$width_limit" 0)
  if (( width * height_limit < height * width_limit )); then resize=(0 "$height_limit"); fi
  cwebp -quiet -q 82 -metadata none -resize "${resize[@]}" "$work/source" -o "$work/image.webp"
fi
version=$(sha256sum "$work/image.webp" | cut -c1-16)
url=$(bash "$(dirname "$0")/r2-put-webp.sh" "$work/image.webp" "$key/$version.webp")
printf '%s\t%s\t%s\n' "$key" "$url" "$source"
