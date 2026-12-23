{
  lib,
  buildGoModule,
  go_1_27,
  fetchFromGitHub,
  versionCheckHook,
}:

# go.mod requires go >= 1.27; drop the override once nixpkgs' default go catches up.
(buildGoModule.override { go = go_1_27; }) (finalAttrs: {
  pname = "topf";
  version = "0.7.0";

  src = fetchFromGitHub {
    owner = "postfinance";
    repo = "topf";
    tag = "v${finalAttrs.version}";
    hash = "sha256-m5g0W6ESPaw8ehFeO4Bm3RRB+cVlpa3IExI93U5JpqQ=";
  };

  vendorHash = "sha256-JK1QvB1gZuQ4wfgEnt94i9DiKgr5j47CDzCdS2/95vY=";

  subPackages = [ "cmd/topf" ];

  ldflags = [
    "-s"
    "-w"
    "-X main.version=${finalAttrs.version}"
  ];

  doInstallCheck = true;
  nativeInstallCheckInputs = [ versionCheckHook ];

  passthru.updateScript = ./update.sh;

  meta = {
    description = "Talos orchestrator by PostFinance";
    homepage = "https://github.com/postfinance/topf";
    changelog = "https://github.com/postfinance/topf/blob/v${finalAttrs.version}/CHANGELOG.md";
    license = lib.licenses.mit;
    mainProgram = "topf";
    platforms = lib.platforms.unix;
  };
})
