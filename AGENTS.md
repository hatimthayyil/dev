# AGENTS.md

Layout and usage are in `README.md`.

## Rules
- An environment holds what projects repeat: toolchains, build libraries, project CLIs, formatters.
- `flake.lock` holds the nixpkgs, bend, rust-overlay, git-hooks and treefmt-nix for this repository and for every project that takes them from an environment.
- `pkgs/quint-veil` builds Lean and Veil with a fixed nixpkgs, recorded in `pkgs/quint-veil/sources.json`, so that the daily nixpkgs update does not compile them again.
- Each environment has a `devenv.yaml` whose inputs follow `dev`. One that brings an input besides nixpkgs names it in `dev.inputs` (`envs/inputs.nix`), for `envs/base` to check. It imports no other environment: projects list every environment they use.
- Environments are functions of the project's `pkgs` and of the inputs they bring.
- A fix that nixpkgs lacks is a package in `pkgs/`, never a nixpkgs of the project's own.
- Templates import `envs/base` first, then the environments they use.
- `envs/base` installs and runs the git hooks itself, in place of devenv's `devenv:git-hooks:install` task. When devenv's version moves, compare it with devenv's `src/modules/integrations/git-hooks.nix`.
- Add each new environment, template or package to `README.md`, and each new template to `flake.nix`.
- `update` must bring the inputs and each package in `pkgs/` up to date; add an `update.sh` beside `package.nix` when plain `nix-update <name>` is not enough.
- Test a template in a scratch copy: `git init`, then `devenv -o dev git+file://<checkout> shell`.
- Name a checkout as `git+file://<checkout>`, or `.#<package>` from inside it. `path:<checkout>` copies the whole folder to the Nix store, which every user of the machine can read, with `.git` and the files git ignores.
