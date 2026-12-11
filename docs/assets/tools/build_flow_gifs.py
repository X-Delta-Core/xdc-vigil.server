"""Stitches the frames captured by docs/assets/tools/vigil_flows_test.dart into the README GIFs.

The frames are the real Vigil widgets rendered by `flutter test` with the demo core and demo data (they are not a
recording of a running window). This script only crops, scales, adds a thin footer ("demo data", step n/N) and
cross-fades between steps, then writes optimised GIFs (shared palette, no dithering) to docs/assets/v1/flows/.

Usage (from the repository root):
    python docs/assets/tools/build_flow_gifs.py <frames folder>

Needs Pillow only. The captions of each GIF live in the README (translated), not in the pictures.
"""
import os
import sys

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
OUT = os.path.join(ROOT, "docs", "assets", "v1", "flows")
FONTS = os.path.join(os.path.dirname(__file__), "fonts")

BG = (7, 9, 10)
GOLD = (223, 189, 114)
MUTED = (140, 150, 153)


def font(size, bold=False):
    for name in ("C:/Windows/Fonts/consolab.ttf" if bold else "C:/Windows/Fonts/consola.ttf",
                 "/System/Library/Fonts/Menlo.ttc", "DejaVuSansMono.ttf"):
        try:
            return ImageFont.truetype(name, size)
        except OSError:
            continue
    return ImageFont.load_default()


def load(frames, name, crop=None):
    im = Image.open(os.path.join(frames, name)).convert("RGBA")
    if crop:
        im = im.crop(crop)
    return im


def footer(canvas, n, total, h, text="demo data"):
    d = ImageDraw.Draw(canvas)
    w, H = canvas.size
    d.rectangle([0, H - h, w, H], fill=BG)
    f = font(11)
    d.text((12, H - h + (h - 11) // 2 - 1), text, fill=MUTED, font=f)
    # step pips
    pw, gap = 18, 6
    x = w - 12 - total * (pw + gap) + gap
    y = H - h // 2
    for i in range(total):
        d.rounded_rectangle([x + i * (pw + gap), y - 2, x + i * (pw + gap) + pw, y + 2], 2,
                            fill=GOLD if i == n else (43, 51, 56))
    return canvas


def desktop_wallpaper(w, h):
    wall = Image.new("RGB", (w, h), (14, 22, 36))
    px = wall.load()
    for y in range(h):
        for x in range(w):
            t = (x / w) * 0.5 + (y / h) * 0.5
            px[x, y] = (int(16 + 20 * t), int(26 + 26 * t), int(44 + 38 * t))
    return wall


def desktop_canvas(frames, files, scale=0.64, size=(960, 668), footer_h=24, crop_h=1000, holds=None):
    """One canvas per file: the notch/capsule/drawer (transparent PNG) over a desktop wallpaper."""
    wall = desktop_wallpaper(*size).convert("RGBA")
    out = []
    for i, name in enumerate(files):
        im = load(frames, name)
        box = im.getchannel("A").getbbox()
        im = im.crop((box[0], box[1], box[2], min(box[3], crop_h)))
        im = im.resize((int(im.width * scale), int(im.height * scale)), Image.LANCZOS)
        c = wall.copy()
        c.alpha_composite(im, ((size[0] - im.width) // 2, 8))
        out.append(footer(c.convert("RGB"), i, len(files), footer_h))
    return out


def phone_canvas(frames, files, size=(390, 872), footer_h=28):
    out = []
    for i, name in enumerate(files):
        im = load(frames, name).convert("RGB").resize((390, 844), Image.LANCZOS)
        c = Image.new("RGB", size, BG)
        c.paste(im, (0, 0))
        out.append(footer(c, i, len(files), footer_h))
    return out


def fade(a, b, steps=3):
    return [Image.blend(a, b, (k + 1) / (steps + 1)) for k in range(steps)]


def save(canvases, name, hold=1900, first_hold=1500, fade_ms=70, steps=3, colors=96):
    seq, dur = [], []
    for i, c in enumerate(canvases):
        seq.append(c)
        dur.append(first_hold if i == 0 else hold)
        nxt = canvases[(i + 1) % len(canvases)]
        for f in fade(c, nxt, steps):
            seq.append(f)
            dur.append(fade_ms)
    # one shared palette from a montage of the key frames keeps the file small and the colours steady
    w, h = canvases[0].size
    strip = Image.new("RGB", (w, h * len(canvases)))
    for i, c in enumerate(canvases):
        strip.paste(c, (0, i * h))
    pal = strip.quantize(colors=colors, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
    q = [f.quantize(palette=pal, dither=Image.Dither.NONE) for f in seq]
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, name)
    q[0].save(path, save_all=True, append_images=q[1:], duration=dur, loop=0, optimize=True, disposal=1)
    kb = os.path.getsize(path) / 1024
    print(f"{name}: {w}x{h}, {len(seq)} frames, {kb:.0f} KB")
    if kb > 5000:
        raise SystemExit(f"{name} is over 5 MB")


def link_canvas(frames, size=(960, 640), footer_h=24):
    """Computer on the left, phone on the right: the QR code on the computer, then the phone's Computadores page."""
    steps = [("link-desk-00.png", "link-phone-00.png"), ("link-desk-01.png", "link-phone-01.png")]
    out = []
    wall = desktop_wallpaper(*size).convert("RGBA")
    for i, (d, p) in enumerate(steps):
        c = wall.copy()
        dim = load(frames, d)
        box = dim.getchannel("A").getbbox()
        dim = dim.crop((box[0], box[1], box[2], min(box[3], 1050)))
        s = 0.40
        dim = dim.resize((int(dim.width * s), int(dim.height * s)), Image.LANCZOS)
        c.alpha_composite(dim, (14, 40))
        ph = load(frames, p).convert("RGB").resize((286, 619), Image.LANCZOS)
        # phone body
        body = Image.new("RGBA", (ph.width + 14, ph.height + 14), (0, 0, 0, 0))
        bd = ImageDraw.Draw(body)
        bd.rounded_rectangle([0, 0, body.width - 1, body.height - 1], 26, fill=(20, 24, 26), outline=(60, 68, 72), width=2)
        mask = Image.new("L", ph.size, 0)
        ImageDraw.Draw(mask).rounded_rectangle([0, 0, ph.width - 1, ph.height - 1], 20, fill=255)
        body.paste(ph, (7, 7), mask)
        body = body.resize((int(body.width * 0.88), int(body.height * 0.88)), Image.LANCZOS)
        c.alpha_composite(body, (size[0] - body.width - 18, 40))
        d2 = ImageDraw.Draw(c)
        lab = font(12, True)
        d2.text((16, 14), "computer", fill=GOLD, font=lab)
        d2.text((size[0] - body.width - 18, 14), "phone", fill=GOLD, font=lab)
        out.append(footer(c.convert("RGB"), i, len(steps), footer_h))
    return out


def main():
    frames = sys.argv[1]
    save(phone_canvas(frames, ["pair-00.png", "pair-01.png", "pair-02.png", "pair-03.png"]), "pairing-phone.gif")
    save(phone_canvas(frames, [f"fleet-{i:02d}.png" for i in range(6)]),
         "fleet-alerts-phone.gif", hold=2100)
    save(phone_canvas(frames, [f"light-{i:02d}.png" for i in range(4)]), "glass-light-phone.gif", hold=2100)
    save(phone_canvas(frames, ["update-00.png", "update-01.png", "update-02.png"]), "update-phone.gif")
    save(desktop_canvas(frames, [f"desk-{i:02d}.png" for i in range(7)]), "desktop-fleet.gif", hold=2200)
    save(desktop_canvas(frames, [f"code-{i:02d}.png" for i in range(6)]), "desktop-add-code.gif", hold=2200)
    save(link_canvas(frames), "phone-computer-link.gif", hold=3200, first_hold=2400)


if __name__ == "__main__":
    main()
