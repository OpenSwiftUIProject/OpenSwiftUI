#!/usr/bin/env bash

set -euo pipefail

if [[ $# -ne 1 ]]; then
  echo 'Usage: install_simslim.sh DESTINATION' >&2
  exit 2
fi

if [[ "$(uname -s)" != Darwin || "$(uname -m)" != arm64 ]]; then
  echo 'This SimSlim release requires macOS on Apple silicon.' >&2
  exit 1
fi

destination=$1
version=v0.19.1
archive="simslim-${version}-macos-arm64.tar.gz"
checksum=75327b3b300e9c02e7f1230f6e560be91fb4fd3cccc679e3407cb3d5b2e4200d
mkdir -p "$(dirname "$destination")"
staging=$(mktemp -d "$(dirname "$destination")/.simslim.XXXXXX")
trap 'rm -r "$staging"' EXIT

# A Tart image can include the release archive to avoid a download on every clone.
cached="$HOME/Library/Caches/org.openswiftuiproject.openswiftui.simslim/$archive"
if [[ -f "$cached" ]]; then
  cp "$cached" "$staging/$archive"
else
  curl --fail --silent --show-error --location --retry 2 \
    --connect-timeout 15 --max-time 120 --retry-max-time 120 \
    --output "$staging/$archive" \
    "https://github.com/MobAI-App/simslim/releases/download/$version/$archive"
fi
(cd "$staging" && printf '%s  %s\n' "$checksum" "$archive" | shasum -a 256 --check)
tar -xzf "$staging/$archive" -C "$staging" simslim
chmod 755 "$staging/simslim"
mv -f "$staging/simslim" "$destination"
