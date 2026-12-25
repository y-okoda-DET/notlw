## 2026-12-26（ユーザー「夏希、首が詰まっているように見える」）: Natsuki's chin sat in her collar. Two things: her body has about 5 cm of
## neck to begin with, and the talk clips push the head forward and carry the shoulders high. Over the clip: the shoulders come
## part of the way down to rest, the neck part of the way back upright, and the head is set a little higher on it.
## And the skin of her throat printed in the same tone as the sweater, so what neck there was did not read: `shade` takes the light
## away under the chin, as the chin's own shadow would (the lamps on her cast none).
## A SkeletonModifier3D after the clip (as calm.gd). --longneck0: as it was (check only)
extends SkeletonModifier3D
var shade: OmniLight3D = null
var shade_e := 0.5
var k := 1.0          # 0: the clip as it is
var lift := 0.028     # m, along the neck
var drop := 12.0      # degrees, the shoulders below the clip's own (after half the way to rest)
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
	var r := sk.get_bone_rest(hb).origin
	sk.set_bone_pose_position(hb, r + r.normalized() * lift * k)
	var h := sk.get_bone_global_pose(hb)
	sk.set_bone_global_pose(hb, Transform3D(Basis(Vector3(1, 0, 0), deg_to_rad(-chin) * k) * h.basis, h.origin))
	if shade:
		var th := sk.get_bone_global_pose(nb).origin.lerp(sk.get_bone_global_pose(hb).origin, 0.45)
		shade.global_position = sk.global_transform * (th + Vector3(0, 0, 0.075))
		shade.light_energy = shade_e * k

func under_chin(mask: int):
	shade = OmniLight3D.new(); shade.light_negative = true; shade.light_color = Color(1, 1, 1); shade.omni_range = 0.12; shade.omni_attenuation = 0.8
	shade.shadow_enabled = false; shade.light_specular = 0.0; shade.light_cull_mask = mask; shade.light_bake_mode = Light3D.BAKE_DISABLED
	add_child(shade)
