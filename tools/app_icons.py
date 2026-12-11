# XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:09be2bd3bffbe613 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
"""Renders every Vigil icon and brand variant from docs/assets/brand/vigil-mark.svg.

Usage: python tools/app_icons.py          (needs Pillow: pip install pillow)

The mark is an eye whose pupil is a two-unit server stack. The SVG uses only paths made of M/L/H/V/A/Z with
circular arcs and `fill-rule="evenodd"`, which this script rasterises itself (no SVG library needed). Edit the
SVG, then run this script.

Writes:
  docs/assets/brand/vigil-mark-dark.svg, vigil-mark-light.svg       mark on near-black / on ivory
  docs/assets/brand/vigil-logo.svg, vigil-logo-dark.svg, vigil-logo-light.svg   mark + wordmark "Vigil"
  app/assets/brand/vigil-mark.png (+ 2.0x, 3.0x)                    in-app header
  app/windows/runner/resources/app_icon.ico                         16-256 px (app, tray, Inno Setup installer)
  app/macos/Runner/Assets.xcassets/AppIcon.appiconset/              rounded square on Apple's grid
  app/macos/packaging/VolumeIcon.icns                               icon of the mounted DMG
  app/ios/Runner/Assets.xcassets/AppIcon.appiconset/                full square, no transparency (App Store rule)
  app/ios/Runner/Assets.xcassets/LaunchImage.imageset/              launch screen mark
  app/android/app/src/main/res/mipmap-*/ic_launcher*.png            legacy + adaptive layers (+ monochrome)
  app/android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml, values/ic_launcher_background.xml
  app/android/app/src/main/res/drawable*/launch_background.xml      splash: mark on graphite
  docs/assets/brand/vigil-mark-1024.png, vigil-icon-1024.png, vigil-icon-512.png   high-quality PNG masters
  app/android/app/src/main/res/drawable-*/ic_stat_vigil.png         Android notification (status bar) icon
  docs/assets/brand/linux/hicolor/*/apps/xdc-vigil.png              Linux icon theme set
  docs/assets/brand/web/                                            favicon.ico/png, apple-touch, manifest icons

The Windows window, taskbar and tray icon is app_icon.ico (the tray loads the same resource). Run it through
docs/assets/tools/build_icons.py or directly."""
import json
import math
import re
import xml.etree.ElementTree as ET
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
APP = ROOT / 'app'
BRAND = ROOT / 'docs' / 'assets' / 'brand'
MARK_SVG = BRAND / 'vigil-mark.svg'

GRAPHITE = (15, 19, 21)          # #0F1315, the app's surface: icon tiles
INK = (7, 9, 10)                 # #07090A, the app's background: dark variants
IVORY = (244, 241, 234)          # light variant background
GOLD_DARK = '#8A6420'            # mark on light backgrounds (contrast)
TEXT = '#ECEFEC'
MASTER = 2048                    # drawn large, then scaled down (anti-aliasing)
SVG_NS = {'s': 'http://www.w3.org/2000/svg'}


# ── SVG subset: paths with M/L/H/V/A/Z, circular arcs, even-odd fill ─────────────────────────────────────────

def _arc(p0, r, large, sweep, p1, steps=96):
    """Points of an SVG circular arc (rx == ry, no rotation) from p0 to p1, endpoint parameterisation."""
    (x1, y1), (x2, y2) = p0, p1
    dx, dy = (x1 - x2) / 2, (y1 - y2) / 2
    d2 = dx * dx + dy * dy
    r = max(r, math.sqrt(d2))
    k = math.sqrt(max(r * r - d2, 0) / d2) if d2 else 0
    if large == sweep:
        k = -k
    cx, cy = k * dy + (x1 + x2) / 2, -k * dx + (y1 + y2) / 2
    a1 = math.atan2(y1 - cy, x1 - cx)
    a2 = math.atan2(y2 - cy, x2 - cx)
    da = a2 - a1
    if sweep and da < 0:
        da += 2 * math.pi
    elif not sweep and da > 0:
        da -= 2 * math.pi
    n = max(8, int(steps * abs(da) / math.pi))
    return [(cx + r * math.cos(a1 + da * i / n), cy + r * math.sin(a1 + da * i / n)) for i in range(1, n + 1)]


def parse_path(d):
    """Subpaths (lists of points) of an absolute M/L/H/V/A/Z path."""
    tokens = re.findall(r'[MLHVAZ]|-?\d+(?:\.\d+)?', d)
    subs, cur, x, y, i, cmd = [], [], 0.0, 0.0, 0, None
    while i < len(tokens):
        if re.match(r'[MLHVAZ]', tokens[i]):
            cmd = tokens[i]
            i += 1
            if cmd == 'Z':
                if cur:
                    subs.append(cur)
                cur = []
                continue
        num = lambda j: float(tokens[i + j])  # noqa: E731
        if cmd == 'M':
            if cur:
                subs.append(cur)
            x, y = num(0), num(1)
            cur = [(x, y)]
            i += 2
            cmd = 'L'
        elif cmd == 'L':
            x, y = num(0), num(1)
            cur.append((x, y))
            i += 2
        elif cmd == 'H':
            x = num(0)
            cur.append((x, y))
            i += 1
        elif cmd == 'V':
            y = num(0)
            cur.append((x, y))
            i += 1
        elif cmd == 'A':
            r, large, sweep, nx, ny = num(0), int(num(3)), int(num(4)), num(5), num(6)
            cur.extend(_arc((x, y), r, large, sweep, (nx, ny)))
            x, y = nx, ny
            i += 7
        else:
            raise SystemExit(f'unsupported path data near {tokens[i]!r}')
    if cur:
        subs.append(cur)
    return subs


def load_mark():
    root = ET.parse(MARK_SVG).getroot()
    vb = [float(v) for v in root.get('viewBox').split()]
    paths = [p.get('d') for p in root.iter('{http://www.w3.org/2000/svg}path')]
    stops = []
    for s in root.iter('{http://www.w3.org/2000/svg}stop'):
        c = s.get('stop-color').lstrip('#')
        stops.append((float(s.get('offset')), tuple(int(c[k:k + 2], 16) for k in (0, 2, 4))))
    return vb, paths, stops


VIEWBOX, PATHS, STOPS = load_mark()


def mark_mask(size, box):
    """L-mode mask of the mark drawn into `box` (x, y, w) of a size x size canvas (even-odd per path)."""
    vx, vy, vw, _ = VIEWBOX
    bx, by, bw = box
    k = bw / vw
    out = Image.new('L', (size, size), 0)
    for d in PATHS:
        layer = Image.new('L', (size, size), 0)
        for sub in parse_path(d):
            m = Image.new('L', (size, size), 0)
            ImageDraw.Draw(m).polygon([(bx + (px - vx) * k, by + (py - vy) * k) for px, py in sub], fill=255)
            layer = ImageChops.logical_xor(layer.convert('1'), m.convert('1')).convert('L')
        out = ImageChops.lighter(out, layer)
    return out


def gradient(size):
    """The mark's diagonal gold gradient (stops read from the SVG)."""
    small = Image.new('RGB', (256, 256))
    px = small.load()
    for j in range(256):
        for i in range(256):
            t = (i + j) / 510
            for (t0, c0), (t1, c1) in zip(STOPS, STOPS[1:]):
                if t0 <= t <= t1:
                    u = (t - t0) / (t1 - t0) if t1 > t0 else 0
                    px[i, j] = tuple(round(a + (b - a) * u) for a, b in zip(c0, c1))
                    break
    return small.resize((size, size), Image.BICUBIC)


def mark_image(size, scale=1.0, colour=None):
    """RGBA: the mark on transparent, filling `scale` of the canvas (centred)."""
    w = size * scale
    off = (size - w) / 2
    mask = mark_mask(size, (off, off, w))
    fill = Image.new('RGBA', (size, size), colour) if colour else gradient(size).convert('RGBA')
    fill.putalpha(mask)
    return fill


def tile(px, radius=0.0, inset=0.0, opaque=False, background=GRAPHITE):
    """Background (rounded) square with the mark; drawn at MASTER, scaled to px."""
    m = MASTER
    img = Image.new('RGBA', (m, m), (0, 0, 0, 0))
    pad = m * inset
    ImageDraw.Draw(img).rounded_rectangle((pad, pad, m - pad, m - pad), radius=(m - 2 * pad) * radius, fill=background + (255,))
    inner = round(m - 2 * pad)
    # The eye is 70 % of the SVG's width; at tiny sizes it is drawn larger so the pupil stays visible.
    scale = 1.18 if px <= 24 else 1.02
    img.alpha_composite(mark_image(inner, scale), (round(pad), round(pad)))
    out = img.resize((px, px), Image.LANCZOS)
    if opaque:
        bg = Image.new('RGB', out.size, background)
        bg.paste(out, mask=out.getchannel('A'))
        return bg
    return out


def save_png(img, path):
    path.parent.mkdir(parents=True, exist_ok=True)
    img.save(path, 'PNG', optimize=True)
    print(f'{path.relative_to(ROOT)}  {img.width}x{img.height}')


# ── brand variants (SVG) ─────────────────────────────────────────────────────────────────────────────────────

def brand_svgs():
    src = MARK_SVG.read_text(encoding='utf-8')
    group = re.search(r'<g id="vigil-mark".*?</g>', src, re.S).group(0)
    defs = re.search(r'<defs>.*?</defs>', src, re.S).group(0)
    light_group = group.replace('url(#vigil-gold)', GOLD_DARK)

    def svg(w, h, body, label):
        return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {h}" width="{w}" height="{h}" role="img" '
                f'aria-label="{label}">\n  <!-- Generated by tools/app_icons.py from vigil-mark.svg. -->\n{body}\n</svg>\n')

    def bg(w, h, rgb):
        return f'  <rect width="{w}" height="{h}" rx="{round(min(w, h) * 0.22)}" fill="#%02X%02X%02X"/>' % rgb

    def word(x, y, colour):
        return (f'  <text x="{x}" y="{y}" font-family="Fraunces, \'Iowan Old Style\', Georgia, serif" font-style="italic" '
                f'font-weight="500" font-size="560" letter-spacing="-8" fill="{colour}">Vigil</text>')

    out = {
        'vigil-mark-dark.svg': svg(1024, 1024, f'  {defs}\n{bg(1024, 1024, INK)}\n  {group}', 'XDC Vigil'),
        'vigil-mark-light.svg': svg(1024, 1024, f'{bg(1024, 1024, IVORY)}\n  {light_group}', 'XDC Vigil'),
        # Logo: mark (1024 units) followed by the wordmark, on one baseline-centred row.
        'vigil-logo.svg': svg(2600, 1024, f'  {defs}\n  {group}\n{word(1000, 712, "url(#vigil-gold)")}', 'Vigil'),
        'vigil-logo-dark.svg': svg(2600, 1024, f'  {defs}\n  <rect width="2600" height="1024" fill="#%02X%02X%02X"/>\n  {group}\n{word(1000, 712, TEXT)}' % INK, 'Vigil'),
        'vigil-logo-light.svg': svg(2600, 1024, f'  <rect width="2600" height="1024" fill="#%02X%02X%02X"/>\n  {light_group}\n{word(1000, 712, "#14110A")}' % IVORY, 'Vigil'),
    }
    for name, text in out.items():
        (BRAND / name).write_text(text, encoding='utf-8', newline='\n')
        print(f'{(BRAND / name).relative_to(ROOT)}')


# ── platform icons ───────────────────────────────────────────────────────────────────────────────────────────

def in_app():
    folder = APP / 'assets' / 'brand'
    for scale, sub in ((1, ''), (2, '2.0x/'), (3, '3.0x/')):
        save_png(mark_image(MASTER).resize((96 * scale, 96 * scale), Image.LANCZOS), folder / f'{sub}vigil-mark.png')


def windows():
    sizes = [16, 20, 24, 32, 40, 48, 64, 96, 128, 256]
    frames = [tile(s, radius=0.22) for s in sizes]
    path = APP / 'windows' / 'runner' / 'resources' / 'app_icon.ico'
    frames[-1].save(path, format='ICO', sizes=[(s, s) for s in sizes], append_images=frames[:-1])
    print(f'{path.relative_to(ROOT)}  {sizes}')


def mac_tile(px):
    # macOS grid: 824 px rounded square (radius 185) centred in 1024.
    return tile(px, radius=185 / 824, inset=100 / 1024)


def apple(folder, rounded):
    """Sizes and file names come from each set's Contents.json."""
    contents = json.loads((folder / 'Contents.json').read_text(encoding='utf-8'))
    done = set()
    for image in contents['images']:
        name = image.get('filename')
        if not name or name in done:
            continue
        done.add(name)
        px = round(float(image['size'].split('x')[0]) * float(image['scale'].rstrip('x')))
        save_png(mac_tile(px) if rounded else tile(px, opaque=True), folder / name)


def dmg_icon():
    path = APP / 'macos' / 'packaging' / 'VolumeIcon.icns'
    path.parent.mkdir(parents=True, exist_ok=True)
    mac_tile(1024).save(path, format='ICNS', sizes=[(16, 16), (32, 32), (64, 64), (128, 128), (256, 256), (512, 512), (1024, 1024)])
    print(f'{path.relative_to(ROOT)}')


def ios_launch():
    folder = APP / 'ios' / 'Runner' / 'Assets.xcassets' / 'LaunchImage.imageset'
    big = mark_image(MASTER)
    for name, px in (('LaunchImage.png', 168), ('LaunchImage@2x.png', 336), ('LaunchImage@3x.png', 504)):
        save_png(big.resize((px, px), Image.LANCZOS), folder / name)
    sb = APP / 'ios' / 'Runner' / 'Base.lproj' / 'LaunchScreen.storyboard'
    text = sb.read_text(encoding='utf-8')
    text = re.sub(r'(<image name="LaunchImage" )width="\d+" height="\d+"', r'\1width="168" height="168"', text)
    r, g, b = (c / 255 for c in INK)
    text = re.sub(r'<color key="backgroundColor" red="[^"]+" green="[^"]+" blue="[^"]+"',
                  f'<color key="backgroundColor" red="{r:.4f}" green="{g:.4f}" blue="{b:.4f}"', text)
    sb.write_text(text, encoding='utf-8', newline='\n')
    print(f'{sb.relative_to(ROOT)}  (background #07090A)')


def android():
    res = APP / 'android' / 'app' / 'src' / 'main' / 'res'
    big = mark_image(MASTER, 0.78)  # adaptive: the eye (70 % of the SVG) stays inside the 66/108 dp safe zone
    mono = mark_image(MASTER, 0.78, colour=(255, 255, 255, 255))
    for name, k in {'mdpi': 1.0, 'hdpi': 1.5, 'xhdpi': 2.0, 'xxhdpi': 3.0, 'xxxhdpi': 4.0}.items():
        save_png(tile(round(48 * k), radius=0.22), res / f'mipmap-{name}' / 'ic_launcher.png')
        fg = round(108 * k)
        save_png(big.resize((fg, fg), Image.LANCZOS), res / f'mipmap-{name}' / 'ic_launcher_foreground.png')
        save_png(mono.resize((fg, fg), Image.LANCZOS), res / f'mipmap-{name}' / 'ic_launcher_monochrome.png')
        save_png(mark_image(MASTER).resize((round(160 * k), round(160 * k)), Image.LANCZOS), res / f'mipmap-{name}' / 'launch_mark.png')
    anydpi = res / 'mipmap-anydpi-v26'
    anydpi.mkdir(parents=True, exist_ok=True)
    (anydpi / 'ic_launcher.xml').write_text(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<!-- Generated by tools/app_icons.py. -->\n'
        '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
        '    <background android:drawable="@color/ic_launcher_background"/>\n'
        '    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>\n'
        '    <monochrome android:drawable="@mipmap/ic_launcher_monochrome"/>\n'
        '</adaptive-icon>\n', encoding='utf-8', newline='\n')
    (res / 'values' / 'ic_launcher_background.xml').write_text(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<!-- Generated by tools/app_icons.py: behind the adaptive icon and the splash. -->\n'
        '<resources>\n'
        '    <color name="ic_launcher_background">#%02X%02X%02X</color>\n'
        '    <color name="launch_background">#%02X%02X%02X</color>\n'
        '</resources>\n' % (GRAPHITE + INK), encoding='utf-8', newline='\n')
    splash = ('<?xml version="1.0" encoding="utf-8"?>\n'
              '<!-- Generated by tools/app_icons.py: the Vigil mark on the app background. -->\n'
              '<layer-list xmlns:android="http://schemas.android.com/apk/res/android">\n'
              '    <item android:drawable="@color/launch_background" />\n'
              '    <item>\n'
              '        <bitmap android:gravity="center" android:src="@mipmap/launch_mark" />\n'
              '    </item>\n'
              '</layer-list>\n')
    for folder in ('drawable', 'drawable-v21'):
        (res / folder / 'launch_background.xml').write_text(splash, encoding='utf-8', newline='\n')
    print('android: adaptive icon, monochrome layer, splash')


def masters():
    """High-quality PNG masters: the mark on transparent and the app tile at 1024 and 512 px."""
    save_png(mark_image(MASTER).resize((1024, 1024), Image.LANCZOS), BRAND / 'vigil-mark-1024.png')
    save_png(mac_tile(1024), BRAND / 'vigil-icon-1024.png')
    save_png(tile(512, radius=0.22), BRAND / 'vigil-icon-512.png')


def notification():
    """Android small notification icon: a white silhouette of the mark (the system tints it), 24 dp."""
    res = APP / 'android' / 'app' / 'src' / 'main' / 'res'
    big = mark_image(MASTER, 0.94, colour=(255, 255, 255, 255))
    for name, k in {'mdpi': 1.0, 'hdpi': 1.5, 'xhdpi': 2.0, 'xxhdpi': 3.0, 'xxxhdpi': 4.0}.items():
        px = round(24 * k)
        save_png(big.resize((px, px), Image.LANCZOS), res / f'drawable-{name}' / 'ic_stat_vigil.png')


def linux():
    """Freedesktop hicolor theme: docs/assets/brand/linux/hicolor/<n>x<n>/apps/xdc-vigil.png (the app has no
    linux/ runner yet; a package copies this folder to /usr/share/icons)."""
    for px in (16, 24, 32, 48, 64, 128, 256, 512):
        save_png(tile(px, radius=0.22), BRAND / 'linux' / 'hicolor' / f'{px}x{px}' / 'apps' / 'xdc-vigil.png')


def web():
    """Favicon and web-app manifest set (the app has no web/ runner yet; the site or a PWA copies this folder)."""
    folder = BRAND / 'web'
    save_png(tile(16, radius=0.22), folder / 'favicon-16.png')
    save_png(tile(32, radius=0.22), folder / 'favicon-32.png')
    save_png(tile(180, opaque=True), folder / 'apple-touch-icon.png')
    save_png(tile(192, radius=0.22), folder / 'icon-192.png')
    save_png(tile(512, radius=0.22), folder / 'icon-512.png')
    # Maskable: full bleed, the mark inside the 80 % safe zone.
    m = Image.new('RGB', (512, 512), GRAPHITE)
    mk = mark_image(MASTER, 0.78).resize((512, 512), Image.LANCZOS)
    m.paste(mk, (0, 0), mk)
    save_png(m, folder / 'icon-maskable-512.png')
    frames = [tile(s, radius=0.22) for s in (16, 32, 48)]
    frames[-1].save(folder / 'favicon.ico', format='ICO', sizes=[(16, 16), (32, 32), (48, 48)], append_images=frames[:-1])
    (folder / 'site.webmanifest').write_text(json.dumps({
        'name': 'XDC Vigil', 'short_name': 'Vigil', 'background_color': '#07090A', 'theme_color': '#07090A', 'display': 'standalone',
        'icons': [{'src': 'icon-192.png', 'sizes': '192x192', 'type': 'image/png'},
                  {'src': 'icon-512.png', 'sizes': '512x512', 'type': 'image/png'},
                  {'src': 'icon-maskable-512.png', 'sizes': '512x512', 'type': 'image/png', 'purpose': 'maskable'}],
    }, indent=2) + '\n', encoding='utf-8', newline='\n')
    print(f'{(folder / "site.webmanifest").relative_to(ROOT)}')


if __name__ == '__main__':
    brand_svgs()
    masters()
    in_app()
    windows()
    apple(APP / 'macos' / 'Runner' / 'Assets.xcassets' / 'AppIcon.appiconset', rounded=True)
    dmg_icon()
    apple(APP / 'ios' / 'Runner' / 'Assets.xcassets' / 'AppIcon.appiconset', rounded=False)
    ios_launch()
    android()
    notification()
    linux()
    web()