#!/usr/bin/env bash
set -euo pipefail

# go.mod replaces conjur-api-go with `latest`, which upstream's release build resolves
# at release time. Pin the conjur-api-go release that was newest when the CLI release
# was published, then let nix-update bump version, src hash and vendorHash.

FILE="$(dirname "$0")/default.nix"
NIX_UPDATE_VERSION=$(cat "$(dirname "$0")/../.nix-update-version")
AUTH=()
[ -n "${GITHUB_TOKEN:-}" ] && AUTH=(-H "Authorization: Bearer ${GITHUB_TOKEN}")
api() {
  curl -fsSL "${AUTH[@]}" -H 'Accept: application/vnd.github+json' "https://api.github.com/repos/$1"
}

RELEASE=$(api cyberark/conjur-cli-go/releases/latest)
TAG=$(jq -r .tag_name <<<"$RELEASE")
PUBLISHED=$(jq -r .published_at <<<"$RELEASE")
if [ -z "$TAG" ] || [ "$TAG" = null ]; then
  echo "conjur-cli: could not determine the latest release" >&2
  exit 1
fi

API_VERSION=$(api 'cyberark/conjur-api-go/releases?per_page=100' |
  jq -r --arg t "$PUBLISHED" \
    '[.[] | select(.draft | not) | select(.prerelease | not) | select(.published_at <= $t)]
     | max_by(.published_at) | .tag_name')
if [ -z "$API_VERSION" ] || [ "$API_VERSION" = null ]; then
  echo "conjur-cli: no conjur-api-go release published before ${TAG} (${PUBLISHED})" >&2
  exit 1
fi

grep -q '^  conjurApiVersion = ".*";$' "$FILE" ||
  { echo "conjur-cli: no conjurApiVersion line in $FILE" >&2; exit 1; }
sed -i "s|^  conjurApiVersion = \".*\";$|  conjurApiVersion = \"${API_VERSION}\";|" "$FILE"

nix run "github:Mic92/nix-update/${NIX_UPDATE_VERSION}" -- \
  --flake --version="${TAG#v}" --override-filename packages/conjur-cli/default.nix conjur-cli
