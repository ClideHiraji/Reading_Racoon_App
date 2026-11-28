"""More pictures in the paper style: the game styles' words, the v2 words and the way-home
story's guardians, Nanay and charms (D-047, D-049). icon_set.py adds them to ICONS."""
import math

from icons_gen import INK, f, shade, star_pts

YEL = "#ffc918"
GOLD = "#f7bd2a"
LEAF = "#6aab4c"
BARK = "#b9875b"
CREAM = "#fff3dc"
SKIN = "#f2c29b"
GLASS = "#c4e8f8"


def _person(s, hair, top, skin=SKIN, hat=None, long_hair=False, bottom=None):
    """A friendly paper person, waist up: head, hair, shirt or dress."""
    s.shadow(rx=34)
    s.P("M 34 116 Q 34 82 64 80 Q 94 82 94 116 Z", top)
    if bottom:
        s.R(38, 104, 52, 12, bottom, rx=3)
    if long_hair:   # down the sides and behind the shoulders, never under the chin
        s.E(41, 66, 10, 24, hair)
        s.E(87, 66, 10, 24, hair)
    s.C(64, 52, 24, skin)
    s.P("M 40 50 Q 42 26 64 26 Q 86 26 88 50 Q 78 38 64 40 Q 50 38 40 50 Z", hair)
    if hat:
        hat(s)
    s.face(64, 54, gap=18, eye=3.2)


def nanay(s):
    _person(s, "#5a3b2e", "#e2574c", long_hair=True)
    s.C(64, 98, 3, CREAM, noline=True)
    s.C(64, 108, 3, CREAM, noline=True)


def teacher(s):
    _person(s, "#3d2b26", "#74a6cb", long_hair=True)
    s.R(86, 70, 26, 34, LEAF, rx=3)   # a book held up
    s.stroke("M 99 72 L 99 102", "#487f33", 2.2)


def doctor(s):
    _person(s, "#2f2420", "#ffffff")
    s.P("M 52 82 L 64 98 L 76 82 Z", "#a9d3ea")
    s.stroke("M 50 86 Q 46 104 58 106", "#5b6b7a", 3)
    s.C(60, 106, 4.5, "#c9d4dc")
    s.R(74, 92, 12, 12, "#e2574c", rx=2)
    s.R(78.5, 94, 3, 8, "#ffffff", noline=True)
    s.R(76, 96.5, 8, 3, "#ffffff", noline=True)


def farmer(s):
    def salakot(s):
        s.P("M 30 36 L 64 14 L 98 36 Q 64 44 30 36 Z", "#e0b56a")
        s.stroke("M 64 14 L 64 40", BARK, 1.8)
    _person(s, "#2f2420", "#2a9d8f", hat=salakot, bottom="#6b4f3a")


def firefly(s):
    s.C(64, 66, 40, "#eaffb5", op=0.6, noline=True)   # its glow
    s.E(48, 52, 16, 10, "#d6f0ff", rot=-30)
    s.E(80, 52, 16, 10, "#d6f0ff", rot=30)
    s.E(64, 76, 15, 22, "#c8f25a")
    s.C(64, 50, 13, "#3d4b6e")
    s.stroke("M 58 39 Q 52 28 46 26 M 70 39 Q 76 28 82 26", "#3d4b6e", 2.4)
    s.face(64, 50, gap=10, eye=2.6, mouth="smile", blush=False)


def tarsier(s):
    s.shadow(rx=30)
    s.stroke("M 86 100 Q 110 96 108 70", "#a77b55", 5)
    s.E(64, 92, 22, 20, "#c79a6b")
    for x in (40, 88):
        s.E(x, 40, 12, 14, "#c79a6b")
        s.E(x, 41, 6, 8, "#f2c7a8", noline=True)
    s.C(64, 58, 26, "#d4a979")
    for x in (52, 76):
        s.C(x, 56, 11, "#fff1c9")
        s.C(x, 56, 7.5, "#6b4a2a")
        s.C(x - 2, 53.5, 2.4, "#ffffff", noline=True)
    s.E(64, 70, 3, 2, "#6b4a2a", noline=True)
    s.mouth(64, 75, 4, "smile", 2)


def _legs(s, xs, c, top=88, h=24):
    for x in xs:
        s.R(x - 5, top, 10, h, c, rx=3)


def carabao(s):
    s.shadow(rx=44)
    c = "#6f7378"
    _legs(s, (40, 52, 80, 92), shade(c, 0.85))
    s.E(66, 78, 40, 22, c)
    s.stroke("M 106 74 Q 114 84 110 96", c, 4)
    s.P("M 14 40 Q 6 24 22 20 Q 18 32 28 40 Z", "#d9cbb4")
    s.P("M 54 40 Q 62 24 46 20 Q 50 32 40 40 Z", "#d9cbb4")
    s.E(34, 56, 18, 17, shade(c, 0.95))
    s.E(32, 66, 12, 8, "#9a9ea3")
    s.C(28, 66, 1.6, INK, noline=True)
    s.C(36, 66, 1.6, INK, noline=True)
    s.eye(27, 52, 3)
    s.eye(41, 52, 3)
    s.blush(24, 60, 2.6)
    s.blush(44, 60, 2.6)


def turtle(s):
    s.shadow(rx=44)
    skin = "#8cc47a"
    for x, y in ((34, 96), (92, 96), (38, 66), (90, 66)):
        s.E(x, y, 12, 8, skin, rot=-25 if x < 64 else 25)
    s.E(106, 82, 15, 12, skin)
    s.P("M 22 86 Q 22 46 64 44 Q 104 46 104 86 Z", "#3f80aa")
    for x in (44, 64, 84):
        s.P("M %d 56 L %d 64 L %d 76 L %d 76 L %d 64 Z" % (x, x - 9, x - 6, x + 6, x + 9), "#74a6cb")
    s.R(20, 82, 86, 8, "#2f6a90", rx=4)
    s.eye(110, 79, 2.8)
    s.mouth(113, 86, 3, "smile", 1.8)


def eagle(s):
    s.shadow(rx=40)
    brown, cream = "#8a5a3a", "#f3e6cc"
    s.P("M 64 70 Q 20 50 8 76 Q 30 74 44 86 Z", brown)
    s.P("M 64 70 Q 108 50 120 76 Q 98 74 84 86 Z", brown)
    s.E(64, 84, 22, 26, brown)
    s.E(64, 92, 13, 16, cream)
    for k in range(5):   # the Philippine eagle's shaggy crest
        a = math.radians(-150 + k * 30)
        b, c = a - 0.14, a + 0.14
        s.P("M %s %s L %s %s L %s %s Z" % (f(64 + 14 * math.cos(b)), f(42 + 14 * math.sin(b)),
                                           f(64 + 32 * math.cos(a)), f(42 + 32 * math.sin(a)),
                                           f(64 + 14 * math.cos(c)), f(42 + 14 * math.sin(c))), "#c9a56a")
    s.C(64, 46, 20, cream)
    s.P("M 70 50 Q 88 52 82 64 Q 78 58 70 58 Z", "#4d5a6b")
    s.eye(57, 44, 3.2)
    s.eye(71, 44, 3.2)
    s.stroke("M 56 110 L 54 118 M 72 110 L 74 118", "#f2b632", 3.4)


def _star_path(cx, cy, R, r):
    return "M " + " L ".join("%s %s" % (f(x), f(y)) for x, y in star_pts(cx, cy, R, r)) + " Z"


def parol(s):
    s.stroke("M 64 4 L 64 20", BARK, 2.4)
    s.P(_star_path(64, 60, 42, 20), "#e9801f")
    s.C(64, 60, 13, YEL)
    for dx in (-10, 0, 10):
        s.stroke("M %d 96 Q %d 108 %d 120" % (64 + dx, 64 + dx * 1.6, 64 + dx), "#e2574c" if dx else YEL, 3)


def shell(s):
    s.shadow(rx=32)
    s.stroke("M 20 30 Q 64 6 108 30", "#3f80aa", 2)
    s.C(20, 30, 4, "#74a6cb")
    s.C(108, 30, 4, "#74a6cb")
    s.P("M 64 104 L 22 60 Q 26 28 64 24 Q 102 28 106 60 Z", "#ffd9c4")
    for x in (34, 48, 64, 80, 94):
        s.stroke("M 64 102 L %d 34" % x, "#e8a98a", 2.6)
    s.P("M 52 104 L 64 116 L 76 104 Z", "#f2b49a")


def feather(s):
    s.P("M 96 14 Q 112 50 70 92 L 46 116 L 40 110 L 62 86 Q 74 34 96 14 Z", GOLD)
    s.stroke("M 92 22 Q 74 64 44 112", "#cc8a00", 2.6)
    for k in range(4):
        y = 40 + k * 14
        s.stroke("M %d %d L %d %d" % (86 - k * 6, y, 98 - k * 7, y + 6), "#ffe08a", 2)


def star_purple(s):
    s.shadow(rx=30)
    s.P(_star_path(64, 62, 48, 21), "#9b6fc4")
    s.face(64, 64, gap=16, eye=3.2)


def airplane(s):
    s.P("M 60 50 L 30 24 L 40 22 L 76 48 Z", "#4a7ea6")
    s.P("M 60 76 L 30 104 L 40 106 L 76 80 Z", "#4a7ea6")
    s.P("M 14 58 Q 10 64 14 70 L 100 70 Q 120 64 100 58 Z", "#e8eef3")
    s.P("M 16 60 L 8 44 L 18 44 L 30 60 Z", "#e2574c")
    for x in (44, 58, 72, 86):
        s.C(x, 63, 3.4, GLASS)


def balloon(s):
    s.stroke("M 64 92 Q 56 106 66 122", "#7d6857", 1.8)
    s.P("M 64 92 L 58 100 L 70 100 Z", "#e2574c")
    s.E(64, 54, 30, 38, "#e2574c")
    s.E(54, 40, 6, 10, "#f28a80", rot=-25, noline=True)


def blackboard(s):
    s.shadow(rx=46)
    s.R(30, 92, 6, 22, BARK, rx=2)
    s.R(92, 92, 6, 22, BARK, rx=2)
    s.R(14, 18, 100, 74, BARK, rx=6)
    s.R(20, 24, 88, 62, "#3f6b4e", rx=3)
    s.stroke("M 30 44 L 40 34 L 50 44 M 34 40 L 46 40", "#f6f1e3", 2.6)
    s.stroke("M 80 36 L 96 36 M 80 46 L 96 46 M 30 62 L 70 62", "#f6f1e3", 2.6)
    s.R(70, 88, 14, 4, "#ffffff", rx=2)


def bread(s):
    s.shadow(rx=44)
    s.P("M 16 92 L 16 60 Q 16 38 40 38 Q 52 26 64 38 Q 76 26 88 38 Q 112 38 112 60 L 112 92 "
        "Q 112 100 104 100 L 24 100 Q 16 100 16 92 Z", "#e0a25a")
    s.P("M 24 92 L 24 62 Q 24 46 42 46 L 86 46 Q 104 46 104 62 L 104 92 Z", "#fbe3b4")


def chair(s):
    s.shadow(rx=36)
    w = "#c98a52"
    s.R(36, 14, 10, 96, shade(w, 0.85), rx=3)
    s.R(82, 14, 10, 96, shade(w, 0.85), rx=3)
    s.R(36, 18, 56, 10, w, rx=3)
    s.R(36, 36, 56, 8, w, rx=3)
    s.R(34, 78, 8, 34, shade(w, 0.8), rx=2)
    s.R(86, 78, 8, 34, shade(w, 0.8), rx=2)
    s.R(30, 66, 68, 12, w, rx=3)


def coconut(s):
    s.shadow(rx=36)
    s.C(64, 66, 40, "#7a5232")
    s.C(64, 66, 30, "#fff7ea")
    s.C(64, 66, 22, "#f2e7d0")
    for x, y in ((54, 34), (64, 30), (74, 34)):
        s.C(x, y, 3, "#4d321f", noline=True)


def corn(s):
    s.shadow(rx=28)
    s.P("M 64 18 Q 90 30 86 74 Q 82 100 64 104 Q 46 100 42 74 Q 38 30 64 18 Z", "#ffd23f")
    for y in range(32, 100, 10):
        s.stroke("M 46 %d Q 64 %d 82 %d" % (y, y + 4, y), "#e8b21f", 2)
    s.P("M 64 116 Q 30 100 26 54 Q 48 78 62 100 Z", LEAF)
    s.P("M 64 116 Q 98 100 102 54 Q 80 78 66 100 Z", shade(LEAF, 0.85))


def cow(s):
    s.shadow(rx=44)
    _legs(s, (40, 52, 80, 92), "#e9e4dc")
    s.E(68, 76, 40, 22, "#ffffff")
    s.E(80, 70, 12, 9, "#4b3b33", noline=True)
    s.E(56, 86, 8, 6, "#4b3b33", noline=True)
    s.E(76, 96, 9, 5, "#ffb3c4")
    s.P("M 18 40 Q 14 30 22 30 L 24 42 Z", "#d9cbb4")
    s.P("M 46 40 Q 50 30 42 30 L 40 42 Z", "#d9cbb4")
    s.E(32, 56, 17, 16, "#ffffff")
    s.E(30, 66, 12, 8, "#ffc9d3")
    s.eye(26, 52, 3)
    s.eye(38, 52, 3)


def cup(s):
    s.shadow(rx=34)
    s.stroke("M 92 50 Q 112 52 108 70 Q 104 86 88 84", "#74a6cb", 6)
    s.P("M 26 38 L 98 38 L 92 100 Q 90 108 82 108 L 42 108 Q 34 108 32 100 Z", "#74a6cb")
    s.E(62, 38, 36, 7, "#8a5a3a")
    s.stroke("M 52 24 Q 46 16 52 8 M 68 26 Q 62 18 68 10", "#c4b7aa", 2.4)


def duck(s):
    s.shadow(rx=40)
    s.P("M 96 70 Q 116 60 112 82 Z", "#f2b632")
    s.E(68, 82, 38, 22, "#ffd23f")
    s.P("M 60 80 Q 76 70 92 82 Q 78 92 60 80 Z", "#f2c51f")
    s.C(42, 50, 18, "#ffd23f")
    s.P("M 24 50 Q 8 52 12 58 Q 18 62 28 58 Z", "#f39a2f")
    s.eye(42, 46, 3.2)
    s.blush(48, 56, 2.8)


def fire(s):
    s.shadow(rx=38)
    s.R(30, 104, 68, 8, "#8a5a3a", rx=4)
    s.P("M 64 12 Q 96 46 94 76 Q 92 104 64 106 Q 36 104 34 76 Q 34 56 48 42 Q 50 60 58 60 Q 52 34 64 12 Z", "#f05a3c")
    s.P("M 64 46 Q 82 66 80 84 Q 78 100 64 100 Q 50 100 48 84 Q 48 70 58 62 Q 60 74 66 74 Q 62 60 64 46 Z", YEL)


def flower(s):
    s.shadow(rx=28)
    s.stroke("M 64 66 Q 60 92 64 114", "#487f33", 4)
    s.P("M 64 98 Q 44 92 40 78 Q 56 80 64 98 Z", LEAF)
    for k in range(6):
        a = math.radians(k * 60)
        s.C(64 + 17 * math.cos(a), 48 + 17 * math.sin(a), 13, "#f59bb6")
    s.C(64, 48, 11, YEL)
    s.face(64, 47, gap=8, eye=2, mouth="smile", blush=False)


def glass(s):
    s.shadow(rx=28)
    s.P("M 34 20 L 94 20 L 86 108 Q 85 112 80 112 L 48 112 Q 43 112 42 108 Z", "#d9f0fa")
    s.P("M 37 50 L 91 50 L 86 106 Q 85 110 80 110 L 48 110 Q 43 110 42 106 Z", "#74b8e0")


def grass(s):
    s.shadow(rx=46)
    for k in range(9):
        x = 20 + k * 11
        h = 40 + (k * 37) % 30
        s.P("M %d 112 Q %d %d %d %d Q %d %d %d 112 Z" % (x - 6, x - 4, 112 - h // 2, x + (k % 3 - 1) * 6, 112 - h,
                                                         x + 2, 112 - h // 2, x + 6),
            LEAF if k % 2 else shade(LEAF, 0.85))


def ice(s):
    s.shadow(rx=38)
    s.P("M 30 50 L 64 32 L 98 50 L 98 90 L 64 108 L 30 90 Z", "#cfeefa")
    s.P("M 30 50 L 64 68 L 98 50 L 64 32 Z", "#eefaff")
    s.P("M 64 68 L 98 50 L 98 90 L 64 108 Z", "#a9dcf0")


def leaf(s):
    s.shadow(rx=30)
    s.P("M 20 104 Q 18 40 104 22 Q 102 96 20 104 Z", LEAF)
    s.stroke("M 22 102 Q 60 70 100 26", "#487f33", 3)
    for k in range(4):
        x = 40 + k * 14
        s.stroke("M %d %d L %d %d" % (x, 92 - k * 12, x - 6, 74 - k * 12), "#487f33", 2)


def mango(s):
    s.shadow(rx=36)
    s.stroke("M 70 24 Q 72 14 78 10", "#8a5a3a", 3)
    s.P("M 76 14 Q 98 4 104 20 Q 90 26 76 14 Z", LEAF)
    s.P("M 70 24 Q 108 34 104 78 Q 98 112 60 110 Q 22 104 26 70 Q 30 44 70 24 Z", "#ffc42e")
    s.face(62, 74, gap=16, eye=3)


def monkey(s):
    s.shadow(rx=34)
    c = "#a06a42"
    s.stroke("M 88 98 Q 116 96 110 66 Q 106 54 98 60", c, 5)
    s.E(64, 92, 24, 22, c)
    s.E(64, 96, 14, 14, "#e8c39e")
    for x in (34, 94):
        s.C(x, 46, 11, c)
        s.C(x, 46, 6, "#e8c39e", noline=True)
    s.C(64, 48, 26, c)
    s.P("M 44 52 Q 44 36 56 36 Q 64 42 72 36 Q 84 36 84 52 Q 84 70 64 70 Q 44 70 44 52 Z", "#e8c39e")
    s.face(64, 50, gap=16, eye=3.2, mouth="smile")


def notebook(s):
    s.shadow(rx=40)
    s.R(30, 14, 70, 96, "#e2574c", rx=6)
    s.R(38, 18, 58, 88, "#fffaf0", rx=3)
    for y in range(34, 102, 12):
        s.stroke("M 46 %d L 90 %d" % (y, y), "#a9d3ea", 2)
    for y in range(24, 104, 14):
        s.C(32, y, 3.4, "#c4c4c4")


def pig(s):
    s.shadow(rx=42)
    c = "#ffb3c4"
    _legs(s, (42, 54, 78, 90), shade(c, 0.9), h=20)
    s.E(66, 78, 38, 24, c)
    s.stroke("M 104 74 Q 114 70 110 62 Q 104 60 108 68", shade(c, 0.85), 3)
    s.P("M 22 46 L 18 30 L 32 40 Z", shade(c, 0.85))
    s.P("M 46 44 L 52 28 L 54 44 Z", shade(c, 0.85))
    s.C(36, 60, 20, c)
    s.E(32, 68, 10, 7, "#ff8fa8")
    s.C(29, 68, 1.8, "#c15a74", noline=True)
    s.C(35, 68, 1.8, "#c15a74", noline=True)
    s.eye(28, 56, 3)
    s.eye(42, 56, 3)


def pumpkin(s):
    s.shadow(rx=46)
    s.stroke("M 64 36 Q 62 24 70 18", "#6a4b2a", 5)
    s.P("M 68 26 Q 84 16 90 28 Q 78 32 68 26 Z", LEAF)
    s.E(40, 70, 24, 32, "#f08a2c")
    s.E(88, 70, 24, 32, "#f08a2c")
    s.E(64, 70, 26, 36, "#f7a03c")
    s.face(64, 70, gap=18, eye=3.2)


def shoes(s):
    s.shadow(rx=48)
    for dx, c in ((-24, "#4a7ea6"), (24, "#74a6cb")):
        x = 64 + dx
        s.P("M %d 104 L %d 62 Q %d 52 %d 52 L %d 52 Q %d 70 %d 80 Q %d 86 %d 104 Z" % (
            x - 20, x - 20, x - 20, x - 10, x + 2, x + 4, x + 16, x + 24, x + 24), c)
        s.R(x - 22, 100, 48, 8, "#ffffff", rx=4)
        s.stroke("M %d 64 L %d 70 M %d 72 L %d 78" % (x - 8, x + 2, x - 6, x + 6), "#ffffff", 2)


def table(s):
    s.shadow(rx=50)
    w = "#c98a52"
    s.R(20, 54, 10, 58, shade(w, 0.8), rx=3)
    s.R(98, 54, 10, 58, shade(w, 0.8), rx=3)
    s.R(30, 54, 68, 6, shade(w, 0.9), rx=2)
    s.R(14, 40, 100, 14, w, rx=4)


def tomato(s):
    s.shadow(rx=38)
    s.E(64, 72, 40, 34, "#e2574c")
    s.E(48, 58, 10, 6, "#f28a80", rot=-25, noline=True)
    for k in range(5):
        a = math.radians(-90 + k * 72)
        s.P("M 64 40 L %s %s L %s %s Z" % (f(64 + 16 * math.cos(a - 0.3)), f(40 + 10 * math.sin(a - 0.3)),
                                           f(64 + 16 * math.cos(a + 0.3)), f(40 + 10 * math.sin(a + 0.3))), LEAF)
    s.face(64, 74, gap=18, eye=3.2)


def umbrella(s):
    s.stroke("M 64 50 L 64 104 Q 64 116 52 114", "#6b4f3a", 4)
    s.P("M 12 64 Q 14 22 64 18 Q 114 22 116 64 Q 103 56 90 64 Q 77 56 64 64 Q 51 56 38 64 Q 25 56 12 64 Z", "#e2574c")
    s.P("M 38 64 Q 40 30 64 18 Q 52 40 51 60 Z", "#f28a80")
    s.P("M 90 64 Q 88 30 64 18 Q 76 40 77 60 Z", "#f28a80")


def water(s):
    s.shadow(rx=30)
    s.P("M 64 14 Q 98 60 98 80 Q 98 112 64 112 Q 30 112 30 80 Q 30 60 64 14 Z", "#5db8d2")
    s.E(50, 78, 6, 12, "#a8e0ef", rot=-15, noline=True)
    s.face(66, 84, gap=16, eye=3)


def watermelon(s):
    s.shadow(rx=46)
    s.P("M 12 50 Q 64 130 116 50 Z", "#3f8a3a")
    s.P("M 18 50 Q 64 120 110 50 Z", "#f2f7e6")
    s.P("M 22 50 Q 64 114 106 50 Z", "#f0596a")
    for x, y in ((44, 62), (58, 74), (72, 74), (86, 62), (64, 60)):
        s.E(x, y, 2.4, 3.6, "#3a2a1f", noline=True)



def magnifier(s):
    """Story Detective: a round magnifying glass."""
    s.shadow(rx=34)
    s.P("M 74 74 L 106 106 Q 110 112 104 114 Q 100 116 96 110 L 66 80 Z", "#8a5a3a")
    s.C(54, 54, 34, "#e9801f")
    s.C(54, 54, 26, GLASS)
    s.E(44, 42, 8, 5, "#ffffff", rot=-35, noline=True)


def basket(s):
    """Sound Baskets: a woven bayong with a letter tag."""
    s.shadow(rx=40)
    s.stroke("M 34 52 Q 64 6 94 52", "#845837", 6)
    s.P("M 20 52 L 108 52 L 96 112 L 32 112 Z", BARK)
    for y in (66, 80, 94):
        s.stroke("M 26 %d L 102 %d" % (y, y), "#845837", 3)
    s.R(48, 62, 32, 28, "#fffef4", rx=6)
    s.stroke("M 58 84 L 58 68 M 58 76 Q 70 68 70 80 Q 70 86 58 84", "#3a2a1f", 3)


def piko(s):
    """Piko: chalk squares of hopscotch with a pamato stone."""
    s.shadow(rx=50)
    s.R(14, 18, 100, 100, "#d9b77e", rx=18)   # the packed earth of the yard
    for x, y in ((48, 86), (48, 60), (28, 34), (68, 34)):
        s.R(x, y, 32, 24, "#ffffff", rx=3)
    s.E(64, 69, 10, 7, "#8d8a86")
    s.E(60, 66, 4, 2, "#b9b5b0", noline=True)


ICONS_MORE = {
    "nanay": (nanay, "People", "Nanay"), "teacher": (teacher, "People", "Teacher"),
    "doctor": (doctor, "People", "Doctor"), "farmer": (farmer, "People", "Farmer"),
    "firefly": (firefly, "Story", "Kidlap the firefly"), "tarsier": (tarsier, "Story", "Silip the tarsier"),
    "carabao": (carabao, "Animals", "Carabao"), "turtle": (turtle, "Story", "Pawi the sea turtle"),
    "eagle": (eagle, "Story", "Haribon the eagle"), "parol": (parol, "Story", "Parol"),
    "shell": (shell, "Story", "Shell necklace"), "feather": (feather, "Story", "Golden feather"),
    "star_purple": (star_purple, "Story", "Purple star"),
    "airplane": (airplane, "Things", "Airplane"), "balloon": (balloon, "Things", "Balloon"),
    "blackboard": (blackboard, "Things", "Blackboard"), "bread": (bread, "Food", "Bread"),
    "chair": (chair, "Things", "Chair"), "coconut": (coconut, "Food", "Coconut"), "corn": (corn, "Food", "Corn"),
    "cow": (cow, "Animals", "Cow"), "cup": (cup, "Things", "Cup"), "duck": (duck, "Animals", "Duck"),
    "fire": (fire, "Sky and nature", "Fire"), "flower": (flower, "Sky and nature", "Flower"),
    "glass": (glass, "Things", "Glass"), "grass": (grass, "Sky and nature", "Grass"),
    "ice": (ice, "Sky and nature", "Ice"), "leaf": (leaf, "Sky and nature", "Leaf"),
    "mango": (mango, "Food", "Mango"), "monkey": (monkey, "Animals", "Monkey"),
    "notebook": (notebook, "Things", "Notebook"), "pig": (pig, "Animals", "Pig"),
    "pumpkin": (pumpkin, "Food", "Pumpkin"), "shoes": (shoes, "Things", "Shoes"),
    "table": (table, "Things", "Table"), "tomato": (tomato, "Food", "Tomato"),
    "umbrella": (umbrella, "Things", "Umbrella"), "water": (water, "Sky and nature", "Water"),
    "watermelon": (watermelon, "Food", "Watermelon"),
    "magnifier": (magnifier, "Things", "Magnifying glass"), "basket": (basket, "Things", "Basket"),
    "piko": (piko, "Things", "Piko"),
}
