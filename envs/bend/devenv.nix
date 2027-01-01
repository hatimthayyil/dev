{ inputs, pkgs, ... }:
let
  bend = pkgs.callPackage ../../pkgs/bend/package.nix {
    bendRelease = inputs.bend.packages.${pkgs.stdenv.hostPlatform.system}.default;
  };
in
{
  imports = [ ../inputs.nix ];

  dev.inputs = [ "bend" ];

  packages = [ bend ];
}
