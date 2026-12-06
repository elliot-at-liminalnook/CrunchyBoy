#!/usr/bin/env python3
"""Generate the CrunchyBoy artwork as SVG (wallpapers, logo, boot-menu
background). Render to PNG with render.js. Palette: Tokyo Night."""
import random

W, H = 2560, 1440
HZ = 900  # horizon line

DEFS = """<defs>
 <linearGradient id="sky" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#0f1018"/><stop offset=".55" stop-color="#1a1b26"/><stop offset=".85" stop-color="#2a2548"/><stop offset="1" stop-color="#4a2f6b"/></linearGradient>
 <linearGradient id="sun" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffc777"/><stop offset=".45" stop-color="#ff9e64"/><stop offset=".75" stop-color="#f7768e"/><stop offset="1" stop-color="#bb9af7"/></linearGradient>
 <linearGradient id="floor" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#16161e"/><stop offset="1" stop-color="#0c0c12"/></linearGradient>
 <linearGradient id="gridfade" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fff" stop-opacity=".15"/><stop offset=".3" stop-color="#fff" stop-opacity=".7"/><stop offset="1" stop-color="#fff" stop-opacity="1"/></linearGradient>
 <radialGradient id="haze" cx=".5" cy="1" r=".75"><stop offset="0" stop-color="#bb9af7" stop-opacity=".38"/><stop offset=".5" stop-color="#7aa2f7" stop-opacity=".10"/><stop offset="1" stop-color="#7aa2f7" stop-opacity="0"/></radialGradient>
 <radialGradient id="vig" cx=".5" cy=".5" r=".7"><stop offset="0" stop-color="#1a1b26" stop-opacity="1"/><stop offset=".35" stop-color="#1a1b26" stop-opacity=".9"/><stop offset="1" stop-color="#0f1018" stop-opacity=".55"/></radialGradient>
 <filter id="glow" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="6" result="b"/><feMerge><feMergeNode in="b"/><feMergeNode in="SourceGraphic"/></feMerge></filter>
 <filter id="soft" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="40"/></filter>
 <mask id="gridmask"><rect x="0" y="HZ" width="WIDTH" height="FLOOR" fill="url(#gridfade)"/></mask>
 <pattern id="scan" width="4" height="4" patternUnits="userSpaceOnUse"><rect width="4" height="1" fill="#000" opacity=".16"/></pattern>
</defs>""".replace("HZ", str(HZ)).replace("WIDTH", str(W)).replace("FLOOR", str(H - HZ))

FONT = "JetBrainsMono Nerd Font, JetBrains Mono, monospace"


def logo(x, y, s):
    """A computer chip with a bite out of one corner."""
    pins = ""
    for i in range(4):
        o = -54 + 36 * i
        pins += f'<rect x="{o-6}" y="-104" width="12" height="26" rx="4"/><rect x="{o-6}" y="78" width="12" height="26" rx="4"/>'
        pins += f'<rect x="-104" y="{o-6}" width="26" height="12" rx="4"/><rect x="78" y="{o-6}" width="26" height="12" rx="4"/>'
    return f"""<g transform="translate({x},{y}) scale({s})" filter="url(#glow)">
  <mask id="bite"><rect x="-130" y="-130" width="260" height="260" fill="#fff"/>
    <circle cx="86" cy="-86" r="46" fill="#000"/><circle cx="40" cy="-96" r="16" fill="#000"/><circle cx="98" cy="-36" r="15" fill="#000"/></mask>
  <g mask="url(#bite)">
    <g fill="#7aa2f7">{pins}</g>
    <rect x="-80" y="-80" width="160" height="160" rx="22" fill="#1a1b26" stroke="#7aa2f7" stroke-width="10"/>
    <rect x="-44" y="-44" width="88" height="88" rx="10" fill="none" stroke="#bb9af7" stroke-width="6"/>
    <path d="M-22 -14 L-6 0 L-22 14" fill="none" stroke="#9ece6a" stroke-width="8" stroke-linecap="round" stroke-linejoin="round"/>
    <rect x="2" y="10" width="24" height="8" rx="3" fill="#9ece6a"/>
  </g>
  <circle cx="118" cy="-112" r="5" fill="#7aa2f7"/><circle cx="134" cy="-84" r="3.5" fill="#bb9af7"/><circle cx="104" cy="-132" r="3" fill="#ff9e64"/>
</g>"""


def stars(n, ymax):
    out = ""
    for _ in range(n):
        x = random.uniform(0, W)
        y = random.uniform(0, ymax) * random.random() ** 0.3
        r = random.choice([1, 1, 1.2, 1.6, 2.2])
        o = random.uniform(0.25, 0.9) * (1 - y / ymax * 0.7)
        c = random.choice(["#c0caf5", "#c0caf5", "#7dcfff", "#bb9af7"])
        out += f'<circle cx="{x:.0f}" cy="{y:.0f}" r="{r}" fill="{c}" opacity="{o:.2f}"/>'
    return out


def sun(cx, cy, r):
    """Striped retro sun: the slits get thicker toward the bottom."""
    slits, y, t = "", cy - r * 0.22, 4.0
    while y < cy + r:
        slits += f'<rect x="{cx-r}" y="{y:.0f}" width="{2*r}" height="{t:.0f}" fill="#000"/>'
        y += t + (r * 0.13 - t * 0.4)
        t *= 1.3
    return f"""<circle cx="{cx}" cy="{cy}" r="{r*1.25}" fill="#f7768e" opacity=".22" filter="url(#soft)"/>
<mask id="sunmask"><rect width="{W}" height="{H}" fill="#fff"/>{slits}</mask>
<circle cx="{cx}" cy="{cy}" r="{r}" fill="url(#sun)" mask="url(#sunmask)"/>"""


def mountains(amp, step, color, seed, opacity=1.0):
    random.seed(seed)
    pts, x = [(0, HZ)], 0.0
    while x < W:
        x += random.uniform(step * 0.5, step * 1.5)
        pts.append((x, HZ - random.uniform(amp * 0.15, amp)))
        x += random.uniform(step * 0.5, step * 1.5)
        pts.append((x, HZ - random.uniform(0, amp * 0.35)))
    d = f"M0 {HZ} " + " ".join(f"L{x:.0f} {y:.0f}" for x, y in pts) + f" L{W} {HZ} Z"
    return f'<path d="{d}" fill="{color}" opacity="{opacity}"/>'


def grid():
    lines, cx = "", W / 2
    for i in range(-40, 41):
        lines += f'<line x1="{cx+i*26:.0f}" y1="{HZ}" x2="{cx+i*330:.0f}" y2="{H}"/>'
    y, d = float(HZ), 3.0
    while y < H:
        lines += f'<line x1="0" y1="{y:.1f}" x2="{W}" y2="{y:.1f}"/>'
        y += d
        d *= 1.19
    return (f'<g mask="url(#gridmask)"><g stroke="#bb9af7" stroke-width="5" opacity=".35" filter="url(#glow)">{lines}</g>'
            f'<g stroke="#7aa2f7" stroke-width="1.6" opacity=".95">{lines}</g></g>')


def svg(body, w=W, h=H):
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {W} {H}">{DEFS}{body}</svg>'


def horizon():
    random.seed(7)
    return f"""<rect width="{W}" height="{H}" fill="url(#sky)"/>
{stars(520, HZ - 40)}
<rect width="{W}" height="{HZ}" fill="url(#haze)"/>
{sun(W / 2, HZ - 150, 330)}
{mountains(230, 150, "#24283b", 3, 0.95)}
{mountains(120, 90, "#16161e", 5)}
<rect y="{HZ}" width="{W}" height="{H-HZ}" fill="url(#floor)"/>
{grid()}
<rect y="{HZ-2}" width="{W}" height="4" fill="#7dcfff" opacity=".8" filter="url(#glow)"/>
<rect width="{W}" height="{H}" fill="url(#scan)"/>"""


def circuit():
    random.seed(11)
    traces = ""
    for _ in range(70):
        x, y = random.randrange(0, W, 40), random.randrange(0, H, 40)
        length, dx = random.choice([120, 200, 320, 480]), random.choice([1, -1])
        c = random.choice(["#7aa2f7", "#bb9af7", "#7dcfff", "#414868", "#414868", "#414868"])
        k = random.choice([40, 80, 120]) * random.choice([1, -1])
        traces += (f'<path d="M{x} {y} h{dx*length} l{dx*abs(k)} {k} h{dx*length*.6:.0f}" fill="none" stroke="{c}" stroke-width="2" opacity=".5"/>'
                   f'<circle cx="{x}" cy="{y}" r="4" fill="{c}" opacity=".7"/>')
    return f"""<rect width="{W}" height="{H}" fill="#13141c"/>
{traces}
<rect width="{W}" height="{H}" fill="url(#vig)"/>
<circle cx="{W/2}" cy="{H/2-40}" r="260" fill="#7aa2f7" opacity=".10" filter="url(#soft)"/>
{logo(W / 2, H / 2 - 40, 1.5)}
<text x="{W/2}" y="{H/2+235}" text-anchor="middle" font-family="{FONT}" font-size="54" font-weight="700" letter-spacing="18" fill="#c0caf5">CRUNCHYBOY</text>
<text x="{W/2}" y="{H/2+290}" text-anchor="middle" font-family="{FONT}" font-size="22" letter-spacing="8" fill="#565f89">stay crunchy</text>
<rect width="{W}" height="{H}" fill="url(#scan)"/>"""


open("wallpaper-horizon.svg", "w").write(svg(horizon()))
open("wallpaper-circuit.svg", "w").write(svg(circuit()))
# Boot menu: the horizon, dimmed so menu text stays readable.
open("grub.svg", "w").write(svg(horizon() + f'<rect width="{W}" height="{H}" fill="#0f1018" opacity=".62"/>', 1920, 1080))
open("logo.svg", "w").write(
    f'<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512" viewBox="-160 -160 320 320">{DEFS}{logo(0, 8, 1.0)}</svg>')
