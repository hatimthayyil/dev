# The release's binaries: nixpkgs compiles kache from source, and its channels get a release later.
# update.sh in this directory bumps the version and every hash below.
{
  lib,
  stdenvNoCC,
  fetchurl,
}:

let
  version = "2.6.1";

  release =
    target: hash:
    fetchurl {
      url = "https://github.com/kunobi-ninja/kache/releases/download/v${version}/kache-${target}.tar.gz";
      inherit hash;
    };

  sources = {
    x86_64-linux = release "x86_64-unknown-linux-musl" "sha256-OnYyNXt+qm9HC9btFXyrkr6BaBxWmZ1alm1yHDkKngM=";
    aarch64-linux = release "aarch64-unknown-linux-musl" "sha256-fKPrhksq5hpy1O4QZ8USAC13OAMAsUNg072LlCqeY70=";
    aarch64-darwin = release "aarch64-apple-darwin" "sha256-TFqizUVZOkkqycMdzWcSheZ4Ydq5d7J02u+LOSq8qdo=";
  };

  inherit (stdenvNoCC.hostPlatform) system;
in
stdenvNoCC.mkDerivation {
  pname = "kache";
  inherit version;

  src = sources.${system} or (throw "kache: no release binary for ${system}");
  sourceRoot = ".";

  dontBuild = true;
  # Keeps the binaries as released.
  dontFixup = true;

  installPhase = ''
    runHook preInstall

    install -Dm755 -t $out/bin kache kache-engine

    runHook postInstall
  '';

  # One attribute per system, so that update.sh can refresh every hash from any system.
  passthru = sources;

  meta = {
    description = "Compiler cache for Rust, C and C++ builds";
    homepage = "https://github.com/kunobi-ninja/kache";
    changelog = "https://github.com/kunobi-ninja/kache/releases/tag/v${version}";
    license = lib.licenses.asl20;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = lib.attrNames sources;
    maintainers = [ ];
    mainProgram = "kache";
  };
}
