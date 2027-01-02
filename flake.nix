{
  description = "Shared devenv environments, project templates and packages";

  # The versions that projects, the environments and this repository's own shell all use.
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    bend = {
      url = "github:bendlang/bend";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    rust-overlay = {
      url = "github:oxalica/rust-overlay";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    git-hooks = {
      url = "github:cachix/git-hooks.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    { bend, nixpkgs, ... }:
    let
      inherit (nixpkgs) lib;
    in
    {
      packages = lib.genAttrs lib.systems.flakeExposed (
        system:
        lib.packagesFromDirectoryRecursive {
          callPackage = nixpkgs.legacyPackages.${system}.newScope {
            bendRelease = bend.packages.${system}.default;
          };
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
        pytorch = {
          path = ./templates/pytorch;
          description = "PyTorch on an NVIDIA GPU, with uv";
        };
        sagemath = {
          path = ./templates/sagemath;
          description = "SageMath with uv and marimo";
        };
      };
    };
}
