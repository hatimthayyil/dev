# Every environment imports this. The environments are built and tested on the inputs in flake.lock
# only, and devenv before 2.5 does not read their devenv.yaml, which selects them.
{
  config,
  inputs,
  lib,
  ...
}:
let
  inherit (lib.importJSON ../flake.lock) nodes;
  isOther = name: inputs.${name}.narHash or null != nodes.${name}.locked.narHash;
  others = lib.concatMapStringsSep " and " (name: "`${name}`") (lib.filter isOther config.dev.inputs);
in
{
  options.dev.inputs = lib.mkOption {
    type = lib.types.listOf lib.types.str;
    description = "The inputs that must be the ones in flake.lock.";
    internal = true;
  };

  config = {
    dev.inputs = [ "nixpkgs" ];

    assertions = [
      {
        assertion = others == "";
        message = ''
          This project does not use the ${others} that the environments from hatimthayyil/dev need.
          Use devenv 2.5 or later. In devenv.yaml, name the repository's input `dev`, without
          `flake: false`, and remove the project's own ${others}.
        '';
      }
    ];
  };
}
