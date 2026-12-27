"""2026-12-27: Natsuki's zip hoodie, left on her bed (試作364/368: the scan was a ball of shreds, and pressed flat it was a bag;
in neither could a garment be read). Cut as one is cut, a front and a back joined round their edge (body, hood, two sleeves),
filled a little and dropped on the mattress by the cloth simulation, so it falls into its own folds: the hood toward the pillow,
one sleeve over the bed's edge, the other thrown back across. Kept as a file like the other cloths (cloth.py)."""
import os, math
import bpy, bmesh
import numpy as np
from mathutils import Vector
import cloth

RES = .0125
HEM, CUFF, NECK = .055, .055, .60

def _box(u, v, cu, cv, hu, hv, r):
    du, dv = abs(u - cu) - hu + r, abs(v - cv) - hv + r
    return math.hypot(max(du, 0), max(dv, 0)) + min(max(du, dv), 0) - r

SL = {1: ((.215, .515), (.600, .260)), -1: ((-.215, .515), (-.600, .260))}   # each sleeve: its shoulder, its cuff (u, v)
def _sleeve(u, v, s):
    (au, av), (bu, bv) = SL[s]
    du, dv = bu - au, bv - av; L = math.hypot(du, dv); du /= L; dv /= L
    t = (u - au) * du + (v - av) * dv; q = abs(-(u - au) * dv + (v - av) * du)
    k = max(0.0, min(1.0, t / L)); w = .098 - .034 * k - (.010 if t > L - CUFF else 0)
    return max(q - w, t - L, -t - .10), t, L

def _sdf(u, v):
    body = _box(u, v, 0, .30, .262 - .012 * max(0, (HEM - v) / HEM), .30, .03)
    body = max(body, (abs(u) * .36 + v - .655) / 1.063)          # the shoulders fall away from the neck
    hood = _box(u, v, 0, .735, .150 - .10 * max(0, v - .74), .150, .10)
    d = min(body, hood)
    for s in (1, -1):
        e = _sleeve(u, v, s)[0]; h = max(.03 - abs(d - e), 0) / .03; d = min(d, e) - h * h * .03 * .25
    return d

U0, U1, V0, V1 = -.72, .72, -.02, .92
def cloth_image(path, S=1024):
    """The cut's own picture: the front above, the back below. Fleece, ribbed cuffs and hem, the zip, the pockets' mouths, the lining in the hood."""
    from PIL import Image, ImageFilter
    h = round(S * (V1 - V0) / (U1 - U0)); uu, vv = np.meshgrid(np.linspace(U0, U1, S), np.linspace(V1, V0, h))
    rng = np.random.default_rng(1)
    def blur(a, r): return np.asarray(Image.fromarray(np.uint8(np.clip(a * 255, 0, 255))).filter(ImageFilter.GaussianBlur(r)), np.float32) / 255
    n = blur(rng.random((h, S)), 1.2); n = (n - n.mean()) / n.std(); m = blur(rng.random((h, S)), 22); m = (m - m.mean()) / m.std()
    out = []
    for front in (True, False):
        g = np.full((h, S), .47) + .018 * n + .016 * m   # sRGB
        def line(d, w, c): k = np.clip(1.5 - np.abs(d) / w, 0, 1); g[:] = g * (1 - k) + c * k
        rib = vv < HEM; g[rib] = (.33 + .035 * np.sin(uu * 2 * np.pi / .0075) + .01 * n)[rib]; line(vv - HEM, .0022, .22)
        for s in (1, -1):
            (au, av), (bu, bv) = SL[s]; L = math.hypot(bu - au, bv - av); du, dv = (bu - au) / L, (bv - av) / L
            t = (uu - au) * du + (vv - av) * dv; q = -(uu - au) * dv + (vv - av) * du; on = (np.abs(q) < .10) & (uu * s > .22)
            c = on & (t > L - CUFF); g[c] = (.33 + .035 * np.sin(q * 2 * np.pi / .0075) + .01 * n)[c]
            keep = g.copy(); line(t - (L - CUFF), .0022, .22); g[~on] = keep[~on]
            keep = g.copy(); line(uu * s - (.245 - .04 * np.clip((vv - .42) / .2, 0, 1)), .0022, .30); sh = (vv > .40) & (vv < .60); g[~sh] = keep[~sh]   # the armhole
        if front:
            r = np.sqrt((uu / .098) ** 2 + ((vv - .72) / .100) ** 2); k = np.clip((1.02 - r) / .05, 0, 1) * (vv > .60); g = g * (1 - k) + (.17 + .01 * n) * k
            keep = g.copy(); line((r - 1.10) * .1, .0022, .30); g[vv < .63] = keep[vv < .63]
            z = vv < .635; keep = g.copy(); line(np.abs(uu) - .014, .0018, .30); line(uu, .0062, .66 + .10 * np.sign(np.sin(vv * 2 * np.pi / .006))); g[~z] = keep[~z]
            pk = (vv > HEM) & (vv < .24); keep = g.copy(); line(np.abs(uu) - (.120 + .32 * (vv - HEM)), .0045, .20); g[~pk] = keep[~pk]
            for s in (1, -1):   # the cord, hanging from the hood
                keep = g.copy(); line(uu - s * (.045 + .010 * np.sin(vv * 40)), .0042, .74); cd = (vv > .46) & (vv < .645); g[~cd] = keep[~cd]
        out.append(np.clip(g, 0, 1))
    a = np.uint8(np.concatenate(out) * 255); Image.fromarray(np.stack([a, a, np.uint8(np.minimum(a * 1.03, 255))], -1)).save(path)

def material(path):
    cloth_image(path); m = bpy.data.materials.new('natsuki_hoodie'); m.use_nodes = True; nt = m.node_tree; b = nt.nodes['Principled BSDF']
    b.inputs['Roughness'].default_value = 1.0; b.inputs['Specular IOR Level'].default_value = .1
    t = nt.nodes.new('ShaderNodeTexImage'); t.image = bpy.data.images.load(path); t.image.pack(); nt.links.new(t.outputs[0], b.inputs['Base Color']); return m

def _cut():
    n = lambda a, b: np.arange(math.floor(a / RES), math.ceil(b / RES) + 1)
    U, W = n(-.72, .72), n(-.02, .92); idx = {}; pts = []
    ins = {(i, j) for i in U for j in W if _sdf(i * RES, j * RES) < RES * .35}
    cells = [(i, j) for i in U for j in W if all(q in ins for q in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)))]
    cnt = {}
    for i, j in cells:
        for q in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)): cnt[q] = cnt.get(q, 0) + 1
    edge = {q for q, k in cnt.items() if k < 4}
    P = {}
    for q in cnt:
        u, v = q[0] * RES, q[1] * RES
        if q in edge:   # onto the cut's own line
            for _ in range(4):
                e = 1e-3; d = _sdf(u, v); gu = (_sdf(u + e, v) - d) / e; gv = (_sdf(u, v + e) - d) / e; g = max(gu * gu + gv * gv, .25)
                u -= max(-.4 * RES, min(.4 * RES, d * gu / g)); v -= max(-.4 * RES, min(.4 * RES, d * gv / g))
        P[q] = (u, v)
    verts, faces, zip_, top, bot = [], [], [], {}, {}
    for q, (u, v) in P.items():
        h = 0.0 if q in edge else min(.030, .9 * math.sqrt(max(0, -_sdf(u, v)) * .012))
        top[q] = len(verts); verts.append((u, v, h))
        if q in edge: bot[q] = top[q]
        else: bot[q] = len(verts); verts.append((u, v, -h * .5))
    for i, j in cells:
        c = ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)); u, v = (i + .5) * RES, (j + .5) * RES
        faces.append([top[q] for q in c]); zip_.append(abs(u) < .013 and v < .625)
        faces.append([bot[q] for q in c][::-1]); zip_.append(0)
    return verts, faces, zip_

def make(name, at, ang, scale, z, mat, colliders, seed=3, frames=70):
    """at: the world place of the middle of its body (x, y); ang: the turn of its up (hem to hood) from world +Y; z: the top it lies on."""
    verts, faces, zip_ = _cut(); rng = np.random.default_rng(seed)
    B = [(rng.uniform(-.6, .6), rng.uniform(0, .9), rng.uniform(.08, .18), rng.uniform(-1, 1)) for _ in range(16)]
    ca, sa = math.cos(ang), math.sin(ang); out = []
    (au, av), (bu, bv) = SL[1]; du, dv = bu - au, bv - av; L = math.hypot(du, dv); du /= L; dv /= L
    for u, v, h in verts:
        lift = .020 * sum(s * math.exp(-((u - bu_) ** 2 + (v - bv_) ** 2) / (r * r)) for bu_, bv_, r, s in B)
        # the far sleeve thrown back over the front: turned about a line across it a hand below the shoulder
        t = (u - au) * du + (v - av) * dv; k0 = .13
        if u > .20 and t > k0:
            a = min(1.0, (t - k0) / .07) * math.pi * .97; r = .022; arc = min(t - k0, .07); rest = max(0.0, t - k0 - .07)
            f = k0 + (.07 / (math.pi)) * math.sin(a) * 1.0 - rest; up = (.07 / math.pi) * 2 * (1 - math.cos(a)) * .5 + .010 * min(1.0, rest / .05)
            q = -(u - au) * dv + (v - av) * du; tw = .55 * min(1.0, rest / .12)   # and down over the body, not back along itself
            pu, pv = f * du - q * dv, f * dv + q * du; ku, kv = k0 * du, k0 * dv; x_, y_ = pu - ku, pv - kv
            pu, pv = ku + x_ * math.cos(tw) - y_ * math.sin(tw), kv + x_ * math.sin(tw) + y_ * math.cos(tw)
            u, v = au + pu, av + pv; h = (h if a < math.pi / 2 else -h) + up + .055 * min(1.0, rest / .05)
        v2 = v - .33; x, y = u * scale, v2 * scale
        out.append((at[0] + x * ca - y * sa, at[1] + x * sa + y * ca, z + .016 + .5 * abs(lift) + h * scale))
    me = bpy.data.meshes.new(name); me.from_pydata(out, [], faces); 
    o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o)
    me.materials.append(mat); uv = me.uv_layers.new(name='UVMap')
    for i, p in enumerate(me.polygons):
        p.use_smooth = True
        for li in p.loop_indices:
            u, v = verts[me.loops[li].vertex_index][:2]
            uv.data[li].uv = ((u - U0) / (U1 - U0), (v - V0) / (V1 - V0) * .5 + (0 if i % 2 else .5))   # even faces: the front
    key = cloth._key((name, at, ang, scale, z, seed, frames, RES, np.round(np.array(out), 4).tobytes(), [cloth._col_sig(c) for c in colliders], 'h4'))
    f = f'{cloth.DIR}/{name}-{key}.npy'
    if os.path.exists(f) and len(np.load(f)) == len(me.vertices) * 3: co = np.load(f)
    else:
        for c in colliders:
            c.modifiers.new('col', 'COLLISION'); c.collision.thickness_outer = .003; c.collision.cloth_friction = 12.0
        cm = o.modifiers.new('cloth', 'CLOTH'); s = cm.settings
        s.quality = 8; s.mass = .25; s.tension_stiffness = s.compression_stiffness = 12.0; s.shear_stiffness = 6.0; s.bending_stiffness = 3.0; s.air_damping = 1.5
        s.use_pressure = True; s.uniform_pressure_force = .4; s.shrink_min = -.025   # and more cloth than the space it lies in: folds
        g = o.vertex_groups.new(name='pin'); g.add([i for i, (u, v, h) in enumerate(verts) if h < 0 and ((abs(u) < .13 and .10 < v < .50) or (abs(u) < .085 and .68 < v < .83))], 1.0, 'REPLACE'); s.vertex_group_mass = 'pin'   # fleece: it does not lie dead flat
        cs = cm.collision_settings; cs.distance_min = .004; cs.use_self_collision = True; cs.self_distance_min = .004; cs.self_friction = 8.0; cs.collision_quality = 4
        sc = bpy.context.scene; sc.frame_start = 1; sc.frame_end = frames; cm.point_cache.frame_start = 1; cm.point_cache.frame_end = frames
        for fr in range(1, frames + 1): sc.frame_set(fr)
        ev = o.evaluated_get(bpy.context.evaluated_depsgraph_get())
        co = np.array([c for v in ev.data.vertices for c in v.co], np.float32); o.modifiers.remove(cm); o.vertex_groups.clear(); sc.frame_set(1)
        for c in colliders:
            for m in [m for m in c.modifiers if m.type == 'COLLISION']: c.modifiers.remove(m)
        os.makedirs(cloth.DIR, exist_ok=True); np.save(f, co); print('CLOTH', name, 'simulated', len(me.polygons), flush=True)
    me.vertices.foreach_set('co', co); me.update()
    zv = {i for p, k in zip(me.polygons, zip_) if k for i in p.vertices}   # the zip's tape stands on the cloth (it sank into the fold between the two halves)
    nb = {i: [] for i in zv}
    for e in me.edges:
        a, b = e.vertices
        if a in nb: nb[a].append(b)
        if b in nb: nb[b].append(a)
    P = [v.co.copy() for v in me.vertices]; Nn = [v.normal.copy() for v in me.vertices]
    for i in zv:
        ring = set(nb[i]) | {k for j in nb[i] for k in (nb.get(j) or ())}; m = sum((P[k] for k in ring), Vector()) / len(ring)
        me.vertices[i].co = P[i].lerp(m, .5) + Vector((0, 0, .006))
    me.update()
    return o
