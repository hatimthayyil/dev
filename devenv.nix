{ pkgs, ... }:
{
  packages = [
    # `check` needs a devenv that reads the environments' devenv.yaml: 2.5 or later.
    pkgs.devenv
    pkgs.git
    pkgs.nix-update
  ];

  scripts.update = {
    description = "Update the inputs in flake.lock and devenv.lock, and every package in pkgs/";
    exec = ''
      set -euo pipefail
      cd "$(git rev-parse --show-toplevel)"
      nix flake update
      devenv --no-tui update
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
    description = "Build every environment, or those named, in a scratch project, and try the git hooks of base";
    exec = ''
      set -euo pipefail
      # `but commit` runs this file in the hooks folder.
      hooks_work() {
        echo '{ git-hooks.hooks.test = { enable = true; entry = "false"; files = "bad"; }; }' > devenv.nix
        git init --quiet && devenv --no-tui shell -- true &&
          touch good && git add good && .git/hooks/pre-commit &&
          touch bad && git add bad && ! .git/hooks/pre-commit
      }
      root=$(git rev-parse --show-toplevel)
      cd "$root/envs"
      [ $# -gt 0 ] || set -- */
      failed=()
      for name in "''${@%/}"; do
        project=$(mktemp -d)
        printf 'inputs:\n  dev:\n    url: git+file://%s\nimports:\n  - dev/envs/%s\n' "$root" "$name" > "$project/devenv.yaml"
        echo '{ }' > "$project/devenv.nix"
        echo "== $name"
        (
          cd "$project" &&
            devenv --no-tui build shell && { [ "$name" != base ] || hooks_work >&2; }
        ) || failed+=("$name")
        rm -rf "$project"
      done
      if [ "''${#failed[@]}" -gt 0 ]; then
        echo "Failed: ''${failed[*]}"
        exit 1
      fi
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
