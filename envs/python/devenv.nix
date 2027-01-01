{
  config,
  lib,
  pkgs,
  ...
}:
{
  languages.python = {
    enable = true;
    uv.enable = true;

    # A list set here replaces devenv's default, so it repeats the profile. Lists that the project or
    # envs/python-cuda set are added to it.
    libraries = [
      "${config.devenv.dotfile}/profile"
      # Some wheels, such as pillow's, do not carry libz.so.1.
      pkgs.zlib
    ];
  };

  treefmt.config.programs.ruff-format.enable = lib.mkDefault true;
}
