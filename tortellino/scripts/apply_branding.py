#!/usr/bin/env python3
"""Generate and apply Tort3llino brand icons from tortellino/assets/.

Keeps all source artwork inside tortellino/assets/ so upstream merges stay clean,
and regenerates the tracked web/dev/prod icon targets deterministically on Linux.
"""

from collections import deque
from pathlib import Path
from PIL import Image

REPO_ROOT = Path(__file__).resolve().parents[2]
SOURCE_JPG = REPO_ROOT / "tortellino" / "assets" / "tort3llino-icon-single.jpg"
OUT_MASTER_PNG = REPO_ROOT / "tortellino" / "assets" / "tort3llino-icon-1024.png"
OUT_README_PNG = REPO_ROOT / "tortellino" / "assets" / "tort3llino-logo-192.png"


def remove_outer_white_background(img: Image.Image, threshold: int = 240) -> Image.Image:
    """Flood-fill near-white corner background to transparent for clean squircle edges."""
    rgba = img.convert("RGBA")
    w, h = rgba.size
    pixels = rgba.load()
    visited = [[False] * w for _ in range(h)]
    queue: deque[tuple[int, int]] = deque()

    def is_bg(r: int, g: int, b: int) -> bool:
        return r >= threshold and g >= threshold and b >= threshold

    for x, y in ((0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)):
        r, g, b, _ = pixels[x, y]
        if is_bg(r, g, b):
            visited[y][x] = True
            queue.append((x, y))

    while queue:
        x, y = queue.popleft()
        pixels[x, y] = (0, 0, 0, 0)
        for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if 0 <= nx < w and 0 <= ny < h and not visited[ny][nx]:
                r, g, b, _ = pixels[nx, ny]
                if is_bg(r, g, b):
                    visited[ny][nx] = True
                    queue.append((nx, ny))

    return rgba


def save_resized_png(master: Image.Image, dest: Path, size: int) -> None:
    dest.parent.mkdir(parents=True, exist_ok=True)
    resized = master.resize((size, size), Image.Resampling.LANCZOS)
    resized.save(dest, format="PNG", optimize=True)


def save_ico(master: Image.Image, dest: Path) -> None:
    dest.parent.mkdir(parents=True, exist_ok=True)
    master.save(
        dest,
        format="ICO",
        sizes=[(16, 16), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)],
    )


def main() -> None:
    if not SOURCE_JPG.exists():
        raise FileNotFoundError(f"Missing source icon: {SOURCE_JPG}")

    raw = Image.open(SOURCE_JPG)
    master = remove_outer_white_background(raw).resize((1024, 1024), Image.Resampling.LANCZOS)

    # Save canonical Tort3llino PNGs inside tortellino/assets/
    master.save(OUT_MASTER_PNG, format="PNG", optimize=True)
    save_resized_png(master, OUT_README_PNG, 192)

    png_targets: list[tuple[Path, int]] = [
        # Prod assets
        (REPO_ROOT / "assets/prod/black-universal-1024.png", 1024),
        (REPO_ROOT / "assets/prod/black-ios-1024.png", 1024),
        (REPO_ROOT / "assets/prod/black-macos-1024.png", 1024),
        (REPO_ROOT / "assets/prod/t3-black-web-apple-touch-180.png", 180),
        (REPO_ROOT / "assets/prod/t3-black-web-favicon-16x16.png", 16),
        (REPO_ROOT / "assets/prod/t3-black-web-favicon-32x32.png", 32),
        (REPO_ROOT / "assets/prod/t3-black-web-icon-192x192.png", 192),
        (REPO_ROOT / "assets/prod/t3-black-web-icon-512x512.png", 512),
        # Dev assets
        (REPO_ROOT / "assets/dev/blueprint-universal-1024.png", 1024),
        (REPO_ROOT / "assets/dev/blueprint-ios-1024.png", 1024),
        (REPO_ROOT / "assets/dev/blueprint-macos-1024.png", 1024),
        (REPO_ROOT / "assets/dev/blueprint-web-apple-touch-180.png", 180),
        (REPO_ROOT / "assets/dev/blueprint-web-favicon-16x16.png", 16),
        (REPO_ROOT / "assets/dev/blueprint-web-favicon-32x32.png", 32),
        (REPO_ROOT / "assets/dev/blueprint-web-icon-192x192.png", 192),
        (REPO_ROOT / "assets/dev/blueprint-web-icon-512x512.png", 512),
        # Web public assets
        (REPO_ROOT / "apps/web/public/apple-touch-icon.png", 180),
        (REPO_ROOT / "apps/web/public/favicon-16x16.png", 16),
        (REPO_ROOT / "apps/web/public/favicon-32x32.png", 32),
        (REPO_ROOT / "apps/web/public/icon-192x192.png", 192),
        (REPO_ROOT / "apps/web/public/icon-512x512.png", 512),
    ]

    ico_targets: list[Path] = [
        REPO_ROOT / "assets/prod/t3-black-web-favicon.ico",
        REPO_ROOT / "assets/prod/t3-black-windows.ico",
        REPO_ROOT / "assets/dev/blueprint-web-favicon.ico",
        REPO_ROOT / "assets/dev/blueprint-windows.ico",
        REPO_ROOT / "apps/web/public/favicon.ico",
    ]

    for path, size in png_targets:
        save_resized_png(master, path, size)

    for path in ico_targets:
        save_ico(master, path)

    print(
        f"Applied Tort3llino branding from {SOURCE_JPG.relative_to(REPO_ROOT)} "
        f"-> {len(png_targets)} PNGs + {len(ico_targets)} ICOs."
    )


if __name__ == "__main__":
    main()
