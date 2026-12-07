{ pkgs, ... }:
let
  quint = pkgs.callPackage ../../pkgs/quint/package.nix { };
in
{
  packages = [ quint ];
}
