"""Turns the raw TRELLIS model of Bink into the rigged one the game used up to 0.0.1.12.

Since 0.0.1.13 the game uses a different, sculpted model with its own textures inside
bink.glb, so this script is kept for the record only.

usage: python bink_model.py <raw bink.glb> <repo root>
Needs numpy, scipy, trimesh and Pillow. Writes game/art/models/bink.glb (mesh, bones and
weights, no material), bink_color.png and bink_orm.png. scripts/bink.gd adds the eyes, the
wind-up key, the collar window and the whiskers, and moves the bones.

What it does: throws away the loose key and stray whisker scraps; shortens the ears, rounds the
cheeks and head, draws in the muzzle and shortens the legs (Chartreux, not fox); grows spiky
tufts; paints hairs, cools the fur and gilds the brass; then binds it all to a skeleton.
The model faces +Z, and every bone rests unrotated, so a pose is just a turn about x, y or z.
"""
import json
import struct
import sys
from pathlib import Path
import numpy as np
import trimesh
from PIL import Image
from scipy import ndimage as nd
from scipy.spatial import cKDTree

rng = np.random.default_rng(7)


def ss(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


# --- Skeleton, in the raw model's space: name, parent, pivot ------------------------------------
TAIL = np.array([[0, 0.0, -0.27], [0, 0.09, -0.39], [0, 0.22, -0.44], [0, 0.34, -0.37], [0, 0.35, -0.22]])
BONES = [("hips", None, (0, -0.02, -0.13)), ("chest", "hips", (0, -0.01, 0.06)), ("head", "chest", (0, 0.06, 0.29)),
         ("jaw", "head", (0, 0.12, 0.36)), ("ear_l", "head", (0.12, 0.25, 0.27)), ("ear_r", "head", (-0.12, 0.25, 0.27))]
for i, t in enumerate(TAIL):
    BONES.append((f"tail{i}", f"tail{i - 1}" if i else "hips", tuple(t)))
for s, n in ((1, "l"), (-1, "r")):
    BONES += [(f"front_{n}", "chest", (0.09 * s, -0.07, 0.24)), (f"front_low_{n}", f"front_{n}", (0.09 * s, -0.25, 0.25)),
              (f"back_{n}", "hips", (0.10 * s, -0.08, -0.15)), (f"back_low_{n}", f"back_{n}", (0.10 * s, -0.27, -0.24))]
# Places the script hangs things from.
BONES += [("eye_l", "head", (0.068, 0.187, 0.385)), ("eye_r", "head", (-0.068, 0.187, 0.385)), ("mouth", "head", (0, 0.128, 0.468)),
          ("key", "hips", (0, 0.125, -0.02)), ("window", "chest", (0, -0.045, 0.440)), ("neck", "chest", (0, 0.045, 0.31))]
INDEX = {b[0]: i for i, b in enumerate(BONES)}


def head_part(p):
    """How much a point belongs to the head: above the slope of the collar."""
    x, y, z = p.T
    return ss(0.0, 0.07, y - (0.10 - (z - 0.2) * 0.40)) * ss(0.12, 0.18, z)


def shape(p):
    """The reshaping, for mesh points and bone pivots alike."""
    p = np.array(p, float)
    x, y, z = p.T
    h = head_part(p)
    # Shorter, wider-set ears.
    ear = ss(0.05, 0.09, np.abs(x)) * ss(0.24, 0.27, y) * h
    y = y - ear * np.maximum(y - 0.25, 0) * 0.40
    # A rounded crown between them.
    y = y + 0.026 * np.exp(-((x / 0.06) ** 2)) * ss(0.205, 0.25, y) * h
    # A short muzzle.
    z = z - h * np.maximum(z - 0.405, 0) * 0.45
    # Full cheeks.
    for s in (-1, 1):
        c = np.exp(-(((x - s * 0.115) / 0.065) ** 2 + ((y - 0.128) / 0.055) ** 2 + ((z - 0.34) / 0.08) ** 2))
        x, y, z = x + s * c * 0.026 * h, y, z - c * 0.012 * h
    # A soft whisker pad either side of the mouth, and a narrower chin.
    for s in (-1, 1):
        c = np.exp(-(((x - s * 0.024) / 0.026) ** 2 + ((y - 0.140) / 0.022) ** 2 + ((z - 0.46) / 0.05) ** 2))
        z = z + c * 0.014 * h
    x = x * (1 - 0.16 * h * ss(0.125, 0.085, y) * ss(0.28, 0.36, z))
    # A bigger, rounder head.
    k = 1 + 0.24 * h
    x, y, z = x * k, 0.06 + (y - 0.06) * k, 0.30 + (z - 0.30) * k
    # Stockier legs and a slightly smaller tail.
    y = np.where(y < -0.16, -0.16 + (y + 0.16) * 0.80, y)
    t = ss(-0.27, -0.36, z) + ss(0.22, 0.28, y) * (z < -0.1)
    t = np.clip(t, 0, 1) * 0.12
    y, z = y - t * (y - 0.0), z - t * (z + 0.27)
    return np.stack([x, y, z], 1)


def tail_at(p):
    """Distance to the tail's centre line, and how far along it (0 to 4)."""
    best, at = np.full(len(p), 9.0), np.zeros(len(p))
    for i in range(len(TAIL) - 1):
        a, b = TAIL[i], TAIL[i + 1]
        t = np.clip(((p - a) @ (b - a)) / ((b - a) @ (b - a)), 0, 1)
        d = np.linalg.norm(p - a - t[:, None] * (b - a), axis=1)
        m = d < best
        best[m], at[m] = d[m], i + t[m]
    return best, at


def weights(p):
    x, y, z = p.T
    w = np.zeros((len(p), len(BONES)))
    left = np.ones(len(p))

    def give(name, amount):
        nonlocal left
        a = np.clip(amount, 0, 1) * left
        w[:, INDEX[name]] += a
        left = left - a

    dist, at = tail_at(p)
    tail = ss(0.17, 0.12, dist) * np.maximum(ss(-0.25, -0.31, z), ss(0.19, 0.23, y) * (z < -0.11)) * ss(-0.07, -0.01, y)
    for i in range(5):
        w[:, INDEX[f"tail{i}"]] += tail * np.clip(1 - np.abs(at - i), 0, 1)
    left = left - tail
    h = head_part(p)
    ear = h * ss(0.06, 0.10, np.abs(x)) * ss(0.23, 0.31, y)
    give("ear_l", ear * (x > 0))
    give("ear_r", ear * (x < 0))
    give("jaw", h * ss(0.135, 0.105, y) * ss(0.36, 0.41, z) * ss(0.10, 0.05, np.abs(x)))
    give("head", h)
    for s, n in ((1, "l"), (-1, "r")):
        side = ss(0.0, 0.04, x * s)
        front = side * ss(-0.07, -0.19, y) * ss(0.10, 0.17, z)
        give(f"front_low_{n}", front * ss(-0.21, -0.29, y))
        give(f"front_{n}", front)
        back = side * ss(-0.05, -0.18, y) * ss(0.0, -0.05, z)
        give(f"back_low_{n}", back * ss(-0.22, -0.30, y))
        give(f"back_{n}", back)
    give("chest", ss(-0.06, 0.12, z))
    give("hips", np.ones(len(p)))
    return w


def flow(p, n):
    """Which way the fur lies."""
    x, y, z = p.T
    f = np.stack([x * 0.5, np.full(len(p), -0.55), np.full(len(p), -0.8)], 1)
    h = head_part(p)[:, None]
    f = f * (1 - h) + h * np.stack([np.sign(x) * 1.0, np.clip(-0.35 + (y - 0.12) * 4, -0.5, 0.1), np.full(len(p), -0.75)], 1)
    dist, at = tail_at(p)
    t = (dist < 0.13) & ((z < -0.29) | ((y > 0.21) & (z < -0.11)))
    i = np.clip(at.astype(int), 0, 3)
    f[t] = (TAIL[i + 1] - TAIL[i])[t] * 8
    front = (z > 0.33) & (y < 0.02)
    f[front] = np.stack([x * 2, np.full(len(p), -1.0), np.full(len(p), 0.1)], 1)[front]
    f -= n * (f * n).sum(1, keepdims=True)
    return f / np.maximum(np.linalg.norm(f, axis=1, keepdims=True), 1e-6)


def positions(V, F, uv, H):
    """The point on the cat that each texel paints."""
    where, filled = np.zeros((H, H, 3), np.float32), np.zeros((H, H), bool)
    q = np.stack([uv[:, 0] * (H - 1), (1 - uv[:, 1]) * (H - 1)], 1)
    for f in F:
        a, b, c = q[f]
        x0, y0 = np.floor(np.minimum(np.minimum(a, b), c)).astype(int).clip(0, H - 1)
        x1, y1 = np.ceil(np.maximum(np.maximum(a, b), c)).astype(int).clip(0, H - 1)
        area = (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
        if abs(area) < 1e-9:
            continue
        gy, gx = np.mgrid[y0:y1 + 1, x0:x1 + 1]
        v = ((gx - a[0]) * (c[1] - a[1]) - (gy - a[1]) * (c[0] - a[0])) / area
        w = ((b[0] - a[0]) * (gy - a[1]) - (b[1] - a[1]) * (gx - a[0])) / area
        m = (v > -0.02) & (w > -0.02) & (v + w < 1.02)
        where[gy[m], gx[m]] = V[f[0]] + v[m][:, None] * (V[f[1]] - V[f[0]]) + w[m][:, None] * (V[f[2]] - V[f[0]])
        filled[gy[m], gx[m]] = True
    near = nd.distance_transform_edt(~filled, return_distances=False, return_indices=True)
    return where[tuple(near)], filled


def strands(where, filled, V, F):
    """Painted hairs, 0 to 1: noise smeared along the lie of the fur."""
    fn = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]])
    fn /= np.maximum(np.linalg.norm(fn, axis=1, keepdims=True), 1e-9)
    p = where[filled].astype(float)
    _, i = cKDTree(V[F].mean(1)).query(p)
    d = flow(p, fn[i])
    vol = np.random.default_rng(3).random((96, 96, 96)).astype(np.float32)
    total = np.zeros(len(p))
    for k in range(-9, 10):
        total += nd.map_coordinates(vol, ((p + d * k * 0.0016) / 0.0021).T, order=1, mode="grid-wrap")
    total = (total - total.mean()) / total.std()
    out = np.full(filled.shape, 0.5)
    out[filled] = np.clip(0.5 + total * 0.26, 0, 1)
    return out


def main(raw, root):
    m = trimesh.load(raw, force="mesh", process=False)
    uv = np.asarray(m.visual.uv).copy()
    mat = m.visual.material
    tex = np.asarray(mat.baseColorTexture.convert("RGB")).astype(np.float32) / 255
    V, F = np.asarray(m.vertices).copy(), np.asarray(m.faces).copy()
    # Keep only the cat herself: the loose key and the scraps go.
    _, weld = np.unique(V.round(6), axis=0, return_inverse=True)
    weld = weld.ravel()
    W = weld[F]
    welded = trimesh.Trimesh(np.zeros((weld.max() + 1, 3)), W, process=False)
    parts = trimesh.graph.connected_components(welded.edges, nodes=np.arange(weld.max() + 1))
    big = max(parts, key=len)
    keep = np.isin(W[:, 0], big)
    F = F[keep]
    used = np.unique(F)
    back = np.full(len(V), -1)
    back[used] = np.arange(len(used))
    V, uv, weld, F = V[used], uv[used], weld[used], back[F]
    # Spikes that stick out of the face like wires: pull them back to their neighbours.
    size = weld.max() + 1
    P = np.zeros((size, 3))
    P[weld] = V
    E = np.unique(np.sort(np.concatenate([weld[F][:, [0, 1]], weld[F][:, [1, 2]], weld[F][:, [2, 0]]]), 1), axis=0)
    for _ in range(3):
        tot, cnt = np.zeros((size, 3)), np.zeros(size)
        for a, b in ((0, 1), (1, 0)):
            np.add.at(tot, E[:, a], P[E[:, b]])
            np.add.at(cnt, E[:, a], 1)
        mean = tot / np.maximum(cnt, 1)[:, None]
        far = (np.linalg.norm(P - mean, axis=1) > 0.014) & (P[:, 2] > 0.15) & (P[:, 1] > 0.05)
        P[far] = P[far] * 0.25 + mean[far] * 0.75
    # Whisker wires on the cheeks and crown: melt them into the coat.
    for _ in range(30):
        tot, cnt = np.zeros((size, 3)), np.zeros(size)
        for a, b in ((0, 1), (1, 0)):
            np.add.at(tot, E[:, a], P[E[:, b]])
            np.add.at(cnt, E[:, a], 1)
        x, y, z = P.T
        crown = ss(0.225, 0.245, y) * ss(0.075, 0.055, np.abs(x)) * ss(0.15, 0.2, z)
        cheek = ss(0.085, 0.10, np.abs(x)) * ss(0.09, 0.11, y) * ss(0.195, 0.175, y) * ss(0.28, 0.32, z)
        P += (tot / np.maximum(cnt, 1)[:, None] - P) * (0.5 * np.maximum(crown, cheek))[:, None]
    V = P[weld]

    # --- texture
    H = tex.shape[0]
    where, filled = positions(V, F, uv, H)
    hi, lo = tex.max(2), tex.min(2)
    sat = (hi - lo) / np.maximum(hi, 1e-3)
    r, g, b = tex[..., 0], tex[..., 1], tex[..., 2]
    hue = np.where(hi == r, (g - b) / np.maximum(hi - lo, 1e-3), 9)
    brass = ss(0.42, 0.58, sat) * ss(0.52, 0.64, hue) * ss(1.5, 1.3, hue) * ss(0.16, 0.30, hi)
    brass = np.clip(nd.gaussian_filter(nd.grey_closing(brass, 3), 0.7) * 1.15, 0, 1)
    lum = tex @ np.array([0.3, 0.59, 0.11], np.float32)
    t = np.clip(lum / 0.85, 0, 1)[..., None]
    gold = np.where(t < 0.5, np.array([0.30, 0.15, 0.05]) + (np.array([0.80, 0.50, 0.20]) - np.array([0.30, 0.15, 0.05])) * t * 2,
                    np.array([0.80, 0.50, 0.20]) + (np.array([1.0, 0.80, 0.46]) - np.array([0.80, 0.50, 0.20])) * (t * 2 - 1))
    # On the head the orange paint isn't brass: the inner ears are dusty rose, the nose is dark,
    # and the painted eyes become fur for the glass ones to sit in.
    px3 = where.reshape(-1, 3)
    on_head = (head_part(px3) > 0.45).reshape(H, H)
    X, Y, Z = np.abs(where[..., 0]), where[..., 1], where[..., 2]
    inner = on_head * ss(0.228, 0.24, Y) * ss(0.22, 0.40, sat) * (X > 0.06)
    nose = on_head * ss(0.001, -0.001, X - 0.002 - np.clip(Y - 0.164, 0, 0.025) * 0.62) * ss(0.190, 0.187, Y) * (Z > 0.45)
    brass = brass * (1 - on_head)
    grey = np.where(on_head, 1.0, ss(0.34, 0.18, sat) * (1 - brass))
    soft = np.minimum(lum, 0.30 + np.maximum(lum - 0.30, 0) * 0.25)  # no chalky streaks
    soft = 0.5 * soft ** 0.95
    soft = np.where(on_head & (sat > 0.3), np.minimum(soft, 0.11), soft)
    soft = nd.gaussian_filter(soft, 1.0) * (0.55 + 0.9 * strands(where, filled, V, F)) * 1.1
    fur = soft[..., None] * np.array([0.91, 0.98, 1.15])
    col = tex * (1 - grey[..., None]) + fur * grey[..., None]
    col = col * (1 - brass[..., None]) + gold * brass[..., None]
    col = col * (1 - inner[..., None]) + (0.10 + lum[..., None] * 0.45) * np.array([1.0, 0.56, 0.50]) * inner[..., None]
    col = col * (1 - nose[..., None]) + np.array([0.12, 0.085, 0.085]) * nose[..., None]
    orm = np.stack([np.ones_like(lum), 0.86 - 0.56 * brass, brass * 0.95], 2)
    out = root / "game/art/models"
    out.mkdir(parents=True, exist_ok=True)
    Image.fromarray((np.clip(col, 0, 1) * 255).astype(np.uint8)).save(out / "bink_color.png")
    Image.fromarray((np.clip(orm, 0, 1) * 255).astype(np.uint8)).save(out / "bink_orm.png")

    # --- normals on the raw shape, then tufts
    def normals(pos, faces, ids):
        fn = np.cross(pos[faces[:, 1]] - pos[faces[:, 0]], pos[faces[:, 2]] - pos[faces[:, 0]])
        acc = np.zeros((ids.max() + 1, 3))
        for k in range(3):
            np.add.at(acc, ids[faces[:, k]], fn)
        n = acc[ids]
        return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)

    N = normals(V, F, weld)
    px = ((1 - uv[:, 1]) * (H - 1)).astype(int).clip(0, H - 1), (uv[:, 0] * (H - 1)).astype(int).clip(0, H - 1)
    furry = nd.minimum_filter(grey, 5)[px] > 0.6
    x, y, z = V.T
    h = head_part(V)
    face = (h > 0.4) & (z > 0.33) & (np.abs(x) < 0.125) & (y > 0.05)
    paws = y < -0.27
    ok = np.where(furry & ~face & ~paws)[0]
    ok = ok[rng.permutation(len(ok))]
    picked, tree_pts = [], []
    tree = None
    for v in ok:  # spread them out evenly
        gap = 0.017 if h[v] > 0.4 else 0.021
        if tree_pts and np.min(np.sum((np.array(tree_pts) - V[v]) ** 2, 1)) < gap * gap:
            continue
        picked.append(v)
        tree_pts.append(V[v])
    picked = np.array(picked)
    fl = flow(V[picked], N[picked])
    dist, at = tail_at(V[picked])
    tailish = (dist < 0.13) & (V[picked][:, 2] < -0.28)
    length = np.where(h[picked] > 0.4, 0.040, 0.044) * rng.uniform(0.7, 1.25, len(picked))
    length[tailish] *= 1.25
    length[(V[picked][:, 1] < -0.15)] *= 0.6
    length[(V[picked][:, 1] > 0.26) & (h[picked] > 0.4)] *= 0.6
    tv, tf, tuv, src = [], [], [], []
    for k, v in enumerate(picked):
        n, d = N[v], fl[k]
        side = np.cross(n, d)
        tipdir = d * 0.86 + n * 0.42 + side * rng.uniform(-0.25, 0.25)
        wid, L = length[k] * 0.27, length[k]
        base = V[v] - n * 0.004
        mid = base + (d * 0.95 + n * 0.30) * L * 0.5
        pts = [base - side * wid, base + side * wid, base + n * wid * 0.9 - d * wid * 0.3,
               mid - side * wid * 0.62, mid + side * wid * 0.62, mid + n * wid * 0.55, base + tipdir * L]
        o = len(tv)
        tv += pts
        tf += [[o, o + 3, o + 2], [o + 3, o + 5, o + 2], [o + 2, o + 5, o + 1], [o + 5, o + 4, o + 1],
               [o + 3, o + 6, o + 5], [o + 5, o + 6, o + 4], [o, o + 1, o + 3], [o + 1, o + 4, o + 3], [o + 3, o + 4, o + 6]]
        tuv += [uv[v]] * 7
        src += [v] * 7
    tv, tf, tuv, src = np.array(tv), np.array(tf), np.array(tuv), np.array(src)
    raw_all = np.concatenate([V, tv])
    wts = np.concatenate([weights(V), weights(V)[src]])
    # Tufts follow the reshaping of the spot they grow from.
    S = shape(V)
    grown = np.concatenate([S, shape(tv)])
    faces = np.concatenate([F, tf + len(V)])
    ids = np.concatenate([weld, weld.max() + 1 + np.arange(len(tv))])
    nrm = normals(grown, faces, ids)
    # Light the tufts mostly like the coat under them, so they read as fur and not as thorns.
    base_n = normals(S, F, weld)
    mix = nrm[len(V):] * 0.45 + base_n[src] * 0.75
    nrm[len(V):] = mix / np.linalg.norm(mix, axis=1, keepdims=True)
    uvs = np.concatenate([uv, tuv])
    uvs[:, 1] = 1 - uvs[:, 1]  # glTF counts v from the top

    # --- bind and write
    order = np.argsort(-wts, 1)[:, :4]
    w4 = np.take_along_axis(wts, order, 1)
    w4 /= w4.sum(1, keepdims=True)
    piv = shape(np.array([b[2] for b in BONES]))
    nodes = []
    for i, (name, parent, _) in enumerate(BONES):
        at0 = piv[i] - (piv[INDEX[parent]] if parent else 0)
        node = {"name": name, "translation": at0.round(6).tolist()}
        kids = [j for j, q in enumerate(BONES) if q[1] == name]
        if kids:
            node["children"] = kids
        nodes.append(node)
    ibm = np.tile(np.eye(4, dtype=np.float32), (len(BONES), 1, 1))
    ibm[:, 3, :3] = -piv
    blobs, views, acc = b"", [], []

    def add(a, ctype, kind, target=None, bounds=False):
        nonlocal blobs
        raw_b = a.tobytes()
        blobs += b"\0" * (-len(blobs) % 4)
        view = {"buffer": 0, "byteOffset": len(blobs), "byteLength": len(raw_b)}
        if target:
            view["target"] = target
        views.append(view)
        blobs += raw_b
        e = {"bufferView": len(views) - 1, "componentType": ctype, "count": len(a), "type": kind}
        if bounds:
            e["min"], e["max"] = a.min(0).tolist(), a.max(0).tolist()
        acc.append(e)
        return len(acc) - 1

    at = {"POSITION": add(grown.astype("<f4"), 5126, "VEC3", 34962, True), "NORMAL": add(nrm.astype("<f4"), 5126, "VEC3", 34962),
          "TEXCOORD_0": add(uvs.astype("<f4"), 5126, "VEC2", 34962), "JOINTS_0": add(order.astype("<u2"), 5123, "VEC4", 34962),
          "WEIGHTS_0": add(w4.astype("<f4"), 5126, "VEC4", 34962)}
    ind = add(faces.astype("<u4").ravel(), 5125, "SCALAR", 34963)
    inv = add(ibm.reshape(-1, 16).astype("<f4"), 5126, "MAT4")
    nodes.append({"name": "BinkMesh", "mesh": 0, "skin": 0})
    doc = {"asset": {"version": "2.0", "generator": "bink_model.py"}, "scene": 0, "scenes": [{"nodes": [0, len(nodes) - 1]}], "nodes": nodes,
           "meshes": [{"name": "Bink", "primitives": [{"attributes": at, "indices": ind}]}],
           "skins": [{"joints": list(range(len(BONES))), "skeleton": 0, "inverseBindMatrices": inv}],
           "accessors": acc, "bufferViews": views, "buffers": [{"byteLength": len(blobs) + (-len(blobs) % 4)}]}
    blobs += b"\0" * (-len(blobs) % 4)
    js = json.dumps(doc, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4)
    with open(out / "bink.glb", "wb") as fh:
        fh.write(struct.pack("<4sII", b"glTF", 2, 28 + len(js) + len(blobs)))
        fh.write(struct.pack("<I4s", len(js), b"JSON") + js + struct.pack("<I4s", len(blobs), b"BIN\0") + blobs)
    print("tufts", len(picked), "verts", len(grown), "tris", len(faces), "feet", grown[:, 1].min().round(3), "top", grown[:, 1].max().round(3))
    for i, bn in enumerate(BONES):
        print(bn[0], piv[i].round(3).tolist())


if __name__ == "__main__":
    main(sys.argv[1], Path(sys.argv[2]))
