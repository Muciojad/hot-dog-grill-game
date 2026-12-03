"""Postprocess AI-generated assets (docs/ASSET_PROMPTS.md §5).

Usage (from repo root, requires Pillow):
    python tool/postprocess_assets.py art_src/raw assets/images [--only food ...]

SRC holds raw cut-out originals (spark_sheet as 5 raw frames in one row),
DST receives game-ready PNGs.
"""
import sys
from pathlib import Path
from PIL import Image, ImageChops, ImageFilter

SRC = Path(sys.argv[1])
DST = Path(sys.argv[2])
SOLID_THRESHOLD = 32   # alpha above this counts as object
EDGE_KEEP_PX = 2       # antialiased rim width kept untouched


def fill_alpha_holes(im: Image.Image) -> Image.Image:
    a = im.getchannel('A')
    solid = a.point(lambda v: 255 if v > SOLID_THRESHOLD else 0)
    solid = solid.filter(ImageFilter.MinFilter(2 * EDGE_KEEP_PX + 1))
    out = im.copy()
    out.putalpha(ImageChops.lighter(a, solid))
    return out


SPILL_CUT_ALPHA = 96   # spill pixels below this alpha are dropped entirely
SPILL_CUT_EXCESS = 48  # ...when G - max(R, B) is at least this
SPILL_BAND_PX = 2      # despill band width inward from the translucent rim


def despill(im: Image.Image) -> Image.Image:
    """Remove green-screen fringe: cut faint green pixels, clamp G near the edge."""
    translucent = im.getchannel('A').point(lambda v: 255 if v < 255 else 0)
    band = translucent.filter(ImageFilter.MaxFilter(2 * SPILL_BAND_PX + 1)).load()
    out = im.copy()
    px = out.load()
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            excess = g - max(r, b)
            if a < SPILL_CUT_ALPHA and excess >= SPILL_CUT_EXCESS:
                px[x, y] = (0, 0, 0, 0)
            elif excess > 0 and band[x, y]:
                px[x, y] = (r, max(r, b), b, a)
    return out


def intensity(im: Image.Image) -> Image.Image:
    """alpha * luminance -> single channel."""
    lum = im.convert('RGB').convert('L')
    return ImageChops.multiply(im.getchannel('A'), lum)


def white_with_alpha(alpha: Image.Image) -> Image.Image:
    out = Image.new('RGBA', alpha.size, (255, 255, 255, 0))
    out.putalpha(alpha)
    return out


def save(im, name):
    im.save(DST / name, optimize=True)


def food():
    def keyed(im):
        return despill(fill_alpha_holes(im))

    for src, dst, process in [('sausage_raw.png', 'sausage_raw.png', keyed),
                              ('sausage-cooked.png', 'sausage_cooked.png', keyed),
                              ('sausage_burnt.png', 'sausage_burnt.png', keyed),
                              ('hotdog_bun_open.png', 'hotdog_bun_open.png', fill_alpha_holes),
                              ('grill_grate_9-16.png', 'grill_grate.png', lambda im: im)]:
        save(process(Image.open(SRC / src).convert('RGBA')), dst)
    old = DST / 'sausage-cooked.png'
    if old.exists():
        old.unlink()


def coals():
    im = Image.open(SRC / 'grill_bg_coals.png').convert('RGBA')
    bg = Image.new('RGBA', im.size, (0x2A, 0x24, 0x26, 255))
    bg.alpha_composite(im)
    save(bg.convert('RGB'), 'grill_bg_coals.png')


def glow_fx():
    for name in ['flame_glow.png', 'burst_star.png']:
        save(white_with_alpha(intensity(Image.open(SRC / name).convert('RGBA'))), name)
    # smoke: keep alpha, pure greyscale RGB (volume shading preserved, tint by modulate)
    im = Image.open(SRC / 'smoke_puff.png').convert('RGBA')
    grey = im.convert('RGB').convert('L')
    out = Image.merge('RGBA', (grey, grey, grey, im.getchannel('A')))
    save(out, 'smoke_puff.png')


def spark_sheet(cell=64, frames=6, margin_ratio=0.08):
    inten = intensity(Image.open(SRC / 'spark_sheet.png').convert('RGBA'))
    w, h = inten.size
    px = inten.load()
    cols = [max(px[x, y] for y in range(h)) > 8 for x in range(w)]
    groups, start = [], None
    for x, on in enumerate(cols + [False]):
        if on and start is None:
            start = x
        elif not on and start is not None:
            groups.append([start, x])
            start = None
    merged = []
    for g in groups:  # merge stray dust close to a frame
        if merged and g[0] - merged[-1][1] < 40:
            merged[-1][1] = g[1]
        else:
            merged.append(g)
    assert len(merged) == 5, f'expected 5 frames, got {len(merged)}: {merged}'

    crops = []
    for x0, x1 in merged:
        sub = inten.crop((x0, 0, x1, h))
        bb = sub.getbbox()
        sp = sub.load()
        # core = centroid of bright pixels in lowest 30 px of the frame
        bright = [(x, y) for y in range(max(0, bb[3] - 30), bb[3]) for x in range(sub.width)
                  if sp[x, y] >= 0.9 * max(sp[i, y] for i in range(sub.width)) and sp[x, y] > 128]
        cx = sum(p[0] for p in bright) / len(bright)
        cy = sum(p[1] for p in bright) / len(bright)
        crops.append((sub, bb, cx, cy))

    # uniform scale: largest extent from core in any direction must fit half-cell minus margin
    half = cell / 2 - cell * margin_ratio
    ext = max(max(cx - bb[0], bb[2] - cx, cy - bb[1], bb[3] - cy) for sub, bb, cx, cy in crops)
    scale = half / ext
    print(f'spark scale {scale:.3f}')

    frames_img = []
    for sub, bb, cx, cy in crops:
        nw, nh = max(1, round(sub.width * scale)), max(1, round(sub.height * scale))
        small = sub.resize((nw, nh), Image.LANCZOS)
        canvas = Image.new('L', (cell, cell), 0)
        canvas.paste(small, (round(cell / 2 - cx * scale), round(cell / 2 - cy * scale)))
        frames_img.append(canvas)
    # frame 6: almost invisible ember dust, derived from frame 5
    last = frames_img[-1]
    shrunk = last.resize((round(cell * 0.7),) * 2, Image.LANCZOS)
    f6 = Image.new('L', (cell, cell), 0)
    off = (cell - shrunk.width) // 2
    f6.paste(shrunk, (off, off))
    f6 = f6.point(lambda v: round(v * 0.35))
    frames_img.append(f6)
    assert len(frames_img) == frames

    sheet = Image.new('L', (cell * frames, cell), 0)
    for i, f in enumerate(frames_img):
        sheet.paste(f, (i * cell, 0))
    save(white_with_alpha(sheet), 'spark_sheet.png')


STEPS = {'food': food, 'coals': coals, 'glow_fx': glow_fx, 'spark_sheet': spark_sheet}

if __name__ == '__main__':
    only = sys.argv[sys.argv.index('--only') + 1:] if '--only' in sys.argv else list(STEPS)
    for step in only:
        STEPS[step]()
    print('done')
