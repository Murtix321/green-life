"""Green Life uygulama simgesini üretir (özgün yaprak işareti, Buzlu Cam yeşilleri).
Çıktı: res/ altında Android mipmap PNG'leri ve uyarlanabilir simge XML'i."""
import math
import pathlib
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageChops

S = 2048
OUT = pathlib.Path(__file__).parent / "res"


def gradient():
    yy, xx = np.mgrid[0:S, 0:S]
    t = np.clip((xx * 0.45 + yy * 0.9) / (S * 1.35), 0, 1)[..., None]
    top, bot = np.array([0xA4, 0xD0, 0xAD]), np.array([0x26, 0x5C, 0x3B])
    bg = Image.fromarray((top * (1 - t) + bot * t).astype("uint8"), "RGB")
    hl = Image.new("L", (S, S), 0)
    ImageDraw.Draw(hl).ellipse((-500, -900, 1500, 700), fill=60)
    return Image.composite(Image.new("RGB", (S, S), "white"), bg, hl.filter(ImageFilter.GaussianBlur(180)))


def leaf_layer(scale):
    """Şeffaf zemin üzerinde gölgeli beyaz yaprak (RGBA)."""
    cx, cy, sc, rot = S * 0.53, S * 0.47, S * scale, math.radians(38)

    def tf(p):
        x, y = p
        return (cx + (x * math.cos(rot) - y * math.sin(rot)) * sc, cy + (x * math.sin(rot) + y * math.cos(rot)) * sc)

    def edge(t, w=0.58):
        return w * math.sin(math.pi * t) ** 0.85 * (1 - 0.18 * t)

    n = 240
    poly = [tf((edge(i / n), -1 + 2 * i / n)) for i in range(n + 1)] + [tf((-edge(i / n), -1 + 2 * i / n)) for i in range(n, -1, -1)]
    mask = Image.new("L", (S, S), 0)
    ImageDraw.Draw(mask).polygon(poly, fill=255)
    layer = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    sh = ImageChops.offset(mask.filter(ImageFilter.GaussianBlur(60 * scale / .3)).point(lambda v: int(v * .30)), 30, 60)
    layer.paste((14, 42, 26, 255), (0, 0), sh)
    layer.paste((244, 248, 244, 255), (0, 0), mask)
    vein = Image.new("L", (S, S), 0)
    d = ImageDraw.Draw(vein)
    w = scale / .3
    d.line([tf((0.02 * math.sin(math.pi * i / 40), -0.86 + 1.86 * i / 40)) for i in range(41)], fill=255, width=int(34 * w), joint="curve")
    for y0 in (-0.5, -0.12, 0.26, 0.6):
        for s in (1, -1):
            pts = [tf((s * 0.42 * (i / 20) * (1 if y0 < 0.5 else 0.8), y0 + 0.05 - 0.30 * (i / 20) + 0.10 * (i / 20) ** 2)) for i in range(21)]
            d.line(pts, fill=255, width=int(20 * w), joint="curve")
    vein = ImageChops.multiply(vein, mask.filter(ImageFilter.MinFilter(int(61 * w) | 1)))
    layer.paste((0x5E, 0x9A, 0x6F, 255), (0, 0), vein)
    stem = Image.new("L", (S, S), 0)
    ImageDraw.Draw(stem).line([tf((0, 0.96)), tf((0.06, 1.30))], fill=255, width=int(40 * w))
    layer.paste((250, 252, 250, 255), (0, 0), stem)
    return layer


def main():
    bg = gradient()
    full = bg.copy()
    full.paste(leaf_layer(0.30), (0, 0), leaf_layer(0.30))
    full.resize((1024, 1024), Image.LANCZOS).save(pathlib.Path(__file__).parent / "icon_full.png")
    fg = leaf_layer(0.22)  # uyarlanabilir simgenin güvenli alanı (%66) içinde kalsın
    legacy = {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}
    for dens, px in legacy.items():
        d = OUT / f"mipmap-{dens}"
        d.mkdir(parents=True, exist_ok=True)
        full.resize((px, px), Image.LANCZOS).save(d / "ic_launcher.png")
        a = px * 108 // 48
        fg.resize((a, a), Image.LANCZOS).save(d / "ic_launcher_foreground.png")
        bg.resize((a, a), Image.LANCZOS).save(d / "ic_launcher_background.png")
    any_ = OUT / "mipmap-anydpi-v26"
    any_.mkdir(parents=True, exist_ok=True)
    (any_ / "ic_launcher.xml").write_text(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
        '    <background android:drawable="@mipmap/ic_launcher_background"/>\n'
        '    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>\n'
        "</adaptive-icon>\n"
    )


main()
