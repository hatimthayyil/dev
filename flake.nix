{
  description = "Shared devenv environments, project templates and packages";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { nixpkgs, ... }:
    let
      inherit (nixpkgs) lib;
    in
    {
      packages = lib.genAttrs lib.systems.flakeExposed (
        system:
        lib.packagesFromDirectoryRecursive {
          inherit (nixpkgs.legacyPackages.${system}) callPackage;
          directory = ./pkgs;
        }
      );

      templates = {
        dioxus = {
          path = ./templates/dioxus;
          description = "Dioxus web app";
        };
        js-npm = {
          path = ./templates/js-npm;
          description = "JavaScript with npm";
        };
        python = {
          path = ./templates/python;
          description = "Python with uv";
        };
        sagemath = {
          path = ./templates/sagemath;
          description = "SageMath with uv and marimo";
        };
      };
    };
}
