"""Draws the Hunter System app icon and every Android / iOS size.

    python3 tools/make_icon.py        (needs Pillow and numpy)

Output goes to app_icon/. Then `dart run tool/apply_app_icon.dart` copies it
into android/ and ios/ after `flutter create`.
"""
import math, os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageChops

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'app_icon')
N = 2048

def mesh(size):
    """Warm brown gradient with soft amber, terracotta and peach light."""
    h = w = size
    ys = np.linspace(0, 1, h)[:, None, None]
    top, mid, bot = np.array([30, 20, 16]), np.array([58, 38, 28]), np.array([20, 12, 9])
    base = np.where(ys < .5, top + (mid - top) * (ys / .5), mid + (bot - mid) * ((ys - .5) / .5))
    img = np.broadcast_to(base, (h, w, 3)).astype(float).copy()
    yy, xx = np.mgrid[0:h, 0:w]
    for fx, fy, r, col in [(0.15, 0.12, 0.62, (138, 101, 82)), (0.95, 0.30, 0.66, (217, 130, 74)),
                           (0.08, 0.80, 0.60, (181, 84, 58)), (0.90, 0.92, 0.62, (228, 139, 76)),
                           (0.50, 0.46, 0.38, (237, 179, 140))]:
        d = np.sqrt((xx / w - fx) ** 2 + (yy / h - fy) ** 2) / r
        a = np.clip(1 - d, 0, 1) ** 1.6 * 0.75
        for c in range(3):
            img[..., c] = img[..., c] * (1 - a) + col[c] * a
    return Image.fromarray(np.clip(img, 0, 255).astype('uint8'))

def hexagon(cx, cy, r, rot=90):
    return [(cx + r * math.cos(math.radians(rot + 60 * i)), cy + r * math.sin(math.radians(rot + 60 * i))) for i in range(6)]

def rounded_poly_mask(size, pts, blur=0):
    m = Image.new('L', (size, size), 0)
    ImageDraw.Draw(m).polygon(pts, fill=255)
    return m.filter(ImageFilter.GaussianBlur(blur)) if blur else m

def chevrons(size, cx, cy, s):
    """Two stacked upward chevrons as a mask, plus a vertical gradient layer."""
    m = Image.new('L', (size, size), 0)
    d = ImageDraw.Draw(m)
    w = s * 0.17
    for k, dy in enumerate((-0.20, 0.16)):
        y = cy + dy * s * 2
        pts = [(cx - s * 0.62, y + s * 0.30), (cx, y - s * 0.28), (cx + s * 0.62, y + s * 0.30)]
        d.line(pts, fill=255, width=int(w), joint='curve')
        for p in (pts[0], pts[2]):
            d.ellipse((p[0] - w / 2, p[1] - w / 2, p[0] + w / 2, p[1] + w / 2), fill=255)
        d.ellipse((pts[1][0] - w / 2, pts[1][1] - w / 2, pts[1][0] + w / 2, pts[1][1] + w / 2), fill=255)
    return m

def gradient_layer(size, top_rgb, bot_rgb, y0, y1):
    ys = np.clip((np.arange(size) - y0) / max(1, (y1 - y0)), 0, 1)[:, None, None]
    top, bot = np.array(top_rgb, float), np.array(bot_rgb, float)
    arr = np.broadcast_to(top + (bot - top) * ys, (size, size, 3)).astype('uint8')
    return Image.fromarray(arr)

def draw_mark(canvas, scale=1.0, with_glass_bg=True):
    """Paints the glass hexagon and chevrons onto canvas (RGBA) and returns it."""
    size = canvas.width
    cx = cy = size / 2
    R = size * 0.36 * scale
    pts = hexagon(cx, cy, R)
    mask = rounded_poly_mask(size, pts, blur=2)

    # drop shadow
    sh = Image.new('RGBA', canvas.size, (0, 0, 0, 0))
    shadow = Image.new('RGBA', canvas.size, (4, 6, 20, 150))
    sh.paste(shadow, (0, int(size * 0.02)), mask)
    canvas.alpha_composite(sh.filter(ImageFilter.GaussianBlur(size * 0.022)))

    # frosted glass body: blurred copy of what is behind, plus a cool tint
    base = canvas.convert('RGB')
    frost = base.filter(ImageFilter.GaussianBlur(size * 0.02))
    tint = Image.new('RGB', canvas.size, (255, 239, 226))
    glass = Image.blend(frost, tint, 0.16)
    # lighter toward the top-left
    ys, xs = np.mgrid[0:size, 0:size]
    light = np.clip(1 - ((xs + ys) / (2 * size) - 0.18) * 2.2, 0, 1) * 0.20
    glass_arr = np.array(glass, float) + light[..., None] * 255 * 0.5
    glass = Image.fromarray(np.clip(glass_arr, 0, 255).astype('uint8'))
    canvas.paste(glass.convert('RGBA'), (0, 0), mask)

    # light-catching rim (bright top-left, faint bottom-right)
    rim = Image.new('RGBA', canvas.size, (0, 0, 0, 0))
    rd = ImageDraw.Draw(rim)
    rd.polygon(pts, outline=(255, 255, 255, 255), width=int(size * 0.007))
    grad = np.clip(1 - ((xs + ys) / (2 * size) - 0.12) * 2.0, 0.15, 1)
    ra = np.array(rim)
    ra[..., 3] = (ra[..., 3] * grad).astype('uint8')
    canvas.alpha_composite(Image.fromarray(ra))

    # chevrons: cyan to violet gradient with a soft glow
    cm = chevrons(size, cx, cy + size * 0.005, R * 0.60)
    grad_layer = gradient_layer(size, (255, 246, 232), (255, 150, 96), int(cy - R * 0.6), int(cy + R * 0.6)).convert('RGBA')
    glow = Image.new('RGBA', canvas.size, (255, 160, 100, 0))
    glow.putalpha(cm.filter(ImageFilter.GaussianBlur(size * 0.035)).point(lambda v: int(v * 0.85)))
    canvas.alpha_composite(glow)
    layer = Image.new('RGBA', canvas.size, (0, 0, 0, 0))
    layer.paste(grad_layer, (0, 0), cm)
    canvas.alpha_composite(layer)
    # specular highlight on the glass
    hl = Image.new('RGBA', canvas.size, (255, 255, 255, 0))
    hm = Image.new('L', canvas.size, 0)
    ImageDraw.Draw(hm).ellipse((cx - R * 0.95, cy - R * 1.15, cx + R * 0.1, cy - R * 0.1), fill=55)
    hm = hm.filter(ImageFilter.GaussianBlur(size * 0.07))
    hm = ImageChops.multiply(hm, mask)
    hl.putalpha(hm)
    canvas.alpha_composite(hl)
    return canvas

def save(img, path, size, rgb=False):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    out = img.resize((size, size), Image.LANCZOS)
    (out.convert('RGB') if rgb else out).save(path)

def main():
    bg = mesh(N)
    full = bg.convert('RGBA')
    draw_mark(full, 1.0)

    # --- master + iOS (no transparency, full bleed; iOS rounds the corners) ---
    save(full, f'{OUT}/app_icon_1024.png', 1024, rgb=True)
    ios = {'20x20@1x': 20, '20x20@2x': 40, '20x20@3x': 60, '29x29@1x': 29, '29x29@2x': 58, '29x29@3x': 87,
           '40x40@1x': 40, '40x40@2x': 80, '40x40@3x': 120, '60x60@2x': 120, '60x60@3x': 180,
           '76x76@1x': 76, '76x76@2x': 152, '83.5x83.5@2x': 167, '1024x1024@1x': 1024}
    for name, px in ios.items():
        save(full, f'{OUT}/ios/AppIcon.appiconset/Icon-App-{name}.png', px, rgb=True)

    # --- Android legacy: rounded square ---
    def squircle(img, radius_frac=0.22):
        m = Image.new('L', img.size, 0)
        ImageDraw.Draw(m).rounded_rectangle((0, 0, img.width - 1, img.height - 1), int(img.width * radius_frac), fill=255)
        o = img.copy(); o.putalpha(m); return o
    legacy = squircle(full)
    for d, px in {'mdpi': 48, 'hdpi': 72, 'xhdpi': 96, 'xxhdpi': 144, 'xxxhdpi': 192}.items():
        save(legacy, f'{OUT}/android/res/mipmap-{d}/ic_launcher.png', px)

    # --- Android adaptive: background + foreground (mark inside the 66% safe zone) ---
    fg = Image.new('RGBA', (N, N), (0, 0, 0, 0))
    # draw glass over the real backdrop so frosting has something to blur, then keep only the mark
    tmp = bg.convert('RGBA'); draw_mark(tmp, 0.80)
    diff = ImageChops.difference(tmp.convert('RGB'), bg.convert('RGB')).convert('L').point(lambda v: 255 if v > 3 else 0).filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.GaussianBlur(4))
    fg = tmp.copy(); fg.putalpha(diff)
    for d, px in {'mdpi': 108, 'hdpi': 162, 'xhdpi': 216, 'xxhdpi': 324, 'xxxhdpi': 432}.items():
        save(fg, f'{OUT}/android/res/mipmap-{d}/ic_launcher_foreground.png', px)
        save(bg, f'{OUT}/android/res/mipmap-{d}/ic_launcher_background.png', px, rgb=True)
    os.makedirs(f'{OUT}/android/res/mipmap-anydpi-v26', exist_ok=True)
    open(f'{OUT}/android/res/mipmap-anydpi-v26/ic_launcher.xml', 'w').write(
        '<?xml version="1.0" encoding="utf-8"?>\n<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
        '    <background android:drawable="@mipmap/ic_launcher_background"/>\n'
        '    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>\n</adaptive-icon>\n')
    print('icons written to', os.path.abspath(OUT))

main()
