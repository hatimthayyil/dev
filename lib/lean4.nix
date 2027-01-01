# A Lean release as upstream builds it, made to run on NixOS. `leanc` and `lake` compile C with Nix's compiler.
{
  lib,
  stdenv,
  fetchurl,
  zstd,
  makeWrapper,
  runtimeShell,
  version,
  hash,
}:
stdenv.mkDerivation {
  pname = "lean4";
  inherit version;

  src = fetchurl {
    url = "https://github.com/leanprover/lean4/releases/download/v${version}/lean-${version}-linux.tar.zst";
    inherit hash;
  };

  nativeBuildInputs = [
    zstd
    makeWrapper
  ];

  dontConfigure = true;
  dontBuild = true;
  dontStrip = true;
  dontPatchELF = true;

  installPhase = ''
    runHook preInstall
    cp -r . $out
    rm $out/bin/clang $out/bin/ld.lld
    for f in $out/bin/*; do
      if isELF "$f" && patchelf --print-interpreter "$f" >/dev/null 2>&1; then
        patchelf --set-interpreter "$(cat $NIX_CC/nix-support/dynamic-linker)" "$f"
      fi
    done
    mkdir $out/libexec
    cat >$out/libexec/cc <<EOF
    #!${runtimeShell}
    exec ${stdenv.cc}/bin/cc "\$@" -L$out/lib
    EOF
    chmod +x $out/libexec/cc
    wrapProgram $out/bin/leanc --set-default LEAN_CC $out/libexec/cc
    wrapProgram $out/bin/lake --set-default LEAN_CC $out/libexec/cc
    runHook postInstall
  '';

  meta = {
    description = "Theorem prover and programming language";
    homepage = "https://lean-lang.org";
    license = lib.licenses.asl20;
    platforms = [ "x86_64-linux" ];
    mainProgram = "lean";
  };
}
