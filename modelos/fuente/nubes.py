# nubes.py <kloofendal_48d_partly_cloudy_puresky.jpg> <texturas/>: separa las nubes del cielo azul (Poly Haven, CC0)
# rojo = cuánta nube hay, verde = qué tan iluminada está. Solo la mitad de arriba, de horizonte a cenit
import sys
import numpy as np
from PIL import Image
from scipy import ndimage
im = Image.open(sys.argv[1]).convert('RGB').resize((2048, 1024), Image.LANCZOS)
c = np.asarray(im).astype(float)[:512] / 255
sat = (c[..., 2] - c[..., 0]) / (c.max(2) + 0.02)           # el cielo es azul; la nube, gris o blanca
azul = np.percentile(sat, 80, axis=1, keepdims=True)         # cambia con la altura: cerca del horizonte es más pálido
azul = np.convolve(np.pad(azul[:, 0], 24, 'edge'), np.ones(49) / 49, 'valid')[:, None]
nube = np.clip((azul * 0.86 - sat) / (azul * 0.62), 0, 1)
nube = nube * nube * (3 - 2 * nube)
l = c @ (0.3, 0.6, 0.1)
m = nube > 0.5
# quita el resplandor del sol de la foto: en el juego el sol se mueve. Queda solo el relieve de cada nube
suave = lambda x: ndimage.gaussian_filter(x, 45, mode=('nearest', 'wrap'))
r = l / (suave(l * m) / (suave(m * 1.0) + 1e-3) + 1e-3)
fino = lambda x: ndimage.gaussian_filter(x, 5, mode=('nearest', 'wrap'))
fuera = fino(r * m) + 1 - fino(m * 1.0)                        # el borde sigue el tono de su nube, sin escalón
r = np.where(m, r, fuera)
nube = np.clip((nube - 0.16) / 0.80, 0, 1)                    # el azul queda limpio
nube = nube * nube * (3 - 2 * nube)
a, b = np.percentile(r[m], (3, 97))
luz = np.clip((r - a) / (b - a), 0, 1)
Image.fromarray((np.dstack([nube, luz, np.zeros_like(luz)]) * 255).astype('uint8')).save(f'{sys.argv[2]}/nubes.webp', quality=86)
