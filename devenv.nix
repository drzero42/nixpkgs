{ pkgs, ... }:
{
  packages = with pkgs; [
    nixfmt
    jq
    curl
  ];

  languages.nix.enable = true;
}
