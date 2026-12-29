## Feet on the porch's two steps (2026-12-29, ユーザー「32 夏希の歩き方がおかしい」). The way down from the porch is steep for its half metre,
## so the house-stairs clip came on and she went down it sitting. Here the level walk goes on, and each foot finds the
## ground under it: the deck, a step, the gravel. The body comes down with the feet.
extends SkeletonModifier3D
const SF := preload("res://scripts/stairfeet.gd")
var rig: Node3D
var ground: Callable            # (x, z in the world) -> the height there
var want := 1.0
var w := 0.0
var g := {}                     # side -> the ground under that foot, eased
var by := INF                   # the body's own height, eased

func _process_modification():
	var sk := get_skeleton(); var dt := get_process_delta_time()
	w = move_toward(w, want, dt * 3.5)
	if sk == null or rig == null or w <= 0.0 or not sk.is_inside_tree() or not rig.is_inside_tree(): return
	var xf := sk.global_transform; var inv := xf.affine_inverse(); var ry := rig.global_position.y
	var fwd := rig.global_basis.z.normalized()
	var at := {}; var mid := 0.0
	for sd in ["l", "r"]:
		var fo := sk.find_bone("foot_" + sd); var rest_h: float = sk.get_bone_global_rest(fo).origin.y * xf.basis.get_scale().y
		var p: Vector3 = xf * sk.get_bone_global_pose(fo).origin
		var h: float = -INF
		for k in [-0.03, 0.06, 0.14]: h = maxf(h, float(ground.call(p.x + fwd.x * k, p.z + fwd.z * k)))   # heel, ball, toe: never through an edge
		if absf(h - ry) > 0.7: h = ry
		if not g.has(sd): g[sd] = h
		var up := maxf(p.y - ry - rest_h, 0.0)       # how high the clip has it: in the air it moves on to the next height
		g[sd] = lerpf(g[sd], h, 1.0 - exp(-dt * (20.0 if h > float(g[sd]) else 5.0 + 90.0 * up)))
		at[sd] = Vector3(p.x, float(g[sd]) + rest_h + up, p.z); mid += float(g[sd]) * 0.5
	var low := minf(g.l, g.r)
	var b := lerpf(mid, low, 0.45)
	if by == INF: by = b
	by = lerpf(by, b, 1.0 - exp(-dt * 9.0))
	var pl := sk.find_bone("pelvis"); var pg := sk.get_bone_global_pose(pl)
	pg.origin += inv.basis * Vector3(0, (by - ry) * w, 0); sk.set_bone_global_pose(pl, pg)
	for sd in ["l", "r"]:
		var a := sk.find_bone("thigh_" + sd); var c := sk.find_bone("calf_" + sd); var fo := sk.find_bone("foot_" + sd)
		var fb := sk.get_bone_global_pose(fo).basis
		var now: Vector3 = xf * sk.get_bone_global_pose(fo).origin
		var to: Vector3 = (now - Vector3(0, (by - ry) * w, 0)).lerp(at[sd], w)
		SF.bend(sk, a, c, fo, inv * to, inv.basis * (fwd + Vector3(0, 0.12, 0)))
		sk.set_bone_global_pose(fo, Transform3D(fb, sk.get_bone_global_pose(fo).origin))   # the sole as the walk has it
