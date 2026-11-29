#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
ICON_SRC="$REPO_ROOT/tortellino/assets/tort3llino-icon-1024.png"
ICON_DST="$HOME/.local/share/icons/tort3llino.png"
LAUNCHER="$HOME/.local/bin/tort3llino"
APP_DESKTOP="$HOME/.local/share/applications/tort3llino.desktop"
USER_DESKTOP="$HOME/Desktop/tort3llino.desktop"

if [[ ! -f "$ICON_SRC" ]]; then
    echo "Generating Tort3llino icon first..."
    python3 "$REPO_ROOT/tortellino/scripts/apply_branding.py"
fi

mkdir -p "$HOME/.local/share/icons" "$HOME/.local/bin" "$HOME/.local/share/applications"
cp "$ICON_SRC" "$ICON_DST"

cat > "$LAUNCHER" <<EOF
#!/usr/bin/env bash
set -euo pipefail
exec >> /tmp/tort3llino-launch.log 2>&1
echo "=== Tort3llino launch \$(date -Iseconds) ==="
export PATH="\$HOME/.local/share/vite-plus/bin:\$HOME/.cargo/bin:\$HOME/.local/bin:\$PATH"
export CHROME_DESKTOP="tort3llino.desktop"
[[ -f "\$HOME/.config/vite-plus/env" ]] && source "\$HOME/.config/vite-plus/env"
REPO_ROOT="$REPO_ROOT"

appimage="\$(ls -1t "\$REPO_ROOT"/release/*.AppImage 2>/dev/null | head -n 1 || true)"
if [[ -n "\$appimage" && -x "\$appimage" ]]; then
    exec "\$appimage" "\$@"
fi

cd "\$REPO_ROOT"
if [[ -f "\$REPO_ROOT/apps/desktop/dist-electron/main.cjs" ]]; then
    exec vp run start:desktop
fi
exec just dev-desktop
EOF
chmod +x "$LAUNCHER"

DESKTOP_CONTENT="[Desktop Entry]
Version=1.0
Name=Tortellino T3
GenericName=Tort3llino Agent IDE
Comment=Lancia Tortellino T3 (fork non ufficiale di T3 Code)
Exec=$LAUNCHER %U
Icon=$ICON_DST
Terminal=false
StartupNotify=true
StartupWMClass=tort3llino
Type=Application
Categories=Development;IDE;
Keywords=tortellino;tort3llino;t3;agent;ide;ai;
"

printf "%s" "$DESKTOP_CONTENT" > "$APP_DESKTOP"
chmod +x "$APP_DESKTOP"

if [[ -d "$HOME/Desktop" ]]; then
    printf "%s" "$DESKTOP_CONTENT" > "$USER_DESKTOP"
    chmod +x "$USER_DESKTOP"
    if command -v gio >/dev/null 2>&1; then
        gio set "$USER_DESKTOP" metadata::trusted true 2>/dev/null || true
    fi
fi

if command -v update-desktop-database >/dev/null 2>&1; then
    update-desktop-database "$HOME/.local/share/applications" 2>/dev/null || true
fi

echo "✅ Installed desktop launcher: $USER_DESKTOP"
echo "✅ Installed app menu entry:   $APP_DESKTOP"
echo "✅ Installed launcher script:  $LAUNCHER"
echo "✅ Installed icon:             $ICON_DST"
