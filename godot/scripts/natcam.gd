## 2026-12-22（中断した直しの見直し「去年の夏、夏希の手」）: seen from the yard she stood fifty seconds with one hand up before her face.
## Now what she does with the camera comes in three: she films the others, brings it down and laughs at the little screen,
## holds it out to Kiryu on the sofa beside her; then again. Over her stand, the hand itself by reach.gd (ch7.gd runs both).
extends SkeletonModifier3D
var arm: Node = null          # reach.gd, the hand with the camera
var side := "r"
var friend := Vector3.ZERO    # (world) the head of the one she shows it to
var cam: Node3D = null        # the little camcorder itself: kept level here, the lens where she points it
var doing := false
var low := false              # Yota at the window: it hangs at her chest, her eyes on him
var w := 0.0
var t := 0.0
var low_w := 0.0
var look_w := Vector2.ZERO    # x: down at the screen, y: to the friend
const FILM := 10.0
const LAUGH := 5.0
const SHOW := 5.5
var said := ""

func _turn(sk: Skeleton3D, n: String, axis_w: Vector3, deg: float):
	var i := sk.find_bone(n)
	if i < 0 or absf(deg) < 0.01: return
	var g := sk.get_bone_global_pose(i)
	sk.set_bone_global_pose(i, Transform3D(Basis((sk.global_basis.inverse() * axis_w).normalized(), deg_to_rad(deg)) * g.basis, g.origin))

func _process_modification():
	var sk := get_skeleton()
	if sk == null or arm == null: return
	var dt := get_process_delta_time()
	w = move_toward(w, 1.0 if doing else 0.0, dt * 1.5)
	if doing: t += dt
	var c := fmod(t + FILM * 0.6, FILM + LAUGH + SHOW)
	var part := "low" if low else "film" if c < FILM else ("laugh" if c < FILM + LAUGH else "show")
	if part != said and doing: said = part; print("STORY ch7 natsuki camera: ", part)
	look_w.x = move_toward(look_w.x, w if part == "laugh" else 0.0, dt * 1.3)
	look_w.y = move_toward(look_w.y, w if part == "show" else 0.0, dt * 1.1)
	low_w = move_toward(low_w, w if part == "low" else 0.0, dt * 2.6)
	var a := smoothstep(0.0, 1.0, look_w.x); var b := smoothstep(0.0, 1.0, look_w.y)
	var rig := sk.get_parent() as Node3D
	var f := rig.global_basis.z; f.y = 0.0; f = f.normalized()
	var left := Vector3.UP.cross(f)
	var chest := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("spine_03")).origin
	var to_f := friend - chest; to_f.y = 0.0
	var yaw := clampf(rad_to_deg(wrapf(atan2(to_f.x, to_f.z) - atan2(f.x, f.z), -PI, PI)), -75.0, 75.0)
	# the laugh: the shoulders in short shakes that come and go, the head tipping with them
	var ha := a * maxf(0.0, sin(t * 1.9)) * sin(t * 21.0)
	_turn(sk, "spine_01", Vector3.UP, yaw * 0.2 * b)
	_turn(sk, "spine_03", Vector3.UP, yaw * 0.25 * b)
	_turn(sk, "spine_03", left, 6.0 * a + 1.6 * ha + 5.0 * b)
	_turn(sk, "neck_01", Vector3.UP, yaw * 0.2 * b); _turn(sk, "head", Vector3.UP, yaw * 0.2 * b)
	_turn(sk, "neck_01", left, 12.0 * a + 4.0 * b); _turn(sk, "head", left, 14.0 * a + 1.2 * ha + 4.0 * b)
	# the camera: at the breast bone to look at it, held out at arm's length to show it
	var s := -1.0 if side == "l" else 1.0
	var at_screen := chest + f * 0.27 - left * (0.06 * s) + Vector3.UP * (-0.02 + 0.006 * ha)
	var dir := to_f.normalized()
	var at_show := chest + dir * 0.46 + Vector3.UP * -0.08
	var l := smoothstep(0.0, 1.0, low_w)
	var at_low := chest + f * 0.24 - left * (0.10 * s) + Vector3.UP * -0.14
	arm.target = (at_screen * a + at_show * b + at_low * l) / maxf(a + b + l, 0.001)
	arm.pole = Vector3(0, -1, 0) - left * (0.5 * s)
	arm.w = clampf(a + b + l, 0.0, 1.0)

func _process(_dt):
	if cam == null or not cam.visible: return
	var sk := get_skeleton(); var rig := sk.get_parent() as Node3D
	var h := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("hand_" + side)).origin
	var m := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("middle_01_" + side)).origin
	var f := rig.global_basis.z; f.y = 0.0; f = f.normalized()
	var to_f := friend - m; to_f.y = 0.0
	var d := (f + Vector3.DOWN * 0.12).slerp(-to_f.normalized() + Vector3.DOWN * 0.1, smoothstep(0.0, 1.0, look_w.y)).normalized()
	cam.global_transform = Transform3D(Basis.looking_at(d, Vector3.UP), h.lerp(m, 0.8) + Vector3.UP * 0.02)
