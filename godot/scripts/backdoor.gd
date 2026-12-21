## 2026-12-22（ユーザー「中断した直しも修正の方向を再検討して、より良く直す」、23時の大河）: he leaned into the door with both hands and
## looked back over his shoulder for the whole hundred seconds: the skin of the neck wrung, one profile that never changed.
## Now he pushes with his face to the door until he speaks to her, swings round, and holds it shut with his back: he faces
## the hall and Mio, both palms on the wood behind him, and every knock comes through the door into his shoulders.
## A SkeletonModifier3D on his skeleton (scripts/door.gd starts it).
extends SkeletonModifier3D
var main: Node = null
var back := 0.0          # 0: pushing, 1: his back on the door
var bow := 0.0           # 0..1: when she has gone his head goes down
var look := Vector3.ZERO # (world) whom he looks at once he is round
var hit := 0.0           # the knock still going through him
var hit_v := 0.0
var t := 0.0
# (degrees) how much of the baked look over the shoulder is taken back while he pushes: he looks at the door, not at her
const UNTWIST := {"spine_01": -6.0, "spine_03": -12.0, "neck_01": -13.0, "head": -11.0}

func _turn(sk: Skeleton3D, n: String, axis_w: Vector3, deg: float):
	var i := sk.find_bone(n)
	if i < 0 or absf(deg) < 0.01: return
	var ax := (sk.global_basis.inverse() * axis_w).normalized()
	var g := sk.get_bone_global_pose(i)
	sk.set_bone_global_pose(i, Transform3D(Basis(ax, deg_to_rad(deg)) * g.basis, g.origin))

func _process_modification():
	var sk := get_skeleton()
	if sk == null: return
	var dt := get_process_delta_time()
	t += dt
	for n in UNTWIST: _turn(sk, n, Vector3.UP, float(UNTWIST[n]) * (1.0 - back))
	# the door's own shake drives it: a push between the shoulders, let go in a third of a second
	var j := 0.0
	if main and main.door_pivot and main.S.has("door_rest"): j = clampf(absf((main.door_pivot.position - main.S.door_rest).z) / 0.012, 0.0, 1.0)
	hit_v += (j * 60.0 - hit * 90.0 - hit_v * 11.0) * dt
	hit = clampf(hit + hit_v * dt, -0.4, 1.0)
	if back <= 0.01: return
	var rig := sk.get_parent() as Node3D
	var left := rig.global_basis.x; left.y = 0.0; left = left.normalized()
	var b := back
	_turn(sk, "spine_01", left, 5.0 * hit * b)
	_turn(sk, "spine_03", left, 6.0 * hit * b)
	_turn(sk, "neck_01", left, (-3.0 * hit + 9.0 * bow + 4.0) * b)      # (+4: the lean back is taken up in the neck, he looks level)
	# the head to her, no more than 30 degrees of it, and once in a while a look back toward the wood by his ear
	var hi := sk.find_bone("head")
	var hp := sk.global_transform * sk.get_bone_global_pose(hi).origin
	var d := look - hp
	var f := rig.global_basis.z
	var a := rad_to_deg(wrapf(atan2(d.x, d.z) - atan2(f.x, f.z), -PI, PI))
	var ear := smoothstep(0.55, 0.8, sin(t * 0.42 + 1.0)) * (1.0 - bow)
	var yaw := lerpf(clampf(a, -30.0, 30.0) * (1.0 - 0.6 * bow), -clampf(signf(a), -1.0, 1.0) * 24.0, ear)
	_turn(sk, "neck_01", Vector3.UP, yaw * 0.45 * b)
	_turn(sk, "head", Vector3.UP, yaw * 0.55 * b)
	_turn(sk, "head", left, (4.0 + 10.0 * bow - 4.0 * hit) * b)
