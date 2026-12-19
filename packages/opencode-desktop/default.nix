{
  lib,
  callPackage,
  opencode,
}:

# Upstream's desktop derivation; version and src follow opencode.
callPackage "${opencode.upstreamSrc}/nix/desktop.nix" {
  inherit opencode;
  # A tag's nix/hashes.json lags its Cargo.lock (upstream's bot refreshes it on
  # dev after tagging), and desktop.nix silently falls back to lib.fakeHash for
  # missing entries. opencode's update.sh computes them instead. The file lives
  # under packages/opencode/ so CI reverts it with a failed opencode bump.
  desktopHashes = lib.importJSON ../opencode/desktop-hashes.json;
}
