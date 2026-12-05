{ pkgs, ... }:
{
  packages = [
    pkgs.git
    pkgs.nix-update
  ];

  scripts.update = {
    description = "Update every package in pkgs/ to its latest release";
    exec = ''
      set -euo pipefail
      cd "$(git rev-parse --show-toplevel)"
      for dir in pkgs/*/; do
        name=$(basename "$dir")
        echo "== $name"
        if [ -x "$dir/update.sh" ]; then
          "$dir/update.sh"
        else
          nix-update "$name"
        fi
      done
    '';
  };

  scripts.check = {
    description = "Build every environment in a scratch project";
    exec = ''
      set -euo pipefail
      root=$(git rev-parse --show-toplevel)
      for set in "$root"/envs/*/devenv.nix; do
        name=$(basename "$(dirname "$set")")
        project=$(mktemp -d)
        printf 'inputs:\n  nixpkgs:\n    url: github:cachix/devenv-nixpkgs/rolling\n  dev:\n    url: path:%s\n    flake: false\n  rust-overlay:\n    url: github:oxalica/rust-overlay\n    inputs:\n      nixpkgs:\n        follows: nixpkgs\nimports:\n  - dev/envs/%s\n' "$root" "$name" > "$project/devenv.yaml"
        echo '{ }' > "$project/devenv.nix"
        echo "== $name"
        (cd "$project" && devenv --no-tui build shell >/dev/null)
        rm -rf "$project"
      done
    '';
  };

  treefmt = {
    enable = true;
    config.programs = {
      nixfmt.enable = true;
      deadnix.enable = true;
      statix.enable = true;
    };
  };

  git-hooks.hooks = {
    treefmt.enable = true;
    shellcheck.enable = true;
  };
}
