#!/usr/bin/env bash
set -euo pipefail

# v2 ships as git tags + the @opencode/cli npm package, not GitHub Releases,
# so take the version from npm's `latest` dist-tag.
# nix-update can't be used: the package imports upstream's nix/ from src
# (import-from-derivation), which nix-update's read-only eval can't realise.

FILE="$(dirname "$0")/default.nix"
VERSION=$(curl -fsSL https://registry.npmjs.org/@opencode%2fcli/latest | jq -r .version)
CURRENT=$(sed -n 's/^  version = "\(.*\)";$/\1/p' "$FILE")

[ "$VERSION" = "$CURRENT" ] && exit 0

HASH=$(nix flake prefetch --json "github:anomalyco/opencode/v${VERSION}" | jq -r .hash)
sed -i \
  -e "s|^  version = \".*\";|  version = \"${VERSION}\";|" \
  -e "s|^    hash = \".*\";|    hash = \"${HASH}\";|" \
  "$FILE"

# The tag's nix/hashes.json lags the tag (see default.nix), so build
# node_modules with a fake hash and take the real one from the mismatch.
set_nm_hash() { sed -i "s|^  nodeModulesHash = \".*\";|  nodeModulesHash = \"$1\";|" "$FILE"; }
set_nm_hash "sha256-AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA="
NM_HASH=$({ nix build --no-link .#opencode.node_modules 2>&1 || true; } | sed -n 's/^ *got: *//p')
if [ -z "$NM_HASH" ]; then
  echo "opencode: could not compute the node_modules hash" >&2
  exit 1
fi
set_nm_hash "$NM_HASH"

# opencode-desktop has the same lag: desktop.nix looks up its Cargo git and Zig
# cache hashes in the tag's hashes.json and falls back to lib.fakeHash, so
# compute them all from upstream's updater derivations (passthru.updaters).
DESKTOP_FILE="$(dirname "$0")/desktop-hashes.json"
UPDATERS=".#opencode-desktop.updaters"
got_hash() {
  local h
  h=$({ nix build --no-link "$1" 2>&1 || true; } | sed -n 's/^ *got: *//p')
  if [ -z "$h" ]; then
    echo "opencode: could not compute the hash of $1" >&2
    exit 1
  fi
  echo "$h"
}
sri() { nix hash convert --hash-algo sha256 --to sri "$1"; }
# Start from the tag's archive pins (checked into build_support.rs) so the
# updaters evaluate; the Zig cache build needs the Zig toolchain.
PINS=$(nix eval --json "$UPDATERS.pinnedArchiveSha256")
# (Hashes are assigned on their own line so a failure trips set -e.)
ZIG=$(jq -r '.zig | to_entries[] | "\(.key) \(.value)"' <<<"$PINS" | while read -r sys hex; do
  h=$(sri "$hex")
  jq -n --arg s "$sys" --arg h "$h" '{($s): $h}'
done | jq -s 'add')
TARBALL=$(sri "$(jq -r .ghosttyVtTarball <<<"$PINS")")
jq -n --arg t "$TARBALL" --argjson zig "$ZIG" '{ghosttyVtTarball: $t, zig: $zig}' >"$DESKTOP_FILE"
CARGO_GIT=$(nix eval --json "$UPDATERS.cargoGitMeta" | jq -r '.[] | "\(.key) \(.id)"' | while read -r key id; do
  h=$(got_hash "$UPDATERS.cargoGit.\"$key\"")
  jq -n --arg id "$id" --arg h "$h" '{($id): $h}'
done | jq -s 'add // {}')
ZIG_CACHE=$(got_hash "$UPDATERS.ghosttyVtZigCache")
jq --argjson c "$CARGO_GIT" --arg z "$ZIG_CACHE" '. + {cargoGit: $c, ghosttyVtZigCache: $z}' \
  "$DESKTOP_FILE" >"$DESKTOP_FILE.tmp"
mv "$DESKTOP_FILE.tmp" "$DESKTOP_FILE"

echo "opencode: ${CURRENT} -> ${VERSION}"
