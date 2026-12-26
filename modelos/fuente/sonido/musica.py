# Compone la música del juego con instrumentos grabados CC0 (FreePats) y tambores de "Cinematic percussion loop" (CC0).
# Todas las piezas van a 72 pulsos (la pelea cuenta doble) y en re menor: el juego pasa de una a otra sin perder el compás.
# La melodía es la canción que Lea le cantaba al Primero; aparece en todas, disfrazada.
# Uso: python3 musica.py <carpeta con las grabaciones> <carpeta de salida> [nombres...]
import glob, os, re, sys
import numpy as np
from comun import *

F, SAL = sys.argv[1], sys.argv[2]
PULSO = 60 / 72
PASO = PULSO / 4           # un dieciseisavo
COMPAS = PULSO * 4
rng = np.random.default_rng(5)


class Muestras:
    # lee un .sfz sencillo: qué grabación va en cada nota
    def __init__(self, patron):
        ruta = sorted(glob.glob(os.path.join(F, 'fp', patron)))[0]
        self.zonas, comun, grupo = [], {}, {}
        for tipo, cuerpo in re.findall(r'<(\w+)>([^<]*)', re.sub(r'//.*', '', open(ruta).read())):
            d = dict(re.findall(r'(\w+)=(\S+)', cuerpo))
            if 'key' in d:
                d.setdefault('pitch_keycenter', d['key'])
            if tipo == 'global':
                comun = d
            elif tipo == 'group':
                grupo = {**comun, **d}
            elif tipo == 'region':
                self.zonas.append({**(grupo or comun), **d})
        self.dir, self.cache = os.path.dirname(ruta), {}

    def nota(self, midi, seg, octava=0):
        # octava: toca la grabación más aguda y la baja, para un timbre más grave y con más aire
        m = midi + 12 * octava
        z = min(self.zonas, key=lambda z: abs(int(z['pitch_keycenter']) - m) + rng.random() * 0.5)
        if z['sample'] not in self.cache:
            x = lee(os.path.join(self.dir, z['sample'].replace('\\', '/')))
            self.cache[z['sample']] = x / np.abs(x).max()
        x = self.cache[z['sample']]
        k = 2 ** ((midi - int(z['pitch_keycenter']) + float(z.get('tune', 0)) / 100) / 12)
        n = int(seg * R)
        if 'loop_start' in z:
            a, b = int(z['loop_start']), int(z['loop_end'])
            falta = int(n * k) + 10 - a
            if falta > 0:
                x = np.concatenate([x[:a], np.resize(x[a:b], falta)])
        i = np.arange(min(n, int((len(x) - 1) / k))) * k
        return np.interp(i, np.arange(len(x)), x)


kal = Muestras('kal/x/*/*.sfz')
fla = Muestras('rec/x/*/Recorder-*.sfz')
arp = Muestras('arpa/x/*/*.sfz')
xil = Muestras('xil/x/*/*.sfz')
cla = Muestras('cla/x/*/*.sfz')
_taiko = lee(glob.glob(os.path.join(F, 'oga/taiko/*.wav'))[0])
_arena = [recorta(lee(x)) for x in sorted(glob.glob(os.path.join(F, 'oga/fantozzi/x/*/flac/*Sand*')))]
_mad = [recorta(lee(glob.glob(os.path.join(F, f'oga/madera/x/**/wood_hit_{n}.ogg'), recursive=True)[0])) for n in ('07', '03', '05')]


def golpes_taiko():
    # separa los golpes sueltos de la grabación y se queda con los más limpios, de grave a agudo
    e = np.sqrt(np.convolve(_taiko ** 2, np.ones(441) / 441, 'same'))[::441]
    sube = np.maximum(np.diff(np.log(e + 1e-4)), 0)
    p = [i for i in range(2, len(sube) - 2) if sube[i] == sube[i - 2:i + 3].max() and sube[i] > 0.25] + [len(e)]
    g = []
    for a, b in zip(p, p[1:]):
        if (b - a) * 0.01 > 0.22:
            x = orillas(_taiko[max(0, a * 441 - 200):b * 441 - 300].copy(), 0.002, 0.12)
            s = np.abs(np.fft.rfft(x)) ** 2
            g.append((np.searchsorted(np.cumsum(s) / s.sum(), 0.5) * R / len(x), nivel(x, 1)))
    return [x for c, x in sorted(g, key=lambda q: q[0])]


TAIKO = golpes_taiko()


def bombo(f=58, seg=0.9):
    t = np.arange(int(seg * R)) / R
    x = np.sin(2 * np.pi * np.cumsum(f * (1 + 0.7 * np.exp(-t * 35))) / R) * np.exp(-t * 5.5)
    x += 0.35 * np.sin(2 * np.pi * f * 1.59 * t) * np.exp(-t * 11)
    piel = banda(rng.standard_normal(len(t)), 150, 1600) * np.exp(-t * 60)
    return nivel(np.tanh(1.4 * (x + 0.5 * piel)) * np.minimum(t * 700, 1), 1)


def parche(f, seg=0.35):
    # tambor de mano: tono corto que baja un poco
    t = np.arange(int(seg * R)) / R
    x = sum(a * np.sin(2 * np.pi * np.cumsum(f * q * (1 + 0.12 * np.exp(-t * 45))) / R) * np.exp(-t * d) for q, a, d in ((1, 1, 13), (1.6, 0.5, 20), (2.14, 0.3, 28), (2.65, 0.2, 34)))
    return nivel((x + 0.4 * banda(rng.standard_normal(len(t)), 700, 5000) * np.exp(-t * 90)) * np.minimum(t * 1500, 1), 1)


def cuerdas(midi, seg, sube=0.5, brillo=900, tiembla=0.0):
    # sección de cuerdas oscura: varias ondas apenas desafinadas, con filtro
    n = int((seg + 0.7) * R)
    t = np.arange(n) / R
    f0 = 440 * 2 ** ((midi - 69) / 12)
    y = np.zeros((n, 2))
    for i in range(7):
        f = f0 * 2 ** (rng.normal(0, 5.5) / 1200) * (1 + 0.0022 * np.sin(2 * np.pi * rng.uniform(4.2, 5.6) * t + rng.random() * 6))
        fase = np.cumsum(f) / R + rng.random()
        onda = sum(np.sin(2 * np.pi * k * fase) / k for k in range(1, int(min(16, 4500 / f0)) + 1))
        pan = 0.15 + 0.7 * i / 6
        y += onda[:, None] * [np.sqrt(1 - pan), np.sqrt(pan)]
    y = banda(y, 45, brillo, 1)
    e = np.interp(t, [0, sube, seg, seg + 0.7], [0, 1, 0.9, 0]) ** 1.3
    if tiembla:
        e = e * (1 - tiembla * (0.5 + 0.5 * np.sin(2 * np.pi * t / (PASO / 1.0))))
    return y * e[:, None] / 8


class Pieza:
    def __init__(self, compases):
        self.n = int(round(compases * COMPAS * R))
        self.pistas = {}

    def pon(self, pista, x, paso, v=1.0, pan=0.5):
        # paso: dieciseisavos desde el inicio. Lo que se pasa del final vuelve al principio: así se repite sin corte
        s = self.pistas.setdefault(pista, np.zeros((self.n, 2)))
        if x.ndim == 1:
            x = x[:, None] * [np.sqrt(1 - pan), np.sqrt(pan)]
        i = (int(paso * PASO * R) + np.arange(len(x))) % self.n
        np.add.at(s, i, x * v)

    def mezcla(self, vol, eco, seg=2.6, brillo=3200):
        seco = sum(self.pistas[k] * vol.get(k, 1) for k in self.pistas)
        manda = sum(self.pistas[k] * vol.get(k, 1) * eco.get(k, 0.2) for k in self.pistas)
        m = int(seg * 1.2 * R)
        r2 = np.random.default_rng(3)
        ir = banda(r2.standard_normal((m, 2)) * np.exp(-6.9 * np.arange(m) / R / seg)[:, None], 160, brillo)
        ir /= np.sqrt((ir ** 2).sum(0))
        ir = np.pad(ir[:self.n], ((int(0.02 * R), 0), (0, 0)))
        largo = np.zeros((self.n, 2))
        np.add.at(largo, np.arange(len(ir)) % self.n, ir)
        mojado = np.fft.irfft(np.fft.rfft(manda, axis=0) * np.fft.rfft(largo, axis=0), self.n, axis=0)
        return seco + mojado


def h(t, v=0.012):  # mano humana: nada cae exacto
    return t + rng.normal(0, v) / PASO


def frase(p, inst, notas, v=1.0, pan=0.5, pista='voz', octava=0, liga=1.05):
    # notas: (paso, duración en pasos, nota, fuerza)
    for t, d, m, q in notas:
        x = orillas(inst.nota(m, d * PASO * liga + 0.12, octava), 0.045, 0.16)
        vib = 1 + 0.10 * np.sin(2 * np.pi * 4.8 * np.arange(len(x)) / R) * np.minimum(np.arange(len(x)) / R / 0.7, 1)
        p.pon(pista, nivel(x * vib, q), h(t), v, pan)


# la canción de Lea, en pasos (8 compases)
LEA = [(0, 6, 62, .9), (6, 2, 65, .7), (8, 8, 69, 1), (16, 6, 67, .9), (22, 2, 65, .7), (24, 8, 64, .8), (32, 6, 62, .9), (38, 2, 60, .7), (40, 10, 57, .8),
       (64, 6, 62, .9), (70, 2, 65, .7), (72, 8, 69, 1), (80, 6, 72, 1), (86, 2, 69, .8), (88, 8, 67, .9), (96, 4, 65, .8), (100, 4, 64, .7), (104, 16, 62, .9)]
ACORDES = [(38, [62, 65, 69]), (34, [58, 62, 65]), (41, [60, 65, 69]), (36, [60, 64, 67]), (38, [62, 65, 69]), (43, [58, 62, 67]), (45, [57, 60, 64]), (38, [62, 65, 69])]


def explora_dia():
    p = Pieza(12)
    orden = [0, 1, 2, 3, 4, 5, 6, 7, 0, 2, 5, 7]
    for c, a in enumerate(orden):
        bajo, ac = ACORDES[a]
        t = c * 16
        for m, v in ((bajo, 0.5), (bajo + 12, 0.35), (ac[0] - 0, 0.22), (ac[2], 0.16)):
            p.pon('cuerdas', cuerdas(m, COMPAS * 1.02, 0.9, 700), t, v)
        # kalimba: dibujo que gira, con huecos para que respire
        dibujo = [ac[0], ac[2], ac[1] + 12, ac[2], ac[0] + 12, ac[2], ac[1], ac[2]]
        for i, m in enumerate(dibujo):
            if (c, i) in ((3, 5), (3, 7), (7, 6), (7, 7), (11, 5), (11, 6), (11, 7)) or rng.random() < 0.08:
                continue
            p.pon('kalimba', nivel(kal.nota(m, 1.8), 0.8 if i % 4 == 0 else 0.5), h(t + i * 2), 1, 0.35 + 0.3 * (i % 2))
        p.pon('arpa', nivel(arp.nota(bajo + 12, 3.0), 0.7), h(t), 1, 0.6)
        if c % 2 == 1:
            for i, m in enumerate([ac[0], ac[1], ac[2], ac[0] + 12]):
                p.pon('arpa', nivel(arp.nota(m, 2.5), 0.4), h(t + 12 + i * 0.5), 1, 0.65)
        # manos sobre cuero, muy atrás
        if c >= 2:
            for i, f, v in ((0, 92, 0.7), (6, 138, 0.35), (8, 92, 0.4), (11, 138, 0.3), (14, 165, 0.25)):
                p.pon('manos', parche(f), h(t + i), v, 0.42)
            for i in range(0, 16, 2):
                p.pon('semillas', nivel(_arena[(c + i) % 6], 0.35 if i % 4 else 0.6), h(t + i), 1, 0.7)
    frase(p, fla, [(t + 32, d, m, v) for t, d, m, v in LEA], 0.8, 0.45, 'flauta', octava=1)
    return p.mezcla({'cuerdas': .55, 'kalimba': .30, 'arpa': .30, 'manos': .30, 'semillas': .07, 'flauta': .26}, {'flauta': .5, 'kalimba': .35, 'arpa': .4, 'manos': .25, 'cuerdas': .3})


def explora_noche():
    p = Pieza(8)
    orden = [0, 0, 1, 1, 5, 6, 0, 0]
    for c, a in enumerate(orden):
        bajo, ac = ACORDES[a]
        t = c * 16
        if c == 0 or orden[c - 1] != a:
            largo = COMPAS * (2 if c + 1 < len(orden) and orden[c + 1] == a else 1)
            for m, v in ((bajo - 12, 0.4), (bajo, 0.5), (ac[1], 0.18), (ac[2], 0.15)):
                p.pon('cuerdas', cuerdas(m, largo, 1.6, 520), t, v)
        for i, m in ((0, ac[2] + 12), (5, ac[0] + 12), (11, ac[1] + 12)):
            if rng.random() < 0.8:
                p.pon('kalimba', nivel(kal.nota(m, 2.4), 0.55), h(t + i, 0.03), 1, rng.uniform(0.25, 0.75))
        p.pon('arpa', nivel(arp.nota(bajo + (12 if c % 2 else 0), 3.5), 0.6), h(t), 1, 0.55)
        if c % 2 == 0:
            p.pon('bombo', bombo(52), h(t), 0.7)
            p.pon('bombo', bombo(52), h(t + 3), 0.35)
    # la canción, más grave y a pedazos: clarinete y una flauta que contesta de lejos
    frase(p, cla, [(16 + t, d * 1.3, m - 0, v) for t, d, m, v in LEA[:4]], 0.7, 0.4, 'clarinete')
    frase(p, fla, [(76, 6, 69, .7), (82, 2, 67, .5), (84, 10, 65, .7)], 0.6, 0.7, 'flauta', octava=1)
    frase(p, cla, [(100 + t - 96, d * 1.2, m, v) for t, d, m, v in LEA[-3:]], 0.7, 0.4, 'clarinete')
    return p.mezcla({'cuerdas': .6, 'kalimba': .26, 'arpa': .28, 'bombo': .35, 'clarinete': .24, 'flauta': .18}, {'flauta': .9, 'clarinete': .5, 'kalimba': .6, 'arpa': .5, 'cuerdas': .35, 'bombo': .3}, 3.4, 2400)


def peligro():
    # algo te busca: latido, cuerdas que tiemblan y dos notas que no se resuelven
    p = Pieza(8)
    for c in range(8):
        t = c * 16
        for m, v in ((38, 0.55), (26 + 12, 0.3), (45 if c % 4 < 2 else 46, 0.3)):
            p.pon('cuerdas', cuerdas(m, COMPAS, 0.3, 620), t, v)
        p.pon('tremolo', cuerdas([62, 63, 62, 61][c % 4], COMPAS, 1.4, 1500, 0.7), t, 0.22)
        for i, v in ((0, 1), (2, 0.55), (8, 0.85), (10, 0.45)):
            p.pon('latido', bombo(50, 0.6), h(t + i, 0.006), v)
        for i in (4, 7, 12, 15) if c % 2 else (4, 12):
            p.pon('madera', nivel(tono(_mad[i % 3], 0.8), 0.6), h(t + i), 1, 0.3 if i % 2 else 0.72)
        for i in range(16):
            p.pon('semillas', nivel(_arena[i % 6], 0.6 if i % 4 == 0 else 0.28), h(t + i, 0.006), 1, 0.65)
        if c in (1, 5):
            frase(p, cla, [(t, 5, 50, .8), (t + 6, 9, 51, .9)], 0.8, 0.5, 'clarinete')
        if c in (3, 7):
            for i in range(4):
                p.pon('manos', parche(110 + 14 * i), h(t + 12 + i), 0.4 + 0.15 * i, 0.4)
    return p.mezcla({'cuerdas': .6, 'tremolo': .55, 'latido': .55, 'madera': .13, 'semillas': .06, 'clarinete': .28, 'manos': .3}, {'madera': .5, 'clarinete': .5, 'cuerdas': .25, 'tremolo': .4, 'latido': .15, 'manos': .3})


def _tambores(p, t, c, fuerte, relleno):
    # t en pasos; la pelea se siente a 144
    base = [(0, 0, 1), (3, 1, .5), (4, 2, .75), (6, 0, .6), (8, 0, .95), (10, 1, .55), (12, 2, .85), (14, 1, .5), (15, 1, .4)]
    if c % 2:
        base = [(0, 0, 1), (2, 1, .5), (4, 2, .8), (7, 0, .7), (8, 0, .8), (11, 1, .6), (12, 2, .9), (13, 1, .5), (14, 1, .6)]
    g = len(TAIKO)
    for i, k, v in base:
        x = TAIKO[[0, g // 2, g - 1][k] if g > 2 else 0]
        p.pon('taiko', x, h(t + i, 0.006), v, [0.5, 0.3, 0.7][k])
        if k == 0:
            p.pon('bombo', bombo(54), h(t + i, 0.004), v)
    for i in range(16):
        p.pon('manos', parche([124, 165, 138, 185][i % 4], 0.2), h(t + i, 0.006), 0.55 if i % 4 == 0 else (0.38 if i % 2 == 0 else 0.22), 0.3 + 0.4 * (i % 2))
        if fuerte:
            p.pon('semillas', nivel(_arena[i % 6], 0.7 if i % 4 == 2 else 0.35), h(t + i, 0.005), 1, 0.7)
    if relleno:
        for i in range(8):
            p.pon('taiko', TAIKO[(i // 2) % g], h(t + 8 + i, 0.006), 0.45 + 0.07 * i, 0.3 + 0.05 * i)


def pelea():
    p = Pieza(8)
    raiz = [38, 38, 34, 36, 38, 34, 43, 45]
    for c, b in enumerate(raiz):
        t = c * 16
        _tambores(p, t, c, c >= 4, c in (3, 7))
        # cuerdas graves que empujan
        for i, d in enumerate([0, 0, 12, 0, 0, 10, 0, 7, 0, 0, 12, 0, 3, 0, 5, 7]):
            p.pon('empuje', cuerdas(b + d, PASO * 0.7, 0.02, 1300)[:int(0.32 * R)], h(t + i, 0.004), 0.75 if i % 4 == 0 else 0.45)
        for m, v in ((b, .5), (b + 12, .35), (b + 19, .25)):
            p.pon('cuerdas', cuerdas(m, COMPAS, 0.12, 1100), t, v)
        # marimba nerviosa
        if c >= 2:
            for i, m in zip((0, 3, 6, 8, 11, 14), (62, 65, 62, 69, 67, 65)):
                p.pon('marimba', nivel(xil.nota(m, 0.8, 1), 0.7), h(t + i, 0.005), 1, 0.6)
    frase(p, fla, [(64 + t / 2, max(1.4, d / 2), m, v) for t, d, m, v in LEA], 0.9, 0.45, 'flauta', octava=1)
    frase(p, cla, [(64 + t / 2, max(1.4, d / 2), m - 12, v) for t, d, m, v in LEA], 0.7, 0.55, 'clarinete')
    return p.mezcla({'taiko': .40, 'bombo': .42, 'manos': .20, 'semillas': .06, 'empuje': .95, 'cuerdas': .42, 'marimba': .15, 'flauta': .26, 'clarinete': .28}, {'taiko': .2, 'flauta': .4, 'marimba': .3, 'cuerdas': .25, 'clarinete': .3, 'manos': .15, 'bombo': .05, 'empuje': .12}, 1.9)


def jefe():
    # El Primero: la canción completa, enorme y rota
    p = Pieza(12)
    raiz = [38, 38, 39, 38, 34, 34, 43, 45, 38, 39, 34, 45]
    for c, b in enumerate(raiz):
        t = c * 16
        _tambores(p, t, c + 1, True, c % 4 == 3)
        for i in (0, 6, 12):
            p.pon('bombo', bombo(41, 1.2), h(t + i, 0.004), 1)
        for m, v in ((b - 12, .5), (b, .6), (b + 7, .35), (b + 12, .35)):
            p.pon('cuerdas', cuerdas(m, COMPAS, 0.15, 1300), t, v)
        for i in range(0, 16, 2):
            p.pon('empuje', cuerdas(b + [0, 1, 0, 3, 0, 1, 0, 6][i // 2], PASO * 1.4, 0.02, 1500)[:int(0.45 * R)], h(t + i, 0.004), 0.8 if i % 8 == 0 else 0.5)
        p.pon('tremolo', cuerdas(b + 24 + (1 if c % 4 == 2 else 0), COMPAS, 0.8, 1900, 0.6), t, .25)
    voz = [(32 + t, d, m, v) for t, d, m, v in LEA]
    frase(p, cla, [(t, d, m - 12, v) for t, d, m, v in voz], 1, 0.45, 'clarinete')
    for t, d, m, v in voz:
        p.pon('coro', cuerdas(m, d * PASO, 0.15, 2100), t, v * 0.5)
    return p.mezcla({'taiko': .42, 'bombo': .42, 'manos': .14, 'semillas': .05, 'cuerdas': .42, 'empuje': .8, 'tremolo': .4, 'clarinete': .3, 'coro': .75}, {'taiko': .25, 'cuerdas': .3, 'clarinete': .5, 'coro': .5, 'tremolo': .4, 'bombo': .08}, 2.6)


def tema():
    # menú: la canción casi sola
    p = Pieza(8)
    for c, a in enumerate(range(8)):
        bajo, ac = ACORDES[a]
        t = c * 16
        for m, v in ((bajo, .5), (bajo + 12, .35), (ac[1], .2), (ac[2], .18)):
            p.pon('cuerdas', cuerdas(m, COMPAS, 1.1, 800), t, v)
        for i, m in enumerate([bajo + 12, ac[0], ac[2], ac[0] + 12, ac[2] , ac[1]]):
            p.pon('arpa', nivel(arp.nota(m, 3), 0.75 if i == 0 else 0.45), h(t + [0, 3, 6, 8, 11, 14][i], 0.016), 1, 0.35 + 0.06 * i)
        if c >= 4:
            p.pon('kalimba', nivel(kal.nota(ac[2] + 12, 2), 0.5), h(t + 4), 1, 0.7)
            p.pon('kalimba', nivel(kal.nota(ac[0] + 12, 2), 0.4), h(t + 10), 1, 0.6)
            p.pon('bombo', bombo(52), h(t), 0.6)
    frase(p, fla, LEA, 0.9, 0.5, 'flauta', octava=1)
    return p.mezcla({'cuerdas': .6, 'arpa': .36, 'kalimba': .2, 'flauta': .30, 'bombo': .3}, {'flauta': .6, 'arpa': .4, 'kalimba': .5, 'cuerdas': .3}, 3.2, 2800)


# ---------- frases cortas ----------
def corta(notas, seg, extra=None):
    # notas: (segundo, instrumento, nota, fuerza, duración)
    s = np.zeros((int(seg * R), 2))

    def pon(x, t, v, pan=0.5):
        x = x[:, None] * [np.sqrt(1 - pan), np.sqrt(pan)] if x.ndim == 1 else x
        i = int(t * R)
        n = min(len(x), len(s) - i)
        s[i:i + n] += x[:n] * v
    for t, ins, m, v, d in notas:
        if ins in ('f', 'c'):
            pon(nivel(orillas((fla if ins == 'f' else cla).nota(m, d, 1 if ins == 'f' else 0), 0.04, 0.2), .8), t, v, .5)
        elif ins == 's':
            pon(cuerdas(m, d, 0.1 if d < 1 else 0.4, 1200), t, v)
        elif ins == 'b':
            pon(bombo(m), t, v)
        elif ins == 't':
            pon(TAIKO[m % len(TAIKO)], t, v)
        else:
            pon(nivel({'k': kal, 'a': arp, 'x': xil}[ins].nota(m, d), .8), t, v, .4 if ins == 'k' else .6)
    return orillas(espacio(s, 1.8, 0.22, 3500), 0.001, seg * 0.25)


FRASES = {
    'f_mision': lambda: corta([(0, 'k', 62, .5, 1.5), (.14, 'k', 69, .5, 1.5), (.28, 'k', 74, .6, 1.6), (.28, 'a', 50, .5, 2), (0, 's', 50, .25, 1.2)], 2.0),
    'f_hallazgo': lambda: corta([(0, 'a', 62, .5, 1.5), (.1, 'a', 65, .5, 1.5), (.2, 'k', 69, .6, 1.5), (.3, 'k', 76, .5, 1.5)], 1.6),
    'f_habil': lambda: corta([(0, 'b', 55, .7, 1), (0, 'k', 57, .5, 1), (.16, 'k', 64, .5, 1), (.32, 'k', 69, .6, 1.4), (.32, 'a', 45, .5, 2), (.1, 's', 57, .3, 1.1)], 1.9),
    'f_nivel': lambda: corta([(0, 't', 0, .7, 1), (.21, 't', 1, .5, 1), (.42, 't', 0, .9, 1), (.42, 's', 50, .4, 1.3), (.42, 's', 57, .35, 1.3), (.42, 'k', 74, .6, 1.5), (.56, 'k', 77, .5, 1.5), (.7, 'k', 81, .6, 1.6)], 2.4),
    'f_capitulo': lambda: corta([(0, 'b', 46, 1, 1), (0, 's', 38, .5, 3), (0, 's', 45, .4, 3), (0, 's', 53, .3, 3), (.35, 'f', 62, .55, .7), (.95, 'f', 65, .5, .35), (1.25, 'f', 69, .65, 1.6), (0, 'a', 38, .6, 3)], 4.0),
    'f_jefe': lambda: corta([(0, 't', 0, 1, 1), (0, 'b', 40, 1, 1), (.42, 't', 0, .8, 1), (.42, 'b', 40, .8, 1), (.84, 'b', 40, 1, 1), (.84, 't', 0, 1, 1), (.84, 's', 38, .8, 2.2), (.84, 's', 39, .5, 2.2), (.84, 's', 50, .5, 2.2), (.84, 'c', 50, .7, 2)], 4.0),
    'f_caer': lambda: corta([(0, 'b', 44, 1, 1), (0, 's', 38, .5, 2.4), (0, 's', 46, .35, 2.4), (.2, 'c', 57, .6, .7), (.9, 'c', 53, .55, .6), (1.5, 'c', 50, .6, 1.5)], 3.6),
    'f_victoria': lambda: corta([(0, 't', 0, .7, 1), (0, 's', 50, .4, 2.4), (0, 's', 57, .35, 2.4), (0, 's', 66, .3, 2.4), (0, 'f', 69, .6, .5), (.42, 'f', 74, .7, 1.9), (0, 'a', 50, .5, 2), (.2, 'a', 57, .5, 2), (.42, 'a', 66, .5, 2)], 3.6),
}
PIEZAS = {'musica_dia': explora_dia, 'musica_noche': explora_noche, 'musica_peligro': peligro, 'musica_pelea': pelea, 'musica_jefe': jefe, 'musica_tema': tema}
VOL = {'musica_dia': .13, 'musica_noche': .11, 'musica_peligro': .17, 'musica_pelea': .23, 'musica_jefe': .25, 'musica_tema': .14}


def hacer(n):
    global rng
    rng = np.random.default_rng(sum(map(ord, n)))
    x = PIEZAS[n]() if n in PIEZAS else FRASES[n]()
    x = banda(x, 32) if n in FRASES else x
    if n in PIEZAS:
        e = np.sqrt((x ** 2).mean())
        guarda(SAL, n, x / e * VOL[n] * 0.62, 2)
    else:
        m = np.abs(x).max(1)
        fin = len(x) - np.argmax(m[::-1] > m.max() * 10 ** (-34 / 20))
        guarda(SAL, n, nivel(orillas(x[:fin], 0.001, 0.4), .3), 1.5)
    return n


if __name__ == '__main__':
    os.makedirs(SAL, exist_ok=True)
    from concurrent.futures import ProcessPoolExecutor
    with ProcessPoolExecutor(4) as e:
        for n in e.map(hacer, sys.argv[3:] or list(PIEZAS) + list(FRASES)):
            print('listo', n, flush=True)
