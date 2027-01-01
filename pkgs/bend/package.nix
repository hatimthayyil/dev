# Bend with its proof kernel built, so that `bend --verdict` needs no Lean. The release comes from Bend's own
# flake. On a platform that the kernel is not built for, this is the release as it is.
#
# update.sh in this directory writes lean.json.
{
  lib,
  stdenv,
  callPackage,
  makeWrapper,
  # The package in Bend's flake.
  bendRelease,
}:

let
  bendtt = callPackage ./bendtt.nix { inherit bendRelease; };
in
if !lib.meta.availableOn stdenv.hostPlatform bendtt then
  bendRelease
else
  stdenv.mkDerivation {
    pname = "bend";
    inherit (bendRelease) version;

    nativeBuildInputs = [ makeWrapper ];

    dontUnpack = true;

    installPhase = ''
      runHook preInstall

      makeWrapper ${lib.getExe bendRelease} $out/bin/bend --set-default BENDTT ${lib.getExe bendtt}

      runHook postInstall
    '';

    # Fails when Bend does not take the kernel from BENDTT, as there is no Lean here to build one.
    doInstallCheck = true;
    installCheckPhase = ''
      runHook preInstallCheck

      cat >proof.bend <<EOF
      def proof() -> {Type == Type : Type}:
        {==}
      EOF
      HOME=$TMPDIR BEND_NO_TELEMETRY=1 $out/bin/bend proof.bend --verdict

      runHook postInstallCheck
    '';

    passthru = {
      inherit bendtt;
      release = bendRelease;
    };

    inherit (bendRelease) meta;
  }
