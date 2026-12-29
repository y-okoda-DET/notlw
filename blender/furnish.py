"""Furniture for the rooms off the hall in the dusk scene (試作33「部屋、もう少し回れるようにしたい」→ ユーザー「家具を作って
入れる」2026-11-03): the living room (the screening set up for tonight, the cold wood stove, the deer head), the dining
room (the big table) and the kitchen (counters, sink, fridge, the curry things bought on the way).
Plan coordinates (house4: x east, y back), the same as F1_WALLS; every room face stands .06 in from its wall line.
furnish(M) builds it all and returns collider boxes in the form house4.colliders() gives."""
import math, os
import bpy
import lib, house4 as H4
from lib import prim, mat_basic, mat_image, tex_path

X, Y = H4.X, H4.Y
COL = []

def box(name, x0, y0, x1, y1, z0, z1, mat, uv=1.0, col=False):
    """An axis-aligned block over plan rect (x0,y0)-(x1,y1), from z0 to z1."""
    x0, x1 = min(x0, x1), max(x0, x1); y0, y1 = min(y0, y1), max(y0, y1)
    o = prim('cube', name, loc=((X(x0) + X(x1)) / 2, (Y(y0) + Y(y1)) / 2, (z0 + z1) / 2), scale=((x1 - x0) / 2, (y1 - y0) / 2, (z1 - z0) / 2), mat=mat)
    lib.uv_box(o, uv)
    if col: collide(x0, y0, x1, y1, z0, z1)
    return o

def soft(name, x0, y0, x1, y1, z0, z1, mat, r=.04, puff=0.0, tilt=0.0, uv=1.0):
    """A block with rounded edges (upholstery): box() bevelled all round by r; puff raises the top's middle (a cushion
    that is filled), tilt leans it back about its bottom (plan +x is back) in radians."""
    import bmesh
    from mathutils import Matrix, Vector
    x0, x1 = min(x0, x1), max(x0, x1); y0, y1 = min(y0, y1), max(y0, y1)
    hx, hy, hz = (x1 - x0) / 2, (y1 - y0) / 2, (z1 - z0) / 2
    o = prim('cube', name, loc=((X(x0) + X(x1)) / 2, (Y(y0) + Y(y1)) / 2, (z0 + z1) / 2), mat=mat)
    o.data.transform(Matrix.Diagonal((hx, hy, hz, 1.0)))
    bm = bmesh.new(); bm.from_mesh(o.data)
    if puff:   # cut the top across both ways so it can rise in the middle
        bmesh.ops.subdivide_edges(bm, edges=[e for e in bm.edges if all(v.co.z > hz - 1e-4 for v in e.verts)], cuts=3, use_grid_fill=True)
    bmesh.ops.bevel(bm, geom=list(bm.edges), offset=min(r, hx * .9, hy * .9, hz * .9), segments=3, affect='EDGES', profile=.5)
    if puff:
        for v in bm.verts:
            if v.co.z > hz - r * 1.01:
                u = max(0.0, 1 - (v.co.x / hx) ** 2) * max(0.0, 1 - (v.co.y / hy) ** 2)
                v.co.z += puff * u
    bm.to_mesh(o.data); bm.free()
    if tilt:   # lean back (the top toward plan +x = Blender +X) about the bottom's front edge
        piv = Vector((-hx, 0, -hz))
        o.data.transform(Matrix.Translation(piv) @ Matrix.Rotation(tilt, 4, 'Y') @ Matrix.Translation(-piv))
    lib.smooth(o, 50)
    lib.uv_box(o, uv)
    return o

def bevel(o, r, seg=2):
    """Soften a block's edges (bmesh, no modifier; the cube's mesh is unit, the object scaled): r in metres."""
    import bmesh
    bm = bmesh.new(); bm.from_mesh(o.data)
    sc = o.scale; k = max(1e-4, min(sc.x, sc.y, sc.z))
    bmesh.ops.bevel(bm, geom=list(bm.edges), offset=min(r / k, .45), segments=seg, affect='EDGES', profile=.5)
    bm.to_mesh(o.data); bm.free()
    return o

def collide(x0, y0, x1, y1, z0, z1):
    COL.append(dict(c=[round((X(x0) + X(x1)) / 2, 3), round((Y(y0) + Y(y1)) / 2, 3), round((z0 + z1) / 2, 3)],
                    s=[round(abs(x1 - x0), 3), round(abs(y1 - y0), 3), round(z1 - z0, 3)]))

def cyl(name, x, y, z0, z1, r, mat, v=16):
    return prim('cylinder', name, loc=(X(x), Y(y), (z0 + z1) / 2), scale=(r, r, (z1 - z0) / 2), mat=mat, vertices=v)

def legs(name, x0, y0, x1, y1, h, t, mat, inset=.03):
    for (x, y) in ((x0 + inset, y0 + inset), (x1 - inset - t, y0 + inset), (x0 + inset, y1 - inset - t), (x1 - inset - t, y1 - inset - t)):
        box(name, x, y, x + t, y + t, 0, h, mat)

def mats(M):
    if 'sofa' in M: return
    M['sofa'] = mat_image('sofa', tex_path('ph/poly_wool_herringbone_diff'), rough=.9, coords='UV', bump=.15, tint=(.62, .7, .55))
    M['walnut'] = mat_image('walnut', tex_path('ph/american_walnut_veneer_diff'), rough=.45, coords='UV', bump=.05)
    M['oak'] = mat_image('oak', tex_path('ph/oak_veneer_01_diff'), rough=.5, coords='UV', bump=.05, tint=(.9, .85, .78))
    M['rug'] = mat_image('rug', tex_path('rug'), rough=.95, coords='UV', bump=.05, tint=(1., 1., 1.))   # 2026-11-17 夜（ユーザー「絨毯と毛布の柄が同じ」）: a rag rug of its own (assets/tex/rug.png, made here), not the blankets' plaid
    M['iron'] = mat_basic('iron', (.035, .033, .03), .55, metal=.6)
    M['hearth'] = mat_image('hearth', tex_path('tile'), rough=.5, coords='UV', bump=.1, tint=(.7, .55, .45))
    M['screen'] = mat_basic('screen', (.82, .82, .8), .9)
    M['fur'] = mat_image('fur', None, rough=.95, fallback=lib.noise_proc((.36, .25, .15), (.16, .1, .06), scale=60., bumpv=.25))
    M['antler'] = mat_basic('antler', (.72, .65, .52), .6)
    M['cabinet'] = mat_basic('cabinet', (.66, .63, .54), .5)   # painted cream (the painted-wood image is blue-grey: it turned the kitchen cold)
    M['steel'] = mat_basic('steel', (.6, .6, .6), .3, metal=1)
    M['fridge'] = mat_basic('fridge', (.78, .78, .74), .35)
    M['paperbag'] = mat_basic('paperbag', (.42, .3, .18), .9)
    M['onion'] = mat_basic('onion', (.62, .38, .18), .5)
    M['potato'] = mat_basic('potato', (.55, .43, .27), .85)
    M['carrot'] = mat_basic('carrot', (.8, .3, .06), .6)
    M['roux'] = mat_basic('roux', (.75, .55, .05), .5)
    M['cushion'] = mat_image('cushion', tex_path('knit'), rough=.9, coords='UV', bump=.1, tint=(.8, .45, .3))
    M['plastic'] = mat_basic('plastic', (.08, .08, .085), .4)
    M['shade'] = mat_basic('shade', (.9, .82, .65), .6, emit=lib.kelvin(2700), estr=4)
    M['shade_off'] = mat_basic('shade_off', (.75, .7, .6), .6)
    # 試作297（赤字 #12「この中が空洞になっていてさみしい…パントリーにしようか」）: the pantry's shelves and stores
    M['leek'] = mat_basic('leek', (.86, .86, .78), .5)
    M['leekg'] = mat_basic('leekg', (.2, .38, .12), .5)
    M['milk'] = mat_basic('milk', (.9, .9, .88), .5)
    M['loaf'] = mat_basic('loaf', (.62, .4, .18), .8)
    M['shelfwood'] = mat_image('shelfwood', tex_path('ph/oak_veneer_01_diff'), rough=.7, coords='UV', bump=.05, tint=(.62, .52, .4))
    M['can_r'] = mat_basic('can_r', (.62, .12, .08), .4, metal=.3)
    M['can_g'] = mat_basic('can_g', (.18, .36, .16), .4, metal=.3)
    M['can_y'] = mat_basic('can_y', (.78, .62, .12), .4, metal=.3)
    M['jar'] = mat_basic('jar', (.55, .32, .12), .15)
    M['lid'] = mat_basic('lid', (.75, .7, .55), .35, metal=.6)
    M['sack'] = mat_basic('sack', (.82, .78, .68), .95)
    M['pet'] = mat_basic('pet', (.7, .78, .82), .1)
    M['box_r'] = mat_basic('box_r', (.7, .2, .12), .7)
    M['box_b'] = mat_basic('box_b', (.2, .32, .55), .7)

# ---------------------------------------------------------------- 居間 (plan x 0..4, y 0..4.6)
def living(M):
    # the wood stove on the west wall, cold (it is summer), on a tiled hearth; the pipe goes out through the wall
    box('furn_hearth', .07, 2.85, 1.05, 3.95, 0, .035, M['hearth'], 1.2)
    # 2026-11-18 the user's Tripo stove (front -Y in Blender, its pipe .21 behind its middle): door to the room (plan +x)
    if tripo_prop('woodstove', (X(.62), Y(3.4), .035), math.pi / 2, 1.0, name='furn_stove'):   # 試作168: at .85 it looked small beside the old one
        px, py, pr, pz = .41, 3.42, .07, .95
    else:
        sx0, sx1, sy0, sy1 = .3, .78, 3.13, 3.67
        box('furn_stove', sx0, sy0, sx1, sy1, .16, .74, M['iron'])
        box('furn_stovetop', sx0 - .03, sy0 - .03, sx1 + .03, sy1 + .03, .74, .77, M['iron'])
        legs('furn_stoveleg', sx0, sy0, sx1, sy1, .16, .05, M['iron'], inset=.01)
        box('furn_stovedoor', sx1, sy0 + .08, sx1 + .015, sy1 - .08, .26, .62, M['plastic'])   # its glass, sooted
        box('furn_stovehandle', sx1 + .015, sy1 - .14, sx1 + .04, sy1 - .11, .4, .5, M['steel'])
        px, py, pr, pz = (sx0 + sx1) / 2, (sy0 + sy1) / 2, .075, .77
    cyl('furn_pipe', px, py, pz, 1.72, pr, M['iron'])
    p = prim('cylinder', 'furn_pipe', loc=((X(.06) + X(px)) / 2, Y(py), 1.72), rot=(0, math.pi / 2, 0), scale=(pr, pr, (px - .06) / 2 + pr), mat=M['iron'], vertices=16)
    collide(.07, 2.85, 1.05, 3.95, 0, .9)
    # firewood basket beside it
    # 2026-12-25（ユーザー、試作360 #13「この木、安っぽい。モノっぽい」）: split logs in a slatted crate (firewood.py)
    import firewood
    firewood.crate(M, X, Y, box, .16, 4.02, .59, 4.36)
    collide(.15, 4.0, .6, 4.38, 0, .6)
    # the deer head (the owner's hunting) between the two front windows, looking into the room
    deer(M, 2.1)
    # the screening: a pull-up screen on a tripod in front of the west window, the sofa facing it, the projector on the
    # low table, cushions on the rug for the ones who do not get the sofa
    scr_y0, scr_y1 = .95, 2.55
    box('furn_screen', .42, scr_y0, .435, scr_y1, .88, 1.82, M['screen'])
    box('furn_scrbar', .41, scr_y0 - .02, .445, scr_y1 + .02, 1.82, 1.85, M['plastic'])
    box('furn_scrcase', .39, scr_y0 - .04, .47, scr_y1 + .04, .82, .88, M['plastic'])
    # 2026-11-14（ユーザー「スクリーンが裏を向いてしまっている（スクリーン三脚が手前に見えている）」）：柱と三脚は幕の裏（窓の側）。
    # 前に出るのは脚の1本だけ（幕の下）
    cyl('furn_scrpole', .37, (scr_y0 + scr_y1) / 2, .05, 1.85, .014, M['steel'], 8)
    for a in (0, 2.1, 4.2):
        lx, ly = .37 + .26 * math.cos(a), (scr_y0 + scr_y1) / 2 + .30 * math.sin(a)
        lib.tube('furn_scrleg', [(X(.37), Y((scr_y0 + scr_y1) / 2), .55), (X(lx), Y(ly), .01)], [.01, .01], M['steel'], seg=6, sub=1)
    collide(.15, scr_y0, .8, scr_y1, 0, 1.9)
    box('furn_rug', 1.25, .7, 3.75, 3.0, 0, .012, M['rug'], 1.0)
    # low table
    box('furn_ltable', 1.55, 1.25, 2.3, 2.45, .36, .4, M['walnut'])
    legs('furn_ltleg', 1.55, 1.25, 2.3, 2.45, .36, .05, M['walnut'])
    collide(1.55, 1.25, 2.3, 2.45, 0, .42)
    # projector, its lens toward the screen, a cable off the table's edge
    # 2026-11-14: the user's Tripo projector (its lens toward the screen, plan -x); the box is the stand-in when the file is missing
    if not tripo_prop('projector', (X(1.84), Y(1.825), .4), -math.pi / 2, .3, name='furn_proj'):
        box('furn_proj', 1.7, 1.7, 1.98, 1.95, .4, .5, M['fridge'])
        o = prim('cylinder', 'furn_projlens', loc=(X(1.69), Y(1.77), .45), rot=(0, math.pi / 2, 0), scale=(.03, .03, .012), mat=M['plastic'], vertices=16)
    lib.tube('cable_proj', [(X(1.98), Y(1.88), .43), (X(2.15), Y(2.0), .41), (X(2.3), Y(2.3), .3), (X(2.45), Y(2.6), .015), (X(3.0), Y(2.95), .015)],
             [.005] * 5, M['plastic'], seg=6, sub=4)
    box('furn_remote', 2.0, 1.4, 2.05, 1.56, .4, .418, M['plastic'])
    # 2026-11-17（決定事項「テープは8ミリビデオ」、企画書「居間の空の箱」）: the empty paper box of a small cassette
    # (100 × 68 × 20 mm) by the projector, 夏希's 「上映用」 on it in her red pen: the same label as the tape the interviewer brings
    # (blender/interview/tex/tape_label.png). Not baked (export_godot NO_LM 'tapebox'): smaller than a lightmap texel.
    bx, by, bz = 2.12, 2.18, .40
    tb = box('tapebox', bx, by, bx + .068, by + .100, bz, bz + .020, M['plastic'])
    tb.rotation_euler.z = math.radians(-14)
    lbl = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'interview', 'tex', 'tape_label.png')
    if os.path.exists(lbl):
        lm = mat_image('tapebox_label', lbl, rough=.8, bump=0.0)
        o = prim('plane', 'tapebox_label', loc=(X(bx + .034), Y(by + .050), bz + .0205), rot=(0, 0, math.radians(-14) + math.pi / 2), scale=(.036, .020, 1), mat=lm)
    # sofa: three-seater facing west (the screen)
    # 2026-11-15（ユーザー「ソファがカクカクしすぎ。もう少しリアルにしたい」）: upholstered, not boxes: a rounded base on short
    # tapered legs, three filled seat cushions, three back cushions leaning back, rolled arms. And 20 cm further back
    # (east): the two who sit on it at 21:00 (Mixamo's sitting talk) had their feet in the low table (ユーザー「めりこまない」)
    fx0, fx1, fy0, fy1 = 2.9, 3.75, .75, 2.75
    # 2026-12-25（ユーザー、試作360 #12「大河の顔と腕、変」）: the seat stood at 53 cm and the two who sit on it (hips at 44 and 49 cm)
    # were in it to the waist: a shirt, a green cushion, and knees. At 44 cm, a sofa's own height, they sit on it
    soft('furn_sofabase', fx0 + .02, fy0 + .02, fx1, fy1 - .02, .11, .33, M['sofa'], r=.035)
    soft('furn_sofaback', fx1 - .17, fy0 + .05, fx1, fy1 - .05, .38, .8, M['sofa'], r=.05)
    for (a, b) in ((fy0, fy0 + .19), (fy1 - .19, fy1)):
        soft('furn_sofaarm', fx0 + .01, a, fx1, b, .11, .62, M['sofa'], r=.075)
    cw = (fy1 - fy0 - .38) / 3
    for i in range(3):   # seat cushions, filled, a finger's gap between them
        a = fy0 + .19 + i * cw
        soft('furn_sofaseat', fx0 + .03, a + .006, fx1 - .17, a + cw - .006, .30, .425, M['sofa'], r=.045, puff=.018)
        soft('furn_sofabackc', fx1 - .33, a + .01, fx1 - .15, a + cw - .01, .415, .86, M['sofa'], r=.07, puff=.0, tilt=.17)
    for (x, y) in ((fx0 + .06, fy0 + .06), (fx1 - .06, fy0 + .06), (fx0 + .06, fy1 - .06), (fx1 - .06, fy1 - .06)):
        o = prim('cone', 'furn_sofaleg', loc=(X(x), Y(y), .055), scale=(.022, .022, .055), mat=M['walnut'], vertices=10, radius1=.65, radius2=1.0, depth=2.0)
    collide(fx0, fy0, fx1, fy1, 0, .9)
    for (cx, cy) in ((1.45, .95), (2.45, 2.75)):   # floor cushions
        o = box('furn_cushion', cx - .22, cy - .22, cx + .22, cy + .22, .012, .1, M['cushion'])
        lib.smooth(o)
    # a floor lamp at the sofa's back end, short of the door (from the far corner it lit only the wall), on: the sun does not reach far past the front windows, and the room read black
    LY = 2.93
    # 2026-12-01（ユーザー、試作303「この照明もまだ箱っぽいな」、0時半の居間）: a straight drum of 20 sides on a plain pole read as
    # a can on a stick. A tapered linen shade (open top and bottom, thin rims), a weighted dish base, a harp and a finial
    o = cyl('furn_lampbase', 3.75, LY, 0, .022, .13, M['iron'], 40); lib.smooth(o)
    o = cyl('furn_lampfoot', 3.75, LY, .022, .05, .045, M['iron'], 24); lib.smooth(o)
    o = cyl('furn_lamppole', 3.75, LY, .05, 1.06, .009, M['iron'], 12); lib.smooth(o)
    bpy.ops.mesh.primitive_cone_add(vertices=48, radius1=.19, radius2=.12, depth=.24, end_fill_type='NOTHING', location=(X(3.75), Y(LY), 1.11))
    o = bpy.context.active_object; o.name = 'furn_lampshade'; o.data.materials.append(M['shade']); lib.smooth(o, 80)
    for (zz, rr) in ((.99, .19), (1.23, .12)):   # the rims
        bpy.ops.mesh.primitive_torus_add(major_radius=rr, minor_radius=.004, major_segments=48, minor_segments=6, location=(X(3.75), Y(LY), zz))
        o = bpy.context.active_object; o.name = 'furn_lamprim'; o.data.materials.append(M['iron'])
    o = cyl('furn_lampharp', 3.75, LY, 1.06, 1.25, .004, M['iron'], 8)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=8, radius=.014, location=(X(3.75), Y(LY), 1.265))
    o = bpy.context.active_object; o.name = 'furn_lampfinial'; o.data.materials.append(M['iron']); lib.smooth(o)
    lib.point('lamp_living', (X(3.75), Y(LY), 1.08), 130, k=2800, radius=.1)
    collide(3.6, LY - .15, 3.9, LY + .15, 0, 1.25)   # shade below the eye: at 1.5 m it filled the view in from the door

def tripo_prop(n, loc, rot_z=0.0, scale=1.0, name=None):
    """A Tripo model made light by tripo/prep_props.py (tripo/<n>_prop.glb): its base at z 0, its front toward -Y.
    None when the file is not there (the built stand-in is used then)."""
    import os, paths as P
    f = f'{P.TRIPO}/{n}_prop.glb'
    if not os.path.exists(f): return None
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=f)
    new = [o for o in bpy.data.objects if o not in before]
    o = next(o for o in new if o.type == 'MESH')
    for e in new:
        if e is not o: bpy.data.objects.remove(e)
    o.parent = None; o.name = name or f'prop_{n}'
    if n in ('woodstove', 'gasstove', 'chair', 'fridge', 'bathtub', 'washer', 'makeupkit', 'washstand', 'towel_bar'): weld(o.data)   # 2026-12-27: as the sink's (weld)
    o.rotation_mode = 'XYZ'   # the glTF importer leaves it on quaternions, and rotation_euler did nothing
    o.rotation_euler = (0, 0, rot_z); o.scale = tuple(scale) if isinstance(scale, (tuple, list)) else (scale, scale, scale); o.location = loc
    bpy.context.view_layer.update()
    return o

def deer(M, x):
    cx = X(x); yw = Y(.06) - .005; z = 1.72
    # the Tripo head (plaque included, its back at local +Y .285): 1 m from the neck's foot to the antlers' tips
    if tripo_prop('deer', (cx, yw - .285 * 1.15, 1.15), 0.0, 1.15, name='furn_deer'): return
    o = prim('cylinder', 'furn_deerplaque', loc=(cx, yw - .02, z), rot=(math.pi / 2, 0, 0), scale=(.17, .24, .02), mat=M['door'], vertices=24)
    lib.tube('furn_deerneck', [(cx, yw - .03, z - .05), (cx, yw - .18, z), (cx, yw - .32, z + .1)], [(.1, .12), (.09, .1), (.08, .085)], M['fur'], seg=14)
    lib.tube('furn_deerhead', [(cx, yw - .3, z + .14), (cx, yw - .44, z + .1), (cx, yw - .57, z + .02)], [(.07, .08), (.055, .06), (.03, .035)], M['fur'], seg=14)
    prim('uv_sphere', 'furn_deernose', loc=(cx, yw - .585, z + .015), scale=(.025, .02, .02), mat=M['plastic'], segments=10, ring_count=6)
    for s in (-1, 1):
        prim('uv_sphere', 'furn_deereye', loc=(cx + s * .055, yw - .41, z + .14), scale=(.012, .012, .012), mat=M['plastic'], segments=8, ring_count=6)
        prim('uv_sphere', 'furn_deerear', loc=(cx + s * .1, yw - .31, z + .22), rot=(0, s * .5, 0), scale=(.05, .015, .025), mat=M['fur'], segments=10, ring_count=6)
        b = (cx + s * .04, yw - .32, z + .2)
        lib.tube('furn_antler', [b, (cx + s * .12, yw - .33, z + .33), (cx + s * .2, yw - .3, z + .45), (cx + s * .22, yw - .22, z + .58)], [.018, .014, .011, .007], M['antler'], seg=8)
        lib.tube('furn_antler', [(cx + s * .15, yw - .325, z + .37), (cx + s * .14, yw - .42, z + .47)], [.01, .006], M['antler'], seg=6, sub=1)
        lib.tube('furn_antler', [(cx + s * .2, yw - .3, z + .45), (cx + s * .26, yw - .36, z + .55)], [.009, .005], M['antler'], seg=6, sub=1)
    # a real head is bigger than first built (it read as a small ornament from the door): 1.3x about the plaque
    piv = lib.link(bpy.data.objects.new('furn_deer_pivot', None)); piv.location = (cx, yw, z)
    for o in [o for o in bpy.data.objects if o.name.startswith(('furn_deer', 'furn_antler')) and o.type == 'MESH']:
        o.parent = piv; o.location = o.location - piv.location
    piv.scale = (1.3, 1.3, 1.3); piv.location.z = z - .12

# ---------------------------------------------------------------- 食堂 (plan x 0..4, y 4.6..8)
def dining(M):
    _CHAIR.clear()
    tx0, tx1, ty0, ty1 = 1.0, 3.0, 5.85, 6.85
    box('furn_table', tx0, ty0, tx1, ty1, .69, .74, M['walnut'])
    legs('furn_tableleg', tx0, ty0, tx1, ty1, .69, .07, M['walnut'], inset=.06)
    for i in range(3):
        x = tx0 + .35 + i * .65
        for side in (-1, 1):
            # 2026-12-29（ユーザー、版381 #10「机の上に立っているみたいになってる」）: the window side's three stood out in the 1 m there is
            # between the table and the wall, right where the window is boarded from. Pushed in under the table, one a little out
            chair(M, x, ty0 - .18 if side < 0 else ty1 - (.055, .015, .06)[i], side)
    collide(tx0 - .05, ty0 - .45, tx1 + .05, ty1 + .24, 0, .95)
    # on the table: the storyboard pages and a closed laptop (Kiryu's), a few mugs
    for i, (x, y, a) in enumerate(((1.4, 6.2, .1), (1.62, 6.3, -.15), (1.5, 6.45, .3))):
        o = prim('plane', 'furn_paper', loc=(X(x), Y(y), .741 + i * .001), rot=(0, 0, a), scale=(.105, .148, 1), mat=M['screen'])
    box('furn_laptop', 2.3, 6.1, 2.62, 6.32, .74, .76, M['plastic'])
    for (x, y) in ((2.1, 6.6), (2.75, 6.55)):
        cyl('furn_mug', x, y, .74, .83, .04, M['fridge'], 12)
    # sideboard on the north wall beside the window
    box('furn_sideboard', .15, 7.48, 1.1, 7.94, 0, .85, M['walnut'], col=True)
    # pendant over the table, on
    cyl('furn_pendcord', 2.0, 6.35, 1.75, H4.H1, .006, M['plastic'], 6)
    cyl('furn_pendshade', 2.0, 6.35, 1.6, 1.78, .2, M['shade'], 24)
    lib.point('lamp_dining', (X(2.0), Y(6.35), 1.56), 50, k=2800, radius=.1)

_CHAIR = []
def chair(M, x, y, side):
    """side -1: the chair is on the table's front (plan -y) side, its back further out."""
    w = .42
    # 2026-11-18 the user's Tripo chair (front -Y in Blender = plan +y): side -1 faces the table at plan +y
    rz = 0.0 if side < 0 else math.pi
    if _CHAIR:   # the later chairs share the first one's mesh and pictures (one import, not six)
        o = _CHAIR[0].copy(); bpy.context.scene.collection.objects.link(o)
        for c in _CHAIR[0].users_collection:
            if c is not bpy.context.scene.collection: c.objects.link(o); bpy.context.scene.collection.objects.unlink(o); break
        o.name = 'furn_chair'; o.rotation_euler = (0, 0, rz); o.location = (X(x), Y(y), 0); return
    o = tripo_prop('chair', (X(x), Y(y), 0), rz, .9, name='furn_chair')
    if o: _CHAIR.append(o); return
    box('furn_chairseat', x - w / 2, y - w / 2, x + w / 2, y + w / 2, .43, .47, M['oak'], 1.25)
    legs('furn_chairleg', x - w / 2, y - w / 2, x + w / 2, y + w / 2, .43, .035, M['oak'], inset=.02)
    by = y + side * (w / 2 - .02)
    box('furn_chairback', x - w / 2 + .02, by - .02, x + w / 2 - .02, by + .02, .47, .9, M['oak'], 1.25)

# ---------------------------------------------------------------- 台所 (plan x 6..10, y 3.6..8; the pantry in its back east corner)
def kitchen(M):
    # north run under the window: cabinets, stainless top, the sink in the middle of the window
    nx0, nx1, ny0, ny1 = 6.07, 8.53, 7.33, 7.93
    # 2026-12-27: the user's Tripo sink (試作360「台所の洗い場、モノっぽすぎる」): 1.2 m, its tap's mouth where the water already falls
    # (ch6.gd TAP: plan 7.42, 7.70, z 1.066), 62 cm of counter left either side of it
    if kitchen_sink(M, SINK_X0, ny1):
        for ca, cb in ((nx0, SINK_X0), (SINK_X0 + SINK_W, nx1)): counter_unit(M, ca, ny0, cb, ny1, 'n', flip=ca > nx0)
        collide(SINK_X0, ny0, SINK_X0 + SINK_W, ny1, 0, .9)
    else:
        # 試作313 #23（ユーザー「ここもまだ箱っぽいね」、310 #5 に続いて2度目）: the sink was a slab with a darker slab on it, flush
        # with the top: from her eye it read as a dark card on a box. A real bowl now: the top is cut round it, a stainless rim
        # 5 mm proud, four walls 18 cm down, the floor falling to the drain, the cabinet under it stopping short
        counter(M, nx0, ny0, nx1, ny1, 'n', hole=(7.12, 7.45, 7.73, 7.80))
        rz = .867
        for (a0, b0, a1, b1) in ((7.1, 7.43, 7.75, 7.45), (7.1, 7.80, 7.75, 7.82), (7.1, 7.45, 7.12, 7.80), (7.73, 7.45, 7.75, 7.80)):
            o = box('furn_sink', a0, b0, a1, b1, .84, rz, M['steel'])
        for (a0, b0, a1, b1) in ((7.12, 7.45, 7.73, 7.457), (7.12, 7.793, 7.73, 7.80), (7.12, 7.45, 7.127, 7.80), (7.723, 7.45, 7.73, 7.80)):
            box('furn_sinkwall', a0, b0, a1, b1, .685, .862, M['steel'])
        import bmesh
        o = prim('cube', 'furn_sinkbowl', loc=(X(7.425), Y(7.625), .68), mat=M['steel'])
        bm = bmesh.new(); bm.from_mesh(o.data)
        for v in bm.verts:   # the floor: 61 x 35 cm, 1 cm thick, 1.5 cm lower at the drain
            v.co.x *= .3; v.co.y *= .17; v.co.z *= .005
            if v.co.z > 0 and abs(v.co.x) < .2 and abs(v.co.y) < .1: v.co.z -= .015
        bm.to_mesh(o.data); bm.free()
        cyl('furn_sinkdrain', 7.425, 7.625, .67, .672, .04, M['plastic'], 16)
        cyl('furn_sinkdrainrim', 7.425, 7.625, .672, .675, .045, M['steel'], 16)
        cyl('furn_tap', 7.42, 7.86, .862, 1.12, .012, M['steel'], 8)
        o = prim('cylinder', 'furn_tap', loc=(X(7.42), Y(7.79), 1.12), rot=(math.pi / 2, 0, 0), scale=(.012, .012, .07), mat=M['steel'], vertices=8)
    # south run along the study wall, a tabletop gas stove on it, cupboards over
    sx0, sx1, sy0, sy1 = 6.6, 9.3, 3.67, 4.27
    for i in range(4): counter_unit(M, sx0 + i * .675, sy0, sx0 + (i + 1) * .675, sy1, 's', flip=i % 2 == 1)
    # 2026-11-18 the user's Tripo two-burner (front -Y in Blender = plan +y, toward the kitchen); it came 1 m wide: to .6 x .42 x .17
    if tripo_prop('gasstove', (X(7.85), Y(3.96), .86), 0.0, (.61, .48, .5), name='furn_gas'):
        gz = 1.03
    else:
        box('furn_gas', 7.55, 3.75, 8.15, 4.17, .86, .97, M['steel'])
        for gx in (7.7, 8.0):
            cyl('furn_burner', gx, 3.98, .97, .985, .06, M['plastic'], 14)
        gz = .985
    pot(M, 7.7, 3.98, gz)
    box('furn_upper', sx0, 3.67, sx1, 4.0, 1.5, 2.2, M['cabinet'])
    # 試作277: the cupboards over, doors and pulls (they were one box): the doors face plan +y, at 4.0
    nu = max(1, int((sx1 - sx0) / .45))
    for i in range(nu):
        xa = sx0 + i * (sx1 - sx0) / nu; xb = sx0 + (i + 1) * (sx1 - sx0) / nu
        if i > 0: box('furn_cabgap', xa - .003, 3.998, xa + .003, 4.002, 1.52, 2.18, M['plastic'])
        box('furn_cabframe', xa + .03, 4.0, xb - .03, 4.01, 1.53, 1.57, M['cabinet'])
        box('furn_cabframe', xa + .03, 4.0, xb - .03, 4.01, 2.13, 2.17, M['cabinet'])
        box('furn_pull', (xa + xb) / 2 - .05, 4.012, (xa + xb) / 2 + .05, 4.03, 1.584, 1.596, M['steel'])
    box('furn_upperlip', sx0, 3.67, sx1, 4.02, 1.48, 1.5, M['cabinet'])
    # fridge in the corner, short of the back door
    # its doors face into the kitchen, not into the end of the counter (ユーザー 2026-11-14「冷蔵庫、ドアがキッチン台に向かっている。
    # 反時計回りに90度回転して設置」: in the game's top view, which is the plan's +y). The user's Tripo fridge (front -Y in
    # Blender = plan +y), a little taller and slimmer than it came (1.57 m, the corner it stands in)
    if tripo_prop('fridge', (X(9.625), Y(4.0), 0), 0.0, (1.27, 1.35, 1.6), name='furn_fridge'):
        collide(9.32, 3.67, 9.93, 4.33, 0, 1.57)
    else:
        box('furn_fridge', 9.32, 3.67, 9.93, 4.33, 0, 1.75, M['fridge'], col=True)
        box('furn_fridgegap', 9.36, 4.33, 9.89, 4.34, 1.15, 1.16, M['plastic'])
        box('furn_fridgehandle', 9.37, 4.34, 9.40, 4.36, .6, 1.05, M['steel'])
    # the curry things on the north counter: a paper bag, onions, potatoes, carrots, the roux; the rice cooker
    # 試作297（赤字 #17「箱にしか見えない。もう少し実在感のあるなにかに」）: the paper bag was a closed block. An open kraft bag,
    # its walls 1 cm, the mouth rolled down once, the shopping standing up out of it: leeks, a loaf, a milk carton
    # 2026-12-27（採点「腕が袖を突き抜ける」、第5章のテープ）: it was the bag's rim going into her sleeve as she reached for the tape's end: 20 cm toward the corner
    bdx = -.20; bx0, by0, bx1, by1, bz0, bz1 = 6.3 + bdx, 7.5, 6.62 + bdx, 7.72, .862, 1.17
    # 試作313 #23: the bag was four flat walls, square at every corner: a box. Paper that has been carried: the walls bow,
    # creases run down them, the corners are soft, the mouth rolled down unevenly and leaning a little
    import bmesh, random
    rnd = random.Random(313)
    o = prim('cylinder', 'furn_bag', loc=(X((bx0 + bx1) / 2), Y((by0 + by1) / 2), bz0), vertices=24, mat=M['paperbag'])
    bm = bmesh.new(); bm.from_mesh(o.data)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.normal.z > .9], context='FACES_ONLY')   # open at the top
    bmesh.ops.subdivide_edges(bm, edges=[e for e in bm.edges if abs(e.verts[0].co.z - e.verts[1].co.z) > .5], cuts=5)
    hx, hy, h = (bx1 - bx0) / 2, (by1 - by0) / 2, bz1 - bz0
    for v in bm.verts:
        a = math.atan2(v.co.y, v.co.x); u = (v.co.z + 1) / 2          # 0 at the floor, 1 at the mouth
        c, s_ = math.cos(a), math.sin(a)
        k = 1.0 / max(abs(c) ** 6 + abs(s_) ** 6, 1e-6) ** (1 / 6)     # a rounded rectangle
        bow = 1.0 + .06 * math.sin(u * math.pi) + .025 * rnd.uniform(-1, 1) * u
        v.co.x = c * k * hx * bow; v.co.y = s_ * k * hy * bow
        v.co.z = u * (h - .03 * (1 + math.sin(a * 2 + 1.0)) * u)          # the mouth uneven
        v.co.x += .02 * u * u                                             # it leans
    bm.to_mesh(o.data); bm.free()
    sol = o.modifiers.new('t', 'SOLIDIFY'); sol.thickness = .006
    bpy.context.view_layer.objects.active = o; bpy.ops.object.modifier_apply(modifier='t')
    o2 = prim('torus', 'furn_bagroll', loc=(X((bx0 + bx1) / 2 + .02), Y((by0 + by1) / 2), bz1 - .035), major_radius=1.0, minor_radius=.08,
              major_segments=24, minor_segments=6, mat=M['paperbag'])
    o2.scale = (hx * 1.03, hy * 1.03, 1.0); o2.data.transform(__import__('mathutils').Matrix.Diagonal((1, 1, .14, 1)))   # the rolled mouth, flattened
    o2.rotation_euler = (.05, -.04, 0)
    for i, (x, y, h) in enumerate(((6.38, 7.66, .40), (6.42, 7.62, .44), (6.36, 7.59, .37))):   # leeks: white stalk, green tops
        x += bdx; cyl('furn_leek', x, y, bz0 + .01, bz0 + h, .014, M['leek'], 10)
        o = cyl('furn_leektop', x, y, bz0 + h, bz0 + h + .16, .016, M['leekg'], 10); o.rotation_euler = (.12 * (i - 1), .1, 0)
    box('furn_milk', 6.5 + bdx, 7.62, 6.57 + bdx, 7.69, bz0 + .01, bz0 + .25, M['milk'])
    prim('uv_sphere', 'furn_loaf', loc=(X(6.5 + bdx), Y(7.55), bz1 - .01), scale=(.08, .045, .045), rot=(0, .35, 0), mat=M['loaf'], segments=14, ring_count=8)
    for i, (x, y) in enumerate(((6.8, 7.5), (6.88, 7.62), (6.74, 7.66))):
        prim('uv_sphere', 'furn_onion', loc=(X(x), Y(y), .9), scale=(.04, .04, .036), mat=M['onion'], segments=12, ring_count=8)
    for i, (x, y) in enumerate(((7.95, 7.5), (8.05, 7.56), (7.98, 7.64), (8.1, 7.45))):
        prim('uv_sphere', 'furn_potato', loc=(X(x), Y(y), .892), scale=(.042, .03, .028), rot=(0, 0, i), mat=M['potato'], segments=10, ring_count=6)
    for i in range(3):
        prim('cone', 'furn_carrot', loc=(X(8.25 + i * .03), Y(7.68 - i * .05), .88), rot=(0, math.pi / 2, .2 * i), scale=(.018, .018, .09), mat=M['carrot'], vertices=10)
    box('furn_roux', 8.25, 7.45, 8.4, 7.53, .862, .895, M['roux'])
    box('furn_roux', 8.262, 7.452, 8.412, 7.532, .8952, .928, M['roux']).rotation_euler[2] = .12   # a second box
    rice_cooker(M, 9.0, 3.95, .864)
    # the light is on in here (someone started on the rice)
    cyl('furn_kcord', 7.9, 5.6, 2.0, H4.H1, .006, M['plastic'], 6)
    cyl('furn_kshade', 7.9, 5.6, 1.88, 2.02, .16, M['shade'], 24)
    lib.point('lamp_kitchen', (X(7.9), Y(5.6), 1.84), 60, k=2900, radius=.08)

# ---------------------------------------------------------------- パントリー (plan x 8.6..10, y 6.6..8; door on x 8.6 at y 6.62..7.3)
# 試作297（赤字 #12）: it was empty. Open shelves on the east wall (what the door looks at) and the north wall, a family's
# stores for a summer at the house: tins, jars, boxes, bottled water, a rice sack, onions in a net on the floor. The south
# wall stays clear: the door swings back against it.
def pantry(M):
    def shelves(x0, y0, x1, y1, along):
        for z in (.32, .74, 1.16, 1.58, 1.98):
            box('furn_pshelf', x0, y0, x1, y1, z - .025, z, M['shelfwood'])
        ends = ((x0, x0 + .025), (x1 - .025, x1)) if along == 'x' else ((y0, y0 + .025), (y1 - .025, y1))
        for a, b in ends:
            if along == 'x': box('furn_pupright', a, y0, b, y1, 0, 2.0, M['shelfwood'])
            else: box('furn_pupright', x0, a, x1, b, 0, 2.0, M['shelfwood'])
        collide(x0, y0, x1, y1, 0, 2.0)
    ex0, ex1 = 9.6, 9.9                 # east run: along y
    shelves(ex0, 6.72, ex1, 7.9, 'y')
    nx0, nx1, ny0, ny1 = 8.72, 9.58, 7.62, 7.9   # north run: along x
    shelves(nx0, ny0, nx1, ny1, 'x')
    import random
    rnd = random.Random(297)
    # 2026-11-28（試作298の感想16「blender 特有の箱にしか見えない」）: a tin is a printed paper band between two steel rims, a box
    # has softened edges and its printed face, a bottle has a shoulder, a neck and a cap. Same places, same sizes
    lab = [mat_basic('plabel_w', (.86, .83, .74), .7), mat_basic('plabel_y', (.85, .72, .3), .7), mat_basic('plabel_b', (.5, .62, .75), .7)]
    def tin(x, y, z, m, h=.11, r=.037):
        cyl('furn_can', x, y, z + .006, z + h - .006, r, m, 14)
        cyl('furn_canrim', x, y, z, z + .006, r + .002, M['steel'], 14)
        cyl('furn_canrim', x, y, z + h - .006, z + h, r + .002, M['steel'], 14)
        cyl('furn_canlab', x, y, z + h * .35, z + h * .62, r + .0012, lab[int(rnd.random() * 3)], 14)
    def carton(name, x0, y0, x1, y1, z0, z1, m, face):
        o = box(name, x0, y0, x1, y1, z0, z1, m); bevel(o, .006)
        # the printed panel on the face that looks out of the shelf (face: 'w' for the east run, 's' for the north run)
        w0, w1, h0, h1 = .2, .8, .3, .75
        if face == 'w': box(name + 'lab', x0 - .002, y0 + (y1 - y0) * w0, x0, y0 + (y1 - y0) * w1, z0 + (z1 - z0) * h0, z0 + (z1 - z0) * h1, lab[int(rnd.random() * 3)])
        else: box(name + 'lab', x0 + (x1 - x0) * w0, y0 - .002, x0 + (x1 - x0) * w1, y0, z0 + (z1 - z0) * h0, z0 + (z1 - z0) * h1, lab[int(rnd.random() * 3)])
    def bottle(x, y, z):
        cyl('furn_pet', x, y, z, z + .22, .05, M['pet'], 12)
        prim('cone', 'furn_petshoulder', loc=(X(x), Y(y), z + .25), radius1=.05, radius2=.016, depth=.06, vertices=12, mat=M['pet'])
        cyl('furn_petneck', x, y, z + .28, z + .3, .016, M['pet'], 10)
        cyl('furn_petcap', x, y, z + .3, z + .318, .017, lab[2], 10)
        cyl('furn_petlab', x, y, z + .08, z + .15, .0512, lab[0], 12)
    # 2026-11-29（ユーザー、試作300 #16「ここのもの、もう少しリアルにしたい（食品庫）」）: the user's Tripo (amber_bottle, pat_box,
    # fruit_jar; tripo/prep_props.py) in place of the built jars, bottles and cartons, fitted to the same places and sizes.
    # Each model is read once and copied (its own mesh each: the lightmap). Without the file, the built stand-in as before
    tp_master = {}
    def tp(n, x, y, z0, z1, face, dx=None, dy=None, name='furn_ptp'):
        if n not in tp_master:
            m = tripo_prop(n, (0, 0, -50), 0.0, 1.0, name=f'pmaster_{n}')
            tp_master[n] = (m, tuple(m.dimensions)) if m else None
        if tp_master[n] is None: return False
        m, (w0, d0, h0) = tp_master[n]
        o = m.copy(); o.data = m.data.copy(); bpy.context.collection.objects.link(o); o.name = name
        sz = (z1 - z0) / h0
        if dx is None: sc = (sz, sz, sz)
        elif face == 'w': sc = (dy / w0, dx / d0, sz)
        else: sc = (dx / w0, dy / d0, sz)
        o.rotation_mode = 'XYZ'; o.rotation_euler = (0, 0, -math.pi / 2 if face == 'w' else math.pi)
        o.scale = sc; o.location = (X(x), Y(y), z0)
        return True
    _carton = carton
    def carton(name, x0, y0, x1, y1, z0, z1, m, face):
        if not tp('pat_box', (x0 + x1) / 2, (y0 + y1) / 2, z0, z1, face, x1 - x0, y1 - y0, name='furn_pbox'): _carton(name, x0, y0, x1, y1, z0, z1, m, face)
    _bottle = bottle
    def bottle(x, y, z):
        if not tp('amber_bottle', x, y, z, z + .37, 'w', name='furn_pbottle'): _bottle(x, y, z)   # an isshobin (1.8 L)
    def jar(x, y, z, r, face):
        if not tp('fruit_jar', x, y, z, z + .12, face, name='furn_pjar'):
            cyl('furn_jar', x, y, z, z + .13 + (r - .042) * 3, r, M['jar'], 14); cyl('furn_jarlid', x, y, z + .13 + (r - .042) * 3, z + .15 + (r - .042) * 3, r + .002, M['lid'], 14)
    def row_cans(xs, y, z, mats_):   # a row of tins along x (north run)
        for i, x in enumerate(xs): tin(x, y, z, mats_[i % len(mats_)])
    def col_cans(x, ys, z, mats_):   # along y (east run)
        for i, y in enumerate(ys): tin(x, y, z, mats_[i % len(mats_)])
    # east run, shelf by shelf (z = shelf top)
    col_cans(9.72, [6.82 + i * .08 for i in range(6)], .32, [M['can_r'], M['can_r'], M['can_g']])
    col_cans(9.8, [6.86 + i * .08 for i in range(4)], .32, [M['can_y']])
    for i, y in enumerate((7.45, 7.6, 7.75)):
        carton('furn_pbox', 9.66, y - .06, 9.86, y + .06, .32, .32 + .22 + .03 * (i % 2), [M['box_r'], M['box_b'], M['paperbag']][i], 'w')
    for i in range(4):   # jars of jam and pickles (the Tripo jar is as wide as it is tall: four, not five)
        y = 6.86 + i * .125
        jar(9.74, y, .74, .042, 'w')
    for i in range(3):
        carton('furn_pbox', 9.66, 7.38 + i * .17 - .07, 9.86, 7.38 + i * .17 + .07, .74, .74 + .26, [M['box_b'], M['roux'], M['box_r']][i], 'w')
    for i in range(6):   # 2 L water
        x = 9.68 + (i % 2) * .12; y = 6.85 + (i // 2) * .12
        bottle(x, y, 1.16)
    for i in range(4):
        carton('furn_pbox', 9.65, 7.3 + i * .14 - .06, 9.85, 7.3 + i * .14 + .06, 1.16, 1.16 + .16 + .04 * (i % 2), M['paperbag'], 'w')
    col_cans(9.75, [6.85 + i * .09 for i in range(8)], 1.58, [M['can_g'], M['can_y'], M['can_r']])
    carton('furn_pbox', 9.64, 7.6, 9.88, 7.85, 1.98, 2.2, M['paperbag'], 'w')   # a carton on top
    # north run
    row_cans([8.82 + i * .08 for i in range(5)], 7.76, .32, [M['can_y'], M['can_g']])
    for i in range(3):
        carton('furn_pbox', 9.22 + i * .11 - .045, 7.68, 9.22 + i * .11 + .045, 7.86, .32, .32 + .24, [M['box_r'], M['box_b'], M['box_r']][i], 's')
    for i in range(5):
        x = 8.84 + i * .14
        jar(x, 7.76, .74, .045, 's')
    for i in range(4):
        carton('furn_pbox', 8.85 + i * .18 - .07, 7.68, 8.85 + i * .18 + .07, 7.86, 1.16, 1.16 + .2 + .03 * (i % 2), [M['paperbag'], M['box_b']][i % 2], 's')
    row_cans([8.82 + i * .085 for i in range(9)], 7.76, 1.58, [M['can_r'], M['can_y'], M['can_g'], M['can_r']])
    # the floor: a rice sack against the north run, onions in a net, a crate of potatoes
    soft('furn_ricesack', 8.75, 7.18, 9.15, 7.55, 0, .42, M['sack'], r=.06, puff=.04, tilt=.05)
    for i in range(7):
        prim('uv_sphere', 'furn_onion', loc=(X(9.38 + rnd.uniform(-.06, .06)), Y(7.4 + rnd.uniform(-.06, .06)), .04 + .05 * (i // 4)),
             scale=(.042, .042, .038), mat=M['onion'], segments=12, ring_count=8)
    o = box('furn_crate', 9.22, 6.75, 9.52, 7.0, 0, .2, M['shelfwood']); bevel(o, .008)
    for i in range(6):
        prim('uv_sphere', 'furn_potato', loc=(X(9.28 + (i % 3) * .09), Y(6.82 + (i // 3) * .1), .21), scale=(.042, .03, .028), rot=(0, 0, i), mat=M['potato'], segments=10, ring_count=6)
    collide(8.72, 7.15, 9.58, 7.6, 0, .45)
    for n, v in tp_master.items():
        if v: bpy.data.objects.remove(v[0])

SINK_X0, SINK_W = 6.692, 1.2
def weld(me):
    """2026-12-27 (試作368, the picture: small lit triangles on the doors and in the bowl): Tripo's mesh comes cut along every seam
    of its texture, 422 loose pieces for the sink; each became its own scrap of the lightmap with its own light, and its own
    shading. Joined again (the texture's coordinates sit on the corners and stay), and its flat faces shaded flat."""
    import bmesh
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=3e-4); bm.to_mesh(me); bm.free()

def flat_faces(o):
    o.data.set_sharp_from_angle(angle=math.radians(38)); o.data.update()
    md = o.modifiers.new('wn', 'WEIGHTED_NORMAL'); md.keep_sharp = True; md.weight = 90
    with bpy.context.temp_override(object=o, active_object=o, selected_objects=[o]): bpy.ops.object.modifier_apply(modifier='wn')

def kitchen_sink(M, x0, yb):
    """tripo/kitchen_sink_prop.glb: its back on plan y = yb, its left end (the drainboard) at plan x0. The model's front is +X,
    its bowl toward -Y; it came with its top falling 5 cm in a metre to the front: levelled."""
    o = tripo_prop('kitchen_sink', (0, 0, 0), 0.0, 1.0, name='furn_sinkunit')
    if not o: return None
    weld(o.data)
    for v in o.data.vertices:
        x, y, z = v.co
        u = max(0.0, min(1.0, (z + .369) / .57)); z += .050 * (x + .19) * u
        lx, ly, lz = ( .490 - y) * SINK_W / .980, (x + .231) * .60 / .462, (z + .369) * 1.507
        if math.hypot(lx - .84, ly - .24) < .06 and .661 < lz < .74: lz = .661 + (lz - .661) * .3   # its strainer stood 4 cm up out of the bowl's floor
        v.co = (lx, ly, lz)
    cn = o.data.attributes.get('custom_normal')   # (the file's own normals still point the old way)
    if cn: o.data.attributes.remove(cn)
    flat_faces(o); o.location = (X(x0), Y(yb), 0)
    return o

def turned(name, x, y, z, prof, mat, sx=1.0, sy=1.0, seg=36):
    """A turned body from its profile [(radius, height), ...], smooth but for its hard edges."""
    vs, fs = [], []
    for r, h in prof:
        for k in range(seg): a = 2 * math.pi * k / seg; vs.append((r * math.cos(a) * sx, r * math.sin(a) * sy, h))
    for i in range(len(prof) - 1):
        for k in range(seg): fs.append((i * seg + k, i * seg + (k + 1) % seg, (i + 1) * seg + (k + 1) % seg, (i + 1) * seg + k))
    fs.append(tuple(range(seg))[::-1]); fs.append(tuple((len(prof) - 1) * seg + k for k in range(seg)))
    me = bpy.data.meshes.new(name); me.from_pydata(vs, [], fs); me.materials.append(mat)
    o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o); o.location = (X(x), Y(y), z)
    for f in me.polygons: f.use_smooth = True
    me.set_sharp_from_angle(angle=math.radians(40)); return o

def rice_cooker(M, x, y, z):
    """Late Showa, on the south counter: a rounded body on a dark foot, a steel band, a domed lid with its handle and the vent, one lever in front (plan +y)."""
    turned('furn_ricefoot', x, y, z, [(.115, 0), (.118, .018)], M['plastic'])
    turned('furn_ricecooker', x, y, z, [(.118, .018), (.136, .04), (.142, .09), (.142, .150)], M['fridge'])
    turned('furn_riceband', x, y, z, [(.146, .150), (.146, .166)], M['steel'])
    turned('furn_ricelid', x, y, z, [(.142, .166), (.138, .184), (.118, .204), (.080, .217), (.030, .222)], M['fridge'])
    turned('furn_ricevent', x + .055, y - .03, z, [(.014, .212), (.012, .228)], M['plastic'])
    box('furn_ricehandle', x - .045, y - .011, x + .045, y + .011, z + .232, z + .246, M['plastic'])
    for hx in (-.040, .040): box('furn_ricehandle', x + hx - .008, y - .009, x + hx + .008, y + .009, z + .208, z + .236, M['plastic'])
    box('furn_riceface', x - .045, y + .128, x + .045, y + .147, z + .048, z + .112, M['plastic'])
    box('furn_ricelever', x - .014, y + .145, x + .014, y + .160, z + .060, z + .078, M['steel'])

def pot(M, x, y, z):
    """A two-handled pot, its lid on: rolled rim, the lid's knob."""
    turned('furn_pot', x, y, z, [(.112, 0), (.126, .010), (.130, .022), (.130, .128), (.136, .134), (.134, .140)], M['steel'])
    turned('furn_potlid', x, y, z, [(.129, .140), (.126, .147), (.080, .162), (.022, .168)], M['steel'])
    turned('furn_potknob', x, y, z, [(.009, .167), (.009, .180), (.021, .186), (.021, .198), (.012, .203)], M['plastic'])
    for sg in (-1, 1): box('furn_pothandle', x + sg * .148 - .022, y - .036, x + sg * .148 + .022, y + .036, z + .098, z + .112, M['plastic'])

def counter_unit(M, x0, y0, x1, y1, wall, flip=False):
    """One counter of the same set (tripo/kitchen_counter_prop.glb), else the built one. flip: its door hung on the other side.
    The model's front is +X, its top at .395; the backsplash a little wider than the body (cut to it, or two would cross)."""
    o = tripo_prop('kitchen_counter', (0, 0, 0), 0.0, 1.0, name='furn_counterunit')
    if not o: counter(M, x0, y0, x1, y1, wall); return
    weld(o.data); w = x1 - x0; sg = 1 if wall == 'n' else -1
    for v in o.data.vertices:
        x, y, z = v.co
        a = (max(-.335, min(.335, y)) / .67) * w * (-1 if flip else 1); d = (x + .346) * .62 / .692
        v.co = (-a * sg, d * sg, (z + .49) * .974 if z < .395 else .862 + (z - .395) * 1.245)
    cn = o.data.attributes.get('custom_normal')
    if cn: o.data.attributes.remove(cn)
    if flip: o.data.flip_normals()
    flat_faces(o)
    o.location = (X((x0 + x1) / 2), Y(y1 if wall == 'n' else y0), 0)
    collide(x0, y0, x1, y1, 0, .9)

def counter(M, x0, y0, x1, y1, wall, hole=None):
    cy0, cy1 = y0 + (.05 if wall == 'n' else 0), y1 - (.05 if wall == 's' else 0)
    if hole is None:
        box('furn_cab', x0, cy0, x1, cy1, .1, .82, M['cabinet'])
    else:   # 試作313 #23: under the sink the cabinet stops below the bowl
        hx0, hy0, hx1, hy1 = hole
        box('furn_cab', x0, cy0, hx0, cy1, .1, .82, M['cabinet']); box('furn_cab', hx1, cy0, x1, cy1, .1, .82, M['cabinet'])
        box('furn_cab', hx0, cy0, hx1, cy1, .1, .64, M['cabinet'])
        box('furn_cab', hx0, cy0, hx1, hy0, .64, .82, M['cabinet']); box('furn_cab', hx0, hy1, hx1, cy1, .64, .82, M['cabinet'])
    box('furn_kick', x0, y0 + (.1 if wall == 'n' else 0), x1, y1 - (.1 if wall == 's' else 0), 0, .1, M['plastic'])
    # 試作277（ユーザー「箱物感が強い。」、20時の台所）: the runs were a box, a slab and a few slits. The top overhangs the
    # doors by 2 cm with a rolled front edge; a backsplash along the wall; a drawer under the top; each door a raised frame
    # and a pull. All 1 cm or more (smaller than a lightmap texel and it would mottle)
    oy = -1 if wall == 'n' else 1                       # the side the doors face
    ty0, ty1 = (y0 - .02, y1) if wall == 'n' else (y0, y1 + .02)
    if hole is None:
        box('furn_top', x0, ty0, x1, ty1, .82, .862, M['steel'])
    else:
        hx0, hy0, hx1, hy1 = hole
        box('furn_top', x0, ty0, hx0, ty1, .82, .862, M['steel']); box('furn_top', hx1, ty0, x1, ty1, .82, .862, M['steel'])
        box('furn_top', hx0, ty0, hx1, hy0, .82, .862, M['steel']); box('furn_top', hx0, hy1, hx1, ty1, .82, .862, M['steel'])
    fe = ty0 if wall == 'n' else ty1                     # the top's front edge
    box('furn_topedge', x0, min(fe, fe + oy * .012), x1, max(fe, fe + oy * .012), .805, .866, M['steel'])
    by0, by1 = (y1 - .015, y1) if wall == 'n' else (y0, y0 + .015)
    box('furn_splash', x0, by0, x1, by1, .862, .97, M['steel'])
    collide(x0, y0, x1, y1, 0, .9)
    fy = y0 + .05 if wall == 'n' else y1 - .05          # the doors' face
    def proud(xa, xb, za, zb, d=.01):                    # a strip on the face, d out of it
        ya, yb = sorted((fy, fy + oy * d))
        box('furn_cabframe', xa, ya, xb, yb, za, zb, M['cabinet'])
    def pull(xc, zc, w=.1):
        ya, yb = sorted((fy + oy * .012, fy + oy * .03))
        box('furn_pull', xc - w / 2, ya, xc + w / 2, yb, zc - .006, zc + .006, M['steel'])
    n = max(1, int((x1 - x0) / .45))
    gya, gyb = sorted((fy - oy * .002, fy + oy * .002))
    box('furn_cabgap', x0, gya, x1, gyb, .655, .665, M['plastic'])   # the drawer line
    for i in range(n):
        xa = x0 + i * (x1 - x0) / n; xb = x0 + (i + 1) * (x1 - x0) / n
        if i > 0: box('furn_cabgap', xa - .003, gya, xa + .003, gyb, .12, .8, M['plastic'])
        pull((xa + xb) / 2, .735)                                     # the drawer's pull
        # the door below: a frame 4 cm wide standing 1 cm proud, the pull across its top
        fa, fb = xa + .03, xb - .03
        proud(fa, fb, .58, .62); proud(fa, fb, .16, .2)
        proud(fa, fa + .04, .2, .58); proud(fb - .04, fb, .2, .58)
        pull((xa + xb) / 2, .54, .12)

def furnish(M):
    COL.clear(); mats(M)
    living(M); dining(M); kitchen(M); pantry(M)
    return list(COL)
