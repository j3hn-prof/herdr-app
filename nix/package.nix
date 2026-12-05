{ pkgs }:

let
  root = ../.;
  manifest = builtins.fromTOML (builtins.readFile (root + "/Cargo.toml"));
  pname = manifest.package.name;
  version = manifest.package.version;

  runtimeLibs = with pkgs; [
    vulkan-loader
    libglvnd
    wayland
    libxkbcommon
    libxcb
    libX11
  ];
in
pkgs.rustPlatform.buildRustPackage rec {
  inherit pname version;

  src = pkgs.lib.cleanSource root;

  cargoLock = {
    lockFile = root + "/Cargo.lock";
    allowBuiltinFetchGit = true;
  };

  # Skip Cargo's test phase.
  doCheck = false;

  nativeBuildInputs = with pkgs; [
    pkg-config
    zig_0_16
    rustPlatform.bindgenHook
    libclang
    makeWrapper
  ];

  buildInputs = with pkgs; [
    fontconfig
    zstd
  ] ++ runtimeLibs;

  # Cargo builds the Zig dependency; don't run the Zig hook's
  # separate configure, build, check, or install phases.
  dontUseZigConfigure = true;
  dontUseZigBuild = true;
  dontUseZigCheck = true;
  dontUseZigInstall = true;

  zigDeps = pkgs.zig_0_16.fetchDeps {
    inherit pname version;
    src = "${src}/vendor/ghostty";
    fetchAll = true;
    hash = "sha256-G9xbZ/pyQTDIfzG0h++i70a45zpwyYpZMBZfAnoOQw0=";
  };

  preBuild = ''
    export ZIG_GLOBAL_CACHE_DIR="$TMPDIR/zig-global-cache"
    export ZIG_LOCAL_CACHE_DIR="$TMPDIR/zig-local-cache"

    mkdir -p "$ZIG_GLOBAL_CACHE_DIR/p" "$ZIG_LOCAL_CACHE_DIR"
    cp -rL ${zigDeps}/. "$ZIG_GLOBAL_CACHE_DIR/p/"
    chmod -R u+w "$ZIG_GLOBAL_CACHE_DIR/p"
  '';

  postFixup = ''
    wrapProgram "$out/bin/herdr-app" \
      --prefix LD_LIBRARY_PATH : \
        "${pkgs.lib.makeLibraryPath runtimeLibs}"
  '';
}
