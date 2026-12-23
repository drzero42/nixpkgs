# Shared by konveyor and konveyor-widgets so both always build the same
# upstream commit. packages/konveyor/update.sh bumps it.
{ fetchFromGitHub }:
{
  version = "0-unstable-2026-12-23";

  src = fetchFromGitHub {
    owner = "DevL0rd";
    repo = "Konveyor";
    rev = "1cd75ab30bfb08f6882e8c0d4eaec34abf8247ce";
    fetchSubmodules = true;
    hash = "sha256-Xhfs1DCter8C6FnqtRR5kBr68eG/smlykwxWrRYWEHU=";
  };
}
