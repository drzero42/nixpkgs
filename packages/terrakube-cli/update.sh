#!/usr/bin/env bash
set -euo pipefail

NIX_UPDATE_VERSION=$(cat "$(dirname "$0")/../.nix-update-version")
# Every upstream release so far is a -beta/-rc tag, which nix-update skips by
# default. --version=unstable lets it take them; drop it once 1.0.0 is out.
nix run "github:Mic92/nix-update/${NIX_UPDATE_VERSION}" -- \
  --flake --version=unstable --override-filename packages/terrakube-cli/default.nix terrakube-cli
