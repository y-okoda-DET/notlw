## A body bent from the waist over whatever the clip is doing: yaw (round, to her left +), side (over to her left +), pitch (forward +),
## spread along the spine; the neck gives back part of the pitch, so the face stays up. As a SkeletonModifier3D (put before the
## reaches: they start from the shoulders as this leaves them). 2026-12-25（真琴がテープを貼る：ch3.gd、夏希が車から降りる：ch8.gd）
extends SkeletonModifier3D
var yaw := 0.0
var side := 0.0
var pitch := 0.0
func _process_modification():
	var sk := get_skeleton()
	if sk == null or absf(yaw) + absf(side) + absf(pitch) < 0.001: return
	var inv := sk.global_basis.inverse(); var up := (inv * Vector3.UP).normalized()
	var fw := (sk.get_parent() as Node3D).global_basis.z; fw.y = 0.0
	var fwd := (inv * fw.normalized()).normalized(); var right := fwd.cross(up).normalized()
	for q in [["spine_01", 0.35, 0.4], ["spine_02", 0.3, 0.35], ["spine_03", 0.35, 0.25], ["neck_01", 0.1, -0.4]]:
		var b := sk.find_bone(q[0])
		if b < 0: continue
		var p := sk.get_bone_global_pose(b)
		sk.set_bone_global_pose(b, Transform3D(Basis(up, yaw * q[1]) * Basis(fwd, -side * q[1]) * Basis(right, -pitch * q[2]) * p.basis, p.origin))
