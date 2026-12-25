# 澪（証言の部屋、正座）のスカートを、布の計算で掛け直す。
#   python3 mio_skirt.py <元の mio_rig.glb> <書き出す mio_rig.glb>
# 2026-12-25（ユーザー、試作360 #37「澪の手が身体にめり込む。服のシワはこれでOK？」）: the Tripo skirt was modelled standing. Bent to seiza it
# split down the middle between the legs, went flat as a board over the thighs and its folds were stretched smears. The body
# below the sweater's hem is taken off and a real flared skirt (Blender cloth) is let fall over her legs and the cushion; it is
# held to the pelvis only (below the waist she does not move). Its colour is the old skirt's own (the mean of its texture).
# 元の glb（スカートを替える前）は /mnt/project-files/インタビュー/tripo/mio_rig_2026-12-24.glb と git の履歴にある。
import sys
SRC, OUT = sys.argv[-2:]
import bpy, math, bmesh, random
from mathutils import Vector, noise
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
for o in list(bpy.data.objects):
    if o.name.startswith('Icosphere'): bpy.data.objects.remove(o)
S=bpy.context.scene; R=bpy.data.objects['mio_rig']; body=bpy.data.objects['mio_body']
R.animation_data_create()
tr={t.name:t for t in R.animation_data.nla_tracks}
for t in tr.values(): t.mute=True
lap=bpy.data.actions['lap']; R.animation_data.action=lap
if lap.slots: R.animation_data.action_slot=lap.slots[0]
S.frame_set(int(lap.frame_range[0])); dg=bpy.context.evaluated_depsgraph_get()
now=[body.matrix_world@v.co for v in body.evaluated_get(dg).data.vertices]   # where her body's points are, sitting
FLOOR=.083
def coll(o,th=.006):
    m=o.modifiers.new('c','COLLISION'); o.collision.thickness_outer=th; o.collision.cloth_friction=12; o.hide_render=True
def cap(a,b,ra,rb,name):
    a,b=Vector(a),Vector(b); bm=bmesh.new(); n=14; q=(b-a).to_track_quat('Z','Y'); L=(b-a).length; N=24
    rows=[]
    prof=[(-ra*math.cos(t),ra*math.sin(t)) for t in [i*math.pi/2/6 for i in range(1,7)]]+[(L*i/n,ra+(rb-ra)*i/n) for i in range(1,n)]+[(L+rb*math.sin(t),rb*math.cos(t)) for t in [i*math.pi/2/6 for i in range(0,6)]]
    for z,r in prof: rows.append([bm.verts.new(a+q@Vector((r*math.cos(2*math.pi*j/N),r*math.sin(2*math.pi*j/N),z))) for j in range(N)])
    for r0,r1 in zip(rows,rows[1:]):
        for j in range(N): bm.faces.new([r0[j],r0[(j+1)%N],r1[(j+1)%N],r1[j]])
    bm.faces.new(rows[0][::-1]); bm.faces.new(rows[-1]); bm.normal_update()
    me=bpy.data.meshes.new(name); bm.to_mesh(me); o=bpy.data.objects.new(name,me); S.collection.objects.link(o); coll(o); return o
for s in (-1,1):
    cap((s*.078,-.68,.226),(s*.078,-.36,.176),.088,.066,'th')          # thigh, lying on the shin
    cap((s*.075,-.352,.150),(s*.07,-.70,.140),.056,.046,'sh')
    cap((s*.066,-.74,.125),(s*.062,-.90,.105),.036,.026,'ft')
cap((-.050,-.718,.280),(.050,-.718,.280),.112,.112,'pel')
bpy.ops.mesh.primitive_cube_add(size=1,location=(0,-.62,FLOOR-.04)); f=bpy.context.object; f.scale=(.56,.60,.08); f.name='zab'; coll(f)
bpy.ops.mesh.primitive_plane_add(size=4,location=(0,0,.002)); coll(bpy.context.object)
# the cloth: a flared skirt, its waist an oval under the sweater's hem, spread out nearly flat, to fall
NU,NV=150,56; LEN=.60
cx,cy,cz=0,-.698,.402
bm=bmesh.new(); uv=bm.loops.layers.uv.new('UVMap'); rows=[]
random.seed(4)
for v in range(NV+1):
    t=v/NV; row=[]
    for u in range(NU):
        a=2*math.pi*u/NU; ca,sa=math.cos(a),math.sin(a)
        rx,ry=.104,.072
        front=max(0,sa)       # towards +y, over the knees
        L=LEN*(1+.10*front)
        r=t*L
        # out, a little down; the gathers at the waist are ripples that open downward
        g=.007*math.sin(a*26+1.3*math.sin(3*a))*min(1,t*4)
        x=cx+(rx+r*.62+g)*ca; y=cy+(ry+r*(.62+.30*front)+g)*sa
        z=cz-r*(.62-.36*front) + .004*noise.noise(Vector((x*9,y*9,0)))
        if z<FLOOR+.02: z=FLOOR+.02+.002*math.sin(a*17)
        row.append(bm.verts.new((x,y,z)))
    rows.append(row)
for v in range(NV):
    for u in range(NU):
        fa=bm.faces.new([rows[v][u],rows[v+1][u],rows[v+1][(u+1)%NU],rows[v][(u+1)%NU]])
        for l,(uu,vv) in zip(fa.loops,[(u,v),(u,v+1),(u+1,v+1),(u+1,v)]): l[uv].uv=(uu/NU*6,vv/NV*2.4)
bm.normal_update(); me=bpy.data.meshes.new('mio_skirt'); bm.to_mesh(me); sk=bpy.data.objects.new('mio_skirt',me); S.collection.objects.link(sk)
vg=sk.vertex_groups.new(name='pin'); vg.add(list(range(NU*2)),1,'REPLACE')
c=sk.modifiers.new('cl','CLOTH'); s=c.settings; s.quality=6; s.mass=.32; s.tension_stiffness=22; s.compression_stiffness=22; s.shear_stiffness=8; s.bending_stiffness=.35; s.air_damping=1.5
s.tension_damping=8; s.compression_damping=8; s.vertex_group_mass='pin'
c.collision_settings.collision_quality=2; c.collision_settings.distance_min=.004; c.collision_settings.use_self_collision=True; c.collision_settings.self_distance_min=.003; c.collision_settings.self_friction=6
FR=45; c.point_cache.frame_start=1; c.point_cache.frame_end=FR
import time; t0=time.time()
hid=[o for o in list(S.collection.all_objects) if o.name.startswith('mio_') and o!=sk]
for o in hid:
    for c0 in list(o.users_collection): c0.objects.unlink(o)
for fr in range(1,FR+1): S.frame_set(fr)
print('SIM',time.time()-t0)
sd=sk.modifiers.new('ss','SUBSURF'); sd.levels=1; sd.render_levels=1
dg=bpy.context.evaluated_depsgraph_get(); m2=bpy.data.meshes.new_from_object(sk.evaluated_get(dg)); sk.modifiers.clear(); sk.data=m2
for p in m2.polygons: p.use_smooth=True
for o in hid: S.collection.objects.link(o)

d=sk.modifiers.new('d','DECIMATE'); d.ratio=.8
bpy.context.view_layer.objects.active=sk; sk.select_set(True); bpy.ops.object.modifier_apply(modifier='d')
for p in sk.data.polygons: p.use_smooth=True
for o in list(bpy.data.objects):
    if o.name.split('.')[0] in ('th','sh','ft','pel','zab','Plane'): bpy.data.objects.remove(o)
# her hands lie on the cloth, not in it: how deep the deepest point of each form is under it
from mathutils.bvhtree import BVHTree
bv=BVHTree.FromPolygons([v.co for v in sk.data.vertices],[p.vertices for p in sk.data.polygons]); ha=bpy.data.objects['mio_hands']
for nm in ('lap','fist'):
    a=bpy.data.actions[nm]; R.animation_data.action=a
    if a.slots: R.animation_data.action_slot=a.slots[0]
    S.frame_set(int(a.frame_range[0])); ev=ha.evaluated_get(bpy.context.evaluated_depsgraph_get()); dz=[]
    for v in ev.data.vertices:
        q=ha.matrix_world@v.co; h=bv.ray_cast(Vector((q.x,q.y,.6)),Vector((0,0,-1)))
        if h[0]: dz.append(h[0].z-q.z)
    print('HANDS',nm,'deepest %.1f mm, share under %.2f'%(max(dz)*1000,sum(d>0 for d in dz)/len(dz)))
R.animation_data.action=lap
if lap.slots: R.animation_data.action_slot=lap.slots[0]
S.frame_set(int(lap.frame_range[0]))
# the old skirt and legs off (the sweater's hem kept, and the sleeves, which hang lower than it)
low=lambda q: q.z<.375 and not (q.y>-.62 and abs(q.x)>.075 and q.z>.32)
import numpy as np
me=body.data; im=[n.image for n in me.materials[0].node_tree.nodes if n.type=='TEX_IMAGE' and 'basecolor' in n.image.name.lower()] or [n.image for n in me.materials[0].node_tree.nodes if n.type=='TEX_IMAGE']
W,H=im[0].size; px=np.empty(W*H*4,np.float32); im[0].pixels.foreach_get(px); px=px.reshape(H,W,4)
cs=[]
for l in list(me.loops)[::7]:
    q=now[l.vertex_index]
    if .2<q.z<.36 and abs(q.x)<.16 and q.y>-.6 and not (abs(q.x)>.06 and q.z>.3): u,v=me.uv_layers.active.data[l.index].uv; cs.append(px[int(v%1*(H-1)),int(u%1*(W-1)),:3])
c0=np.median(np.array(cs),0); c1=np.where(c0<.04045,c0/12.92,((c0+.055)/1.055)**2.4); print('SKIRT colour',c0,len(cs))
bm=bmesh.new(); bm.from_mesh(me); bm.verts.ensure_lookup_table(); assert len(now)==len(bm.verts)
bmesh.ops.delete(bm,geom=[v for v in bm.verts if low(now[v.index])],context='VERTS'); bm.to_mesh(me)
m=bpy.data.materials.new('mio_skirt_wool'); m.use_nodes=True; b=m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value=(*[float(x) for x in c1],1); b.inputs['Roughness'].default_value=.92
m.use_backface_culling=False; sk.data.materials.clear(); sk.data.materials.append(m)
# held to the pelvis: its rest shape is the seated one carried back by the pelvis's turn
P=R.matrix_world@R.pose.bones['pelvis'].matrix; P0=R.matrix_world@R.data.bones['pelvis'].matrix_local
sk.data.transform(P0@P.inverted()@sk.matrix_world); sk.matrix_world.identity()
sk.vertex_groups.clear(); sk.vertex_groups.new(name='pelvis').add(list(range(len(sk.data.vertices))),1,'REPLACE')
ar=sk.modifiers.new('Armature','ARMATURE'); ar.object=R; sk.parent=R; sk.matrix_parent_inverse=R.matrix_world.inverted()
R.animation_data.action=None
for t in tr.values(): t.mute=False
bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', use_selection=False, export_apply=False, export_yup=True,
    export_image_format='AUTO', export_animations=True, export_animation_mode='NLA_TRACKS', export_skins=True,
    export_def_bones=False, export_optimize_animation_size=False, export_force_sampling=True)
print('OUT', OUT, len(sk.data.polygons))
