# Shared by konveyor and konveyor-widgets so both always build the same
# commit. packages/konveyor/update.sh bumps it.
#
# Temporarily drzero42/Konveyor's restore-layout-at-login branch (upstream main
# + restoring window places at login). Go back to DevL0rd/Konveyor main once
# upstream has it.
{ fetchFromGitHub }:
{
  version = "0-unstable-2026-12-25";

  src = fetchFromGitHub {
    owner = "drzero42";
    repo = "Konveyor";
    rev = "39dba3853f8376f9f83c43b8c3381c9848c6a2a3";
    fetchSubmodules = true;
    hash = "sha256-5+QwGae+XzIxkciz4x5TRfQlJkuhktPbERE06n2SLGc=";
  };
}
