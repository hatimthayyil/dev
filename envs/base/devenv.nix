# With this, a project takes its inputs from flake.lock: its shell stops when it names its own in place of one.
# It also formats the files of each commit, and installs and runs the git hooks that a project defines.
{
  config,
  inputs,
  lib,
  ...
}:
let
  inherit (lib.importJSON ../../flake.lock) nodes;
  isOther = name: inputs.${name}.narHash or null != nodes.${nodes.root.inputs.${name}}.locked.narHash;
  others = lib.concatMapStringsSep " and " (name: "`${name}`") (lib.filter isOther config.dev.inputs);
in
{
  imports = [
    ../inputs.nix
    ./format.nix
    ./git-hooks.nix
  ];

  dev.inputs = [
    "nixpkgs"
    "git-hooks"
    "treefmt-nix"
  ];

  assertions = [
    {
      assertion = others == "";
      message = ''
        This project imports dev/envs/base, but takes ${others} from elsewhere than hatimthayyil/dev.
        To use dev's, remove ${others} from the inputs in devenv.yaml. To keep the project's own,
        remove dev/envs/base from the imports.
      '';
    }
  ];
}
