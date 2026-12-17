#!/usr/bin/env bash
set -euo pipefail

# Tracks drzero42/KTailctl's fix branch (upstream release + our unreleased fix).
# Switch back to upstream tags, or drop the package, once upstream releases the fix.
NIX_UPDATE_VERSION=$(cat "$(dirname "$0")/../.nix-update-version")
nix run "github:Mic92/nix-update/${NIX_UPDATE_VERSION}" -- \
  --flake --version=branch=fix/tray-accounts-switch ktailctl
