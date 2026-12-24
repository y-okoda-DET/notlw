"""夏の下草（2026-12-24、ユーザー「渡した3Dアセット、他に足せるものがないか…この時点で足して」、決定事項 12-24 21時19分）.

The ground under the cedars was the forest-floor picture and nothing standing on it: no grass, no fern, no sasa. It is
the middle of August on a mountain. This adds the summer undergrowth round the clearing, written with sand3d's tufts
(Sandflow, Apache 2.0, https://github.com/Sandflow-ai/sand3d; no asset from its datasets is used, so nothing needs a
credit line or a source check):

  grass   clumps of blades along the clearing's edge and down the open slope south of the porch (taller at the edge)
  sasa    thickets of short bamboo (stems and the leaves at their tops), in patches under the trees
  fern    rosettes of arching fronds (leaflets along a drooping rachis), scattered under the cedars

Never where a person stands or walks (入口のスレッドの 2026-12-24 の条件): not in the walkable clearing round the house
(with a margin), not on or beside the drive (the car is on it), not on the road or the slip; the porch's steps and the
front of the house are inside the clearing. Nothing here is walked on or collides: the walk boxes and the ground's
collision are made from other meshes (outside.walk_boxes, outside.WALK_MESHES).

The meshes are named ext_sugi_ug_*: in Godot they go with the cedars (main.gd: the dusk sky fill on layer 4, no shadow in
第1章, no shadow beyond 28 m, the draw distance trees_far, --lite=t). They are cut into 12 m tiles so the draw distance
works tile by tile. They are hidden from the renders here (hide_render), so the house's bounce bakes do not see them
and keep their cache: the glTF export takes the selected objects whether they render or not.

Entry: plant(M, ground, clear, centre, r_max, seed) -> (objects, triangles)
  ground(x, y) -> z       the ground the tufts stand on
  clear(x, y) -> bool     True where nothing may grow (people, the drive, the road)
"""
import math
import numpy as np
import bpy
import sand3d as s3d
import lib

TILE = 12.0

def mats(M):
    if 'ext_ug_grass' in M: return
    for k, c, r in (('ext_ug_grass', (.30, .34, .15), .8), ('ext_ug_dry', (.46, .41, .25), .85),
                    ('ext_ug_fern', (.22, .29, .11), .75), ('ext_ug_sasa', (.33, .38, .19), .45)):
        m = lib.mat_basic(k, c, r, spec=.25); m.use_backface_culling = False   # a blade is one face: seen from both sides
        M[k] = m

def _hash(x, y, k=0):
    """a value in [0, 1) fixed by the place (so a callback sees the same as the planter)"""
    v = np.sin(np.asarray(x) * 127.1 + np.asarray(y) * 311.7 + k * 74.7) * 43758.5453
    return v - np.floor(v)

def _fbm(x, y, seed):
    return (np.sin(x * .21 + seed) * np.sin(y * .17 + 2 * seed) + .5 * np.sin(x * .53 + y * .41 + 3 * seed)
            + .25 * np.sin(x * 1.3 - y * 1.1 + seed)) / 1.75

def _frames(pts, dirs=None):
    if dirs is None: return s3d.Frames([s3d.Frame((float(x), float(y), float(z))) for x, y, z in pts])
    return s3d.Frames([s3d.Frame((float(p[0]), float(p[1]), float(p[2])), normal=(float(d[0]), float(d[1]), float(d[2])))
                       for p, d in zip(pts, dirs)])

def _tufts(name, pts, h, w, blades, lean, seed, dirs=None, shape='blade'):
    if not len(pts): return None
    o = s3d.tufts(name, _frames(pts, dirs), h, w, blades=blades, lean=lean, shape=shape, seed=int(seed) % 2147483647)
    return o if len(o.data.polygons) else (bpy.data.objects.remove(o), None)[1]

# ------------------------------------------------------------------ the three kinds, as sites -> pieces
def grass(name, pts, tall, seed):
    """clumps: tall 0..1 per site (the edge of the wood grows taller than the open slope)"""
    t = {tuple(np.round(p[:2], 3)): v for p, v in zip(pts, tall)}
    hf = lambda x, y, z, n: np.array([(.22 + .5 * t.get((round(float(a), 3), round(float(b), 3)), .5)) * (.75 + .5 * _hash(a, b))
                                      for a, b in zip(x, y)])
    return _tufts(name, pts, hf, .03, 12, 46, seed)

def sasa(name, pts, seed, rng):
    """each site a few stems; at each stem's top three or four leaves held out sideways and a little down"""
    stems, tops, leaves, ldirs = [], [], [], []
    for (x, y, z) in pts:
        for _ in range(int(rng.integers(4, 8))):
            sx, sy = x + rng.normal(0, .07), y + rng.normal(0, .07)
            h = rng.uniform(.35, .75); lean = rng.normal(0, .1, 2)
            stems.append((sx, sy, z)); top = (sx + lean[0] * h, sy + lean[1] * h, z + h); tops.append((lean[0], lean[1], 1.0))
            a0 = rng.uniform(0, math.tau)
            for k in range(int(rng.integers(4, 6))):
                a = a0 + k * math.tau / 5 + rng.normal(0, .35); e = math.radians(rng.uniform(-35, 15))
                leaves.append((top[0], top[1], top[2] - rng.uniform(0, .14))); ldirs.append((math.cos(a) * math.cos(e), math.sin(a) * math.cos(e), math.sin(e)))
    parts = [_tufts(name + '_st', stems, lambda x, y, z, n: np.full(len(x), .55), .008, 1, 6, seed, dirs=tops),
             _tufts(name + '_lf', leaves, lambda x, y, z, n: .24 + .08 * _hash(x, y, 3), .065, 1, 6, seed + 1, dirs=ldirs)]
    return [p for p in parts if p]

def fern(name, pts, seed, rng):
    """5..8 fronds a plant; a frond rises and droops; leaflet pairs along it, longest a third of the way out"""
    by_len = {k: ([], []) for k in range(4)}
    for (x, y, z) in pts:
        n = int(rng.integers(5, 9)); a0 = rng.uniform(0, math.tau); L = rng.uniform(.6, 1.0)
        for f in range(n):
            a = a0 + f * math.tau / n + rng.normal(0, .25); e0 = math.radians(rng.uniform(55, 75)); droop = math.radians(rng.uniform(60, 95))
            p = np.array([x, y, z + .02]); steps = 9; seg = L / steps
            for i in range(steps):
                tt = (i + .5) / steps; e = e0 - droop * tt
                d = np.array([math.cos(a) * math.cos(e), math.sin(a) * math.cos(e), math.sin(e)])
                p = p + d * seg
                if i == 0: continue
                side = np.array([-math.sin(a), math.cos(a), 0.0])
                ll = L * .36 * (math.sin(math.pi * min(1, tt * 1.25)) ** .7) * (1 - .45 * tt)
                k = min(3, int(ll / (L * .36) * 4))
                for sgn in (1, -1):
                    dd = side * sgn * .85 + d * .45 + np.array([0, 0, -.12]); dd /= np.linalg.norm(dd)
                    by_len[k][0].append(tuple(p)); by_len[k][1].append(tuple(dd))
    out = []
    for k, (ps, ds) in by_len.items():
        o = _tufts(f'{name}_{k}', ps, lambda x, y, z, n, k=k: np.full(len(x), .06 + .045 * k), .028 + .01 * k, 1, 4, seed + k, dirs=ds)
        if o: out.append(o)
    return out

# ------------------------------------------------------------------ where
def plant(M, ground, clear, centre, r_max=30.0, seed=11, edge=None):
    """edge(x, y) -> metres from the nearest place where nothing may grow (the clearing's border), for the density"""
    mats(M)
    rng = np.random.default_rng(seed)
    cx, cy = centre
    # candidate sites on a jittered grid (25 cm), each kept by its own density
    g = np.arange(-r_max, r_max, .25)
    X, Y = np.meshgrid(g + cx, g + cy); X = X.ravel() + rng.uniform(-.12, .12, X.size); Y = Y.ravel() + rng.uniform(-.12, .12, Y.size)
    r = np.hypot(X - cx, Y - cy); m = r < r_max; X, Y = X[m], Y[m]
    ok = ~np.array([clear(x, y) for x, y in zip(X, Y)]); X, Y = X[ok], Y[ok]
    e = np.array([edge(x, y) for x, y in zip(X, Y)]) if edge else np.full(X.size, 5.0)
    u = rng.random(X.size); n1 = _fbm(X, Y, seed); n2 = _fbm(X * 1.7, Y * 1.7, seed + 5)
    fall = np.clip(1 - (np.hypot(X - cx, Y - cy) - r_max * .6) / (r_max * .4), 0, 1)   # thinning out toward r_max
    # per 1/16 m² cell: grass thick in the first 4 m past the border, then thin under the trees
    p_grass = (.42 * np.exp(-e / 3.5) + .05) * (.6 + .5 * n2) * fall
    p_sasa = np.where(n1 > .25, .16, 0) * np.clip((e - 1.0) / 2.0, 0, 1) * fall      # in patches, not at the very edge
    p_fern = .016 * np.clip((e - 2.0) / 3.0, 0, 1) * fall
    kind = np.full(X.size, -1)
    kind[u < p_grass] = 0
    kind[(u >= p_grass) & (u < p_grass + p_sasa)] = 1
    kind[(u >= p_grass + p_sasa) & (u < p_grass + p_sasa + p_fern)] = 2
    sel = kind >= 0; X, Y, kind, e = X[sel], Y[sel], kind[sel], e[sel]
    Z = np.array([ground(x, y) for x, y in zip(X, Y)]) - .01
    tall = np.clip(1 - e / 6.0, 0, 1) * .8 + .2 * _hash(X, Y, 9)
    objs = []; tris = 0
    ti = np.floor((X - cx) / TILE).astype(int); tj = np.floor((Y - cy) / TILE).astype(int)
    for key in sorted(set(zip(ti.tolist(), tj.tolist()))):
        w = (ti == key[0]) & (tj == key[1]); nm = f'ext_sugi_ug_{key[0] + 9}_{key[1] + 9}'
        P = np.stack([X[w], Y[w], Z[w]], 1)
        parts = []
        gm = kind[w] == 0
        if gm.any():
            dry = _hash(P[gm, 0], P[gm, 1], 5) < .18
            for flag, mat in ((False, 'ext_ug_grass'), (True, 'ext_ug_dry')):
                q = P[gm][dry == flag]
                if len(q):
                    o = grass(nm + ('_d' if flag else '_g'), [tuple(v) for v in q], tall[w][gm][dry == flag], seed + key[0] * 31 + key[1])
                    if o: o.data.materials.append(M[mat]); parts.append(o)
        for kk, fn, mat in ((1, sasa, 'ext_ug_sasa'), (2, fern, 'ext_ug_fern')):
            q = P[kind[w] == kk]
            if len(q):
                for o in fn(nm + ('_s' if kk == 1 else '_f'), [tuple(v) for v in q], seed + kk * 7 + key[0], rng):
                    o.data.materials.append(M[mat]); parts.append(o)
        if not parts: continue
        bpy.ops.object.select_all(action='DESELECT')
        for o in parts: o.select_set(True)
        bpy.context.view_layer.objects.active = parts[0]
        if len(parts) > 1: bpy.ops.object.join()
        j = bpy.context.view_layer.objects.active; j.name = nm; j.data.name = nm
        # the tile's origin at its middle, on the ground: Godot measures the draw distance from there
        mid = (cx + (key[0] + .5) * TILE, cy + (key[1] + .5) * TILE)
        off = np.array([mid[0], mid[1], float(np.median(P[:, 2]))])
        j.data.transform(__import__('mathutils').Matrix.Translation((-off[0], -off[1], -off[2])))
        j.location = tuple(off)
        j.hide_render = True
        while j.data.uv_layers: j.data.uv_layers.remove(j.data.uv_layers[0])   # one colour a material: no UVs to carry
        tris += sum(len(p.vertices) - 2 for p in j.data.polygons); objs.append(j)
    print('UNDERGROWTH', len(objs), 'tiles,', int(sel.sum()), 'sites (grass %d, sasa %d, fern %d),' % tuple(int((kind == k).sum()) for k in range(3)),
          tris, 'triangles', flush=True)
    return objs, tris
