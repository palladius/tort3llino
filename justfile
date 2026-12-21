# Tort3llino Fork Management & Build Commands
# Keep `main` as a pure mirror of upstream (pingdotgg/t3code).
# Do all Tort3llino work on `tortellino`, and branch upstream PRs from `main`.

set shell := ["bash", "-euo", "pipefail", "-c"]

default:
    @just --list

# Fetch upstream (pingdotgg/t3code), fast-forward local `main`, and push `main` to origin
update:
    #!/usr/bin/env bash
    set -euo pipefail
    current_branch="$(git branch --show-current)"
    if [[ -n "$(git status --porcelain)" ]]; then
        echo "Error: working tree is not clean. Commit or stash changes before running 'just update'." >&2
        exit 1
    fi
    echo "==> Fetching upstream (pingdotgg/t3code)..."
    git fetch upstream main
    echo "==> Fast-forwarding main to upstream/main..."
    git checkout main
    git merge --ff-only upstream/main
    echo "==> Pushing clean main mirror to origin..."
    git push origin main
    git checkout "$current_branch"
    echo "✅ main is now synced with upstream/main (back on $current_branch)."

# Update main from upstream, then merge main into tortellino (with git rerere enabled)
merge: update
    #!/usr/bin/env bash
    set -euo pipefail
    git config rerere.enabled true
    git checkout tortellino
    echo "==> Merging main into tortellino..."
    if git merge main; then
        echo "✅ Clean merge! Re-run 'just apply-branding' if upstream touched icon assets."
    else
        echo ""
        echo "⚠️  Merge conflicts detected in:"
        git diff --name-only --diff-filter=U
        echo ""
        echo "Resolve them (or ask your AI agent to do a semantic merge), then run:"
        echo "  git add -A && git commit"
        exit 1
    fi

# Create a clean PR branch off up-to-date `main` (zero Tort3llino commits) for upstream pingdotgg/t3code
pr name: update
    #!/usr/bin/env bash
    set -euo pipefail
    branch="pr/{{name}}"
    git checkout -b "$branch" main
    echo "✅ Created clean upstream PR branch '$branch' from main."

# Show files modified on `tortellino` outside `tortellino/` and `justfile` (conflict surface check)
diff-upstream:
    @git diff --stat main..HEAD -- . ':!tortellino' ':!justfile'

# Regenerate and copy Tort3llino icons from tortellino/assets/ into web/dev/prod icon targets
apply-branding:
    #!/usr/bin/env bash
    set -euo pipefail
    if python3 -c "import PIL" 2>/dev/null; then
        python3 tortellino/scripts/apply_branding.py
    elif command -v uv >/dev/null 2>&1; then
        uv run --with pillow python3 tortellino/scripts/apply_branding.py
    elif [[ -f "tortellino/assets/tort3llino-icon-1024.png" ]]; then
        echo "⚠️  Pillow (PIL) not available and 'uv' not found; reusing existing tortellino/assets/ icons."
    else
        echo "Error: Pillow (PIL) is required to run tortellino/scripts/apply_branding.py." >&2
        exit 1
    fi

# Install "Tortellino T3" launcher, app entry, and Desktop symlink (Linux & macOS)
install-desktop-icon: apply-branding
    bash tortellino/scripts/install-desktop-icon.sh

# Install dependencies (uses vp if available, falls back to pnpm)
install:
    #!/usr/bin/env bash
    set -euo pipefail
    [[ -f "$HOME/.config/vite-plus/env" ]] && source "$HOME/.config/vite-plus/env"
    if command -v vp >/dev/null 2>&1; then
        vp i
    elif command -v pnpm >/dev/null 2>&1; then
        pnpm install
    else
        echo "Error: neither 'vp' nor 'pnpm' is installed." >&2
        exit 1
    fi

# Deterministic build: 1) build Tort3llino, 2) install slim runtime to ~/.local/tort3llino, 3) symlink onto Desktop (Linux/macOS), 4) clean intermediates (pass keep_build=true to keep node_modules)
build keep_build="false":
    #!/usr/bin/env bash
    set -euo pipefail
    [[ -f "$HOME/.config/vite-plus/env" ]] && source "$HOME/.config/vite-plus/env"
    if [[ ! -d node_modules ]]; then
        echo "==> node_modules missing, running 'just install'..."
        just install
    fi
    export PATH="$PWD/node_modules/.bin:$PATH"
    just apply-branding
    if [[ "$(uname -s)" == "Linux" ]] && ! pkg-config --exists libsecret-1 2>/dev/null; then
        echo "⚠️  libsecret-1-dev not found; building web + server bundle (skipping Electron Linux secret helper)..."
        vp run --filter @t3tools/web --filter t3 build
    else
        vp run build:desktop
    fi
    echo "==> Deploying slim standalone runtime to ~/.local/tort3llino/runtime..."
    INSTALL_DIR="$HOME/.local/tort3llino"
    STAGE_DIR="$INSTALL_DIR/.runtime-staging"
    rm -rf "$STAGE_DIR"
    mkdir -p "$INSTALL_DIR"
    pnpm --filter=t3 deploy --prod "$STAGE_DIR"
    find "$STAGE_DIR/dist" -name "*.map" -delete 2>/dev/null || true
    case "$(uname -s)" in
        Linux)
            find "$STAGE_DIR/node_modules" -type d \( -name "win32" -o -name "darwin" \) -path "*/onnxruntime-node/bin/*" -exec rm -rf {} + 2>/dev/null || true
            ;;
        Darwin)
            find "$STAGE_DIR/node_modules" -type d \( -name "win32" -o -name "linux" \) -path "*/onnxruntime-node/bin/*" -exec rm -rf {} + 2>/dev/null || true
            ;;
    esac
    rm -rf "$INSTALL_DIR/runtime"
    mv "$STAGE_DIR" "$INSTALL_DIR/runtime"
    appimage="$(ls -1t release/*.AppImage 2>/dev/null | head -n 1 || true)"
    if [[ -n "$appimage" && -f "$appimage" ]]; then
        cp -f "$appimage" "$INSTALL_DIR/Tort3llino.AppImage"
        chmod +x "$INSTALL_DIR/Tort3llino.AppImage"
    fi
    echo "==> Installed standalone size: $(du -sh "$INSTALL_DIR" | cut -f1)"
    bash tortellino/scripts/install-desktop-icon.sh
    if [[ "{{keep_build}}" != "true" ]]; then
        echo "==> Cleaning intermediate build artifacts (pass 'just build keep_build=true' to keep them)..."
        just clean
    fi
    echo "✅ Tort3llino built, installed in $INSTALL_DIR ($(du -sh "$INSTALL_DIR" | cut -f1)), and linked to Desktop."

# Apply Tort3llino branding and build desktop + server bundles
build-desktop: apply-branding
    #!/usr/bin/env bash
    set -euo pipefail
    [[ -f "$HOME/.config/vite-plus/env" ]] && source "$HOME/.config/vite-plus/env"
    export PATH="$PWD/node_modules/.bin:$PATH"
    vp run build:desktop

# Launch Tort3llino desktop app in dev mode
dev-desktop:
    #!/usr/bin/env bash
    set -euo pipefail
    [[ -f "$HOME/.config/vite-plus/env" ]] && source "$HOME/.config/vite-plus/env"
    vp run dev:desktop

# Build Linux AppImage artifact with Tort3llino branding
dist-linux: apply-branding
    #!/usr/bin/env bash
    set -euo pipefail
    [[ -f "$HOME/.config/vite-plus/env" ]] && source "$HOME/.config/vite-plus/env"
    vp run dist:desktop:linux

# Remove build artifacts (dist/, dist-electron/, target/), node_modules/, and pnpm caches
clean:
    #!/usr/bin/env bash
    set -euo pipefail
    echo "==> Cleaning Tort3llino build artifacts, node_modules, and Rust target..."
    rm -rf \
        node_modules \
        apps/*/node_modules \
        packages/*/node_modules \
        infra/*/node_modules \
        scripts/node_modules \
        apps/*/dist \
        apps/*/dist-electron \
        apps/*/out \
        apps/*/release \
        packages/*/dist \
        native/resource-monitor/target \
        .turbo
    if [[ -d "$HOME/.local/share/pnpm/store" || -d "$HOME/.cache/pnpm" ]]; then
        echo "==> Pruning global pnpm store and cache..."
        rm -rf "$HOME/.local/share/pnpm/store" "$HOME/.cache/pnpm"
    fi
    echo "✅ Tort3llino cleaned! Re-run 'just install' when ready to build again."
