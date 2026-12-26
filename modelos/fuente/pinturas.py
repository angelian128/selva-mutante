#!/usr/bin/env python3
# Pinturas de la cueva: figuras dibujadas por código. Uso: python3 modelos/fuente/pinturas.py  (escribe texturas/pinturas.webp)
# Hoja de 4 x 2: venado, serpiente, jaguar, cazador / mano, mano, agua, sol
import math, random, pathlib
from PIL import Image, ImageDraw, ImageFilter
L = 1024  # se dibuja grande y se reduce
random.seed(11)

def curva(p, n=24):
    r = []
    for i in range(len(p) - 1):
        a, b, c, d = p[max(i - 1, 0)], p[i], p[i + 1], p[min(i + 2, len(p) - 1)]
        for k in range(n):
            t = k / n
            r.append(tuple(0.5 * (2 * b[j] + (c[j] - a[j]) * t + (2 * a[j] - 5 * b[j] + 4 * c[j] - d[j]) * t * t + (3 * b[j] - a[j] - 3 * c[j] + d[j]) * t ** 3) for j in (0, 1)))
    return r + [p[-1]]

def trazo(d, p, g0, g1=None, f=255):
    q = curva(p); g1 = g0 if g1 is None else g1
    for i, (x, y) in enumerate(q):
        g = (g0 + (g1 - g0) * i / (len(q) - 1)) / 2
        d.ellipse([x - g, y - g, x + g, y + g], fill=f)

def venado(d):
    trazo(d, [(270, 560), (420, 520), (600, 530), (700, 500)], 190, 150)
    trazo(d, [(690, 500), (770, 400), (800, 320)], 120, 70)
    trazo(d, [(790, 310), (860, 330), (910, 360)], 85, 40)
    for a, b, c in [(260, 215, 235), (330, 330, 300), (640, 610, 640), (710, 760, 745)]:
        trazo(d, [(a, 600), (b, 760), (c, 920)], 60, 22)
    trazo(d, [(220, 520), (170, 480)], 40, 20)
    for s in (0, 1):
        trazo(d, [(780 + s * 30, 290), (700 + s * 90, 200), (690 + s * 150, 80)], 26, 14)
        trazo(d, [(735 + s * 60, 220), (640 + s * 70, 170)], 20, 10)
        trazo(d, [(700 + s * 120, 160), (610 + s * 110, 90)], 18, 10)
        trazo(d, [(750 + s * 90, 200), (800 + s * 90, 110)], 18, 10)

def serpiente(d):
    p = [(90, 640), (200, 480), (330, 480), (430, 640), (550, 700), (650, 560), (640, 400), (750, 300), (860, 330)]
    trazo(d, p, 30, 105)
    trazo(d, [(850, 330), (910, 345)], 130, 90)
    for s in (-1, 1): trazo(d, [(950, 350), (990, 350 + s * 28)], 12, 8)
    for i, (x, y) in enumerate(curva(p)[30:-16]):
        if i % 17 == 0: d.ellipse([x - 13, y - 13, x + 13, y + 13], fill=0)

def jaguar(d):
    trazo(d, [(260, 520), (420, 470), (600, 480), (720, 460)], 200, 190)
    d.ellipse([720, 320, 920, 510], fill=255); trazo(d, [(880, 430), (940, 450)], 90, 60)
    for x in (760, 850): d.ellipse([x - 30, 285, x + 30, 350], fill=255)
    for a, b, c in [(230, 200, 250), (320, 340, 320), (640, 600, 640), (730, 790, 770)]:
        trazo(d, [(a, 560), (b, 720), (c, 860)], 95, 55); trazo(d, [(c, 865), (c + 45, 870)], 55, 35)
    trazo(d, [(190, 490), (90, 400), (110, 240), (190, 200)], 50, 34)
    for _ in range(300):
        x, y = random.uniform(190, 760), random.uniform(390, 590)
        g = random.uniform(13, 21)
        if all(math.hypot(x - a, y - b) > 62 for a, b in manchas): manchas.append((x, y)); d.ellipse([x - g, y - g, x + g, y + g], fill=0)
    d.ellipse([835, 385, 862, 412], fill=0)
manchas = []

def cazador(d):
    d.ellipse([440, 130, 570, 270], fill=255)
    for x in (470, 520, 570): trazo(d, [(x - 10, 150), (x - 50 + (x - 470) * .8, 50)], 20, 8)
    trazo(d, [(500, 280), (480, 430), (450, 560)], 120, 90)
    trazo(d, [(450, 560), (590, 660), (560, 880), (640, 890)], 85, 40)      # rodilla al frente
    trazo(d, [(440, 560), (400, 760), (250, 870), (150, 860)], 85, 36)       # la otra en el suelo
    trazo(d, [(510, 330), (620, 450), (720, 560)], 50, 32)                    # brazo que baja el arco
    trazo(d, [(490, 340), (400, 430), (360, 540)], 48, 30)
    trazo(d, [(600, 700), (760, 660), (870, 520), (850, 400)], 20, 14)
    d.line([(600, 700), (850, 400)], fill=255, width=7)

def mano(d, s):
    X = lambda x: 512 + (x - 512) * s
    d.ellipse([350, 480, 674, 830], fill=255); trazo(d, [(512, 800), (512, 980)], 220, 200)
    for a, b, c, e in [(395, 540, 320, 210), (470, 500, 445, 120), (555, 500, 575, 125), (630, 540, 690, 220)]: trazo(d, [(X(a), b), (X(c), e)], 82, 62)
    trazo(d, [(X(640), 700), (X(790), 560), (X(840), 470)], 95, 60)

def agua(d):
    for k in range(3): trazo(d, [(40 + i * 118, 380 + k * 140 + (45 if i % 2 else -45)) for i in range(9)], 34, 26)

def sol(d):
    trazo(d, [(512 + 190 * math.cos(a / 16 * math.tau), 512 + 190 * math.sin(a / 16 * math.tau)) for a in range(17)], 42)
    d.ellipse([450, 450, 574, 574], fill=255)
    for k in range(12):
        c, s = math.cos(k * math.tau / 12), math.sin(k * math.tau / 12); trazo(d, [(512 + 270 * c, 512 + 270 * s), (512 + 420 * c, 512 + 420 * s)], 40, 18)

hoja = Image.new("RGBA", (1024, 512), (255, 255, 255, 0))
grano = Image.effect_noise((256, 256), 90).filter(ImageFilter.GaussianBlur(1.1))
for i, f in enumerate([venado, serpiente, jaguar, cazador, lambda d: mano(d, 1), lambda d: mano(d, -1), agua, sol]):
    m = Image.new("L", (L, L), 0); f(ImageDraw.Draw(m))
    m = m.resize((236, 236), Image.LANCZOS).filter(ImageFilter.GaussianBlur(1.0)); c = Image.new("L", (256, 256), 0); c.paste(m, (10, 10))
    # pigmento gastado: el grano se come partes del trazo
    a = Image.new("L", (256, 256)); a.putdata([int(max(0, min(255, (p - 90) * 2.6)) * max(0.25, min(1, (g - 78) / 45))) for p, g in zip(c.getdata(), grano.rotate(i * 90).getdata())])
    q = Image.new("RGBA", (256, 256), (255, 255, 255, 0)); q.putalpha(a); hoja.paste(q, ((i % 4) * 256, (i // 4) * 256))
hoja.save(pathlib.Path(__file__).parents[2] / "texturas/pinturas.webp", quality=80, method=6)
v = Image.new("RGB", hoja.size, (120, 112, 100)); v.paste(Image.new("RGB", hoja.size, (120, 38, 16)), mask=hoja.getchannel("A")); v.save("/tmp/pinturas.png")
