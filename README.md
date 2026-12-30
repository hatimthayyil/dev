# dev

Shared [devenv](https://devenv.sh) environments, project templates and packages.

## Environments

| Environment | Provides |
|---|---|
| `envs/rust` | Stable Rust from rust-overlay with llvm-tools, bacon, cargo-crap, cargo-llvm-cov, cargo-mutants, cargo-nextest, cargo-workspaces, watchexec |
| `envs/rust-gui` | Wayland, X11, Vulkan and OpenGL libraries on `LD_LIBRARY_PATH`, pkg-config |
| `envs/tauri` | cargo-tauri and the GTK and WebKitGTK build libraries |
| `envs/python-cuda` | Python with uv, NVIDIA driver libraries from `/run/opengl-driver` |
| `envs/quint` | Quint from `pkgs/quint`, with its Rust evaluator, Apalache, TLC and a Java runtime |
| `envs/kache` | [kache](https://github.com/kunobi-ninja/kache) as the Rust compiler wrapper: a crate compiled in one project or checkout is not compiled again in the next |

Import them in a project's `devenv.yaml`, with this repository as the input `dev`:

```yaml
inputs:
  dev:
    url: github:hatimthayyil/dev
imports:
  - dev/envs/rust
  - dev/envs/rust-gui
```

The project then uses the nixpkgs and rust-overlay in this repository's `flake.lock`, on which every environment and package is built daily. `devenv update dev` moves the project to newer ones, together with the environments. This needs devenv 2.5 or later, which reads each environment's `devenv.yaml`; an environment refuses any other nixpkgs, and `envs/rust` any other rust-overlay.

`envs/kache` keeps kache's default settings. A machine sets where the cache is and its size in `~/.config/kache/config.toml` (`cache.local_store`, `cache.local_max_size`), since one daemon serves every project. A project sets what is its own as `KACHE_*` variables in `env`; the names are in [kache's configuration](https://ninja.kunobi.com/docs/kache/getting-started/configuration).

To try local changes, override the input: `devenv -o dev git+file://<checkout> shell`, with the checkout's absolute path. This and `check` see uncommitted changes, but a new file only once it is committed or added to git.

## Packages

Packages missing from nixpkgs, or outdated there, live in `pkgs/<name>/package.nix`. So does a package that needs a fix which nixpkgs lacks. Environments use them with the project's `pkgs`; the flake exposes them as `packages`:

```sh
nix build github:hatimthayyil/dev#<package>
```

| Package | Contents |
|---|---|
| `cargo-crap` | CRAP scores for Rust functions from LCOV coverage, with duplicate triage |
| `quint` | Quint CLI with its Rust evaluator and Apalache |

`devenv shell -- update` moves the inputs in `flake.lock` and `devenv.lock` to their newest revisions and brings every package to its latest release: [nix-update](https://github.com/Mic92/nix-update) rewrites the versions and hashes in place. A package that needs more steps has an `update.sh` beside its `package.nix`. `default.nix` exposes the packages to nix-update, on the nixpkgs that `flake.lock` pins. Build the packages and run `check` before committing.

The `Update` workflow does this daily. When something moved, it builds every package and environment, and opens or updates one pull request from `update/daily`, which lists what moved and what built. When everything built, it merges the pull request; otherwise the pull request stays open and the run fails. The next day's run replaces an open one. A run started by hand builds everything, also when nothing moved.

Every build of the workflow runs on [nixbuild.net](https://nixbuild.net), none on GitHub's machine. When nixbuild.net is down or refuses the token, the run fails. The token is the repository's secret `NIXBUILD_TOKEN`, and it expires. This makes another, for a year. It needs an SSH key that the account knows, and `sudo` when only root can read that key:

```sh
ssh eu.nixbuild.net shell
nixbuild.net> tokens create --name dev-github --ttl-seconds 31536000 -p build:read -p build:write -p store:read -p store:write
```

`quint` is here because nixpkgs lags upstream (0.33.1 against 0.35.0 when it was added, [NixOS/nixpkgs#592314](https://github.com/NixOS/nixpkgs/pull/592314)); remove it once nixpkgs keeps up. The Veil backend (`quint verify --backend veil`) does not work: it writes to `QUINT_HOME`, which is in the Nix store.

Quint Connect needs no package. Add `quint-connect` to a Rust project's `[dev-dependencies]` and import `envs/quint`; its tests run `quint` from `PATH`.

## Templates

```sh
nix flake init -t github:hatimthayyil/dev#<template>
```

| Template | Contents |
|---|---|
| `dioxus` | Dioxus web app, `envs/rust`, wasm32 target |
| `js-npm` | JavaScript with npm |
| `python` | Python with uv |
| `sagemath` | SageMath with uv and marimo |

Every template uses this repository's nixpkgs.

The `dioxus` template pins `wasm-bindgen` in `Cargo.toml` to the version bundled with nixpkgs' `dioxus-cli`. When a newer nixpkgs bundles another, `dx build` names the version to pin.

## Checks

`devenv shell -- check` builds each environment's shell in a scratch project; `check <environment>` builds only that one.
