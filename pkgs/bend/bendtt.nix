# BendTT, the kernel that `bend --verdict` runs. It is built from the source in the Bend release, as Bend
# builds it in the user's home when there is none.
{
  lib,
  stdenv,
  callPackage,
  libgcc,
  bendRelease,
}:

let
  lean4 = callPackage ../../lib/lean4.nix { inherit (lib.importJSON ./lean.json) version hash; };
in
stdenv.mkDerivation {
  pname = "bendtt";
  inherit (bendRelease) version;

  nativeBuildInputs = [ lean4 ];

  dontUnpack = true;

  buildPhase = ''
    runHook preBuild

    named=$(sed --quiet --regexp-extended 's/.*LEAN_VERSION = "([^"]+)".*/\1/p' ${bendRelease}/libexec/bend/bin/bend)
    if [[ $(lean --version) != "Lean (version $named,"* ]]; then
      echo "Bend ${bendRelease.version} names Lean '$named', and lean.json has ${lean4.version}. Run update.sh." >&2
      exit 1
    fi

    cp ${bendRelease}/libexec/bend/bend2/bendtt.lean .
    lean -c bendtt.c bendtt.lean
    leanc -O3 -DNDEBUG bendtt.c -o bendtt

    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall

    install -D bendtt $out/bin/bendtt
    patchelf --set-rpath ${lib.makeLibraryPath [ libgcc ]} $out/bin/bendtt

    runHook postInstall
  '';

  disallowedReferences = [ lean4 ];

  meta = {
    description = "Proof kernel of Bend";
    inherit (bendRelease.meta) homepage license;
    inherit (lean4.meta) platforms;
    mainProgram = "bendtt";
  };
}
