"""Cuts Bink out of the pale mint backdrop, then makes the game portraits.

usage: python cut_bink.py <folder with 1.png to 5.png> <repo root>
Needs numpy, scipy and Pillow. Nothing on Bink is mint, so every mint pixel is
backdrop, inside the key's loops too. Edge pixels are a mix of backdrop and the
fur beside them: alpha is how far along that mix they sit, and the backdrop's
share is taken back out of the colour, so no mint is left on the fur.
"""
import sys
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage as nd

MOODS = {1: "neutral", 2: "happy", 3: "worried", 4: "determined", 5: "sad"}
# The game portrait's crop, as (centre x, top, width) in the source picture. 480 x 552.
CROPS = {"neutral": (650, 0, 800), "happy": (650, 0, 800), "worried": (680, 40, 800),
         "determined": (650, 0, 800), "sad": (680, 50, 800)}


def cut(path):
    im = np.asarray(Image.open(path).convert("RGB")).astype(np.float32)
    rim = np.concatenate([im[:8].reshape(-1, 3), im[:, :8].reshape(-1, 3), im[:, -8:].reshape(-1, 3)])
    bg = np.median(rim, 0)
    d = np.linalg.norm(im - bg, axis=2)
    # How green a pixel is. Fur is grey (about 0) and brass is orange (below 0).
    green = im[..., 1] - np.maximum(im[..., 0], im[..., 2])
    green_bg = bg[1] - max(bg[0], bg[2])
    # The gaps between tufts are often a little paler or darker than the open backdrop.
    back = ((d < 16) & (green > green_bg * 0.4)) | ((im.min(2) > 175) & (green > green_bg * 0.3))
    lbl, n = nd.label(back)
    size = nd.sum(back, lbl, np.arange(n + 1))
    back = (size >= 3)[lbl] & back
    near = nd.distance_transform_edt(~back) < 5
    # The fur colour beside each pixel: the one furthest from the backdrop in a 7 px window.
    best, fur = d.copy(), im.copy()
    for dy in range(-3, 4):
        for dx in range(-3, 4):
            s = np.roll(d, (dy, dx), (0, 1))
            m = s > best
            best[m] = s[m]
            fur[m] = np.roll(im, (dy, dx), (0, 1))[m]
    v = fur - bg
    a = ((im - bg) * v).sum(2) / np.maximum((v * v).sum(2), 1)
    # Pale fur is lighter than its outline, so it looks like a mix; but a real mix is green.
    solid = 1 - nd.gaussian_filter(green, 0.6) / green_bg
    a = np.clip((np.maximum(a, np.where(im.min(2) > 175, 0, solid)) - 0.06) / 0.86, 0, 1)
    # Brass highlights are pale but clearly yellow: never backdrop.
    a = np.where(im[..., 0] - im[..., 2] > 22, np.maximum(a, 0.98), a)
    alpha = np.where(back, 0, np.where(near, a, 1))
    k = np.clip(alpha, 0.02, 1)[..., None]
    rgb = np.where(near[..., None], np.clip((im - (1 - k) * bg) / k, 0, 255), im)
    # See-through edge pixels take the fur's own colour, so no pale rim shows on dark panels.
    rgb = np.where((near & (alpha < 0.9))[..., None], fur, rgb)
    # Whatever mint is still there at the edge is spill: pull green down to the others.
    cap = np.maximum(rgb[..., 0], rgb[..., 2])
    rgb[..., 1] = np.where(near, np.minimum(rgb[..., 1], cap), rgb[..., 1])
    rgb[alpha <= 0] = 0
    # Specks that belong to nothing.
    lbl, n = nd.label(alpha > 0.05, np.ones((3, 3)))
    size = nd.sum(alpha > 0.05, lbl, np.arange(n + 1))
    alpha = np.where((size < 40)[lbl], 0, alpha)
    return Image.fromarray(np.dstack([rgb, alpha * 255]).round().astype(np.uint8), "RGBA")


def fur_mean(im):
    """Average colour of the solid grey fur, and how much each pixel counts as fur."""
    a = np.asarray(im).astype(np.float32)
    rgb = a[..., :3]
    grey = np.clip(1 - (rgb.max(2) - rgb.min(2) - 22) / 16, 0, 1) * np.clip((190 - rgb.max(2)) / 40, 0, 1)
    pick = (a[..., 3] > 250) & (grey > 0.9) & (rgb.max(2) > 25)
    return rgb[pick].mean(0), grey


def match_fur(im, want):
    """Brings one mood's fur to the neutral portrait's cool charcoal. Brass and eyes stay put."""
    have, grey = fur_mean(im)
    a = np.asarray(im).astype(np.float32)
    a[..., :3] *= 1 + (want / have - 1) * grey[..., None]
    return Image.fromarray(np.clip(a, 0, 255).round().astype(np.uint8), "RGBA")


def shrink(im, box, size):
    """Crops and resizes with premultiplied alpha, so clear pixels don't darken the edge."""
    a = np.asarray(im.crop(box)).astype(np.float32)
    a[..., :3] *= a[..., 3:] / 255
    ch = [Image.fromarray(a[..., c]).resize(size, Image.LANCZOS) for c in range(4)]
    b = np.dstack([np.asarray(c) for c in ch])
    al = np.clip(b[..., 3:], 0, 255)
    rgb = np.where(al > 0.5, b[..., :3] * 255 / np.maximum(al, 0.5), 0)
    return Image.fromarray(np.clip(np.dstack([rgb, al]), 0, 255).round().astype(np.uint8), "RGBA")


if __name__ == "__main__":
    src, root = Path(sys.argv[1]), Path(sys.argv[2])
    docs = root / "docs/concept/characters/portraits"
    game = root / "game/art/portraits/bink"
    game.mkdir(parents=True, exist_ok=True)
    for k, mood in MOODS.items():
        im = cut(src / f"{k}.png")
        if mood == "neutral":
            want, _ = fur_mean(im)
        else:
            im = match_fur(im, want)
        im.save(docs / ("bink-transparent.png" if mood == "neutral" else f"bink-{mood}-transparent.png"))
        cx, top, w = CROPS[mood]
        shrink(im, (cx - w // 2, top, cx + w // 2, top + round(w * 1.15)), (480, 552)).save(game / f"{mood}.png")
