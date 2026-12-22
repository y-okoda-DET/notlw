## 2026-12-22（ユーザー「中断した直しも修正の方向を再検討して、より良く直す」; docs/資料/中断した直しの見直し）: the zombie walk's clip
## throws a leg out behind her, high, and takes strides too long for how slowly she comes: a dancer, or an ape on all
## fours from the tape's height. The legs are led again from where the clip has the feet: a shorter step (STEP), the feet
## not lifted off the boards more than LIFT, the soles kept nearly flat. She drags herself. After upright.gd, before the
## arms. --nodrag: the clip's own legs
extends SkeletonModifier3D
const STEP := 0.55
const LIFT := 0.025
var host: Node = null          # fps.gd: on while host.nstate is walk or stand
var w := 0.0

func _process_modification():
	var sk := get_skeleton()
	if sk == null: return
	var on: bool = host != null and String(host.nstate) in ["walk", "stand", "grab"]
	w = move_toward(w, 1.0 if on else 0.0, get_process_delta_time() * 3.0)
	if w <= 0.001: return
	var pel := sk.find_bone("pelvis")
	if pel < 0: return
	var pz: float = sk.get_bone_global_pose(pel).origin.z
	for sd in ["_l", "_r"]:
		var th := sk.find_bone("thigh" + sd); var ca := sk.find_bone("calf" + sd); var fo := sk.find_bone("foot" + sd)
		if th < 0 or ca < 0 or fo < 0: continue
		var foot := sk.get_bone_global_pose(fo)
		var rest_f := sk.get_bone_global_rest(fo)
		var t := foot.origin
		t.z = pz + (t.z - pz) * STEP
		t.y = clampf(t.y, rest_f.origin.y, rest_f.origin.y + LIFT)
		t.x = lerpf(t.x, rest_f.origin.x, 0.4)
		t = foot.origin.lerp(t, w)
		var hp := sk.get_bone_global_pose(th).origin; var kn := sk.get_bone_global_pose(ca).origin
		var l1 := hp.distance_to(kn); var l2 := kn.distance_to(foot.origin)
		var n := t - hp; var d := clampf(n.length(), absf(l1 - l2) + 0.01, l1 + l2 - 0.004); n = n.normalized()
		var a := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
		var pole := (Vector3(0.12 if sd == "_l" else -0.12, 0.0, 1.0) - n * n.z).normalized()
		var knee := hp + n * a + pole * sqrt(maxf(l1 * l1 - a * a, 0.0))
		var g1 := sk.get_bone_global_pose(th)
		sk.set_bone_global_pose(th, Transform3D(Basis(Quaternion((kn - hp).normalized(), (knee - hp).normalized())) * g1.basis, g1.origin))
		var g2 := sk.get_bone_global_pose(ca)
		var fw := sk.get_bone_global_pose(fo).origin
		sk.set_bone_global_pose(ca, Transform3D(Basis(Quaternion((fw - g2.origin).normalized(), (hp + n * d - g2.origin).normalized())) * g2.basis, g2.origin))
		var g3 := sk.get_bone_global_pose(fo)
		var q := foot.basis.get_rotation_quaternion().slerp(rest_f.basis.get_rotation_quaternion(), 0.8 * w)
		sk.set_bone_global_pose(fo, Transform3D(Basis(q), g3.origin))
