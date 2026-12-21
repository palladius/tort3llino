# Changelog

All notable changes to the **Tort3llino** fork of [T3 Code](https://github.com/pingdotgg/t3code) are documented in this file.

## [2026-12-21]

### Added
- **Deterministic `just build` with slim standalone install** (`e106dac280`, `c8c07e6e71`):
  - Installs dependencies if missing (uses `vp i`, falls back to `pnpm install`).
  - Applies Tort3llino branding (`just apply-branding` with automatic `python3` -> `uv run --with pillow` fallback).
  - Builds Tort3llino (`vp run build:desktop`, or falls back cleanly to `@t3tools/web` + `t3` server bundle on Linux hosts without `libsecret-1-dev`).
  - Deploys a slim standalone production runtime to `~/.local/tort3llino/runtime` (~665 MB instead of ~5 GB) by stripping `*.map` sourcemaps and pruning non-host OS `onnxruntime-node` binaries.
  - Installs `~/.local/bin/tort3llino` (prioritizing AppImage, then `~/.local/tort3llino/runtime/dist/bin.mjs`) and creates an idempotent Desktop symlink if not already present (`~/Desktop/tort3llino.desktop` on Linux, `~/Desktop/Tortellino T3.app` on macOS).
  - Automatically runs `just clean` after installation to reclaim intermediate build space (pass `just build keep_build=true` to retain `node_modules`).

### Changed
- **Upstream sync to T3 Code `v0.1.17`** (`29e0818d49`):
  - Fast-forwarded `main` to `upstream/main` (`f0cc08ae1b`, +7,633 commits) and merged into `tortellino`.
  - Resolved the single onboarding conflict in `apps/web/src/components/onboarding/WelcomePage.tsx`.

## [2026-11-29]

### Added
- `just clean` recipe to reclaim disk space from `node_modules`, `dist/`, Rust targets, and pnpm caches (`79b6b1fddc`).
- Tort3llino yellow palette as default theme card, branded sidebar header, shiny yellow bar, and Linux dock icon identity (`67db6e735b`, `2d007633e2`).

## [2026-11-28]

### Added
- Initial Tort3llino fork setup: 2+1 branching workflow (`main`, `tortellino`, `pr/<name>`), branding icons, `justfile`, README, desktop launcher, and Google Yellow theme (`9945909de5`, `1e05c1aa79`).
