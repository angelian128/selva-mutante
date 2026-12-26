# Arma texturas/racimos.webp: ramitas con muchas hojas chicas, hechas con hojas fotografiadas de Poly Haven (CC0).
# ramas.py <carpeta con *_leaves_diff.png y *_leaves_alpha.png a 2k> <texturas/>
# Baja las fotos de https://polyhaven.com: island_tree_01 y jacaranda_tree
import sys
import numpy as np
from PIL import Image
from scipy import ndimage
P, T = sys.argv[1:3]
L = 1024  # se pinta al doble y se reduce
rng = np.random.default_rng(12)

def hojas(nombre, minimo):
    c = Image.open(f'{P}/{nombre}_leaves_diff.png').convert('RGB')
    a = np.asarray(Image.open(f'{P}/{nombre}_leaves_alpha.png').convert('L').resize(c.size))
    lab, n = ndimage.label(a > 110)
    c, sal = np.asarray(c), []
    for i, s in enumerate(ndimage.find_objects(lab)):
        m = lab[s] == i + 1
        if m.sum() < minimo:
            continue
        sal.append(Image.fromarray(np.dstack([c[s], np.where(m, a[s], 0)]).astype('uint8'), 'RGBA'))
    return sal

def parada(h):
    # la deja con el rabo abajo y la punta arriba
    ys, xs = np.nonzero(np.asarray(h)[..., 3] > 110)
    q = np.stack([xs - xs.mean(), ys - ys.mean()])
    v = np.linalg.eigh(np.cov(q))[1][:, 1]
    h = h.rotate(np.degrees(np.arctan2(v[1], v[0])) + 90, expand=True, resample=Image.BICUBIC)
    return h.crop(h.getbbox())

def verde(h, claro, tono):
    # iguala las hojas a un verde de selva y deja solo un poco de su color propio
    a = np.asarray(h).astype(float)
    m = a[..., 3] > 110
    g = a[..., :3] @ (0.3, 0.6, 0.1)
    g = g / g[m].mean()
    base = np.array(tono) * claro
    propio = a[..., :3] / a[..., :3][m].mean() * claro * np.mean(tono)
    a[..., :3] = np.clip((base * g[..., None] ** 1.3) * 0.82 + propio * 0.18, 0, 255)
    return Image.fromarray(a.astype('uint8'), 'RGBA')

def pega(lienzo, h, x, y, ang, largo, ancho=1.0):
    # x, y: de dónde sale; ang: hacia dónde apunta
    e = largo / h.height
    h = h.resize((max(3, int(h.width * e * ancho)), max(3, int(h.height * e))), Image.LANCZOS)
    c = Image.new('RGBA', (2 * h.height + 4,) * 2)
    c.alpha_composite(h, (c.width // 2 - h.width // 2, c.height // 2 - h.height))
    c = c.rotate(-np.degrees(ang) - 90, resample=Image.BICUBIC)
    px, py = int(x - c.width / 2), int(y - c.height / 2)
    lienzo.alpha_composite(c.crop((max(0, -px), max(0, -py), min(c.width, L - px), min(c.height, L - py))), (max(0, px), max(0, py)))

def palito(lienzo, a, b, g):
    n = int(np.hypot(b[0] - a[0], b[1] - a[1]))
    p = np.asarray(lienzo).copy()
    yy, xx = np.mgrid[0:L, 0:L]
    for t in np.linspace(0, 1, max(2, n // 3)):
        x, y, r = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, g * (1 - 0.5 * t)
        x0, y0 = int(max(0, x - 8)), int(max(0, y - 8))
        s = np.s_[y0:y0 + 18, x0:x0 + 18]
        p[s][(xx[s] - x) ** 2 + (yy[s] - y) ** 2 < r * r] = (58, 50, 30, 255)
    return Image.fromarray(p, 'RGBA')

def ramita(src, por, largo, tono, brazos=9, ancho=1.0):
    # varios brotes que salen de cerca del centro hacia todos lados; las hojas de atrás son más oscuras
    c = Image.new('RGBA', (L, L))
    for capa, (luz, cuantos, alcance) in enumerate([(0.50, brazos, 0.45), (0.74, brazos, 0.41), (1.0, brazos - 2, 0.33)]):
        fase = rng.uniform(0, 6.28)
        for b in range(cuantos):
            ang = fase + b * 6.283 / cuantos + rng.uniform(-0.3, 0.3)
            lar = L * alcance * rng.uniform(0.7, 1.0) - largo * 0.45
            curva = rng.uniform(-0.6, 0.6)
            x, y = L / 2 + rng.uniform(-60, 60), L / 2 + rng.uniform(-60, 60)
            puntos = []
            for k in range(por + 1):
                puntos.append((x, y, ang))
                x += np.cos(ang) * lar / por
                y += np.sin(ang) * lar / por
                ang += curva / por
            for p, q in zip(puntos, puntos[1:]):
                c = palito(c, p, q, 3.2)
            for k, (px, py, an) in enumerate(puntos[1:]):
                for lado in ((-1, 1) if k < por - 1 else (-1, 1, 0)):
                    h = src[rng.integers(len(src))]
                    cl = luz * rng.uniform(0.82, 1.16) * (0.86 + 0.2 * k / por)
                    to = np.array(tono) * rng.uniform((0.88, 0.96, 0.8), (1.16, 1.04, 1.1))
                    pega(c, verde(h, cl, to), px, py, an + lado * rng.uniform(0.6, 1.15), largo * rng.uniform(0.75, 1.1), ancho * rng.uniform(0.62, 1.0))
    return c

def lleno(im):
    # el color sigue por fuera del borde para que de lejos no salga una orilla oscura
    a = np.asarray(im).astype(float)
    m = a[..., 3] > 100
    i = ndimage.distance_transform_edt(~m, return_distances=False, return_indices=True)
    a[..., :3] = a[..., :3][tuple(i)]
    return Image.fromarray(a.astype('uint8'), 'RGBA')

grandes = [parada(h) for h in hojas('island_tree_01', 9000)]
plumas = [parada(h) for h in hojas('jacaranda_tree', 30000)]
print(len(grandes), len(plumas))
at = Image.new('RGBA', (1024, 1024))
for i, r in enumerate([ramita(grandes, 5, 150, (84, 112, 42)), ramita(grandes, 7, 108, (80, 112, 46), 9, 0.8),
                       ramita(grandes, 4, 205, (92, 128, 48), 8, 1.15), ramita(plumas, 4, 235, (84, 118, 48), 7)]):
    at.paste(r.resize((512, 512), Image.LANCZOS), ((i % 2) * 512, (i // 2) * 512))
a = np.asarray(at)[..., 3]
print('cubre', [round(float((a[y:y + 512, x:x + 512] > 107).mean()), 2) for y in (0, 512) for x in (0, 512)])
lleno(at).save(f'{T}/racimos.webp', quality=90, exact=True)
