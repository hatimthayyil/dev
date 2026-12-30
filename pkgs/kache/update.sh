#!/usr/bin/env bash
# Run by `update` from the repository root.
set -euo pipefail

# nix-update refreshes the hash of one system; the others are named as its dependencies.
args=()
for system in $(nix eval --raw --file . kache.meta.platforms --apply toString); do
  args+=(--custom-dep "$system")
done
nix-update kache "${args[@]}"
