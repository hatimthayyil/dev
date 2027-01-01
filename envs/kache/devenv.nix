# Only what kache needs to give correct results and to share them between projects. Its settings stay
# at their defaults, for a machine or project to change.
{
  config,
  lib,
  pkgs,
  ...
}:
{
  packages = [ pkgs.kache ];

  env = {
    RUSTC_WRAPPER = lib.getExe pkgs.kache;

    # kache's keys hold the compiler's version, not which build of it this is.
    KACHE_KEY_SALT = toString (
      lib.optional config.languages.rust.enable config.languages.rust.toolchainPackage
      ++ [ config.stdenv.cc ]
    );

    # By default the linker's and the C compiler's flags hold the shell's own store path, which
    # differs between projects, so that one would find little of what another compiled.
    NIX_NO_SELF_RPATH = "1";
    # Its first ten characters become gcc's -frandom-seed.
    NIX_OUTPATH_USED_AS_RANDOM_SEED = "devenvrust";
  };

  # CC need not name the stdenv's compiler: devenv's Rust sets it to clang. NIX_CC is the store path
  # of the one it names.
  #
  # Nix passes header and library folders to the C compiler and the linker in the other two
  # variables. kache does not key on NIX_CFLAGS_COMPILE, and on NIX_LDFLAGS only when rustc links:
  # without them, C code, and build scripts that run the C compiler, would return results from other
  # headers or libraries.
  enterShell = ''
    export KACHE_KEY_SALT="${config.env.KACHE_KEY_SALT} $NIX_CC $NIX_CFLAGS_COMPILE $NIX_LDFLAGS"
  '';
}
