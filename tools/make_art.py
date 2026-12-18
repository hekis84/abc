import math, random, sys, os
import skia

EMOJI = skia.Typeface.MakeFromFile(os.environ.get("EMOJI_COLRV1_TTF", "NotoColorEmoji_400Regular.ttf"))
FRED = skia.Typeface.MakeFromFile(os.path.join(os.path.dirname(__file__), "..", "fonts", "Fredoka-Bold.ttf"))
OUT = sys.argv[1]
random.seed(7)


def C(h, a=255):
    h = h.lstrip("#")
    return skia.Color(int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def lin(p0, p1, cols, pos=None):
    return skia.GradientShader.MakeLinear([skia.Point(*p0), skia.Point(*p1)], cols, pos)


def emoji(c, ch, cx, cy, size, rot=0):
    font = skia.Font(EMOJI, size)
    blob = skia.TextBlob.MakeFromString(ch, font)
    b = blob.bounds()
    c.save()
    c.translate(cx, cy)
    c.rotate(rot)
    c.drawTextBlob(blob, -b.width() / 2 - b.left(), -b.height() / 2 - b.top(), skia.Paint(AntiAlias=True))
    c.restore()


def text_center(c, s, cx, cy, size, color, stroke=None, sw=0):
    font = skia.Font(FRED, size)
    w = font.measureText(s)
    m = font.getMetrics()
    y = cy - (m.fAscent + m.fDescent) / 2
    if stroke is not None:
        c.drawString(s, cx - w / 2, y, font, skia.Paint(AntiAlias=True, Color=stroke, Style=skia.Paint.kStroke_Style, StrokeWidth=sw, StrokeJoin=skia.Paint.kRound_Join))
    c.drawString(s, cx - w / 2, y, font, skia.Paint(AntiAlias=True, Color=color))


def sparkle(c, x, y, r, color=C("ffffff")):
    p = skia.Path()
    p.moveTo(x, y - r)
    p.quadTo(x, y, x + r, y)
    p.quadTo(x, y, x, y + r)
    p.quadTo(x, y, x - r, y)
    p.quadTo(x, y, x, y - r)
    c.drawPath(p, skia.Paint(AntiAlias=True, Color=color))


def block(c, x, y, s, top, side, letter, rot=0, face=False):
    """Tjock 3D-leksakskloss med bokstav. (x,y) = framsidans mitt, s = sidlängd."""
    c.save()
    c.translate(x, y)
    c.rotate(rot)
    r = s * 0.18
    d = s * 0.14
    # skugga
    c.drawRRect(skia.RRect.MakeRectXY(skia.Rect.MakeXYWH(-s / 2 + d * 0.6, -s / 2 + d * 1.6, s, s), r, r),
                skia.Paint(AntiAlias=True, Color=skia.Color(0, 0, 0, 55), MaskFilter=skia.MaskFilter.MakeBlur(skia.kNormal_BlurStyle, s * 0.06)))
    # sida (extrudering)
    for i in range(int(d), 0, -1):
        c.drawRRect(skia.RRect.MakeRectXY(skia.Rect.MakeXYWH(-s / 2 + i * 0.35, -s / 2 + i, s, s), r, r), skia.Paint(AntiAlias=True, Color=side))
    # framsida
    face_rect = skia.Rect.MakeXYWH(-s / 2, -s / 2, s, s)
    p = skia.Paint(AntiAlias=True)
    p.setShader(lin((0, -s / 2), (0, s / 2), [top, side], None))
    c.drawRRect(skia.RRect.MakeRectXY(face_rect, r, r), p)
    # glans
    gl = skia.Paint(AntiAlias=True)
    gl.setShader(lin((0, -s / 2), (0, -s * 0.05), [skia.Color(255, 255, 255, 120), skia.Color(255, 255, 255, 0)]))
    c.drawRRect(skia.RRect.MakeRectXY(skia.Rect.MakeXYWH(-s * 0.42, -s * 0.44, s * 0.84, s * 0.42), r * 0.8, r * 0.8), gl)
    # inre kant
    c.drawRRect(skia.RRect.MakeRectXY(face_rect.makeInset(s * 0.05, s * 0.05), r * 0.75, r * 0.75),
                skia.Paint(AntiAlias=True, Color=skia.Color(255, 255, 255, 70), Style=skia.Paint.kStroke_Style, StrokeWidth=s * 0.025))
    ly = s * 0.06 if face else 0
    size = s * (0.62 if face else 0.74)
    text_center(c, letter, s * 0.02, ly + s * 0.035, size, skia.Color(0, 0, 0, 50))
    text_center(c, letter, 0, ly, size, C("ffffff"), stroke=side, sw=s * 0.05)
    if face:
        for ex in (-s * 0.27, s * 0.27):
            c.drawOval(skia.Rect.MakeXYWH(ex - s * 0.075, -s * 0.36, s * 0.15, s * 0.18), skia.Paint(AntiAlias=True, Color=C("ffffff")))
            c.drawCircle(ex + s * 0.015, -s * 0.255, s * 0.05, skia.Paint(AntiAlias=True, Color=C("1d2b3a")))
            c.drawCircle(ex + s * 0.03, -s * 0.275, s * 0.017, skia.Paint(AntiAlias=True, Color=C("ffffff")))
        sm = skia.Path()
        sm.moveTo(-s * 0.12, s * 0.37)
        sm.quadTo(0, s * 0.47, s * 0.12, s * 0.37)
        c.drawPath(sm, skia.Paint(AntiAlias=True, Color=C("1d2b3a"), Style=skia.Paint.kStroke_Style, StrokeWidth=s * 0.035, StrokeCap=skia.Paint.kRound_Cap))
        for cx in (-s * 0.36, s * 0.36):
            c.drawCircle(cx, s * 0.3, s * 0.06, skia.Paint(AntiAlias=True, Color=skia.Color(255, 140, 160, 150)))
    c.restore()


def cloud(c, x, y, s, alpha=255):
    sh = skia.Paint(AntiAlias=True, Color=skia.Color(120, 160, 210, 60), MaskFilter=skia.MaskFilter.MakeBlur(skia.kNormal_BlurStyle, s * 0.08))
    wh = skia.Paint(AntiAlias=True, Color=skia.Color(255, 255, 255, alpha))
    parts = [(-0.55, 0.1, 0.38), (-0.15, -0.15, 0.5), (0.3, -0.05, 0.42), (0.65, 0.15, 0.3), (0.0, 0.2, 0.42)]
    for px, py, pr in parts:
        c.drawCircle(x + px * s, y + py * s + s * 0.12, pr * s, sh)
    for px, py, pr in parts:
        c.drawCircle(x + px * s, y + py * s, pr * s, wh)


def sky(c, w, h, top="5ec8ff", bottom="c9f0ff"):
    p = skia.Paint()
    p.setShader(lin((0, 0), (0, h), [C(top), C(bottom)]))
    c.drawRect(skia.Rect.MakeWH(w, h), p)


def sun(c, x, y, r, rays=True):
    if rays:
        c.save()
        c.translate(x, y)
        for i in range(14):
            c.rotate(360 / 14)
            p = skia.Path()
            p.moveTo(0, 0)
            p.lineTo(-r * 0.35, -r * 4.5)
            p.lineTo(r * 0.35, -r * 4.5)
            p.close()
            c.drawPath(p, skia.Paint(AntiAlias=True, Color=skia.Color(255, 255, 255, 28)))
        c.restore()
    c.drawCircle(x, y, r * 1.35, skia.Paint(AntiAlias=True, Color=skia.Color(255, 236, 140, 90)))
    sp = skia.Paint(AntiAlias=True)
    sp.setShader(skia.GradientShader.MakeRadial(skia.Point(x - r * 0.3, y - r * 0.3), r * 1.3, [C("fff7b0"), C("ffc93c")]))
    c.drawCircle(x, y, r, sp)


def hill(c, pts, col_top, col_bot, y0, y1):
    p = skia.Path()
    p.moveTo(*pts[0])
    for i in range(1, len(pts) - 1, 2):
        p.quadTo(*pts[i], *pts[i + 1])
    p.close()
    paint = skia.Paint(AntiAlias=True)
    paint.setShader(lin((0, y0), (0, y1), [C(col_top), C(col_bot)]))
    c.drawPath(p, paint)
    return p


def save(surface, name):
    img = surface.makeImageSnapshot()
    img.save(os.path.join(OUT, name), skia.kPNG)
    print("saved", name, img.width(), img.height())


# ---------------------------------------------------------------- ikon
def icon_background(c, S):
    sky(c, S, S, "4cc3ff", "bfeeff")
    sun(c, S * 0.14, S * 0.14, S * 0.065)
    cloud(c, S * 0.3, S * 0.2, S * 0.08)
    cloud(c, S * 0.6, S * 0.12, S * 0.055, 230)
    hill(c, [(0, S * 0.66), (S * 0.3, S * 0.5), (S * 0.62, S * 0.62), (S * 0.85, S * 0.7), (S, S * 0.58), (S, S), (0, S), (0, S)], "8fd95b", "4caf50", S * 0.5, S)
    hill(c, [(0, S * 0.8), (S * 0.45, S * 0.66), (S, S * 0.82), (S, S), (S, S), (0, S), (0, S)], "6cc644", "2e8b3e", S * 0.66, S)
    # slingrande stig
    p = skia.Path()
    p.moveTo(S * 0.05, S)
    p.cubicTo(S * 0.3, S * 0.86, S * 0.1, S * 0.74, S * 0.42, S * 0.7)
    c.drawPath(p, skia.Paint(AntiAlias=True, Color=C("f4d9a0"), Style=skia.Paint.kStroke_Style, StrokeWidth=S * 0.05, StrokeCap=skia.Paint.kRound_Cap))


def icon_foreground(c, S, scale=1.0):
    """Motivet, centrerat. scale<1 håller det i Androids säkra zon för adaptiva ikoner."""
    c.save()
    c.translate(S / 2, S / 2)
    c.scale(scale, scale)
    c.translate(-S / 2, -S / 2)
    block(c, S * 0.62, S * 0.62, S * 0.27, C("6fd3ff"), C("1e88c8"), "Ç", rot=8)
    block(c, S * 0.6, S * 0.36, S * 0.25, C("ffe066"), C("e0a100"), "B", rot=-6)
    block(c, S * 0.36, S * 0.5, S * 0.36, C("ff6b6b"), C("c0262f"), "A", rot=-4, face=True)
    emoji(c, "🐻", S * 0.2, S * 0.78, S * 0.24, rot=-6)
    emoji(c, "✏", S * 0.33, S * 0.83, S * 0.1, rot=20)
    emoji(c, "🐝", S * 0.82, S * 0.2, S * 0.13, rot=12)
    for (x, y, r) in [(0.18, 0.24, 0.03), (0.86, 0.46, 0.025), (0.46, 0.18, 0.02), (0.78, 0.84, 0.022)]:
        sparkle(c, S * x, S * y, S * r, C("fff7b0"))
    c.restore()


S = 1024
surf = skia.Surface(S, S)
c = surf.getCanvas()
icon_background(c, S)
icon_foreground(c, S)
save(surf, "icon_full_1024.png")

# legacy launcher-ikon (rundad kvadrat)
surf = skia.Surface(S, S)
c = surf.getCanvas()
c.clear(skia.ColorTRANSPARENT)
c.save()
c.clipRRect(skia.RRect.MakeRectXY(skia.Rect.MakeWH(S, S), S * 0.22, S * 0.22), True)
icon_background(c, S)
icon_foreground(c, S)
c.restore()
save(surf, "icon_rounded_1024.png")

# adaptiv: förgrund (transparent, säker zon) + bakgrund
surf = skia.Surface(S, S)
c = surf.getCanvas()
c.clear(skia.ColorTRANSPARENT)
icon_foreground(c, S, scale=0.72)
save(surf, "icon_adaptive_fg_1024.png")
surf = skia.Surface(S, S)
c = surf.getCanvas()
icon_background(c, S)
save(surf, "icon_adaptive_bg_1024.png")

# ---------------------------------------------------------------- startskärm
W, H = 1080, 1920
surf = skia.Surface(W, H)
c = surf.getCanvas()
sky(c, W, H, "45b8ff", "c6efff")
sun(c, 930, 640, 62)
cloud(c, 170, 250, 95)
cloud(c, 640, 120, 70, 235)
cloud(c, 760, 600, 55, 220)
cloud(c, 380, 600, 55, 210)
# avlägsna berg
hill(c, [(0, 980), (140, 800), (300, 900), (470, 760), (640, 880), (820, 740), (1080, 860), (1080, 1100), (0, 1100), (0, 1100)], "a9d8c8", "8cc7b4", 740, 1100)
# slottet på kullen
hill(c, [(560, 960), (760, 800), (980, 940), (1080, 1000), (1080, 1100), (560, 1100), (560, 1100)], "9ad66a", "66b84a", 800, 1100)
emoji(c, "🏰", 780, 770, 170)
# havet till vänster
sea = skia.Path()
sea.moveTo(0, 930)
sea.lineTo(520, 960)
sea.quadTo(560, 1060, 420, 1120)
sea.lineTo(0, 1140)
sea.close()
sp = skia.Paint(AntiAlias=True)
sp.setShader(lin((0, 930), (0, 1140), [C("2ec4f1"), C("0a8fd1")]))
c.drawPath(sea, sp)
for (x, y, l) in [(80, 990, 70), (230, 1030, 90), (380, 990, 60), (130, 1085, 80), (320, 1095, 60)]:
    c.drawLine(x, y, x + l, y, skia.Paint(AntiAlias=True, Color=skia.Color(255, 255, 255, 170), StrokeWidth=8, StrokeCap=skia.Paint.kRound_Cap))
for (x, y) in [(170, 960), (300, 1060), (440, 1010)]:
    sparkle(c, x, y, 14)
emoji(c, "⛵", 260, 950, 80, rot=-4)
# huvudkullar
hill(c, [(0, 1180), (260, 1020), (560, 1110), (820, 1180), (1080, 1060), (1080, 1600), (0, 1600), (0, 1600)], "8fd95b", "54b244", 1020, 1600)
hill(c, [(0, 1360), (380, 1220), (720, 1330), (900, 1380), (1080, 1300), (1080, 1920), (0, 1920), (0, 1920)], "7acc4c", "3f9e3d", 1220, 1920)
# slingrande stig
path = skia.Path()
path.moveTo(-40, 1450)
path.cubicTo(260, 1300, 300, 1190, 560, 1180)
path.cubicTo(820, 1170, 900, 1110, 1120, 1080)
c.drawPath(path, skia.Paint(AntiAlias=True, Color=C("d9b46f"), Style=skia.Paint.kStroke_Style, StrokeWidth=96, StrokeCap=skia.Paint.kRound_Cap))
c.drawPath(path, skia.Paint(AntiAlias=True, Color=C("f4d9a0"), Style=skia.Paint.kStroke_Style, StrokeWidth=76, StrokeCap=skia.Paint.kRound_Cap))
c.drawPath(path, skia.Paint(AntiAlias=True, Color=C("8d6e3f"), Style=skia.Paint.kStroke_Style, StrokeWidth=6,
                            PathEffect=skia.DashPathEffect.Make([26, 22], 0)))
# olivträd och solrosor
for (x, y, s) in [(70, 1150, 130), (990, 1180, 120), (470, 1040, 90), (1010, 1350, 140)]:
    emoji(c, "🌳", x, y, s)
for (x, y, s) in [(160, 1520, 110), (290, 1560, 95), (880, 1500, 105), (760, 1560, 90), (60, 1640, 90), (1000, 1620, 100)]:
    emoji(c, "🌻", x, y, s)
# tåget med bokstavsklossar, björnungen och biet
emoji(c, "🚂", 820, 1105, 200, rot=-5)
wagons = [(640, 1175, "A", "ff6b6b", "c0262f"), (500, 1195, "B", "ffe066", "e0a100"), (360, 1240, "Ç", "6fd3ff", "1e88c8"), (230, 1310, "D", "8ee4af", "2b9348"), (110, 1390, "Ë", "c8a2ff", "7b4bd1")]
for i, (x, y, L, t, s) in enumerate(wagons):
    rot = -6 + i * -3
    c.save()
    c.translate(x, y)
    c.rotate(rot)
    c.drawRRect(skia.RRect.MakeRectXY(skia.Rect.MakeXYWH(-62, 10, 124, 52), 14, 14), skia.Paint(AntiAlias=True, Color=C("e85d3f")))
    c.drawRRect(skia.RRect.MakeRectXY(skia.Rect.MakeXYWH(-62, 10, 124, 16), 8, 8), skia.Paint(AntiAlias=True, Color=C("ff8a65")))
    for wx in (-34, 34):
        c.drawCircle(wx, 66, 18, skia.Paint(AntiAlias=True, Color=C("3a3a4a")))
        c.drawCircle(wx, 66, 8, skia.Paint(AntiAlias=True, Color=C("ffc93c")))
    c.restore()
    block(c, x, y - 28, 104, C(t), C(s), L, rot=rot + (5 if i % 2 else -4), face=(i == 0))
emoji(c, "🐻", 935, 1010, 120, rot=-8)
emoji(c, "🐝", 560, 960, 90, rot=10)
emoji(c, "🐝", 140, 860, 60, rot=-12)
for i in range(16):
    sparkle(c, random.randint(40, 1040), random.randint(700, 1300), random.randint(8, 18), C("fff7b0"))
# mjuk äng nedtill (plats för laddningsbaren)
mp = skia.Paint()
mp.setShader(lin((0, 1600), (0, 1920), [skia.Color(63, 158, 61, 0), skia.Color(40, 120, 50, 160)]))
c.drawRect(skia.Rect.MakeXYWH(0, 1600, W, 320), mp)
save(surf, "start_bg.png")
