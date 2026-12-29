"""2026-12-29（ユーザー、版381 #18「ここ何度も見る画面なのにちょっと物足りないビジュアルだね」、#20 浴室）: pictures for the ground-floor hall and the bathroom,
all drawn here (no outside material).
python3 blender/hall_tex.py  ->  assets/tex/hall_gyotaku.png  the owner's fish prints (two char: ink on paper, his hand beside them; no year)
                                 assets/tex/hall_map.png      his map of the mountain: contour lines, streams, pins' holes, a pencil ring
                                 assets/tex/walltile.png      white 10 cm wall tiles (one image = 1 m x 1 m)"""
import os, sys, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); import paths as P
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from scipy import ndimage as ND
OUT = f'{P.ASSETS}/tex'
rg = np.random.default_rng(5)
def noise(h, w, s, seed=0):
    r = np.random.default_rng(seed); n = ND.gaussian_filter(r.standard_normal((h, w)), s, mode='wrap'); return (n - n.mean()) / n.std()
def hand(size): return ImageFont.truetype(f'{P.ASSETS}/fonts/Yomogi-Regular.ttf', size)
def sm(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)

def fish(L, seed):
    """The ink of one char (iwana) printed on paper: 0..1, nose to the left. L: its length in pixels."""
    W = int(L * 1.12); H = int(L * .52); y0 = H * .52; x0 = L * .05
    yy, xx = np.mgrid[0:H, 0:W].astype(float); s = (xx - x0) / (L * .86)          # 0 nose, 1 the tail's root
    ks = [0, .03, .09, .18, .30, .45, .60, .74, .86, .95, 1.0]
    up = np.interp(s, ks, [.004, .026, .054, .080, .096, .096, .080, .058, .040, .034, .036]) * L
    lo = np.interp(s, ks, [.004, .022, .046, .074, .098, .104, .088, .056, .036, .032, .034]) * L
    up = ND.gaussian_filter1d(up, L * .012, axis=1); lo = ND.gaussian_filter1d(lo, L * .012, axis=1)
    bend = np.sin(s * 2.6 + .3) * L * .008; dy = yy - y0 - bend
    v = np.where(dy < 0, -dy / up, dy / lo)                                        # 0 the middle line, 1 the edge
    inside = (s > 0) & (s < 1.0)
    body = np.where(inside, sm(1.03, .97, v), 0)
    # the ink sits on the round of the body: strong along the back and the flank, thin on the belly and by the edge
    side = np.where(dy < 0, .95 - .10 * v, .92 - .42 * v ** 1.4)
    n1 = noise(H, W, L * .012, seed); n2 = noise(H, W, L * .0028, seed + 1); n3 = noise(H, W, 1.0, seed + 2)
    # scales: a fine net, laid along the body
    p = L * .0125; u = xx / p; w = dy / p * 1.15
    sc = np.minimum(np.abs(np.sin((u + w) * math.pi * .5)), np.abs(np.sin((u - w) * math.pi * .5)))
    scal = .58 + .42 * sm(.05, .34, sc)
    ink = body * side * np.where(s > .20, scal, 1.0)
    # pale spots of the char, on the back and flank
    r = np.random.default_rng(seed + 9)
    for _ in range(95):
        sx = r.uniform(.22, .97); q = r.uniform(-.86, .5); cx = x0 + sx * L * .86; i = min(W - 1, int(cx))
        cy = y0 + bend[0, i] + (q * up[0, i] if q < 0 else q * lo[0, i]); rr = L * r.uniform(.0045, .0085)
        ink *= 1 - .80 * np.exp(-(((xx - cx) / rr) ** 2 + ((yy - cy) / rr) ** 2) ** 1.6)
    ink *= 1 - .55 * np.where((s > .2), np.exp(-(((dy + L * .004) / (L * .0028)) ** 2)), 0)      # the lateral line
    # the head: the gill cover's two arcs, the jaw, the eye (left unprinted, its pupil put in with the brush)
    for (cx, rr, a) in ((.105, .085, .85), (.075, .070, .55)):
        d = np.hypot((s - cx) * .86 * L, dy * .92) - rr * L; ink *= 1 - a * np.where(s > cx, np.exp(-(d / (L * .0032)) ** 2), 0)
    jx = np.interp(s, [0, .035, .085], [0, .012, .030]) * L
    ink *= 1 - .9 * np.where((s > 0) & (s < .085), np.exp(-((dy - jx) / (L * .0028)) ** 2), 0)
    ex = x0 + .062 * L * .86; ey = y0 + bend[0, int(ex)] - .020 * L; de = np.hypot(xx - ex, yy - ey) / L
    ink = np.where(de < .0135, 0, ink); ink = np.where(np.abs(de - .0135) < .0016, 1.0, ink); ink = np.maximum(ink, sm(.0075, .0062, de))
    # fins: fans of rays from a root line
    def fin(sa, sb, side_, ln, lean, k=.80, cut=0.0, rays=15):
        nonlocal ink
        for i in range(rays * 26):
            t = i / (rays * 26 - 1); f = t * rays; ray = .35 + .65 * (abs(f - round(f)) < .20)
            sx = sa + (sb - sa) * t; j = int(np.clip(x0 + sx * L * .86, 0, W - 1))
            ry = y0 + bend[0, j] + (-up[0, j] if side_ < 0 else lo[0, j]) * .96
            l = ln * L * (1 - cut * t) * (.35 + .65 * math.sin(math.pi * min(1, t * 1.6 + .12) * .5)) * (1 - .18 * (t > .9) * (t - .9) * 10)
            m = int(l); q = np.linspace(0, 1, max(m, 2)); fx = j + q * l * math.sin(lean + t * .25); fy = ry + side_ * q * l * math.cos(lean + t * .25)
            a = k * ray * (1 - .35 * q)
            ix = np.clip(fx.astype(int), 0, W - 1); iy = np.clip(fy.astype(int), 0, H - 1); ink[iy, ix] = np.maximum(ink[iy, ix], a)
    fin(.43, .56, -1, .085, .55, cut=.45); fin(.80, .835, -1, .040, .95, cut=.2, rays=5)
    fin(.50, .56, 1, .060, .75, cut=.3, rays=9); fin(.71, .79, 1, .070, .60, cut=.45, rays=11)
    # the breast fin lies back over the flank, printed on it
    bx = x0 + .205 * L * .86; by = y0 + .045 * L
    for i in range(300):
        t = i / 299; an = .10 + .42 * t; l = L * (.095 - .035 * t); q = np.linspace(0, 1, int(l)); ray = 1.0 if (t * 11) % 1 < .55 else .15
        ix = (bx + q * l * math.cos(an)).astype(int); iy = (by + q * l * math.sin(an)).astype(int); ink[iy, ix] = ray * (.95 - .2 * q)
    # the tail: rays spread from its root, its edge a little hollow
    tx = x0 + .86 * L * .985; j = int(tx)
    for i in range(1500):
        t = i / 1499 * 2 - 1; an = t * .50; l = L * (.118 + .030 * t * t); q = np.linspace(0, 1, int(l) * 2)
        ry = y0 + bend[0, j] + t * up[0, j] * .95; ray = 1.0 if ((t + 1) * 11) % 1 < .62 else .30
        ix = np.clip((tx + q * l * math.cos(an)).astype(int), 0, W - 1); iy = np.clip((ry + q * l * math.sin(an)).astype(int), 0, H - 1)
        ink[iy, ix] = np.maximum(ink[iy, ix] * .5, ray * (.95 - .25 * q))
    ink = ND.gaussian_filter(ink, L * .0009)
    # where the paper did not take the ink
    ink *= np.clip(.98 + .16 * n1 + .10 * n2, .25, 1.08) * (1 - .30 * (n3 > 1.5)); ink = np.where(n2 > 2.25, ink * .35, ink)
    return np.clip(ink * 1.12, 0, 1)

def gyotaku():
    W, H = 1560, 1240   # 0.78 x 0.62 m
    ink = np.zeros((H, W))
    def put(a, x, y):
        h, w = a.shape; x1 = min(W, x + w); y1 = min(H, y + h); ink[y:y1, x:x1] = np.maximum(ink[y:y1, x:x1], a[:y1 - y, :x1 - x])
    put(fish(1180, 3), 60, 30); put(fish(840, 21), 90, 660)
    t = Image.new('L', (W, H), 0); d = ImageDraw.Draw(t)
    def column(s, x, y, f, sw):
        for ch in s: d.text((x + rg.uniform(-3, 3), y), ch, font=hand(f), fill=235, stroke_width=sw, stroke_fill=235); y += int(f * 1.04)
    column('岩魚', 1395, 90, 104, 4); column('一尺五寸', 1408, 330, 72, 2); column('奥の沢', 1290, 690, 78, 2); column('九月', 1180, 930, 60, 2)
    tx = np.asarray(t.filter(ImageFilter.GaussianBlur(1.0)), float) / 255
    tx *= np.clip(1.0 + .22 * noise(H, W, 5, 40), .3, 1.05)
    ink = np.maximum(ink, tx)
    fib = noise(H, W, (1.2), 50); cr = ND.gaussian_filter1d(noise(H, W, 2, 51), 26, axis=1)
    pap = np.array([222, 208, 176.0])[None, None] * (1 + .018 * fib + .02 * noise(H, W, 60, 52))[..., None]
    yy, xx = np.mgrid[0:H, 0:W]; ed = np.minimum(np.minimum(xx, W - xx), np.minimum(yy, H - yy)); pap *= (1 - .16 * np.exp(-ed / 46.0))[..., None]
    pap *= (1 - .10 * np.exp(-(((yy - H * .5) + 6 * np.sin(xx / 200)) / 3.0) ** 2))[..., None]    # folded once
    im = pap * (1 - ink[..., None] * .93) + np.array([20, 22, 26.0]) * ink[..., None] * .93
    im = Image.fromarray(np.clip(im, 0, 255).astype('uint8')); d = ImageDraw.Draw(im)
    x, y = 1296, 1010                                                                       # his seal
    d.rectangle([x, y, x + 74, y + 74], fill=(168, 44, 30)); d.text((x + 9, y + 8), '釣', font=hand(56), fill=(224, 208, 178), stroke_width=1, stroke_fill=(224, 208, 178))
    im.save(f'{OUT}/hall_gyotaku.png')

def themap():
    W, H = 1440, 1040    # 0.72 x 0.52 m
    yy, xx = np.mgrid[0:H, 0:W].astype(float)
    h = 1.15 * noise(H, W, 170, 60) + .42 * noise(H, W, 70, 61) + .13 * noise(H, W, 26, 62) + .9 * np.sin(xx / W * 3.0 + .4) + .6 * (1 - yy / H)
    h = ND.gaussian_filter(h, 5); gy, gx = np.gradient(h); g = np.hypot(gx, gy) + 1e-6
    lev = h * 7.0; near = np.abs(lev - np.round(lev)) / (g * 7.0); line = np.clip(1.35 - near, 0, 1)
    fat = np.clip(2.4 - np.abs(lev / 5 - np.round(lev / 5)) / (g * 1.4), 0, 1)
    im = np.ones((H, W, 3)) * np.array([226, 214, 184.0]); im *= (1 + .02 * noise(H, W, 40, 63))[..., None]
    shade = np.clip(.5 + (gx + gy) * 34, 0, 1); im *= (.86 + .16 * shade)[..., None]
    green = sm(-.2, .8, noise(H, W, 90, 64)); im *= (1 - green[..., None] * np.array([.14, .03, .16]))
    c = np.array([124, 78, 44.0]); a = np.maximum(line * .62, fat * .95)[..., None]; im = im * (1 - a) + c * a
    # streams: water let go downhill from high places
    acc = np.zeros((H, W)); r = np.random.default_rng(65)
    for _ in range(90):
        x, y = r.uniform(80, W - 80), r.uniform(80, H - 80); vx = vy = 0.0
        if h[int(y), int(x)] < .2: continue
        for _k in range(1500):
            i, j = int(y), int(x)
            if not (2 < i < H - 3 and 2 < j < W - 3): break
            vx = vx * .8 - gx[i, j] / g[i, j] * .6; vy = vy * .8 - gy[i, j] / g[i, j] * .6; n = math.hypot(vx, vy) + 1e-6; x += vx / n; y += vy / n; acc[int(y), int(x)] += 1
    riv = np.clip(ND.gaussian_filter((acc > 0) * 1.0 + (acc > 4) * 1.4, 1.5) * 1.6, 0, 1)[..., None]; im = im * (1 - riv) + np.array([44, 86, 132.0]) * riv
    im = Image.fromarray(np.clip(im, 0, 255).astype('uint8')); d = ImageDraw.Draw(im)
    for k in range(1, 6): d.line([(W * k / 6, 0), (W * k / 6, H)], fill=(150, 130, 104), width=1)
    for k in range(1, 4): d.line([(0, H * k / 4), (W, H * k / 4)], fill=(150, 130, 104), width=1)
    road = [(0, 830), (190, 800), (330, 850), (470, 790), (560, 700), (700, 690), (800, 610)]
    d.line(road, fill=(60, 44, 36), width=9, joint='curve'); d.line(road, fill=(232, 220, 190), width=4, joint='curve')
    d.rectangle([792, 594, 816, 616], fill=(40, 30, 28))                                     # the house, at the road's end
    for k in range(3):                                                                       # ringed again and again with a pencil
        cx, cy = 1105 + k * 3, 285 - k * 2; pts = [(cx + (92 + 5 * math.sin(a * 2 + k)) * math.cos(a), cy + (66 + 4 * math.cos(a * 3 + k)) * math.sin(a)) for a in np.linspace(.3 * k, 6.5 + .3 * k, 70)]
        d.line(pts, fill=(52, 48, 52), width=4)
    for (x, y) in ((420, 300), (610, 210), (905, 470), (1090, 300), (700, 880), (260, 560)):  # pins
        d.ellipse([x - 13, y - 9, x + 17, y + 21], fill=(150, 134, 108)); d.ellipse([x - 13, y - 13, x + 13, y + 13], fill=(176, 40, 28)); d.ellipse([x - 7, y - 8, x - 1, y - 2], fill=(236, 170, 150))
    m = 26; f = Image.new('RGB', (W, H), (228, 217, 190)); f.paste(im.crop((m, m, W - m, H - m)), (m, m)); d = ImageDraw.Draw(f); d.rectangle([m, m, W - m, H - m], outline=(60, 50, 44), width=3)
    a = np.asarray(f, float)
    yy, xx = np.mgrid[0:H, 0:W]
    for k in (1, 2, 3): a *= (1 - .13 * np.exp(-((xx - W * k / 4) / 3.0) ** 2) + .05 * np.exp(-((xx - W * k / 4 - 7) / 4.0) ** 2))[..., None]
    a *= (1 - .13 * np.exp(-((yy - H / 2) / 3.0) ** 2))[..., None]
    Image.fromarray(np.clip(a, 0, 255).astype('uint8')).save(f'{OUT}/hall_map.png')

def tiles():
    S = 1024; n = 10; c = S / n; yy, xx = np.mgrid[0:S, 0:S].astype(float)
    fx = np.minimum(xx % c, c - xx % c); fy = np.minimum(yy % c, c - yy % c); e = np.minimum(fx, fy)
    r = np.random.default_rng(8); tone = ND.zoom(r.uniform(-1, 1, (n, n)), (c + .001) and 1, order=0); t = tone[(yy // c).astype(int) % n, (xx // c).astype(int) % n]
    a = np.ones((S, S)) * 222 + t * 5 + 2 * noise(S, S, 3, 70)
    a = a * (.90 + .10 * sm(3, 9, e)); gr = sm(3.6, 2.0, e); a = a * (1 - gr) + (128 + 14 * noise(S, S, 14, 71)) * gr
    im = np.stack([a * .985, a, a * .985], -1); Image.fromarray(np.clip(im, 0, 255).astype('uint8')).save(f'{OUT}/walltile.png')
gyotaku(); themap(); tiles()
