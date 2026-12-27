# Shared by konveyor and konveyor-widgets so both always build the same
# commit. packages/konveyor/update.sh bumps it.
#
# Temporarily drzero42/Konveyor's restore-layout-at-login branch (upstream main
# + restoring window places at login). Go back to DevL0rd/Konveyor main once
# upstream has it.
{ fetchFromGitHub }:
{
  version = "0-unstable-2026-12-27";

  src = fetchFromGitHub {
    owner = "drzero42";
    repo = "Konveyor";
    rev = "da6481b7046157ee4835056e90ffb2d64f449799";
    fetchSubmodules = true;
    hash = "sha256-mR/YqTez+qgpL56hjjW5Ycj15y77UW+/iSEed/QghKQ=";
  };
}
