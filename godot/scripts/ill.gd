## Carbon monoxide in a body, without a word about it (2026-12-23, ユーザー、試作349「頭痛のはずの真琴の推理が整いすぎている。体の演技も
## 加えられたら嬉しいけど」). Laid over whatever the clip plays, as life.gd: the trunk stoops, the head is too heavy to carry, the
## knees give a little and catch, she sways as she stands, and now and then a step is missed. The hands go to what holds her up
## (reach.gd: a wall, the edge of the sink). Each value below is set by the scene and eases there; the feet stay where the clip
## has them (the hips come down, the legs are bent to the same ankles).
extends SkeletonModifier3D
const LEG := preload("res://scripts/stairfeet.gd")
var stoop := 0.0       # radians, the trunk forward from the hips
var heavy := 0.0       # radians, the head hanging
var sink_k := 0.0      # metres, the hips down (the knees)
var sway := 0.0        # 0..1 the standing unsteady
var roll := 0.0        # radians, leaning to her left (+) or right
var ask := 0.0         # radians, the head put to one side (she is asking, not telling). Set after set_all
var rate := 1.6        # how fast the values are reached
var c := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var trip := -1.0       # a missed step: 0..1, runs once
var t := 0.0

func set_all(a: float, b: float, d: float, s: float, r := 0.0, k := 1.6):
	stoop = a; heavy = b; sink_k = d; sway = s; roll = r; ask = 0.0; rate = k

func stumble(): trip = 0.0

func _turn(sk: Skeleton3D, n: String, b: Basis):
	var i := sk.find_bone(n)
	if i < 0: return
	var g := sk.get_bone_global_pose(i)
	sk.set_bone_global_pose(i, Transform3D(b * g.basis, g.origin))

func _process_modification():
	var sk := get_skeleton()
	if sk == null: return
	var dt := get_process_delta_time(); t += dt
	var want := [stoop, heavy, sink_k, sway, roll, ask]
	var most := 0.0
	for i in 6:
		c[i] = lerpf(c[i], want[i], 1.0 - exp(-dt * rate)); most = maxf(most, absf(c[i]))
	var tr := 0.0
	if trip >= 0.0:
		trip += dt / 1.15
		if trip >= 1.0: trip = -1.0
		else: tr = sin(PI * pow(trip, 0.45)) * (1.0 - trip * 0.3)   # down quick, up slowly
	if most < 0.002 and tr < 0.002: return
	var rig := sk.get_parent() as Node3D
	if rig == null or rig.global_basis.y.normalized().y < 0.8: return
	var inv := sk.global_basis.inverse()
	var up := (inv * Vector3.UP).normalized()
	var f := inv * rig.global_basis.z; f = (f - up * f.dot(up)).normalized()
	var left := up.cross(f).normalized()
	var unit := 1.0 / maxf(sk.global_basis.get_scale().y, 0.001)
	# two slow waves that never fall together: the balance lost and found, with a small quick catch at the end of each
	var s1: float = c[3] * (sin(t * 0.83) * 0.65 + sin(t * 1.37 + 1.0) * 0.35)
	var s2: float = c[3] * (sin(t * 0.61 + 2.0) * 0.6 + sin(t * 1.9) * 0.25)
	var drop: float = c[2] + tr * 0.085 + c[3] * 0.012 * maxf(0.0, sin(t * 0.61 + 2.0))
	var pl := sk.find_bone("pelvis")
	var legs := []
	for sd in ["l", "r"]:
		var a := sk.find_bone("thigh_" + sd); var b := sk.find_bone("calf_" + sd); var e := sk.find_bone("foot_" + sd)
		if a >= 0 and b >= 0 and e >= 0: legs.append([a, b, e, sk.get_bone_global_pose(e)])
	var pg := sk.get_bone_global_pose(pl)
	pg.origin += (-up * drop + left * s1 * 0.030 - f * c[0] * 0.09) * unit   # the hips go back as the trunk goes forward
	sk.set_bone_global_pose(pl, pg)
	for L in legs:
		var foot: Transform3D = L[3]
		LEG.bend(sk, L[0], L[1], L[2], foot.origin, f + left * 0.02)
		sk.set_bone_global_pose(L[2], Transform3D(foot.basis, sk.get_bone_global_pose(L[2]).origin))
	var st: float = c[0] + tr * 0.24 + s2 * 0.035
	for q in [["spine_01", 0.45], ["spine_02", 0.30], ["spine_03", 0.25]]:
		_turn(sk, q[0], Basis(left, st * float(q[1])) * Basis(f, (-c[4] - s1 * 0.05) * float(q[1])))
	_turn(sk, "neck_01", Basis(left, (c[1] + tr * 0.2 + s2 * 0.03) * 0.5))
	_turn(sk, "head", Basis(left, (c[1] + tr * 0.2) * 0.5) * Basis(f, -s1 * 0.06 - c[4] * 0.4 - c[5]))
