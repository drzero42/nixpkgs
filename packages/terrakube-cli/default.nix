{
  lib,
  buildGoModule,
  fetchFromGitHub,
  versionCheckHook,
}:

buildGoModule (finalAttrs: {
  pname = "terrakube-cli";
  version = "1.0.0-rc.3";

  src = fetchFromGitHub {
    owner = "terrakube-io";
    repo = "terrakube-cli";
    tag = "v${finalAttrs.version}";
    hash = "sha256-B3Vgal3VmGp0Ie1af/bCrg5rYA2HXnin16TqU4AJ+8w=";
  };

  vendorHash = "sha256-Fvl2OHXuZBuFR02xOzR2dHTC4oVKJpHh7G04MUDFKbU=";

  env.CGO_ENABLED = 0;

  ldflags = [
    "-s"
    "-w"
    "-X terrakube/cmd.Version=${finalAttrs.version}"
  ];

  doInstallCheck = true;
  nativeInstallCheckInputs = [ versionCheckHook ];

  passthru.updateScript = ./update.sh;

  meta = {
    description = "Command line tool for Terrakube";
    homepage = "https://github.com/terrakube-io/terrakube-cli";
    changelog = "https://github.com/terrakube-io/terrakube-cli/blob/v${finalAttrs.version}/CHANGELOG.md";
    license = lib.licenses.asl20;
    mainProgram = "terrakube";
    platforms = lib.platforms.unix;
  };
})
