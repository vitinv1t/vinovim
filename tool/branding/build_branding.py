"""VINOVIM brand generator.

Builds every brand asset as PNG into assets/branding/ (plus the Windows .ico).
Vector sources are generated in a temporary folder and rendered with the
Microsoft Edge that ships with Windows (headless). Standard library only.

    python tool/branding/build_branding.py [--preview DIR] [group ...]
"""
from __future__ import annotations

import os
import shutil
import struct
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'assets' / 'branding'
FONTS = ROOT / 'assets' / 'fonts'

from brand_core import (BLUE, CANVAS, CENTER, CYAN, MAGENTA, PINK, SYMBOL, VIOLET, VOID,
                        WHITE)
from characters import POSES, mascot

WORD = 'VINOVIM'
WORD_SIZE = 64          # Sora Bold
WORD_W = 310.0          # measured advance width at 64 px
WORD_CAP = 46.0         # cap height at 64 px


# ==========================================================================
# Material
# ==========================================================================
def body_gradient(gid: str) -> str:
    return (f'<linearGradient id="{gid}" x1="0.12" y1="0.08" x2="0.88" y2="0.96">'
            f'<stop offset="0" stop-color="{PINK}"/><stop offset="0.36" stop-color="{MAGENTA}"/>'
            f'<stop offset="0.7" stop-color="{VIOLET}"/><stop offset="1" stop-color="{BLUE}"/>'
            '</linearGradient>')


def puffy_filter(fid: str, edge: float = 2.2, height: float = 3.2) -> str:
    """Inflated glossy material: a tube of light along the contour (pink-white
    from the top-left, cyan from the bottom-right) and soft volume inside."""
    return f'''<filter id="{fid}" filterUnits="userSpaceOnUse" x="-60" y="-60" width="240" height="240" color-interpolation-filters="sRGB">
 <feGaussianBlur in="SourceAlpha" stdDeviation="{edge}" result="b"/>
 <feSpecularLighting in="b" surfaceScale="{height}" specularConstant="1.1" specularExponent="18" lighting-color="#FFE3F4" result="s1"><feDistantLight azimuth="235" elevation="38"/></feSpecularLighting>
 <feComposite in="s1" in2="SourceAlpha" operator="in" result="s1i"/>
 <feSpecularLighting in="b" surfaceScale="{height}" specularConstant="0.9" specularExponent="14" lighting-color="#7FE6FF" result="s2"><feDistantLight azimuth="45" elevation="30"/></feSpecularLighting>
 <feComposite in="s2" in2="SourceAlpha" operator="in" result="s2i"/>
 <feGaussianBlur in="SourceAlpha" stdDeviation="{edge * 3.2}" result="b2"/>
 <feDiffuseLighting in="b2" surfaceScale="5" diffuseConstant="1.15" lighting-color="#FFFFFF" result="d"><feDistantLight azimuth="235" elevation="55"/></feDiffuseLighting>
 <feComposite in="SourceGraphic" in2="d" operator="arithmetic" k1="1" k2="0" k3="0" k4="0" result="shaded"/>
 <feComposite in="shaded" in2="SourceGraphic" operator="arithmetic" k1="0" k2="0.55" k3="0.45" k4="0" result="mix"/>
 <feComposite in="s1i" in2="mix" operator="arithmetic" k1="0" k2="0.85" k3="1" k4="0" result="m2"/>
 <feComposite in="s2i" in2="m2" operator="arithmetic" k1="0" k2="0.8" k3="1" k4="0" result="m3"/>
 <feComposite in="m3" in2="SourceAlpha" operator="in"/>
</filter>'''


def symbol_3d(p: str, d: str = SYMBOL) -> str:
    return (f'<defs>{body_gradient(p + "g")}{puffy_filter(p + "f")}</defs>'
            f'<path fill-rule="evenodd" fill="url(#{p}g)" filter="url(#{p}f)" d="{d}"/>')


def symbol_soft(p: str) -> str:
    """Matte, softly lit version for the app icon (as in the reference)."""
    return f'''<defs>{body_gradient(p + "g")}
<filter id="{p}f" filterUnits="userSpaceOnUse" x="-60" y="-60" width="240" height="240" color-interpolation-filters="sRGB">
 <feGaussianBlur in="SourceAlpha" stdDeviation="6" result="b"/>
 <feDiffuseLighting in="b" surfaceScale="6" diffuseConstant="1.2" lighting-color="#FFFFFF" result="d"><feDistantLight azimuth="235" elevation="50"/></feDiffuseLighting>
 <feComposite in="SourceGraphic" in2="d" operator="arithmetic" k1="1" k2="0" k3="0" k4="0" result="shaded"/>
 <feComposite in="shaded" in2="SourceGraphic" operator="arithmetic" k1="0" k2="0.6" k3="0.45" k4="0" result="mix"/>
 <feComposite in="mix" in2="SourceAlpha" operator="in"/>
</filter></defs>
<path fill-rule="evenodd" fill="url(#{p}g)" filter="url(#{p}f)" d="{SYMBOL}"/>'''


def symbol_flat(p: str) -> str:
    return f'<defs>{body_gradient(p + "g")}</defs><path fill-rule="evenodd" fill="url(#{p}g)" d="{SYMBOL}"/>'


def symbol_mono(color: str) -> str:
    return f'<path fill-rule="evenodd" fill="{color}" d="{SYMBOL}"/>'


# ==========================================================================
# Wordmark (Sora Bold) & lockups
# ==========================================================================
def word(x: float, baseline: float, color: str, anchor: str = 'start', size: float = WORD_SIZE) -> str:
    return (f'<text x="{x}" y="{baseline}" text-anchor="{anchor}" font-family="Sora" '
            f'font-weight="700" font-size="{size}" fill="{color}">{WORD}</text>')


def lockup_horizontal(mark: str, color: str) -> tuple[str, str]:
    # symbol at 0.8 → body spans y 10–80 (centre 45); caps centred on 45.
    body = f'<g transform="scale(0.8)">{mark}</g>' + word(104, 45 + WORD_CAP / 2, color)
    return '4 0 422 90', body


def lockup_stacked(mark: str, color: str) -> tuple[str, str]:
    cx = 155.0
    body = (f'<g transform="translate({cx - CENTER[0] * 1.2} 0) scale(1.2)">{mark}</g>' +
            word(cx, 120 + 26 + WORD_CAP, color, anchor='middle'))
    return '0 6 310 198', body


# ==========================================================================
# App icon, splash, guideline sheets
# ==========================================================================
def centred(mark: str, cx: float, cy: float, s: float) -> str:
    return f'<g transform="translate({cx} {cy}) scale({s}) translate({-CENTER[0]} {-CENTER[1]})">{mark}</g>'


def tile(size: float, radius: float) -> str:
    """Dark neutral glass tile, as in the reference."""
    return f'''<defs>
<linearGradient id="tbg" x1="0.3" y1="0" x2="0.7" y2="1"><stop offset="0" stop-color="#242226"/><stop offset="0.55" stop-color="#141316"/><stop offset="1" stop-color="#0B0A0D"/></linearGradient>
<linearGradient id="tedge" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFFFFF" stop-opacity="0.22"/><stop offset="0.5" stop-color="#FFFFFF" stop-opacity="0.04"/><stop offset="1" stop-color="#FFFFFF" stop-opacity="0.12"/></linearGradient>
</defs>
<rect width="{size}" height="{size}" rx="{radius}" fill="url(#tbg)"/>
<rect x="{size * 0.004}" y="{size * 0.004}" width="{size * 0.992}" height="{size * 0.992}" rx="{radius * 0.992}" fill="none" stroke="url(#tedge)" stroke-width="{size * 0.006}"/>'''


def app_icon(radius_ratio: float) -> str:
    return tile(1024, 1024 * radius_ratio) + centred(symbol_soft('s'), 512, 518, 6.6)


def splash(w: int, h: int) -> str:
    m = min(w, h)
    s = m / 120 * 0.42
    cy = h / 2 - m * 0.06
    return (f'<defs><radialGradient id="aura" cx="0.5" cy="0.45" r="0.55"><stop offset="0" stop-color="{MAGENTA}" stop-opacity="0.22"/>'
            f'<stop offset="0.5" stop-color="{VIOLET}" stop-opacity="0.07"/><stop offset="1" stop-color="{VIOLET}" stop-opacity="0"/></radialGradient></defs>'
            f'<rect width="{w}" height="{h}" fill="{VOID}"/><rect width="{w}" height="{h}" fill="url(#aura)"/>' +
            centred(symbol_3d('s'), w / 2, cy, s) +
            word(w / 2, cy + 50 * s + m * 0.09, WHITE, anchor='middle', size=m * 0.085))


def palette_sheet() -> str:
    swatches = [('Rosa', PINK), ('Magenta', MAGENTA), ('Violeta', VIOLET), ('Azul', BLUE), ('Ciano', CYAN)]
    neutrals = [('Void', VOID), ('Canvas', CANVAS), ('Surface', '#110E19'), ('Texto', '#F5F2FA'), ('Texto 2', '#ABA4BC')]
    out = (f'<defs>{body_gradient("pg")}<linearGradient id="bar" x1="0" y1="0" x2="1" y2="0">'
           f'<stop offset="0" stop-color="{PINK}"/><stop offset="0.36" stop-color="{MAGENTA}"/>'
           f'<stop offset="0.7" stop-color="{VIOLET}"/><stop offset="1" stop-color="{BLUE}"/></linearGradient></defs>'
           f'<rect width="1600" height="1000" fill="{VOID}"/>'
           f'<text x="100" y="140" font-family="Sora" font-weight="700" font-size="56" fill="{WHITE}">Cores</text>'
           f'<text x="100" y="186" font-family="Inter" font-size="22" fill="#ABA4BC">O material da marca vai do rosa ao azul. Os fundos são quase pretos.</text>')
    for i, (name, hexv) in enumerate(swatches):
        x = 100 + i * 284
        out += (f'<rect x="{x}" y="240" width="260" height="260" rx="28" fill="{hexv}"/>'
                f'<text x="{x}" y="540" font-family="Sora" font-weight="700" font-size="24" fill="{WHITE}">{name}</text>'
                f'<text x="{x}" y="572" font-family="Inter" font-size="20" fill="#ABA4BC">{hexv}</text>')
    out += f'<rect x="100" y="620" width="1396" height="70" rx="35" fill="url(#bar)"/>'
    for i, (name, hexv) in enumerate(neutrals):
        x = 100 + i * 284
        out += (f'<rect x="{x}" y="740" width="260" height="120" rx="22" fill="{hexv}" stroke="#2A2433" stroke-width="2"/>'
                f'<text x="{x}" y="900" font-family="Sora" font-weight="700" font-size="22" fill="{WHITE}">{name}</text>'
                f'<text x="{x}" y="930" font-family="Inter" font-size="19" fill="#ABA4BC">{hexv}</text>')
    return out


def type_sheet() -> str:
    return (f'<rect width="1600" height="1000" fill="{VOID}"/>'
            f'<text x="100" y="140" font-family="Sora" font-weight="700" font-size="56" fill="{WHITE}">Tipografia</text>'
            f'<text x="100" y="250" font-family="Inter" font-size="22" fill="#ABA4BC">Títulos · Sora Bold</text>'
            f'<text x="100" y="400" font-family="Sora" font-weight="700" font-size="128" fill="{WHITE}">Aa VINOVIM</text>'
            f'<text x="100" y="470" font-family="Sora" font-weight="700" font-size="40" fill="{WHITE}">Continuar a ver · Em destaque · Novos episódios</text>'
            f'<text x="100" y="600" font-family="Inter" font-size="22" fill="#ABA4BC">Texto · Inter</text>'
            f'<text x="100" y="690" font-family="Inter" font-weight="600" font-size="60" fill="{WHITE}">Aa Bb Cc 0123456789</text>'
            f'<text x="100" y="760" font-family="Inter" font-size="28" fill="#D9D3E6">Uma série de ficção científica sobre uma tripulação perdida entre dois mundos.</text>'
            f'<text x="100" y="806" font-family="Inter" font-size="28" fill="#D9D3E6">2024 · 3 temporadas · Legendas PT · 4K HDR</text>')


def cover() -> str:
    m = 1080
    s = m / 120 * 0.5
    return (f'<defs><radialGradient id="aura" cx="0.5" cy="0.42" r="0.6"><stop offset="0" stop-color="{MAGENTA}" stop-opacity="0.16"/>'
            f'<stop offset="1" stop-color="{VIOLET}" stop-opacity="0"/></radialGradient></defs>'
            f'<rect width="1920" height="1080" fill="#0A0A0A"/><rect width="1920" height="1080" fill="url(#aura)"/>' +
            centred(symbol_3d('c'), 960, 430, s) + word(960, 860, WHITE, anchor='middle', size=150))


# ==========================================================================
# Rendering
# ==========================================================================
EDGE = next((p for p in (r'C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe',
                         r'C:\Program Files\Microsoft\Edge\Application\msedge.exe') if os.path.exists(p)), None)
TMP = Path(tempfile.mkdtemp(prefix='vinovim-brand-'))


def render(name: str, view_box: str, body: str, w: int, h: int) -> Path:
    """Render an SVG body to OUT/name.png (or an absolute path) at w x h."""
    out = Path(name) if os.path.isabs(name) else out_dir() / f'{name}.png'
    out.parent.mkdir(parents=True, exist_ok=True)
    html = TMP / f'r{abs(hash(name))}.html'
    html.write_text(
        '<!doctype html><meta charset="utf-8"><style>'
        f'@font-face{{font-family:Sora;src:url("{(FONTS / "Sora.ttf").as_uri()}");font-weight:100 800}}'
        f'@font-face{{font-family:Inter;src:url("{(FONTS / "Inter.ttf").as_uri()}");font-weight:100 900}}'
        'html,body{margin:0;width:100%;height:100%;background:transparent;overflow:hidden}svg{display:block}</style>'
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{view_box}" width="100%" height="100%" '
        f'preserveAspectRatio="xMidYMid meet">{body}</svg>'
        # Wait for the web fonts before the screenshot is taken.
        '<script>document.fonts.ready.then(()=>document.body.dataset.ready=1)</script>',
        encoding='utf-8')
    subprocess.run([EDGE, '--headless=new', '--disable-gpu', '--hide-scrollbars',
                    '--force-device-scale-factor=1', '--default-background-color=00000000',
                    '--virtual-time-budget=3000', f'--user-data-dir={TMP / "profile"}',
                    f'--window-size={w},{h}', f'--screenshot={out}', html.as_uri()],
                   check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=180)
    if not out.exists():
        raise SystemExit(f'render failed: {out}')
    try:
        print('png', out.relative_to(out_dir()), f'{w}x{h}')
    except ValueError:
        pass
    return out


def write_ico(pngs: list[Path], out: Path) -> None:
    blobs = [p.read_bytes() for p in pngs]
    header = struct.pack('<HHH', 0, 1, len(blobs))
    offset = 6 + 16 * len(blobs)
    entries = b''
    for b in blobs:
        w, h = struct.unpack('>II', b[16:24])
        entries += struct.pack('<BBBBHHII', w % 256, h % 256, 0, 0, 1, 32, len(b), offset)
        offset += len(b)
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_bytes(header + entries + b''.join(blobs))
    print('ico', out.name)


def vb_ratio(vb: str) -> float:
    parts = [float(v) for v in vb.split()]
    return parts[3] / parts[2]


GROUPS = ('symbol', 'wordmark', 'logo', 'mascot', 'stickers', 'app-icon', 'splash', 'guidelines')


def build(group: str) -> None:
    sq = '0 0 120 120'
    if group == 'symbol':
        render('symbol/vinovim-symbol', sq, symbol_3d('a'), 1024, 1024)
        render('symbol/vinovim-symbol-flat', sq, symbol_flat('a'), 1024, 1024)
        render('symbol/vinovim-symbol-white', sq, symbol_mono(WHITE), 1024, 1024)
        render('symbol/vinovim-symbol-black', sq, symbol_mono(CANVAS), 1024, 1024)
    elif group == 'wordmark':
        wvb = f'-4 {-WORD_CAP - 8} {WORD_W + 8} {WORD_CAP + 16}'
        render('wordmark/vinovim-wordmark-white', wvb, word(0, 0, WHITE), 2048, round(2048 * vb_ratio(wvb)))
        render('wordmark/vinovim-wordmark-black', wvb, word(0, 0, CANVAS), 2048, round(2048 * vb_ratio(wvb)))
    elif group == 'logo':
        for name, mark, color in (('dark', symbol_3d('a'), WHITE), ('light', symbol_3d('a'), CANVAS),
                                  ('mono-white', symbol_mono(WHITE), WHITE), ('mono-black', symbol_mono(CANVAS), CANVAS)):
            vb, body = lockup_horizontal(mark, color)
            render(f'logo/vinovim-logo-horizontal-{name}', vb, body, 2048, round(2048 * vb_ratio(vb)))
            vb, body = lockup_stacked(mark, color)
            render(f'logo/vinovim-logo-stacked-{name}', vb, body, 1600, round(1600 * vb_ratio(vb)))
    elif group == 'mascot':
        mvb = '-16 -18 152 146'
        for pose in POSES:
            render(f'mascot/vini-{pose}', mvb, mascot(pose, False), 1024, round(1024 * vb_ratio(mvb)))
    elif group == 'stickers':
        svb = '-18 -20 156 154'
        for pose in POSES:
            render(f'stickers/vini-{pose}-sticker', svb, mascot(pose, True), 1024, round(1024 * vb_ratio(svb)))
    elif group == 'app-icon':
        for name, r in (('vinovim-app-icon', 0.2237), ('vinovim-app-icon-round', 0.5), ('vinovim-app-icon-square', 0.0)):
            render(f'app-icon/{name}', '0 0 1024 1024', app_icon(r), 1024, 1024)
        render('app-icon/vinovim-app-icon-512', '0 0 1024 1024', app_icon(0.2237), 512, 512)
        frames = [render(str(TMP / f'ico-{s}.png'), '0 0 1024 1024', app_icon(0.2237), s, s)
                  for s in (16, 24, 32, 48, 64, 128, 256)]
        write_ico(frames, out_dir() / 'app-icon' / 'windows' / 'vinovim.ico')
        render('app-icon/windows/vinovim-256', '0 0 1024 1024', app_icon(0.2237), 256, 256)
        fg = centred(symbol_soft('s'), 54, 55, 0.6)
        bg = tile(108, 0)
        mono = centred(symbol_mono(WHITE), 54, 55, 0.6)
        for d, k in {'mdpi': 1.0, 'hdpi': 1.5, 'xhdpi': 2.0, 'xxhdpi': 3.0, 'xxxhdpi': 4.0}.items():
            legacy, adaptive = round(48 * k), round(108 * k)
            render(f'app-icon/android/mipmap-{d}/ic_launcher', '0 0 1024 1024', app_icon(0.2237), legacy, legacy)
            render(f'app-icon/android/mipmap-{d}/ic_launcher_round', '0 0 1024 1024', app_icon(0.5), legacy, legacy)
            render(f'app-icon/android/mipmap-{d}/ic_launcher_foreground', '0 0 108 108', fg, adaptive, adaptive)
            render(f'app-icon/android/mipmap-{d}/ic_launcher_background', '0 0 108 108', bg, adaptive, adaptive)
            render(f'app-icon/android/mipmap-{d}/ic_launcher_monochrome', '0 0 108 108', mono, adaptive, adaptive)
    elif group == 'splash':
        render('splash/vinovim-splash-portrait', '0 0 1080 1920', splash(1080, 1920), 1080, 1920)
        render('splash/vinovim-splash-landscape', '0 0 1920 1080', splash(1920, 1080), 1920, 1080)
    elif group == 'guidelines':
        render('guidelines/vinovim-cores', '0 0 1600 1000', palette_sheet(), 1600, 1000)
        render('guidelines/vinovim-tipografia', '0 0 1600 1000', type_sheet(), 1600, 1000)
        render('guidelines/vinovim-capa', '0 0 1920 1080', cover(), 1920, 1080)


def main() -> None:
    """Usage: build_branding.py [--preview DIR] [group ...]

    Without groups every group is rebuilt. With --preview the PNGs go to DIR
    for review instead of assets/branding (approved files are then copied).
    """
    global OUT
    args = sys.argv[1:]
    if args[:1] == ['--preview']:
        OUT = Path(args[1]).resolve()
        args = args[2:]
    groups = args or list(GROUPS)
    unknown = [g for g in groups if g not in GROUPS]
    if unknown:
        raise SystemExit(f'unknown group(s): {unknown}; choose from {GROUPS}')
    if EDGE is None:
        raise SystemExit('Microsoft Edge not found')
    for g in groups:
        target = OUT / g
        if target.exists():
            shutil.rmtree(target)
        build(g)
    shutil.rmtree(TMP, ignore_errors=True)


def out_dir() -> Path:
    return OUT


if __name__ == '__main__':
    main()
