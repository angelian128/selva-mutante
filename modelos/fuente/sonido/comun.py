# Piezas que comparten fabricar.py y musica.py: leer, limpiar, filtrar, dar espacio y guardar.
import os, subprocess
import numpy as np
from scipy import signal

R = 44100


def lee(ruta, ini=0.0, dur=None, canales=1):
    c = ['ffmpeg', '-v', 'error'] + (['-ss', str(ini)] if ini else []) + ['-i', ruta]
    c += (['-t', str(dur)] if dur else []) + ['-ac', str(canales), '-ar', str(R), '-f', 'f32le', '-']
    x = np.frombuffer(subprocess.run(c, capture_output=True, check=True).stdout, '<f4').astype(float)
    if len(x) == 0:
        raise ValueError('sin sonido: ' + ruta)
    return x if canales == 1 else x.reshape(-1, canales)


def banda(x, grave=None, agudo=None, orden=2):
    if grave:
        x = signal.sosfiltfilt(signal.butter(orden, grave, 'hp', fs=R, output='sos'), x, axis=0)
    if agudo:
        x = signal.sosfiltfilt(signal.butter(orden, agudo, 'lp', fs=R, output='sos'), x, axis=0)
    return x


def limpia(x, fuerza=2.0, piso=0.06, cuantil=0.25):
    # baja el ruido constante de una grabación de campo: lo que casi siempre está ahí, en cada frecuencia
    f, t, s = signal.stft(x, R, nperseg=2048, noverlap=1536)
    m = np.abs(s)
    ruido = np.quantile(m, cuantil, axis=1, keepdims=True)
    g = np.clip(1 - (fuerza * ruido / np.maximum(m, 1e-9)) ** 2, piso, 1)
    g = signal.convolve2d(g, np.ones((3, 5)) / 15, 'same', 'symm')
    return signal.istft(s * g, R, nperseg=2048, noverlap=1536)[1][:len(x)]


def tono(x, k):
    # k > 1 más agudo y corto; k < 1 más grave y largo
    n = int(len(x) / k)
    return np.interp(np.arange(n) * k, np.arange(len(x)), banda(x, agudo=min(20000, R / 2 / k * 0.9)) if k > 1 else x)


def fuerza_max(x, ms=50):
    m = x if x.ndim == 1 else np.sqrt((x ** 2).mean(1))
    n = max(1, int(R * ms / 1000))
    return np.sqrt(np.convolve(m ** 2, np.ones(n) / n, 'same').max())


def recorta(x, abre=-32, cierra=-42, entra=0.003, sale=0.03):
    n = 220
    e = np.sqrt(np.convolve(x ** 2, np.ones(n) / n, 'same'))
    p = e.max()
    a = np.argmax(e > p * 10 ** (abre / 20))
    b = len(x) - np.argmax(e[::-1] > p * 10 ** (cierra / 20))
    return orillas(x[max(0, a - 60):b].copy(), entra, sale)


def orillas(x, entra=0.005, sale=0.05):
    x = np.array(x, float)
    i, j = min(int(entra * R), len(x) // 2), min(int(sale * R), len(x) // 2)
    e = np.ones(len(x))
    e[:i] = np.linspace(0, 1, i) ** 0.5
    e[len(x) - j:] = np.cos(np.linspace(0, np.pi / 2, j)) ** 2
    return x * (e if x.ndim == 1 else e[:, None])


def suma(*capas):
    # cada capa: (sonido, segundo en que entra, volumen)
    n = max(int(t * R) + len(x) for x, t, v in capas)
    s = np.zeros((n,) + capas[0][0].shape[1:])
    for x, t, v in capas:
        i = int(t * R)
        s[i:i + len(x)] += x * v
    return s


def nivel(x, v=1.0):
    return x / max(fuerza_max(x), 1e-9) * v


def espacio(x, seg=0.9, mezcla=0.18, brillo=3500, semilla=1, estereo=False):
    # eco corto y oscuro, como el de una selva cerrada
    rng = np.random.default_rng(semilla)
    n = int(seg * 1.3 * R)
    canales = 2 if estereo or x.ndim == 2 else 1
    ir = rng.standard_normal((n, canales)) * np.exp(-6.9 * np.arange(n) / R / seg)[:, None]
    ir[:int(0.012 * R)] = 0
    ir = banda(ir, 180, brillo)
    ir /= np.sqrt((ir ** 2).sum(0))
    y = x if x.ndim == 2 else np.repeat(x[:, None], canales, 1)
    mojado = signal.fftconvolve(y, ir, axes=0)
    seco = np.pad(y, ((0, len(mojado) - len(y)), (0, 0)))
    s = seco * (1 - mezcla) + mojado * mezcla
    return s if canales == 2 else s[:, 0]


def vuelta(x, largo, cruce=2.0):
    # corta un tramo que se repite sin que se note la unión
    n, c = int(largo * R), int(cruce * R)
    y = x[:n + c].copy()
    k = np.linspace(0, np.pi / 2, c)
    k = k if x.ndim == 1 else k[:, None]
    y[:c] = y[:c] * np.sin(k) + y[n:n + c] * np.cos(k)
    return y[:n]


def tope(x, techo=0.82):
    # redondea solo los picos que se pasan
    m = np.abs(x) / techo
    return np.where(m > 0.7, np.sign(x) * techo * (0.7 + 0.3 * np.tanh((m - 0.7) / 0.3)), x)


def guarda(carpeta, nombre, x, calidad=2, hz=R):
    x = tope(np.asarray(x))
    ruta = os.path.join(carpeta, nombre + '.ogg')
    c = ['ffmpeg', '-y', '-v', 'error', '-f', 'f32le', '-ar', str(R), '-ac', str(1 if x.ndim == 1 else x.shape[1]), '-i', '-',
         '-ar', str(hz), '-c:a', 'libvorbis', '-q:a', str(calidad), '-map_metadata', '-1', '-fflags', '+bitexact', '-flags:a', '+bitexact', ruta]
    subprocess.run(c, input=x.astype('<f4').tobytes(), check=True)
