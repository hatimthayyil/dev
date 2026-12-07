# AGENTS.md

Layout and usage are in `README.md`.

## Rules
- An environment holds what projects repeat: toolchains, build libraries, project CLIs.
- Environments are functions of the project's `pkgs`.
- Each environment stands alone; projects list every one they use.
- Templates import environments.
- Add each new environment, template or package to `README.md`, and each new template to `flake.nix`.
- `update` must bring each package in `pkgs/` up to date; add an `update.sh` beside `package.nix` when plain `nix-update <name>` is not enough.
- Test a template in a scratch copy: `git init`, then `devenv -o dev path:<checkout> shell`.
