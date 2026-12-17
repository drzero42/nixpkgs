# KTailctl from drzero42/KTailctl's fix/tray-accounts-switch branch (upstream
# v0.23.1 plus the tray Accounts menu fix), until that fix is released
# upstream. Based on nixpkgs' pkgs/by-name/kt/ktailctl recipe.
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
  version = "0.23.1-unstable-2026-12-17";

  src = fetchFromGitHub {
    owner = "drzero42";
    repo = "KTailctl";
    rev = "134252560824bff2694002e0856a8fab5517d58e";
    hash = "sha256-TrcfatPKvS9qnM910/yHJ73C0RhD5Gyu5oT5amunH6U=";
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
