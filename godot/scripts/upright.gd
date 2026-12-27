## 2026-12-21（ユーザー、試作338「人間が人間らしい動きやかたちになっていない」; 第4章 3時半・第11章のテープ, natsuki 555-585:
## the zombie walk the user chose (試作321 #16「ゾンビっぽく見せたい」, export_zwalk.py) folds her trunk near 90 degrees over bent
## knees, one hand toward the wall: an ape, not a hurt woman). The dragged legs and the hanging arms stay; her trunk is
## brought up to a stoop of about TARGET degrees from upright, spread over the three spine bones, while she walks or stands
## in the hall. A SkeletonModifier3D after the clip (as calm.gd). --noupright: the clip as it is
extends SkeletonModifier3D
var host: Node = null          # fps.gd: on while host.nstate is walk or stand
var target_deg := 30.0
var w := 0.0
var ids := {}

func _b(sk: Skeleton3D, n: String) -> int:
	if not ids.has(n): ids[n] = sk.find_bone(n)
	return ids[n]

func _process_modification():
	var sk := get_skeleton()
	if sk == null: return
	var dt := get_process_delta_time()
	var want := 0.0
	if host != null and ("nstate" in host) and String(host.nstate) in ["walk", "stand", "grab"]: want = 1.0   # 2026-12-27: "grab" was not here: as she took the sleeve she folded over again, a black lump under Mio's eyes
	w = move_toward(w, want, dt * 1.5)
	if w <= 0.001: return
	var ip := _b(sk, "pelvis"); var inn := _b(sk, "neck_01")
	if ip < 0 or inn < 0: return
	var up := (sk.global_basis.inverse() * Vector3.UP).normalized()
	var v := sk.get_bone_global_pose(inn).origin - sk.get_bone_global_pose(ip).origin
	if v.length() < 0.05: return
	var lean := v.normalized().angle_to(up)
	var over := lean - deg_to_rad(20.0 if String(host.nstate) == "grab" else target_deg)
	if over <= 0.0: return
	var axis := v.cross(up)
	if axis.length() < 0.0001: return
	axis = axis.normalized()
	var e := w * w * (3.0 - 2.0 * w)
	for pr in [["spine_01", 0.4], ["spine_02", 0.3], ["spine_03", 0.3]]:
		var i := _b(sk, pr[0])
		if i < 0: continue
		var g := sk.get_bone_global_pose(i)
		sk.set_bone_global_pose(i, Transform3D(Basis(axis, over * float(pr[1]) * e) * g.basis, g.origin))
	# the arms hang as the clip has them in the room, not lifted with the trunk (試作338 up_new: raised over her head)
	for n in ["upperarm_l", "upperarm_r"]:
		var i := _b(sk, n)
		if i < 0: continue
		var g := sk.get_bone_global_pose(i)
		sk.set_bone_global_pose(i, Transform3D(Basis(axis, -over * e * 0.85) * g.basis, g.origin))
