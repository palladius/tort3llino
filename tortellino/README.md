# Tort3llino Fork Guide

**Tort3llino** is an unofficial fork based on the [T3 Code](https://github.com/pingdotgg/t3code) source code.

## Branching Model (2 + 1)

| Branch | Purpose | Rule |
| :--- | :--- | :--- |
| `main` | Exact mirror of `upstream/main` (`pingdotgg/t3code`) | **Never commit Tort3llino code here.** Updated only via `just update`. |
| `tortellino` | Default branch & active Tort3llino build | All custom branding, features, and `tortellino/` files live here. |
| `pr/<name>` | Clean PRs targeting `pingdotgg/t3code` | Always branched from `main` via `just pr <name>`. |

## Daily Commands (`just`)

- `just update` — fetch `upstream/main`, fast-forward local `main`, push `main` to `origin`.
- `just merge` — run `just update` and merge `main` into `tortellino` (with `git rerere` enabled).
- `just pr <name>` — create `pr/<name>` off clean `main` for an upstream PR.
- `just diff-upstream` — inspect files modified outside `tortellino/` and `justfile`.
- `just apply-branding` — regenerate PNG/ICO icons from `tortellino/assets/tort3llino-icon-single.jpg`.
- `just build` — deterministic build: installs deps if needed, applies branding, builds Tort3llino, installs a slim standalone runtime to `~/.local/tort3llino`, symlinks the launcher onto `~/Desktop` (Linux & macOS) if not already present, and cleans build intermediates (`just build keep_build=true` to keep `node_modules`).
- `just build-desktop` — apply branding and build the desktop + server bundles.
- `just dev-desktop` — launch Tort3llino desktop in dev mode.
- `just dist-linux` — build the Linux AppImage.
