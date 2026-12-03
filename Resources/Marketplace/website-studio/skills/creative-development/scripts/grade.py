#!/usr/bin/env python3
"""One look for every photo of a site.

Stock photos come from different cameras, rooms and hours, so a filter on top is not enough: a warm photo stays
warm, a cool one stays cool, and side by side they clash. This script first matches every photo to one reference
photo (usually the hero): colour balance and contrast are moved to the reference's statistics in a perceptual
colour space (Reinhard-style transfer in Lab, softened so the photo keeps its own character). Then one shared look
goes on top: a gentle S-curve, lifted blacks and capped whites in the site's own ink and paper colours, a little
grain. Output: WebP in the given widths, plus a contact sheet to check the set at a glance.

    python3 grade.py <src-folder> <out-folder> --ref hero.jpg [--ink 1C1611] [--paper F6F1E8]
                     [--strength 0.6] [--warmth 0.02] [--widths 800,1600] [--grain 0.012]

Needs Pillow and NumPy (`python3 -m pip install --user pillow numpy`). Without them, say so in DONE.md and fall back
to choosing photos that already share light and colour.
"""
import argparse
import os
import sys

try:
    import numpy as np
    from PIL import Image
except ImportError:  # pragma: no cover - reported to the agent
    sys.exit("grade.py needs Pillow and NumPy: python3 -m pip install --user pillow numpy")

PHOTO = (".jpg", ".jpeg", ".png", ".webp")


def srgb_to_linear(c):
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def linear_to_srgb(c):
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * np.power(np.clip(c, 0, None), 1 / 2.4) - 0.055)


M_XYZ = np.array([[0.4124, 0.3576, 0.1805], [0.2126, 0.7152, 0.0722], [0.0193, 0.1192, 0.9505]], np.float32)
M_RGB = np.linalg.inv(M_XYZ).astype(np.float32)
WHITE = np.array([0.95047, 1.0, 1.08883], np.float32)


def to_lab(rgb):
    xyz = srgb_to_linear(rgb) @ M_XYZ.T / WHITE
    f = np.where(xyz > 0.008856, np.cbrt(xyz), 7.787 * xyz + 16 / 116)
    return np.stack([116 * f[..., 1] - 16, 500 * (f[..., 0] - f[..., 1]), 200 * (f[..., 1] - f[..., 2])], -1)


def to_rgb(lab):
    fy = (lab[..., 0] + 16) / 116
    fx, fz = fy + lab[..., 1] / 500, fy - lab[..., 2] / 200
    f = np.stack([fx, fy, fz], -1)
    xyz = np.where(f ** 3 > 0.008856, f ** 3, (f - 16 / 116) / 7.787) * WHITE
    return np.clip(linear_to_srgb(xyz @ M_RGB.T), 0, 1)


def hex_rgb(value):
    value = value.lstrip("#")
    return np.array([int(value[i:i + 2], 16) for i in (0, 2, 4)], np.float32) / 255


def load(path, size=None):
    im = Image.open(path).convert("RGB")
    if size:
        im.thumbnail((size, size))
    return np.asarray(im, np.float32) / 255


def stats(lab):
    flat = lab.reshape(-1, 3)
    return flat.mean(0), flat.std(0) + 1e-6


def match(rgb, ref_stats, strength):
    lab = to_lab(rgb)
    mean, std = stats(lab)
    rmean, rstd = ref_stats
    # Lightness keeps more of its own contrast; colour moves further towards the reference.
    scale = np.array([0.45, 1.0, 1.0], np.float32) * strength
    target = (lab - mean) * (rstd / std) + rmean
    return to_rgb(lab + (target - lab) * scale)


def look(rgb, ink, paper, warmth, grain, rng):
    lum = rgb @ np.array([0.2126, 0.7152, 0.0722], np.float32)
    rgb = rgb + (1 - lum)[..., None] * np.array([warmth, warmth * 0.3, -warmth * 1.2], np.float32)
    rgb = np.clip(rgb, 0, 1)
    rgb = rgb + 0.16 * (rgb - rgb * rgb) * (2 * rgb - 1)
    rgb = ink + np.clip(rgb, 0, 1) * (paper - ink)
    if grain:
        rgb = rgb + rng.normal(0, grain, rgb.shape[:2])[..., None].astype(np.float32)
    return np.clip(rgb, 0, 1)


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("src")
    ap.add_argument("out")
    ap.add_argument("--ref", required=True, help="file name in src (or a path) whose light all others follow")
    ap.add_argument("--ink", default="1A1714")
    ap.add_argument("--paper", default="F7F3EC")
    ap.add_argument("--strength", type=float, default=0.6)
    ap.add_argument("--warmth", type=float, default=0.02)
    ap.add_argument("--grain", type=float, default=0.012)
    ap.add_argument("--widths", default="800,1600")
    a = ap.parse_args()
    os.makedirs(a.out, exist_ok=True)
    ref_path = a.ref if os.path.exists(a.ref) else os.path.join(a.src, a.ref)
    ref_stats = stats(to_lab(load(ref_path, 512)))
    ink, paper = hex_rgb(a.ink), hex_rgb(a.paper)
    rng = np.random.default_rng(7)
    widths = [int(w) for w in a.widths.split(",") if w.strip()]
    thumbs = []
    for name in sorted(os.listdir(a.src)):
        if not name.lower().endswith(PHOTO) or name.startswith("."):
            continue
        rgb = load(os.path.join(a.src, name))
        done = look(match(rgb, ref_stats, a.strength), ink, paper, a.warmth, a.grain, rng)
        img = Image.fromarray((done * 255 + 0.5).astype(np.uint8))
        stem = os.path.splitext(name)[0]
        for w in widths:
            copy = img.copy()
            if copy.width > w:
                copy = copy.resize((w, round(copy.height * w / copy.width)), Image.LANCZOS)
            copy.save(os.path.join(a.out, f"{stem}-{w}.webp"), "WEBP", quality=82, method=6)
            print(f"{stem}-{w}.webp  {copy.width}x{copy.height}")
        thumb = img.copy()
        thumb.thumbnail((360, 360))
        thumbs.append(thumb)
    if thumbs:
        cols = min(4, len(thumbs))
        rows = (len(thumbs) + cols - 1) // cols
        sheet = Image.new("RGB", (cols * 370, rows * 370), tuple(int(c * 255) for c in paper))
        for i, t in enumerate(thumbs):
            sheet.paste(t, ((i % cols) * 370 + 5, (i // cols) * 370 + 5))
        sheet.save(os.path.join(a.out, "_contact-sheet.jpg"), quality=85)
        print("contact sheet: _contact-sheet.jpg (open it: do the photos look like one shoot?)")


if __name__ == "__main__":
    main()
