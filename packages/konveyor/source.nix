# Shared by konveyor and konveyor-widgets so both always build the same
# upstream commit. packages/konveyor/update.sh bumps it.
{ fetchFromGitHub }:
{
  version = "0-unstable-2026-12-15";

  src = fetchFromGitHub {
    owner = "DevL0rd";
    repo = "Konveyor";
    rev = "47047d3f17fe9c60ffbe9f8520eaad61b9e4b5f8";
    fetchSubmodules = true;
    hash = "sha256-89/NoZRJL3etdE79KX3h2lHANqPQuvTstzidjHLEZSU=";
  };
}
