## 2026-12-26（ユーザー「夏希、首が詰まっているように見える」）: Natsuki's chin sat in her collar. Two things: her body has about 5 cm of
## neck to begin with, and the talk clips push the head forward and carry the shoulders high. Over the clip: the shoulders come
## part of the way down to rest, the neck part of the way back upright, and the head is set a little higher on it.
## And her throat printed in the same tone as the sweater, so what neck there was did not read: a decal on her own meshes
## darkens it under the chin, as the chin's shadow would (the lamps on her cast none), and takes the wet hair's sheen off it (ch8.gd
## gives that to the hair's surface, and half the neck is on it). (A negative light was tried: it lay on her mouth, or on the collar.)
## A SkeletonModifier3D after the clip (as calm.gd), put on her wherever she has the talk clips (main.gd _talk_anims). --longneck0: as it was (check only)
extends SkeletonModifier3D
var k := 1.0          # 0: the clip as it is
var lift := 0.017     # m, along the neck
var drop := 8.0       # degrees, the shoulders below the clip's own (after half the way to rest)
var chin := 8.0       # degrees up

func _process_modification():
	var sk := get_skeleton()
	if sk == null or k <= 0.0: return
	var nb := sk.find_bone("neck_01"); var hb := sk.find_bone("head")
	if nb < 0 or hb < 0: return
	for s in ["l", "r"]:
		var c := sk.find_bone("clavicle_" + s)
		if c < 0: continue
		sk.set_bone_pose_rotation(c, sk.get_bone_pose_rotation(c).slerp(sk.get_bone_rest(c).basis.get_rotation_quaternion(), 0.5 * k))
		var g := sk.get_bone_global_pose(c)
		sk.set_bone_global_pose(c, Transform3D(Basis(Vector3(0, 0, 1), deg_to_rad(-drop if s == "l" else drop) * k) * g.basis, g.origin))
	if "--longneck_old" in OS.get_cmdline_user_args():   # (check only) the head bone alone, 2.8 cm: the stretched face of 12-26
		var r := sk.get_bone_rest(hb).origin
		sk.set_bone_pose_position(hb, r + r.normalized() * 0.028 * k)
		sk.set_bone_global_pose(hb, Transform3D(Basis(Vector3(1, 0, 0), deg_to_rad(-chin) * k) * sk.get_bone_global_pose(hb).basis, sk.get_bone_global_pose(hb).origin)); return
	# the neck bone goes up and the head with it: her chin is weighted more than half to the neck bone, and with the head bone
	# alone raised her eyes went up and the chin stayed (the user, 12-26: 「顔、縦方向に引き伸ばされてしまってる」). The skin
	# lengthens at the root of the neck, by the collar
	var np := sk.get_bone_parent(nb)
	var up := sk.get_bone_global_pose(np).basis.orthonormalized().inverse() * (sk.get_bone_global_pose(hb).origin - sk.get_bone_global_pose(nb).origin).normalized()
	sk.set_bone_pose_position(nb, sk.get_bone_pose_position(nb) + up * lift * k)
	var h := sk.get_bone_global_pose(hb)
	sk.set_bone_global_pose(hb, Transform3D(Basis(Vector3(1, 0, 0), deg_to_rad(-chin) * k) * h.basis, h.origin))

const LAYER := 1 << 17   # her own meshes, for the shadow alone
const SHADE := Color(0.24, 0.15, 0.12)

static func put_on(inst: Node):
	if "--longneck0" in OS.get_cmdline_user_args(): return
	var sk: Skeleton3D = inst.find_children("*", "Skeleton3D", true, false)[0]
	if sk.has_node("longneck"): return
	var n = load("res://scripts/longneck.gd").new(); n.name = "longneck"; sk.add_child(n)
	var hb := sk.find_bone("neck_01")
	if hb < 0: return
	for gi in inst.find_children("natsuki_*", "MeshInstance3D", true, false): (gi as MeshInstance3D).layers |= LAYER
	var im := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for y in 32:   # from the jaw down to the collar, soft at every side (a hard edge cut a square out of the collar)
		for x in 32:
			var fx := (x + 0.5) / 16.0 - 1.0; var fy := (y + 0.5) / 32.0
			im.set_pixel(x, y, Color(SHADE, 0.88 * smoothstep(1.0, 0.72, absf(fx)) * smoothstep(0.0, 0.22, fy) * smoothstep(1.0, 0.6, fy)))
	var tx := ImageTexture.create_from_image(im)
	var og := Gradient.new(); og.colors = PackedColorArray([Color(1, 0.95, 0), Color(1, 0.95, 0)])
	var orm := GradientTexture2D.new(); orm.gradient = og; orm.width = 8; orm.height = 8
	var d := Decal.new(); d.name = "underchin"; d.texture_albedo = tx; d.texture_orm = orm; d.cull_mask = LAYER
	# (metres, from the neck bone at rest, front +z) the throat: its front edge stops behind the collar's and the chin's
	d.size = Vector3(0.13, 0.10, 0.10); d.upper_fade = 0.0001; d.lower_fade = 0.0001
	var ba := BoneAttachment3D.new(); ba.bone_name = "neck_01"; sk.add_child(ba); ba.add_child(d)
	var at := sk.get_bone_global_rest(hb).origin + Vector3(0, 0.008, -0.040)
	d.transform = sk.get_bone_global_rest(hb).affine_inverse() * Transform3D(Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN), at)   # it looks back at her from the front; its picture's top is up
