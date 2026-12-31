{ lib, pkgs, ... }:
let
  quint = pkgs.callPackage ../../pkgs/quint/package.nix { };
  quint-veil = pkgs.callPackage ../../pkgs/quint-veil/package.nix { };
in
{
  imports = [ ../nixpkgs.nix ];

  # quint-veil is quint with its Veil backend ready, and exists for x86_64-linux only.
  packages = [
    (if lib.meta.availableOn pkgs.stdenv.hostPlatform quint-veil then quint-veil else quint)
  ];
}
