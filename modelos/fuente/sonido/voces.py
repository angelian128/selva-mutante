# Graba con Piper las líneas de voces.txt. Hace varias tomas de cada una, las pasa por un reconocedor y se queda con la que mejor se entiende.
# Uso: python voces.py <carpeta con los .onnx> <carpeta de trabajo> <carpeta de salida> [tomas] [parte/partes]
# Necesita: piper-tts, faster-whisper, numpy, scipy, ffmpeg. Voces: es_MX-claude-high (Inés, Apache 2.0) y es_MX-ald-medium (cazador, Unlicense)
# El cazador se guarda con su tono natural; el juego lo baja (Estado.config.cazador), así no hay que tener dos juegos de archivos
import hashlib, json, os, re, sys, unicodedata, wave
import numpy as np
from comun import *

AQUI = os.path.dirname(os.path.abspath(__file__))
VOZ = {'i': ('es_MX-claude-high.onnx', 1.08, 0.6, 0.6), 'c': ('es_MX-ald-medium.onnx', 1.02, 0.5, 0.333)}
NUM = {'11': 'once', '3': 'tres', '4': 'cuatro', '2': 'dos', '1': 'uno'}


def clave(t):
    return hashlib.md5(t.encode()).hexdigest()[:10]


def lineas():
    for l in open(os.path.join(AQUI, 'voces.txt'), encoding='utf8'):
        if l[1:2] == '|':
            yield l[0], l[2:].rstrip('\n').replace('\\n', '\n')


def llano(t):
    t = ''.join(c for c in unicodedata.normalize('NFD', t.lower()) if unicodedata.category(c) != 'Mn')
    return ' '.join(NUM.get(p, p) for p in re.sub(r'[^a-z0-9ñ]+', ' ', t).split()).replace('sopilote', 'zopilote')


def error(a, b):
    # letras de diferencia entre lo escrito y lo oído, de 0 a 1
    a, b = llano(a).replace(' ', ''), llano(b).replace(' ', '')
    f = list(range(len(b) + 1))
    for i, x in enumerate(a):
        g = [i + 1]
        for j, y in enumerate(b):
            g.append(min(f[j + 1] + 1, g[j] + 1, f[j] + (x != y)))
        f = g
    return f[-1] / max(1, len(a))


def acaba(x, quien, r):
    x = signal.resample_poly(x, R, r)
    x = recorta(x, -38, -44, 0.004, 0.06)
    if quien == 'i':
        # bocina de radio: angosta, apretada y con un hilo de estática
        x = banda(x, 330, 3300, 3)
        x = nivel(x, 1)
        x = np.tanh(1.8 * x)
        n = banda(np.random.default_rng(len(x)).standard_normal(len(x) + int(0.3 * R)), 500, 3300)
        x = suma((nivel(x, 1), 0.12, 1), (nivel(n, 1), 0, 0.035))
        return orillas(nivel(x, 0.3), 0.03, 0.12)
    x = banda(x, 75, 9500)
    e = np.sqrt(np.convolve(x ** 2, np.ones(R // 8) / (R // 8), 'same'))
    x = x / np.maximum(e, e.max() * 0.25) ** 0.45  # empareja las sílabas para que se oiga sobre la selva
    return orillas(nivel(x, 0.3), 0.004, 0.08)


if __name__ == '__main__':
    import warnings; warnings.simplefilter('ignore')
    from piper_tts import PiperVoice, SynthesisConfig
    from faster_whisper import WhisperModel
    modelos, trabajo, salida = sys.argv[1:4]
    tomas = int(sys.argv[4]) if len(sys.argv) > 4 else 3
    k, n = map(int, (sys.argv[5] if len(sys.argv) > 5 else '0/1').split('/'))
    os.makedirs(trabajo, exist_ok=True); os.makedirs(salida, exist_ok=True)
    oye = WhisperModel('small', device='cpu', compute_type='int8', cpu_threads=1)
    voces = {q: PiperVoice.load(os.path.join(modelos, v[0])) for q, v in VOZ.items()}
    for q, t in list(lineas())[k::n]:
        c = clave(t)
        nota = os.path.join(trabajo, c + '.json')
        m = json.load(open(nota)) if os.path.exists(nota) else {'texto': t, 'quien': q, 'error': 9, 'tomas': 0}
        for i in range(tomas):
            if m['error'] <= 0.06 or t.strip('.') == '':
                break
            ruta = os.path.join(trabajo, c + '_x.wav')
            habla = t.replace('\n', ' ').replace('"', '').strip('.') + ('' if t.rstrip('."')[-1:] in '?!' else '.')
            if m['tomas'] >= 3 and m['tomas'] % 3:
                # las frases muy cortas le salen mal sueltas: van seguidas, y a ratos con un punto y coma
                habla = re.sub(r'\. (?=.)', ', ' if m['tomas'] % 3 == 1 else '; ', habla)
            with wave.open(ruta, 'wb') as w:
                voces[q].synthesize_wav(habla, w, syn_config=SynthesisConfig(length_scale=VOZ[q][1] * (1 + 0.05 * (m['tomas'] % 3)), noise_scale=VOZ[q][2], noise_w_scale=VOZ[q][3]))
            m['tomas'] += 1
            x = lee(ruta)
            o = ' '.join(s.text for s in oye.transcribe(np.pad(signal.resample_poly(x, 160, 441), 6000).astype('float32'), language='es')[0])
            e = error(t, o)
            if e < m['error']:
                m.update(error=round(e, 3), oido=o, seg=round(len(x) / R, 2)); os.replace(ruta, os.path.join(trabajo, c + '.wav'))
        json.dump(m, open(nota, 'w'), ensure_ascii=False)
        guarda(salida, c, acaba(lee(os.path.join(trabajo, c + '.wav')), q, R), 0, 24000)
        print(c, q, m['error'], m['tomas'], flush=True)
