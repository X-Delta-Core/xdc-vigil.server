#!/usr/bin/env python3
"""Generates the documentation SVGs of Vigil (docs/assets/v1/*.svg) in the X Delta Core identity.

Same palette, fonts and patterns as the XDC Keel documentation (docs/brand/tools in xdc-dash.server):
xdc_style.py and the fonts are copied from there. Every SVG is pure SVG with SMIL/CSS animation, so
it renders the same inside an <img> on GitHub. Output goes to a versioned folder: when the visuals
change, raise VERSION and update the paths in the .md files, so no browser or image cache shows an
old version.

Every card that carries text exists in each documentation language: English (-en) and European
Portuguese (-pt) are written inline below; Brazilian Portuguese (-br), Spanish (-es), French (-fr)
and German (-de) come from docs/assets/tools/i18n/<code>.py, one STRINGS dict per language with the
same keys and tuple shapes as the inline English entries. The architecture and design-system boards
keep their English file names (arch-overview.svg, ds-palette.svg, ...) and get a -<code> suffix in
the other languages. Language buttons are language-neutral.
Every file is checked with xml.dom.minidom before it is written.

    python docs/assets/tools/build_docs_assets.py

The screens drawn here are concept illustrations with demo data, not screenshots.
"""
from __future__ import annotations

import math
import random
import sys
from pathlib import Path
from xml.dom import minidom

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

from xdc_style import (AMBER, BG, CARD, CARD2, CORAL, EDGE, EDGE2, GOLD, GOLD_D, GOLD_L, GREEN,  # noqa: E402
                       IVORY, MONO, MUTED, SANS, SERIF, SLATE, SOFT, TXT, anim, card, doc, esc,
                       gold_defs, n, n2, pill, text_w)

VERSION = "v1"
OUT = HERE.parent / VERSION
TAU = math.tau
BLACK = "#000000"
LANGS = ("en", "pt", "br", "es", "fr", "de")
_count = {"n": 0, "kb": 0.0}

# Translations beyond en/pt: docs/assets/tools/i18n/<code>.py defines STRINGS = {key: value}.
EXTRA: dict[str, dict] = {}
for _code in LANGS[1:]:            # pt.py holds only the board strings; the others hold everything
    _f = HERE / "i18n" / f"{_code}.py"
    if not _f.exists():
        continue                    # tr() stops with the missing key when that language is built
    _ns: dict = {}
    exec(compile(_f.read_text(encoding="utf-8"), str(_f), "exec"), _ns)
    EXTRA[_code] = _ns["STRINGS"]


def tr(lang: str, key: str, base: dict):
    """The inline value for en/pt, otherwise the value from the language's i18n file."""
    if lang in base:
        return base[lang]
    try:
        return EXTRA[lang][key]
    except KeyError:
        raise SystemExit(f"i18n/{lang}.py: missing key {key!r}") from None


def suffix(lang: str) -> str:
    """English boards keep their original names; other languages get -<code>."""
    return "" if lang == "en" else f"-{lang}"


# Short strings used inside several cards.
MISC = {
    "en": {"concept_tag": "CONCEPT · DEMO DATA", "concept_alt": "concept illustration with demo data",
           "header_reason": "api-eu-01 · disk 86 %", "header_signed": "Signed requests",
           "ring_reason": "disk 86 %", "fleet_agent": "agent"},
    "pt": {"concept_tag": "CONCEITO · DADOS DE DEMONSTRAÇÃO", "concept_alt": "ilustração de conceito com dados de demonstração",
           "header_reason": "api-eu-01 · disco 86 %", "header_signed": "Pedidos assinados",
           "ring_reason": "disco 86 %", "fleet_agent": "agente"},
}


def misc(lang: str, key: str) -> str:
    return tr(lang, "misc", MISC)[key]


def write(name: str, svg: str) -> None:
    minidom.parseString(svg.encode("utf-8"))          # fails here if the XML is broken
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / name).write_text(svg, encoding="utf-8")
    _count["n"] += 1
    _count["kb"] += len(svg.encode()) / 1024


def t(x, y, s, size, weight=400, fill=TXT, family=SANS, extra=""):
    return (f'<text x="{n(x)}" y="{n(y)}" font-family="{family}" font-size="{size}" font-weight="{weight}" '
            f'fill="{fill}"{extra}>{esc(s)}</text>')


FADE = (".f{opacity:0;animation:in .9s cubic-bezier(.2,.7,.2,1) forwards}"
        "@keyframes in{from{opacity:0;transform:translateY(10px)}to{opacity:1;transform:none}}")


def fade(i: int, inner: str) -> str:
    return f'<g class="f" style="animation-delay:{0.12 * i:.2f}s">{inner}</g>'


def orbit_lines(cx, cy, rings, seed=1):
    rnd = random.Random(seed)
    out = []
    for rx, ry, rot, dur in rings:
        path = f"M{n(cx - rx)} {cy}a{rx} {ry} 0 1 0 {2 * rx} 0a{rx} {ry} 0 1 0 {-2 * rx} 0"
        b = rnd.uniform(0, dur)
        out.append(f'<g transform="rotate({rot} {cx} {cy})"><ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}" '
                   f'stroke="#FFFFFF" stroke-opacity=".07"/>'
                   f'<circle r="9" fill="{GOLD}" opacity=".14"><animateMotion dur="{dur}s" begin="-{b:.1f}s" '
                   f'repeatCount="indefinite" path="{path}"/></circle>'
                   f'<circle r="2.6" fill="{GOLD_L}"><animateMotion dur="{dur}s" begin="-{b:.1f}s" '
                   f'repeatCount="indefinite" path="{path}"/></circle></g>')
    return "".join(out)


SHINE = (f'<linearGradient id="shine" x1="0" x2="1" gradientUnits="objectBoundingBox">'
         f'<stop offset="0" stop-color="{GOLD_D}"/><stop offset=".45" stop-color="{GOLD}"/>'
         f'<stop offset=".55" stop-color="#FFF1CF"/><stop offset=".65" stop-color="{GOLD}"/><stop offset="1" stop-color="{GOLD_D}"/>'
         f'<animateTransform attributeName="gradientTransform" type="translate" values="-1 0;1 0" dur="5s" repeatCount="indefinite"/>'
         f'</linearGradient>')


VIGIL_MARK_PATHS = (  # docs/assets/brand/vigil-mark.svg (1024 box): an eye whose pupil is a two-unit server stack
    "M152 512 A384.2 384.2 0 0 1 872 512 A384.2 384.2 0 0 1 152 512 Z M240 512 A311.2 311.2 0 0 1 784 512 A311.2 311.2 0 0 1 240 512 Z",
    "M412 420 H612 A20 20 0 0 1 632 440 V482 A20 20 0 0 1 612 502 H412 A20 20 0 0 1 392 482 V440 A20 20 0 0 1 412 420 Z "
    "M581 461 A13 13 0 1 0 607 461 A13 13 0 1 0 581 461 Z",
    "M412 522 H612 A20 20 0 0 1 632 542 V584 A20 20 0 0 1 612 604 H412 A20 20 0 0 1 392 584 V542 A20 20 0 0 1 412 522 Z "
    "M581 563 A13 13 0 1 0 607 563 A13 13 0 1 0 581 563 Z",
)


def vigil_mark(x, y, w, fill=None):
    """The XDC Vigil mark centred on x,y; w is the eye's width in px (its height is about 0.69 w).
    Same paths and gold gradient as docs/assets/brand/vigil-mark.svg (keep them in step with tools/app_icons.py)."""
    k = w / 720
    paint = fill or "url(#vigilg)"
    defs = ("" if fill else '<defs><linearGradient id="vigilg" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#F3DFA9"/>'
            '<stop offset=".5" stop-color="#CFA95F"/><stop offset="1" stop-color="#9A7532"/></linearGradient></defs>')
    return (defs + f'<g transform="translate({n(x)} {n(y)}) scale({k:.5f}) translate(-512 -512)" fill="{paint}" fill-rule="evenodd">'
            + "".join(f'<path d="{d}"/>' for d in VIGIL_MARK_PATHS) + "</g>")


def mark(x, y, s=1.0):
    """The gold X of the X Delta Core mark, centred on x,y; s=1 is about 32 px tall. No longer drawn on the
    Vigil cards (they carry the Vigil mark); kept for reference."""
    k = 0.042 * s
    return ('<defs><linearGradient id="markg" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#f3dfa9"/>'
            '<stop offset=".5" stop-color="#cfa95f"/><stop offset="1" stop-color="#9a7532"/></linearGradient></defs>'
            f'<g transform="translate({n(x)} {n(y)}) scale({k:.4f}) translate(-500 -502)" fill="url(#markg)">'
            '<path d="M153 160H372L498 343L615 493L868 845H645L507 640L393 500Z"/>'
            '<path d="M642 160H850L627 471L522 338Z"/><path d="M377 520L490 653L363 845H142Z"/></g>')


def vigil_title(x, y, size, anchor="start"):
    a = f' text-anchor="{anchor}"' if anchor != "start" else ""
    return (f'<text x="{n(x)}" y="{n(y)}"{a} font-family="{SANS}" font-size="{size}" font-weight="800" '
            f'letter-spacing="{n(-size * 0.032)}" fill="{TXT}">XDC <tspan font-family="{SERIF}" font-style="italic" '
            f'font-weight="500" fill="url(#shine)">Vigil</tspan></text>')


# ───────────────────────── icons (1.6 stroke, centred on 0,0, ~16 px) ─────────────────────────
IC = {
    "qr": ('<rect x="-8" y="-8" width="6.5" height="6.5" rx="1"/><rect x="1.5" y="-8" width="6.5" height="6.5" rx="1"/>'
           '<rect x="-8" y="1.5" width="6.5" height="6.5" rx="1"/><path d="M1.5 1.5h2.5v2.5M8 1.5V8H4.5M1.5 6.5V8"/>'),
    "phone": '<rect x="-5.5" y="-8.5" width="11" height="17" rx="2.5"/><path d="M-1.5 5.5h3"/>',
    "laptop": '<rect x="-7" y="-6" width="14" height="9" rx="1.2"/><path d="M-9 5.5h18"/>',
    "shield": '<path d="M0-8 6.5-5.5V0c0 4-2.8 6.6-6.5 8C-3.7 6.6-6.5 4-6.5 0v-5.5z"/><path d="m-2.8 0 2 2 3.6-3.8"/>',
    "lock": '<rect x="-6.5" y="-1.5" width="13" height="9.5" rx="2"/><path d="M-4-1.5V-4a4 4 0 0 1 8 0v2.5"/>',
    "key": '<circle cx="-3.5" cy="0" r="4"/><path d="M.5 0H8M5 0v3M8 0v2.5"/>',
    "grid": ('<rect x="-7" y="-7" width="6" height="6" rx="1.5"/><rect x="1" y="-7" width="6" height="6" rx="1.5"/>'
             '<rect x="-7" y="1" width="6" height="6" rx="1.5"/><rect x="1" y="1" width="6" height="6" rx="1.5"/>'),
    "check": '<circle r="7.5"/><path d="m-3.5 0 2.5 2.5 4.5-5"/>',
    "server": '<rect x="-7.5" y="-7" width="15" height="6" rx="1.5"/><rect x="-7.5" y="1" width="15" height="6" rx="1.5"/><path d="M-4.5-4h.01M-4.5 4h.01"/>',
    "doc": '<path d="M-5.5-8h7l4 4v12h-11z"/><path d="M-2.5-1h5M-2.5 3h5"/>',
    "eye": '<path d="M-8.5 0C-6-4.5-3-6.5 0-6.5S6-4.5 8.5 0C6 4.5 3 6.5 0 6.5S-6 4.5-8.5 0z"/><circle r="2.5"/>',
    "download": '<path d="M0-8v10M-4.5-2.5 0 2l4.5-4.5M-7.5 4.5v3h15v-3"/>',
    "desktop": '<rect x="-8" y="-7" width="16" height="11" rx="1.5"/><path d="M-3 7.5h6M0 4v3.5"/>',
}


def icon(key, x, y, scale=1.0, color=GOLD, width=1.6):
    return (f'<g transform="translate({n(x)} {n(y)}) scale({scale})" stroke="{color}" stroke-width="{width}" '
            f'stroke-linecap="round" stroke-linejoin="round" fill="none">{IC[key]}</g>')


# ───────────────────────── machine images (line art, ~40 px at scale 1) ─────────────────────────
DEVICES = {
    "laptop": ('<rect x="-15" y="-12" width="30" height="20" rx="2"/><path d="M-11-8h22v12h-22z" stroke-opacity=".4"/>'
               '<path d="M-20 9h40l-2.5 3.5h-35z"/>'),
    "mini": ('<rect x="-17" y="-6" width="34" height="12" rx="4"/><path d="M-13 6v1.5M13 6v1.5"/>'
             '<circle cx="11" cy="0" r="1" fill="currentColor"/><path d="M-11 0h8" stroke-opacity=".45"/>'),
    "desktop": ('<rect x="-18" y="-14" width="36" height="24" rx="2.2"/><path d="M-14-10h28v16h-28z" stroke-opacity=".4"/>'
                '<path d="M-3 10v5M-9 15.5h18"/>'),
    "rack": ('<rect x="-18" y="-15" width="36" height="8.5" rx="1.6"/><rect x="-18" y="-4.25" width="36" height="8.5" rx="1.6"/>'
             '<rect x="-18" y="6.5" width="36" height="8.5" rx="1.6"/>'
             '<path d="M-13-10.75h.01M-13 0h.01M-13 10.75h.01M2-10.75h11M2 0h11M2 10.75h11" stroke-opacity=".7"/>'),
    "vps": ('<path d="M-12 4a7 7 0 0 1 1-13.9A9.5 9.5 0 0 1 7.5-8 6 6 0 0 1 12 4z"/>'
            '<rect x="-9" y="7" width="18" height="5" rx="1.2"/><rect x="-9" y="13.5" width="18" height="5" rx="1.2" stroke-opacity=".6"/>'),
    "board": ('<rect x="-18" y="-12" width="36" height="24" rx="2.4"/><rect x="-6" y="-5" width="11" height="11" rx="1.4"/>'
              '<path d="M-14-12v-2.5M-10-12v-2.5M-6-12v-2.5M-2-12v-2.5M2-12v-2.5M6-12v-2.5M10-12v-2.5M14-12v-2.5"/>'
              '<rect x="9" y="-1" width="6" height="8" rx="1" stroke-opacity=".6"/>'),
}


def device(kind, x, y, scale=1.0, color=GOLD, width=1.4):
    return (f'<g transform="translate({n(x)} {n(y)}) scale({scale})" stroke="{color}" color="{color}" '
            f'stroke-width="{n2(width / scale)}" stroke-linecap="round" stroke-linejoin="round" fill="none">{DEVICES[kind]}</g>')


# ───────────────────────── the server ring ─────────────────────────
def ring(cx, cy, r, vals, w=5.0, gap=3.5, begin=0.0, warn=85):
    """Three concentric rings: disk (outside, sage), memory (ivory), CPU (inside, gold).
    Amber replaces the colour from `warn` percent. Draws in once and stays."""
    out = []
    for i, (v, col) in enumerate(zip(vals, (GREEN, IVORY, GOLD))):
        rr = r - i * (w + gap)
        c = TAU * rr
        colr = AMBER if v >= warn else col
        dash = f"{n(v / 100 * c)} {n(c)}"
        out.append(f'<circle cx="{n(cx)}" cy="{n(cy)}" r="{n(rr)}" stroke="{EDGE2}" stroke-opacity=".55" stroke-width="{w}"/>'
                   f'<circle cx="{n(cx)}" cy="{n(cy)}" r="{n(rr)}" stroke="{colr}" stroke-width="{w}" stroke-linecap="round" '
                   f'stroke-dasharray="{dash}" transform="rotate(-90 {n(cx)} {n(cy)})">'
                   f'<animate attributeName="stroke-dasharray" dur="1.6s" begin="{n2(begin + i * 0.15)}s" fill="freeze" '
                   f'values="0 {n(c)};{dash}" calcMode="spline" keyTimes="0;1" keySplines=".2 .7 .2 1"/></circle>')
    return "".join(out)


# ───────────────────────── notch symbols ─────────────────────────
def sym(kind, x, y, col=MUTED, pulse=False):
    if kind == "dot":
        s = f'<circle cx="{n(x)}" cy="{n(y)}" r="3.4" fill="{col}"/>'
    elif kind == "square":
        s = f'<rect x="{n(x - 3)}" y="{n(y - 3)}" width="6" height="6" rx="1.3" fill="{col}"/>'
    elif kind == "hollow":
        s = f'<circle cx="{n(x)}" cy="{n(y)}" r="3.2" stroke="{col}" stroke-width="1.4"/>'
    else:  # tiny: maintenance
        s = f'<circle cx="{n(x)}" cy="{n(y)}" r="1.8" fill="{col}"/>'
    if pulse:
        s += (f'<circle cx="{n(x)}" cy="{n(y)}" r="3.4" stroke="{col}">{anim("r", 1.8, [3.4, 9])}'
              f'{anim("stroke-opacity", 1.8, [0.9, 0])}</circle>')
    return s


DEMO_SYMS = [("dot", MUTED, False), ("dot", MUTED, False), ("dot", AMBER, False), ("square", MUTED, False),
             ("square", MUTED, False), ("hollow", MUTED, False), ("tiny", SLATE, False)]


def notch_bar(cx, y, half, h=30, syms=DEMO_SYMS, right=True, timer="28m", camera=58):
    """Black strip that extends the camera notch to both sides. Symbols on the left, tunnel and fleet ring on the right."""
    x0, x1 = cx - half, cx + half
    r = h * 0.48
    path = (f"M{n(x0 - 10)} {n(y)}Q{n(x0)} {n(y)} {n(x0)} {n(y + 8)}V{n(y + h - r)}Q{n(x0)} {n(y + h)} {n(x0 + r)} {n(y + h)}"
            f"H{n(x1 - r)}Q{n(x1)} {n(y + h)} {n(x1)} {n(y + h - r)}V{n(y + 8)}Q{n(x1)} {n(y)} {n(x1 + 10)} {n(y)}Z")
    out = [f'<path d="{path}" fill="{BLACK}"/>', f'<circle cx="{n(cx)}" cy="{n(y + h / 2)}" r="3" fill="#0B0F14" stroke="#141A22"/>']
    sx = x0 + 22
    for kind, col, pulse in syms:
        out.append(sym(kind, sx, y + h / 2, col, pulse))
        sx += 15
    if right:
        rx = cx + camera
        out.append(icon("lock", rx + 6, y + h / 2, 0.62, GOLD, 2))
        out.append(t(rx + 15, y + h / 2 + 4, timer, 11, 700, GOLD, MONO))
        rc = x1 - 20
        out.append(f'<circle cx="{n(rc)}" cy="{n(y + h / 2)}" r="7" stroke="{EDGE2}" stroke-width="2.2"/>'
                   f'<circle cx="{n(rc)}" cy="{n(y + h / 2)}" r="7" stroke="{GREEN}" stroke-width="2.2" stroke-linecap="round" '
                   f'stroke-dasharray="{n(TAU * 7 * 0.97)} 50" transform="rotate(-90 {n(rc)} {n(y + h / 2)})"/>')
    return "".join(out)


def drawer(x, y, w, h, rb=26):
    """Black drawer that comes down from the notch, with wide bottom corners."""
    return (f'<path d="M{n(x)} {n(y)}H{n(x + w)}V{n(y + h - rb)}Q{n(x + w)} {n(y + h)} {n(x + w - rb)} {n(y + h)}'
            f'H{n(x + rb)}Q{n(x)} {n(y + h)} {n(x)} {n(y + h - rb)}Z" fill="{BLACK}" stroke="{EDGE}"/>')


def chip(x, y, label, col, size=10.5, h=20, fill_op=0.1):
    w = text_w(label, size, 0.8) + 22
    return (f'<rect x="{n(x)}" y="{n(y)}" width="{n(w)}" height="{h}" rx="{h / 2}" fill="{col}" fill-opacity="{fill_op}" '
            f'stroke="{col}" stroke-opacity=".35"/>'
            + t(x + 11, y + h / 2 + size * 0.36, label, size, 700, col, extra=' letter-spacing=".8"')), w


def concept_tag(lang, x, y):
    label = misc(lang, "concept_tag")
    p, w = pill(x, y, label, GOLD, 10.5, dot=True, fill_op=0.06, h=24)
    return p, w


# ───────────────────────── texts ─────────────────────────
L = {
    "en": {
        "pill": "DESKTOP AND MOBILE · IN DEVELOPMENT",
        "kicker": "COMPANION APP FOR XDC KEEL",
        "line1": "Your servers, always in view. On the desktop",
        "line2a": "and on the phone, added only through ",
        "line2b": "Keel.",
        "facts": ["macOS · Windows", "Android · iOS later", "Source-available"],
        "head_alt": "XDC Vigil — companion app for XDC Keel. Your servers always in view on the desktop and the phone, added only with a code shown in Keel. In development.",
        "btn": {"pairing": "Pairing", "screens": "Screens", "security": "Security"},
        "foot_kicker": "COMPANION APP FOR XDC KEEL",
        "foot_row": ["Notch", "Server rings", "Alerts", "Tunnels"],
        "foot_by": "X Delta Core  ·  Faro, Portugal  ·  XDC Source-Available License 1.0",
        "foot_alt": "XDC Vigil by X Delta Core. Faro, Portugal. XDC Source-Available License 1.0.",
    },
    "pt": {
        "pill": "DESKTOP E MOBILE · EM DESENVOLVIMENTO",
        "kicker": "APP COMPANHEIRA DO XDC KEEL",
        "line1": "Servidores sempre à vista. No computador",
        "line2a": "e no telemóvel, adicionados só através do ",
        "line2b": "Keel.",
        "facts": ["macOS · Windows", "Android · iOS depois", "Source-available"],
        "head_alt": "XDC Vigil — app companheira do XDC Keel. Os teus servidores sempre à vista no computador e no telemóvel, adicionados só com um código mostrado no Keel. Em desenvolvimento.",
        "btn": {"pairing": "Emparelhar", "screens": "Ecrãs", "security": "Segurança"},
        "foot_kicker": "APP COMPANHEIRA DO XDC KEEL",
        "foot_row": ["Notch", "Anéis por servidor", "Alertas", "Túneis"],
        "foot_by": "X Delta Core  ·  Faro, Portugal  ·  XDC Source-Available License 1.0",
        "foot_alt": "XDC Vigil, da X Delta Core. Faro, Portugal. XDC Source-Available License 1.0.",
    },
}

SECTIONS = {
    "en": [("What it is", "FOR WHOM AND WHY"), ("Screens", "DESIGNED, NOT YET BUILT"),
           ("Pairing", "BY PHONE OR BY CODE, CONFIRMED IN KEEL"), ("Vigil account", "OPTIONAL, END-TO-END ENCRYPTED"), ("Security model", "SECURITY IS THE ARCHITECTURE"),
           ("Platforms", "STATUS"), ("Documents", "WHERE TO READ MORE"), ("Licence", "SOURCE-AVAILABLE")],
    "pt": [("O que é", "PARA QUEM E PORQUÊ"), ("Ecrãs", "DESENHADOS, AINDA NÃO CONSTRUÍDOS"),
           ("Emparelhar", "PELO TELEMÓVEL OU POR CÓDIGO, CONFIRMADO NO KEEL"), ("Conta Vigil", "OPCIONAL, CIFRADA PONTA A PONTA"), ("Modelo de segurança", "A SEGURANÇA É A ARQUITETURA"),
           ("Plataformas", "ESTADO"), ("Documentos", "ONDE LER MAIS"), ("Licença", "SOURCE-AVAILABLE")],
}

PAGES = {  # (kicker, title, gold italic word, subtitle)
    "en": {"changelog": ("XDC VIGIL · CHANGELOG", "What changed,", "version by version.", "Latest first. SemVer 0.MINOR.PATCH during the 0.x phase."),
           "contributing": ("XDC VIGIL · CONTRIBUTING", "Propose an", "improvement.", "Flutter and Rust setup, signatures, the CLA and the author's review."),
           "cla": ("XDC VIGIL · CLA", "Contributor", "agreement.", "Sign it once, in the pull request itself."),
           "security": ("XDC VIGIL · SECURITY", "Report it", "privately.", "How to disclose a vulnerability and what happens next."),
           "prd": ("XDC VIGIL · PRODUCT REQUIREMENTS", "What Vigil", "must do.", "Problem, users, goals, features per platform and milestones."),
           "architecture": ("XDC VIGIL · ARCHITECTURE", "How it is", "built.", "Flutter UI, a shared Rust core, native shells and the threat model."),
           "design": ("XDC VIGIL · DESIGN SYSTEM", "Tokens and", "components.", "Colour, type, spacing, motion, the notch, rings and machine photos."),
           "account": ("XDC VIGIL · ACCOUNT", "Every device,", "one list.", "Optional account: encrypted server list, device approval, hand-off to the computer."),
           "translation": ("XDC VIGIL · DOCUMENTATION", "Servers always", "in view.", "Desktop notch and phone app for XDC Keel. In development.")},
    "pt": {"changelog": ("XDC VIGIL · CHANGELOG", "O que mudou,", "versão a versão.", "A mais recente primeiro. SemVer 0.MINOR.PATCH na fase 0.x."),
           "contributing": ("XDC VIGIL · CONTRIBUIR", "Propor uma", "melhoria.", "Ambiente Flutter e Rust, assinaturas, o CLA e a revisão do autor."),
           "cla": ("XDC VIGIL · CLA", "Acordo de", "contribuição.", "Assina-se uma vez, no próprio pull request."),
           "security": ("XDC VIGIL · SEGURANÇA", "Reporta em", "privado.", "Como comunicar uma vulnerabilidade e o que acontece a seguir."),
           "prd": ("XDC VIGIL · REQUISITOS DE PRODUTO", "O que o Vigil", "tem de fazer.", "Problema, utilizadores, objetivos, funcionalidades e marcos."),
           "architecture": ("XDC VIGIL · ARQUITETURA", "Como é", "construído.", "Interface Flutter, núcleo Rust partilhado, camadas nativas e ameaças."),
           "design": ("XDC VIGIL · DESIGN SYSTEM", "Tokens e", "componentes.", "Cor, tipografia, espaço, movimento, o notch, anéis e máquinas."),
           "account": ("XDC VIGIL · CONTA", "Cada dispositivo,", "a mesma lista.", "Conta opcional: lista cifrada, aprovação de dispositivos e entrega ao computador."),
           "translation": ("XDC VIGIL · DOCUMENTAÇÃO", "Servidores sempre", "à vista.", "Notch no computador e app no telemóvel para o XDC Keel. Em desenvolvimento.")},
}

for _code in LANGS[2:]:
    if _code in EXTRA:
        L[_code] = tr(_code, "L", {})
        SECTIONS[_code] = tr(_code, "SECTIONS", {})
        PAGES[_code] = tr(_code, "PAGES", {})


# ───────────────────────── header ─────────────────────────
def header(lang):
    s = L[lang]
    W, H = 1200, 460
    p, _ = pill(72, 64, s["pill"], GOLD, pulse=True)
    fx, fparts = 72, []
    for i, f in enumerate(s["facts"]):
        if i:
            fparts.append(f'<rect x="{n(fx + 2)}" y="383" width="6" height="6" fill="{GOLD}" transform="rotate(45 {n(fx + 5)} 386)"/>')
            fx += 22
        fparts.append(t(fx, 391, f, 15, 500, MUTED))
        fx += text_w(f, 15, factor=0.55) + 16
    text = (fade(0, p)
            + fade(1, vigil_mark(116, 156, 96) + vigil_title(180, 188, 92))
            + fade(2, t(73, 228, s["kicker"], 13.5, 700, GOLD, extra=' letter-spacing="3.6"'))
            + fade(3, t(72, 288, s["line1"], 29, 600, extra=' letter-spacing="-.4"')
                   + f'<text x="72" y="328" font-family="{SANS}" font-size="29" font-weight="600" letter-spacing="-.4" fill="{TXT}">'
                     f'{esc(s["line2a"])}<tspan font-family="{SERIF}" font-style="italic" font-weight="500" font-size="33" fill="url(#shine)">'
                     f'{esc(s["line2b"])}</tspan></text>')
            + fade(4, "".join(fparts)))
    # the notch and its drawer, on the right
    cx = 940
    scene = [f'<rect x="700" y="0" width="500" height="{H}" fill="url(#screen)"/>',
             f'<rect x="700" y="0" width="500" height="22" fill="#FFFFFF" fill-opacity=".03"/>',
             drawer(752, 22, 376, 300, 30),
             notch_bar(cx, 0, 188, 34, [("dot", MUTED, False), ("dot", MUTED, False), ("dot", AMBER, True),
                                        ("square", MUTED, False), ("square", MUTED, False), ("hollow", MUTED, False)])]
    rings = [(820, 158, 38, (52, 41, 18), "rack", "prod-web-01"),
             (940, 150, 54, (86, 63, 37), "vps", "api-eu-01"),
             (1060, 158, 38, (34, 28, 12), "mini", "studio-mini")]
    for i, (x, y, r, v, dev, name) in enumerate(rings):
        scale = 0.62 if r < 50 else 0.82
        scene.append(fade(2 + i, ring(x, y, r, v, 4.2 if r < 50 else 5.4, 3, begin=0.4 + i * 0.2)
                          + device(dev, x, y, scale, AMBER if dev == "vps" else GOLD)
                          + t(x, y + r + 26, name, 12.5, 700, TXT, extra=' text-anchor="middle"')))
    scene.append(fade(5, t(cx, 268, misc(lang, "header_reason"),
                           12, 700, AMBER, MONO, ' text-anchor="middle"')
                      + f'<rect x="790" y="288" width="300" height="1" fill="{EDGE}"/>'
                      + t(cx, 308, misc(lang, "header_signed"), 10.5, 600, MUTED,
                          extra=' text-anchor="middle" letter-spacing="1.6"')))
    defs = ("<defs>" + SHINE + gold_defs()
            + f'<linearGradient id="screen" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{CARD2}"/>'
              f'<stop offset="1" stop-color="{BG}" stop-opacity="0"/></linearGradient>'
            + f'<radialGradient id="glow"><stop offset="0" stop-color="{GOLD}" stop-opacity=".14"/>'
              f'<stop offset="1" stop-color="{GOLD}" stop-opacity="0"/></radialGradient>'
            + f'<clipPath id="frame"><rect width="{W}" height="{H}" rx="22"/></clipPath></defs>')
    body = (defs + card(W, H, 22, BG) + '<g clip-path="url(#frame)">'
            + f'<circle cx="{cx}" cy="200" r="300" fill="url(#glow)"/>'
            + orbit_lines(940, 360, [(300, 54, -4, 26), (200, 34, 6, 18)], seed=3)
            + "".join(scene) + text
            + f'<rect x="0" y="{H - 1.5}" width="{W}" height="1.5" fill="url(#goldH)" opacity=".7"/></g>')
    write(f"header-{lang}.svg", doc(W, H, s["head_alt"], body, FADE, serif=True))


# ───────────────────────── buttons ─────────────────────────
def button(lang, key, ic, primary=False, label=None):
    label = label or L[lang]["btn"][key]
    size, H = 15, 52
    w = int(text_w(label, size, 0.3) + 86)
    fill, col, stroke = (GOLD, "#14110A", GOLD) if primary else (CARD, TXT, EDGE2)
    body = (f'<rect x=".75" y=".75" width="{w - 1.5}" height="{H - 1.5}" rx="{H / 2 - 1}" fill="{fill}" stroke="{stroke}" stroke-width="1.5"/>'
            + icon(ic, 26, H / 2, 1, col if primary else GOLD)
            + t(46, H / 2 + 5.5, label, size, 700, col)
            + f'<g transform="translate({w - 28} {H / 2})" stroke="{col}" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">'
              f'<path d="M-5 0h9M0-4.5l4.5 4.5-4.5 4.5"><animateTransform attributeName="transform" type="translate" '
              f'values="0 0;3 0;0 0" dur="2.2s" repeatCount="indefinite"/></path></g>')
    write(f"btn-{key}-{lang}.svg", doc(w, H, label, body))


# ───────────────────────── download card ─────────────────────────
# Tiles: (icon, platform, file name, two short lines). The file names are the stable release asset names.
DOWNLOAD = {
    "en": {"btn": "Download", "kicker": "DOWNLOAD · FIRST PROTOTYPE", "title_a": "Install", "title_b": "Vigil.",
           "tiles": [("desktop", "Windows 10 / 11", "Vigil-Setup-x64.exe", ["Installer for your user,", "no administrator rights."]),
                     ("laptop", "macOS", "Vigil-macOS.dmg", ["Open it and drag Vigil", "to Applications."]),
                     ("phone", "Android", "vigil-android.apk", ["Allow installing apps", "from your browser."]),
                     ("phone", "iPhone", "App Store", ["Phase 2: nothing to", "download yet."])],
           "foot": "Not code-signed yet: the system warns on first install. Updates arrive signed, inside the app.",
           "alt": ("Download the first prototype of XDC Vigil: an installer for Windows 10 and 11, a disk image for macOS "
                   "and an APK for Android; the iPhone app comes later through the App Store.")},
    "pt": {"btn": "Transferir", "kicker": "TRANSFERIR · PRIMEIRO PROTÓTIPO", "title_a": "Instalar o", "title_b": "Vigil.",
           "tiles": [("desktop", "Windows 10 / 11", "Vigil-Setup-x64.exe", ["Instalador para o teu", "utilizador, sem admin."]),
                     ("laptop", "macOS", "Vigil-macOS.dmg", ["Abre e arrasta o Vigil", "para Aplicações."]),
                     ("phone", "Android", "vigil-android.apk", ["Permite instalar apps", "a partir do navegador."]),
                     ("phone", "iPhone", "App Store", ["Fase 2: ainda nada", "para transferir."])],
           "foot": "Ainda sem assinatura de código: o sistema avisa na primeira instalação. As atualizações chegam assinadas.",
           "alt": ("Transferir o primeiro protótipo do XDC Vigil: instalador para Windows 10 e 11, imagem de disco para macOS "
                   "e APK para Android; a app para iPhone chega mais tarde pela App Store.")},
}


def download_card(lang):
    s = tr(lang, "download", DOWNLOAD)
    W, H = 1200, 360
    body = ("<defs>" + SHINE + gold_defs() + f'<clipPath id="frame"><rect width="{W}" height="{H}" rx="20"/></clipPath></defs>'
            + card(W, H, 20, CARD) + '<g clip-path="url(#frame)">'
            + fade(0, icon("download", 44, 44, 0.9) + t(62, 49, s["kicker"], 12, 700, GOLD, extra=' letter-spacing="3"'))
            + fade(1, f'<text x="32" y="104" font-family="{SANS}" font-size="38" font-weight="800" letter-spacing="-1" fill="{TXT}">'
                      f'{esc(s["title_a"])} <tspan font-family="{SERIF}" font-style="italic" font-weight="500" fill="url(#shine)">'
                      f'{esc(s["title_b"])}</tspan></text>'))
    tw, gap, x0, y0 = 266, 12, 32, 132
    for i, (ic, name, file, lines) in enumerate(s["tiles"]):
        x = x0 + i * (tw + gap)
        later = i == 3
        col = MUTED if later else GOLD
        tile = (f'<rect x="{x}" y="{y0}" width="{tw}" height="160" rx="14" fill="{CARD2}" stroke="{EDGE2 if later else EDGE}"'
                + (' stroke-dasharray="5 5"' if later else "") + "/>"
                + f'<rect x="{x + 16}" y="{y0 + 16}" width="40" height="40" rx="11" fill="{col}" fill-opacity=".08" stroke="{col}" stroke-opacity=".4"/>'
                + icon(ic, x + 36, y0 + 36, 1.1, col)
                + t(x + 68, y0 + 33, name, 15, 800, TXT)
                + t(x + 68, y0 + 52, file, 11.5, 600, GOLD_L if not later else MUTED, MONO)
                + "".join(t(x + 16, y0 + 96 + k * 21, ln, 13, 400, SOFT) for k, ln in enumerate(lines)))
        body += fade(2 + i, tile)
    body += (f'<rect x="32" y="{y0 + 182}" width="{W - 64}" height="1" fill="{EDGE}"/>'
             + icon("shield", 44, y0 + 205, 0.85) + t(62, y0 + 210, s["foot"], 13, 600, SOFT)
             + f'<rect x="0" y="0" width="{W}" height="1.5" fill="url(#goldH)" opacity=".5">{anim("x", 9, [-W, W])}</rect></g>')
    write(f"download-{lang}.svg", doc(W, H, s["alt"], body, FADE, serif=True))
    button(lang, "download", "download", label=s["btn"])


# ───────────────────────── language switch (language-neutral) ─────────────────────────
LANG_BTNS = [("en", "EN", "English"), ("pt-PT", "PT", "Português"), ("pt-BR", "BR", "Português (Brasil)"),
             ("es", "ES", "Español"), ("fr", "FR", "Français"), ("de", "DE", "Deutsch")]


def lang_button(code, short, name, on):
    size, H = 13, 34
    w = int(text_w(name, size, 0.2) + text_w(short, 10.5, 1) + 46)
    if on:
        bg, stroke, col, scol = GOLD, GOLD, "#14110A", "#14110A"
    else:
        bg, stroke, col, scol = CARD, EDGE2, SOFT, GOLD
    sw = text_w(short, 10.5, 1) + 12
    body = (f'<rect x=".75" y=".75" width="{w - 1.5}" height="{H - 1.5}" rx="{H / 2 - 1}" fill="{bg}" stroke="{stroke}" stroke-width="1.2"/>'
            + f'<rect x="7" y="7" width="{n(sw)}" height="{H - 14}" rx="{(H - 14) / 2}" fill="{scol}" fill-opacity="{".16" if on else ".1"}"/>'
            + t(13, H / 2 + 3.8, short, 10.5, 800, scol, extra=' letter-spacing="1"')
            + t(7 + sw + 9, H / 2 + 4.6, name, size, 700 if on else 600, col))
    write(f"lang-{code}{'-on' if on else ''}.svg", doc(w, H, name, body))


# ───────────────────────── section titles ─────────────────────────
def section(lang, idx, title, kicker):
    W, H = 1200, 104
    tw = text_w(title, 34, -0.5, 0.56)
    lx = 4 + tw + 28
    body = ("<defs>" + gold_defs()
            + f'<linearGradient id="fade" x1="0" x2="1"><stop offset="0" stop-color="{EDGE2}"/>'
              f'<stop offset="1" stop-color="{EDGE2}" stop-opacity="0"/></linearGradient></defs>'
            + f'<text x="4" y="30" font-family="{SANS}" font-size="13" font-weight="700" letter-spacing="3.2" fill="{GOLD}">'
              f'{idx:02d}<tspan fill="{EDGE2}">  ——  </tspan><tspan fill="{MUTED}">{esc(kicker)}</tspan></text>'
            + t(2, 78, title, 34, 700, extra=' letter-spacing="-.5"')
            + f'<rect x="{n(lx)}" y="67" width="{n(W - lx - 4)}" height="1" fill="url(#fade)"/>'
            + f'<rect x="{n(lx)}" y="66.5" width="140" height="2" fill="url(#goldH)">{anim("x", 6, [n(lx - 140), W])}</rect>')
    write(f"sec-{idx:02d}-{lang}.svg", doc(W, H, f"{idx:02d} — {title}", body))


def screen_frame(W, H, lang, kicker, title, lines):
    """Card with the concept tag and a short text column on the left (x 48..400)."""
    tag, _ = concept_tag(lang, 48, 40)
    txt = (t(48, 106, kicker, 11.5, 700, GOLD, extra=' letter-spacing="3"')
           + t(46, 144, title, 28, 800, extra=' letter-spacing="-.6"')
           + "".join(t(48, 180 + i * 23, ln, 14.5, 400, SOFT) for i, ln in enumerate(lines)))
    head = ("<defs>" + gold_defs() + f'<clipPath id="frame"><rect width="{W}" height="{H}" rx="20"/></clipPath>'
            + f'<linearGradient id="screen" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{CARD2}"/>'
              f'<stop offset="1" stop-color="{CARD}"/></linearGradient></defs>'
            + card(W, H, 20, CARD) + '<g clip-path="url(#frame)">' + fade(0, tag) + fade(1, txt))
    return head


def screen_end(W):
    return f'<rect x="0" y="0" width="{W}" height="1.5" fill="url(#goldH)" opacity=".5">{anim("x", 9, [-W, W])}</rect></g>'


# ───────────────────────── screen 1: the notch, closed and on hover ─────────────────────────
def screen_notch(lang):
    W, H = 1200, 440
    s = tr(lang, "screen_notch", {"en": ("THE NOTCH", "One symbol per machine.",
                ["The notch grows to both sides. Grey means", "all good; amber is a warning, coral is", "critical. Nothing blinks without a reason.",
                 "", "Hover to read each symbol in one line.", "Click to open the fleet drawer."],
                [("dot", MUTED, "prod-web-01", "all good", MUTED), ("dot", AMBER, "api-eu-01", "disk 86 %", AMBER),
                 ("square", AMBER, "admin.example.com", "certificate expires in 6 d", AMBER),
                 ("hollow", MUTED, "db-main", "no contact for 4 min", MUTED),
                 ("tiny", SLATE, "staging-01", "maintenance, alerts silenced", SLATE)],
                "Click to open · right-click for Settings", "Closed notch and hover legend"),
         "pt": ("O NOTCH", "Um símbolo por máquina.",
                ["O notch prolonga-se para os lados. Cinzento", "é tudo bem; âmbar é aviso, coral é crítico.", "Nada pisca sem motivo.",
                 "", "Passa o rato para ler cada símbolo numa", "linha. Clica para abrir a gaveta da frota."],
                [("dot", MUTED, "prod-web-01", "tudo bem", MUTED), ("dot", AMBER, "api-eu-01", "disco 86 %", AMBER),
                 ("square", AMBER, "admin.example.com", "certificado expira em 6 d", AMBER),
                 ("hollow", MUTED, "db-main", "sem contacto há 4 min", MUTED),
                 ("tiny", SLATE, "staging-01", "manutenção, alertas silenciados", SLATE)],
                "Clique para abrir · clique direito para Definições", "Notch fechado e legenda ao passar o rato")})
    head = screen_frame(W, H, lang, s[0], s[1], s[2])
    cx = 820
    sc = [f'<rect x="440" y="24" width="736" height="{H - 48}" rx="16" fill="url(#screen)" stroke="{EDGE}"/>',
          f'<rect x="440" y="24" width="736" height="24" rx="0" fill="#FFFFFF" fill-opacity=".03"/>']
    # legend panel under the notch
    lx, ly, lw = cx - 220, 58, 440
    rows = s[3]
    lh = 46 + len(rows) * 36 + 40
    sc.append(fade(2, drawer(lx, ly, lw, lh, 22)))
    rows_svg = ""
    for i, (kind, col, name, state, scol) in enumerate(rows):
        y = ly + 40 + i * 36
        rows_svg += (sym(kind, lx + 30, y, col, pulse=(i == 1)) + t(lx + 48, y + 4.5, name, 13.5, 700, TXT)
                     + t(lx + 48 + text_w(name, 13.5, factor=0.56) + 10, y + 4.5, "· " + state, 13, 500, scol))
    rows_svg += (f'<rect x="{lx + 24}" y="{ly + lh - 40}" width="{lw - 48}" height="1" fill="{EDGE}"/>'
                 + t(lx + lw / 2, ly + lh - 16, s[4], 11.5, 600, MUTED, extra=' text-anchor="middle"'))
    sc.append(fade(3, rows_svg))
    sc.append(notch_bar(cx, 24, 220, 34, [("dot", MUTED, False), ("dot", AMBER, True), ("square", AMBER, False),
                                          ("square", MUTED, False), ("hollow", MUTED, False), ("tiny", SLATE, False)]))
    # cursor
    sc.append(f'<g transform="translate({cx - 150} 52)"><path d="M0 0v15l4-3.6 2.6 6 2.4-1-2.6-5.8H12z" fill="{TXT}" stroke="{BLACK}" stroke-width="1"/>'
              f'<animateTransform attributeName="transform" type="translate" values="{cx - 170} 70;{cx - 150} 52;{cx - 150} 52" dur="4s" repeatCount="indefinite"/></g>')
    write(f"screen-notch-{lang}.svg", doc(W, H, f"{s[5]} ({misc(lang, 'concept_alt')}).",
                                          head + "".join(sc) + screen_end(W), FADE))


# ───────────────────────── screen 2: the fleet drawer and its rings ─────────────────────────
def screen_ring(lang):
    W, H = 1200, 470
    s = tr(lang, "screen_ring", {"en": ("THE FLEET DRAWER", "Every machine, a ring.",
                ["Three rings around the machine's own", "image: disk outside, memory, CPU inside.", "Amber from 85 %.",
                 "", "The machine that needs attention is", "drawn larger, in the middle."],
                "Fleet", "4 machines · 3 sites · 2 warnings", ("Full", "Light"), "Pair",
                ("Disk", "Memory", "CPU"), "Fleet drawer with server rings"),
         "pt": ("A GAVETA DA FROTA", "Cada máquina, um anel.",
                ["Três anéis à volta da imagem da própria", "máquina: disco por fora, memória, CPU", "por dentro. Âmbar a partir de 85 %.",
                 "", "A máquina que precisa de atenção", "aparece maior e ao centro."],
                "Frota", "4 máquinas · 3 sites · 2 avisos", ("Completo", "Leve"), "Emparelhar",
                ("Disco", "Memória", "CPU"), "Gaveta da frota com os anéis de cada servidor")})
    head = screen_frame(W, H, lang, s[0], s[1], s[2])
    dx, dy, dw, dh = 440, 24, 736, H - 48
    sc = [drawer(dx, dy, dw, dh, 28)]
    sc.append(t(dx + 28, dy + 44, s[3], 20, 800, extra=' letter-spacing="-.3"')
              + t(dx + 28 + text_w(s[3], 20, factor=0.6) + 12, dy + 43, s[4], 13, 500, MUTED))
    # Full / Light toggle
    tx = dx + dw - 28
    lw = text_w(s[5][1], 11.5, 0.5) + 24
    fw = text_w(s[5][0], 11.5, 0.5) + 24
    sc.append(f'<rect x="{n(tx - fw - lw - 6)}" y="{dy + 24}" width="{n(fw + lw + 6)}" height="28" rx="14" fill="{CARD}" stroke="{EDGE}"/>'
              f'<rect x="{n(tx - fw - lw - 3)}" y="{dy + 27}" width="{n(fw)}" height="22" rx="11" fill="{GOLD}" fill-opacity=".16" stroke="{GOLD}" stroke-opacity=".4"/>'
              + t(tx - fw - lw - 3 + 12, dy + 42, s[5][0], 11.5, 700, GOLD) + t(tx - lw + 9, dy + 42, s[5][1], 11.5, 600, MUTED))
    machines = [(dx + 110, 200, 46, (52, 41, 18), "rack", "prod-web-01", "Ubuntu 24.04", "18 % · 41 % · 52 %", None),
                (dx + 280, 200, 46, (34, 28, 12), "mini", "studio-mini", "macOS", "12 % · 28 % · 34 %", None),
                (dx + 470, 192, 70, (86, 63, 37), "vps", "api-eu-01", "Debian 12", "37 % · 63 % · 86 %",
                 misc(lang, "ring_reason")),
                (dx + 645, 200, 46, (61, 54, 23), "board", "lab-pi", "Raspberry Pi OS", "23 % · 54 % · 61 %", None)]
    for i, (x, y, r, v, dev, name, os_, nums, why) in enumerate(machines):
        big = r > 60
        g = (ring(x, y, r, v, 6 if big else 4.6, 3.4, begin=0.3 + i * 0.15)
             + device(dev, x, y, 0.95 if big else 0.7, AMBER if why else GOLD)
             + t(x, y + r + 30, name, 14 if big else 13, 800, TXT, extra=' text-anchor="middle"')
             + t(x, y + r + 49, os_, 11.5, 500, MUTED, extra=' text-anchor="middle"')
             + t(x, y + r + 67, nums, 11, 600, SOFT, MONO, ' text-anchor="middle"'))
        if why:
            g += t(x, y + r + 87, why, 11.5, 700, AMBER, extra=' text-anchor="middle"')
        sc.append(fade(2 + i, g))
    # pair slot: placed under the row as a dashed pill
    px, py = dx + 28, dy + dh - 92
    sc.append(f'<rect x="{px}" y="{py}" width="200" height="44" rx="12" stroke="{GOLD}" stroke-opacity=".5" stroke-dasharray="6 5">'
              f'{anim("stroke-dashoffset", 3, [0, -22])}</rect>'
              + icon("qr", px + 26, py + 22, 0.9) + t(px + 46, py + 27, "+ " + s[6], 13.5, 700, GOLD))
    # ring legend
    lg, lx = "", dx + 270
    for (lab, col) in zip(s[7], (GREEN, IVORY, GOLD)):
        lg += f'<circle cx="{lx}" cy="{py + 22}" r="5" stroke="{col}" stroke-width="2.4"/>' + t(lx + 12, py + 26.5, lab, 12, 600, SOFT)
        lx += text_w(lab, 12, factor=0.58) + 40
    lg += (f'<circle cx="{lx}" cy="{py + 22}" r="5" stroke="{AMBER}" stroke-width="2.4"/>'
           + t(lx + 12, py + 26.5, "≥ 85 %", 12, 600, AMBER))
    sc.append(lg)
    write(f"screen-ring-{lang}.svg", doc(W, H, f"{s[8]} ({misc(lang, 'concept_alt')}).",
                                         head + "".join(sc) + screen_end(W), FADE))


def series(seed, k, lo, hi):
    rnd = random.Random(seed)
    v, out = (lo + hi) / 2, []
    for i in range(k):
        v += rnd.uniform(-1, 1) * (hi - lo) * 0.12 + math.sin(i / 3.2) * (hi - lo) * 0.03
        v = max(lo, min(hi, v))
        out.append(v)
    return out


def line_path(vals, x, y, w, h, vmax=100):
    step = w / (len(vals) - 1)
    pts = [(x + i * step, y + h - v / vmax * h) for i, v in enumerate(vals)]
    return "M" + "L".join(f"{n(a)} {n(b)}" for a, b in pts), pts


# ───────────────────────── screen 3: the server page ─────────────────────────
def screen_server(lang):
    W, H = 1200, 520
    s = tr(lang, "screen_server", {"en": ("SERVER PAGE", "One machine, up close.",
                ["Live charts, disks with a forecast of", "when they fill, access, services and", "quick actions. Every action is",
                 "confirmed on the device and run and", "logged by Keel."],
                "‹ Fleet", "Operational", "Ubuntu Server 24.04 · Keel 0.9 · up 41 d",
                ("Open Keel", "Tunnel…", "Terminal"), ("Performance", "Disks", "Access", "Services", "Actions"),
                ("CPU", "Memory"), [("Model", "rack · 8 vCPU"), ("Kernel", "6.8"), ("Load", "0.42 0.51 0.48"), ("Link", "HTTPS · direct")],
                "Restart nginx on prod-web-01? It goes into Keel's audit log.", "Server page in the fleet drawer"),
         "pt": ("PÁGINA DA MÁQUINA", "Uma máquina, de perto.",
                ["Gráficos ao vivo, discos com previsão", "de quando enchem, acessos, serviços e", "ações rápidas. Cada ação é confirmada",
                 "no dispositivo, e executada e registada", "pelo Keel."],
                "‹ Frota", "Operacional", "Ubuntu Server 24.04 · Keel 0.9 · ligado há 41 d",
                ("Abrir Keel", "Túnel…", "Terminal"), ("Desempenho", "Discos", "Acessos", "Serviços", "Ações"),
                ("CPU", "Memória"), [("Modelo", "rack · 8 vCPU"), ("Kernel", "6.8"), ("Carga", "0.42 0.51 0.48"), ("Ligação", "HTTPS · direta")],
                "Reiniciar nginx em prod-web-01? Fica no registo de auditoria do Keel.", "Página da máquina na gaveta da frota")})
    head = screen_frame(W, H, lang, s[0], s[1], s[2])
    dx, dy, dw, dh = 440, 24, 736, H - 48
    sc = [drawer(dx, dy, dw, dh, 28), t(dx + 28, dy + 36, s[3], 12.5, 700, GOLD)]
    # header
    hx, hy = dx + 76, dy + 106
    sc.append(fade(2, ring(hx, hy, 46, (52, 41, 18), 4.6, 3.4) + device("rack", hx, hy, 0.7)
                   + t(dx + 140, dy + 92, "prod-web-01", 22, 800, extra=' letter-spacing="-.4"')
                   + chip(dx + 140 + text_w("prod-web-01", 22, factor=0.6) + 10, dy + 76, s[4], GREEN)[0]
                   + t(dx + 141, dy + 118, s[5], 12, 500, MUTED)))
    # actions
    ax = dx + dw - 28
    btns = ""
    for i, lab in enumerate(reversed(s[6])):
        w = text_w(lab, 12.5, 0.2) + 30
        ax -= w
        primary = (i == 2)
        btns += (f'<rect x="{n(ax)}" y="{dy + 140}" width="{n(w)}" height="32" rx="16" fill="{GOLD if primary else CARD}" '
                 f'stroke="{GOLD if primary else EDGE2}"/>' + t(ax + 15, dy + 160.5, lab, 12.5, 700, "#14110A" if primary else TXT))
        ax -= 8
    sc.append(fade(3, btns))
    # tabs
    tx, tabs = dx + 28, ""
    for i, lab in enumerate(s[7]):
        w = text_w(lab, 12.5, 0.2) + 26
        if i == 0:
            tabs += f'<rect x="{n(tx)}" y="{dy + 192}" width="{n(w)}" height="28" rx="14" fill="{GOLD}" fill-opacity=".14" stroke="{GOLD}" stroke-opacity=".4"/>'
        tabs += t(tx + 13, dy + 210.5, lab, 12.5, 700 if i == 0 else 600, GOLD if i == 0 else MUTED)
        tx += w + 6
    sc.append(tabs + f'<rect x="{dx + 28}" y="{dy + 230}" width="{dw - 56}" height="1" fill="{EDGE}"/>')
    # chart
    cx0, cy0, cw, ch = dx + 28, dy + 252, 440, 150
    grid = "".join(f'<rect x="{cx0}" y="{n(cy0 + k * ch / 4)}" width="{cw}" height="1" fill="{EDGE}" opacity=".7"/>' for k in range(5))
    cpu, _ = line_path(series(4, 48, 8, 46), cx0, cy0, cw, ch)
    mem, _ = line_path(series(9, 48, 36, 48), cx0, cy0, cw, ch)
    chart = (grid
             + f'<path d="{cpu}" stroke="{GOLD}" stroke-width="2" stroke-linejoin="round" pathLength="1" stroke-dasharray="1 1">'
               f'<animate attributeName="stroke-dashoffset" values="1;0" dur="2.2s" fill="freeze"/></path>'
             + f'<path d="{mem}" stroke="{IVORY}" stroke-opacity=".75" stroke-width="1.6" stroke-linejoin="round" pathLength="1" stroke-dasharray="1 1">'
               f'<animate attributeName="stroke-dashoffset" values="1;0" dur="2.6s" fill="freeze"/></path>'
             + f'<circle cx="{cx0 + 8}" cy="{cy0 + ch + 22}" r="4" fill="{GOLD}"/>' + t(cx0 + 18, cy0 + ch + 26, s[8][0], 11.5, 600, SOFT)
             + f'<circle cx="{cx0 + 70}" cy="{cy0 + ch + 22}" r="4" fill="{IVORY}"/>' + t(cx0 + 80, cy0 + ch + 26, s[8][1], 11.5, 600, SOFT)
             + t(cx0 + cw, cy0 + ch + 26, "24 h", 11.5, 600, MUTED, MONO, ' text-anchor="end"'))
    sc.append(fade(4, chart))
    # system table
    sx, sy = dx + 496, dy + 252
    tbl = ""
    for i, (k, v) in enumerate(s[9]):
        y = sy + i * 34
        tbl += (t(sx, y + 14, k, 12, 600, MUTED) + t(dx + dw - 28, y + 14, v, 12, 600, TXT, MONO, ' text-anchor="end"')
                + f'<rect x="{sx}" y="{y + 24}" width="{dw - 28 - (sx - dx)}" height="1" fill="{EDGE}"/>')
    sc.append(fade(5, tbl))
    # confirmation toast
    sc.append(fade(6, f'<rect x="{sx - 6}" y="{dy + 400}" width="{dw - 28 - (sx - dx) + 6}" height="44" rx="12" fill="{CARD}" stroke="{GOLD}" stroke-opacity=".4"/>'
                      + icon("shield", sx + 14, dy + 422, 0.8)
                      + t(sx + 30, dy + 418, s[10].split("?")[0] + "?", 11, 700, TXT)
                      + t(sx + 30, dy + 434, s[10].split("?")[1].strip(), 10.5, 500, MUTED)))
    write(f"screen-server-{lang}.svg", doc(W, H, f"{s[11]} ({misc(lang, 'concept_alt')}).",
                                           head + "".join(sc) + screen_end(W), FADE))


# ───────────────────────── screen 4: fleet analysis (opened from the drawer) ─────────────────────────
def screen_fleet(lang):
    W, H = 1200, 540
    s = tr(lang, "screen_fleet", {"en": ("FLEET ANALYSIS", "The whole fleet, compared.",
                ["From the drawer, Análise shows", "indicators, a comparison of every machine,", "disk forecasts, access and open alerts",
                 "over 24 h, 7 d or 30 d. History stays", "encrypted on the device."],
                "Analysis", ("24 h", "7 d", "30 d"),
                [("Availability", "30 d"), ("CPU", "avg · peak"), ("Blocked access", "today"), ("Open alerts", "now")],
                ("Machine", "Link", "CPU", "Memory", "Disk"), "Disk forecast", "full in", "Fleet analysis, opened from the drawer"),
         "pt": ("ANÁLISE DA FROTA", "A frota inteira, comparada.",
                ["A partir da gaveta, a Análise mostra", "indicadores, uma comparação de todas as", "máquinas, previsão de disco, acessos e",
                 "alertas em 24 h, 7 d ou 30 d. O histórico", "fica cifrado no dispositivo."],
                "Análise", ("24 h", "7 d", "30 d"),
                [("Disponibilidade", "30 d"), ("CPU", "média · pico"), ("Acessos bloqueados", "hoje"), ("Alertas abertos", "agora")],
                ("Máquina", "Ligação", "CPU", "Memória", "Disco"), "Previsão de disco", "cheio em", "Análise da frota, aberta na gaveta")})
    head = screen_frame(W, H, lang, s[0], s[1], s[2])
    wx, wy, ww, wh = 440, 24, 736, H - 48
    sc = [f'<rect x="{wx}" y="{wy}" width="{ww}" height="{wh}" rx="14" fill="{BG}" stroke="{EDGE2}"/>',
          t(wx + 28, wy + 66, s[3], 22, 800, extra=' letter-spacing="-.4"')]
    px = wx + ww - 28
    per = ""
    for i, lab in enumerate(reversed(s[4])):
        w = text_w(lab, 11.5, 0.3) + 22
        px -= w
        on = (i == 1)
        per += ((f'<rect x="{n(px)}" y="{wy + 48}" width="{n(w)}" height="26" rx="13" fill="{GOLD}" fill-opacity=".14" stroke="{GOLD}" stroke-opacity=".4"/>' if on else "")
                + t(px + 11, wy + 65, lab, 11.5, 700 if on else 600, GOLD if on else MUTED, MONO))
        px -= 4
    sc.append(per)
    vals = ["99.9 %", "21 % · 74 %", "312", "2"]
    kpi, kx = "", wx + 28
    kw = (ww - 56 - 3 * 10) / 4
    for i, ((lab, sub), v) in enumerate(zip(s[5], vals)):
        col = AMBER if i == 3 else TXT
        kpi += (f'<rect x="{n(kx)}" y="{wy + 88}" width="{n(kw)}" height="88" rx="12" fill="{CARD}" stroke="{EDGE}"/>'
                + t(kx + 14, wy + 110, lab, 11, 700, MUTED, extra=' letter-spacing=".6"')
                + t(kx + 14, wy + 125, sub, 10, 600, GOLD_D)
                + t(kx + 14, wy + 158, v, 21, 800, col, extra=' letter-spacing="-.4"'))
        kx += kw + 10
    sc.append(fade(2, kpi))
    # table
    ty = wy + 196
    cols = [wx + 28, wx + 170, wx + 238, wx + 318, wx + 398]
    th = "".join(t(x, ty, lab.upper(), 10, 700, MUTED, extra=' letter-spacing="1.4"') for x, lab in zip(cols, s[6]))
    rows = [("rack", "prod-web-01", "Keel", 18, 41, 52), ("vps", "api-eu-01", "Keel", 37, 63, 86),
            ("board", "lab-pi", "Keel", 23, 54, 61), ("mini", "studio-mini", misc(lang, "fleet_agent"), 12, 28, 34)]
    tb = ""
    for i, (dev, name, link, c, m, d) in enumerate(rows):
        y = ty + 22 + i * 40
        tb += (f'<rect x="{wx + 20}" y="{y}" width="{ww - 40 - 220}" height="34" rx="8" fill="{CARD if i % 2 == 0 else BG}"/>'
               + device(dev, cols[0] + 14, y + 17, 0.42) + t(cols[0] + 34, y + 21.5, name, 12.5, 700, TXT)
               + t(cols[1], y + 21.5, link, 11.5, 600, SOFT))
        for x, v in zip(cols[2:], (c, m, d)):
            col = AMBER if v >= 85 else GOLD
            tb += (f'<rect x="{x}" y="{y + 14}" width="64" height="6" rx="3" fill="{EDGE}"/>'
                   f'<rect x="{x}" y="{y + 14}" width="{n(64 * v / 100)}" height="6" rx="3" fill="{col}">'
                   f'<animate attributeName="width" values="0;{n(64 * v / 100)}" dur="1.4s" begin="{0.3 + i * 0.12:.2f}s" fill="freeze"/></rect>')
    sc.append(fade(3, th + tb))
    # disk forecast
    fx, fy = wx + ww - 236, ty - 12
    fc = (f'<rect x="{fx}" y="{fy}" width="208" height="196" rx="12" fill="{CARD}" stroke="{EDGE}"/>'
          + t(fx + 16, fy + 28, s[7], 13, 800, TXT))
    for i, (name, days, col) in enumerate((("api-eu-01", "9 d", AMBER), ("lab-pi", "48 d", SOFT), ("prod-web-01", "120 d", SOFT))):
        y = fy + 60 + i * 42
        fc += (t(fx + 16, y, name, 12, 700, TXT) + t(fx + 192, y, f"{s[8]} {days}", 11, 600, col, extra=' text-anchor="end"')
               + f'<rect x="{fx + 16}" y="{y + 10}" width="176" height="4" rx="2" fill="{EDGE}"/>'
               + f'<rect x="{fx + 16}" y="{y + 10}" width="{[150, 90, 40][i]}" height="4" rx="2" fill="{col}"/>')
    sc.append(fade(4, fc))
    # trend
    tr_y = wy + wh - 118
    p1, _ = line_path(series(21, 60, 20, 80), wx + 28, tr_y, ww - 56, 80)
    p2, _ = line_path(series(5, 60, 10, 50), wx + 28, tr_y, ww - 56, 80)
    sc.append(fade(5, f'<rect x="{wx + 28}" y="{tr_y + 80}" width="{ww - 56}" height="1" fill="{EDGE}"/>'
                      + f'<path d="{p1}" stroke="{AMBER}" stroke-width="1.8" stroke-opacity=".9"/>'
                      + f'<path d="{p2}" stroke="{GOLD}" stroke-width="1.6" stroke-opacity=".7"/>'))
    write(f"screen-fleet-{lang}.svg", doc(W, H, f"{s[9]} ({misc(lang, 'concept_alt')}).",
                                          head + "".join(sc) + screen_end(W), FADE))


# ───────────────────────── screen 5: the phone ─────────────────────────
def phone(x, y, w=230, h=460):
    return (f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="34" fill="{BLACK}" stroke="{EDGE2}" stroke-width="1.5"/>'
            f'<rect x="{x + w / 2 - 34}" y="{y + 12}" width="68" height="18" rx="9" fill="#0B0F14"/>')


def screen_mobile(lang):
    W, H = 1200, 540
    s = tr(lang, "screen_mobile", {"en": ("ON THE PHONE", "Fleet, alerts, tunnels.",
                ["Android first, iOS later. The phone is", "the only device that can scan Keel's", "QR code, and it confirms every action",
                 "with biometrics."],
                "Fleet", "All good, except api-eu-01", "with disk at 86 %.", ("Fleet", "Alerts", "Tunnels", "Account"),
                "Pairing", "Compare this code with the one", "shown in Keel, then approve there.", "Waiting for Keel…",
                "Phone app: fleet tab and pairing code"),
         "pt": ("NO TELEMÓVEL", "Frota, alertas, túneis.",
                ["Android primeiro, iOS depois. O telemóvel", "é o único dispositivo que lê o QR code", "do Keel, e confirma cada ação com",
                 "biometria."],
                "Frota", "Tudo bem, exceto api-eu-01", "com o disco a 86 %.", ("Frota", "Alertas", "Túneis", "Conta"),
                "Emparelhar", "Compara este código com o que", "aparece no Keel e aprova lá.", "À espera do Keel…",
                "App no telemóvel: separador Frota e código de emparelhamento")})
    head = screen_frame(W, H, lang, s[0], s[1], s[2])
    a, b = 500, 830
    sc = [phone(a, 40), phone(b, 40)]
    # phone A: fleet
    pa = (t(a + 22, 84, s[3], 20, 800) + t(a + 22, 110, s[4], 11.5, 600, SOFT) + t(a + 22, 126, s[5], 11.5, 600, AMBER)
          + ring(a + 115, 214, 62, (86, 63, 37), 6, 3.6, begin=0.3) + device("vps", a + 115, 214, 0.9, AMBER)
          + t(a + 115, 300, "api-eu-01", 13, 800, extra=' text-anchor="middle"'))
    for i, (dev, v) in enumerate((("rack", (52, 41, 18)), ("board", (61, 54, 23)), ("mini", (34, 28, 12)))):
        x = a + 50 + i * 65
        pa += ring(x, 352, 24, v, 3, 2.4, begin=0.6 + i * 0.1) + device(dev, x, 352, 0.36)
    tabs = ""
    for i, lab in enumerate(s[6]):
        x = a + 30 + i * 57
        tabs += (f'<circle cx="{x}" cy="{446}" r="3" fill="{GOLD if i == 0 else EDGE2}"/>'
                 + t(x, 466, lab, 9.5, 700 if i == 0 else 600, GOLD if i == 0 else MUTED, extra=' text-anchor="middle"'))
    sc.append(fade(2, pa + f'<rect x="{a + 16}" y="430" width="198" height="1" fill="{EDGE}"/>' + tabs))
    # phone B: SAS
    pb = (t(b + 22, 84, s[7], 20, 800) + icon("shield", b + 115, 150, 2.2, GOLD, 1.3)
          + t(b + 115, 222, "Keel · prod-web-01", 11.5, 700, MUTED, extra=' text-anchor="middle" letter-spacing=".6"')
          + f'<rect x="{b + 26}" y="238" width="178" height="62" rx="14" fill="{CARD}" stroke="{GOLD}" stroke-opacity=".45"/>'
          + t(b + 115, 281, "042 917", 30, 700, GOLD, MONO, ' text-anchor="middle" letter-spacing="2"')
          + t(b + 115, 330, s[8], 11, 500, SOFT, extra=' text-anchor="middle"') + t(b + 115, 346, s[9], 11, 500, SOFT, extra=' text-anchor="middle"')
          + f'<rect x="{b + 26}" y="390" width="178" height="40" rx="20" fill="{CARD}" stroke="{EDGE2}"/>'
          + f'<circle cx="{b + 48}" cy="410" r="5" stroke="{GOLD}" stroke-width="2" stroke-dasharray="20 12">'
            f'<animateTransform attributeName="transform" type="rotate" from="0 {b + 48} 410" to="360 {b + 48} 410" dur="1.2s" repeatCount="indefinite"/></circle>'
          + t(b + 62, 414, s[10], 10.5, 600, SOFT))
    sc.append(fade(3, pb))
    write(f"screen-mobile-{lang}.svg", doc(W, H, f"{s[11]} ({misc(lang, 'concept_alt')}).",
                                           head + "".join(sc) + screen_end(W), FADE))


# ───────────────────────── pairing flow ─────────────────────────
def flow_pairing(lang):
    W, H = 1200, 430
    s = tr(lang, "flow_pairing", {"en": ("PAIRING PROTOCOL v1", [
        ("server", "Keel", "Offer", ["An admin re-enters password", "and 2FA, picks a role.", "QR: single use, 120 s."]),
        ("phone", "Phone", "Scan and claim", ["Pins Keel's key from the QR,", "sends its own Ed25519", "public key and a nonce."]),
        ("shield", "Phone", "Verify", ["Checks Keel's signature", "over the transcript, then", "shows a 6-digit code."]),
        ("check", "Keel", "Human approval", ["The admin compares the", "code on both screens", "and approves (5 min)."]),
        ("laptop", "Desktop", "Delegate or code", ["The phone delegates it, or", "the desktop pastes a Keel", "code itself (5 min)."])],
        "There is no manual URL, token or password path. Without a code from Keel, there is no pairing.",
        "Pairing flow: offer in Keel, scan and claim on the phone, verify Keel's signature, human approval in Keel, delegation to the desktop or a code pasted on it."),
         "pt": ("PROTOCOLO DE EMPARELHAMENTO v1", [
        ("server", "Keel", "Oferta", ["Um admin volta a escrever a", "password e o 2FA, e escolhe", "o papel. QR: uso único, 120 s."]),
        ("phone", "Telemóvel", "Ler e reclamar", ["Fixa a chave do Keel do QR,", "envia a sua chave pública", "Ed25519 e um nonce."]),
        ("shield", "Telemóvel", "Verificar", ["Confere a assinatura do Keel", "sobre a transcrição e mostra", "um código de 6 dígitos."]),
        ("check", "Keel", "Aprovação humana", ["O admin compara o código", "nos dois ecrãs e aprova", "(5 min)."]),
        ("laptop", "Computador", "Delegar ou código", ["O telemóvel delega-o, ou o", "computador cola um código", "do Keel (5 min)."])],
        "Não há caminho por URL, token ou password escritos à mão. Sem um código do Keel não há emparelhamento.",
        "Fluxo de emparelhamento: oferta no Keel, leitura e pedido no telemóvel, verificação da assinatura do Keel, aprovação humana no Keel, delegação ao computador ou um código colado nele.")})
    flow_card(f"flow-pairing-{lang}.svg", s)


def flow_card(name, s, icon_foot="lock"):
    """Five numbered steps with arrows, then one line under them. s = (kicker, steps, foot, alt)."""
    W, H = 1200, 430
    cw, gap, x0, y0 = 212, 20, 30, 86
    body = ("<defs>" + gold_defs() + f'<clipPath id="frame"><rect width="{W}" height="{H}" rx="20"/></clipPath></defs>'
            + card(W, H, 20, CARD) + '<g clip-path="url(#frame)">'
            + t(32, 50, s[0], 12, 700, GOLD, extra=' letter-spacing="3"'))
    for i, (ic, who, title, lines) in enumerate(s[1]):
        x = x0 + i * (cw + gap)
        col = GOLD if who == "Keel" else GREEN
        c = (f'<rect x="{x}" y="{y0}" width="{cw}" height="250" rx="16" fill="{CARD2}" stroke="{EDGE}"/>'
             + f'<rect x="{x + 18}" y="{y0 + 20}" width="48" height="48" rx="12" fill="{col}" fill-opacity=".08" stroke="{col}" stroke-opacity=".4"/>'
             + icon(ic, x + 42, y0 + 44, 1.3, col)
             + t(x + cw - 18, y0 + 40, f"{i + 1:02d}", 22, 500, GOLD, SERIF, ' font-style="italic" text-anchor="end"')
             + t(x + 18, y0 + 100, who.upper(), 10.5, 700, col, extra=' letter-spacing="2"')
             + t(x + 18, y0 + 126, title, 17, 800, extra=' letter-spacing="-.3"')
             + "".join(t(x + 18, y0 + 160 + k * 21, ln, 12.5, 400, SOFT) for k, ln in enumerate(lines)))
        if i < 4:
            ax = x + cw + 2
            c += (f'<g stroke="{GOLD}" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round">'
                  f'<path d="M{ax} {y0 + 125}h{gap - 4}M{ax + gap - 9} {y0 + 120}l5 5-5 5">'
                  f'{anim("stroke-opacity", 2.4, [0.25, 1, 0.25], begin=-i * 0.4)}</path></g>')
        body += fade(i, c)
    body += (f'<rect x="32" y="{y0 + 278}" width="{W - 64}" height="1" fill="{EDGE}"/>'
             + icon(icon_foot, 44, y0 + 306, 0.85) + t(62, y0 + 311, s[2], 13.5, 600, SOFT)
             + f'<rect x="0" y="0" width="{W}" height="1.5" fill="url(#goldH)" opacity=".5">{anim("x", 9, [-W, W])}</rect></g>')
    write(name, doc(W, H, s[3], body, FADE))


# ───────────────────────── account flow ─────────────────────────
FLOW_ACCOUNT = {"en": ('VIGIL ACCOUNT · OPTIONAL', [('key', 'Device', 'Sign in', ['Google, or the X Delta', 'Core account: password', 'and two-step code.']), ('laptop', 'New device', 'Pending', ['A new device waits until', 'a trusted one approves', 'it; it sees nothing yet.']), ('check', 'Both screens', 'Compare 6 digits', ['The same code on both', 'screens; Approve on the', 'trusted device.']), ('lock', 'Account', 'Encrypted list', ['The server list is sealed', 'on your devices; the', 'server cannot read it.']), ('phone', 'Phone', 'Hand-off', ['Admin servers reach the', 'computer through the', 'mailbox, no shared LAN.'])], 'The account never grants access to a server: that still needs a code from Keel and an approval there.', 'Vigil account: sign in with Google or the X Delta Core account, the new device waits, both screens show the same 6 digits and a trusted device approves it, the server list stays encrypted, and the phone hands servers to the computer through the account mailbox.'),
                "pt": ('CONTA VIGIL · OPCIONAL', [('key', 'Dispositivo', 'Entrar', ['Google, ou a conta X Delta', 'Core: palavra-passe e', 'código de dois passos.']), ('laptop', 'Novo dispositivo', 'Pendente', ['Um dispositivo novo espera', 'até um de confiança o', 'aprovar; ainda não vê nada.']), ('check', 'Os dois ecrãs', 'Comparar código', ['O mesmo código nos dois', 'ecrãs; Aprovar no', 'dispositivo de confiança.']), ('lock', 'Conta', 'Lista cifrada', ['A lista de servidores é', 'cifrada nos teus aparelhos;', 'o servidor não a lê.']), ('phone', 'Telemóvel', 'Entrega', ['Os servidores em que é admin', 'chegam ao computador pela', 'caixa da conta, sem LAN.'])], 'A conta nunca dá acesso a um servidor: isso continua a exigir um código do Keel e uma aprovação lá.', 'Conta Vigil: entrar com Google ou com a conta X Delta Core, o novo dispositivo espera, os dois ecrãs mostram os mesmos 6 dígitos e um dispositivo de confiança aprova, a lista de servidores fica cifrada e o telemóvel entrega servidores ao computador pela caixa da conta.')}


def flow_account(lang):
    """Same layout as the pairing flow: sign-in, pending device, code comparison, encrypted list, hand-off."""
    s = tr(lang, "flow_account", FLOW_ACCOUNT)
    flow_card(f"flow-account-{lang}.svg", s, icon_foot="shield")


# ───────────────────────── architecture boards ─────────────────────────
ARCH_EN = {
    "kicker": "ARCHITECTURE · v1",
    "device": "ON EACH DEVICE",
    "shells": [("macOS shell", ["Swift · NSPanel above", "the menu bar (notch)"]),
               ("Windows shell", ["Win32 tray icon,", "alert balloon"]),
               ("Android / iOS", ["The Flutter app", "is the whole app"])],
    "ui_title": "Flutter UI (Dart)",
    "ui_lines": ["Fleet, server page, pairing wizard, desktop hand-off; the notch and tray get their data from it.",
                 "One codebase for every platform; native shells host it where the OS needs them."],
    "core_line": "Shared by every platform. No UI, no platform code.",
    "core_chips": ["crypto", "pairing", "signed requests", "hand-off", "HTTP client"],
    "ks_title": "Platform keystore",
    "ks_lines": ["Keychain (this device only) · Android Keystore · Windows DPAPI.",
                 "Seals the device's Ed25519 seed; it is used to sign only inside the Rust core."],
    "server": "ON THE SERVER",
    "keel_title": "XDC Keel · Vigil module",
    "keel_lines": ["/api/vigil/pair/*  pairing", "/api/vigil/v1/*  device API", "devices, roles, revocation",
                   "nonce cache, clock window 60 s", "audit log"],
    "key_title": "Keel identity key",
    "key_lines": ["Ed25519; its public key travels", "in the QR code and is pinned"],
    "set_title": "Settings → Vigil",
    "set_lines": ["Pairing offers, human approval,", "device list and Revoke"],
    "v2_title": "Planned for v2",
    "v2_line": "zero-knowledge relay, push",
    "signed": "signed",
    "alt": ("Vigil architecture: on each device, native shells host a Flutter UI that calls a shared Rust core "
            "(crypto, pairing, signed requests, hand-off) through flutter_rust_bridge, with keys sealed by the platform keystore; "
            "on the server, the Vigil module of XDC Keel answers signed requests."),
}

REQ_EN = {
    "kicker": "SIGNED REQUEST · v1",
    "msg_label": "signed message (lines joined by \\n)",
    "body_hash": "hex(SHA-256(body))",
    "hdr_label": "headers sent with the request",
    "headers": [("X-Vigil-Device", "device id"), ("X-Vigil-Time", "Unix seconds"),
                ("X-Vigil-Nonce", "16 random bytes, base64url"), ("X-Vigil-Signature", "base64url")],
    "rejects": "Keel rejects: clock off by > 60 s, nonce seen in 10 min, revoked device, bad signature.",
    "alt": ("Signed request: the message XDC-VIGIL-REQ-v1, method, path, time, nonce and the SHA-256 of the body, "
            "signed with the device's Ed25519 key and sent in four X-Vigil headers."),
}


def box(x, y, w, h, title, lines, col=GOLD, fill=CARD2, title_size=14):
    return (f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="12" fill="{fill}" stroke="{col}" stroke-opacity=".38"/>'
            + t(x + 16, y + 26, title, title_size, 800, TXT)
            + "".join(t(x + 16, y + 48 + k * 18, ln, 11.5, 500, SOFT) for k, ln in enumerate(lines)))


def arch_overview(lang):
    s = tr(lang, "arch_overview", {"en": ARCH_EN})
    W, H = 1200, 600
    body = ("<defs>" + gold_defs() + f'<clipPath id="frame"><rect width="{W}" height="{H}" rx="20"/></clipPath></defs>'
            + card(W, H, 20, CARD) + '<g clip-path="url(#frame)">'
            + t(32, 46, s["kicker"], 12, 700, GOLD, extra=' letter-spacing="3"'))
    # device frame
    body += (f'<rect x="32" y="70" width="740" height="500" rx="16" fill="{BG}" stroke="{EDGE2}" stroke-dasharray="5 5"/>'
             + t(52, 98, s["device"], 11, 700, MUTED, extra=' letter-spacing="2"'))
    for i, (ti, ln) in enumerate(s["shells"]):
        body += fade(i, box(52 + i * 236, 116, 220, 84, ti, ln, GREEN))
    body += fade(3, box(52, 220, 700, 90, s["ui_title"], s["ui_lines"], GOLD))
    body += (f'<g stroke="{GOLD}" stroke-opacity=".6" stroke-width="1.4"><path d="M402 310v24"/><path d="M397 328l5 6 5-6"/></g>'
             + t(414, 328, "flutter_rust_bridge", 11, 600, GOLD, MONO))
    cb = box(52, 344, 700, 120, "vigil-core (Rust)", [s["core_line"]], GOLD)
    cx = 68
    for c in s["core_chips"]:
        w = text_w(c, 12, 0.3) + 26
        cb += (f'<rect x="{n(cx)}" y="404" width="{n(w)}" height="30" rx="15" fill="{GOLD}" fill-opacity=".08" stroke="{GOLD}" stroke-opacity=".35"/>'
               + t(cx + 13, 423.5, c, 12, 700, GOLD_L, MONO))
        cx += w + 10
    body += fade(4, cb)
    body += fade(5, box(52, 482, 700, 70, s["ks_title"], s["ks_lines"], SLATE))
    # server
    body += (f'<rect x="828" y="70" width="340" height="500" rx="16" fill="{BG}" stroke="{EDGE2}" stroke-dasharray="5 5"/>'
             + t(848, 98, s["server"], 11, 700, MUTED, extra=' letter-spacing="2"'))
    body += fade(6, box(848, 116, 300, 150, s["keel_title"], s["keel_lines"], GOLD))
    body += fade(7, box(848, 286, 300, 84, s["key_title"], s["key_lines"], GOLD))
    body += fade(8, box(848, 390, 300, 84, s["set_title"], s["set_lines"], GOLD))
    body += fade(9, f'<rect x="848" y="494" width="300" height="58" rx="12" stroke="{MUTED}" stroke-opacity=".5" stroke-dasharray="4 4"/>'
                    + t(864, 518, s["v2_title"], 13, 800, MUTED) + t(864, 538, s["v2_line"], 11.5, 500, MUTED))
    # link
    body += (f'<path d="M752 404H848" stroke="{GOLD}" stroke-width="1.6" stroke-dasharray="6 5">{anim("stroke-dashoffset", 1.5, [22, 0])}</path>'
             + f'<path d="M842 399l6 5-6 5" stroke="{GOLD}" stroke-width="1.6"/>'
             + t(800, 392, "HTTPS", 11, 700, GOLD, MONO, ' text-anchor="middle"')
             + t(800, 424, s["signed"], 10.5, 600, SOFT, extra=' text-anchor="middle"')
             + f'<rect x="0" y="0" width="{W}" height="1.5" fill="url(#goldH)" opacity=".5">{anim("x", 9, [-W, W])}</rect></g>')
    write(f"arch-overview{suffix(lang)}.svg", doc(W, H, s["alt"], body, FADE))


def arch_request(lang):
    s = tr(lang, "arch_request", {"en": REQ_EN})
    W, H = 1200, 330
    lines = [("XDC-VIGIL-REQ-v1", GOLD), ("POST", TXT), ("/api/vigil/v1/tunnel", TXT), ("1765139000", SOFT),
             ("q3Vb0yK1x8…", SOFT), (s["body_hash"], MUTED)]
    body = ("<defs>" + gold_defs() + f'<clipPath id="frame"><rect width="{W}" height="{H}" rx="20"/></clipPath></defs>'
            + card(W, H, 20, CARD) + '<g clip-path="url(#frame)">'
            + t(32, 46, s["kicker"], 12, 700, GOLD, extra=' letter-spacing="3"'))
    msg = f'<rect x="32" y="68" width="520" height="232" rx="12" fill="{BG}" stroke="{EDGE2}"/>' + t(50, 94, s["msg_label"], 11, 600, MUTED)
    for i, (ln, col) in enumerate(lines):
        msg += t(50, 128 + i * 27, ln, 14, 600, col, MONO)
    body += fade(0, msg)
    body += (f'<g stroke="{GOLD}" stroke-width="1.6"><path d="M560 184h70"/><path d="M624 179l6 5-6 5"/></g>'
             + t(595, 172, "Ed25519", 11, 700, GOLD, MONO, ' text-anchor="middle"'))
    hd = f'<rect x="640" y="68" width="528" height="232" rx="12" fill="{BG}" stroke="{EDGE2}"/>' + t(658, 94, s["hdr_label"], 11, 600, MUTED)
    for i, (k, v) in enumerate(s["headers"]):
        hd += t(658, 132 + i * 34, k, 14, 700, GOLD_L, MONO) + t(840, 132 + i * 34, v, 13, 500, SOFT)
    rejects = s["rejects"]
    if text_w(rejects, 11) > 490:               # wrap at the space nearest the middle so it stays inside the box
        mid = len(rejects) // 2
        cut = min((i for i, c in enumerate(rejects) if c == " "), key=lambda i: abs(i - mid))
        hd += t(658, 266, rejects[:cut], 11, 600, MUTED) + t(658, 284, rejects[cut + 1:], 11, 600, MUTED)
    else:
        hd += t(658, 282, rejects, 11, 600, MUTED)
    body += fade(1, hd) + f'<rect x="0" y="0" width="{W}" height="1.5" fill="url(#goldH)" opacity=".5">{anim("x", 9, [-W, W])}</rect></g>'
    write(f"arch-request{suffix(lang)}.svg", doc(W, H, s["alt"], body, FADE))


# ───────────────────────── design system boards ─────────────────────────
DS_EN = {
    "colour": "COLOUR",
    "groups": [("Surfaces", ["Background", "Surface", "Surface 2", "Line", "Notch"]),
               ("Text and accent", ["Text", "Text 2", "Gold", "Gold light", "Gold deep"]),
               ("States", ["Operational", "Warning", "Critical", "Maintenance", "Idle"])],
    "palette_alt": "Vigil colour tokens: surfaces, text and gold accent, and the five states.",
    "type": "TYPE",
    "manrope": "Interface · 800 / 700 / 600 / 400",
    "fraunces": "Highlight words · italic 500",
    "mono": "Technical values · 600 / 400",
    "scale": ["Display", "Title", "Heading", "Body", "Caption", "Kicker"],
    "type_alt": ("Vigil type: Manrope for the interface, Fraunces italic for highlight words, JetBrains Mono for "
                 "technical values, and the size scale."),
    "machines": "MACHINE IMAGES",
    "devices": ["Laptop", "Mac mini", "Desktop", "Rack server", "VPS", "Board"],
    "devices_alt": "Machine image library: laptop, Mac mini, desktop, rack server, VPS and board.",
    "components": "COMPONENTS",
    "glyphs_title": "Notch glyphs",
    "glyphs": ["Server", "Site", "No contact", "Maintenance", "Warning", "Critical"],
    "ring_title": "Server ring",
    "ring_legend": ["Disk", "Memory", "CPU"],
    "strip_title": "Notch strip",
    "buttons_title": "Buttons and status",
    "buttons": ["Open Keel", "Tunnel…", "Cancel"],
    "chips": ["Operational", "Warning", "Critical", "Maintenance"],
    "components_alt": "Vigil components: notch glyphs, the server ring, the notch strip, buttons and status chips.",
}


BRAND = {
    "en": {"kicker": "BRAND", "dark": "On dark", "light": "On light", "clear": "Clear space", "sizes": "Smallest sizes",
           "alt": "The XDC Vigil mark, an eye whose pupil is a two-unit server stack: gold on near-black, dark gold on ivory, its clear space, and the mark at 64, 32, 24 and 16 px."},
    "pt": {"kicker": "MARCA", "dark": "Sobre escuro", "light": "Sobre claro", "clear": "Área livre", "sizes": "Tamanhos mínimos",
           "alt": "A marca do XDC Vigil, um olho cuja pupila é uma pilha de dois servidores: dourado sobre quase preto, dourado escuro sobre marfim, a sua área livre e a marca a 64, 32, 24 e 16 px."},
}


def ds_brand(lang):
    s = tr(lang, "brand", BRAND)
    W, H = 1200, 330
    body = ("<defs>" + gold_defs() + "</defs>" + card(W, H, 20, CARD) + t(32, 46, s["kicker"], 12, 700, GOLD, extra=' letter-spacing="3"'))
    tiles = [(32, s["dark"]), (312, s["light"]), (592, s["clear"]), (872, s["sizes"])]
    for i, (x, lab) in enumerate(tiles):
        body += fade(i, f'<rect x="{x}" y="70" width="268" height="200" rx="16" fill="{CARD2}" stroke="{EDGE}"/>'
                     + t(x + 18, 300, lab, 13, 700, SOFT))
    body += fade(0, '<rect x="44" y="82" width="244" height="176" rx="12" fill="#07090A"/>' + vigil_mark(166, 170, 150))
    body += fade(1, '<rect x="324" y="82" width="244" height="176" rx="12" fill="#F4F1EA"/>' + vigil_mark(446, 170, 150, "#8A6420"))
    # clear space: the master file's own margin (152 of 1024 units on each side of the eye)
    body += fade(2, f'<rect x="652" y="96" width="148" height="148" stroke="{GOLD}" stroke-opacity=".45" stroke-dasharray="4 4"/>'
                    f'<rect x="674" y="118" width="104" height="104" stroke="{EDGE2}"/>' + vigil_mark(726, 170, 104)
                    + t(726, 90, "152 / 1024", 10.5, 600, MUTED, MONO, ' text-anchor="middle"'))
    sx = 900
    for k, px in enumerate((64, 32, 24, 16)):
        body += fade(3, vigil_mark(sx + px / 2, 170, px) + t(sx + px / 2, 222, f"{px}", 11, 600, MUTED, MONO, ' text-anchor="middle"'))
        sx += px + 30
    write(f"ds-brand{suffix(lang)}.svg", doc(W, H, s["alt"], body, FADE))


def ds_palette(lang):
    s = tr(lang, "ds", {"en": DS_EN})
    W, H = 1200, 380
    values = [[BG, CARD, CARD2, EDGE, BLACK], [TXT, MUTED, GOLD, GOLD_L, GOLD_D], [GREEN, AMBER, CORAL, SLATE, MUTED]]
    body = ("<defs>" + gold_defs() + "</defs>" + card(W, H, 20, CARD) + t(32, 46, s["colour"], 12, 700, GOLD, extra=' letter-spacing="3"'))
    for gi, ((g, names), vals) in enumerate(zip(s["groups"], values)):
        y = 74 + gi * 100
        body += t(32, y + 40, g, 14, 800, TXT)
        for i, (name, hexv) in enumerate(zip(names, vals)):
            x = 220 + i * 192
            body += fade(gi * 5 + i, f'<rect x="{x}" y="{y + 6}" width="56" height="56" rx="12" fill="{hexv}" stroke="{EDGE2}"/>'
                         + t(x + 68, y + 30, name, 13, 700, TXT) + t(x + 68, y + 50, hexv, 12, 500, MUTED, MONO))
    write(f"ds-palette{suffix(lang)}.svg", doc(W, H, s["palette_alt"], body, FADE))


def ds_type(lang):
    s = tr(lang, "ds", {"en": DS_EN})
    W, H = 1200, 300
    body = ("<defs>" + SHINE + gold_defs() + "</defs>" + card(W, H, 20, CARD) + t(32, 46, s["type"], 12, 700, GOLD, extra=' letter-spacing="3"')
            + t(32, 118, "Manrope", 46, 800, extra=' letter-spacing="-1.2"') + t(34, 146, s["manrope"], 12.5, 500, MUTED)
            + f'<text x="420" y="118" font-family="{SERIF}" font-style="italic" font-size="50" font-weight="500" fill="url(#shine)">Fraunces</text>'
            + t(422, 146, s["fraunces"], 12.5, 500, MUTED)
            + t(780, 114, "JetBrains Mono", 30, 600, GOLD_L, MONO) + t(782, 146, s["mono"], 12.5, 500, MUTED)
            + f'<rect x="32" y="178" width="{W - 64}" height="1" fill="{EDGE}"/>')
    sizes = [34, 28, 20, 15, 13, 11]
    x = 32
    for i, (lab, sz) in enumerate(zip(s["scale"], sizes)):
        body += fade(i, t(x, 240, "Aa", min(sz, 40), 800) + t(x, 270, f"{lab} · {n(sz)}", 11.5, 600, MUTED))
        x += 190
    write(f"ds-type{suffix(lang)}.svg", doc(W, H, s["type_alt"], body, FADE, serif=True))


def ds_devices(lang):
    s = tr(lang, "ds", {"en": DS_EN})
    W, H = 1200, 250
    keys = ["laptop", "mini", "desktop", "rack", "vps", "board"]
    body = "<defs>" + gold_defs() + "</defs>" + card(W, H, 20, CARD) + t(32, 46, s["machines"], 12, 700, GOLD, extra=' letter-spacing="3"')
    for i, (k, lab) in enumerate(zip(keys, s["devices"])):
        x = 112 + i * 196
        body += fade(i, f'<circle cx="{x}" cy="132" r="56" fill="{CARD2}" stroke="{EDGE}"/>' + device(k, x, 132, 1.5)
                     + t(x, 214, lab, 13.5, 700, TXT, extra=' text-anchor="middle"'))
    write(f"ds-devices{suffix(lang)}.svg", doc(W, H, s["devices_alt"], body, FADE))


def ds_components(lang):
    s = tr(lang, "ds", {"en": DS_EN})
    W, H = 1200, 400
    body = ("<defs>" + gold_defs() + "</defs>" + card(W, H, 20, CARD) + t(32, 46, s["components"], 12, 700, GOLD, extra=' letter-spacing="3"'))
    # notch glyphs
    kinds = [("dot", MUTED), ("square", MUTED), ("hollow", MUTED), ("tiny", SLATE), ("dot", AMBER), ("dot", CORAL)]
    body += t(32, 86, s["glyphs_title"], 14, 800)
    for i, ((k, c), lab) in enumerate(zip(kinds, s["glyphs"])):
        x = 40 + i * 92
        body += f'<rect x="{x - 14}" y="102" width="28" height="28" rx="8" fill="{BLACK}"/>' + sym(k, x, 116, c, pulse=(c == CORAL)) + t(x, 150, lab, 11, 600, SOFT, extra=' text-anchor="middle"')
    # ring
    body += t(620, 86, s["ring_title"], 14, 800) + ring(690, 160, 52, (52, 41, 18), 5.4, 3.4) + device("rack", 690, 160, 0.78)
    body += ring(830, 160, 52, (88, 63, 37), 5.4, 3.4, begin=0.3) + device("vps", 830, 160, 0.78, AMBER)
    for i, (lab, c) in enumerate(zip(s["ring_legend"] + ["≥ 85 %"], (GREEN, IVORY, GOLD, AMBER))):
        body += f'<circle cx="{920}" cy="{118 + i * 24}" r="5" stroke="{c}" stroke-width="2.4"/>' + t(934, 122 + i * 24, lab, 12, 600, SOFT)
    # notch bar
    body += t(32, 206, s["strip_title"], 14, 800) + notch_bar(300, 222, 260, 32)
    # buttons and chips
    body += t(32, 300, s["buttons_title"], 14, 800)
    bx = 32
    for lab, primary in zip(s["buttons"], (True, False, False)):
        w = text_w(lab, 13, 0.2) + 34
        body += (f'<rect x="{n(bx)}" y="318" width="{n(w)}" height="36" rx="18" fill="{GOLD if primary else CARD2}" stroke="{GOLD if primary else EDGE2}"/>'
                 + t(bx + 17, 341, lab, 13, 700, "#14110A" if primary else TXT))
        bx += w + 10
    bx += 20
    for lab, c in zip(s["chips"], (GREEN, AMBER, CORAL, SLATE)):
        cp, w = chip(bx, 326, lab, c)
        body += cp
        bx += w + 8
    write(f"ds-components{suffix(lang)}.svg", doc(W, H, s["components_alt"], body, FADE))


# ───────────────────────── page header and footer ─────────────────────────
def page_header(lang, key):
    kicker, a, b, sub = PAGES[lang][key]
    W, H = 1200, 250
    rx_ = 1030
    body = ("<defs>" + SHINE + gold_defs()
            + f'<radialGradient id="glow"><stop offset="0" stop-color="{GOLD}" stop-opacity=".15"/><stop offset="1" stop-color="{GOLD}" stop-opacity="0"/></radialGradient>'
            + f'<clipPath id="frame"><rect width="{W}" height="{H}" rx="20"/></clipPath></defs>'
            + card(W, H, 20, BG) + '<g clip-path="url(#frame)">'
            + f'<circle cx="{rx_}" cy="125" r="200" fill="url(#glow)"/>'
            + orbit_lines(900, 130, [(420, 90, -6, 26), (300, 60, 8, 18)], seed=7)
            + ring(rx_, 125, 66, (72, 54, 33), 6, 4, begin=0.2) + device("rack", rx_, 125, 1.05)
            + fade(0, vigil_mark(76, 71, 36) + t(104, 76, kicker, 12.5, 700, GOLD, extra=' letter-spacing="3.4"'))
            + fade(1, f'<text x="56" y="150" font-family="{SANS}" font-size="46" font-weight="800" letter-spacing="-1.4" fill="{TXT}">'
                      f'{esc(a)} <tspan font-family="{SERIF}" font-style="italic" font-weight="500" fill="url(#shine)">{esc(b)}</tspan></text>')
            + fade(2, t(58, 192, sub, 16, 400, MUTED))
            + f'<rect x="0" y="{H - 1.5}" width="{W}" height="1.5" fill="url(#goldH)" opacity=".7"/></g>')
    write(f"page-{key}-{lang}.svg", doc(W, H, f"{kicker} — {a} {b} {sub}", body, FADE, serif=True))


def footer(lang):
    s = L[lang]
    W, H = 1200, 260
    sep = f'  <tspan fill="{GOLD}">·</tspan>  '
    body = ("<defs>" + SHINE + gold_defs()
            + f'<radialGradient id="glow"><stop offset="0" stop-color="{GOLD}" stop-opacity=".12"/><stop offset="1" stop-color="{GOLD}" stop-opacity="0"/></radialGradient>'
            + f'<clipPath id="frame"><rect width="{W}" height="{H}" rx="20"/></clipPath></defs>'
            + card(W, H, 20, BG) + '<g clip-path="url(#frame)">'
            + '<ellipse cx="600" cy="112" rx="460" ry="120" fill="url(#glow)"/>'
            + orbit_lines(600, 130, [(585, 116, 0, 40)], seed=4)
            + vigil_mark(600, 46, 46)
            + vigil_title(600, 118, 56, "middle")
            + f'<text x="600" y="150" text-anchor="middle" font-family="{SANS}" font-size="13" font-weight="700" letter-spacing="3.6" fill="{SOFT}">{esc(s["foot_kicker"])}</text>'
            + f'<text x="600" y="178" text-anchor="middle" font-family="{SANS}" font-size="14" fill="{MUTED}">{sep.join(esc(x) for x in s["foot_row"])}</text>'
            + f'<line x1="380" y1="200" x2="820" y2="200" stroke="{EDGE2}"/>'
            + f'<text x="600" y="228" text-anchor="middle" font-family="{SANS}" font-size="13" font-weight="600" fill="{SOFT}">{esc(s["foot_by"])}</text>'
            + f'<rect x="0" y="0" width="{W}" height="1.5" fill="url(#goldH)" opacity=".7"/></g>')
    write(f"footer-{lang}.svg", doc(W, H, s["foot_alt"], body, serif=True))


if __name__ == "__main__":
    print(f"Writing docs/assets/{VERSION} …")
    for code, short, name in LANG_BTNS:
        lang_button(code, short, name, False)
        lang_button(code, short, name, True)
    for lang in LANGS:
        header(lang)
        button(lang, "pairing", "qr", primary=True)
        button(lang, "screens", "grid")
        button(lang, "security", "shield")
        download_card(lang)
        for i, (title, kicker) in enumerate(SECTIONS[lang], start=1):
            section(lang, i, title, kicker)
        screen_notch(lang)
        screen_ring(lang)
        screen_server(lang)
        screen_fleet(lang)
        screen_mobile(lang)
        flow_pairing(lang)
        flow_account(lang)
        for key in PAGES[lang]:
            page_header(lang, key)
        footer(lang)
        arch_overview(lang)
        arch_request(lang)
        ds_brand(lang)
        ds_palette(lang)
        ds_type(lang)
        ds_devices(lang)
        ds_components(lang)
    print(f"OK: {_count['n']} valid SVGs, {_count['kb']:.0f} KB")
