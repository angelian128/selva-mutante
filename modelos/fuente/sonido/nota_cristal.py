# La voz de los cristales del pantano: una sola nota (do) que el juego sube para sacar las demás.
# A diferencia de cristal() en fabricar.py, está afinada, porque con ella se toca una melodía.
import os, subprocess
import numpy as np

R = 44100
SAL = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../../sonidos/nota_cristal.ogg')

t = np.arange(int(2.3 * R)) / R
x = np.zeros(len(t))
for k, a, cae in ((1, 1, 1.9), (1.003, 0.5, 1.7), (2, 0.42, 2.8), (3.01, 0.16, 4.5), (4.02, 0.12, 6), (5.4, 0.07, 11)):
    x += a * np.sin(2 * np.pi * 523.25 * k * t) * np.exp(-t * cae)
x *= np.minimum(t * 250, 1) * np.clip((2.3 - t) / 0.5, 0, 1)
x *= 0.5 / np.abs(x).max()
subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(R), '-ac', '1', '-i', '-', '-c:a', 'libvorbis', '-q:a', '1', SAL], input=x.astype('<f4').tobytes(), check=True)
