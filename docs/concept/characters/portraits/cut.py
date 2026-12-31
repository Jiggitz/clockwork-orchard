import cv2, numpy as np
from PIL import Image
im = np.array(Image.open('/mnt/user-data/uploads/87b45542-image.webp').convert('RGB'))
h, w = im.shape[:2]
lab = cv2.cvtColor(im, cv2.COLOR_RGB2LAB).astype(np.float32)
# background estimate from border strip (exclude bottom which has the body)
strip = np.concatenate([lab[:8].reshape(-1,3), lab[:, :8].reshape(-1,3), lab[:, -8:].reshape(-1,3)])
bg = np.median(strip, axis=0)
d = np.linalg.norm(lab - bg, axis=2)
print('bg', bg, 'border d p95', np.percentile(np.linalg.norm(strip-bg,axis=1),95))
t1, t2 = 6.0, 22.0
bgish = (d < t2).astype(np.uint8)
n, lbl = cv2.connectedComponents(bgish, connectivity=4)
border = set(np.unique(np.concatenate([lbl[0], lbl[:, 0], lbl[:, -1]]))) - {0}
conn = np.isin(lbl, list(border))
core = (d < 9).astype(np.uint8)
n2, l2, st, _ = cv2.connectedComponentsWithStats(core, connectivity=4)
big = [i for i in range(1, n2) if st[i, cv2.CC_STAT_AREA] > 120]
pocket = np.isin(l2, big)
pocket = cv2.dilate(pocket.astype(np.uint8), np.ones((5,5),np.uint8)).astype(bool) & (d < t2)
protect = np.zeros_like(pocket); protect[690:, 150:430] = True
pocket &= ~protect
conn = conn | pocket
alpha = np.clip((d - t1) / (t2 - t1), 0, 1)
alpha = np.where(conn, alpha, 1.0)
# remove the stray signature mark at lower right
alpha[800:860, 700:760] = np.where(conn[800:860,700:760] | (d[800:860,700:760] < 60), 0, alpha[800:860,700:760])
alpha[800:860, 700:760] = 0
alpha = cv2.GaussianBlur(alpha.astype(np.float32), (0,0), 0.6)
# decontaminate edge colours: un-mix grey bg
bgc = cv2.cvtColor(np.uint8([[bg]]), cv2.COLOR_LAB2RGB)[0,0].astype(np.float32) if False else np.median(np.concatenate([im[:8].reshape(-1,3), im[:, :8].reshape(-1,3)]),axis=0).astype(np.float32)
a = np.clip(alpha, 1e-3, 1)[..., None]
rgb = np.clip((im.astype(np.float32) - (1 - a) * bgc) / a, 0, 255)
rgb = np.where(alpha[...,None] > 0.02, rgb, 0)
out = np.dstack([rgb, alpha * 255]).astype(np.uint8)
Image.fromarray(out, 'RGBA').save('ottilie-cutout.png')
# previews on dark + checker
for name, col in (('dark', (24, 20, 26)), ('teal', (20, 60, 64))):
    base = np.zeros_like(im, dtype=np.float32) + col
    comp = rgb * alpha[...,None] + base * (1 - alpha[...,None])
    Image.fromarray(comp.astype(np.uint8)).save(f'prev-{name}.png')
