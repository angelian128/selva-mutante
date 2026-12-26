# Arma los efectos y ambientes del juego a partir de grabaciones CC0 (lista y direcciones en fuentes.txt).
# Uso: python3 fabricar.py <carpeta con las grabaciones> <carpeta de salida> [nombres...]
import glob, os, sys
import numpy as np
from comun import *

F, SAL = sys.argv[1], sys.argv[2]
SOLO = sys.argv[3:]
rng = np.random.default_rng(12)


def f(patron):
    l = sorted(glob.glob(os.path.join(F, 'oga', patron), recursive=True))
    if not l:
        raise FileNotFoundError(patron)
    return l


def campo(n, ini=0.0, dur=None, canales=1):
    return lee(os.path.join(F, 'inat', n), ini, dur, canales)


def sale(grupo, lista, v=0.32, calidad=2):
    for i, x in enumerate(lista):
        # el eco que ya no se oye solo ocuparía memoria
        x = recorta(x, -60, -36, 0.001, min(0.25, len(x) / R * 0.2))
        guarda(SAL, grupo + (str(i) if i else ''), nivel(x, v), calidad)


def ruido(seg, grave, agudo):
    return nivel(banda(rng.standard_normal(int(seg * R)), grave, agudo), 1.0)


def golpe_grave(f0, f1, seg):
    t = np.arange(int(seg * R)) / R
    fr = f1 + (f0 - f1) * np.exp(-t * 28)
    return np.sin(2 * np.pi * np.cumsum(fr) / R) * np.exp(-t * 6.9 / seg) * np.minimum(t * 400, 1)


def cristal(seg, base, n=7):
    # campanitas desafinadas: la voz de lo mutante
    t = np.arange(int(seg * R)) / R
    return sum(np.sin(2 * np.pi * base * k * t + k) * np.exp(-t * (3 + 1.2 * i)) / (1 + i) for i, k in enumerate((1, 1.52, 2.27, 2.94, 3.76, 4.58, 5.9)[:n]))


# ---------- pasos ----------
def pasos():
    arena = [recorta(lee(x)) for x in f('fantozzi/x/*/flac/*Sand*')]
    piedra = [recorta(lee(x)) for x in f('fantozzi/x/*/flac/*Stone*')]
    hoja = [recorta(banda(lee(x), 300)) for x in f('kdd/x/leaves*')]
    lodo = [recorta(lee(f(f'mud/x/mud_{n}.ogg')[0])) for n in ('02', '06', '10', '15', '20')]
    mojado = [recorta(lee(x)) for x in f('cien2/x/**/*footstep_wet*')]
    salpica = [recorta(lee(f(f'agua40/x/splash_{n}.ogg')[0]))[:int(0.5 * R)] for n in ('02', '08', '11', '13', '15')]
    peso = golpe_grave(110, 62, 0.11)
    sale('paso_hojas', [suma((nivel(banda(arena[i], 250, 7500), 0.8), 0, 1), (nivel(hoja[i % 2], 1), 0.015 * (i % 3), 0.75), (peso, 0, 0.22)) for i in range(6)], 0.24)
    sale('paso_arena', [suma((nivel(banda(arena[(i * 2 + 1) % 6], 180, 3200), 1), 0, 1), (peso, 0, 0.25)) for i in range(4)], 0.22)
    sale('paso_lodo', [suma((nivel(banda(lodo[i], 120, 5200), 1), 0, 0.8), (nivel(mojado[i % 3], 1), 0.02, 0.45), (peso, 0, 0.3)) for i in range(5)], 0.24)
    sale('paso_roca', [suma((nivel(banda(x, 120, 9000), 1), 0, 1), (peso, 0, 0.28)) for x in piedra[:5]], 0.24)
    sale('paso_agua', [orillas(suma((nivel(banda(x, 200, 7000), 1), 0, 1), (nivel(lodo[i], 1), 0, 0.25)), 0.004, 0.14) for i, x in enumerate(salpica)], 0.26)
    sale('caida', [suma((nivel(banda(arena[i], 150, 6000), 1), 0, 0.8), (golpe_grave(125, 48, 0.22), 0, 0.9), (nivel(hoja[i % 2], 1), 0.03, 0.5)) for i in range(2)], 0.34)
    grande = [lee(f(f'agua40/x/splash_{n}.ogg')[0]) for n in ('05', '07', '11')]
    sale('chapoteo', [espacio(recorta(banda(x, 130, 9000)), 0.5, 0.12) for x in grande], 0.34)
    # ramas y hojas al rodar o al pasar entre las matas
    sale('roce', [orillas(suma((nivel(hoja[i % 2], 1), 0, 1), (nivel(tono(hoja[(i + 1) % 2], 0.85), 1), 0.09, 0.8), (nivel(banda(arena[i + 2], 400), 1), 0.05, 0.5)), 0.02, 0.12) for i in range(3)], 0.22)


# ---------- arco, machete y golpes ----------
def armas():
    aire = [recorta(banda(lee(x), 200, 9000)) for x in f('bow/x/*/swish_*') + f('swosh/x/swosh-1[1247].flac')]
    cuerda = recorta(banda(lee(f('bow/x/*/Bow.wav')[0]), 90))
    lena = [recorta(lee(x)) for x in f('kenney/x/OGG/creak[12].ogg')]
    cuero = recorta(lee(f('kenney/x/OGG/handleSmallLeather.ogg')[0]))
    tela = [recorta(banda(lee(x), 120)) for x in f('kenney/x/OGG/cloth[1-4].ogg')]
    carne = [recorta(lee(f(f'mud/x/mud_{n}.ogg')[0])) for n in ('05', '08', '14', '24')]
    puno = [recorta(lee(f(f'hits/x/hits/hit{n}.mp3.flac')[0]))[:int(0.5 * R)] for n in ('03', '10', '14', '17', '30')]
    madera = [recorta(lee(f(f'madera/x/**/wood_hit_{n}.ogg')[0])) for n in ('03', '04', '06', '08')]
    t = np.arange(int(0.34 * R)) / R

    def vibra(f0):
        return sum(np.sin(2 * np.pi * f0 * k * t * (1 + 0.004 * np.exp(-t * 20))) * np.exp(-t * (11 + 7 * k)) / k for k in (1, 2, 3, 4.1)) * np.minimum(t * 900, 1)
    # al tensar: madera que cruje y cuero que se estira, cada vez más agudo
    sale('tensa', [orillas(suma((nivel(cuero, 1), 0, 0.5), (nivel(tono(lena[i], 0.72), 1), 0.08, 0.55), (nivel(tono(lena[1 - i], 0.9), 1), 0.3, 0.35)), 0.02, 0.15)[:int(0.8 * R)] for i in range(2)], 0.2)
    sale('arco', [espacio(suma((nivel(cuerda, 1), 0, 0.9), (vibra(fr), 0, 0.45), (nivel(tono(aire[i], 1.25), 1), 0.015, 0.5)), 0.6, 0.1) for i, fr in enumerate((98, 104, 93))], 0.36)
    sale('clava', [suma((nivel(puno[i], 1), 0, 0.7), (nivel(carne[i], 1), 0.004, 0.75), (nivel(tono(madera[2], 1.2), 1), 0, 0.3)) for i in range(3)], 0.36)
    sale('clava_madera', [suma((nivel(madera[i], 1), 0, 1), (vibra(170 + 30 * i)[:int(0.22 * R)], 0.004, 0.35)) for i in range(3)], 0.32)
    sale('clava_suelo', [suma((nivel(banda(puno[3 + i], 60, 2500), 1), 0, 0.8), (nivel(tono(carne[i], 0.8), 1), 0, 0.3), (nivel(madera[3], 1), 0, 0.3)) for i in range(2)], 0.26)
    sale('tajo', [suma((nivel(x, 1), 0, 1), (nivel(tono(x, 0.7), 1), 0, 0.4)) for x in aire[:3]], 0.28)
    sale('tajo_fuerte', [suma((nivel(tono(aire[3 + i], 0.62), 1), 0, 1), (nivel(aire[i], 1), 0.05, 0.6)) for i in range(2)], 0.34)
    filo = [recorta(lee(x)) for x in f('kenney/x/OGG/knifeSlice*.ogg')]
    sale('corte', [suma((nivel(puno[i], 1), 0, 0.75), (nivel(carne[(i + 1) % 4], 1), 0.01, 0.8), (nivel(filo[i % 2], 1), 0, 0.3)) for i in range(3)], 0.38)
    sale('herida', [suma((nivel(puno[i + 1], 1), 0, 1), (golpe_grave(95, 44, 0.24), 0, 0.8), (nivel(tela[i], 1), 0.03, 0.3)) for i in range(3)], 0.38)
    sale('esquiva', [suma((nivel(tono(aire[i], 0.8), 1), 0, 0.6), (nivel(tela[i], 1), 0.05, 0.7), (nivel(tela[i + 2], 1), 0.24, 0.5)) for i in range(2)], 0.26)
    sale('equipa', [suma((nivel(tela[1], 1), 0, 0.6), (nivel(cuero, 1), 0.06, 0.8), (nivel(tono(madera[2], 0.8), 1), 0.16, 0.25))], 0.26)
    sale('perfecta', [espacio(suma((nivel(tono(aire[1], 0.5), 1), 0, 0.8), (cristal(0.9, 587, 4), 0.05, 0.16)), 1.0, 0.25)], 0.32)
    # remate y punto débil: golpe seco con peso
    sale('critico', [suma((nivel(puno[i], 1), 0, 0.8), (golpe_grave(120, 38, 0.4), 0, 1), (nivel(carne[i], 1), 0.01, 0.5)) for i in range(2)], 0.42)
    vid = [recorta(lee(x)) for x in f('cien2/x/**/*glass_0[1-4].ogg')]
    sale('cristal', [suma((nivel(tono(vid[i], 0.85), 1), 0, 0.7), (cristal(0.6, 830 + 90 * i), 0, 0.22), (nivel(puno[i], 1), 0, 0.4)) for i in range(3)], 0.32)
    sale('rompe_cristal', [espacio(suma((nivel(vid[i], 1), 0, 0.8), (nivel(tono(vid[i + 1], 0.6), 1), 0.03, 0.8), (cristal(1.3, 415), 0, 0.35), (golpe_grave(140, 36, 0.5), 0, 1)), 1.0, 0.2) for i in range(2)], 0.42)


# ---------- animales ----------
def corta(x, i, j):
    return x[int(i * R):int(j * R)]


def aves():
    t1 = banda(campo('27607.mp3', 4, 6), 900, 9000)
    t2 = banda(campo('2258800.wav', 6.6, 3.6), 900, 9000)
    lim = limpia(t1, 2.2)
    lejos = dict(seg=1.3, mezcla=0.22, brillo=4200)
    sale('tucan', [espacio(orillas(corta(lim, a, b), 0.02, 0.1), **lejos) for a, b in ((0.25, 1.35), (1.5, 2.75), (3.1, 4.4))], 0.26)
    sale('tucan_lejos', [espacio(orillas(corta(limpia(t2, 2.4), a, b), 0.03, 0.1), 1.8, 0.4, 3200) for a, b in ((0.1, 1.4), (2.5, 3.4))], 0.24)
    g = limpia(banda(campo('2258769.wav'), 600, 10000), 2)
    sale('guacamaya', [espacio(orillas(corta(g, a, b), 0.02, 0.12), **lejos) for a, b in ((0.2, 1.42), (1.45, 3.15))], 0.28)
    l = limpia(banda(campo('606337.wav'), 700, 9000), 2)
    sale('loro', [espacio(orillas(corta(l, a, b), 0.02, 0.1), **lejos) for a, b in ((0.15, 0.6), (1.08, 1.85), (3.7, 4.95))], 0.26)
    o = limpia(banda(campo('853973.m4a', 0.2, 1.75), 450, 11000), 1.8)
    o2 = limpia(banda(campo('1729119.m4a', 12.0, 1.7), 700, 11000), 2.4)
    sale('oropendola', [espacio(orillas(x, 0.08, 0.15), 1.6, 0.3, 4500) for x in (o, o2)], 0.24)
    ti = limpia(banda(campo('332486.m4a', 1, 9.5), 1500, 2500, 4), 3, 0.02)
    sale('tinamu', [espacio(orillas(corta(ti, a, b), 0.08, 0.2), 2.0, 0.4, 3000) for a, b in ((1.1, 2.3), (4.7, 5.8))], 0.2)
    ni = limpia(banda(campo('857966.wav', 0.8, 2.2), 350, 1600, 3), 2, 0.03)
    sale('nictibio', [espacio(orillas(ni, 0.15, 0.4), 2.2, 0.4, 2000)], 0.28)


def fauna():
    a = limpia(banda(campo('1682300.m4a', 0.9, 4.0), 160, 3200), 1.8)
    c = limpia(banda(campo('1847253.mp3', 9.8, 5.0), 130, 5000), 1.6)
    sale('mono', [espacio(orillas(x[:int(3.0 * R)], 0.2, 0.7), 1.8, 0.28, 2500) for x in (a, c)], 0.34)
    r = limpia(banda(campo('155380.mp3', 4, 12), 350, 5000), 2.6, 0.03)
    sale('rana', [espacio(orillas(corta(r, x - 0.06, x + 0.28), 0.01, 0.08), 0.9, 0.2) for x in (1.16, 3.46, 6.4)], 0.28)
    s = limpia(banda(campo('922620.wav', 11.2, 2.8), 350, 2400, 3), 1.2, 0.05, 0.05)
    sale('sapo', [espacio(orillas(s, 0.25, 0.7), 1.2, 0.25)], 0.22)
    v = banda(campo('557656.mp3'), 260, 9500)
    sale('venado', [espacio(recorta(corta(v, x, y), -26, -30, 0.005, 0.12), 1.0, 0.15) for x, y in ((0.7, 1.35), (2.98, 3.6), (7.2, 7.85))], 0.34)
    cer = f('perro/*')[0]
    g = banda(lee(cer), 70, 7000)
    gr = [recorta(lee(f(f'cre2/x/grunt_{n}.ogg')[0])) for n in ('06', '09')]
    sale('pecari', [suma((nivel(tono(g, k), 1), 0, 1), (nivel(gr[i], 1), 0.05, 0.4)) for i, k in enumerate((1.12, 0.95))], 0.3)
    # el tapir silba y el carpincho ladra agudo: se hacen con código porque no hay grabación libre
    def silbo(seg, puntos):
        t = np.linspace(0, 1, int(seg * R))
        fr = np.interp(t, *puntos) * (1 + 0.006 * np.sin(2 * np.pi * 9 * t * seg))
        p = 2 * np.pi * np.cumsum(fr) / R
        aire = banda(rng.standard_normal(len(t)), 1500, 5000)
        return (np.sin(p) + 0.18 * np.sin(2 * p) + 0.10 * aire) * np.sin(np.pi * t) ** 0.6
    sale('tapir', [espacio(silbo(0.75, ([0, 0.3, 0.7, 1], q)), 1.1, 0.22) for q in ([1500, 2300, 1900, 1250], [1700, 2100, 2300, 1500])], 0.2)
    sale('carpincho', [espacio(suma(*[(silbo(0.09, ([0, 0.4, 1], [620 * k, 1050 * k, 560 * k])), 0.17 * i, 1 - 0.2 * i) for i in range(n)]), 0.8, 0.18) for n, k in ((2, 1.0), (3, 1.1))], 0.22)


def fieras():
    leon = lee(os.path.join(F, 'inat', '1590301.mp3'))
    leon = banda(leon, 45, 7000)
    toses = [orillas(corta(leon, a, b), 0.02, 0.09) for a, b in ((0.02, 0.6), (1.25, 1.9), (2.38, 3.05))]
    cortas = [orillas(corta(leon, a, b), 0.02, 0.08) for a, b in ((3.45, 3.75), (4.08, 4.35), (4.72, 5.0), (5.42, 5.72))]
    s4 = banda(lee(f('snarl4/*')[0]), 90, 9000)
    s1 = banda(lee(f('snarl1/*')[0]), 90, 9000)
    zarpa = [orillas(corta(s4, a, b), 0.02, 0.12) for a, b in ((3.25, 4.3), (8.75, 9.9), (12.5, 13.9), (15.0, 15.8))]
    bajo = [recorta(lee(x)) for x in f('beasts/x/*/Beast Growl [235].wav')]
    # felinos: tos de león más aguda (un jaguar es más chico) y un bufido encima
    sale('felino', [suma((nivel(tono(zarpa[i], 0.86), 1), 0, 0.55), (nivel(tono(toses[i % 3], 1.12), 1), 0, 0.85)) for i in range(3)], 0.4)
    # el "aserrado" del jaguar: toses seguidas, cada vez más suaves
    sale('jaguar', [espacio(suma(*[(nivel(tono((toses + cortas)[(i + k) % 7], 1.15 - 0.05 * k), 1), 0.52 * i, v) for i, v in enumerate((0.6, 0.9, 1, 0.8, 0.5))]), 1.0, 0.15, 2500) for k in range(2)], 0.4)
    sale('ronca', [espacio(orillas(suma((nivel(tono(bajo[i], 1.05), 1), 0, 0.7), (nivel(tono(corta(s1, a, b), 0.7), 1), 0.1, 0.45)), 0.15, 0.4), 0.8, 0.12) for i, (a, b) in enumerate(((0.2, 1.7), (4.8, 6.4)))], 0.32)
    # mutantes: la misma fiera más grave, doblada, con cristal que vibra dentro
    def mutar(x, k, base):
        y = suma((nivel(tono(x, k), 1), 0, 0.9), (nivel(tono(x, k * 0.74), 1), 0.02, 0.7))
        t = np.arange(len(y)) / R
        env = np.convolve(np.abs(y), np.ones(1800) / 1800, 'same')
        timbre = sum(np.sin(2 * np.pi * base * q * t + q) / (i + 1) for i, q in enumerate((1, 1.52, 2.27, 2.94)))
        return np.tanh(1.5 * y * (1 + 0.35 * np.sin(2 * np.pi * 43 * t))) + env * timbre * 0.55
    sale('mutante', [espacio(mutar(suma((nivel(zarpa[i], 1), 0, 0.7), (nivel(toses[i % 3], 1), 0, 0.8)), 0.8, 311 + 40 * i), 1.0, 0.15) for i in range(3)], 0.42)
    sale('mutante_ruge', [espacio(mutar(suma((nivel(tono(zarpa[2], 0.75), 1), 0, 0.7), (nivel(tono(toses[1 + i], 0.8), 1), 0, 1), (nivel(tono(toses[2 - i], 0.7), 1), 0.55, 0.8)), 0.84, 277), 1.5, 0.22) for i in range(2)], 0.45)
    grande = suma((nivel(tono(toses[1], 0.62), 1), 0, 0.8), (nivel(tono(toses[2], 0.5), 1), 0.35, 1), (nivel(tono(toses[0], 0.46), 1), 1.1, 0.9), (nivel(tono(bajo[1], 0.7), 1), 0.1, 0.5), (nivel(tono(zarpa[2], 0.55), 1), 0.2, 0.4))
    sale('rugido', [espacio(orillas(mutar(grande, 0.95 - 0.09 * i, 208), 0.05, 0.6), 1.6, 0.22, 2600) for i in range(1)], 0.5)
    # caimán: bufido largo y retumbo que casi se siente más que se oye
    def bufa(seg, k):
        t = np.arange(int(seg * R)) / R
        e = np.interp(t, [0, 0.15 * seg, 0.6 * seg, seg], [0, 1, 0.7, 0])
        return (nivel(banda(rng.standard_normal(len(t)), 350, 3800), 0.5) + nivel(np.resize(tono(bajo[0], k), len(t)), 0.9)) * e * (1 + 0.4 * np.sin(2 * np.pi * 19 * t))
    sale('caiman', [suma((bufa(1.2, 0.62 - 0.08 * i), 0, 1), (nivel(puntazo(), 1), 0.02, 0.5)) for i in range(2)], 0.4)
    ci = limpia(banda(campo('1718954.wav', 4.0, 8.0), 220, 5000), 1.8)
    sale('ciervo_mutante', [espacio(mutar(orillas(corta(ci, a, b), 0.05, 0.15), 0.9, 370), 1.6, 0.22) for a, b in ((0.15, 1.05), (2.2, 3.35))], 0.4)


def puntazo():
    m = [recorta(lee(f(f'madera/x/**/wood_hit_{n}.ogg')[0])) for n in ('08', '09')]
    return suma((nivel(m[0], 1), 0, 1), (nivel(m[1], 1), 0.012, 0.6))


# ---------- ambientes: tramos que se repiten ----------
def ambientes():
    seg, n = 12.5, int(18 * R)

    def capa(x, v, corre=0.0):
        x = nivel(x, 1)
        x = np.resize(vuelta(x, len(x) / R - 1.05, 1.0), n + int(corre * R))[int(corre * R):]
        e = np.sqrt(np.convolve(x ** 2, np.ones(R // 4) / (R // 4), 'same'))
        return x / np.maximum(e / np.median(e), 0.5) * v  # sin subidas ni bajadas que delaten la vuelta

    def abre(x, y):  # izquierda y derecha distintas
        return np.c_[x + 0.35 * y, y + 0.35 * x]
    aire = lambda v, g, a: np.c_[ruido(18, g, a), ruido(18, g, a)] * v
    onda = lambda c, h=0.0: (1 + 0.35 * np.sin(2 * np.pi * np.arange(n) / R / seg * c + h))[:, None]
    # de día: hojas que se mueven, insectos suaves y aves lejanas sin ninguna que se reconozca al repetirse
    amaz = banda(campo('1683228.m4a'), 1200, 8500)
    sar = banda(campo('2187147.m4a', 0, 8), 3000, 8500)
    chic = banda(campo('566560.mp3', 12, 18), 5000, 9500)
    pajaro = limpia(banda(campo('1825811.m4a', 3.5, 9), 1500, 9000), 1.0, 0.2)
    dia = abre(capa(sar, 0.10), capa(sar, 0.10, 3.7)) * onda(2) + abre(capa(amaz, 0.07), capa(amaz, 0.07, 7.1)) + abre(capa(pajaro, 0.05), capa(pajaro, 0.05, 4.3))
    dia += aire(0.10, 250, 1600) * onda(3) + aire(0.035, 2000, 7000) * onda(3, 0.6)
    dia = banda(dia, None, 5500, 1)
    guarda(SAL, 'selva_dia', nivel(vuelta(dia, seg), 0.17), 1)
    cig = abre(capa(chic, 0.12), capa(chic, 0.12, 6.2)) * onda(2, 1.0) + abre(capa(banda(campo('2187363.m4a', 1, 4), 6000, 10000), 0.05), capa(chic, 0.03, 9))
    guarda(SAL, 'cigarras', nivel(vuelta(cig, 8), 0.12), 1)
    # de noche: ranitas, grillos y el fondo grave del monte
    r1 = banda(campo('1680112.m4a'), 2200, 8000)
    r2 = banda(campo('1559053.m4a'), 600, 7500)
    gri = banda(campo('1981145.m4a', 0, 9.5), 3300, 7500)
    nic = banda(campo('2082691.m4a'), 4000, 8500)
    noche = abre(capa(r2, 0.10), capa(r2, 0.10, 5.3)) + abre(capa(gri, 0.07), capa(nic, 0.05, 2.9)) * onda(2) + abre(capa(r1, 0.03), capa(r1, 0.03, 3.1)) * onda(1, 2.0) + aire(0.07, 150, 700) * onda(3)
    noche = banda(noche, None, 5500, 1)
    guarda(SAL, 'selva_noche', nivel(vuelta(noche, seg), 0.17), 1)
    rio = banda(lee(f('river/*.wav')[0], 12, 15, 2), 160, 11000)
    guarda(SAL, 'agua', nivel(vuelta(rio, 6.5), 0.2), 1)
    ll = banda(lee(f('trueno/*')[0], 1.0, 17, 2), 150)
    vieja = lee(os.path.join(F, 'viejos', 'lluvia.mp3'))
    vieja = np.resize(vieja, len(ll) + R * 5)
    ll = ll / fuerza_max(ll) + 0.8 * np.c_[vieja[:len(ll)], vieja[R * 5:]] / fuerza_max(vieja)
    guarda(SAL, 'viento', nivel(vuelta(lee(os.path.join(F, 'viejos', 'viento.mp3')), 5.5), 0.2), 1)
    guarda(SAL, 'lluvia', nivel(vuelta(ll, 6.5), 0.22), 1)
    # lo contaminado: zumbido hondo con cristales
    t = np.arange(10 * R) / R
    z = sum(np.sin(2 * np.pi * q * t + np.sin(2 * np.pi * t / 8 * k)) / (1 + i) for i, (q, k) in enumerate(((110, 1), (110.25, 2), (165, 1), (220.5, 3), (55, 1))))
    viz = sum(np.sin(2 * np.pi * q * t) * (0.5 + 0.5 * np.sin(2 * np.pi * t / 8 * k + q)) for q, k in ((622, 2), (932, 3), (1398, 5), (1866, 4)))
    guarda(SAL, 'contaminado', nivel(vuelta(np.c_[z + 0.10 * viz, z + 0.10 * np.roll(viz, R * 2)] + 0.6 * np.c_[ruido(10, 150, 900), ruido(10, 150, 900)], 8), 0.16), 1)
    tr = lee(f('trueno/*')[0], 21.4, 11)
    tr = limpia(banda(tr, 35, 5000), 1.6, 0.03, 0.5)
    sale('trueno', [orillas(tr[:int(5.5 * R)], 0.01, 3.0)], 0.45, 1)


# ---------- avisos de ataque: cada golpe especial se reconoce sin ver al animal ----------
def avisos():
    # se distinguen por el ritmo y la altura, que es lo que llega entre el ruido de la pelea y en la bocina del teléfono
    arena = [recorta(lee(x)) for x in f('fantozzi/x/*/flac/*Sand*')]
    def subida(seg, a, b):
        t = np.arange(int(seg * R)) / R
        return t, 2 * np.pi * np.cumsum(a * (b / a) ** (t / seg)) / R
    # embestida: rasca el suelo dos veces y resopla
    rasca = [orillas(nivel(banda(tono(arena[i], 0.8), 250, 4500), 1)[:int(0.17 * R)], 0.004, 0.05) for i in (0, 2)]
    casco = nivel(golpe_grave(260, 130, 0.09), 1)
    bufido = ruido(0.22, 500, 3200) * np.sin(np.linspace(0, np.pi, int(0.22 * R))) ** 0.7
    sale('va_embiste', [suma((rasca[0], 0, 1), (casco, 0, 0.7), (rasca[1], 0.2, 1), (casco, 0.2, 0.7), (nivel(bufido, 1), 0.42, 0.9))], 0.42)
    # pisotón: un solo bramido hondo que crece hasta el golpe
    t, w = subida(0.68, 130, 330)
    crece = (t / 0.68) ** 1.6
    hondo = np.tanh(2.2 * (np.sin(w) + 0.8 * np.sin(2 * w) + 0.6 * np.sin(3 * w)) * (1 + 0.5 * np.sin(2 * np.pi * 27 * t)))
    sale('va_pisa', [orillas(nivel(hondo, 1) * crece + nivel(ruido(0.68, 150, 700), 0.5) * crece, 0.01, 0.04)], 0.42)
    # escupitajo: gárgaras, burbujas cada vez más seguidas y agudas
    capas = []
    for i, x in enumerate(np.cumsum([0, 0.11, 0.095, 0.08, 0.065, 0.055, 0.045])):
        u, g = subida(0.075, 260 + 75 * i, 620 + 170 * i)
        capas.append((np.sin(g) * np.sin(np.pi * u / 0.075) ** 0.6, x, 0.7 + 0.05 * i))
    baba = banda(lee(f('agua40/x/**/slime_03.ogg')[0]), 300, 5000)
    sale('va_escupe', [suma(*capas, (nivel(baba, 1)[:int(0.5 * R)], 0, 0.45))], 0.4)
    # salto: siseo agudo que se tensa y se corta de golpe
    t, w = subida(0.55, 900, 2300)
    sis = nivel(ruido(0.55, 2800, 9000), 1) * (0.55 + 0.45 * np.sign(np.sin(2 * np.pi * np.cumsum(18 + 40 * t) / R)))
    sale('va_salta', [orillas((sis * 0.8 + 0.45 * np.sin(w)) * (0.25 + 0.75 * t / 0.55), 0.01, 0.012)], 0.36)


# ---------- lugares: lo que solo se oye en la cueva, las ruinas, la estación y el pantano ----------
def lugares():
    # cascada: golpe hondo, cortina y salpicadura
    agua = banda(lee(f('river/*.wav')[0], 60, 6), 300, 9000)
    c = nivel(ruido(6, 70, 420), 0.55) + nivel(ruido(6, 500, 2600), 0.5) + nivel(ruido(6, 2600, 7500), 0.22)
    lenta = nivel(ruido(6, None, 6), 0.12)
    chorro = lee(f('cien2/x/**/*loop_water_02.ogg')[0], 0, 6)
    guarda(SAL, 'cascada', nivel(vuelta(c * (1 + np.clip(lenta, -0.3, 0.3)) + nivel(agua, 0.5) + nivel(banda(chorro, 200, 9000), 0.35), 3.5, 1.5), 0.26), 1)
    # viento que silba entre piedras: aire que pasa por tres huecos de distinto tamaño
    t = np.arange(int(6 * R)) / R
    v = nivel(ruido(6, 120, 700), 0.5)
    for q, h in ((233, 0.0), (349, 2.1), (466, 4.0)):
        v += nivel(signal.sosfilt(signal.butter(2, [q * 0.965, q * 1.035], 'bp', fs=R, output='sos'), rng.standard_normal(len(t))), 0.55) * (0.5 + 0.5 * np.sin(2 * np.pi * t / 3.5 + h)) ** 2
    guarda(SAL, 'viento_piedra', nivel(vuelta(v, 3.5, 1.5), 0.2), 1)
    # gota en un hueco de roca: la burbuja sube de tono y la cueva contesta
    gotas = []
    for q in (780, 1040, 1390):
        u = np.arange(int(0.09 * R)) / R
        g = np.sin(2 * np.pi * np.cumsum(q * (1 + 5 * u)) / R) * np.exp(-u * 55) * np.minimum(u * 1500, 1)
        g = suma((g, 0, 1), (nivel(ruido(0.01, 2500, 9000), 0.1), 0, 1))
        gotas.append(espacio(np.pad(g, (0, int(0.2 * R))), 1.1, 0.5, 5000, q)[:int(0.75 * R)])
    sale('gota', [orillas(x, 0.001, 0.35) for x in gotas], 0.2)
    # piedra pesada que gira sobre piedra y asienta
    n = int(0.85 * R)
    roce = np.resize(np.concatenate([lee(f(f'rpg80/x/**/stones_{k}.ogg')[0]) for k in ('02', '03')]), int(n * 0.55))
    roce = banda(tono(roce, 0.55)[:n], 60, 2600)
    e = np.abs(roce)
    roce = roce / np.maximum(np.sqrt(np.convolve(e ** 2, np.ones(R // 12) / (R // 12), 'same')), e.max() * 0.08)
    rasp = nivel(ruido(0.85, 90, 900), 1)[:len(roce)] * (0.6 + 0.4 * np.sign(np.sin(2 * np.pi * 23 * np.arange(len(roce)) / R)))
    fondo = orillas(nivel(roce, 0.8) + nivel(banda(rasp, 60, 1200), 0.6), 0.08, 0.1)
    sale('piedra_pesada', [espacio(suma((fondo, 0, 1), (golpe_grave(95, 44, 0.3), 0.8, 1.3), (nivel(tono(lee(f('rpg80/x/**/item_stone_02.ogg')[0]), 0.6), 1), 0.8, 0.7)), 0.4, 0.12)], 0.36)
    # tablas viejas: crujidos sueltos y pasos
    cru = [recorta(lee(f(f'madera/x/**/wood_squeak_{k}.ogg')[0])) for k in ('01', '02')]
    sale('cruje', [espacio(tono(banda(x, 120, 5000), 0.72), 0.35, 0.16) for x in cru], 0.2)
    tabla = [recorta(lee(f(f'kdd/x/wood0{k}.ogg')[0])) for k in (1, 2, 3)]
    peso = golpe_grave(150, 80, 0.12)
    sale('paso_madera', [orillas(suma((nivel(banda(x, 90, 6000), 1), 0, 1), (peso, 0, 0.35))[:int(0.32 * R)], 0.002, 0.12) for x in tabla], 0.24)
    # burbujas del agua enferma
    sale('burbuja', [tono(banda(recorta(lee(f(f'agua40/x/**/bubble_{k}.ogg')[0])), 90, 4000), 0.7)[:int(0.5 * R)] for k in ('01', '03')], 0.22)


# ---------- menús y avisos: madera y kalimba, las mismas de la música ----------
def menus():
    kal = {n: recorta(lee(os.path.join(F, 'fp', x))) for n, x in (('f', 'kal/x/Kalimba-SFZ-20190723/samples/F3_01.wav'),)}
    k = lambda midi, seg=0.5: orillas(tono(kal['f'], 2 ** ((midi - 53) / 12))[:int(seg * R)], 0.001, seg * 0.6)
    m = [recorta(lee(f(f'madera/x/**/wood_hit_{n}.ogg')[0])) for n in ('07', '05', '09', '03')]
    hoja = [recorta(lee(x)) for x in f('kenney/x/OGG/bookFlip[12].ogg')]
    tela = recorta(banda(lee(f('kenney/x/OGG/cloth2.ogg')[0]), 150))
    cuero = recorta(lee(f('kenney/x/OGG/handleSmallLeather2.ogg')[0]))
    sale('toque', [suma((nivel(tono(m[0], 1.3), 1), 0, 0.8), (k(74, 0.12), 0, 0.8))], 0.3)
    sale('pagina', [nivel(banda(x, 200), 1) for x in hoja], 0.22)
    sale('abre', [espacio(suma((nivel(tela, 1), 0, 0.5), (nivel(k(62), 1), 0.02, 0.5), (nivel(k(69), 1), 0.10, 0.6)), 0.7, 0.15)], 0.26)
    sale('cierra', [espacio(suma((nivel(cuero, 1), 0, 0.5), (nivel(k(69, 0.3), 1), 0.0, 0.45), (nivel(k(62, 0.4), 1), 0.08, 0.55)), 0.5, 0.12)], 0.24)
    sale('no', [suma((nivel(tono(m[1], 0.75), 1), 0, 1), (nivel(tono(m[1], 0.66), 1), 0.13, 0.9))], 0.32)
    sale('aviso', [suma((nivel(banda(tono(m[3], 0.8), 200), 1), 0, 0.5), (cristal(0.4, 1174, 3), 0, 0.5))], 0.34)


tareas = [pasos, armas, aves, fauna, fieras, ambientes, lugares, avisos, menus]
if __name__ == '__main__':
    os.makedirs(SAL, exist_ok=True)
    from concurrent.futures import ProcessPoolExecutor
    with ProcessPoolExecutor(4) as e:
        for t, r in [(t, e.submit(t)) for t in tareas if not SOLO or t.__name__ in SOLO]:
            r.result()
            print('listo', t.__name__, flush=True)
