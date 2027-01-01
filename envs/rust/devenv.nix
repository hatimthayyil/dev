{
  config,
  lib,
  pkgs,
  ...
}:
let
  cargo-crap = pkgs.callPackage ../../pkgs/cargo-crap/package.nix { };
  toolchain = config.languages.rust.toolchainPackage;
in
{
  imports = [ ../inputs.nix ];

  dev.inputs = [ "rust-overlay" ];

  languages.rust = {
    enable = true;
    channel = lib.mkDefault "stable";
    components = lib.mkOptionDefault [ "llvm-tools-preview" ];
  };

  treefmt.config.programs.rustfmt = {
    enable = lib.mkDefault true;
    # devenv gives the rustfmt and clippy hooks the project's toolchain, but not treefmt.
    package = lib.mkDefault toolchain;
  };

  packages = [
    pkgs.bacon
    cargo-crap
    pkgs.cargo-llvm-cov
    pkgs.cargo-machete
    pkgs.cargo-mutants
    pkgs.cargo-nextest
    pkgs.cargo-workspaces
    pkgs.watchexec
  ];
}
