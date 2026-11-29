"""VINOVIM mascot "Vini" and stickers.

Style target: soft inflated 3D toy (clay/vinyl), glossy contour, pink→violet
body, arms and mitten hands of the same material sitting in front of the body,
bold cartoon eyes, brows and mouths. Shading is built from blurred, offset alpha
bands (no lighting primitives), so surfaces stay smooth with no contour rings.
"""
from __future__ import annotations


# ==========================================================================
# Mascot "Vini" — glossy inflated vinyl toy
# ==========================================================================
# Chunky two-lobe cloud body (left lobe low, right lobe tall, scalloped base).
MBODY = ('M13 72 C 13 58 18 46 28 41 C 36 37 46 37 52 40 C 56 28 64 16 78 15 '
         'C 94 14 104 28 105 46 C 106 66 102 84 94 96 C 86 105 74 108 62 106 '
         'C 56 105 52 106 46 106 C 26 106 13 92 13 72 Z')

# Face grid — every feature is placed from these numbers.
LX, RX, EY = 46.0, 72.0, 63.0      # eye centres
ERX, ERY = 8.6, 10.2               # eye radii
MX = 59.0                          # mouth centre line
BROW_Y = EY - 15.0
CHEEKS = ((LX - 9, EY + 12), (RX + 10, EY + 12))
FACE_C, FACE_K = (59.0, 68.0), 1.15   # face size relative to the body
LINE = '#170A1F'                   # outline ink


def vol_filter(fid: str, d: float = 1.0, shade: str = '#3B1496', fres: str = '#F6D8FF',
               light: str = '#FFE3F6', rim: str = '#A8F4FF') -> str:
    """Glossy inflated volume from blurred alpha bands (no lighting
    primitives, so no banding): core shadow bottom-right, fresnel glow along
    every edge, soft key light top-left and a crisp cyan rim."""
    return f'''<filter id="{fid}" filterUnits="userSpaceOnUse" x="-80" y="-80" width="280" height="280" color-interpolation-filters="sRGB">
 <feOffset in="SourceAlpha" dx="{-6 * d}" dy="{-8 * d}"/><feGaussianBlur stdDeviation="{8 * d}" result="s"/>
 <feComposite in="SourceAlpha" in2="s" operator="out" result="sh"/>
 <feFlood flood-color="{shade}" flood-opacity="0.6"/><feComposite in2="sh" operator="in" result="shade"/>
 <feGaussianBlur in="SourceAlpha" stdDeviation="{4 * d}" result="e"/>
 <feComposite in="SourceAlpha" in2="e" operator="out" result="edge"/>
 <feFlood flood-color="{fres}" flood-opacity="0.62"/><feComposite in2="edge" operator="in" result="fres"/>
 <feOffset in="SourceAlpha" dx="{4 * d}" dy="{5 * d}"/><feGaussianBlur stdDeviation="{5 * d}" result="l"/>
 <feComposite in="SourceAlpha" in2="l" operator="out" result="ll"/>
 <feFlood flood-color="{light}" flood-opacity="0.75"/><feComposite in2="ll" operator="in" result="lit"/>
 <feOffset in="SourceAlpha" dx="{-1.5 * d}" dy="{-1.3 * d}"/><feGaussianBlur stdDeviation="{1.1 * d}" result="r"/>
 <feComposite in="SourceAlpha" in2="r" operator="out" result="rr"/>
 <feFlood flood-color="{rim}" flood-opacity="0.95"/><feComposite in2="rr" operator="in" result="rim"/>
 <feMerge><feMergeNode in="SourceGraphic"/><feMergeNode in="shade"/><feMergeNode in="fres"/><feMergeNode in="lit"/><feMergeNode in="rim"/></feMerge>
</filter>'''


def blur_filter(fid: str, sd: float) -> str:
    return (f'<filter id="{fid}" filterUnits="userSpaceOnUse" x="-80" y="-80" width="280" height="280">'
            f'<feGaussianBlur stdDeviation="{sd}"/></filter>')


def drop_filter(fid: str, dy: float, sd: float, op: float, col: str = '#2A0A6E') -> str:
    return (f'<filter id="{fid}" filterUnits="userSpaceOnUse" x="-80" y="-80" width="280" height="280">'
            f'<feDropShadow dx="0" dy="{dy}" stdDeviation="{sd}" flood-color="{col}" flood-opacity="{op}"/></filter>')


def _defs() -> str:
    return ('<defs>'
            '<linearGradient id="BODYG" gradientUnits="userSpaceOnUse" x1="18" y1="28" x2="104" y2="100">'
            '<stop offset="0" stop-color="#FF66C9"/><stop offset="0.34" stop-color="#F23ECF"/>'
            '<stop offset="0.68" stop-color="#B046F4"/><stop offset="1" stop-color="#6C66FF"/></linearGradient>'
            '<linearGradient id="HANDG" gradientUnits="userSpaceOnUse" x1="-8" y1="-12" x2="8" y2="10">'
            '<stop offset="0" stop-color="#FF7CD2"/><stop offset="1" stop-color="#D53FE6"/></linearGradient>'
            '<radialGradient id="EYEW" cx="0.45" cy="0.62" r="0.62">'
            '<stop offset="0" stop-color="#FFFFFF"/><stop offset="0.62" stop-color="#F6F0FC"/>'
            '<stop offset="1" stop-color="#CBBDE3"/></radialGradient>'
            '<radialGradient id="PUPILG" cx="0.4" cy="0.35" r="0.7">'
            '<stop offset="0" stop-color="#3A2552"/><stop offset="0.55" stop-color="#140A1E"/>'
            '<stop offset="1" stop-color="#05020A"/></radialGradient>'
            '<linearGradient id="MOUTHG" x1="0" y1="0" x2="0" y2="1">'
            '<stop offset="0" stop-color="#2A0414"/><stop offset="1" stop-color="#6A0E36"/></linearGradient>'
            '<radialGradient id="TONGUEG" cx="0.42" cy="0.3" r="0.8">'
            '<stop offset="0" stop-color="#FF8FA8"/><stop offset="0.55" stop-color="#F23D66"/>'
            '<stop offset="1" stop-color="#B8123F"/></radialGradient>'
            '<radialGradient id="HEARTG" cx="0.36" cy="0.3" r="0.8">'
            '<stop offset="0" stop-color="#FF9DBA"/><stop offset="0.45" stop-color="#F5245F"/>'
            '<stop offset="1" stop-color="#A80A3E"/></radialGradient>'
            '<radialGradient id="DROPG" cx="0.4" cy="0.3" r="0.8">'
            '<stop offset="0" stop-color="#E4FBFF"/><stop offset="0.5" stop-color="#6FD8FF"/>'
            '<stop offset="1" stop-color="#2486F0"/></radialGradient>'
            '<linearGradient id="ZG" x1="0" y1="0" x2="1" y2="1">'
            '<stop offset="0" stop-color="#FFFFFF"/><stop offset="1" stop-color="#B9A4FF"/></linearGradient>'
            '<linearGradient id="LENSR" x1="0" y1="0" x2="1" y2="1">'
            '<stop offset="0" stop-color="#FF7A8E"/><stop offset="1" stop-color="#D3123E"/></linearGradient>'
            '<linearGradient id="LENSB" x1="0" y1="0" x2="1" y2="1">'
            '<stop offset="0" stop-color="#8BEBFF"/><stop offset="1" stop-color="#1B8FE8"/></linearGradient>'
            '<linearGradient id="CUPG" x1="0" y1="0" x2="1" y2="0">'
            '<stop offset="0" stop-color="#FFFFFF"/><stop offset="0.6" stop-color="#F4EEF8"/>'
            '<stop offset="1" stop-color="#C9BBDD"/></linearGradient>'
            '<radialGradient id="SPARK" cx="0.5" cy="0.5" r="0.5">'
            '<stop offset="0" stop-color="#FFFFFF"/><stop offset="1" stop-color="#FFE3FA"/></radialGradient>'
            f'<clipPath id="BODYCLIP"><path d="{MBODY}"/></clipPath>'
            + vol_filter('VOL', 1.0) + vol_filter('VOLS', 0.42) +
            vol_filter('VOLH', 0.34, shade='#6A0028', fres='#FFD0DE', light='#FFE1EA', rim='#FFC2D6') +
            vol_filter('VOLD', 0.28, shade='#0A3C8A', fres='#E8FDFF', light='#FFFFFF', rim='#FFFFFF') +
            vol_filter('VOLZ', 0.3, shade='#4A2AB0', fres='#FFFFFF', light='#FFFFFF', rim='#BFF6FF') +
            vol_filter('VOLP', 0.3, shade='#6A5A8A', fres='#FFFFFF', light='#FFFFFF', rim='#FFFFFF') +
            blur_filter('B06', 0.6) + blur_filter('B14', 1.4) + blur_filter('B3', 3) +
            drop_filter('SHADOW', 2.4, 2.2, 0.5) + drop_filter('FACE', 0.9, 0.9, 0.35, '#4A0F7A') +
            '<filter id="AURA" filterUnits="userSpaceOnUse" x="-80" y="-80" width="280" height="280">'
            '<feGaussianBlur in="SourceAlpha" stdDeviation="7" result="b"/>'
            '<feFlood flood-color="#C04BFF" flood-opacity="0.55"/><feComposite in2="b" operator="in"/></filter>'
            '<filter id="GLOW" filterUnits="userSpaceOnUse" x="-80" y="-80" width="280" height="280">'
            '<feGaussianBlur in="SourceAlpha" stdDeviation="1.6" result="b"/>'
            '<feFlood flood-color="#FF9CF0" flood-opacity="0.9"/><feComposite in2="b" operator="in" result="g"/>'
            '<feMerge><feMergeNode in="g"/><feMergeNode in="SourceGraphic"/></feMerge></filter>'
            '</defs>')


# --------------------------------------------------------------------------
# Drawing helpers
# --------------------------------------------------------------------------
def taper(p0: tuple[float, float], p1: tuple[float, float], p2: tuple[float, float], w: float,
          col: str = LINE) -> str:
    """Quadratic stroke that is `w` thick in the middle and pointed at both ends."""
    (x0, y0), (x1, y1), (x2, y2) = p0, p1, p2
    dx, dy = x2 - x0, y2 - y0
    ln = (dx * dx + dy * dy) ** 0.5 or 1.0
    nx, ny = -dy / ln * w, dx / ln * w
    return (f'<path d="M{x0:.2f} {y0:.2f} Q {x1 + nx:.2f} {y1 + ny:.2f} {x2:.2f} {y2:.2f} '
            f'Q {x1 - nx:.2f} {y1 - ny:.2f} {x0:.2f} {y0:.2f} Z" fill="{col}" stroke="{col}" '
            f'stroke-width="0.7" stroke-linejoin="round"/>')


def body() -> str:
    shine = (f'<g clip-path="url(#BODYCLIP)">'
             f'<ellipse cx="74" cy="27" rx="9" ry="4.6" transform="rotate(-40 74 27)" fill="#FFFFFF" opacity="0.55" filter="url(#B3)"/>'
             f'<ellipse cx="29" cy="49" rx="6.5" ry="3.4" transform="rotate(-48 29 49)" fill="#FFFFFF" opacity="0.5" filter="url(#B3)"/>'
             f'<ellipse cx="19" cy="80" rx="2.6" ry="10" transform="rotate(8 19 80)" fill="#FFE6FA" opacity="0.28" filter="url(#B3)"/>'
             f'<ellipse cx="73" cy="26" rx="4.6" ry="1.7" transform="rotate(-40 73 26)" fill="#FFFFFF" opacity="0.92" filter="url(#B06)"/>'
             f'<ellipse cx="28.5" cy="48.5" rx="3" ry="1.3" transform="rotate(-48 28.5 48.5)" fill="#FFFFFF" opacity="0.88" filter="url(#B06)"/>'
             f'<circle cx="82" cy="20.5" r="0.9" fill="#FFFFFF" opacity="0.9"/></g>')
    return (f'<g filter="url(#VOL)"><path fill="url(#BODYG)" d="{MBODY}"/></g>' + shine +
            f'<path d="{MBODY}" fill="none" stroke="#FFE9FF" stroke-opacity="0.35" stroke-width="0.5"/>')


def limb(d: str, w: float = 13.0) -> str:
    return (f'<path d="{d}" fill="none" stroke="url(#BODYG)" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round"/>'
            f'<path d="{d}" fill="none" stroke="#FFFFFF" stroke-opacity="0.5" stroke-width="{w * 0.22:.2f}" '
            f'stroke-linecap="round" transform="translate(-0.9 -1.6)" filter="url(#B06)"/>')


def mitten(cx: float, cy: float, angle: float, s: float = 1.0) -> str:
    """Puffy mitten (fingers point along local -y, thumb on local -x)."""
    return (f'<g transform="translate({cx} {cy}) rotate({angle}) scale({s * 1.25:.3f})">'
            f'<path d="M0 -8.4 C 5 -8.4 7 -4.6 7 0 C 7 5.2 4 7.6 0 7.6 C -4 7.6 -7 5.2 -7 0 C -7 -4.6 -5 -8.4 0 -8.4 Z" fill="url(#HANDG)"/>'
            f'<ellipse cx="-6" cy="2" rx="3" ry="4.4" transform="rotate(-38 -6 2)" fill="url(#HANDG)"/>'
            f'<ellipse cx="-2.6" cy="-4.4" rx="2" ry="1.2" transform="rotate(-30 -2.6 -4.4)" fill="#FFFFFF" opacity="0.7" filter="url(#B06)"/></g>')


def peace_hand(cx: float, cy: float, angle: float) -> str:
    return (f'<g transform="translate({cx} {cy}) rotate({angle}) scale(1.18)">'
            f'<rect x="-6.4" y="-18" width="5.8" height="15" rx="2.9" fill="url(#HANDG)" transform="rotate(-13 -3.5 -3)"/>'
            f'<rect x="0.8" y="-18" width="5.8" height="15" rx="2.9" fill="url(#HANDG)" transform="rotate(13 3.7 -3)"/>'
            f'<path d="M0 -5.6 C 5.4 -5.6 7.6 -3 7.6 0.6 C 7.6 4.6 4.4 7 0 7 C -4.4 7 -7.6 4.6 -7.6 0.6 C -7.6 -3 -5.4 -5.6 0 -5.6 Z" fill="url(#HANDG)"/>'
            f'<ellipse cx="-6.6" cy="1.2" rx="2.8" ry="3.8" transform="rotate(-50 -6.6 1.2)" fill="url(#HANDG)"/>'
            f'<path d="M-3 0.6 Q 0 2.2 3.4 0.4" stroke="#8A2CB8" stroke-opacity="0.45" stroke-width="0.9" fill="none" stroke-linecap="round"/>'
            f'<ellipse cx="-5.4" cy="-13" rx="1" ry="2.6" transform="rotate(-13 -5.4 -13)" fill="#FFFFFF" opacity="0.7" filter="url(#B06)"/>'
            f'<ellipse cx="1.8" cy="-13" rx="1" ry="2.6" transform="rotate(13 1.8 -13)" fill="#FFFFFF" opacity="0.7" filter="url(#B06)"/></g>')


def arm(part: str, front: bool) -> str:
    g = f'<g filter="url(#VOLS)">{part}</g>'
    return f'<g filter="url(#SHADOW)">{g}</g>' if front else g


# --------------------------------------------------------------------------
# Eyes, brows, mouths
# --------------------------------------------------------------------------
def _lid_line(cx: float, cy: float, rx: float, ry: float, side: int, y_top: float | None = None) -> str:
    """Thick upper lid (pointed inner end, flicked outer lash)."""
    inner = (cx - side * rx * 0.98, cy - ry * 0.1)
    outer = (cx + side * rx * 1.06, cy - ry * 0.32)
    top = cy - ry - 0.5 if y_top is None else y_top
    ctrl = (cx + side * rx * 0.1, 2 * top - (inner[1] + outer[1]) / 2)
    flick_end = (outer[0] + side * 3.6, outer[1] - 2.4)
    return (taper(inner, ctrl, outer, 3.4) +
            taper((outer[0] - side * 2.4, outer[1] + 0.4), (outer[0] + side * 1.2, outer[1] - 0.2), flick_end, 2.2))


def eye(uid: str, cx: float, cy: float, rx: float, ry: float, side: int, dx: float = 0, dy: float = 0,
        pupil: float = 0.56, wet: bool = False) -> str:
    pr = min(rx, ry) * pupil
    px, py = cx + dx, cy + dy
    shine = (f'<circle cx="{px - pr * 0.36:.2f}" cy="{py - pr * 0.4:.2f}" r="{pr * (0.46 if wet else 0.34):.2f}" fill="#FFFFFF"/>'
             f'<circle cx="{px + pr * 0.38:.2f}" cy="{py + pr * 0.4:.2f}" r="{pr * (0.22 if wet else 0.15):.2f}" fill="#FFFFFF" opacity="0.9"/>')
    return (f'<clipPath id="{uid}"><ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}"/></clipPath>'
            f'<ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}" fill="url(#EYEW)"/>'
            f'<g clip-path="url(#{uid})">'
            f'<ellipse cx="{cx}" cy="{cy - ry * 0.95:.2f}" rx="{rx * 1.2:.2f}" ry="{ry * 0.5:.2f}" fill="#5B3A8A" opacity="0.32" filter="url(#B14)"/>'
            f'<circle cx="{px}" cy="{py}" r="{pr:.2f}" fill="url(#PUPILG)"/>'
            f'<circle cx="{px}" cy="{py}" r="{pr * 0.92:.2f}" fill="none" stroke="#4A2F6E" stroke-opacity="0.6" stroke-width="{pr * 0.12:.2f}"/>'
            f'{shine}</g>'
            f'<ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}" fill="none" stroke="{LINE}" stroke-width="1.3"/>'
            + _lid_line(cx, cy, rx, ry, side))


def lidded_eye(uid: str, cx: float, cy: float, rx: float, ry: float, side: int, lid: float,
               dx: float = 0, tilt: float = 0) -> str:
    """Half-closed eye: a body-coloured lid covers `lid` of the height; the
    lid edge is a thick straight line (tilted by `tilt` for attitude)."""
    top = cy - ry + 2 * ry * lid
    pr = min(rx, ry) * 0.5
    py = cy + ry * 0.32
    x0, x1 = cx - rx - 1.6, cx + rx + 1.6
    y0, y1 = top - tilt * side, top + tilt * side
    lid_poly = f'M{x0 - 3} {cy - ry - 4} L{x1 + 3} {cy - ry - 4} L{x1 + 3} {y1} L{x0 - 3} {y0} Z'
    return (f'<clipPath id="{uid}"><ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}"/></clipPath>'
            f'<ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}" fill="url(#EYEW)"/>'
            f'<g clip-path="url(#{uid})">'
            f'<circle cx="{cx + dx}" cy="{py}" r="{pr:.2f}" fill="url(#PUPILG)"/>'
            f'<circle cx="{cx + dx - pr * 0.36:.2f}" cy="{py - pr * 0.4:.2f}" r="{pr * 0.33:.2f}" fill="#FFFFFF"/>'
            f'<ellipse cx="{cx}" cy="{top + 1.6:.2f}" rx="{rx * 1.2:.2f}" ry="2.2" fill="#5B3A8A" opacity="0.35" filter="url(#B14)"/>'
            f'<path d="{lid_poly}" fill="url(#BODYG)"/>'
            f'<path d="{lid_poly}" fill="#FFFFFF" opacity="0.12"/></g>'
            f'<ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}" fill="none" stroke="{LINE}" stroke-width="1.3"/>'
            + taper((x0, y0), ((x0 + x1) / 2, (y0 + y1) / 2 - 0.6), (x1, y1), 3.6))


def happy_eye(cx: float, cy: float, w: float, side: int) -> str:
    """Closed smiling eye (∩) with a small outer lash."""
    a, b = (cx - w, cy + 2.2), (cx + w, cy + 2.2)
    outer = b if side > 0 else a
    return (taper(a, (cx, cy - w * 1.15), b, 3.8) +
            taper(outer, (outer[0] + side * 2.2, outer[1] - 0.6), (outer[0] + side * 3.8, outer[1] - 2.6), 1.6))


def squint_eye(cx: float, cy: float, w: float, side: int) -> str:
    """'>' / '<' squeezed eye pointing to the nose."""
    tip = (cx - side * w * 0.6, cy)
    return (taper((cx + side * w * 0.75, cy - w * 0.75), (cx + side * w * 0.1, cy - w * 0.42), tip, 2.4) +
            taper(tip, (cx + side * w * 0.1, cy + w * 0.42), (cx + side * w * 0.75, cy + w * 0.75), 2.4))


def brow(x0: float, y0: float, x1: float, y1: float, arch: float, w: float = 3.6) -> str:
    return taper((x0, y0), ((x0 + x1) / 2, (y0 + y1) / 2 - arch), (x1, y1), w)


def mouth(uid: str, d: str, tongue: tuple[float, float, float, float] | None, teeth_to: float | None = None) -> str:
    inner = ''
    if teeth_to:
        inner += (f'<rect x="0" y="0" width="120" height="{teeth_to}" fill="#FFFFFF"/>'
                  f'<rect x="0" y="{teeth_to - 1.2}" width="120" height="1.2" fill="#D9CCE6"/>')
    if tongue:
        tx, ty, trx, try_ = tongue
        inner += (f'<ellipse cx="{tx}" cy="{ty}" rx="{trx}" ry="{try_}" fill="url(#TONGUEG)"/>'
                  f'<ellipse cx="{tx - trx * 0.3:.2f}" cy="{ty - try_ * 0.45:.2f}" rx="{trx * 0.32:.2f}" ry="{try_ * 0.22:.2f}" '
                  f'fill="#FFFFFF" opacity="0.55" filter="url(#B06)"/>')
    return (f'<clipPath id="{uid}"><path d="{d}"/></clipPath><path d="{d}" fill="url(#MOUTHG)"/>'
            f'<g clip-path="url(#{uid})">{inner}'
            f'<path d="{d}" fill="none" stroke="#000000" stroke-opacity="0.35" stroke-width="2.4" filter="url(#B06)"/></g>'
            f'<path d="{d}" fill="none" stroke="{LINE}" stroke-width="1.5" stroke-linejoin="round"/>')


def line_mouth(x0: float, y0: float, x1: float, y1: float, bend: float) -> str:
    return taper((x0, y0), ((x0 + x1) / 2, (y0 + y1) / 2 + bend), (x1, y1), 2.8)


def tongue_out(x: float, y: float, length: float = 15.0, tilt: float = 0, hw: float = 7.0) -> str:
    k = hw / 7
    d = (f'M{x - hw} {y} C {x - 8.5 * k:.2f} {y + length * 0.7} {x - 5 * k:.2f} {y + length} {x} {y + length} '
         f'C {x + 5 * k:.2f} {y + length} {x + 8.5 * k:.2f} {y + length * 0.7} {x + hw} {y} Z')
    return (f'<g transform="rotate({tilt} {x} {y})"><path d="{d}" fill="url(#TONGUEG)"/>'
            f'<path d="M{x} {y + 2.5} L{x} {y + length * 0.62}" stroke="#A30E38" stroke-opacity="0.7" stroke-width="1.5" stroke-linecap="round"/>'
            f'<ellipse cx="{x - 3.4}" cy="{y + length * 0.45}" rx="1.4" ry="{length * 0.18:.2f}" fill="#FFFFFF" opacity="0.6" filter="url(#B06)"/>'
            f'<path d="{d}" fill="none" stroke="{LINE}" stroke-width="1.4"/></g>')


def blush(*spots: tuple[float, float]) -> str:
    out = ''
    for x, y in spots:
        out += (f'<ellipse cx="{x}" cy="{y}" rx="6" ry="3.6" fill="#FF4FA8" opacity="0.6" filter="url(#B14)"/>'
                f'<path d="M{x - 2.6} {y + 1} l1.6 -2.2 M{x} {y + 1} l1.6 -2.2 M{x + 2.6} {y + 1} l1.6 -2.2" '
                f'stroke="#FFFFFF" stroke-opacity="0.8" stroke-width="0.8" stroke-linecap="round"/>')
    return out


# --------------------------------------------------------------------------
# Props & effects
# --------------------------------------------------------------------------
HEART_D = 'M0 9 C -9 3 -11 -3 -7.5 -6.5 C -4.5 -9.5 -1 -7.5 0 -5 C 1 -7.5 4.5 -9.5 7.5 -6.5 C 11 -3 9 3 0 9 Z'


def heart(cx: float, cy: float, s: float, rot: float = 0) -> str:
    k = s / 10
    return (f'<g transform="translate({cx} {cy}) rotate({rot}) scale({k:.3f})">'
            f'<g filter="url(#VOLH)"><path d="{HEART_D}" fill="url(#HEARTG)"/></g>'
            f'<ellipse cx="-4.6" cy="-4.4" rx="2.6" ry="1.4" transform="rotate(-35 -4.6 -4.4)" fill="#FFFFFF" opacity="0.9"/>'
            f'<circle cx="4.8" cy="-5" r="0.9" fill="#FFFFFF" opacity="0.8"/></g>')


def drop(x: float, y: float, rot: float, s: float = 1.0) -> str:
    return (f'<g transform="translate({x} {y}) rotate({rot}) scale({s})">'
            f'<g filter="url(#VOLD)"><path d="M0 -7 Q 5.4 1 0 5.4 Q -5.4 1 0 -7 Z" fill="url(#DROPG)"/></g>'
            f'<ellipse cx="-1.6" cy="0.6" rx="0.9" ry="2" fill="#FFFFFF" opacity="0.9"/></g>')


def sparkle(x: float, y: float, s: float, op: float = 1.0) -> str:
    q = s * 0.16
    return (f'<path filter="url(#GLOW)" opacity="{op}" fill="url(#SPARK)" d="M{x} {y - s} Q {x + q} {y - q} {x + s} {y} '
            f'Q {x + q} {y + q} {x} {y + s} Q {x - q} {y + q} {x - s} {y} Q {x - q} {y - q} {x} {y - s} Z"/>')


def zzz() -> str:
    out = ''
    for x, y, size in ((96, 16, 17), (110, 2, 12), (119, -8, 8)):
        out += (f'<text x="{x}" y="{y}" font-family="Sora" font-weight="700" font-size="{size}" '
                f'fill="url(#ZG)" filter="url(#VOLZ)">Z</text>')
    return out


def popcorn_bucket() -> str:
    top, h = 100.0, 16.0
    kernels = ''.join(
        f'<g filter="url(#VOLP)"><circle cx="{x}" cy="{top - 4 + dy}" r="{r}" fill="#FFF4DA"/></g>'
        f'<circle cx="{x - r * 0.3:.2f}" cy="{top - 4 + dy - r * 0.35:.2f}" r="{r * 0.28:.2f}" fill="#FFFFFF"/>'
        for x, dy, r in [(48, 2, 4.4), (55, -1.5, 4.8), (62, -2.5, 5.2), (69, -1.5, 4.8), (76, 2, 4.4),
                         (51.5, 3.5, 4), (58.5, 2.5, 4.4), (65.5, 2.5, 4.4), (72.5, 3.5, 4)])
    shape = f'M42 {top} L82 {top} L77 {top + h} L47 {top + h} Z'
    stripes = ''.join(
        f'<path d="M{x0} {top} L{x1} {top + h} L{x1 + 4.6} {top + h} L{x0 + 5} {top} Z" fill="#FF2E5B"/>'
        for x0, x1 in [(44.5, 48.5), (55.5, 57.8), (66.5, 67.2)])
    return (f'<g filter="url(#SHADOW)"><g filter="url(#VOLP)"><path d="{shape}" fill="url(#CUPG)"/>{stripes}</g></g>'
            f'<rect x="41" y="{top - 1.6}" width="42" height="3.4" rx="1.7" fill="#FFFFFF"/>'
            f'<path d="M45 {top + 4} L48.5 {top + h - 3}" stroke="#FFFFFF" stroke-opacity="0.7" stroke-width="1.4" stroke-linecap="round"/>'
            + kernels)


def glasses_3d() -> str:
    w, h = 2 * ERX + 3.4, 2 * ERY - 1
    frame = '#17121F'
    out = '<g filter="url(#SHADOW)">'
    out += (f'<path d="M{LX + w / 2 - 1} {EY - 3} Q {(LX + RX) / 2} {EY - 6} {RX - w / 2 + 1} {EY - 3}" fill="none" stroke="{frame}" stroke-width="3.4" stroke-linecap="round"/>'
            f'<path d="M{LX - w / 2 + 0.5} {EY - 4} L{LX - w / 2 - 4.5} {EY - 6.5}" stroke="{frame}" stroke-width="2.8" stroke-linecap="round"/>'
            f'<path d="M{RX + w / 2 - 0.5} {EY - 4} L{RX + w / 2 + 4.5} {EY - 6.5}" stroke="{frame}" stroke-width="2.8" stroke-linecap="round"/>')
    for cx, lens in ((LX, 'LENSR'), (RX, 'LENSB')):
        out += (f'<rect x="{cx - w / 2}" y="{EY - h / 2}" width="{w}" height="{h}" rx="6" fill="{frame}"/>'
                f'<rect x="{cx - w / 2 + 2.8}" y="{EY - h / 2 + 2.8}" width="{w - 5.6}" height="{h - 5.6}" rx="3.8" fill="url(#{lens})"/>'
                f'<path d="M{cx - w / 2 + 5} {EY - h / 2 + 5.4} L{cx + 1} {EY - h / 2 + 5.4}" stroke="#FFFFFF" '
                f'stroke-opacity="0.85" stroke-width="1.8" stroke-linecap="round"/>'
                f'<path d="M{cx - w / 2 + 5} {EY - h / 2 + 8.6} L{cx - 3} {EY - h / 2 + 8.6}" stroke="#FFFFFF" '
                f'stroke-opacity="0.5" stroke-width="1.1" stroke-linecap="round"/>')
    return out + '</g>'


# --------------------------------------------------------------------------
# Poses
# --------------------------------------------------------------------------
GRIN = f'M47 76 C 49 92 69 92 71 75 Q {MX} 79 47 76 Z'
L, R = -1, 1   # side of the face (outer lash direction)

POSES: dict[str, dict] = {
    'happy': {
        'back': [limb('M100 54 Q 112 46 114 34') + mitten(115, 28, 15),
                 limb('M22 84 Q 8 88 6 98') + mitten(5, 103, 195)],
        'face': eye('e1', LX, EY, ERX, ERY, L, -0.5, 1.5) + eye('e2', RX, EY, ERX, ERY, R, -0.5, 1.5) +
                brow(LX - 6, BROW_Y + 1, LX + 5, BROW_Y, 2.6) + brow(RX - 5, BROW_Y, RX + 6, BROW_Y + 1, 2.6) +
                mouth('m1', GRIN, (MX, 87, 7.4, 4.2), teeth_to=79) + blush(*CHEEKS),
        'fx': [sparkle(112, 8, 5), sparkle(6, 62, 3.6), sparkle(120, 76, 3)],
    },
    'love': {
        'behind': heart(14, 22, 10, -14) + heart(30, 8, 8, 8),
        'arms': [limb('M18 94 Q 18 86 27 84', 13) + mitten(31, 82, 40, 1.1),
                 limb('M100 92 Q 102 84 92 82', 13) + mitten(88, 80, -40, 1.1)],
        'face': happy_eye(LX, EY, 6.8, L) + happy_eye(RX, EY, 6.8, R) +
                mouth('m1', f'M49 75 C 51 88 67 88 69 74.5 Q {MX} 78 49 75 Z', (MX, 85, 6.2, 3.8), teeth_to=77.6) +
                blush((LX - 9, EY + 11), (RX + 8, EY + 9)),
        'front': heart(2, 46, 13, -10) + heart(-4, 72, 9, -18) + heart(112, 50, 9, 14) + heart(16, 94, 11, 8),
        'fx': [sparkle(118, 30, 4), sparkle(44, 2, 3.4), sparkle(-6, 30, 3)],
    },
    'hmm': {
        'arms': [limb('M103 64 C 98 84 74 92 50 90', 15.5) + mitten(45, 89, 255, 1.15),
                 limb('M17 72 C 24 90 50 94 74 88', 15.5) + mitten(79, 86, 75, 1.15)],
        'face': lidded_eye('e1', LX, EY, ERX, ERY, L, 0.46, 4, 0.6) + lidded_eye('e2', RX, EY, ERX, ERY, R, 0.46, 4, 0.6) +
                brow(LX - 7, BROW_Y + 5, LX + 6, BROW_Y + 7, 1.2, 3.8) +
                brow(RX - 6, BROW_Y + 3, RX + 7, BROW_Y - 2, 2.8, 3.8) +
                line_mouth(54, 76.5, 65, 75, -1.2),
        'fx': [],
    },
    'wink': {
        'back': [limb('M22 58 Q 10 50 6 38') + peace_hand(4, 32, -18),
                 limb('M102 48 Q 112 40 114 28') + peace_hand(116, 22, 18)],
        'face': squint_eye(LX, EY + 1, 5.6, L) + eye('e2', RX, EY, ERX - 0.6, ERY - 0.5, R, 1, 0.5, 0.52) +
                brow(LX - 4.5, BROW_Y + 6.5, LX + 3.5, BROW_Y + 7.5, -1.2, 2.6) +
                brow(RX - 4, BROW_Y - 0.5, RX + 4.5, BROW_Y + 0.5, 2.4, 2.6) +
                mouth('m1', f'M50.5 75 C 52 86 66 86 67.5 74.2 Q {MX} 78 50.5 75 Z', None, teeth_to=77.6) +
                tongue_out(MX + 1, 80.5, 12, -8, 5.2) + blush(CHEEKS[0]),
        'front': drop(110, 70, 28) + drop(117, 82, 40, 0.8) + drop(104, 84, 14, 0.7),
        'fx': [sparkle(-4, 12, 4.4), sparkle(122, 2, 3.4)],
    },
    'wow': {
        'arms': [limb('M16 92 Q 8 80 21 76', 13) + mitten(26, 73, 35, 1.05),
                 limb('M103 86 Q 111 74 97 74', 13) + mitten(92, 72, -35, 1.05)],
        'face': eye('e1', LX, EY - 0.5, ERX - 0.8, ERY - 0.6, L, 0, 0, 0.36) +
                eye('e2', RX, EY - 0.5, ERX - 0.8, ERY - 0.6, R, 0, 0, 0.36) +
                brow(LX - 4, BROW_Y + 0.5, LX + 3.5, BROW_Y - 0.5, 2.2, 2.6) + brow(RX - 3.5, BROW_Y - 0.5, RX + 4, BROW_Y + 0.5, 2.2, 2.6) +
                mouth('m1', f'M{MX} 76 C 64.5 76 65.5 89 {MX} 89 C 52.5 89 53.5 76 {MX} 76 Z', (MX, 86.6, 4, 2.6), teeth_to=78),
        'front': drop(16, 34, -22) + drop(104, 22, 24, 0.85),
        'fx': [sparkle(4, 10, 4.6), sparkle(118, 6, 4), sparkle(120, 50, 3)],
    },
    'sleepy': {
        'face': lidded_eye('e1', LX, EY, ERX, ERY, L, 0.66) + lidded_eye('e2', RX, EY, ERX, ERY, R, 0.66) +
                mouth('m1', f'M{MX} 78 C 63 78 63.5 86 {MX} 86 C 54.5 86 55 78 {MX} 78 Z', (MX, 84.5, 3, 1.8)) +
                blush(*CHEEKS),
        'front': zzz(),
        'fx': [sparkle(10, 20, 3.6), sparkle(124, 30, 3)],
    },
    'sad': {
        'arms': [limb('M24 86 Q 30 98 42 100') + mitten(46, 100, 100),
                 limb('M96 88 Q 90 98 78 100') + mitten(74, 100, -100)],
        'face': eye('e1', LX, EY, ERX, ERY, L, 0, 2.5, 0.62, True) + eye('e2', RX, EY, ERX, ERY, R, 0, 2.5, 0.62, True) +
                brow(LX - 6, BROW_Y + 3, LX + 5, BROW_Y - 1, -1.2) + brow(RX - 5, BROW_Y - 1, RX + 6, BROW_Y + 3, -1.2) +
                line_mouth(53, 83, 65, 83, -3.6),
        'front': drop(LX - 5, EY + 19, 0, 0.9) + drop(RX + 7, EY + 21, 0, 0.75),
        'fx': [],
    },
    'popcorn': {
        'arms': [limb('M18 80 Q 20 106 38 110') + mitten(42, 108, 100),
                 limb('M104 68 Q 102 104 82 110') + mitten(78, 108, -100)],
        'face': eye('e1', LX, EY, ERX, ERY, L, 0.5, 3) + eye('e2', RX, EY, ERX, ERY, R, -0.5, 3) +
                brow(LX - 6, BROW_Y + 1, LX + 5, BROW_Y - 0.5, 2.4) + brow(RX - 5, BROW_Y - 0.5, RX + 6, BROW_Y + 1, 2.4) +
                mouth('m1', f'M53.5 74 C 55 80 63 80 64.5 73.6 Q {MX} 76 53.5 74 Z', (MX, 78.6, 3.6, 1.9), teeth_to=75.6) +
                blush(*CHEEKS),
        'props': popcorn_bucket(),
        'fx': [sparkle(16, 104, 3.4), sparkle(104, 108, 3)],
    },
    'cinema': {
        'back': [limb('M24 72 Q 12 66 10 55') + mitten(9, 49, -12),
                 limb('M100 58 Q 110 52 112 41') + mitten(113, 35, 12)],
        'face': glasses_3d() + mouth('m1', GRIN, (MX, 87, 7.4, 4.2), teeth_to=79) + blush(*CHEEKS),
        'fx': [sparkle(0, 20, 4), sparkle(120, 12, 3.6)],
    },
}


def _figure(pose: dict) -> str:
    out = pose.get('behind', '')
    for part in pose.get('back', []):
        out += arm(part, False)
    out += body()
    out += pose.get('props', '')
    for part in pose.get('arms', []):
        out += arm(part, True)
    # Face scaled as one unit so eyes, brows and mouth keep their proportions.
    out += (f'<g filter="url(#FACE)"><g transform="translate({FACE_C[0]} {FACE_C[1]}) scale({FACE_K}) '
            f'translate({-FACE_C[0]} {-FACE_C[1]})">{pose["face"]}</g></g>')
    return out + pose.get('front', '')


def mascot(name: str, sticker: bool) -> str:
    """Character art. Stickers are borderless: a soft neon aura behind the
    character plus sparkles — no white die-cut, no captions."""
    pose = POSES[name]
    art = _figure(pose)
    if not sticker:
        return _defs() + art
    return (_defs() + f'<g filter="url(#AURA)">{art}</g>' + art + ''.join(pose.get('fx', [])))


__all__ = ['POSES', 'mascot']
