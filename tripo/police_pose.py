"""2026-12-28（「人物の作りを背景の画に追いつかせる」。380 のレビュー「警察官の棒立ち」）: the officer stands as the user's photos
stand (docs/参考写真/芝居_2026-12-28/警察官/): the feet apart, his left hand on his hip with the elbow out and back, the right hanging
with a torch in it, pointed down. The pose is put on the user's Mixamo-rigged copy of the same body (/mnt/project-files/段階2/Mixamo/
police_body.fbx, 2026-11-29) and carried over vertex by vertex onto the Tripo body (godot/props/police_body.glb: its own textures),
then cut at the chin as police_nohead.py does.
→ godot/props/police_pose.glb, godot/props/police_pose_nohead.glb. Run: python3.13 tripo/police_pose.py"""
import os, sys, math
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'blender')); import paths as P
import bpy, bmesh
import numpy as np
from mathutils import Vector, Matrix, Quaternion
from mathutils.kdtree import KDTree
FBX = os.environ.get('FBX', '/mnt/project-files/段階2/Mixamo/police_body.fbx')
CUT = float(os.environ.get('CUT', '.868'))
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=f'{P.RULES}/props/police_body.glb')
G = [x for x in bpy.context.scene.objects if x.type == 'MESH'][0]
bpy.context.view_layer.objects.active = G; G.select_set(True); bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
for o in list(bpy.context.scene.objects):
    if o != G and o.type != 'MESH': bpy.data.objects.remove(o)
gv = np.array([v.co[:] for v in G.data.vertices])
bpy.ops.import_scene.fbx(filepath=FBX)
A = [x for x in bpy.context.scene.objects if x.type == 'ARMATURE'][0]
F = [x for x in bpy.context.scene.objects if x.type == 'MESH' and x != G][0]
dg = bpy.context.evaluated_depsgraph_get()
def fverts():
    dg = bpy.context.evaluated_depsgraph_get(); e = F.evaluated_get(dg); m = e.to_mesh()
    r = np.array([(F.matrix_world @ v.co)[:] for v in m.vertices]); e.to_mesh_clear(); return r
fr = fverts()
print('G', len(gv), gv.min(0).round(3), gv.max(0).round(3)); print('F', len(fr), fr.min(0).round(3), fr.max(0).round(3))
# the similarity from F (metres, Mixamo's frame) to G (the glb's own units): scale by height, the feet on the same floor, the best turn
k = (gv[:, 2].max() - gv[:, 2].min()) / (fr[:, 2].max() - fr[:, 2].min())
best = None
kd = KDTree(len(gv))
for i, v in enumerate(gv): kd.insert(v, i)
kd.balance()
for ang in (0, 90, 180, 270):
    R = Matrix.Rotation(math.radians(ang), 3, 'Z')
    c_f = (fr.min(0) + fr.max(0)) / 2; c_g = (gv.min(0) + gv.max(0)) / 2
    def tf(p, R=R, c_f=c_f, c_g=c_g): q = R @ Vector((p - c_f) * k); return np.array(q[:]) + c_g
    sample = fr[::40]; d = np.mean([kd.find(tf(p))[2] for p in sample])
    print('turn', ang, 'mean d', round(d, 4))
    if best is None or d < best[0]: best = (d, ang, tf)
d0, ang, tf = best
print('BEST turn', ang, 'd', round(d0, 4))
# each G vertex follows its nearest F vertex (in the rest pose), keeping its own small offset from it
kf = KDTree(len(fr))
for i, p in enumerate(fr): kf.insert(tf(p), i)
kf.balance()
near = []; off = []
for v in gv:
    co, i, d = kf.find(v); near.append(i); off.append(v - np.array(co[:]))
near = np.array(near); off = np.array(off)
# ---- the pose. Frames from the rest skeleton: forward from the toes, up, his left
bpy.context.view_layer.objects.active = A; bpy.ops.object.mode_set(mode='POSE')
pb = A.pose.bones; W = A.matrix_world
def head(n): return W @ pb['mixamorig:' + n].head
def tail(n): return W @ pb['mixamorig:' + n].tail
up = Vector((0, 0, 1))
fw = (tail('LeftToeBase') + tail('RightToeBase')) / 2 - (head('LeftFoot') + head('RightFoot')) / 2; fw.z = 0; fw.normalize()
lf = up.cross(fw).normalized()   # his left
if (head('LeftArm') - head('RightArm')).dot(lf) < 0: lf = -lf
print('fw', fw, 'lf', lf)
def aim(n, d):
    """turn bone n (world) so it points along d"""
    bpy.context.view_layer.update()
    b = pb['mixamorig:' + n]; cur = (W @ b.tail - W @ b.head).normalized()
    q = cur.rotation_difference(d.normalized())
    M = W @ b.matrix; Mw = Matrix.Translation(M.translation) @ q.to_matrix().to_4x4() @ Matrix.Translation(-M.translation) @ M
    b.matrix = W.inverted() @ Mw
    bpy.context.view_layer.update()
def two_bone(up_n, lo_n, hand_w, pole):
    s = head(up_n); l1 = (head(lo_n) - s).length; l2 = (tail(lo_n) - head(lo_n)).length
    t = hand_w - s; d = min(t.length, l1 + l2 - 0.005); n = t.normalized()
    a = (l1 * l1 - l2 * l2 + d * d) / (2 * d); h = math.sqrt(max(l1 * l1 - a * a, 0))
    pp = (pole - n * pole.dot(n)).normalized()
    elbow = s + n * a + pp * h
    aim(up_n, elbow - s); aim(lo_n, (s + n * d) - head(lo_n))
hip_h = head('Hips').z
# his left hand on the hip (photo 4/5): on the belt at his side, a little back, the elbow out and back
two_bone('LeftArm', 'LeftForeArm', head('Hips') + lf * 0.19 + up * 0.10 - fw * 0.02, lf * 1.0 - fw * 0.8)
aim('LeftHand', (lf * -0.3 + fw * 1.0 - up * 0.35))   # the fingers forward round the hip, the wrist bent
# the right hangs, a little forward of the thigh, with the torch
two_bone('RightArm', 'RightForeArm', head('Hips') - lf * 0.24 - up * 0.17 + fw * 0.07, -lf * 0.3 - fw * 1.0)
aim('RightHand', (-up * 1.0 + fw * 0.12 - lf * 0.05))
# the feet apart, turned out a little; his weight on the right leg, the left knee a little bent
for side, s in (('Left', 1), ('Right', -1)):
    d = tail(side + 'UpLeg') - head(side + 'UpLeg'); aim(side + 'UpLeg', d + lf * s * 0.09 * d.length + (fw * 0.04 * d.length if side == 'Left' else Vector()))
    d2 = tail(side + 'Leg') - head(side + 'Leg'); aim(side + 'Leg', d2 - lf * s * 0.05 * d2.length - (fw * 0.03 * d2.length if side == 'Left' else Vector()))
    pb['mixamorig:' + side + 'Foot'].rotation_mode = 'XYZ'
bpy.context.view_layer.update()
# the fingers of the right round the torch: the index and the thumb Mixamo gives
for n in ('RightHandIndex1', 'RightHandIndex2', 'RightHandIndex3'):
    b = pb['mixamorig:' + n]; b.rotation_mode = 'XYZ'; b.rotation_euler.x += math.radians(55)
bpy.ops.object.mode_set(mode='OBJECT'); bpy.context.view_layer.update()
fp = fverts()
# the feet on the floor again
dz = fp[:, 2].min() - fr[:, 2].min(); fp[:, 2] -= dz
new = np.array([tf(p) for p in fp])[near] + off
for v, p in zip(G.data.vertices, new): v.co = Vector(p)
G.data.update()
# the torch in the right hand (in G's units), pointed down
hr = (W @ pb['mixamorig:RightHand'].head + W @ pb['mixamorig:RightHandIndex1'].head) / 2
hr = Vector(tf(np.array(hr[:]) - np.array((0, 0, dz))))
bpy.ops.mesh.primitive_cylinder_add(radius=0.017 * k, depth=0.24 * k, location=hr - Vector((0, 0, 0.05 * k)))
T = bpy.context.active_object; T.name = 'police_torch'
tm = bpy.data.materials.new('torch'); tm.use_nodes = True; bsdf = tm.node_tree.nodes['Principled BSDF']
bsdf.inputs['Base Color'].default_value = (0.03, 0.03, 0.035, 1); bsdf.inputs['Metallic'].default_value = 0.6; bsdf.inputs['Roughness'].default_value = 0.4
T.data.materials.append(tm)
for o in list(bpy.context.scene.objects):
    if o not in (G, T): bpy.data.objects.remove(o)
def export(path):
    bpy.ops.export_scene.gltf(filepath=path, export_format='GLB', use_selection=False, export_image_format='JPEG', export_jpeg_quality=88, export_apply=True)
export(f'{P.RULES}/props/police_pose.glb')
bm = bmesh.new(); bm.from_mesh(G.data)
top = max(v.co.z for v in bm.verts)
cx = np.mean([v.co.x for v in bm.verts if v.co.z > CUT * top]); cy = np.mean([v.co.y for v in bm.verts if v.co.z > CUT * top])
kill = [v for v in bm.verts if v.co.z > CUT * top and ((v.co.x - cx) ** 2 + (v.co.y - cy) ** 2) ** .5 < .075 * top]
bmesh.ops.delete(bm, geom=kill, context='VERTS'); bm.to_mesh(G.data); bm.free()
print('NOHEAD cut', len(kill), 'top', round(top, 3), 'axis', round(cx, 3), round(cy, 3))
export(f'{P.RULES}/props/police_pose_nohead.glb')
print('POSE_DONE')
