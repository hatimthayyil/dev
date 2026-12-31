# What envs/base checks. An environment that brings an input besides nixpkgs imports this and names it.
{ lib, ... }:
{
  options.dev.inputs = lib.mkOption {
    type = lib.types.listOf lib.types.str;
    default = [ ];
    description = "The inputs that the environments bring from flake.lock.";
    internal = true;
  };
}
