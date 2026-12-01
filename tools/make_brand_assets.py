"""Derive the brand images from assets/branding/logo.png.

    python3 tools/make_brand_assets.py

logo.png is a 1024x1024 opaque square: a pin on the #0F172A brand background.
This script cuts the pin out of that background (the dark inside of the pin is
kept) and writes:

  logo_mark.png          transparent pin, tightly framed: used inside the app
  icon_foreground.png    Android adaptive-icon foreground (pin in the safe zone)
  splash_logo.png        flutter_native_splash image (iOS + Android < 12)
  splash_android12.png   Android 12+ splash icon (pin inside the 2/3 circle)

The app icon itself uses logo.png unchanged (it has no transparency).
"""

from collections import deque
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent / "assets" / "branding"
BG = np.array([15, 23, 42], float)  # #0F172A
SHADOW = np.array([30, 41, 59], float)  # ground shadow under the pin
# The solid colours the pin is drawn with (edges blend these with BG).
INK = np.array([[79, 209, 232], [251, 191, 36], [248, 250, 252]], float)


def _dist_to_segment(px, a, b):
    ab = b - a
    t = np.clip(((px - a) @ ab) / (ab @ ab), 0, 1)
    return np.linalg.norm(px - (a + t[..., None] * ab), axis=-1)


def cut_out(rgb: np.ndarray) -> np.ndarray:
    h, w, _ = rgb.shape
    # "Dark" = background, shadow, or a blend of the two.
    dark = _dist_to_segment(rgb, BG, SHADOW) < 8
    # Flood-fill from the border: only the dark area that touches the edge is
    # background. The navy inside the pin is enclosed and stays opaque.
    outside = np.zeros((h, w), bool)
    q = deque()
    for x in range(w):
        q.extend([(0, x), (h - 1, x)])
    for y in range(h):
        q.extend([(y, 0), (y, w - 1)])
    while q:
        y, x = q.popleft()
        if 0 <= y < h and 0 <= x < w and dark[y, x] and not outside[y, x]:
            outside[y, x] = True
            q.extend([(y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)])

    # Anti-aliased rim: pixels near the outside get alpha by projecting them
    # onto the BG -> ink line of whichever ink colour explains them best.
    rim = outside.copy()
    for _ in range(3):
        g = rim.copy()
        g[1:] |= rim[:-1]
        g[:-1] |= rim[1:]
        g[:, 1:] |= rim[:, :-1]
        g[:, :-1] |= rim[:, 1:]
        rim = g
    rim &= ~outside

    alpha = np.where(outside, 0.0, 1.0)
    color = rgb.copy()
    ys, xs = np.nonzero(rim)
    p = rgb[ys, xs] - BG
    best_err = np.full(len(p), np.inf)
    for ink in INK:
        d = ink - BG
        t = np.clip((p @ d) / (d @ d), 0, 1)
        err = np.linalg.norm(p - t[:, None] * d, axis=1)
        better = err < best_err
        best_err[better] = err[better]
        alpha[ys[better], xs[better]] = t[better]
        color[ys[better], xs[better]] = ink
    out = np.dstack([color, alpha * 255]).round().clip(0, 255).astype(np.uint8)
    return out


def place(mark: Image.Image, canvas: int, height: int) -> Image.Image:
    """Scale the mark to `height` px tall, centred on a transparent canvas."""
    w = round(mark.width * height / mark.height)
    m = mark.resize((w, height), Image.LANCZOS)
    c = Image.new("RGBA", (canvas, canvas), (0, 0, 0, 0))
    c.alpha_composite(m, ((canvas - w) // 2, (canvas - height) // 2))
    return c


def main():
    # numpy 2.0 + macOS Accelerate reports bogus matmul warnings; results are fine.
    np.seterr(all="ignore")
    logo = Image.open(ROOT / "logo.png").convert("RGB")
    mark = Image.fromarray(cut_out(np.asarray(logo, float)))
    mark = mark.crop(mark.getchannel("A").getbbox())

    # In-app mark: square, small margin, kept at full source resolution.
    side = round(max(mark.size) * 1.04)
    place(mark, side, mark.height).save(ROOT / "logo_mark.png", optimize=True)
    # Adaptive icon: 108dp canvas, safe circle 66dp (61%) -> pin ~55% tall.
    place(mark, 1024, 560).save(ROOT / "icon_foreground.png", optimize=True)
    # flutter_native_splash treats the image as 4x -> ~160pt on screen.
    place(mark, 640, 600).save(ROOT / "splash_logo.png", optimize=True)
    # Android 12: 1152px icon, content must fit a 768px circle.
    place(mark, 1152, 700).save(ROOT / "splash_android12.png", optimize=True)
    print("wrote", *(p.name for p in sorted(ROOT.glob("*.png"))))


if __name__ == "__main__":
    main()
