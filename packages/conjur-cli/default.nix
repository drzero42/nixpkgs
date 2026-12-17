{
  lib,
  buildGoModule,
  fetchFromGitHub,
  go,
  versionCheckHook,
}:

let
  # go.mod has `replace github.com/cyberark/conjur-api-go => ... latest`: upstream's
  # release build runs `go mod tidy` and takes whatever conjur-api-go is newest then,
  # and the committed go.sum lags far behind (9.4.0's has v0.16.1, which doesn't
  # build). update.sh pins the conjur-api-go release that was newest when this CLI
  # release was published.
  conjurApiVersion = "v0.23.0";
in
buildGoModule (finalAttrs: {
  pname = "conjur-cli";
  version = "9.4.0";

  src = fetchFromGitHub {
    owner = "cyberark";
    repo = "conjur-cli-go";
    tag = "v${finalAttrs.version}";
    hash = "sha256-D9OQqd4tESSEtFu0kaUZSuhuyglLZumjG6EUX/2DlDg=";
  };

  # Upstream pins the newest Go patch release (go.mod's `go` line), which nixpkgs
  # often doesn't ship yet: build with the toolchain we have.
  postPatch = ''
    sed -i 's/^go [0-9.]*$/go ${go.version}/' go.mod
    substituteInPlace go.mod --replace-fail \
      "github.com/cyberark/conjur-api-go => github.com/cyberark/conjur-api-go latest" \
      "github.com/cyberark/conjur-api-go => github.com/cyberark/conjur-api-go ${conjurApiVersion}"
  '';

  # The pinned conjur-api-go changes go.mod/go.sum, so tidy them in the (networked,
  # fixed-output) modules derivation and carry them into the build in a dot
  # directory, which Go ignores inside vendor/.
  overrideModAttrs = _: {
    preBuild = ''
      go mod tidy
    '';
    postInstall = ''
      mkdir -p $out/.tidy
      cp go.mod go.sum $out/.tidy/
    '';
  };

  vendorHash = "sha256-GlPBQBTy3OsHGeCoXSOUh0rlooO957Lzvj/8j9iFnOY=";

  preBuild = ''
    cp vendor/.tidy/go.mod vendor/.tidy/go.sum .
  '';

  subPackages = [ "cmd/conjur" ];

  # As upstream's release build; TestFIPS140Enabled checks it.
  env = {
    CGO_ENABLED = 0;
    GOFIPS140 = "latest";
  };

  tags = [ "netgo" ];

  ldflags = [
    "-s"
    "-w"
    "-X github.com/cyberark/conjur-cli-go/pkg/version.Version=${finalAttrs.version}"
    "-X github.com/cyberark/conjur-cli-go/pkg/version.Tag=nixpkgs"
  ];

  doInstallCheck = true;
  nativeInstallCheckInputs = [ versionCheckHook ];
  # The CLI exits 1 without $HOME, which versionCheckHook clears.
  versionCheckKeepEnvironment = [ "HOME" ];

  passthru = {
    inherit conjurApiVersion;
    updateScript = ./update.sh;
  };

  meta = {
    description = "Command line tool for CyberArk Conjur (Secrets Manager)";
    homepage = "https://github.com/cyberark/conjur-cli-go";
    changelog = "https://github.com/cyberark/conjur-cli-go/blob/v${finalAttrs.version}/CHANGELOG.md";
    license = lib.licenses.asl20;
    mainProgram = "conjur";
    platforms = lib.platforms.unix;
  };
})
