#!/usr/bin/env bash
# Run by `update` from the repository root, after quint.
# Writes sources.json: what Quint's Veil backend is built from, at the versions this Quint release names.
set -euo pipefail

file=pkgs/quint-veil/sources.json

src=$(nix-build --no-out-link -A quint.src)
toolchain=$(sed -nE 's|^leanprover/lean4:v([0-9.]+)$|\1|p' "$src/lean/lean-toolchain")
# {"<name>": {"url", "rev"}} of Veil and its dependencies.
packages=$(jq '[.packages[] | {key: .name, value: {url: (.url | rtrimstr(".git")), rev}}] | from_entries' \
  "$src/lean/lake-manifest.json")
if [[ -z $toolchain ]] || ! jq --exit-status '.veil and .cvc5' <<<"$packages" >/dev/null; then
  echo "quint-veil: cannot read the versions of Lean and Veil from $src/lean" >&2
  exit 1
fi

# Everything else follows from these. The nixpkgs moves only with them, as Veil is built again on another.
if jq --exit-status --arg toolchain "$toolchain" --argjson packages "$packages" \
  '.toolchain.version == $toolchain and (.packages | map_values({url, rev})) == $packages' "$file" >/dev/null; then
  echo "Not updating quint-veil, Quint names the same Lean and Veil"
  exit 0
fi

sri() { nix hash convert --hash-algo sha256 --to sri "$1"; }
fetched() { sri "$(nix-prefetch-url "$1")"; }
unpacked() { sri "$(nix-prefetch-url --unpack "$1")"; }

nixpkgs=$(jq '.nodes.nixpkgs.locked | {rev, hash: .narHash}' flake.lock)

while read -r name url rev; do
  hash=$(unpacked "$url/archive/$rev.tar.gz")
  packages=$(jq --arg name "$name" --arg hash "$hash" '.[$name].hash = $hash' <<<"$packages")
done < <(jq -r 'to_entries[] | "\(.key) \(.value.url) \(.value.rev)"' <<<"$packages")

toolchainHash=$(fetched "https://github.com/leanprover/lean4/releases/download/v$toolchain/lean-$toolchain-linux.tar.zst")

# A file of the package $1, at its revision.
packageFile() {
  jq -r --arg name "$1" --arg file "$2" '.[$name] | "\(.url)/raw/\(.rev)/\($file)"' <<<"$packages" |
    xargs curl --silent --show-error --fail --location
}

# The release of cvc5 that lean-cvc5 links.
lakefile=$(packageFile cvc5 lakefile.lean)
cvc5Url=$(sed -nE 's/^def cvc5\.url := "(.*)"$/\1/p' <<<"$lakefile")
cvc5Version=$(sed -nE 's/^def cvc5\.version := "(.*)"$/\1/p' <<<"$lakefile")
if [[ -z $cvc5Url || -z $cvc5Version ]]; then
  echo "quint-veil: cannot read the release of cvc5 from lean-cvc5's lakefile.lean" >&2
  exit 1
fi
cvc5Url=$cvc5Url/$cvc5Version/cvc5-Linux-x86_64-static.zip
cvc5Hash=$(fetched "$cvc5Url")

lock=$(mktemp)
packageFile veil widget/package-lock.json >"$lock"
widgetHash=$(nix run --inputs-from . nixpkgs#prefetch-npm-deps -- "$lock")
rm "$lock"

jq --null-input --argjson nixpkgs "$nixpkgs" --argjson packages "$packages" \
  --arg toolchain "$toolchain" --arg toolchainHash "$toolchainHash" \
  --arg cvc5Url "$cvc5Url" --arg cvc5Hash "$cvc5Hash" --arg widgetHash "$widgetHash" '{
    nixpkgs: $nixpkgs,
    toolchain: {version: $toolchain, hash: $toolchainHash},
    packages: $packages,
    cvc5: {url: $cvc5Url, hash: $cvc5Hash},
    widgetNpmDepsHash: $widgetHash
  }' >"$file.new"
mv "$file.new" "$file"
echo "Update Lean to $toolchain and Veil to $(jq -r .veil.rev <<<"$packages") in $file"
