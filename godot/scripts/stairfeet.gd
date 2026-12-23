## Feet on the treads (2026-12-23, ユーザー「真琴の足が階段についてない」). The stair clips are someone else's stair: their stride is
## 36-47 cm a cycle, two of this house's treads are 46-50, and the body came down a straight line, so a foot was as often
## between two treads as on one. Here each foot has its treads (the left every other one, the right the ones between): it
## stands still in the middle of its tread while the body goes over it, then goes to the next but one. The legs reach by
## two bones; the hips come down when the lower foot is too far. The clip keeps the arms and the trunk.
extends SkeletonModifier3D
var rig: Node3D                 # the body as the way moves it
var stair := {}                 # {y0, run, n, z0, rise, sgn}: plan y of the first tread's edge at its foot (up) ...
var down := false
var w := 0.0
var want := 1.0
var lift := 0.0

# the house's two stairs (blender/house4.py stairs_up, stairs_down). c: the tread under a plan y (whole numbers = the
# treads' middles, going up)
const UP := {"y0": 2.6, "run": 3.0 / 13.0, "n": 13, "z": 0.0, "rise": 2.75 / 13.0, "top": 2.75, "off": 0.0}
const DOWN := {"y0": 2.6, "run": 3.0 / 12.0, "n": 12, "z": -2.45, "rise": 2.45 / 12.0, "top": 0.0, "off": 0.02}

func _c(py: float) -> float: return (py - float(stair.y0)) / float(stair.run) - 0.5
func _h(i: int) -> float:
	if stair == DOWN:   # its first tread is one step under the floor, its last is the cellar's floor
		if i < 1: return float(stair.z)
		if i >= int(stair.n): return 0.0
		return float(stair.z) + i * float(stair.rise) + 0.02
	if i < 0: return float(stair.z)
	return minf(float(stair.z) + (i + 1) * float(stair.rise), float(stair.top))

# a foot comes down so many treads before the body is over it, and leaves it so many after. Going down the foot is put down
# late (the body has come down most of a step by then, or the hips would have to sit to let it reach); going up it leaves early
var ON: float: get = _on
var OFF: float: get = _off
func _on() -> float: return -0.4 if down else -0.8
func _off() -> float: return 0.85 if down else 0.45

# where a foot of parity par is as the body is at q (treads travelled in the way's direction): [tread it stands on or left, 0..1 of the swing]
func _foot(q: float, par: int) -> Array:
	var j := int(floor((q - ON - par) / 2.0)) * 2 + par     # the last one it came down on
	var s := clampf((q - (j + OFF)) / (2.0 + ON - OFF), 0.0, 1.0)
	return [j, s]

func _process_modification():
	var sk := get_skeleton()
	var dt := get_process_delta_time()
	w = move_toward(w, want, dt * 4.0)
	if sk == null or rig == null or w <= 0.0: return
	var xf := sk.global_transform; var inv := xf.affine_inverse()
	var pl := sk.find_bone("pelvis")
	var g := rig.global_position
	var py := g.z + 6.3
	var dirp := -1.0 if down else 1.0
	var q := _c(py) * dirp
	var fwd := Vector3(0, 0, dirp)
	var ends := {}; var need := 0.0
	for sd in ["l", "r"]:
		var th := sk.find_bone("thigh_" + sd); var ca := sk.find_bone("calf_" + sd); var fo := sk.find_bone("foot_" + sd)
		if th < 0 or ca < 0 or fo < 0: return
		var f := _foot(q, 0 if sd == "l" else 1)
		var j: int = f[0]; var s: float = f[1]
		var c0 := j * int(dirp); var c1 := (j + 2) * int(dirp)
		var y0p: float = float(stair.y0) + (c0 + 0.5) * float(stair.run); var y1p: float = float(stair.y0) + (c1 + 0.5) * float(stair.run)
		var rest_h: float = sk.get_bone_global_rest(fo).origin.y * xf.basis.get_scale().y
		var clip: Vector3 = xf * sk.get_bone_global_pose(fo).origin
		var hs := smoothstep(0.0, 1.0, s)
		var vs := (s * s if down else 1.0 - (1.0 - s) * (1.0 - s))
		var z := lerpf(_h(c0), _h(c1), vs) + 0.07 * sin(PI * s) + rest_h
		var at := Vector3(clip.x, z, lerpf(y0p, y1p, hs) - 6.3) - fwd * 0.055   # the ankle is behind the middle of the foot
		ends[sd] = [th, ca, fo, clip.lerp(at, w), s]
		var hip: Vector3 = xf * sk.get_bone_global_pose(th).origin
		var len := (xf * sk.get_bone_global_rest(th).origin).distance_to(xf * sk.get_bone_global_rest(ca).origin) + (xf * sk.get_bone_global_rest(ca).origin).distance_to(xf * sk.get_bone_global_rest(fo).origin)
		var t: Vector3 = ends[sd][3]
		var hz := Vector2(t.x - hip.x, t.z - hip.z).length()
		var reach := sqrt(maxf(pow(len * 0.985, 2.0) - hz * hz, 0.01))
		need = maxf(need, (hip.y - t.y) - reach)
	lift = lerpf(lift, need, 1.0 - exp(-dt * 14.0))
	var pg := sk.get_bone_global_pose(pl)
	pg.origin += inv.basis * Vector3(0, -maxf(lift, need * 0.6), 0)
	sk.set_bone_global_pose(pl, pg)
	for sd in ends:
		var e: Array = ends[sd]
		var foot_b := sk.get_bone_global_pose(e[2]).basis.get_rotation_quaternion()
		_leg(sk, e[0], e[1], e[2], inv * (e[3] as Vector3), inv.basis * (fwd * 1.0 + Vector3(0, 0.15, 0)))
		# the sole flat on the tread while it stands; in the air as the clip has it, half
		var flat := sk.get_bone_global_rest(e[2]).basis.get_rotation_quaternion()
		var k: float = w * (1.0 - 0.5 * sin(PI * float(e[4])))
		var fg := sk.get_bone_global_pose(e[2])
		sk.set_bone_global_pose(e[2], Transform3D(Basis(foot_b.slerp(flat, k)) * Basis.from_scale(fg.basis.get_scale()), fg.origin))
		var ba := sk.find_bone("ball_" + sd)
		if ba >= 0: sk.set_bone_pose_rotation(ba, sk.get_bone_pose_rotation(ba).slerp(sk.get_bone_rest(ba).basis.get_rotation_quaternion(), k))

func _leg(sk: Skeleton3D, a: int, b: int, c: int, t: Vector3, knee: Vector3): bend(sk, a, b, c, t, knee)

static func bend(sk: Skeleton3D, a: int, b: int, c: int, t: Vector3, knee: Vector3):
	var A := sk.get_bone_global_pose(a); var B := sk.get_bone_global_pose(b); var C := sk.get_bone_global_pose(c)
	var l1 := A.origin.distance_to(B.origin); var l2 := B.origin.distance_to(C.origin)
	var n := t - A.origin; var d := clampf(n.length(), 0.1, (l1 + l2) * 0.999); n = n.normalized()
	var m := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var p := (knee - n * knee.dot(n)).normalized()
	var kn := A.origin + n * m + p * sqrt(maxf(l1 * l1 - m * m, 0.0))
	sk.set_bone_global_pose(a, Transform3D(Basis(Quaternion((B.origin - A.origin).normalized(), (kn - A.origin).normalized())) * A.basis, A.origin))
	B = sk.get_bone_global_pose(b); C = sk.get_bone_global_pose(c)
	sk.set_bone_global_pose(b, Transform3D(Basis(Quaternion((C.origin - B.origin).normalized(), (A.origin + n * d - B.origin).normalized())) * B.basis, B.origin))

# the phase (0..1) of a clip at which the left foot is furthest ahead: from its hip's, thigh's and shin's own tracks
static func ahead(ap: AnimationPlayer, clip: String, sk: Skeleton3D) -> float:
	var an := ap.get_animation(clip); var best := 0.0; var bz := -1e9
	var ids := {}
	for i in an.get_track_count():
		if an.track_get_type(i) != Animation.TYPE_ROTATION_3D: continue
		ids[String(an.track_get_path(i).get_concatenated_subnames())] = i
	for n in 40:
		var t := an.length * n / 40.0; var x := Transform3D()
		for b in ["pelvis", "thigh_l", "calf_l", "foot_l"]:
			var bi := sk.find_bone(b); var r := sk.get_bone_rest(bi)
			if b == "pelvis": r = sk.get_bone_global_rest(bi)
			if b != "pelvis" and ids.has(b): r.basis = Basis(an.rotation_track_interpolate(ids[b], t))
			x = x * r
		if x.origin.z > bz: bz = x.origin.z; best = n / 40.0
	return best
