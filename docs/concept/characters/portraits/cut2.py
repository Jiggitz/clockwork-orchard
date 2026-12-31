import sys, cv2, numpy as np
from PIL import Image
src, name = sys.argv[1], sys.argv[2]
rects = []
if name == 'ottilie': rects = [(690, None, 150, 430), (300, 660, 240, 500)]
if name == 'pim': rects = [(240, 500, 130, 580)]
im = np.array(Image.open(src).convert('RGB'))
h, w = im.shape[:2]
lab = cv2.cvtColor(im, cv2.COLOR_RGB2LAB).astype(np.float32)
strip = np.concatenate([lab[:6].reshape(-1,3), lab[:, :6].reshape(-1,3), lab[:, -6:].reshape(-1,3)])
d0 = np.linalg.norm(strip - np.median(strip,0), axis=1)
bg = np.median(strip[d0 < 10], axis=0)
d = np.linalg.norm(lab - bg, axis=2)
chroma = np.abs(lab[...,1]-128) + np.abs(lab[...,2]-128)
t1, t2 = 8.0, 30.0
bgish = (d < t2).astype(np.uint8)
n, lbl = cv2.connectedComponents(bgish, connectivity=4)
border = set(np.unique(np.concatenate([lbl[0], lbl[:, 0], lbl[:, -1], lbl[-1]]))) - {0}
conn = np.isin(lbl, list(border))
# enclosed background pockets (gaps between curls, key holes)
core = (d < 13).astype(np.uint8)
n2, l2, st, _ = cv2.connectedComponentsWithStats(core, connectivity=4)
big = [i for i in range(1, n2) if st[i, cv2.CC_STAT_AREA] >= 12]
pocket = np.isin(l2, big)
pocket = cv2.dilate(pocket.astype(np.uint8), np.ones((5,5),np.uint8)).astype(bool) & (d < t2)
for (y0,y1,x0,x1) in rects:
    pr = np.zeros_like(pocket); pr[y0:y1, x0:x1] = True; pocket &= ~pr
conn |= pocket
alpha = np.clip((d - t1) / (t2 - t1), 0, 1)
alpha = np.where(conn, alpha, 1.0).astype(np.float32)
# near the edge, fade grey/low-colour pixels that are close to the backdrop (pencil fringe, halo)
transp = (alpha < 0.5).astype(np.uint8)
dist = cv2.distanceTransform(1 - transp, cv2.DIST_L2, 3)
edge = dist < 5
grey = (chroma < 12) & (d < 45) & (lab[...,0] > 110)
fade = np.clip((d - 12) / 33, 0, 1)
alpha = np.where(edge & grey, np.minimum(alpha, fade), alpha)
if name.startswith(('ottilie2','bell','bram-','wren')):
    light = (chroma < 10) & (lab[...,0] > bg[0] - 25)
    for _ in range(3):
        transp = (alpha < 0.5).astype(np.uint8)
        dist = cv2.distanceTransform(1 - transp, cv2.DIST_L2, 3)
        kill = (dist < 7) & light
        alpha = np.where(kill, 0, alpha)
    locL = cv2.blur(lab[...,0], (9,9))
    for _ in range(3):
        transp = (alpha < 0.5).astype(np.uint8)
        dist = cv2.distanceTransform(1 - transp, cv2.DIST_L2, 3)
        alpha = np.where((dist < 14) & light & (locL < 125), 0, alpha)
    # soften the new edge
    alpha = np.minimum(alpha, cv2.GaussianBlur(alpha, (0,0), 0.8) + 0.25)
# choke 1px and tighten the ramp
er = cv2.erode(alpha, np.ones((3,3),np.uint8))
alpha = 0.5*alpha + 0.5*er
alpha = np.clip((alpha - 0.08) / 0.92, 0, 1) ** 1.2
if name == 'ottilie': alpha[800:860, 700:760] = 0
alpha = cv2.GaussianBlur(alpha, (0,0), 0.5)
bgc = cv2.cvtColor(np.uint8([[bg]]), cv2.COLOR_LAB2RGB)[0,0].astype(np.float32)
a = np.clip(alpha, 1e-3, 1)[..., None]
rgb = np.clip((im.astype(np.float32) - (1 - a) * bgc) / a, 0, 255)
rgb = np.where(alpha[...,None] > 0.01, rgb, 0)
Image.fromarray(np.dstack([rgb, alpha*255]).astype(np.uint8), 'RGBA').save(f'{name}-v3.png')
for nm, col in (('dark', (16, 14, 20)), ('mag', (200, 0, 160))):
    base = np.zeros_like(im, dtype=np.float32) + col
    comp = rgb * alpha[...,None] + base * (1 - alpha[...,None])
    Image.fromarray(comp.astype(np.uint8)).save(f'{name}-v3-{nm}.png')
