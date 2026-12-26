# risco.py <aerial_rocks_02_diff_2k.jpg> <aerial_rocks_02_ao_2k.jpg> <texturas/>: piedra con musgo para los cerros (Poly Haven, CC0)
import sys
import numpy as np
from PIL import Image
c = np.asarray(Image.open(sys.argv[1]).convert('RGB')).astype(float) / 255
ao = np.asarray(Image.open(sys.argv[2]).convert('L')).astype(float)[..., None] / 255
g = c @ (0.3, 0.6, 0.1)
musgo = np.clip((c[..., 1] - c[..., 2]) / (c.max(2) + 0.02) * 2.2 - 0.75, 0, 1)[..., None]  # el musgo casi no trae azul
c = c * (1 - musgo) + (g[..., None] * (0.80, 1.16, 0.40)) * musgo                       # de mostaza a verde de selva
c = c * (0.45 + 0.55 * ao ** 1.4)
Image.fromarray((np.clip(c, 0, 1) * 255).astype('uint8')).resize((1024, 1024), Image.LANCZOS).save(f'{sys.argv[3]}/risco.webp', quality=88)
