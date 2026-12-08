# XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:e33f912fb7cb7d98 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
"""Prepares the server photos in app/assets/servers/ from the original Unsplash downloads.

Usage: python tools/server_photos.py <folder with the original downloads named <unsplash id>.jpg>

Each photo is resized to 1200 px wide (aspect kept), converted to sRGB JPEG without metadata (no EXIF/GPS),
quality 78, progressive. The kind -> photo mapping below must match app/assets/servers/CREDITS.md.
Needs Pillow (pip install pillow)."""
import sys
from pathlib import Path

from PIL import Image, ImageOps

OUT = Path(__file__).resolve().parent.parent / 'app' / 'assets' / 'servers'
WIDTH = 1200

# kind -> Unsplash photo id. `container` reuses the `vps` photo (same file, no second download).
PHOTOS = {
    'mac-mini': '4Pxm-KB8R5U',
    'mac-studio': 'qI9Rm2jIwSc',
    'mac-pro': 'SJ3QpCzloV0',
    'imac': 'n0nbOyb2XcE',
    'macbook': 'psGV5KhidlY',
    'laptop': 'Tiy7aJwWPvc',
    'desktop': 'SoAtyb11-0A',
    'mini-pc': 'AZcrU0-8QzU',
    'raspberry-pi': 'jvHymbpto1E',
    'nas': 'd53ZooI5TtM',
    'vps': '2JJ3wBHu4_0',
    'cloud': 'lVZjvw-u9V8',
    'container': '2JJ3wBHu4_0',
    'phone': '8l9VxXI28tY',
    'unknown': 'VHmBX7FnXw0',
}


def main(src: Path) -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for kind, pid in PHOTOS.items():
        with Image.open(src / f'{pid}.jpg') as im:
            im = ImageOps.exif_transpose(im).convert('RGB')
            if im.width > WIDTH:
                im = im.resize((WIDTH, round(im.height * WIDTH / im.width)), Image.LANCZOS)
            dest = OUT / f'{kind}.jpg'
            im.save(dest, 'JPEG', quality=78, optimize=True, progressive=True)
            print(f'{kind:13} {im.width}x{im.height} {dest.stat().st_size // 1024} KiB')


if __name__ == '__main__':
    main(Path(sys.argv[1]))
