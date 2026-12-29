"""段階2: Tripo の小道具（車・シカの首・キツネ・キジ）を、家と外に置ける重さにする。
python3 tripo/prep_props.py [car,deer,...]
入力：$WORK/tripo/<名前>.glb（Tripo の書き出し。約200万三角形、4K の画像3枚）
出力：tripo/<名前>_prop.glb（三角形を TARGET まで減らし、色と法線の画像を SIZE に縮め、metallicRoughness は捨てる）
      $WORK/tripo/<名前>_views.png（正面・左・後ろ・右の4方向。頭が2つ、穴、つぶれがないかを見る）
寸法は Tripo の元のまま（底が0、高さ約1）。置くときの大きさは使う側（furnish.py など）で決める。"""
import os, sys, math
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'blender')); import paths as P
import bpy
from mathutils import Vector

TARGET = {'towel_bar': 14000, 'kitchen_sink': 24000, 'kitchen_counter': 10000, 'police_head': 14000, 'tripod_case': 8000, 'car': 60000, 'deer': 24000, 'fox': 20000, 'pheasant': 20000, 'kettle': 14000, 'vest': 20000, 'boots': 20000, 'zabuton': 6000, 'blanket': 10000, 'hide': 12000, 'hoodie': 12000, 'futon': 12000, 'sleepbag': 14000, 'sleepsack': 8000, 'projector': 14000, 'switch': 8000, 'fridge': 12000, 'vcr': 10000, 'police_body': 16000, 'police_car': 30000, 'cord_reel': 8000, 'woodstove': 12000, 'gasstove': 8000, 'chair': 6000, 'washer': 6000, 'makeupkit': 10000, 'bathtub': 8000, 'crt_tv': 12000, 'car_dash': 24000, 'car_seat': 14000, 'car_bench': 16000, 'amber_bottle': 5000, 'pat_box': 4000, 'fruit_jar': 6000, 'wristwatch': 6000, 'yunomi': 6000, 'teatin': 6000, 'washstand': 10000, 'lantern': 5000, 'bath_faucet': 8000}
SIZE = {'towel_bar': 1024, 'kitchen_sink': 2048, 'kitchen_counter': 1024, 'police_head': 1024, 'tripod_case': 1024, 'car': 2048, 'deer': 1024, 'fox': 1024, 'pheasant': 1024, 'kettle': 1024, 'vest': 1024, 'boots': 1024, 'zabuton': 512, 'blanket': 1024, 'hide': 1024, 'hoodie': 1024, 'futon': 1024, 'sleepbag': 1024, 'sleepsack': 1024, 'projector': 1024, 'switch': 512, 'fridge': 1024, 'vcr': 1024, 'police_body': 1024, 'police_car': 1024, 'cord_reel': 512, 'woodstove': 1024, 'gasstove': 1024, 'chair': 512, 'washer': 512, 'makeupkit': 1024, 'bathtub': 1024, 'crt_tv': 1024, 'car_dash': 2048, 'car_seat': 1024, 'car_bench': 1024, 'amber_bottle': 512, 'pat_box': 512, 'fruit_jar': 512, 'wristwatch': 512, 'yunomi': 1024, 'teatin': 1024, 'washstand': 1024, 'lantern': 512, 'bath_faucet': 512}
SRC = f'{P.WORK}/tripo'
CUT = {'fox': .066, 'projector': .12, 'police_head': .25}   # police_head: Tripo's white bust under the chin (the head goes on police_body's shoulders, 第6章)   # projector: the cable's end hanging under the body (the table has its own cable)
FRONT = {'switch': .025}   # the switch's own lever (in front of its face, model -Y) cut off: the game's lever moves (story.gd _changeover_lever)
FLAT = {'hide': .13}   # Tripo made the hide a slab (.16 of its length): pressed down to a skin's thickness   # the height of Tripo's base (the front paws stand at .07 on nothing)

def prep(n):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=f'{SRC}/{n}.glb')
    ms = [o for o in bpy.context.scene.objects if o.type == 'MESH']
    bpy.ops.object.select_all(action='DESELECT')
    for o in ms: o.select_set(True)
    bpy.context.view_layer.objects.active = ms[0]
    if len(ms) > 1: bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active
    for e in [e for e in bpy.context.scene.objects if e != o]: bpy.data.objects.remove(e)
    o.parent = None
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    if n in CUT:   # Tripo's own base, under the hind feet only: cut away (the user wants a board under the whole animal; it is built where it is placed)
        import bmesh
        bm = bmesh.new(); bm.from_mesh(o.data)
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.z < CUT[n]], context='VERTS')
        for v in bm.verts: v.co.z -= CUT[n]
        bm.to_mesh(o.data); bm.free()
    if n in FRONT:
        import bmesh
        bm = bmesh.new(); bm.from_mesh(o.data)
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.y < FRONT[n]], context='VERTS')
        bm.to_mesh(o.data); bm.free()
    if n in FLAT:   # its underside (pale leather) crossed the top once pressed flat and showed through in patches: dropped
        import bmesh
        bm = bmesh.new(); bm.from_mesh(o.data); bm.normal_update()
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.normal.z < 0], context='FACES')
        for v in bm.verts: v.co.z *= FLAT[n]
        bm.to_mesh(o.data); bm.free()
    t0 = sum(len(p.vertices) - 2 for p in o.data.polygons)
    md = o.modifiers.new('dec', 'DECIMATE'); md.ratio = min(1.0, TARGET[n] / max(1, t0))
    bpy.ops.object.modifier_apply(modifier='dec')
    t1 = sum(len(p.vertices) - 2 for p in o.data.polygons)
    for p in o.data.polygons: p.use_smooth = True
    o.name = f'prop_{n}'
    m = o.data.materials[0]; m.name = f'prop_{n}'
    nt = m.node_tree; bsdf = next(x for x in nt.nodes if x.type == 'BSDF_PRINCIPLED')
    # metallic/roughness from Tripo is noise on a stuffed animal or a white car's paint: fixed values instead
    for sock in ('Metallic', 'Roughness'):
        for l in list(bsdf.inputs[sock].links): nt.links.remove(l)
    bsdf.inputs['Metallic'].default_value = 0.0   # the kettle too: half-metal reads black in Godot without a probe
    bsdf.inputs['Roughness'].default_value = {'car': .45, 'kettle': .5, 'crt_tv': .55}.get(n, .8)
    for x in [x for x in nt.nodes if x.type == 'TEX_IMAGE']:
        if not x.outputs[0].links: nt.nodes.remove(x); continue
        img = x.image
        if img.size[0] > SIZE[n]: img.scale(SIZE[n], SIZE[n])
    for img in [i for i in bpy.data.images if i.users == 0]: bpy.data.images.remove(img)
    out = f'{P.TRIPO}/{n}_prop.glb'
    bpy.ops.export_scene.gltf(filepath=out, export_format='GLB', use_selection=False, export_image_format='JPEG',
                              export_jpeg_quality=88, export_apply=True)
    print('PROP', n, 'tris', t0, '->', t1, 'size', os.path.getsize(out) // 1024, 'KB', flush=True)
    return o

def views(n, o):
    s = bpy.context.scene; s.render.engine = 'CYCLES'; s.cycles.samples = 24; s.cycles.device = 'CPU'
    s.render.resolution_x = s.render.resolution_y = 420; s.view_settings.view_transform = 'Standard'
    w = bpy.data.worlds.new('w'); s.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[1].default_value = 1.0
    lo = Vector([min(v.co[i] for v in o.data.vertices) for i in range(3)]); hi = Vector([max(v.co[i] for v in o.data.vertices) for i in range(3)])
    c = (lo + hi) / 2; r = (hi - lo).length * .5
    cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); s.collection.objects.link(cam); s.camera = cam
    cam.data.type = 'ORTHO'; cam.data.ortho_scale = r * 2.1
    sun = bpy.data.objects.new('sun', bpy.data.lights.new('sun', 'SUN')); s.collection.objects.link(sun)
    sun.data.energy = 2.5; sun.rotation_euler = (math.radians(50), 0, math.radians(30))
    files = []
    # glTF: the model's front is +Y in Blender after import (glTF +Z); left = its left side, as the views were drawn
    for k, (lab, ang) in enumerate((('front', 0), ('left', 90), ('back', 180), ('right', 270))):
        a = math.radians(ang)
        d = Vector((math.sin(a), -math.cos(a), 0)) if False else Vector((-math.sin(a), -math.cos(a), 0))
        cam.location = c - d * r * 4 + Vector((0, 0, r * .25))
        cam.rotation_euler = (d * 1.0 + Vector((0, 0, -.06))).to_track_quat('-Z', 'Y').to_euler()
        f = f'{SRC}/{n}_{lab}.png'; s.render.filepath = f; bpy.ops.render.render(write_still=True); files.append(f)
    return files

if __name__ == '__main__':
    names = sys.argv[-1].split(',') if len(sys.argv) > 1 and not sys.argv[-1].endswith('.py') else list(TARGET)
    from PIL import Image
    for n in names:
        o = prep(n)
        fs = views(n, o)
        S = Image.new('RGB', (420 * 4, 420), (255, 255, 255))
        for i, f in enumerate(fs): S.paste(Image.open(f).convert('RGB'), (420 * i, 0))
        S.save(f'{SRC}/{n}_views.png')
    print('PROPS_DONE')
