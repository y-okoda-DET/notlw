"""2026-12-29（ユーザー、版381 の感想）: #18「ここ何度も見る画面なのにちょっと物足りないビジュアルだね。どうにかしたい」 the ground-floor hall, looking north;
#20「物が少なくて物足りないビジュアル。実際のバスルームに感じられるように」 the bathroom upstairs.
The hall: the owner fished as he hunted. At its end his fish prints (black ink on paper, the one picture in the house that is itself a
print), his rods and creel in the corner, the net on its hook; on the stair's side his map of the mountain. Pictures: hall_tex.py.
The bathroom: tiles round the tub, a gathered curtain on its rail, used towels, what five people brush their teeth with, the
machine's tap and hoses, washing pegged up to dry, the tub's lid rolled up."""
import bpy, bmesh, math, random
from mathutils import Vector, Matrix
import lib, cloth
from lib import prim, mat_basic, mat_image, tex_path, tube
import house4 as H4
from house4 import X, Y
import furnish as F
from furnish import box, soft, collide, cyl

def wv(x, y, z): return (X(x), Y(y), z)

def hang(name, mat, ax, fixed, a, b, ztop, df, db, out=1, seed=1, thick=.006, wave=.010, n=26, folds=2.5):
    """A towel over a bar. ax 'Y': the bar runs along plan y at plan x = fixed; it falls df on the side `out` (+1: toward +plan) and db behind."""
    r = random.Random(seed); ph = [r.uniform(0, 6.28) for _ in range(4)]; R = .013
    rows = [(1, df * k / 14) for k in range(14, 0, -1)] + [(0, a_) for a_ in (-60, -20, 20, 60)] + [(-1, db * k / 10) for k in range(1, 11)]
    vs, fs = [], []
    for (s, d) in rows:
        for i in range(n + 1):
            u = i / n; t = a + (b - a) * u
            if s == 0: o = -math.sin(math.radians(d)) * R; z = ztop + math.cos(math.radians(d)) * R; tt = t
            else:
                k = min(1.0, d / (df if s > 0 else db)); w = wave * (.35 + .9 * k)
                o = s * (R + .003 + w * (1 + math.sin(u * folds * 6.28 + ph[0]) * .8 + .35 * math.sin(u * folds * 14 + ph[1])) * (1 if s > 0 else .35)); z = ztop - d - .004 * math.sin(u * 5 + ph[2])
                tt = t + (a + (b - a) * .5 - t) * .05 * k + .004 * math.sin(k * 7 + ph[3])
            o *= out
            vs.append(wv(fixed + o, tt, z) if ax == 'Y' else wv(tt, fixed + o, z))
    for j in range(len(rows) - 1):
        for i in range(n): p = j * (n + 1) + i; fs.append((p, p + 1, p + n + 2, p + n + 1))
    ob = lib.mesh_obj(name, vs, fs, smooth=True); ob.data.materials.append(mat); _thick(ob, thick); return ob

def _thick(o, t):
    m = o.modifiers.new('s', 'SOLIDIFY'); m.thickness = t; m.offset = 0
    lib.apply_mods(o); lib.uv_box(o, 1.0)
    for p in o.data.polygons: p.use_smooth = True

def flat(name, pts, mat, at, face, t=.006):
    """A flat thing cut from cloth: an outline (u, v) stood up at plan `at`, its flat side toward plan direction `face` ('x' or 'y')."""
    n = len(pts); vs = []
    for s in (-t / 2, t / 2):
        for (u, v) in pts: vs.append(wv(at[0] + s, at[1] + u, at[2] + v) if face == 'x' else wv(at[0] + u, at[1] + s, at[2] + v))
    fs = [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
    o = lib.mesh_obj(name, vs, fs); o.data.materials.append(mat)
    bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4]); bm.to_mesh(o.data); bm.free()
    lib.uv_box(o, 1.0); return o

SOCK = [(-.035, 0), (.035, 0), (.034, -.13), (.040, -.165), (.085, -.195), (.105, -.215), (.100, -.240), (.070, -.250), (.010, -.235), (-.028, -.205), (-.038, -.16)]

def _round(p, n=2):   # corners cut twice: knitted, not cut from board
    for _ in range(n):
        q = p[:2]
        for i in range(1, len(p)):
            a, b = p[i], p[(i + 1) % len(p)]
            q += [(a[0] * .75 + b[0] * .25, a[1] * .75 + b[1] * .25), (a[0] * .25 + b[0] * .75, a[1] * .25 + b[1] * .75)]
        p = q
    return p

# ---------------------------------------------------------------- the hall
def hall(M):
    W = H4.T / 2 + .021
    M['gyotaku'] = mat_image('hall_gyotaku', tex_path('hall_gyotaku'), rough=.95, bump=0)
    M['hallmap'] = mat_image('hall_map', tex_path('hall_map'), rough=.9, bump=0)
    M['rodlac'] = mat_basic('rodlac', (.10, .035, .02), .35); M['bamboo'] = mat_basic('bamboo', (.50, .36, .17), .6)
    M['netcord'] = mat_basic('netcord', (.10, .16, .12), .9)
    # the end wall (plan y 8, x 4..5): his fish prints under a plain dark frame
    cx, cz, hw, hh = 4.465, 1.545, .345, .274
    yw = 8.0 - W
    box('hall_gyoframe', cx - hw - .022, yw - .020, cx + hw + .022, yw, cz - hh - .022, cz + hh + .022, M['walnut'])
    prim('plane', 'hall_gyotaku', loc=(X(cx), Y(yw - .0212), cz), rot=(math.pi / 2, 0, math.pi), scale=(hw, hh, 1), mat=M['gyotaku'])
    # his rods in the corner, leaning; the creel under the picture
    for i, (x0, y0, x1, z1, m) in enumerate(((4.80, 7.76, 4.885, 2.16, 'rodlac'), (4.86, 7.72, 4.895, 1.98, 'bamboo'), (4.755, 7.80, 4.868, 2.27, 'rodlac'))):
        p0 = Vector(wv(x0, y0, .004)); p1 = Vector(wv(x1, yw - .012, z1))
        tube(f'hall_rod_{i}', [p0, p0.lerp(p1, .3), p0.lerp(p1, .7), p1], [.0125, .0095, .006, .003], M[m], seg=8, sub=3)
        g = p0.lerp(p1, .16); tube(f'hall_rodgrip_{i}', [p0.lerp(p1, .06), g, p0.lerp(p1, .22)], [.0155, .0165, .0150], M['black'] if 'black' in M else M['walnut'], seg=8, sub=2)
    import lived
    lived.phm('wicker_basket_01', 4.33, 7.74, .001, rz=.12, name='hall_creel'); collide(4.12, 7.58, 4.54, 7.92, 0, .3)
    # the landing net on its hook, on the hall's west wall (north of the dining room's door)
    xn = 4.0 + W + .022; yn, zn = 7.40, 1.60
    hoop = [wv(xn, yn + .125 * math.sin(a) * (1 + .12 * math.cos(a)), zn + .175 * math.cos(a)) for a in [k / 20 * math.tau for k in range(21)]]
    tube('hall_nethoop', hoop, [.0075] * 21, M['bamboo'], seg=8, sub=2)
    tube('hall_nethandle', [wv(xn, yn, zn - .172), wv(xn, yn, zn - .30), wv(xn, yn + .004, zn - .43)], [.009, .011, .013], M['bamboo'], seg=8, sub=2)
    bag = lambda a, k: wv(xn + .015 + .055 * math.sin(k * math.pi * .5) * (1 if k < 1 else 1), yn + .118 * math.sin(a) * (1 - .55 * k * k), zn + .165 * math.cos(a) * (1 - .55 * k * k) - .16 * k * k)
    for i in range(18):
        a = i / 18 * math.tau; tube('hall_net', [bag(a, k / 5) for k in range(6)], [.0016] * 6, M['netcord'], seg=4, sub=2, cap=False)
    for k in (.3, .5, .7, .86, 1.0):
        tube('hall_net', [bag(i / 18 * math.tau, k) for i in range(19)], [.0016] * 19, M['netcord'], seg=4, sub=1, cap=False)
    # his map, pinned to a board on the stair's side
    xm = H4.STAIR[0] - .010; cy, cz, hw, hh = 5.145, 1.42, .33, .238
    box('hall_mapboard', xm - .012, cy - hw - .018, xm, cy + hw + .018, cz - hh - .018, cz + hh + .018, M['walnut'])
    prim('plane', 'hall_map', loc=(X(xm - .0132), Y(cy), cz), rot=(math.pi / 2, 0, -math.pi / 2), scale=(hw, hh, 1), mat=M['hallmap'])
    # a worn rag runner down the boards (the cable along the west wall stays clear of it)
    if 'rug' in M: box('hall_runner', 4.27, 4.55, 4.83, 6.95, 0, .009, M['rug'], 1.0)

# ---------------------------------------------------------------- the bathroom
def bath(M, z):
    M['walltile'] = mat_image('walltile', tex_path('walltile'), rough=.25, coords='UV', bump=.03)
    M['tow_a'] = mat_basic('tow_a', (.80, .79, .74), .95); M['tow_b'] = mat_basic('tow_b', (.60, .26, .20), .95); M['tow_c'] = mat_basic('tow_c', (.42, .55, .62), .95)
    M['matwet'] = mat_basic('matwet', (.26, .30, .31), .8); M['curtw'] = mat_basic('curtw', (.76, .78, .74), .55)
    M['lidroll'] = mat_basic('lidroll', (.70, .76, .76), .4); M['hose'] = mat_basic('hose', (.62, .63, .60), .5)
    M['basket_w'] = mat_basic('basket_w', (.80, .80, .78), .5)
    cols = [mat_basic(f'brush{i}', c, .35) for i, c in enumerate(((.10, .28, .60), (.70, .12, .10), (.12, .46, .28), (.85, .62, .10), (.80, .80, .78)))]
    # tiles to the hip round the tub: the north and east walls, and the partition's tub side; a bullnose along their top
    h = .98
    for (nm, a) in (('n', (8.06, 7.895, 9.94, 7.94)), ('e', (9.895, 6.30, 9.94, 7.94)), ('p', (8.06, 6.42, 8.078, 7.94))):
        box(f'bath_walltile_{nm}', a[0], a[1], a[2], a[3], z + .015, z + h, M['walltile'], 1.0)
        g = {'n': (8.06, 7.888, 9.94, 7.94), 'e': (9.888, 6.30, 9.94, 7.94), 'p': (8.06, 6.42, 8.086, 7.94)}[nm]
        box(f'bath_tilecap_{nm}', g[0], g[1], g[2], g[3], z + h, z + h + .022, M['enamel'])
    # the curtain, pushed to the north end of the opening in the partition
    xc = 8.03; tube('bath_currail', [wv(xc, 5.40, z + 1.965), wv(xc, 6.40, z + 1.965)], [.011] * 2, M['steel'], seg=10, sub=1)
    vs, fs = [], []; n = 96; rows = 16
    for j in range(rows + 1):
        k = j / rows; zz = z + 1.945 - k * 1.76; am = .018 + .034 * min(1, k * 2.2)
        for i in range(n + 1):
            u = i / n; y = 6.055 + (.33 - .03 * math.sin(k * 3)) * u + .012 * math.sin(u * 6.28 * 7 + 1.2) * k
            vs.append(wv(xc + am * math.sin(u * 6.28 * 6.5) * (1 + .3 * math.sin(u * 9 + 1)) + .012 * math.sin(k * 5 + u * 4), y, zz + .006 * math.sin(u * 40)))
    for j in range(rows):
        for i in range(n): p = j * (n + 1) + i; fs.append((p, p + 1, p + n + 2, p + n + 1))
    o = lib.mesh_obj('bath_curtain', vs, fs, smooth=True); o.data.materials.append(M['curtw']); _thick(o, .003)
    for i in range(7): prim('torus', 'bath_curring', loc=wv(xc, 6.07 + i * .052, z + 1.955), rot=(0, 0, 0) if False else (math.pi / 2, 0, 0), major_radius=.019, minor_radius=.0022, major_segments=14, minor_segments=5, mat=M['steel'])
    # used towels on a rail on the partition's other side
    # (2026-12-29: the user's Tripo model, bar and both towels: tripo_13/towel_bar.glb. The built ones when it is not there)
    if not F.tripo_prop('towel_bar', (X(7.996 - .1140 * .76), Y(6.81), z + .49), -math.pi / 2, .76, name='bath_towels'):
        xr = 7.945; tube('bath_rail', [wv(8.0, 6.46, z + 1.22), wv(xr, 6.46, z + 1.22), wv(xr, 6.47, z + 1.22), wv(xr, 7.15, z + 1.22), wv(xr, 7.16, z + 1.22), wv(8.0, 7.16, z + 1.22)], [.007] * 6, M['steel'], seg=8, sub=1)
        hang('bath_towel_a', M['tow_a'], 'Y', xr, 6.50, 6.82, z + 1.222, .56, .44, out=-1, seed=2)
        hang('bath_towel_b', M['tow_b'], 'Y', xr, 6.88, 7.11, z + 1.222, .36, .30, out=-1, seed=5, folds=1.6)
    # a hand towel by the window (three pale boards hung there)
    yr = 7.875; tube('wash_rail', [wv(7.65, 7.93, z + 1.36), wv(7.65, yr, z + 1.36), wv(7.96, yr, z + 1.36), wv(7.96, 7.93, z + 1.36)], [.006] * 4, M['steel'], seg=8, sub=1)
    hang('wash_handtowel', M['tow_c'], 'X', yr, 7.69, 7.92, z + 1.362, .40, .34, out=-1, seed=9, folds=1.5, wave=.007)
    # washing pegged to a square hanger, hooked over the partition's top above the basket
    hx, hy, hz = 7.80, 7.42, z + 1.80
    fr = [wv(hx - .13, hy - .19, hz), wv(hx + .13, hy - .19, hz), wv(hx + .13, hy + .19, hz), wv(hx - .13, hy + .19, hz)]
    for i in range(4): tube('wash_pegframe', [fr[i], fr[(i + 1) % 4]], [.005] * 2, M['basket_w'], seg=6, sub=1)
    tube('wash_pegframe', [wv(hx, hy - .19, hz), wv(hx, hy + .19, hz)], [.004] * 2, M['basket_w'], seg=6, sub=1)
    top = wv(hx, hy, hz + .17)
    for q in fr: tube('wash_pegcord', [q, top], [.0015] * 2, M['basket_w'], seg=4, sub=1)
    tube('wash_peghook', [top, wv(hx + .02, hy, hz + .215), wv(hx + .12, hy, hz + .235), wv(8.03, hy, hz + .212), wv(8.075, hy, hz + .15)], [.003] * 5, M['steel'], seg=6, sub=3)
    r = random.Random(4)
    for i, (dx, dy, m) in enumerate(((-.13, -.12, 'tow_c'), (-.13, -.02, 'tow_c'), (-.13, .11, 'tow_a'), (.13, -.09, 'tow_b'), (.13, .06, 'tow_b'), (0, .13, 'tow_a'))):
        flat(f'wash_sock_{i}', _round(SOCK), M[m], (hx + dx + (i % 3 - 1) * .011, hy + dy, hz - .030), 'x', .007)
        box('wash_peg', hx + dx - .005, hy + dy - .007, hx + dx + .005, hy + dy + .007, hz - .045, hz + .006, cols[(i * 2) % 5])
    hang('wash_pegtowel', M['tow_a'], 'Y', hx, hy - .165, hy + .035, hz - .012, .34, .30, out=-1, seed=12, folds=1.2, wave=.006)
    # the basin: a glass with five brushes, the paste, a comb, two small bottles, the cap left off
    zc = z + .853
    cyl('wash_glass', 6.205, 5.425, zc, zc + .092, .034, M['bottle_w'], 20)
    for i in range(5):
        a = i / 5 * math.tau + .5; b = Vector(wv(6.205 + .012 * math.cos(a + 2.6), 5.425 + .012 * math.sin(a + 2.6), zc + .012)); t = Vector(wv(6.205 + .040 * math.cos(a), 5.425 + .040 * math.sin(a), zc + .185))
        tube(f'wash_tbrush_{i}', [b, b.lerp(t, .5), t], [.0036, .0042, .0030], cols[i], seg=6, sub=2)
        d = (t - b).normalized(); s = d.cross(Vector((0, 0, 1))).normalized(); c = b.lerp(t, .93) + d.cross(s) * .006
        o = prim('cube', f'wash_tbristle_{i}', loc=c, scale=(.0045, .0055, .013), mat=M['bottle_w']); o.rotation_mode = 'QUATERNION'; o.rotation_quaternion = d.to_track_quat('Z', 'Y'); o.rotation_mode = 'XYZ'
    tube('wash_paste', [wv(6.33, 5.00, zc + .016), wv(6.365, 5.035, zc + .014), wv(6.41, 5.078, zc + .006)], [(.016, .016), (.018, .013), (.021, .003)], M['tow_a'], seg=12, sub=2)
    cyl('wash_pastecap', 6.318, 4.986, zc, zc + .020, .010, cols[1], 12)
    box('wash_comb', 6.325, 5.600, 6.465, 5.622, zc, zc + .004, M['plastic'])
    for (x, y, hh, rr, m) in ((6.20, 5.52, .115, .021, 'bottle_p'), (6.245, 5.575, .085, .024, 'bottle_w'), (6.19, 5.60, .14, .018, 'curtw')):
        cyl('wash_vial', x, y, zc, zc + hh, rr, M[m], 16); cyl('wash_vialcap', x, y, zc + hh, zc + hh + .022, rr * .55, M['plastic'], 12)
    # the machine: its tap on the wall with the grey hose down to its back, the drain hose to the floor, folded towels and the powder on its lid
    cyl('wash_tapplate', 7.655, 7.915, z + 1.09, z + 1.10, .001, M['steel'], 6)
    tube('wash_tapbody', [wv(7.66, 7.935, z + 1.12), wv(7.66, 7.865, z + 1.12), wv(7.66, 7.850, z + 1.095), wv(7.66, 7.850, z + 1.055)], [.013, .012, .012, .010], M['steel'], seg=10, sub=2)
    for q in ((-.022, 0), (.022, 0)): tube('wash_taphandle', [wv(7.66, 7.872, z + 1.158), wv(7.66 + q[0], 7.872, z + 1.160)], [.007, .009], M['steel'], seg=8, sub=1)
    cyl('wash_tapstem', 7.66, 7.872, z + 1.12, z + 1.158, .006, M['steel'], 8)
    tube('wash_hose_in', [wv(7.66, 7.850, z + 1.06), wv(7.665, 7.845, z + .98), wv(7.64, 7.84, z + .84), wv(7.60, 7.85, z + .74), wv(7.545, 7.87, z + .72)], [.011] * 5, M['hose'], seg=10, sub=5)
    tube('wash_hose_out', [wv(7.55, 7.80, z + .16), wv(7.61, 7.78, z + .12), wv(7.65, 7.70, z + .040), wv(7.62, 7.58, z + .034), wv(7.68, 7.50, z + .034)], [.016] * 5, M['hose'], seg=10, sub=5)
    zl = z + .761   # the lid slopes from .74 at the front to .82 at the back (measured): the pile leans with it, the powder and the lantern stand lower than the box round the machine
    for i, (m, hh) in enumerate((('tow_c', .042), ('tow_a', .046), ('tow_b', .038))):
        k = sum((.042, .046, .038)[:i]); o = soft('wash_foldtowel', 7.12 + i * .004, 7.40, 7.34 - i * .006, 7.60, zl + k, zl + k + hh - .002, M[m], r=.019, puff=.004)
        T = Matrix.Translation(Vector(wv(7.23, 7.50, zl))); o.matrix_basis = T @ Matrix.Rotation(-.19, 4, 'X') @ T.inverted() @ o.matrix_basis
    o = box('wash_powder', 7.40, 7.60, 7.50, 7.68, zl + .026, zl + .186, cols[0]); o.rotation_euler[2] = .22; box('wash_powderband', 7.399, 7.5985, 7.501, 7.6815, zl + .086, zl + .136, M['bottle_w']).rotation_euler[2] = .22
    # by the tub: the lid rolled up and stood against the tiles, the bottles on a wire shelf, the drain, the wet mat
    c0 = (8.155, 6.86)
    k = 0; a = 0.0
    while k < 34:
        rr = .022 + .0088 * a / 1.0 * .62; x = c0[0] + rr * math.cos(a); y = c0[1] + rr * math.sin(a)
        if rr < .082: cyl('bath_lidroll', x, y, z + .016, z + .016 + .74, .0085, M['lidroll'], 8)
        a += .0165 / max(rr, .02); k += 1
    box('bath_shelf', 8.16, 7.80, 8.52, 7.893, z + .70, z + .708, M['steel']); box('bath_shelflip', 8.16, 7.80, 8.52, 7.804, z + .70, z + .735, M['steel'])
    cyl('bath_drainring', 8.78, 6.42, z + .0152, z + .0185, .062, M['steel'], 28); cyl('bath_drainhole', 8.78, 6.42, z + .0186, z + .0190, .050, M['plastic'], 24)
    for i in range(5):
        yy = 6.42 + (i - 2) * .018; w = math.sqrt(max(.0, .05 ** 2 - ((i - 2) * .018) ** 2)); box('bath_draingrid', 8.78 - w, yy - .003, 8.78 + w, yy + .003, z + .0188, z + .0205, M['steel'])
    # slippers kicked off by the step, a bin by the basin
    for i, (x, y, a) in enumerate(((7.72, 6.52, .35), (7.62, 6.66, -.55))):
        o = prim('uv_sphere', f'bath_slipper_{i}', loc=wv(x, y, z + .022), rot=(0, 0, a), scale=(.047, .128, .010), mat=M['tow_b'], segments=20, ring_count=8)
        R_ = lambda dx, dy: (x + dx * math.cos(a) + dy * math.sin(a), y - (-dx * math.sin(a) + dy * math.cos(a)))
        for s_ in (-.075, -.055, -.035, -.015, .005):
            q = [R_(.047 * math.cos(t), s_) + (z + .022 + .046 * math.sin(t),) for t in (0, .6, 1.2, 1.57, 1.94, 2.54, 3.14)]
            tube(f'bath_slipper_{i}', [wv(*v) for v in q], [(.012, .004)] * 7, M['tow_b'], seg=8, sub=2)
    prim('cone', 'wash_bin', loc=wv(6.24, 5.86, z + .135), radius1=.085, radius2=.112, depth=.24, vertices=28, mat=M['bottle_w'])
    prim('torus', 'wash_binrim', loc=wv(6.24, 5.86, z + .255), major_radius=.112, minor_radius=.006, major_segments=28, minor_segments=6, mat=M['bottle_w'])
    cyl('wash_bindark', 6.24, 5.86, z + .24, z + .242, .106, M['plastic'], 24)
