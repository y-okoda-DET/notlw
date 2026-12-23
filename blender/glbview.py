# import an exported character glb, go to a frame, render closeups. args: glb frame tx,ty,tz cx,cy,cz[;...] out
import bpy, sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); import paths as P   # all paths: paths.env
import lib
a=sys.argv[sys.argv.index('--')+1:]
glb,frame,T,cams,out=a[0],int(a[1]),tuple(map(float,a[2].split(','))),a[3],a[4]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=glb)
s=bpy.context.scene; s.frame_set(frame)
if os.environ.get('REST'):
    for o in bpy.data.objects:
        if o.type=='ARMATURE': o.data.pose_position='REST'
if os.environ.get('CENTER'):   # 2026-12-23: the cameras go round where the body really stands (its place in the glb changed since the numbers were written: half of the four views had it out of the picture)
    dg=bpy.context.evaluated_depsgraph_get(); xs=[]
    for o in bpy.data.objects:
        if o.type!='MESH' or not any(m.type=='ARMATURE' for m in o.modifiers): continue
        e=o.evaluated_get(dg); xs+=[e.matrix_world@v.co for v in e.to_mesh().vertices]
    if xs:
        lo=[min(v[i] for v in xs) for i in range(3)]; hi=[max(v[i] for v in xs) for i in range(3)]
        n=((lo[0]+hi[0])/2,(lo[1]+hi[1])/2,(lo[2]+hi[2])/2); d=[n[i]-T[i] for i in range(3)]
        T=n; cams=';'.join(','.join('%.3f'%(float(q)+d[i]) for i,q in enumerate(c.split(','))) for c in cams.split(';'))
w=bpy.data.worlds.new('w'); s.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[1].default_value=.7
s.view_settings.view_transform='Standard'; lib.area('key',(T[0]-1.5,T[1]-2,T[2]+1.5),T,250,k=5000,size=(2,2)); lib.area('fill',(T[0]+1.5,T[1]-1,T[2]),T,120,k=5000,size=(2,2)); lib.area('top',(T[0],T[1]+1.5,T[2]+2),T,120,k=5000,size=(2,2)); s.render.engine='CYCLES'
import os
if os.environ.get('CLAY'):
    cm=bpy.data.materials.new('clay'); cm.use_nodes=True
    for o in bpy.data.objects:
        if o.type=='MESH':
            for i in range(len(o.material_slots)): o.material_slots[i].material=cm
if os.environ.get('NONRM'):
    for m in bpy.data.materials:
        if m.use_nodes:
            for n in list(m.node_tree.nodes):
                if n.type=='NORMAL_MAP': m.node_tree.nodes.remove(n)
for i,c in enumerate(cams.split(';')):
    c=tuple(map(float,c.split(',')))
    lib.camera(c,T,lens=int(os.environ.get("LENS","60")))
    lib.render(f'{out}_{i}.png',samples=8,res=(500,500))
