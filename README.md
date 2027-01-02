# dev

Shared [devenv](https://devenv.sh) environments, packages and project templates, on one nixpkgs that is updated daily.

## Environments

Import what a project needs in its `devenv.yaml`. This takes devenv 2.5 or later.

```yaml
inputs:
  dev:
    url: github:hatimthayyil/dev
imports:
  - dev/envs/base
  - dev/envs/rust
  - dev/envs/rust-gui
```

The environments bring nixpkgs and Rust with them, so the project needs no `nixpkgs` input of its own. `devenv update dev` updates everything together.

| Environment | Provides |
|---|---|
| `envs/base` | Git hooks and [treefmt](https://treefmt.com), with their inputs. Files are formatted when they are committed: Nix files with nixfmt, others with the formatters that the language environments and the project turn on. A project can turn each one off. The hooks run for `git commit` and for `but commit` of [GitButler](https://gitbutler.com), and leave uncommitted changes in place. `check-branch` runs them on a whole branch. With it, a project is on this repository's versions: its shell stops if it also names its own nixpkgs or one of these inputs |
| `envs/rust` | Stable Rust, with cargo tools for testing, coverage, unused dependencies and releases. With `envs/base`, rustfmt formats the Rust files of each commit. treefmt and the git hooks use the same toolchain |
| `envs/rust-gui` | Wayland, X11, Vulkan and OpenGL libraries |
| `envs/tauri` | cargo-tauri and the libraries it builds with |
| `envs/python` | Python with uv, and zlib for the wheels that need it. With `envs/base`, [ruff](https://docs.astral.sh/ruff) formats the Python files of each commit |
| `envs/python-cuda` | The NVIDIA driver libraries, for `envs/python` |
| `envs/quint` | [Quint](https://quint-lang.org) with Apalache and TLC, and with [Veil](https://veil.dev) on x86_64 Linux |
| `envs/bend` | [Bend](https://bend-lang.com) 2, ready for `bend --verdict` on x86_64 Linux |
| `envs/bend-cuda` | CUDA 12 for `envs/bend`, so that `!` calls run on an NVIDIA card on Linux. CUDA is unfree, and the environment permits the packages it uses |
| `envs/kache` | [kache](https://github.com/kunobi-ninja/kache), a cache of compiled Rust crates that projects share |

## Packages

```sh
nix build github:hatimthayyil/dev#<package>
```

| Package | Contents |
|---|---|
| `bend` | Bend 2. On x86_64 Linux it comes with the proof kernel that `bend --verdict` runs |
| `cargo-crap` | Finds complex Rust functions with little test coverage |
| `quint` | Quint with Apalache and TLC, newer than in nixpkgs |
| `quint-veil` | `quint` with Lean and Veil, for `quint verify --backend veil` (x86_64-linux) |

## Templates

```sh
nix flake init -t github:hatimthayyil/dev#<template>
```

| Template | Contents |
|---|---|
| `dioxus` | Dioxus web app |
| `js-npm` | JavaScript with npm |
| `python` | Python with uv |
| `pytorch` | PyTorch on an NVIDIA GPU, with uv |
| `sagemath` | SageMath with uv and marimo |
