"""Draws the game and installer icon: Bink's neutral face in a brass clock bezel on deep teal.

usage: python bink_icon.py <repo root>
Writes game/art/icon.png (256 px) and game/art/icon.ico (16 to 256 px). The small sizes are
drawn again with a plainer frame and a closer face, not just shrunk, so they stay readable.
"""
import math
import sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

S = 1024
DARK = (45, 24, 8)


def polar():
    y, x = np.mgrid[0:S, 0:S] + 0.5
    dx, dy = x - S / 2, y - S / 2
    return np.hypot(dx, dy), np.arctan2(dy, dx)


def ring(im, r0, r1, flip=False):
    """A brass band, lit from the top left, with a bright ridge along its middle."""
    r, a = polar()
    lit = 0.5 + 0.5 * np.cos(a + math.radians(125)) * (-1 if flip else 1)
    ridge = np.exp(-(((r - (r0 + r1) / 2) / ((r1 - r0) * 0.28)) ** 2))
    t = np.clip(0.15 + 0.6 * lit + 0.3 * ridge, 0, 1)[..., None]
    lo, mid, hi = (np.array(c, float) for c in ((112, 62, 18), (214, 150, 52), (255, 232, 158)))
    col = np.where(t < 0.6, lo + (mid - lo) * t / 0.6, mid + (hi - mid) * (t - 0.6) / 0.4)
    mask = np.clip(np.minimum(r - r0, r1 - r) + 0.5, 0, 1)
    im.alpha_composite(Image.fromarray(np.dstack([col, mask * 255]).astype(np.uint8), "RGBA"))


def spot(a, r):
    return S / 2 + math.cos(a) * r, S / 2 + math.sin(a) * r


def leaf(d, a, r, length, width, lean):
    """One engraved leaf lying along the band."""
    x, y = spot(a, r)
    t = a + math.pi / 2 + lean
    ux, uy = math.cos(t), math.sin(t)
    left, right = [], []
    for k in range(13):
        u = k / 12
        w = width * math.sin(math.pi * u ** 0.8)
        px, py = x + ux * length * (u - 0.5), y + uy * length * (u - 0.5)
        left.append((px - uy * w, py + ux * w))
        right.append((px + uy * w, py - ux * w))
    d.polygon(left + right[::-1], fill=(122, 70, 22, 255), outline=DARK + (255,))
    d.line([left[0], left[-1]], fill=(255, 226, 150, 255), width=4)


def draw(face, plain):
    im = Image.new("RGBA", (S, S))
    d = ImageDraw.Draw(im)
    inner = 448 if plain else 400
    out = 498 if plain else 492
    d.ellipse([S / 2 - out] * 2 + [S / 2 + out] * 2, fill=DARK + (255,))
    if not plain:  # small gear teeth round the outside
        for k in range(36):
            a = math.tau * k / 36
            d.line([spot(a, 470), spot(a, 511)], fill=DARK + (255,), width=52)
            d.line([spot(a, 470), spot(a, 505)], fill=(206, 142, 50, 255), width=38)
    r, _ = polar()
    t = np.clip(r / inner, 0, 1)[..., None]
    teal = np.array((30, 122, 122)) * (1 - t) + np.array((4, 42, 50)) * t
    disc = np.clip(inner - r + 0.5, 0, 1)
    back = Image.fromarray(np.dstack([teal, disc * 255]).astype(np.uint8), "RGBA")
    im.alpha_composite(back)
    # Bink, clipped to the dial, with a warm glow behind so dark fur stands off the teal.
    cx, cy, w = (668, 320, 560) if plain else (655, 345, 730)
    box = (cx - w // 2, cy - w // 2, cx - w // 2 + w, cy - w // 2 + w)
    size = inner * 2
    cat = face.crop(box).resize((size, size), Image.LANCZOS)
    layer = Image.new("RGBA", (S, S))
    layer.paste(cat, (S // 2 - inner, S // 2 - inner))
    halo = layer.getchannel("A").filter(ImageFilter.GaussianBlur(26))
    glow = Image.new("RGBA", (S, S), (255, 196, 96, 0))
    glow.putalpha(Image.fromarray((np.asarray(halo) * 0.6 * disc).astype(np.uint8)))
    im.alpha_composite(glow)
    if plain:  # lift the fur a little so it isn't a black blob at 16 px
        c = np.asarray(layer).astype(float)
        c[..., :3] = 255 * (c[..., :3] / 255) ** 0.8
        eyes = np.clip((c[..., 0] - c[..., 2] - 90) / 60, 0, 1)[..., None]
        c[..., :3] += (np.array((255, 178, 30)) - c[..., :3]) * eyes * 0.6
        layer = Image.fromarray(c.astype(np.uint8), "RGBA")
    layer.putalpha(Image.fromarray((np.asarray(layer.getchannel("A")) * disc).astype(np.uint8)))
    im.alpha_composite(layer)
    # The bezel.
    if plain:
        ring(im, inner - 4, 494)
        return im
    ring(im, 412, 490)
    ring(im, 396, 416, True)
    d = ImageDraw.Draw(im)
    for q in range(12):
        a = math.tau * q / 12 - math.pi / 2
        for s in (-1, 1):
            leaf(d, a + s * 0.13, 451, 74, 15, s * 0.28 + (math.pi if s < 0 else 0))
        x, y = spot(a, 451)
        b = 22 if q % 3 == 0 else 15
        d.ellipse([x - b, y - b, x + b, y + b], fill=DARK + (255,))
        d.ellipse([x - b + 4, y - b + 4, x + b - 4, y + b - 4], fill=(236, 176, 74, 255))
        d.ellipse([x - b * 0.5, y - b * 0.55, x, y - b * 0.05], fill=(255, 244, 200, 255))
    return im


if __name__ == "__main__":
    root = Path(sys.argv[1])
    face = Image.open(root / "docs/concept/characters/portraits/bink-transparent.png")
    full, plain = draw(face, False), draw(face, True)
    sizes = {s: (plain if s <= 48 else full).resize((s, s), Image.LANCZOS) for s in (16, 24, 32, 48, 64, 128, 256)}
    for s in (16, 24, 32, 48):
        sizes[s] = sizes[s].filter(ImageFilter.UnsharpMask(0.6, 60, 0))
    art = root / "game/art"
    sizes[256].save(art / "icon.png")
    sizes[256].save(art / "icon.ico", sizes=[(s, s) for s in sizes], append_images=[sizes[s] for s in sizes if s != 256])
