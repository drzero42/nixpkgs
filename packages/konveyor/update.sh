#!/usr/bin/env bash
set -euo pipefail

# Upstream has no releases, so track a branch. source.nix is shared with konveyor-widgets.
# Temporarily our fork's feature branch; back to DevL0rd's main (--version=branch=main)
# together with source.nix.
NIX_UPDATE_VERSION=$(cat "$(dirname "$0")/../.nix-update-version")
nix run "github:Mic92/nix-update/${NIX_UPDATE_VERSION}" -- \
  --flake --version=branch=restore-layout-at-login --override-filename packages/konveyor/source.nix konveyor
