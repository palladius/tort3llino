#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
ICON_SRC="$REPO_ROOT/tortellino/assets/tort3llino-icon-1024.png"
LAUNCHER="$HOME/.local/bin/tort3llino"
OS_NAME="$(uname -s)"

if [[ ! -f "$ICON_SRC" ]]; then
    echo "Generating Tort3llino icon first..."
    if python3 -c "import PIL" 2>/dev/null; then
        python3 "$REPO_ROOT/tortellino/scripts/apply_branding.py"
    elif command -v uv >/dev/null 2>&1; then
        uv run --with pillow python3 "$REPO_ROOT/tortellino/scripts/apply_branding.py"
    else
        echo "Error: $ICON_SRC missing and Pillow not available." >&2
        exit 1
    fi
fi

mkdir -p "$HOME/.local/bin"

cat > "$LAUNCHER" <<EOF
#!/usr/bin/env bash
set -euo pipefail
exec >> /tmp/tort3llino-launch.log 2>&1
echo "=== Tort3llino launch \$(date -Iseconds) ==="
REPO_ROOT="$REPO_ROOT"
export PATH="\$REPO_ROOT/node_modules/.bin:\$HOME/.local/share/vite-plus/bin:\$HOME/.cargo/bin:\$HOME/.local/bin:\$PATH"
export CHROME_DESKTOP="tort3llino.desktop"
[[ -f "\$HOME/.config/vite-plus/env" ]] && source "\$HOME/.config/vite-plus/env"

appimage="\$(ls -1t "\$HOME/.local/tort3llino/Tort3llino.AppImage" "\$REPO_ROOT"/release/*.AppImage 2>/dev/null | head -n 1 || true)"
if [[ -n "\$appimage" && -x "\$appimage" ]]; then
    exec "\$appimage" "\$@"
fi

if [[ -f "\$HOME/.local/tort3llino/runtime/dist/bin.mjs" ]]; then
    exec node "\$HOME/.local/tort3llino/runtime/dist/bin.mjs" "\$@"
fi

cd "\$REPO_ROOT"
if [[ -f "\$REPO_ROOT/apps/desktop/dist-electron/main.cjs" ]]; then
    exec vp run start:desktop "\$@"
fi
if [[ -f "\$REPO_ROOT/apps/server/dist/bin.mjs" ]]; then
    exec node "\$REPO_ROOT/apps/server/dist/bin.mjs" "\$@"
fi
exec just dev-desktop
EOF
chmod +x "$LAUNCHER"
echo "✅ Installed launcher script:  $LAUNCHER"

case "$OS_NAME" in
    Linux)
        ICON_DST="$HOME/.local/share/icons/tort3llino.png"
        APP_DESKTOP="$HOME/.local/share/applications/tort3llino.desktop"
        USER_DESKTOP="$HOME/Desktop/tort3llino.desktop"

        mkdir -p "$HOME/.local/share/icons" "$HOME/.local/share/applications"
        cp "$ICON_SRC" "$ICON_DST"

        cat > "$APP_DESKTOP" <<EOF
[Desktop Entry]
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
EOF
        chmod +x "$APP_DESKTOP"

        if [[ -d "$HOME/Desktop" ]]; then
            if [[ -e "$USER_DESKTOP" || -L "$USER_DESKTOP" ]]; then
                echo "ℹ️  Desktop shortcut already exists: $USER_DESKTOP"
            else
                ln -s "$APP_DESKTOP" "$USER_DESKTOP"
                if command -v gio >/dev/null 2>&1; then
                    gio set "$USER_DESKTOP" metadata::trusted true 2>/dev/null || true
                fi
                echo "✅ Symlinked desktop launcher: $USER_DESKTOP -> $APP_DESKTOP"
            fi
        fi

        if command -v update-desktop-database >/dev/null 2>&1; then
            update-desktop-database "$HOME/.local/share/applications" 2>/dev/null || true
        fi

        echo "✅ Installed app menu entry:   $APP_DESKTOP"
        echo "✅ Installed icon:             $ICON_DST"
        ;;

    Darwin)
        APP_BUNDLE="$HOME/Applications/Tortellino T3.app"
        USER_DESKTOP="$HOME/Desktop/Tortellino T3.app"

        mkdir -p "$APP_BUNDLE/Contents/MacOS" "$APP_BUNDLE/Contents/Resources"

        cat > "$APP_BUNDLE/Contents/MacOS/Tortellino T3" <<EOF
#!/usr/bin/env bash
exec "$LAUNCHER" "\$@"
EOF
        chmod +x "$APP_BUNDLE/Contents/MacOS/Tortellino T3"

        cat > "$APP_BUNDLE/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key>
    <string>Tortellino T3</string>
    <key>CFBundleDisplayName</key>
    <string>Tortellino T3</string>
    <key>CFBundleIdentifier</key>
    <string>it.palladius.tort3llino</string>
    <key>CFBundleVersion</key>
    <string>1.0</string>
    <key>CFBundleExecutable</key>
    <string>Tortellino T3</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
</dict>
</plist>
EOF

        if command -v sips >/dev/null 2>&1 && command -v iconutil >/dev/null 2>&1; then
            ICONSET_DIR="$(mktemp -d)/AppIcon.iconset"
            mkdir -p "$ICONSET_DIR"
            for sz in 16 32 128 256 512; do
                sips -z "$sz" "$sz" "$ICON_SRC" --out "$ICONSET_DIR/icon_${sz}x${sz}.png" >/dev/null 2>&1 || true
                sz2=$((sz * 2))
                sips -z "$sz2" "$sz2" "$ICON_SRC" --out "$ICONSET_DIR/icon_${sz}x${sz}@2x.png" >/dev/null 2>&1 || true
            done
            iconutil -c icns "$ICONSET_DIR" -o "$APP_BUNDLE/Contents/Resources/AppIcon.icns" 2>/dev/null || true
            rm -rf "$(dirname "$ICONSET_DIR")"
        fi

        if [[ -d "$HOME/Desktop" ]]; then
            if [[ -e "$USER_DESKTOP" || -L "$USER_DESKTOP" ]]; then
                echo "ℹ️  Desktop shortcut already exists: $USER_DESKTOP"
            else
                ln -s "$APP_BUNDLE" "$USER_DESKTOP"
                echo "✅ Symlinked desktop app:      $USER_DESKTOP -> $APP_BUNDLE"
            fi
        fi

        echo "✅ Installed macOS app bundle: $APP_BUNDLE"
        ;;

    *)
        echo "⚠️  Unsupported OS '$OS_NAME' for desktop shortcut; launcher installed at $LAUNCHER"
        ;;
esac
