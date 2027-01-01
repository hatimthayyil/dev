# Formats the files of each commit. Language environments and projects add formatters in `treefmt.config.programs`.
{ config, lib, ... }:
{
  treefmt = {
    enable = lib.mkDefault true;
    config.programs.nixfmt.enable = lib.mkDefault true;
  };

  git-hooks.hooks.treefmt.enable = lib.mkDefault config.treefmt.enable;

  # devenv formats every file when a shell opens, and runs the hooks on every file in `devenv test`.
  # Either could rewrite a file that someone else is working on in the same checkout.
  tasks = {
    "devenv:treefmt:run" = lib.mkIf config.treefmt.enable { before = lib.mkForce [ ]; };
    "devenv:git-hooks:run" = lib.mkIf config.git-hooks.enable { before = lib.mkForce [ ]; };
  };
}
