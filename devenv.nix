{ pkgs, ... }:
{
  packages = with pkgs; [
    nixfmt-rfc-style
    jq
    curl
  ];

  languages.nix.enable = true;
}
