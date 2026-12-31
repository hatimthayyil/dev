# dev

Shared [devenv](https://devenv.sh) environments, packages and project templates, on one nixpkgs that is updated daily.

## Environments

Import what a project needs in its `devenv.yaml`. This takes devenv 2.5 or later.

```yaml
inputs:
  dev:
    url: github:hatimthayyil/dev
imports:
  - dev/envs/rust
  - dev/envs/rust-gui
```

The environments bring nixpkgs and Rust with them, so the project has no `nixpkgs` input of its own. `devenv update dev` updates everything together.

| Environment | Provides |
|---|---|
| `envs/rust` | Stable Rust, with cargo tools for testing, coverage and releases |
| `envs/rust-gui` | Wayland, X11, Vulkan and OpenGL libraries |
| `envs/tauri` | cargo-tauri and the libraries it builds with |
| `envs/python-cuda` | Python with uv and the NVIDIA driver libraries |
| `envs/quint` | [Quint](https://quint-lang.org) with Apalache and TLC, and with [Veil](https://veil.dev) on x86_64 Linux |
| `envs/kache` | [kache](https://github.com/kunobi-ninja/kache), a cache of compiled Rust crates that projects share |

## Packages

```sh
nix build github:hatimthayyil/dev#<package>
```

| Package | Contents |
|---|---|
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
| `sagemath` | SageMath with uv and marimo |
