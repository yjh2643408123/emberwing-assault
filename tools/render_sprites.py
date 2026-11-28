#!/usr/bin/env python3
"""Original procedural sprites for 烬翼突击 / Emberwing Assault.

Every ship, pickup, cloud and icon is drawn here. Nothing is copied from
another game. Supersampled so the silhouettes stay crisp on a phone.
"""

from __future__ import annotations

import math
import random
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets" / "sprites"
FONT = ROOT / "assets" / "fonts" / "DroidSansFallbackFull.ttf"
SS = 4


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(len(a)))


def clamp(v, lo=0, hi=255):
    return max(lo, min(hi, int(v)))


class Canvas:
    def __init__(self, w, h, ss=SS):
        self.w, self.h, self.ss = w, h, ss
        self.W, self.H = w * ss, h * ss
        self.body = Image.new("RGBA", (self.W, self.H), (0, 0, 0, 0))
        self.glow = Image.new("RGBA", (self.W, self.H), (0, 0, 0, 0))
        self.bd = ImageDraw.Draw(self.body)
        self.gd = ImageDraw.Draw(self.glow)

    def _xy(self, pts):
        s = self.ss
        return [(p[0] * s, p[1] * s) for p in pts]

    def _box(self, cx, cy, w, h):
        s = self.ss
        return [cx * s - w * s / 2, cy * s - h * s / 2, cx * s + w * s / 2, cy * s + h * s / 2]

    def poly(self, pts, fill, layer="body"):
        d = self.bd if layer == "body" else self.gd
        d.polygon(self._xy(pts), fill=fill)

    def grad_poly(self, pts, top, bot):
        mask = Image.new("L", (self.W, self.H), 0)
        ImageDraw.Draw(mask).polygon(self._xy(pts), fill=255)
        ys = [p[1] for p in pts]
        y0, y1 = min(ys), max(ys)
        if y1 <= y0:
            y1 = y0 + 1
        grad = Image.new("RGBA", (self.W, self.H), (0, 0, 0, 0))
        px = grad.load()
        for y in range(self.H):
            t = (y / self.ss - y0) / (y1 - y0)
            t = 0 if t < 0 else 1 if t > 1 else t
            # Slight top-left light.
            col = lerp(top, bot, t)
            for x in range(self.W):
                diag = (x / self.W) * 0.18 + (y / self.H) * 0.08
                c = tuple(clamp(col[i] * (1.08 - diag)) for i in range(3)) + (col[3],)
                px[x, y] = c
        painted = Image.new("RGBA", (self.W, self.H), (0, 0, 0, 0))
        painted.paste(grad, mask=mask)
        self.body = Image.alpha_composite(self.body, painted)
        self.bd = ImageDraw.Draw(self.body)

    def line(self, a, b, fill, width=2, layer="body"):
        d = self.bd if layer == "body" else self.gd
        s = self.ss
        d.line([(a[0] * s, a[1] * s), (b[0] * s, b[1] * s)], fill=fill, width=max(1, int(width * s)))

    def ellipse(self, cx, cy, w, h, fill, layer="body"):
        d = self.bd if layer == "body" else self.gd
        d.ellipse(self._box(cx, cy, w, h), fill=fill)

    def rect(self, cx, cy, w, h, fill, layer="body"):
        d = self.bd if layer == "body" else self.gd
        d.rectangle(self._box(cx, cy, w, h), fill=fill)

    def highlight(self, cx, cy, r, alpha=70):
        overlay = Image.new("RGBA", (self.W, self.H), (0, 0, 0, 0))
        d = ImageDraw.Draw(overlay)
        d.ellipse(self._box(cx, cy, r * 2, r * 1.4), fill=(255, 255, 255, alpha))
        overlay = overlay.filter(ImageFilter.GaussianBlur(radius=self.ss * 2))
        hull = self.body.getchannel("A")
        a = overlay.getchannel("A")
        a = ImageChops.multiply(a, hull)
        overlay.putalpha(a)
        self.body = Image.alpha_composite(self.body, overlay)
        self.bd = ImageDraw.Draw(self.body)

    def finish(self, rim=(190, 230, 255, 210)):
        blur = self.glow.filter(ImageFilter.GaussianBlur(radius=max(1, int(self.ss * 2.2))))
        alpha = self.body.getchannel("A")
        size = 7 if self.ss >= 4 else 5
        rim_a = alpha.filter(ImageFilter.MaxFilter(size))
        rim_img = Image.new("RGBA", (self.W, self.H), rim)
        rim_img.putalpha(rim_a)
        out = Image.alpha_composite(blur, rim_img)
        out = Image.alpha_composite(out, self.body)
        out = out.resize((self.w, self.h), Image.Resampling.LANCZOS)
        return out


def mirror(right_pts):
    """Right-side outline from nose to center tail, including both center points."""
    left = [(right_pts[0][0] * 2 - x, y) for x, y in reversed(right_pts[1:-1])]
    return right_pts + left


def engine(c: Canvas, x, y, r, core, halo):
    c.ellipse(x, y, r * 3.1, r * 3.4, halo, "glow")
    c.ellipse(x, y, r * 1.7, r * 1.9, (12, 10, 16, 255))
    c.ellipse(x, y + r * 0.05, r * 0.95, r * 1.05, core)
    c.ellipse(x, y - r * 0.08, r * 0.38, r * 0.38, (255, 255, 245, 240))


def panel(c: Canvas, a, b, col, w=1.4):
    c.line(a, b, col, w)


def save(img: Image.Image, name: str):
    path = OUT / name
    img.save(path, "PNG")
    print(name, img.size)


def player():
    c = Canvas(220, 270)
    hull = mirror([
        (110, 12),
        (124, 36),
        (130, 58),
        (168, 74),
        (128, 86),
        (138, 112),
        (204, 176),
        (176, 198),
        (132, 178),
        (124, 206),
        (146, 248),
        (118, 236),
        (110, 214),
    ])
    c.grad_poly(hull, (168, 206, 232, 255), (22, 40, 72, 255))
    inner = mirror([
        (110, 34),
        (120, 62),
        (116, 96),
        (150, 150),
        (128, 168),
        (116, 150),
        (110, 196),
    ])
    c.grad_poly(inner, (70, 104, 148, 255), (14, 26, 48, 255))
    # Canard accent.
    c.poly([(168, 74), (130, 58), (128, 86), (150, 92)], (255, 122, 54, 255))
    c.poly([(52, 74), (90, 58), (92, 86), (70, 92)], (255, 122, 54, 255))
    # Wing energy canals.
    c.line((138, 112), (190, 176), (255, 176, 90, 230), 3)
    c.line((82, 112), (30, 176), (255, 176, 90, 230), 3)
    c.line((124, 70), (110, 150), (120, 220, 255, 180), 2)
    c.line((96, 70), (110, 150), (120, 220, 255, 180), 2)
    # Nose cannon.
    c.poly([(110, 8), (116, 28), (104, 28)], (230, 244, 255, 255))
    c.ellipse(110, 78, 22, 36, (150, 236, 255, 230))
    c.ellipse(106, 70, 8, 12, (230, 255, 255, 200))
    c.highlight(86, 70, 46, 80)
    engine(c, 96, 228, 11, (255, 168, 70, 255), (255, 120, 40, 180))
    engine(c, 124, 228, 11, (255, 168, 70, 255), (255, 120, 40, 180))
    c.ellipse(110, 18, 8, 8, (180, 245, 255, 255), "glow")
    c.ellipse(24, 176, 8, 8, (255, 150, 70, 255), "glow")
    c.ellipse(196, 176, 8, 8, (255, 150, 70, 255), "glow")
    # Wingtip lights.
    c.ellipse(24, 176, 5, 5, (255, 230, 190, 255))
    c.ellipse(196, 176, 5, 5, (255, 230, 190, 255))
    save(c.finish(), "player.png")


def drone():
    c = Canvas(96, 96)
    hull = [(48, 14), (78, 48), (48, 82), (18, 48)]
    c.grad_poly(hull, (170, 220, 240, 255), (28, 54, 92, 255))
    c.poly([(48, 28), (64, 48), (48, 68), (32, 48)], (80, 220, 255, 230))
    c.ellipse(48, 48, 14, 14, (230, 255, 255, 255))
    engine(c, 48, 74, 6, (255, 170, 80, 255), (255, 130, 50, 160))
    c.ellipse(48, 48, 28, 28, (80, 210, 255, 90), "glow")
    save(c.finish(), "drone.png")


def scout():
    # Nose at bottom.
    c = Canvas(120, 130)
    hull = mirror_x(60, [
        (60, 112),
        (86, 78),
        (74, 36),
        (60, 18),
    ])
    c.grad_poly(hull, (92, 48, 120, 255), (36, 16, 52, 255))
    c.poly([(60, 96), (74, 70), (60, 48), (46, 70)], (210, 120, 255, 230))
    c.ellipse(60, 64, 14, 20, (255, 210, 255, 230))
    engine(c, 50, 30, 6, (255, 120, 210, 255), (180, 60, 255, 150))
    engine(c, 70, 30, 6, (255, 120, 210, 255), (180, 60, 255, 150))
    c.line((60, 100), (60, 40), (255, 180, 255, 180), 2)
    save(c.finish((230, 180, 255, 200)), "scout.png")


def dart():
    c = Canvas(180, 110)
    hull = [
        (90, 96),
        (150, 58),
        (168, 28),
        (120, 40),
        (96, 22),
        (84, 22),
        (60, 40),
        (12, 28),
        (30, 58),
    ]
    c.grad_poly(hull, (226, 232, 240, 255), (70, 78, 96, 255))
    c.poly([(90, 84), (132, 52), (90, 40), (48, 52)], (40, 48, 64, 255))
    c.line((30, 50), (150, 50), (220, 50, 70, 230), 3)
    c.ellipse(90, 58, 16, 22, (255, 90, 90, 230))
    c.ellipse(86, 54, 6, 8, (255, 230, 230, 220))
    engine(c, 74, 28, 5, (255, 140, 90, 255), (255, 80, 60, 140))
    engine(c, 106, 28, 5, (255, 140, 90, 255), (255, 80, 60, 140))
    save(c.finish((255, 220, 220, 200)), "dart.png")


def gunship():
    c = Canvas(210, 200)
    hull = mirror_x(105, [
        (105, 178),
        (150, 150),
        (168, 96),
        (150, 40),
        (120, 22),
        (105, 16),
    ])
    c.grad_poly(hull, (150, 140, 96, 255), (42, 48, 32, 255))
    c.poly([(105, 150), (140, 120), (140, 70), (105, 48), (70, 70), (70, 120)], (28, 34, 24, 255))
    c.rect(105, 100, 18, 70, (255, 186, 70, 230))
    c.ellipse(105, 118, 22, 28, (255, 220, 140, 240))
    # Side pods.
    c.grad_poly([(168, 96), (196, 110), (188, 150), (150, 140)], (120, 110, 70, 255), (40, 36, 24, 255))
    c.grad_poly([(42, 96), (14, 110), (22, 150), (60, 140)], (120, 110, 70, 255), (40, 36, 24, 255))
    engine(c, 78, 36, 8, (255, 190, 80, 255), (255, 140, 40, 150))
    engine(c, 105, 30, 9, (255, 190, 80, 255), (255, 140, 40, 160))
    engine(c, 132, 36, 8, (255, 190, 80, 255), (255, 140, 40, 150))
    c.line((105, 160), (105, 50), (255, 220, 150, 160), 2)
    save(c.finish((255, 220, 160, 200)), "gunship.png")


def sting():
    c = Canvas(90, 150)
    hull = mirror_x(45, [
        (45, 138),
        (72, 100),
        (54, 36),
        (45, 10),
    ])
    c.grad_poly(hull, (255, 214, 80, 255), (40, 32, 18, 255))
    c.poly([(45, 120), (56, 80), (45, 40), (34, 80)], (20, 16, 12, 255))
    for y in (50, 70, 90, 110):
        c.line((34, y), (56, y + 8), (20, 16, 12, 255), 3)
    c.ellipse(45, 78, 10, 16, (255, 80, 40, 255))
    engine(c, 45, 22, 6, (255, 200, 80, 255), (255, 140, 40, 150))
    save(c.finish((255, 220, 140, 210)), "sting.png")


def turret():
    c = Canvas(150, 150)
    pts = []
    for i in range(8):
        a = math.tau * i / 8 + math.pi / 8
        pts.append((75 + math.cos(a) * 58, 75 + math.sin(a) * 58))
    c.grad_poly(pts, (180, 190, 205, 255), (40, 48, 64, 255))
    c.ellipse(75, 75, 62, 62, (20, 26, 38, 255))
    c.ellipse(75, 75, 34, 34, (255, 70, 80, 255))
    c.ellipse(75, 75, 14, 14, (255, 230, 220, 255))
    # Barrel points down.
    c.grad_poly([(64, 88), (86, 88), (82, 142), (68, 142)], (160, 170, 185, 255), (50, 56, 70, 255))
    c.ellipse(75, 75, 78, 78, (255, 80, 90, 80), "glow")
    save(c.finish((220, 230, 240, 210)), "turret.png")


def elite():
    c = Canvas(300, 210)
    hull = mirror_x(150, [
        (150, 186),
        (196, 160),
        (250, 120),
        (236, 70),
        (180, 36),
        (150, 22),
    ])
    c.grad_poly(hull, (120, 210, 190, 255), (16, 48, 52, 255))
    c.poly([(150, 160), (210, 120), (190, 70), (150, 52), (110, 70), (90, 120)], (8, 24, 30, 255))
    c.line((70, 110), (230, 110), (232, 196, 90, 230), 4)
    c.line((150, 170), (150, 40), (140, 255, 220, 180), 2)
    c.ellipse(150, 108, 28, 36, (255, 236, 170, 240))
    c.ellipse(142, 100, 10, 12, (255, 255, 240, 220))
    for x in (96, 150, 204):
        engine(c, x, 40, 9, (120, 255, 210, 255), (40, 220, 180, 150))
    c.ellipse(28, 112, 10, 10, (255, 210, 90, 255))
    c.ellipse(272, 112, 10, 10, (255, 210, 90, 255))
    save(c.finish((190, 255, 230, 210)), "elite.png")


def boss_eclipse():
    c = Canvas(520, 360, ss=3)
    hull = mirror_x(260, [
        (260, 300),
        (330, 270),
        (430, 210),
        (490, 150),
        (450, 90),
        (340, 50),
        (260, 28),
    ])
    c.grad_poly(hull, (120, 48, 58, 255), (22, 10, 16, 255))
    # Armor plates.
    c.grad_poly(mirror_x(260, [
        (260, 250),
        (300, 220),
        (390, 170),
        (360, 100),
        (260, 70),
    ]), (70, 28, 36, 255), (16, 8, 12, 255))
    # Magma cracks.
    c.line((260, 260), (300, 160), (255, 110, 40, 240), 4)
    c.line((300, 160), (250, 90), (255, 170, 60, 230), 3)
    c.line((300, 160), (360, 140), (255, 90, 30, 220), 3)
    c.line((220, 160), (160, 140), (255, 90, 30, 220), 3)
    c.ellipse(260, 168, 54, 54, (40, 10, 12, 255))
    c.ellipse(260, 168, 30, 30, (255, 90, 30, 255))
    c.ellipse(260, 168, 12, 12, (255, 240, 200, 255))
    c.ellipse(260, 168, 90, 90, (255, 80, 20, 110), "glow")
    # Wing cannons.
    c.rect(70, 150, 36, 16, (40, 18, 22, 255))
    c.rect(450, 150, 36, 16, (40, 18, 22, 255))
    c.ellipse(48, 150, 14, 14, (255, 70, 50, 255))
    c.ellipse(472, 150, 14, 14, (255, 70, 50, 255))
    for x in (150, 210, 310, 370):
        engine(c, x, 58, 12, (255, 120, 50, 255), (255, 60, 20, 160))
    c.line((120, 200), (400, 200), (255, 80, 50, 140), 2)
    save(c.finish((255, 170, 140, 210)), "boss_eclipse.png")


def boss_wreck():
    c = Canvas(480, 340, ss=3)
    hull = [
        (240, 292),
        (360, 250),
        (450, 180),
        (420, 80),
        (300, 40),
        (240, 24),
        (150, 48),
        (40, 120),
        (70, 210),
        (140, 260),
    ]
    c.grad_poly(hull, (150, 196, 230, 255), (16, 28, 58, 255))
    c.poly([(240, 240), (340, 190), (300, 90), (180, 90), (140, 190)], (10, 18, 40, 255))
    # Asymmetric spar.
    c.grad_poly([(40, 120), (110, 100), (90, 160), (30, 170)], (90, 140, 190, 255), (20, 30, 60, 255))
    c.line((70, 140), (240, 150), (140, 220, 255, 200), 3)
    c.line((240, 250), (240, 50), (180, 240, 255, 180), 3)
    c.ellipse(240, 156, 48, 48, (8, 16, 36, 255))
    c.ellipse(240, 156, 26, 26, (90, 190, 255, 255))
    c.ellipse(240, 156, 10, 10, (230, 250, 255, 255))
    c.ellipse(240, 156, 80, 80, (80, 170, 255, 100), "glow")
    for x, y in ((160, 56), (240, 44), (320, 56), (200, 78)):
        engine(c, x, y, 10, (150, 220, 255, 255), (60, 140, 255, 150))
    c.ellipse(48, 140, 12, 12, (180, 240, 255, 255))
    c.ellipse(430, 170, 12, 12, (180, 240, 255, 255))
    save(c.finish((190, 230, 255, 210)), "boss_wreck.png")


def mirror_x(cx, right_including_center):
    left = []
    for x, y in reversed(right_including_center[1:-1]):
        left.append((cx - (x - cx), y))
    return right_including_center + left


def pickup(kind):
    c = Canvas(96, 96)
    if kind == "weapon":
        c.ellipse(48, 48, 70, 70, (40, 180, 255, 80), "glow")
        pts = [(48, 10), (84, 48), (48, 86), (12, 48)]
        c.grad_poly(pts, (190, 250, 255, 255), (20, 90, 160, 255))
        c.poly([(48, 28), (66, 48), (48, 68), (30, 48)], (255, 170, 70, 255))
    elif kind == "shield":
        c.ellipse(48, 48, 78, 78, (80, 200, 255, 70), "glow")
        c.ellipse(48, 48, 64, 64, (150, 230, 255, 230))
        c.ellipse(48, 48, 46, 46, (20, 60, 100, 180))
        c.ellipse(48, 40, 18, 10, (230, 255, 255, 200))
    elif kind == "bomb":
        c.ellipse(48, 48, 80, 80, (255, 120, 40, 90), "glow")
        c.ellipse(48, 48, 58, 58, (255, 120, 50, 255))
        c.ellipse(48, 48, 34, 34, (255, 220, 140, 255))
        c.ellipse(48, 48, 14, 14, (255, 255, 240, 255))
    elif kind == "life":
        c.ellipse(48, 48, 74, 74, (255, 80, 110, 80), "glow")
        c.ellipse(36, 42, 28, 28, (255, 90, 120, 255))
        c.ellipse(60, 42, 28, 28, (255, 90, 120, 255))
        c.poly([(22, 50), (48, 82), (74, 50), (60, 46), (48, 58), (36, 46)], (255, 140, 160, 255))
    else:
        c.ellipse(48, 48, 70, 70, (255, 200, 80, 80), "glow")
        pts = []
        for i in range(10):
            a = -math.pi / 2 + math.tau * i / 10
            rad = 40 if i % 2 == 0 else 18
            pts.append((48 + math.cos(a) * rad, 48 + math.sin(a) * rad))
        c.grad_poly(pts, (255, 236, 170, 255), (200, 120, 30, 255))
    save(c.finish(), f"pickup_{kind}.png")


def clouds():
    rng = random.Random(11)
    for name, tint, blobs in (
        ("cloud_a.png", (255, 236, 228), 7),
        ("cloud_b.png", (214, 228, 242), 5),
        ("cloud_c.png", (255, 214, 190), 6),
    ):
        im = Image.new("RGBA", (640, 360), (0, 0, 0, 0))
        d = ImageDraw.Draw(im)
        for _ in range(blobs):
            w = rng.randint(140, 320)
            h = rng.randint(50, 120)
            x = rng.randint(0, 500)
            y = rng.randint(40, 220)
            a = rng.randint(50, 110)
            d.ellipse([x, y, x + w, y + h], fill=tint + (a,))
        im = im.filter(ImageFilter.GaussianBlur(radius=10))
        im.save(OUT / name, "PNG")
        print(name)


def city_lights():
    rng = random.Random(19)
    w, h = 720, 980
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = im.load()
    for _ in range(90):
        x = rng.randint(8, w - 40)
        y = rng.randint(8, h - 60)
        bw = rng.randint(16, 78)
        bh = rng.randint(24, 120)
        for wy in range(y, min(h - 1, y + bh), 4):
            for wx in range(x, min(w - 1, x + bw), 3):
                if rng.random() < 0.42:
                    continue
                if rng.random() < 0.18:
                    col = (150, 220, 255, rng.randint(150, 255))
                else:
                    col = (255, rng.randint(170, 210), rng.randint(90, 140), rng.randint(160, 255))
                px[wx, wy] = col
                if wx + 1 < w:
                    px[wx + 1, wy] = col
    d = ImageDraw.Draw(im)
    for i in range(8):
        y = 40 + i * 120
        d.line([(0, y), (w, y + 30)], fill=(80, 180, 255, 50), width=2)
    # A brighter canal.
    d.line([(80, 0), (180, h)], fill=(90, 210, 255, 40), width=6)
    im = im.filter(ImageFilter.GaussianBlur(radius=0.6))
    im.save(OUT / "city_lights.png", "PNG")
    print("city_lights")


def debris():
    rng = random.Random(3)
    for i, name in enumerate(("debris_a.png", "debris_b.png", "debris_c.png")):
        c = Canvas(160, 120)
        pts = []
        n = 7 + i
        for k in range(n):
            a = math.tau * k / n
            rad = 40 + (rng.random() * 22)
            pts.append((80 + math.cos(a) * rad, 60 + math.sin(a) * rad * 0.8))
        c.grad_poly(pts, (150, 160, 175, 255), (30, 34, 48, 255))
        c.line(pts[0], pts[n // 2], (20, 24, 34, 200), 2)
        c.line(pts[1], pts[n // 3], (20, 24, 34, 180), 2)
        c.ellipse(70, 50, 8, 8, (190, 220, 255, 180))
        save(c.finish((200, 210, 230, 180)), name)


def icon_and_logo():
    # App icon.
    im = Image.new("RGBA", (512, 512), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.ellipse([16, 16, 496, 496], fill=(8, 16, 32, 255))
    d.ellipse([16, 16, 496, 496], outline=(120, 220, 255, 255), width=18)
    # Wing chevron.
    wing = [(256, 86), (400, 300), (330, 300), (256, 190), (182, 300), (112, 300)]
    d.polygon(wing, fill=(255, 122, 48, 255))
    d.polygon([(256, 150), (320, 280), (256, 230), (192, 280)], fill=(255, 214, 140, 255))
    d.ellipse([228, 300, 284, 390], fill=(90, 220, 255, 255))
    im.save(OUT / "icon.png", "PNG")
    im.resize((192, 192), Image.Resampling.LANCZOS).save(OUT / "icon_192.png", "PNG")
    # Adaptive foreground: wing on transparent, padded.
    fg = Image.new("RGBA", (432, 432), (0, 0, 0, 0))
    icon_small = im.resize((280, 280), Image.Resampling.LANCZOS)
    fg.paste(icon_small, (76, 76), icon_small)
    fg.save(OUT / "icon_fg.png", "PNG")
    print("icons")

    # Title logo.
    font_cn = ImageFont.truetype(str(FONT), 132)
    latin = ROOT / "assets" / "fonts" / "NotoSans-Bold.ttf"
    font_en = ImageFont.truetype(str(latin if latin.exists() else FONT), 40)
    W, H = 980, 420
    mask = Image.new("L", (W, H), 0)
    md = ImageDraw.Draw(mask)
    cn = "烬翼突击"
    en = "EMBERWING ASSAULT"
    cn_w = text_width(cn, font_cn, 18)
    en_w = text_width(en, font_en, 6)
    draw_spaced(md, cn, font_cn, (W - cn_w) / 2, 70, 255, 18)
    draw_spaced(md, en, font_en, (W - en_w) / 2, 250, 255, 6)
    grad = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    gp = grad.load()
    for y in range(H):
        t = y / H
        col = lerp((255, 244, 220, 255), (255, 122, 48, 255), max(0, (t - 0.15) / 0.7))
        if y > 240:
            col = lerp((190, 236, 255, 255), (90, 170, 210, 255), (y - 240) / 160)
        for x in range(W):
            gp[x, y] = col
    colored = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    colored.paste(grad, mask=mask)
    glow = colored.filter(ImageFilter.GaussianBlur(radius=10))
    # Tint glow ember.
    logo = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    logo = Image.alpha_composite(logo, glow)
    logo = Image.alpha_composite(logo, colored)
    logo.save(OUT / "logo.png", "PNG")
    print("logo")


def text_width(text, font, spacing):
    w = 0
    for i, ch in enumerate(text):
        b = font.getbbox(ch)
        w += b[2] - b[0]
        if i != len(text) - 1:
            w += spacing
    return w


def draw_spaced(draw, text, font, x, y, fill, spacing):
    cx = x
    for ch in text:
        draw.text((cx, y), ch, font=font, fill=fill)
        b = font.getbbox(ch)
        cx += (b[2] - b[0]) + spacing


def bolts():
    # Player bolt.
    im = Image.new("RGBA", (24, 64), (0, 0, 0, 0))
    px = im.load()
    for y in range(64):
        for x in range(24):
            dx = (x - 11.5) / 11.5
            dy = (y - 32) / 32
            core = math.exp(-((dx * 2.4) ** 2) * 3.2) * math.exp(-(dy * 0.4) ** 2)
            a = clamp(core * 255)
            if a:
                px[x, y] = (255, 255, 255, a)
    im.save(OUT / "bolt.png", "PNG")
    # Enemy orb.
    im = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
    px = im.load()
    for y in range(48):
        for x in range(48):
            d = math.hypot(x - 23.5, y - 23.5) / 23.5
            a = clamp((1 - d) ** 1.6 * 255) if d < 1 else 0
            if a:
                px[x, y] = (255, 255, 255, a)
    im.save(OUT / "orb.png", "PNG")
    # Soft ring for shockwave base (shader does the animation; this is a fallback dot).
    im.save(OUT / "glow.png", "PNG")
    print("bolts")


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    player()
    drone()
    scout()
    dart()
    gunship()
    sting()
    turret()
    elite()
    boss_eclipse()
    boss_wreck()
    for k in ("weapon", "shield", "bomb", "score", "life"):
        pickup(k)
    clouds()
    city_lights()
    debris()
    icon_and_logo()
    bolts()
    # Contact sheet for review.
    names = [
        "player.png", "drone.png", "scout.png", "dart.png", "gunship.png",
        "sting.png", "turret.png", "elite.png", "boss_eclipse.png", "boss_wreck.png",
        "pickup_weapon.png", "pickup_shield.png", "pickup_bomb.png", "pickup_score.png",
        "logo.png", "icon.png",
    ]
    thumbs = []
    for n in names:
        im = Image.open(OUT / n).convert("RGBA")
        im.thumbnail((280, 220))
        bg = Image.new("RGBA", (300, 240), (8, 12, 22, 255))
        bg.paste(im, ((300 - im.width) // 2, (240 - im.height) // 2), im)
        thumbs.append(bg)
    cols = 4
    rows = math.ceil(len(thumbs) / cols)
    sheet = Image.new("RGBA", (cols * 300, rows * 240), (6, 8, 14, 255))
    for i, th in enumerate(thumbs):
        sheet.paste(th, ((i % cols) * 300, (i // cols) * 240))
    sheet.save("/tmp/sprite_sheet.png", "PNG")
    print("sheet", sheet.size)


if __name__ == "__main__":
    main()
