#!/usr/bin/env bash
# Run by `update` from the repository root.
set -euo pipefail

file=pkgs/quint/package.nix

# Quint: version, source hash, npmDepsHash. The regex skips the evaluator/v* tags.
nix-update quint --subpackage quint-cli --version-regex 'v([0-9.]+)'

# The evaluator and Apalache versions that this Quint release expects.
src=$(nix-build --no-out-link -A quint.src)
evaluator=$(sed -nE "s/.*const QUINT_EVALUATOR_VERSION = 'v?([0-9.]+)'.*/\1/p" "$src/quint/src/rust/binaryManager.ts")
apalache=$(sed -nE "s/.*const DEFAULT_APALACHE_VERSION_TAG = '([0-9.]+)'.*/\1/p" "$src/quint/src/apalache.ts")
version='^[0-9]+(\.[0-9]+)+$'
if [[ ! $evaluator =~ $version || ! $apalache =~ $version ]]; then
  echo "quint: cannot read the evaluator ('$evaluator') or Apalache ('$apalache') version from $src" >&2
  exit 1
fi

# Evaluator: version and cargoHash.
nix-update quint.quint-evaluator --version "$evaluator"

# Apalache: version and hash. nix-update cannot do this one, as it is a bare fetchzip.
old=$(nix eval --raw --file . quint.apalacheVersion)
if [[ $apalache != "$old" ]]; then
  oldHash=$(nix eval --raw --file . quint.apalacheDist.outputHash)
  url=https://github.com/apalache-mc/apalache/releases/download/v$apalache/apalache.tgz
  newHash=$(nix hash convert --hash-algo sha256 --to sri "$(nix-prefetch-url --unpack "$url")")
  sed -i "s|apalacheVersion = \"$old\"|apalacheVersion = \"$apalache\"|; s|$oldHash|$newHash|" "$file"
  echo "Update Apalache $old -> $apalache in $file"
fi
