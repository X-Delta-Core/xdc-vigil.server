# XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:e33f912fb7cb7d98 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
"""Prepares the server pictures in app/assets/servers/ (transparent PNG cut-outs) from the original Unsplash
downloads (credits in app/assets/servers/CREDITS.md; the Unsplash License allows changes).

Usage: python tools/server_photos.py <folder with the originals named <unsplash id>.jpg>

Needs Pillow and rembg (pip install "rembg[cpu]"; run it in a throw-away virtual environment). rembg downloads
its isnet-general-use model on first use. Check every result by eye afterwards.

- Machines: background removed with rembg (isnet-general-use), cropped to the machine and centred on a
  transparent 1024 px square. The NAS needs alpha matting (dark box on a white table).
- vps / cloud / unknown: data-centre photos with no single object to cut out (the real machine cannot be seen),
  so a rounded crop of the photo with a feathered edge, still on transparency. `container` is the vps picture."""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parent.parent / 'app' / 'assets' / 'servers'
SIDE = 1024
MARGIN = 0.06

# kind -> (Unsplash id, method, options)
PHOTOS = {
    'mac-mini': ('4Pxm-KB8R5U', 'cut', {}),
    'mac-studio': ('qI9Rm2jIwSc', 'cut', {}),
    'mac-pro': ('SJ3QpCzloV0', 'cut', {}),
    'imac': ('n0nbOyb2XcE', 'cut', {'close': 41}),  # smooths the ragged edge of the stand
    'macbook': ('psGV5KhidlY', 'cut', {}),
    'laptop': ('Tiy7aJwWPvc', 'cut', {}),
    'desktop': ('SoAtyb11-0A', 'cut', {}),
    'mini-pc': ('AZcrU0-8QzU', 'cut', {}),
    'raspberry-pi': ('jvHymbpto1E', 'cut', {}),
    'nas': ('d53ZooI5TtM', 'cut', {'matting': True}),
    'phone': ('8l9VxXI28tY', 'cut', {}),
    # (left, top, right, bottom) as fractions of the original
    'vps': ('2JJ3wBHu4_0', 'window', {'box': (0.30, 0.0, 0.68, 1.0)}),
    'cloud': ('lVZjvw-u9V8', 'window', {'box': (0.18, 0.0, 0.82, 1.0)}),
    'unknown': ('VHmBX7FnXw0', 'window', {'box': (0.18, 0.10, 1.0, 0.95)}),
}
ALIASES = {'container': 'vps'}


def place(img):
    """Centre on a transparent SIDE x SIDE square, longest side SIDE * (1 - 2 * MARGIN)."""
    scale = SIDE * (1 - 2 * MARGIN) / max(img.size)
    img = img.resize((round(img.width * scale), round(img.height * scale)), Image.LANCZOS)
    canvas = Image.new('RGBA', (SIDE, SIDE), (0, 0, 0, 0))
    canvas.alpha_composite(img, ((SIDE - img.width) // 2, (SIDE - img.height) // 2))
    return canvas


def cut(im, session, matting=False, close=0):
    from rembg import remove
    kw = dict(alpha_matting=True, alpha_matting_foreground_threshold=250, alpha_matting_background_threshold=20,
              alpha_matting_erode_size=8) if matting else dict(post_process_mask=True)
    out = remove(im, session=session, **kw)
    a = out.getchannel('A').point(lambda v: 0 if v < 24 else v)
    if close:
        # Morphological close (dilate, then erode): fills notches along a straight edge.
        a = a.filter(ImageFilter.MaxFilter(close)).filter(ImageFilter.MinFilter(close))
    # Fill holes: transparent areas enclosed by the machine (a dark screen, a shadowed panel) are part of it.
    solid = Image.new('L', (a.width + 2, a.height + 2), 0)
    solid.paste(a.point(lambda v: 255 if v > 40 else 0), (1, 1))
    ImageDraw.floodfill(solid, (0, 0), 128)
    holes = solid.crop((1, 1, a.width + 1, a.height + 1)).point(lambda v: 255 if v == 0 else 0)
    a = Image.composite(holes, a, holes).filter(ImageFilter.GaussianBlur(0.6))
    # Colours from the original photo (rembg blanks the pixels it removed, which would show in filled holes).
    out = im.convert('RGBA')
    out.putalpha(a)
    return out.crop(a.point(lambda v: 255 if v > 40 else 0).getbbox())


def window(im, box):
    w, h = im.size
    crop = im.crop((round(box[0] * w), round(box[1] * h), round(box[2] * w), round(box[3] * h))).convert('RGBA')
    r = round(min(crop.size) * 0.10)
    mask = Image.new('L', crop.size, 0)
    inset = round(min(crop.size) * 0.03)
    ImageDraw.Draw(mask).rounded_rectangle((inset, inset, crop.width - inset, crop.height - inset), radius=r, fill=255)
    crop.putalpha(mask.filter(ImageFilter.GaussianBlur(inset * 0.6)))
    return crop


def main(src: Path):
    from rembg import new_session
    session = new_session('isnet-general-use')
    OUT.mkdir(parents=True, exist_ok=True)
    for kind, (pid, method, opt) in PHOTOS.items():
        im = Image.open(src / f'{pid}.jpg').convert('RGB')
        im.thumbnail((2000, 2000), Image.LANCZOS)
        img = place(cut(im, session, opt.get('matting', False), opt.get('close', 0)) if method == 'cut' else window(im, opt['box']))
        # 256-colour palette with alpha, dithered: about a fifth of the size, no visible loss at app sizes.
        img = img.quantize(colors=256, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.FLOYDSTEINBERG)
        img.save(OUT / f'{kind}.png', optimize=True)
        print(f'{kind:13} {method:6} {(OUT / f"{kind}.png").stat().st_size // 1024} KiB', flush=True)
    for alias, kind in ALIASES.items():
        (OUT / f'{alias}.png').write_bytes((OUT / f'{kind}.png').read_bytes())
        print(f'{alias:13} copy of {kind}')


if __name__ == '__main__':
    main(Path(sys.argv[1]))
