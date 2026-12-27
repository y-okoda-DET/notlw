"""薪（2026-12-25、ユーザー、試作360 #13「この木、安っぽい。モノっぽい」：居間のストーブの横の薪箱。地下の薪の山も同じ物だった）.

It was five plain cylinders in floor-board brown on a solid box. Split logs now: a round cut into halves, quarters and thirds, the
bark on its round side (Poly Haven jolcham_oak_bark_01, CC0), the split faces torn along the grain, the sawn ends pale with their
rings and drying cracks (drawn here: end_grain). In the living room they stand in a slatted crate with a few on the floor.

  split(name, M, centre, along, seed, r, length, kind) -> object      kind: 1 half, 2 quarter, 3 third, 0 whole
  crate(M, X, Y, x0, y0, x1, y1)  /  stack(M, X, Y, x, y, z0, n, rows)
"""
import math, os, random
import numpy as np
import bpy
from mathutils import Matrix, Vector
import lib, paths as P

def end_grain(path):
    if os.path.exists(path): return
    from PIL import Image
    n = 512; y, x = np.mgrid[0:n, 0:n] / (n / 2.0) - 1.0; r = np.random.default_rng(5)
    a = np.arctan2(y, x); d = np.hypot(x + .06, y - .04)
    wob = sum(np.sin(a * k + r.uniform(0, 6)) * .012 / k for k in range(1, 7))
    q = (d + wob) * 17; rings = .5 + .5 * np.cos(q * 2 * np.pi); rings = rings ** 3
    fine = r.normal(0, 1, (n, n)); fine = (fine + np.roll(fine, 1, 0) + np.roll(fine, 1, 1)) / 3
    v = .74 - .17 * rings - .10 * (d < .32) + .035 * fine
    for _ in range(11):                       # drying cracks from the heart outward
        t = r.uniform(-np.pi, np.pi); w = r.uniform(.006, .02); l0, l1 = r.uniform(.05, .4), r.uniform(.5, 1.0)
        da = np.abs(np.angle(np.exp(1j * (a - t - .05 * np.sin(d * 9))))) * d
        v -= .45 * np.clip(1 - da / (w * np.clip((l1 - d) / (l1 - l0), 0, 1) + 1e-6), 0, 1) * ((d > l0) & (d < l1))
    v = np.clip(v, 0, 1); im = np.stack([v * 1.0, v * .80, v * .56], -1)
    os.makedirs(os.path.dirname(path), exist_ok=True); Image.fromarray((np.clip(im, 0, 1) * 255).astype('uint8')).save(path)

def mats(M):
    if 'fw_bark' in M: return
    path = os.path.join(P.ASSETS, 'tex', 'firewood_end.png'); end_grain(path)
    ph = lambda n: os.path.join(P.ASSETS, 'tex', 'ph', n + '.jpg')
    M['fw_bark'] = lib.mat_image('fw_bark', ph('jolcham_oak_bark_01_diff'), rough=.95, bump=.6, tint=(.95, .85, .75))
    M['fw_split'] = lib.mat_image('fw_split', ph('raw_plank_wall_diff'), rough=.85, bump=.35, tint=(1.1, .88, .66))
    M['fw_end'] = lib.mat_image('fw_end', path, rough=.9, bump=.3)

def split(name, M, c, along, seed, r=.075, length=.36, kind=2, roll=None):
    """one piece: its length along `along`, its middle at c. The section is a sector of the round (the round side bark)"""
    rn = random.Random(seed); mats(M)
    ang = {0: math.tau, 1: math.pi, 2: math.pi / 2, 3: math.tau / 3}[kind] * (rn.uniform(.92, 1.08) if kind else 1)
    n = max(5, int(ang / .32)); m = 9
    arc = [(-ang / 2 + ang * i / n) for i in range(n + 1)] if kind else [math.tau * i / 20 for i in range(20)]
    f1, f2, f3 = (rn.uniform(0, 6) for _ in range(3)); bend = rn.uniform(-.012, .012)
    secs = []
    for j in range(m + 1):
        t = j / m; z = (t - .5) * length; cx = bend * math.sin(math.pi * t)
        ring = []
        for a in arc:
            rr = r * (1 + .05 * math.sin(3 * a + f1 + t * 2) + .035 * math.sin(7 * a + f2 - t * 5) + .03 * math.sin(t * 9 + f3))
            ring.append((cx + rr * math.cos(a), rr * math.sin(a), z))
        if kind:   # the two torn faces: a step or two of points between the bark and the heart, splintered
            q = 4
            def face(a, sg):
                return [(cx + r * k / q * math.cos(a) - math.sin(a) * sg * (.0032 * math.sin(k * 2.3 + f1) + .0012 * math.sin(t * 5 + k)), r * k / q * math.sin(a) + math.cos(a) * sg * (.0032 * math.sin(k * 2.3 + f1) + .0012 * math.sin(t * 5 + k)), z) for k in range(1, q)]
            ring = ring + face(ang / 2, 1)[::-1] + [(cx + rn.uniform(-.003, .003), rn.uniform(-.003, .003), z)] + face(-ang / 2, -1)
        secs.append(ring)
    k = len(secs[0]); v = [p for s in secs for p in s]; faces = []; mi = []; uv = []
    nb = n if kind else k
    for j in range(m):
        for i in range(k):
            i2 = (i + 1) % k
            faces.append((j * k + i, j * k + i2, (j + 1) * k + i2, (j + 1) * k + i))
            bark = i < nb; mi.append(0 if bark else 1)
            s = i * .13 + seed * .37 if bark else .05 + (i - nb) * .009 + (seed * 5 % 7) * .13
            ds = .13 if bark else .009; q = .55 if bark else 1.6; t0, t1 = j / m * length / q + seed * .21, (j + 1) / m * length / q + seed * .21
            uv.append([(s, t0), (s + ds, t0), (s + ds, t1), (s, t1)] if bark else [(t0, s), (t0, s + ds), (t1, s + ds), (t1, s)])
    ex = lambda p: (.5 + .47 * p[0] / (r * 1.1), .5 + .47 * p[1] / (r * 1.1))
    b0, b1 = len(v), len(v) + k
    v += secs[0] + secs[-1]
    faces.append(tuple(range(b0, b0 + k))[::-1]); mi.append(2); uv.append([ex(p) for p in secs[0]][::-1])
    faces.append(tuple(range(b1, b1 + k))); mi.append(2); uv.append([ex(p) for p in secs[-1]])
    o = lib.mesh_obj(name, v, faces)
    for mm in ('fw_bark', 'fw_split', 'fw_end'): o.data.materials.append(M[mm])
    l = o.data.uv_layers.new().data
    for p, a, u in zip(o.data.polygons, mi, uv):
        p.material_index = a; p.use_smooth = a == 0
        for li, q in zip(p.loop_indices, u): l[li].uv = q
    z = Vector(along).normalized(); x = z.orthogonal().normalized()
    R = Matrix((x, z.cross(x), z)).transposed().to_4x4()
    o.matrix_world = Matrix.Translation(Vector(c)) @ R @ Matrix.Rotation(rn.uniform(0, math.tau) if roll is None else roll, 4, 'Z')
    return o

def crate(M, X, Y, box, x0, y0, x1, y1):
    """a slatted crate of rough boards (y the short way), the logs lying along x in it, two against the wall side, one on the floor"""
    mats(M); rn = random.Random(3); t = .014
    for (px, py) in ((x0, y0), (x1 - .03, y0), (x0, y1 - .03), (x1 - .03, y1 - .03)):
        box('furn_basket', px, py, px + .03, py + .03, 0, .335, M['fw_split'])
    for i in range(4):
        z0 = .02 + i * .078; dz = rn.uniform(.056, .064)
        for (a0, b0, a1, b1) in ((x0 - rn.uniform(0, .008), y0 - t, x1 + rn.uniform(0, .008), y0), (x0 - rn.uniform(0, .008), y1, x1 + rn.uniform(0, .008), y1 + t)):
            box('furn_basket', a0, b0, a1, b1, z0, z0 + dz, M['fw_split'])
        for (a0, b0, a1, b1) in ((x0 - t, y0 - t, x0, y1 + t), (x1, y0 - t, x1 + t, y1 + t)):
            box('furn_basket', a0, b0, a1, b1, z0 + .01, z0 + .01 + dz * .9, M['fw_split'])
    box('furn_basket', x0, y0, x1, y1, .01, .025, M['fw_split'])
    cx = (x0 + x1) / 2; w = y1 - y0; s = 0
    # laid in rows, thick and thin, none of them quite straight
    for (row, zz) in enumerate((.09, .19, .29, .385)):
        n = (3, 3, 3, 2)[row]
        for i in range(n):
            s += 1; r = rn.uniform(.062, .078); yy = y0 + w * (i + .5 + (.5 if row == 3 else 0)) / 3 + rn.uniform(-.012, .012)
            split('furn_log', M, (X(cx + rn.uniform(-.015, .015)), Y(yy), zz + rn.uniform(-.008, .012)), (1, rn.uniform(-.09, .09), rn.uniform(-.05, .06)), s, r, rn.uniform(.36, .41), rn.choice((1, 2, 2, 3)))
    split('furn_log', M, (X(cx + .06), Y(y1 + .11), .052), (1, .35, 0), 41, .066, .37, 1, roll=0.9)

def stack(M, X, Y, x, y, z0, cols=5, rows=4, length=.42):
    """against a wall, the sawn ends to the room (along x)"""
    s = 60; rn = random.Random(8)
    for j in range(rows):
        for i in range(cols - (j % 2)):
            s += 1; r = rn.uniform(.058, .076)
            split('cwood', M, (X(x + rn.uniform(-.02, .02)), Y(y + (i + (j % 2) * .5) * .118), z0 + .06 + j * .098), (1, rn.uniform(-.07, .07), rn.uniform(-.03, .03)), s, r, length * rn.uniform(.92, 1.05), rn.choice((0, 1, 2, 2, 3)))
