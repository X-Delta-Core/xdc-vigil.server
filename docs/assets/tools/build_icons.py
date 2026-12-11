"""Regenerates every Vigil icon (mobile launcher, adaptive and notification icons, Windows .ico used by the window,
taskbar and tray, macOS/iOS AppIcon sets, Linux hicolor set, web favicons and manifest, PNG masters) from
docs/assets/brand/vigil-mark.svg. The generator itself is tools/app_icons.py; this wrapper only lives next to
the other documentation tools.

Usage (repository root):  python docs/assets/tools/build_icons.py     (needs Pillow)
"""
import runpy
from pathlib import Path

runpy.run_path(str(Path(__file__).resolve().parents[3] / 'tools' / 'app_icons.py'), run_name='__main__')