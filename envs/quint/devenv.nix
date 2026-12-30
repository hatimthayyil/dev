{ pkgs, ... }:
let
  quint = pkgs.callPackage ../../pkgs/quint/package.nix { };
in
{
  imports = [ ../nixpkgs.nix ];

  packages = [ quint ];
}
