# Shared by konveyor and konveyor-widgets so both always build the same
# upstream commit. packages/konveyor/update.sh bumps it.
{ fetchFromGitHub }:
{
  version = "0-unstable-2026-11-28";

  src = fetchFromGitHub {
    owner = "DevL0rd";
    repo = "Konveyor";
    rev = "1a463bdb8a76c8e816565ae651b819baa60458ab";
    fetchSubmodules = true;
    hash = "sha256-rZK6OS8Nq6EbxxPVO+hLCvT2d9UAgNYwk5PgzqgYSqc=";
  };
}
