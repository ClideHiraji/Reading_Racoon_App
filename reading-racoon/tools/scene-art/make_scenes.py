"""Draws the walking riverside scenes as SVG layers for the game (assets/scenes/).

    python make_scenes.py

Two scenes, each for a laptop (1280 x 720) and a phone (720 x 1280), each in three layers that scroll at
their own speed (SceneStage): back (far hills), trees (fruit trees and bushes), ground (meadow, soil, river).
The sky is a colour fade drawn in code and the moving water is a shader, so they are not in these files.
- meadow: Feed the Buddy, Sound Baskets, Rhyme Pop. A wide grass meadow under the trees, the river at the bottom.
- riverbank: Fishing, River Hop. A narrow bank under the trees and a wide river.
- grove: World 2 (Mango Grove). Mango trees, grass, and a soil path at the bottom that Racoon walks along.
- village: World 3 (Bahay Kubo Village). Sun and clouds, bahay kubo houses and trees along a dirt road, green
  grass, and the same soil path at the bottom as the grove.
Every layer repeats with no seam: anything that crosses the right edge is drawn again on the left, and the
hills and the shore follow waves that fit the width a whole number of times.
The band heights (fractions of the screen height) are in BANDS; SceneStage reads the same numbers.
Debug by hand: open an SVG in a browser and put two copies side by side to check the seam.
"""
import math
import os
import random

OUT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "scenes"))
SIZES = {"laptop": (1280, 720), "phone": (720, 1280)}
# (trees' foot, meadow top, shore, water top) as fractions of the height. Keep in sync with SceneStage.BANDS.
BANDS = {
    ("meadow", "laptop"): (0.34, 0.35, 0.78, 0.82),
    ("meadow", "phone"): (0.39, 0.40, 0.79, 0.81),
    ("riverbank", "laptop"): (0.56, 0.57, 0.60, 0.62),
    ("riverbank", "phone"): (0.46, 0.47, 0.50, 0.52),
    # grove: (trees' foot, grass top, path top, path bottom = the screen's bottom)
    ("grove", "laptop"): (0.34, 0.35, 0.66, 1.0),
    ("grove", "phone"): (0.39, 0.40, 0.70, 1.0),
    # village: (houses' foot = road top, grass top = road bottom, path top, path bottom = the screen's bottom)
    ("village", "laptop"): (0.40, 0.45, 0.66, 1.0),
    ("village", "phone"): (0.42, 0.46, 0.70, 1.0),
}
INK_SHADOW = "rgba(58,42,31,0.16)"


def svg(w, h, body):
    return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 %d %d" width="%d" height="%d">\n%s\n</svg>\n' % (w, h, w, h, body)


def wavy(w, y, amp, waves, phase, bottom, steps=96):
    """A closed shape whose top edge is a wave that fits the width `waves` times (so it tiles)."""
    pts = []
    for i in range(steps + 1):
        x = w * i / steps
        yy = y - amp * math.sin(2 * math.pi * waves * x / w + phase) - amp * 0.35 * math.sin(2 * math.pi * waves * 2 * x / w + phase * 1.7)
        pts.append("%.1f,%.1f" % (x, yy))
    return "M%s L%d,%d L0,%d Z" % (" L".join(pts), w, bottom, bottom)


def wrapped(w, x, half, draw):
    """Draws a thing at x, and again one width to the left or right when it crosses an edge."""
    out = [draw(x)]
    if x - half < 0:
        out.append(draw(x + w))
    if x + half > w:
        out.append(draw(x - w))
    return "".join(out)


def cloud(x, y, s):
    return "".join('<circle cx="%.1f" cy="%.1f" r="%.1f" fill="#ffffff"/>' % (x + dx * s, y + dy * s, rad * s)
                   for dx, dy, rad in ((-34, 6, 22), (34, 6, 22), (0, -6, 30), (-14, 10, 20), (16, 12, 20)))


def back_layer(w, h, b, sky=False):
    r = random.Random(1)
    foot = b[0] * h
    out = []
    if sky:   # the village: a sun and clouds in the sky (the sky colour itself is drawn in code)
        s = min(w, h) / 720
        out.append('<circle cx="%.1f" cy="%.1f" r="%.1f" fill="#ffd34d"/><circle cx="%.1f" cy="%.1f" r="%.1f" fill="#ffe58a"/>'
                   % (w * 0.84, 0.09 * h, 46 * s, w * 0.84, 0.09 * h, 32 * s))
        k = max(3, round(w / 330))
        for i in range(k):
            x, y = (i + 0.3) * w / k + r.uniform(-30, 30), r.uniform(0.05, 0.16) * h
            out.append(wrapped(w, x, 60 * s, lambda xx, y=y, sc=s * r.uniform(0.9, 1.25): cloud(xx, y, sc)))
    out += ['<path d="%s" fill="#a9dfb5"/>' % wavy(w, foot - 0.20 * h, 0.035 * h, 3, r.uniform(0, 6), foot + 10),
            '<path d="%s" fill="#8fd3a3"/>' % wavy(w, foot - 0.11 * h, 0.03 * h, 4, r.uniform(0, 6), foot + 10)]
    return svg(w, h, "\n".join(out))


def tree(x, base, s, fruit):
    parts = ['<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" rx="8" fill="#7a5233"/>' % (x - 12 * s, base - 150 * s, 24 * s, 156 * s)]
    for dx, dy, rad, col in ((-55, 0, 60, "#2d8a57"), (50, -5, 56, "#2d8a57"), (0, -48, 68, "#36995f"), (-22, -22, 42, "#4fb478"), (32, -58, 30, "#5cc285")):
        parts.append('<circle cx="%.1f" cy="%.1f" r="%.1f" fill="%s"/>' % (x + dx * s, base - 150 * s + dy * s, rad * s, col))
    if fruit == "mango":   # mangoes hang under the leaves
        for fx, fy in ((-46, 22), (24, 12), (-8, -30), (52, 30), (-30, -48)):
            cx, cy = x + fx * s, base - 150 * s + fy * s
            parts.append('<ellipse cx="%.1f" cy="%.1f" rx="%.1f" ry="%.1f" fill="#f6b73c"/>' % (cx, cy, 8 * s, 12 * s))
            parts.append('<ellipse cx="%.1f" cy="%.1f" rx="%.1f" ry="%.1f" fill="#f08a3c"/>' % (cx + 2 * s, cy + 4 * s, 5 * s, 7 * s))
    elif fruit:
        for fx, fy, col in ((-40, 10, "#e2574c"), (30, -20, "#f3c94b"), (-5, -60, "#e2574c"), (55, 18, "#f2a65a")):
            parts.append('<circle cx="%.1f" cy="%.1f" r="%.1f" fill="%s"/>' % (x + fx * s, base - 150 * s + fy * s, 9 * s, col))
    return "".join(parts)


def kubo(x, base, s):
    """A bahay kubo: a woven bamboo hut on stilts with a steep nipa roof, a window, a door and a ladder."""
    bw, bh, lift = 150 * s, 82 * s, 34 * s   # body width and height, how high the stilts lift it
    left, top = x - bw / 2, base - lift - bh
    p = []
    for fx in (0.08, 0.36, 0.64, 0.92):   # stilts
        p.append('<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" fill="#7a5233"/>' % (left + bw * fx - 5 * s, base - lift - 4 * s, 10 * s, lift + 4 * s))
    p.append('<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" rx="%.1f" fill="#e2bd7a"/>' % (left, top, bw, bh, 4 * s))
    for k in range(1, 6):   # the woven wall
        p.append('<line x1="%.1f" y1="%.1f" x2="%.1f" y2="%.1f" stroke="#c99a56" stroke-width="%.1f"/>' % (left, top + bh * k / 6, left + bw, top + bh * k / 6, 2.5 * s))
    p.append('<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" fill="#8b5e3c"/>' % (left + bw * 0.14, top + bh * 0.28, bw * 0.24, bh * 0.36))   # window
    p.append('<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" fill="#6b4423"/>' % (left + bw * 0.6, top + bh * 0.22, bw * 0.22, bh * 0.78))   # door
    lx = left + bw * 0.71   # the ladder down from the door
    p.append('<path d="M%.1f %.1f L%.1f %.1f M%.1f %.1f L%.1f %.1f" stroke="#7a5233" stroke-width="%.1f"/>'
             % (lx - 12 * s, top + bh, lx - 18 * s, base, lx + 12 * s, top + bh, lx + 18 * s, base, 4 * s))
    for k in range(1, 4):
        yy = top + bh + (base - top - bh) * k / 4
        p.append('<line x1="%.1f" y1="%.1f" x2="%.1f" y2="%.1f" stroke="#7a5233" stroke-width="%.1f"/>' % (lx - 15 * s, yy, lx + 15 * s, yy, 3 * s))
    rt, ro, rb = top - 78 * s, 18 * s, top + 8 * s   # the roof: a tall thatch triangle hanging past the walls
    p.append('<path d="M%.1f %.1f L%.1f %.1f L%.1f %.1f Z" fill="#c4954f"/>' % (left - ro, rb, x, rt, left + bw + ro, rb))
    for k in range(1, 5):
        f = k / 5
        p.append('<line x1="%.1f" y1="%.1f" x2="%.1f" y2="%.1f" stroke="#a37638" stroke-width="%.1f"/>'
                 % (x - (bw / 2 + ro) * f, rt + (rb - rt) * f, x + (bw / 2 + ro) * f, rt + (rb - rt) * f, 2.5 * s))
    return "".join(p)


def village_layer(w, h, b):
    """Bahay kubo houses along the road, with trees behind and between them."""
    r = random.Random(4)
    foot = b[0] * h
    s = (h / 720) if w > h else (w / 720) * 1.05
    n = max(2, round(w / (330 * s)))
    out = []
    for i in range(n):
        x = (i + 1.0) * w / n + r.uniform(-15, 15)
        out.append(wrapped(w, x, 120 * s, lambda xx, sc=s * r.uniform(0.8, 1.0): tree(xx, foot, sc, False)))
    for i in range(n):
        x = (i + 0.5) * w / n + r.uniform(-25, 25)
        out.append(wrapped(w, x, 100 * s, lambda xx, sc=s * r.uniform(0.85, 1.15): kubo(xx, foot + 4, sc)))
    return svg(w, h, "\n".join(out))


def bush(x, base):
    return "".join('<circle cx="%.1f" cy="%.1f" r="%d" fill="%s"/>' % (x + dx, base - (8 if rad > 33 else 0), rad, col)
                   for dx, rad, col in ((-30, 30, "#1f7a4c"), (28, 26, "#1f7a4c"), (0, 36, "#26875a"), (-8, 17, "#3a9e6c")))


def trees_layer(w, h, b, fruit):
    r = random.Random(2)
    foot = b[0] * h
    s = (h / 720) if w > h else (w / 720) * 1.05   # trees a size that suits the screen
    n = max(3, round(w / (220 * s)))
    out = []
    for i in range(n):
        x = (i + 0.5) * w / n + r.uniform(-20, 20)
        out.append(wrapped(w, x, 120 * s, lambda xx, sc=s * r.uniform(0.92, 1.12): tree(xx, foot, sc, fruit)))
    step = 130
    for i in range(int(w / step)):
        x = i * step + 40
        out.append(wrapped(w, x, 70, lambda xx: bush(xx, foot + 6)))
    return svg(w, h, "\n".join(out))


def daisy(cx, cy, s):
    return "".join('<ellipse cx="%.1f" cy="%.1f" rx="%.1f" ry="%.1f" fill="#ffffff" transform="rotate(%d %.1f %.1f)"/>'
                   % (cx, cy - 10 * s, 4.5 * s, 9 * s, a, cx, cy) for a in range(0, 360, 40)) + \
        '<circle cx="%.1f" cy="%.1f" r="%.1f" fill="#f4b73b"/>' % (cx, cy, 5.5 * s)


def ground_layer(w, h, b, road=False):
    r = random.Random(3)
    top, shore, water = b[1] * h, b[2] * h, b[3] * h
    out = ['<rect x="0" y="%.1f" width="%d" height="%.1f" fill="#76c690"/>' % (top, w, shore - top + 20)]
    for i in range(int(w * (shore - top) / 9000)):   # grass tufts
        x, y = r.uniform(0, w), r.uniform(top + 30, shore - 15)
        out.append(wrapped(w, x, 12, lambda xx, y=y: '<path d="M%.1f %.1f l4 -14 l4 14 l4 -10 l4 10" fill="none" stroke="#4fa86c" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"/>' % (xx - 8, y)))
    for i in range(max(3, int(w / 260))):
        x, y = (i + 0.5) * w / max(3, int(w / 260)) + r.uniform(-30, 30), r.uniform(top + 50, shore - 25)
        out.append(wrapped(w, x, 16, lambda xx, y=y: daisy(xx, y, 1.0)))
    if road:   # the village: a dirt road along the houses' feet, above the grass
        out.append('<rect x="0" y="%.1f" width="%d" height="%.1f" fill="#d8bd8e"/>' % (b[0] * h, w, top - b[0] * h + 2))
        out.append('<rect x="0" y="%.1f" width="%d" height="3" fill="#bf9f6c"/>' % (top - 1, w))
    if water >= h:   # the grove and the village: a soil path with pebbles instead of the river
        out.append('<path d="%s" fill="#c99a63"/>' % wavy(w, shore, 6, 3, 0.5, h))
        low = shore + (h - shore) * 0.55   # below the path: grass again (darker, in front)
        out.append('<path d="%s" fill="#5aa86a"/>' % wavy(w, low, 5, 4, 1.4, h))
        for i in range(int(w / 70)):
            x, y = r.uniform(0, w), r.uniform(shore + 20, low - 12)
            out.append(wrapped(w, x, 10, lambda xx, y=y: '<ellipse cx="%.1f" cy="%.1f" rx="7" ry="4" fill="#a3784a"/>' % (xx, y)))
        return svg(w, h, "\n".join(out))
    out.append('<path d="%s" fill="#a9774a"/>' % wavy(w, shore, 5, 4, 0.5, h))   # soil
    out.append('<path d="%s" fill="#8b5e3c"/>' % wavy(w, shore + 16, 4, 5, 1.2, h))
    out.append('<path d="%s" fill="#4fb6c8"/>' % wavy(w, water, 5, 4, 2.0, h))   # the river (the shader adds the waves)
    out.append('<rect x="0" y="%.1f" width="%d" height="%.1f" fill="#3a9fb7" opacity="0.55"/>' % (water + (h - water) * 0.55, w, (h - water) * 0.45))
    return svg(w, h, "\n".join(out))


def main():
    os.makedirs(OUT, exist_ok=True)
    for (scene, shape), b in BANDS.items():
        w, h = SIZES[shape]
        village = scene == "village"
        files = {"back": back_layer(w, h, b, village),
                 "trees": village_layer(w, h, b) if village else trees_layer(w, h, b, {"meadow": True, "grove": "mango"}.get(scene, False)),
                 "ground": ground_layer(w, h, b, village)}
        for layer, text in files.items():
            with open(os.path.join(OUT, "%s_%s_%s.svg" % (scene, shape, layer)), "w", encoding="utf-8", newline="\n") as f:
                f.write(text)
    print("wrote", len(BANDS) * 3, "layers to", OUT)


if __name__ == "__main__":
    main()
