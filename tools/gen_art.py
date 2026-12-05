#!/usr/bin/env python3
"""Generate tileable terrain textures, parallax backgrounds and menu art as SVG.

Everything is deterministic (fixed seeds) so the art can be regenerated.
Run: python3 tools/gen_art.py
"""
import math
import os
import random

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ART = os.path.join(ROOT, "art")


def write(path, body):
    full = os.path.join(ART, path)
    os.makedirs(os.path.dirname(full), exist_ok=True)
    with open(full, "w") as f:
        f.write(body)
    print("wrote", path, len(body) // 1024, "KB")


# --------------------------------------------------------------------------
# terrain textures (256x256, seamless)
# --------------------------------------------------------------------------
def wcircle(cx, cy, r, fill, op=1.0, stroke="none", sw=0, size=256):
    parts = []
    for dx in (-size, 0, size):
        for dy in (-size, 0, size):
            x, y = cx + dx, cy + dy
            if x + r < 0 or x - r > size or y + r < 0 or y - r > size:
                continue
            parts.append(
                f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r:.1f}" fill="{fill}" '
                f'opacity="{op:.2f}" stroke="{stroke}" stroke-width="{sw}"/>'
            )
    return "".join(parts)


def wrect(x, y, w, h, fill, op=1.0, rx=0, size=256):
    parts = []
    for dx in (-size, 0, size):
        for dy in (-size, 0, size):
            parts.append(
                f'<rect x="{x+dx:.1f}" y="{y+dy:.1f}" width="{w:.1f}" height="{h:.1f}" '
                f'rx="{rx}" fill="{fill}" opacity="{op:.2f}"/>'
            )
    return "".join(parts)


def terrain(name, base, body):
    svg = (
        '<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256" '
        'viewBox="0 0 256 256">'
        f'<rect width="256" height="256" fill="{base}"/>{body}</svg>'
    )
    write(f"terrain/{name}.svg", svg)


def gen_terrain():
    rng = random.Random(11)

    # asphalt
    b = []
    for _ in range(900):
        x, y = rng.uniform(0, 256), rng.uniform(0, 256)
        r = rng.uniform(0.8, 3.0)
        g = rng.choice(["#5c626b", "#22252a", "#6c737d", "#2c3036", "#4a5058"])
        b.append(wcircle(x, y, r, g, rng.uniform(0.45, 0.95)))
    for _ in range(10):
        x, y = rng.uniform(0, 256), rng.uniform(0, 256)
        b.append(wcircle(x, y, rng.uniform(16, 42), rng.choice(["#2c3036", "#4a5058"]), 0.16))
    for _ in range(6):
        x, y = rng.uniform(0, 256), rng.uniform(0, 256)
        pts = [f"{x:.0f},{y:.0f}"]
        for _ in range(4):
            x += rng.uniform(-30, 30)
            y += rng.uniform(-24, 24)
            pts.append(f"{x:.0f},{y:.0f}")
        b.append(
            '<polyline points="%s" fill="none" stroke="#17191d" stroke-width="1.5" opacity="0.5"/>'
            % " ".join(pts)
        )
    terrain("asphalt", "#34383f", "".join(b))

    # dirt
    b = []
    for _ in range(380):
        x, y = rng.uniform(0, 256), rng.uniform(0, 256)
        r = rng.uniform(0.8, 3.2)
        c = rng.choice(["#6b543c", "#4a3826", "#7a6247", "#3f3020"])
        b.append(wcircle(x, y, r, c, rng.uniform(0.3, 0.85)))
    for _ in range(22):
        x, y = rng.uniform(0, 256), rng.uniform(0, 256)
        b.append(wcircle(x, y, rng.uniform(2, 4), "#8a6a4d", 0.5))
    for _ in range(5):
        x, y = rng.uniform(0, 256), rng.uniform(0, 256)
        b.append(
            f'<path d="M{x:.0f} {y:.0f} q 14 -10 30 2" fill="none" stroke="#3a2a1a" '
            'stroke-width="2" opacity="0.6"/>'
        )
    terrain("dirt", "#5a4632", "".join(b))

    # concrete
    b = ['<rect width="256" height="256" fill="#777b80"/>']
    for _ in range(520):
        x, y = rng.uniform(0, 256), rng.uniform(0, 256)
        c = rng.choice(["#8d9196", "#565a5f", "#9ba0a5", "#3f4347"])
        b.append(wcircle(x, y, rng.uniform(1, 5), c, rng.uniform(0.35, 0.8)))
    for _ in range(10):
        x, y = rng.uniform(0, 256), rng.uniform(0, 256)
        b.append(wcircle(x, y, rng.uniform(18, 44), rng.choice(["#63676c", "#8d9196"]), 0.18))
    b.append('<rect x="0" y="0" width="256" height="4" fill="#3f4246" opacity="0.95"/>')
    b.append('<rect x="0" y="126" width="256" height="4" fill="#3f4246" opacity="0.95"/>')
    b.append('<rect x="126" y="0" width="4" height="126" fill="#3f4246" opacity="0.7"/>')
    b.append('<rect x="62" y="129" width="4" height="127" fill="#3f4246" opacity="0.7"/>')
    for _ in range(5):
        x, y = rng.uniform(0, 256), rng.uniform(0, 256)
        pts = [f"{x:.0f},{y:.0f}"]
        for _ in range(3):
            x += rng.uniform(-22, 22)
            y += rng.uniform(-18, 18)
            pts.append(f"{x:.0f},{y:.0f}")
        b.append('<polyline points="%s" fill="none" stroke="#4a4d51" stroke-width="1.4" opacity="0.5"/>' % " ".join(pts))
    terrain("concrete", "#777b80", "".join(b))

    # sewer brick
    b = ['<rect width="256" height="256" fill="#46523f"/>']
    for row in range(0, 256, 32):
        off = 0 if (row // 32) % 2 == 0 else 32
        b.append(f'<rect x="0" y="{row}" width="256" height="2" fill="#2c3527" opacity="0.8"/>')
        for col in range(-64, 256, 64):
            b.append(
                f'<rect x="{col+off}" y="{row}" width="2" height="32" fill="#2c3527" opacity="0.8"/>'
            )
    for _ in range(160):
        x, y = rng.uniform(0, 256), rng.uniform(0, 256)
        b.append(wcircle(x, y, rng.uniform(1, 3), rng.choice(["#55634b", "#39452f", "#63735a"]), 0.5))
    for _ in range(10):
        x, y = rng.uniform(0, 256), rng.uniform(0, 256)
        b.append(wcircle(x, y, rng.uniform(5, 13), "#2f4a2a", 0.4))
    terrain("sewer", "#46523f", "".join(b))

    # metal diamond plate
    b = ['<rect width="256" height="256" fill="#414952"/>']
    for row in range(-32, 288, 32):
        off = 16 if (row // 32) % 2 else 0
        for col in range(-32, 288, 32):
            x, y = col + off, row
            b.append(
                f'<path d="M{x} {y-7} L{x+7} {y} L{x} {y+7} L{x-7} {y} Z" '
                'fill="#59636e" stroke="#2b3138" stroke-width="1.2"/>'
            )
    for _ in range(120):
        x, y = rng.uniform(0, 256), rng.uniform(0, 256)
        b.append(wcircle(x, y, rng.uniform(0.5, 1.8), "#6d7782", 0.5))
    terrain("metal", "#414952", "".join(b))

    # wood planks
    b = ['<rect width="256" height="256" fill="#6b4a2f"/>']
    for i in range(0, 256, 64):
        b.append(f'<rect x="{i}" y="0" width="4" height="256" fill="#3f2a18"/>')
        b.append(f'<rect x="{i+4}" y="0" width="60" height="256" fill="#7a5637" opacity="0.5"/>')
    for _ in range(90):
        x, y = rng.uniform(0, 256), rng.uniform(0, 256)
        b.append(
            f'<path d="M{x:.0f} {y:.0f} q 8 {rng.uniform(-6,6):.0f} 18 {rng.uniform(-4,4):.0f}" '
            'fill="none" stroke="#4d3320" stroke-width="1.3" opacity="0.7"/>'
        )
    terrain("wood", "#6b4a2f", "".join(b))


# --------------------------------------------------------------------------
# background helpers
# --------------------------------------------------------------------------
W, H = 4096, 720


def sky(name, stops, extra=""):
    grad = "".join(
        f'<stop offset="{o}" stop-color="{c}"/>' for o, c in stops
    )
    body = (
        '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" '
        'viewBox="0 0 %d %d">'
        '<defs><linearGradient id="g" x1="0" y1="0" x2="0" y2="1">%s</linearGradient></defs>'
        '<rect width="%d" height="%d" fill="url(#g)"/>%s</svg>'
        % (W, H, W, H, grad, W, H, extra)
    )
    write(f"backgrounds/{name}.svg", body)


def layer(name, body):
    body = (
        '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" '
        'viewBox="0 0 %d %d">%s</svg>' % (W, H, W, H, body)
    )
    write(f"backgrounds/{name}.svg", body)


def buildings(rng, y_base, min_h, max_h, color, window=None, start=-100, end=W + 100,
              min_w=70, max_w=190, gap=(8, 40), antenna=0.0):
    out = []
    x = start
    while x < end:
        w = rng.randint(min_w, max_w)
        h = rng.randint(min_h, max_h)
        y = y_base - h
        out.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="{color}"/>')
        if window:
            wc, lit = window
            for wy in range(int(y) + 18, int(y_base) - 12, 26):
                for wx in range(int(x) + 12, int(x + w) - 10, 22):
                    if rng.random() < 0.42:
                        out.append(
                            f'<rect x="{wx}" y="{wy}" width="8" height="12" fill="{wc}" '
                            f'opacity="{rng.uniform(0.35,0.9):.2f}"/>'
                        )
        if rng.random() < antenna:
            ax = x + w / 2
            ah = rng.randint(20, 70)
            out.append(
                f'<path d="M{ax} {y} L{ax} {y-ah}" stroke="{color}" stroke-width="4"/>'
                f'<circle cx="{ax}" cy="{y-ah}" r="4" fill="#c62828"/>'
            )
        x += w + rng.randint(*gap)
    return "".join(out)


def cranes(rng, count, color):
    out = []
    for _ in range(count):
        x = rng.uniform(0, W)
        base = rng.uniform(560, 700)
        h = rng.uniform(220, 420)
        top = base - h
        out.append(
            f'<path d="M{x} {base} L{x} {top} M{x-9} {base} L{x+9} {base}" '
            f'stroke="{color}" stroke-width="7"/>'
        )
        jib = rng.uniform(90, 190)
        out.append(
            f'<path d="M{x} {top} L{x+jib} {top+8} M{x} {top} L{x-jib*0.4} {top+4}" '
            f'stroke="{color}" stroke-width="6"/>'
        )
        out.append(
            f'<path d="M{x} {top+8} L{x} {top+60} L{x+jib*0.7} {top+18}" '
            f'fill="none" stroke="{color}" stroke-width="2"/>'
        )
        out.append(
            f'<path d="M{x+jib*0.7} {top+18} L{x+jib*0.7} {top+90}" '
            f'stroke="{color}" stroke-width="2"/>'
        )
        out.append(
            f'<rect x="{x+jib*0.7-8}" y="{top+90}" width="16" height="12" fill="{color}"/>'
        )
    return "".join(out)


def gen_backgrounds():
    # ---------------------------------------------------------------- suburb
    rng = random.Random(21)
    clouds = []
    for _ in range(16):
        x, y = rng.uniform(0, W), rng.uniform(40, 300)
        rw, rh = rng.uniform(80, 260), rng.uniform(16, 42)
        clouds.append(
            f'<ellipse cx="{x:.0f}" cy="{y:.0f}" rx="{rw:.0f}" ry="{rh:.0f}" '
            f'fill="#e8e2d6" opacity="{rng.uniform(0.04,0.12):.2f}"/>'
        )
    sky("suburb_sky", [(0, "#1e2833"), (0.45, "#5d6d7a"), (0.72, "#a9a58f"), (1, "#d8c9a8")],
        '<circle cx="3120" cy="150" r="86" fill="#f2e6c8" opacity="0.55"/>'
        '<circle cx="3120" cy="150" r="140" fill="#f2e6c8" opacity="0.12"/>'
        + "".join(clouds))
    far = buildings(rng, 600, 40, 130, "#46525c", ("#c9b98f", 0.5), min_w=60, max_w=130)
    hills = ('<path d="M0 560 C 300 500 620 540 900 520 C 1300 490 1600 560 1900 530 '
             'C 2300 495 2600 550 2900 525 C 3300 495 3700 560 4096 530 L4096 720 L0 720 Z" '
             'fill="#3c4a45"/>')
    far += hills
    far += buildings(rng, 660, 30, 70, "#33403c", None, min_w=50, max_w=110)
    layer("suburb_far", far)

    mid = []
    # trees
    for _ in range(70):
        x = rng.uniform(-50, W + 50)
        y = rng.uniform(560, 700)
        s = rng.uniform(0.7, 1.6)
        mid.append(
            f'<path d="M{x} {y} L{x} {y-90*s}" stroke="#26332a" stroke-width="{9*s:.0f}"/>'
        )
        for _ in range(3):
            mid.append(
                f'<circle cx="{x+rng.uniform(-26,26)*s:.0f}" cy="{y-90*s+rng.uniform(-22,18)*s:.0f}" '
                f'r="{rng.uniform(24,40)*s:.0f}" fill="#22301f"/>'
            )
    mid.append(buildings(rng, 700, 80, 170, "#232e2a", ("#d8b06a", 0.35),
                         min_w=90, max_w=200, gap=(20, 80)))
    mid.append('<path d="M0 700 L4096 700 L4096 720 L0 720 Z" fill="#1a2320"/>')
    layer("suburb_mid", mid)

    # ---------------------------------------------------------- construction
    rng = random.Random(33)
    haze = []
    for _ in range(10):
        x, y = rng.uniform(0, W), rng.uniform(120, 420)
        haze.append(
            f'<ellipse cx="{x:.0f}" cy="{y:.0f}" rx="{rng.uniform(160,380):.0f}" '
            f'ry="{rng.uniform(30,70):.0f}" fill="#d9a25e" opacity="{rng.uniform(0.04,0.1):.2f}"/>'
        )
    sky("construction_sky", [(0, "#2b2119"), (0.45, "#6b4a2c"), (0.75, "#b0793f"), (1, "#d9a25e")],
        '<circle cx="900" cy="220" r="70" fill="#f0c27a" opacity="0.35"/>' + "".join(haze))
    far = buildings(rng, 640, 90, 260, "#3a2f24", ("#e0a83c", 0.35),
                    min_w=80, max_w=180, gap=(20, 90), antenna=0.15)
    far += cranes(rng, 7, "#2c241c")
    far += '<path d="M0 640 L4096 640 L4096 720 L0 720 Z" fill="#2a231b"/>'
    layer("construction_far", far)

    mid = [cranes(rng, 3, "#191510")]
    mid.append(buildings(rng, 700, 50, 140, "#1e1914", ("#c98b3a", 0.25),
                         min_w=60, max_w=140, gap=(30, 120)))
    # scaffolding
    for _ in range(8):
        x = rng.uniform(0, W)
        y = rng.uniform(500, 680)
        for i in range(4):
            mid.append(f'<path d="M{x} {y-i*40} L{x+120} {y-i*40}" stroke="#14110d" stroke-width="6"/>')
        mid.append(f'<path d="M{x} {y-120} L{x} {y} M{x+120} {y-120} L{x+120} {y}" stroke="#14110d" stroke-width="6"/>')
    mid.append('<path d="M0 700 L4096 700 L4096 720 L0 720 Z" fill="#12100c"/>')
    layer("construction_mid", "".join(mid))

    # ---------------------------------------------------------------- sewer
    rng = random.Random(44)
    # backdrop is a tunnel wall
    bricks = []
    for row in range(0, H, 44):
        off = 0 if (row // 44) % 2 == 0 else 44
        for col in range(-88, W, 88):
            bricks.append(
                f'<rect x="{col+off}" y="{row}" width="86" height="42" fill="#1a2119" '
                'stroke="#10150f" stroke-width="3"/>'
            )
    sky("sewer_sky", [(0, "#050706"), (0.5, "#0c120d"), (1, "#141d15")],
        "".join(bricks)
        + '<ellipse cx="2048" cy="360" rx="900" ry="300" fill="#2e5a32" opacity="0.12"/>'
        + '<ellipse cx="2048" cy="380" rx="520" ry="180" fill="#3d7a3a" opacity="0.10"/>')
    far = []
    # big arch
    far.append('<path d="M640 720 L640 300 C640 120 960 60 1200 60 C1440 60 1760 120 1760 300 L1760 720 Z" fill="#070a08" opacity="0.85"/>')
    far.append('<path d="M2340 720 L2340 300 C2340 120 2660 60 2900 60 C3140 60 3460 120 3460 300 L3460 720 Z" fill="#070a08" opacity="0.85"/>')
    for _ in range(18):
        x = rng.uniform(0, W)
        y = rng.uniform(200, 680)
        r = rng.uniform(20, 60)
        far.append(f'<circle cx="{x:.0f}" cy="{y:.0f}" r="{r:.0f}" fill="none" stroke="#2b3a2b" stroke-width="8" opacity="0.5"/>')
    layer("sewer_far", far)

    mid = []
    for _ in range(12):
        x = rng.uniform(0, W)
        y = rng.uniform(80, 300)
        length = rng.uniform(100, 320)
        mid.append(f'<path d="M{x:.0f} {y:.0f} L{x:.0f} {y+length:.0f}" stroke="#0c110c" stroke-width="5"/>')
        mid.append(f'<circle cx="{x:.0f}" cy="{y+length:.0f}" r="6" fill="#0c110c"/>')
    # pipes
    for i in range(5):
        y = 120 + i * 100
        mid.append(f'<path d="M0 {y} L4096 {y}" stroke="#101710" stroke-width="{18+i*4}" opacity="0.7"/>')
        for _ in range(20):
            x = rng.uniform(0, W)
            mid.append(f'<rect x="{x:.0f}" y="{y-12}" width="14" height="24" fill="#1d281d" opacity="0.7"/>')
    # slime drips
    for _ in range(60):
        x = rng.uniform(0, W)
        y = rng.uniform(300, 700)
        mid.append(f'<path d="M{x:.0f} {y:.0f} q 4 16 0 30" stroke="#3f6b34" stroke-width="4" opacity="0.45" fill="none"/>')
    mid += '<path d="M0 700 L4096 700 L4096 720 L0 720 Z" fill="#080c08"/>'
    layer("sewer_mid", mid)

    # -------------------------------------------------------------- rooftop
    rng = random.Random(55)
    stars = []
    for _ in range(160):
        x, y = rng.uniform(0, W), rng.uniform(0, 380)
        stars.append(f'<circle cx="{x:.0f}" cy="{y:.0f}" r="{rng.uniform(0.6,1.8):.1f}" fill="#f2e6c8" opacity="{rng.uniform(0.2,0.8):.2f}"/>')
    sky("rooftop_sky", [(0, "#12101f"), (0.4, "#3a2140"), (0.72, "#8a3a4a"), (1, "#e07a3a")],
        "".join(stars)
        + '<circle cx="3300" cy="430" r="120" fill="#f2a05a" opacity="0.55"/>'
        + '<circle cx="3300" cy="430" r="190" fill="#f2a05a" opacity="0.10"/>')
    far = buildings(rng, 610, 120, 320, "#241a2e", ("#e0a83c", 0.5),
                    min_w=60, max_w=150, gap=(10, 50), antenna=0.2)
    far += '<path d="M0 610 L4096 610 L4096 720 L0 720 Z" fill="#1c1426"/>'
    layer("rooftop_far", far)

    mid = [buildings(rng, 700, 100, 260, "#160f1d", ("#c98b3a", 0.3),
                      min_w=90, max_w=220, gap=(30, 110), antenna=0.15)]
    # water towers
    for _ in range(10):
        x = rng.uniform(0, W)
        y = rng.uniform(480, 640)
        mid.append(f'<path d="M{x-22} {y} L{x-10} {y-70} M{x+22} {y} L{x+10} {y-70}" stroke="#120c18" stroke-width="6"/>')
        mid.append(f'<ellipse cx="{x}" cy="{y-80}" rx="28" ry="16" fill="#120c18"/>')
        mid.append(f'<rect x="{x-26}" y="{y-108}" width="52" height="30" rx="6" fill="#120c18"/>')
        mid.append(f'<path d="M{x-26} {y-94} L{x+26} {y-94}" stroke="#0a060e" stroke-width="4"/>')
    mid.append('<path d="M0 700 L4096 700 L4096 720 L0 720 Z" fill="#0a060e"/>')
    layer("rooftop_mid", "".join(mid))

    # ----------------------------------------------------------- industrial
    rng = random.Random(66)
    smoke = []
    for _ in range(20):
        x, y = rng.uniform(0, W), rng.uniform(40, 360)
        smoke.append(f'<ellipse cx="{x:.0f}" cy="{y:.0f}" rx="{rng.uniform(80,240):.0f}" ry="{rng.uniform(30,90):.0f}" fill="#3a2a26" opacity="{rng.uniform(0.08,0.2):.2f}"/>')
    sky("industrial_sky", [(0, "#120708"), (0.45, "#3d1411"), (0.75, "#7e2418"), (1, "#b04a2f")],
        "".join(smoke)
        + '<circle cx="1200" cy="520" r="160" fill="#e0a83c" opacity="0.10"/>')
    far = buildings(rng, 640, 120, 300, "#251110", ("#e0a83c", 0.45),
                    min_w=70, max_w=170, gap=(10, 60), antenna=0.15)
    # smokestacks
    for _ in range(14):
        x = rng.uniform(0, W)
        h = rng.uniform(180, 360)
        mid_y = 640
        far += f'<rect x="{x}" y="{mid_y-h}" width="{rng.uniform(20,42):.0f}" height="{h}" fill="#1e0d0c"/>'
        far += f'<rect x="{x-6}" y="{mid_y-h}" width="{rng.uniform(32,54):.0f}" height="16" fill="#1e0d0c"/>'
    far += '<path d="M0 640 L4096 640 L4096 720 L0 720 Z" fill="#1a0b0a"/>'
    layer("industrial_far", far)

    mid = []
    for _ in range(6):
        x = rng.uniform(0, W)
        y = rng.uniform(600, 700)
        mid.append(f'<ellipse cx="{x}" cy="{y}" rx="120" ry="50" fill="#120606"/>')
        mid.append(f'<rect x="{x-110}" y="{y-90}" width="220" height="90" rx="10" fill="#120606"/>')
        mid.append(f'<path d="M{x-110} {y-60} L{x+110} {y-60}" stroke="#0a0404" stroke-width="6"/>')
    for _ in range(10):
        x = rng.uniform(0, W)
        y = rng.uniform(200, 640)
        mid.append(f'<path d="M{x} {y} L{x} {y+80}" stroke="#0c0505" stroke-width="6"/>')
    mid += buildings(rng, 700, 40, 120, "#120606", ("#c96a2a", 0.25), min_w=70, max_w=180, gap=(40, 140))
    mid += '<path d="M0 700 L4096 700 L4096 720 L0 720 Z" fill="#0a0404"/>'
    layer("industrial_mid", mid)


# --------------------------------------------------------------------------
# menu art + vignette
# --------------------------------------------------------------------------
def gen_menu():
    rng = random.Random(77)
    body = []
    body.append('<defs><linearGradient id="wall" x1="0" y1="0" x2="0" y2="1">'
                '<stop offset="0" stop-color="#101216"/><stop offset="0.65" stop-color="#1b1e24"/>'
                '<stop offset="1" stop-color="#0c0e11"/></linearGradient>'
                '<radialGradient id="lamp" cx="0.5" cy="0" r="0.8">'
                '<stop offset="0" stop-color="#f2d9a0" stop-opacity="0.55"/>'
                '<stop offset="0.45" stop-color="#f2d9a0" stop-opacity="0.12"/>'
                '<stop offset="1" stop-color="#f2d9a0" stop-opacity="0"/></radialGradient></defs>')
    body.append('<rect width="1280" height="720" fill="url(#wall)"/>')
    # corrugated wall
    for x in range(0, 1280, 34):
        body.append(f'<rect x="{x}" y="0" width="12" height="560" fill="#ffffff" opacity="0.018"/>')
        body.append(f'<rect x="{x+17}" y="0" width="4" height="560" fill="#000000" opacity="0.18"/>')
    # floor
    body.append('<rect y="540" width="1280" height="180" fill="#15171b"/>')
    body.append('<path d="M0 540 L1280 540" stroke="#2a2e35" stroke-width="4"/>')
    for y in range(560, 720, 26):
        body.append(f'<path d="M0 {y} L1280 {y}" stroke="#ffffff" stroke-width="1" opacity="0.03"/>')
    # lamp cone
    body.append('<path d="M640 40 L900 540 L380 540 Z" fill="url(#lamp)"/>')
    body.append('<rect x="618" y="18" width="44" height="24" rx="4" fill="#2a2d34" stroke="#0a0a0b" stroke-width="3"/>')
    body.append('<path d="M640 18 L640 0" stroke="#0a0a0b" stroke-width="4"/>')
    # hanging chain
    body.append('<path d="M1050 0 L1050 190" stroke="#2a2d34" stroke-width="5" stroke-dasharray="10 6"/>')
    body.append('<path d="M1036 190 C1036 220 1064 220 1064 190 L1064 176 L1036 176 Z" fill="#5c6672" stroke="#17181c" stroke-width="3"/>')
    # tool board
    body.append('<rect x="90" y="120" width="300" height="230" rx="8" fill="#1f2329" stroke="#0a0a0b" stroke-width="4"/>')
    for i, (x, y, w, h) in enumerate([(120, 160, 18, 120), (170, 160, 26, 90), (230, 160, 14, 130), (280, 160, 34, 70)]):
        body.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="4" fill="#5c6672" stroke="#17181c" stroke-width="3"/>')
        body.append(f'<circle cx="{x+w/2}" cy="{y+14}" r="5" fill="#2a2d34"/>')
    # tire leaning
    body.append('<circle cx="1110" cy="590" r="86" fill="#17181c" stroke="#0a0a0b" stroke-width="6"/>')
    body.append('<circle cx="1110" cy="590" r="58" fill="none" stroke="#2a2d34" stroke-width="16" stroke-dasharray="10 8"/>')
    body.append('<circle cx="1110" cy="590" r="34" fill="#5c6672"/>')
    body.append('<circle cx="1110" cy="590" r="10" fill="#e0a83c"/>')
    # blood splatter
    for _ in range(14):
        x, y = rng.uniform(760, 980), rng.uniform(500, 620)
        body.append(f'<circle cx="{x:.0f}" cy="{y:.0f}" r="{rng.uniform(4,22):.0f}" fill="#7e1616" opacity="{rng.uniform(0.25,0.6):.2f}"/>')
    body.append('<path d="M820 560 C860 520 900 540 930 520 C960 540 980 580 940 600 C900 620 840 610 820 560 Z" fill="#7e1616" opacity="0.45"/>')
    # warning sign
    body.append('<path d="M200 430 L260 430 L230 480 Z" fill="#e0a83c" stroke="#17181c" stroke-width="4"/>')
    body.append('<path d="M230 444 L230 462 M230 468 L230 472" stroke="#17181c" stroke-width="4"/>')
    body.append('<rect x="170" y="480" width="120" height="46" fill="#1f2329" stroke="#17181c" stroke-width="4"/>')
    body.append('<path d="M186 496 L274 496 M186 510 L250 510" stroke="#e9e3d5" stroke-width="5" opacity="0.7"/>')
    # vignette
    body.append('<rect width="1280" height="720" fill="url(#vig)"/>')
    body.append('<defs><radialGradient id="vig" cx="0.5" cy="0.45" r="0.75">'
                '<stop offset="0.55" stop-color="#000000" stop-opacity="0"/>'
                '<stop offset="1" stop-color="#000000" stop-opacity="0.75"/></radialGradient></defs>')
    write("ui/menu_bg.svg",
          '<svg xmlns="http://www.w3.org/2000/svg" width="1280" height="720" '
          'viewBox="0 0 1280 720">' + "".join(body) + "</svg>")

    # standalone vignette overlay
    write("ui/vignette.svg",
          '<svg xmlns="http://www.w3.org/2000/svg" width="1280" height="720" viewBox="0 0 1280 720">'
          '<defs><radialGradient id="v" cx="0.5" cy="0.5" r="0.72">'
          '<stop offset="0.55" stop-color="#000" stop-opacity="0"/>'
          '<stop offset="1" stop-color="#000" stop-opacity="0.55"/></radialGradient></defs>'
          '<rect width="1280" height="720" fill="url(#v)"/></svg>')

    # logo emblem: wheel with wings and a tiny skull
    write("ui/logo_emblem.svg",
          '<svg xmlns="http://www.w3.org/2000/svg" width="360" height="220" viewBox="0 0 360 220">'
          '<g stroke="#17181c" stroke-width="6" stroke-linejoin="round">'
          '<path d="M40 110 C80 70 130 70 170 100 L150 120 C120 100 90 104 66 130 Z" fill="#b04a2f"/>'
          '<path d="M320 110 C280 70 230 70 190 100 L210 120 C240 100 270 104 294 130 Z" fill="#b04a2f"/>'
          '<circle cx="180" cy="110" r="72" fill="#17181c"/>'
          '<circle cx="180" cy="110" r="58" fill="none" stroke="#e9e3d5" stroke-width="10" stroke-dasharray="12 8"/>'
          '<circle cx="180" cy="110" r="36" fill="#2a2d34"/>'
          '<path d="M164 104 C164 92 172 86 180 86 C188 86 196 92 196 104 L196 114 L164 114 Z" fill="#e9e3d5"/>'
          '<rect x="168" y="110" width="24" height="20" rx="4" fill="#e9e3d5"/>'
          '<circle cx="174" cy="119" r="4" fill="#17181c"/>'
          '<circle cx="186" cy="119" r="4" fill="#17181c"/>'
          '<path d="M174 126 L186 126" stroke="#17181c" stroke-width="3"/>'
          '<path d="M180 86 L180 76" stroke="#e9e3d5" stroke-width="4"/>'
          '<path d="M150 158 L180 178 L210 158" fill="none" stroke="#e0a83c" stroke-width="8"/>'
          '</g></svg>')


if __name__ == "__main__":
    gen_terrain()
    gen_backgrounds()
    gen_menu()
    print("done")
