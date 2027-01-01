# Non-flake entry to pkgs/, on the nixpkgs that flake.lock pins. `update` reads packages through it.
{
  system ? builtins.currentSystem,
}:
let
  inherit ((builtins.fromJSON (builtins.readFile ./flake.lock)).nodes.nixpkgs) locked;
  nixpkgs = fetchTarball {
    url = "https://github.com/NixOS/nixpkgs/archive/${locked.rev}.tar.gz";
    sha256 = locked.narHash;
  };
  pkgs = import nixpkgs {
    inherit system;
    config = { };
    overlays = [ ];
  };
  inherit (builtins.getFlake "git+file://${toString ./.}") inputs;
in
pkgs.lib.packagesFromDirectoryRecursive {
  callPackage = pkgs.newScope { bendRelease = inputs.bend.packages.${system}.default; };
  directory = ./pkgs;
}
