# Upstream KTailctl, plus our tray Accounts menu fix until a release has it
# (merged after v0.23.1: https://github.com/f-koehler/KTailctl/pull/747).
# Based on nixpkgs' pkgs/by-name/kt/ktailctl recipe. Drop this package once
# stable nixpkgs ships a release with the fix.
#
# Upstream's go.mod may require a newer Go patch release than stable nixpkgs has;
# the updater then fails until nixpkgs catches up.
{
  buildGo127Module,
  cmake,
  fetchFromGitHub,
  git,
  go_1_27,
  lib,
  nlohmann_json,
  stdenv,
  kdePackages,
  writableTmpDirAsHomeHook,
}:

let
  version = "0.23.1";

  src = fetchFromGitHub {
    owner = "f-koehler";
    repo = "KTailctl";
    tag = "v${version}";
    hash = "sha256-kW3T8MCIYUF75zjvXF3FEH9IOL6CQF5r7UMtpqeBuR4=";
  };

  goModules =
    (buildGo127Module {
      pname = "ktailctl-go-wrapper";
      inherit src version;
      modRoot = "src/tailscale/wrapper";
      vendorHash = "sha256-XfO1NUS9AIX02t+s150tHIC0N/NcOE7t4IVGmW2tdnc=";
    }).goModules;
in
stdenv.mkDerivation {
  pname = "ktailctl";
  inherit version src goModules;

  # Only v0.23.1 lacks the fix, so the next bump stops applying it. Then delete it.
  patches = lib.optional (version == "0.23.1") ./tray-accounts-switch.patch;

  postPatch = ''
    cp -r --reflink=auto ${goModules} src/tailscale/wrapper/vendor
  '';

  cmakeFlags = [
    # actually just disables Go vendoring updates
    "-DKTAILCTL_FLATPAK_BUILD=ON"
    "-DKTAILCTL_ENABLE_TESTS=ON"
  ];

  nativeBuildInputs = with kdePackages; [
    cmake
    extra-cmake-modules
    git
    go_1_27
    wrapQtAppsHook
    writableTmpDirAsHomeHook
  ];

  buildInputs = with kdePackages; [
    kconfig
    kcoreaddons
    kdbusaddons
    kguiaddons
    ki18n
    kirigami
    kirigami-addons
    knotifications
    kwindowsystem
    nlohmann_json
    qqc2-desktop-style
    qtbase
    qtdeclarative
    qtsvg
    qtwayland
    threadweaver
  ];

  doCheck = true;
  preCheck = ''
    export QT_QPA_PLATFORM=offscreen
  '';

  meta = {
    description = "GUI to monitor and manage Tailscale on your Linux desktop";
    homepage = "https://github.com/f-koehler/KTailctl";
    license = lib.licenses.gpl3Only;
    mainProgram = "ktailctl";
    platforms = lib.platforms.linux;
  };
}
