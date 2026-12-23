"""Cuts MUTATION's two painted sheets into layers: the city with its sky taken away (the sky is the shader's: back_mutation), the near
towers off their green. python tools/paint/cut.py CITY.png NEAR.png -> assets/tex/mutation_city.webp, mutation_near.webp"""
import sys
import numpy as np
from PIL import Image, ImageFilter

def f(a): return Image.fromarray(a.astype('float32'), 'F') if a.dtype != 'uint8' else Image.fromarray(a)
def blur(a, sx, sy):
    def one(a, s, ax):
        r = int(s * 3); k = np.exp(-np.arange(-r, r + 1) ** 2 / (2 * s * s)); k /= k.sum()
        p = np.pad(a, [(r, r) if i == ax else (0, 0) for i in (0, 1)], 'edge')
        return np.apply_along_axis(lambda v: np.convolve(v, k, 'valid'), ax, p)
    return one(one(a, sx, 1), sy, 0)
def widest(a, r):
    p = np.pad(a, [(0, 0), (r, r)], 'edge')
    return np.max(np.stack([p[:, i:i + a.shape[1]] for i in range(2 * r + 1)]), 0)

im = np.asarray(Image.open(sys.argv[1]).convert('RGB')).astype(float) / 255
H, W, _ = im.shape
L = im @ [.3, .59, .11]
sm = blur(L, .8, .8)
S = blur(widest(sm, 24), 16, 2)                       # the sky as it would be with nothing in front of it
sky = np.zeros(W)
for x in range(W):
    run = 0
    for y in range(238, 420):
        run = run + 1 if sm[y, x] < 0.80 * S[min(y, 290), x] - 0.004 else 0
        if run >= 9: break
    sky[x] = y - 8
sky = np.median(np.stack([np.roll(sky, i) for i in range(-3, 4)]), 0)
y = np.arange(H)[:, None]
a = np.clip((y - sky) / 2 + .5, 0, 1)
band = (y > 208) & (y <= sky + 2)                     # masts over the roofs, and their lamps
drop = np.clip((.84 * S - L) / (.35 * S + .001), 0, 1) * (y > 226)
drop = np.min(np.stack([np.roll(drop, -i, 0) for i in range(7)]), 0)       # (what stands, not the sky's own brush strokes)
red = np.clip((im[..., 0] - 1.3 * np.maximum(im[..., 1], im[..., 2])) * 4, 0, 1)
a = np.where(band, np.maximum(a, np.maximum(drop, red)), a)
city = np.dstack([im, a])
n = np.asarray(Image.open(sys.argv[2]).convert('RGB')).astype(float) / 255
al = 1 - np.clip((n[..., 1] - np.maximum(n[..., 0], n[..., 2]) - .10) / .45, 0, 1)
c = n.copy()
c[..., 1] = np.minimum(c[..., 1], np.maximum(c[..., 0], c[..., 2]) * 1.02)
half = np.clip((1 - al) * 6, 0, 1)                                         # a lamp's halo had the green behind it
c[..., 1] = c[..., 1] * (1 - half) + np.minimum(c[..., 1], c[..., 2] + .10 * c[..., 0]) * half
near = np.dstack([np.where(al[..., None] > .02, c, 0), al])
for name, p, q in (('mutation_city', city, 88), ('mutation_near', near, 88)):
    i = Image.fromarray((p * 255).round().astype('uint8'))
    i.save('assets/tex/%s.webp' % name, quality=q, alpha_quality=90, method=6)
