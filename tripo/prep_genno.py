"""The user's Tripo 玄能 (2026-12-29) -> godot/props/genno.glb. First: npx -y @gltf-transform/cli@4.1.1 copy <in>.glb g.glb (meshopt)
  python3 tripo/prep_genno.py g.glb   (two steps: find the axes; then bring it to 32 cm, head 10.5 x 4 cm)"""
import sys,os
W=os.environ.get("WORK","/tmp"); SRC=os.path.abspath(sys.argv[1]); HERE=os.path.dirname(os.path.abspath(__file__))
import bpy,numpy as np,mathutils
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
o=[o for o in bpy.data.objects if o.type=='MESH'][0]
bpy.context.view_layer.objects.active=o; o.select_set(True)
bpy.ops.object.parent_clear(type='CLEAR_KEEP_TRANSFORM'); bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
m=o.modifiers.new('d','DECIMATE'); m.ratio=.24; bpy.ops.object.modifier_apply(modifier='d')
P=np.array([v.co for v in o.data.vertices])
# handle axis: from the narrow end's middle to the head's middle
c=P.mean(0); u=np.linalg.svd(P-c,full_matrices=False)[2][0]
t=(P-c)@u
if np.linalg.norm((P[t>np.percentile(t,90)]-P[t>np.percentile(t,90)].mean(0)),axis=1).mean()<np.linalg.norm((P[t<np.percentile(t,10)]-P[t<np.percentile(t,10)].mean(0)),axis=1).mean(): u=-u; t=-t
for _ in range(4):   # u through the handle's end and the head
    lo,hi=t.min(),t.max(); r=np.linalg.norm((P-c)-np.outer(t,u),axis=1)
    H=t>hi-.34*(hi-lo)/ .95; hc=(P[H].min(0)+P[H].max(0))/2; e=P[t<lo+.25*(hi-lo)].mean(0); u=(hc-e)/np.linalg.norm(hc-e); c=hc; t=(P-c)@u
prof=[(a,np.linalg.norm((P-c)-np.outer(t,u),axis=1)[(t>=a)&(t<a+.05)].max() if ((t>=a)&(t<a+.05)).any() else 0) for a in np.arange(t.min(),t.max(),.05)]
print('PROF',[(round(a,2),round(b,3)) for a,b in prof])
Hh=t>-.12; Q=(P[Hh]-c); Q=Q-np.outer(Q@u,u); h=np.linalg.svd(Q-Q.mean(0),full_matrices=False)[2][0]; s=np.cross(u,h)
x=(P-c)@s; z=(P-c)@h; hx=(P[Hh]-c)
print('head: across',x[Hh].min(),x[Hh].max(),'along',z[Hh].min(),z[Hh].max(),'up',t[Hh].min(),t[Hh].max(),'handle x',x[t<-.3].min(),x[t<-.3].max(),'z',z[t<-.3].min(),z[t<-.3].max())
np.savez(W+'/genno_a.npz',x=x,z=z,t=t)
bpy.ops.wm.save_as_mainfile(filepath=W+'/genno_a.blend')

import bpy,numpy as np
bpy.ops.wm.open_mainfile(filepath=W+'/genno_a.blend')
o=[o for o in bpy.data.objects if o.type=='MESH'][0]; d=np.load(W+'/genno_a.npz'); x,z,t=d['x'],d['z'],d['t']
w=np.clip((t+.155)/.05,0,1); w=w*w*(3-2*w)
sx=.18+(.15-.18)*w; sz=.18+(.214-.18)*w
y=np.where(t>-.12,.035+(t-.04)*.15,.035-.024+(t+.12)*.322)
zc=(z[t>-.12].min()+z[t>-.12].max())/2; hz=-.0368+.0525
X=(x-(x[t>-.12].min()+x[t>-.12].max())/2*w)*sx; Z=hz+(z-zc*w)*sz
# Godot (X,Y up,Z) -> Blender (X,-Z,Y); a mirrored frame would turn the faces inside out: checked by the volume's sign
co=np.stack([X,-Z,y],1)
me=o.data; me.vertices.foreach_set('co',co.astype('f').ravel()); me.update()
import bmesh
bm=bmesh.new(); bm.from_mesh(me); vol=bm.calc_volume(signed=True)
if vol<0: bmesh.ops.reverse_faces(bm,faces=bm.faces)
bm.to_mesh(me); print('VOL',vol,'min',co.min(0),'max',co.max(0),'faces',len(me.polygons))
for p in me.polygons: p.use_smooth=True
if me.has_custom_normals: 
    bpy.context.view_layer.objects.active=o; o.select_set(True); bpy.ops.mesh.customdata_custom_splitnormals_clear()
o.name='genno'
for i in list(bpy.data.images):
    if i.size[0]>1024: i.scale(1024,1024); i.pack()
    i.name={'C':'genno_color','N':'genno_normal','O':'genno_orm'}.get(i.name[0],i.name)
bpy.ops.export_scene.gltf(filepath=HERE+'/../godot/props/genno.glb',export_format='GLB',export_image_format='JPEG',export_jpeg_quality=88)
