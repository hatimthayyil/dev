#!/usr/bin/env bash
# Run by `update` from the repository root. Bend itself is an input in flake.lock.
# Writes lean.json: the Lean that this Bend release builds its kernel with.
set -euo pipefail

file=pkgs/bend/lean.json

bend=$(nix-build --no-out-link -A bend.release)
version=$(sed --quiet --regexp-extended 's/.*LEAN_VERSION = "([^"]+)".*/\1/p' "$bend/libexec/bend/bin/bend")
if [[ ! $version =~ ^[0-9]+(\.[0-9]+)+(-rc[0-9]+)?$ ]]; then
  echo "bend: cannot read the version of Lean ('$version') from $bend" >&2
  exit 1
fi

if [[ $version == "$(jq --raw-output .version "$file")" ]]; then
  echo "Not updating Lean for bend, Bend names the same version"
  exit 0
fi

url=https://github.com/leanprover/lean4/releases/download/v$version/lean-$version-linux.tar.zst
hash=$(nix hash convert --hash-algo sha256 --to sri "$(nix-prefetch-url "$url")")
jq --null-input --arg version "$version" --arg hash "$hash" '{version: $version, hash: $hash}' >"$file.new"
mv "$file.new" "$file"
echo "Update Lean to $version in $file"
