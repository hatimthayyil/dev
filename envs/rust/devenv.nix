{ lib, pkgs, ... }:
let
  cargo-crap = pkgs.callPackage ../../pkgs/cargo-crap/package.nix { };
in
{
  imports = [ ../nixpkgs.nix ];

  dev.inputs = [ "rust-overlay" ];

  languages.rust = {
    enable = true;
    channel = lib.mkDefault "stable";
    components = lib.mkOptionDefault [ "llvm-tools-preview" ];
  };

  packages = [
    pkgs.bacon
    cargo-crap
    pkgs.cargo-llvm-cov
    pkgs.cargo-mutants
    pkgs.cargo-nextest
    pkgs.cargo-workspaces
    pkgs.watchexec
  ];
}
