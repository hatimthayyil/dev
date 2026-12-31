# Quint with its Veil backend, `quint verify --backend veil`: Lean, Veil and Quint's library for Lean come
# built, so that a check downloads nothing. The rest is pkgs/quint.
#
# Upstream's Quint builds one Lake workspace of 5 GB in the user's home at its first check. Here it is four parts:
# - toolchain: the Lean release that Quint names.
# - dependencies: the packages that Veil needs.
# - veil: Veil.
# - workspace: Quint's library for Lean, which names the two above by their paths in the Nix store. A Quint
#   release rebuilds only this one, unless it names another Lean or Veil.
#
# Quint writes into the workspace, so it copies that part, 90 MB, to the user's cache at its first check.
#
# update.sh in this directory writes sources.json.
{
  lib,
  stdenv,
  callPackage,
}:

let
  sources = lib.importJSON ./sources.json;

  # The nixpkgs that builds Lean, Veil and the workspace. Another one builds all of them again, which takes
  # most of an hour, so it stays until Quint moves to another Lean or Veil.
  nixpkgs = fetchTarball {
    url = "https://github.com/NixOS/nixpkgs/archive/${sources.nixpkgs.rev}.tar.gz";
    sha256 = sources.nixpkgs.hash;
  };
  pinned = import nixpkgs {
    inherit (stdenv.hostPlatform) system;
    config = { };
    overlays = [ ];
  };

  quintFrom =
    callPackage:
    callPackage ../quint/package.nix {
      cliPatches = [ ./prebuilt-workspace.patch ];
    };
  quint = quintFrom callPackage;

  # As nixpkgs' elan installs it (pkgs/by-name/el/elan/0001-dynamically-patchelf-binaries.patch): the
  # programs run on NixOS, and `lake` and `leanc` compile C with Nix's compiler. nixpkgs' own Lean does not
  # do, as it lacks the libc++ that Veil's SMT solver is built with.
  toolchain = pinned.stdenv.mkDerivation {
    pname = "lean-toolchain";
    inherit (sources.toolchain) version;

    src = pinned.fetchurl {
      url = "https://github.com/leanprover/lean4/releases/download/v${sources.toolchain.version}/lean-${sources.toolchain.version}-linux.tar.zst";
      inherit (sources.toolchain) hash;
    };

    nativeBuildInputs = [
      pinned.patchelf
      pinned.zstd
    ];

    dontUnpack = true;

    installPhase = ''
      runHook preInstall

      mkdir $out
      tar --extract --zstd --file $src --directory $out --strip-components 1

      cd $out/bin
      for program in *; do
        if patchelf --print-interpreter "$program" >/dev/null 2>&1; then
          patchelf --set-interpreter "$(<${pinned.stdenv.cc}/nix-support/dynamic-linker)" "$program"
        fi
      done

      ln --symbolic --force ${pinned.stdenv.cc}/bin/ar llvm-ar

      cat >cc <<EOF
      #!${pinned.runtimeShell}
      exec ${pinned.stdenv.cc}/bin/cc "\$@" -L$out/lib
      EOF

      mv leanc leanc.orig
      cat >leanc <<EOF
      #!${pinned.runtimeShell}
      LEAN_CC="\''${LEAN_CC:-${pinned.stdenv.cc}/bin/cc}" exec -a "\$0" $out/bin/leanc.orig "\$@" -L$out/lib
      EOF

      mv lake lake.orig
      cat >lake <<EOF
      #!${pinned.runtimeShell}
      LEAN_CC="\''${LEAN_CC:-$out/bin/cc}" exec -a "\$0" $out/bin/lake.orig "\$@"
      EOF

      chmod +x cc leanc lake

      runHook postInstall
    '';

    dontFixup = true;
  };

  packages = lib.mapAttrs (
    name:
    {
      url,
      rev,
      hash,
    }:
    pinned.fetchzip {
      name = "${name}-source";
      url = "${url}/archive/${rev}.tar.gz";
      inherit hash;
    }
  ) sources.packages;

  # A build in a Lake workspace that finds each package of `packages` in the folder that `folderOf` gives.
  # Lake compares what a package is built from by content, so each one is built where it stays, and its files
  # stay as they are: no fixup.
  lakeBuild =
    folderOf: targets: args:
    pinned.stdenv.mkDerivation (
      args
      // {
        nativeBuildInputs = [ toolchain ] ++ args.nativeBuildInputs or [ ];

        manifest = builtins.toJSON {
          version = "1.3.0";
          packagesDir = ".lake/packages";
          packages = map (name: {
            type = "path";
            scope = "";
            inherited = name != "veil";
            inherit name;
            dir = folderOf name;
          }) (lib.attrNames packages);
        };
        lakefile = ''
          import Lake
          open Lake DSL
          require veil from "${folderOf "veil"}"
          package root
        '';

        # Lake downloads no build of a package.
        LAKE_NO_CACHE = 1;

        buildPhase = ''
          runHook preBuild

          export HOME=$TMPDIR LEAN_NUM_THREADS=$NIX_BUILD_CORES
          mkdir "$TMPDIR/root"
          cd "$TMPDIR/root"
          printf %s "$manifest" >lake-manifest.json
          printf %s "$lakefile" >lakefile.lean
          lake build --no-ansi ${lib.escapeShellArgs targets}

          runHook postBuild
        '';

        dontInstall = true;
        dontFixup = true;

        requiredSystemFeatures = [ "big-parallel" ];
      }
    );

  # `static.export` compiles every module of a library to the object that a model checker links, into one
  # archive that nothing reads. `shared` is the library as Lean loads it.
  objects = library: "${library}:static.export";
  removeArchives = ''
    find $out -path '*/.lake/build/lib/*.a*' -delete
  '';

  dependencies =
    let
      folderOf = name: "${placeholder "out"}/${name}";
      # Lean loads these while it compiles Veil.
      loaded = [
        "Qq/Qq"
        "auto/Auto"
        "cvc5/cvc5"
        "smt/Smt"
      ];
      libraries = loaded ++ [
        "Lasso/Lasso"
        "Loom/Loom"
        "VerifiedHAMT/VerifiedHAMT"
        "aesop/Aesop"
        "batteries/Batteries"
        "lentil/Lentil"
        "proofwidgets/ProofWidgets"
      ];
    in
    lakeBuild folderOf (map objects libraries ++ map (library: "${library}:shared") loaded) {
      pname = "veil-dependencies";
      version = lib.substring 0 7 sources.packages.veil.rev;

      nativeBuildInputs = [
        pinned.unzip
        (pinned.writeShellScriptBin "cc-lld" ''
          exec ${toolchain}/bin/cc -fuse-ld=lld -B${pinned.llvmPackages.bintools}/bin "$@"
        '')
      ];

      cvc5 = pinned.fetchurl { inherit (sources.cvc5) url hash; };

      dontUnpack = true;

      # Lake also reads Veil's lakefile.lean, in a folder that it can write to.
      #
      # lean-cvc5 downloads cvc5, and lean-auto a prover that Veil does not run. The `clang` below warns of
      # -stdlib, as it is for libc++ alone, and Lake would print that at every check.
      patchPhase = ''
        runHook prePatch

        mkdir $out
        ${lib.concatMapStrings (name: "cp --recursive ${packages.${name}} $out/${name}\n") (
          lib.attrNames packages
        )}
        chmod --recursive u+w $out

        substituteInPlace $out/cvc5/lakefile.lean \
          --replace-fail 'download url zipPath' 'IO.FS.writeBinFile zipPath (← IO.FS.readBinFile ((← IO.getEnv "cvc5").getD ""))' \
          --replace-fail '"-stdlib=libc++",' ""
        substituteInPlace $out/auto/lakefile.lean \
          --replace-fail 'extraDepTargets := #[``zipperpositionAutoDownload]' ""

        runHook postPatch
      '';

      # lean-cvc5 compiles its C++ with the `clang` on PATH, against libc++. It is linked with lld, as its
      # releases are: GNU ld finds two copies of GMP, cvc5's and Lean's. Lake keeps the commands that it runs
      # in the output, and a store path there would add LLVM to what the package needs.
      LEAN_CC = "cc-lld";
      preBuild = ''
        export PATH=${pinned.llvmPackages.libcxxClang}/bin:$PATH
      '';

      postBuild = ''
        ${removeArchives}
        rm --recursive $out/veil
      '';
    };

  veil =
    let
      folderOf = name: if name == "veil" then placeholder "out" else "${dependencies}/${name}";
    in
    lakeBuild folderOf [ (objects "veil/Veil") ] {
      pname = "veil";
      version = lib.substring 0 7 sources.packages.veil.rev;

      nativeBuildInputs = [
        pinned.nodejs
        pinned.npmHooks.npmConfigHook
      ];

      # Lake builds Veil's widgets for editors, with the packages that npmConfigHook installs.
      npmRoot = "widget";
      npmDeps = pinned.fetchNpmDeps {
        name = "veil-widget-npm-deps";
        src = "${packages.veil}/widget";
        hash = sources.widgetNpmDepsHash;
      };

      unpackPhase = ''
        cp --recursive ${packages.veil} $out
        chmod --recursive u+w $out
        cd $out
      '';

      postPatch = ''
        substituteInPlace lakefile.lean --replace-fail 'pkg.runNpmCommand #["clean-install"]' ""
      '';

      postBuild = ''
        ${removeArchives}
        rm --recursive $out/widget/{dist,node_modules}
      '';
    };

  # Built by Quint itself, which records what it was built from. A check of each kind also compiles what
  # Lake leaves until a check asks for it.
  workspace = pinned.stdenv.mkDerivation {
    pname = "quint-lean-workspace";
    inherit (quint) version src;

    nativeBuildInputs = [
      toolchain
      pinned.jq
      pinned.nodejs
      # Quint looks for these before it runs Lake, which does not need them here.
      pinned.curl
      pinned.gitMinimal
      pinned.unzip
    ];

    LAKE_NO_CACHE = 1;

    patchPhase = ''
      runHook prePatch

      cd lean
      if ! jq --exit-status --slurpfile sources ${./sources.json} \
        '(.packages | map({key: .name, value: .rev}) | from_entries) == ($sources[0].packages | map_values(.rev))' \
        lake-manifest.json >/dev/null || [[ $(<lean-toolchain) != leanprover/lean4:v${sources.toolchain.version} ]]; then
        echo "Quint ${quint.version} names other versions of Lean or Veil than sources.json. Run update.sh." >&2
        exit 1
      fi
      jq '.packages |= map({
          type: "path", name, scope, manifestFile, inherited, configFile,
          dir: (if .name == "veil" then "${veil}" else "${dependencies}/\(.name)" end)
        })' lake-manifest.json >lake-manifest.json.new
      mv lake-manifest.json.new lake-manifest.json
      sed --in-place 's|^require veil from git .*|require veil from "${veil}"|' lakefile.lean
      grep --quiet '^require veil from "${veil}"$' lakefile.lean

      runHook postPatch
    '';

    buildPhase = ''
      runHook preBuild

      export HOME=$TMPDIR LEAN_NUM_THREADS=$NIX_BUILD_CORES
      export QUINT_LEAN_DIR=$PWD QUINT_VEIL_HOME=$TMPDIR/veil
      # Quint downloads elan unless it finds one.
      mkdir "$TMPDIR/bin"
      ln --symbolic ${toolchain}/bin/lake "$TMPDIR/bin/elan"
      export PATH=$TMPDIR/bin:$PATH
      quint() {
        node ${(quintFrom pinned.callPackage).quint-cli}/share/quint/dist/src/cli.js "$@"
      }

      quint veil install
      quint verify --backend veil --verbosity 4 --invariant belowFive ${./warm-up.qnt}
      quint verify --backend veil --verbosity 4 --inductive-invariant belowFive ${./warm-up.qnt}

      runHook postBuild
    '';

    installPhase = ''
      runHook preInstall

      cp --recursive "$TMPDIR"/veil/workspace-* $out
      rm --recursive --force $out/.lake/{quint_checkers,model_checkers,model_checker_builds}

      runHook postInstall
    '';

    dontFixup = true;

    # Lake has nothing to build in a copy, which is what Quint makes.
    doInstallCheck = true;
    installCheckPhase = ''
      runHook preInstallCheck

      cp --recursive $out "$TMPDIR/copy"
      chmod --recursive u+w "$TMPDIR/copy"
      (cd "$TMPDIR/copy" && lake build --no-ansi --no-build Quint)

      runHook postInstallCheck
    '';

    requiredSystemFeatures = [ "big-parallel" ];
  };
in
quint.overrideAttrs (old: {
  pname = "quint-veil";

  # QUINT_LEAN_DIR is where Quint reads the sources of its library: the workspace holds those it was built from.
  # LAKE_NO_CACHE: Lake looks for no builds of packages online.
  postInstall = ''
    wrapProgram $out/bin/quint \
      --prefix PATH : ${toolchain}/bin \
      --set LAKE_NO_CACHE 1 \
      --set QUINT_LEAN_DIR ${workspace} \
      --set QUINT_VEIL_PREBUILT ${workspace} \
      --run 'export QUINT_VEIL_HOME="''${QUINT_VEIL_HOME:-''${XDG_CACHE_HOME:-$HOME/.cache}/quint/veil}"'
  '';

  passthru = old.passthru // {
    inherit
      toolchain
      dependencies
      veil
      workspace
      ;
  };

  meta = old.meta // {
    description = "${old.meta.description}, with its Veil backend";
    platforms = [ "x86_64-linux" ];
  };
})
