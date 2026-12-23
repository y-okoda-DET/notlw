## Someone goes out by the front door, in one unbroken movement (2026-12-22、ユーザー「こっちを向いている状態からドアの方を振り向いて
## ドアを開けて出て行って扉を閉めるみたいな流れにしたい」). Before this (story.gd _front_open_by and a walk) the about-face was the walk's
## own swing of the yaw, half a second with no step in it; the door ran on its own clock beside a hand that let go of it; and
## outside it shut by itself.
## The door opens OUTWARD (its hinge on the left as she goes out: rest + a positive angle carries the leaf's end over the porch).
##   1 she turns where she stands, stepping (main.gd's turn clips), to the knob
##   2 the right hand takes the knob, a breath, the latch; a step, and the leaf goes out before her hand
##   3 pushed, it swings on by itself; she goes out past its inner face, the left hand on it as she passes
##   4 on the porch, clear of its sweep, she comes round to face the house; the right hand takes it
##   5 and she draws it to, following it in: the last of her is her face in the narrowing gap
extends Node
const Sound = preload("res://scripts/sound.gd")
const Z := -0.18                          # the genkan's floor and the porch's
const AT := [5.26, 0.70, Z]              # plan: where she stands to the door
const STEP := [5.34, 0.42, Z]            # the step with the push
const OUT := [[5.38, -0.20, Z], [5.36, -0.78, Z], [5.20, -1.20, Z]]   # out by the jamb's side, to where the leaf's end (1.08 m) passes clear of her
const SHUT := [5.36, -0.46, Z]           # where she stands when it is shut
const PUSH := 22.0
const WIDE := 74.0
const DRAWN := 54.0                       # the arm alone brings it so far; the rest she walks with it
var st: Node; var main: Node; var k := ""; var done := Callable()
var rig: Node3D; var ap: AnimationPlayer; var sk: Skeleton3D; var piv: Node3D
var rest := 0.0; var th := 0.0
var step := 0; var t := 0.0
var rh: Node; var lh: Node
var from := Vector3.ZERO
var said := false
var full := false     # the left hand is carrying something (Kiryu's camera at 2時)

func go(story: Node, who: String, cb: Callable):
	st = story; main = story.main; k = who; done = cb
	full = "kcam_arms" in story and story.kcam_arms.has("l")
	rig = main._rig_of(k); piv = main.door_pivot
	ap = main.S[k + "_node"].find_children("*", "AnimationPlayer", true, false)[0]
	sk = main.S[k + "_node"].find_children("*", "Skeleton3D", true, false)[0]
	rest = piv.rotation.y
	st._porch_light(rest)
	main.set_meta("door_by_hand", "door_front")
	var kn: Vector3 = _knob(true); var a: Vector3 = st.gp(AT[0], AT[1], Z)
	main.walk_to(k, [AT], func(): _to(1), atan2(kn.x - a.x - 0.12, kn.z - a.z))
	if "--doordbg" in OS.get_cmdline_user_args():
		for mi in piv.find_children("*", "MeshInstance3D", true, false):
			var b: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
			print("DOOROUT ", mi.name, " ", b.position + Vector3(4.8, 0, 6.3), " ", b.size)
		print("DOOROUT hinge ", piv.global_position + Vector3(4.8, 0, 6.3), " knob in ", _knob(true) + Vector3(4.8, 0, 6.3), " out ", _knob(false) + Vector3(4.8, 0, 6.3))

# the knob on the hall's side of the shut leaf, or the porch's; both turn with the leaf
var kl := {}
func _knob(inner: bool) -> Vector3:
	if not kl.has(inner):
		var best := Vector3.INF
		for mi in piv.find_children("*knob*", "MeshInstance3D", true, false):
			var c: Vector3 = ((mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()).get_center()
			if best == Vector3.INF or (c.z > best.z) == inner: best = c
		if best == Vector3.INF: best = st.gp(5.4, 0.05 if inner else -0.05, 0.85)
		kl[inner] = piv.global_transform.affine_inverse() * best
	return piv.global_transform * (kl[inner] as Vector3)

func _hand(side: String) -> Node:
	var rc: Node = load("res://scripts/reach.gd").new(); rc.side = side; rc.palm_up = true; rc.palm_dir = Vector3.DOWN; rc.palm_sign = -1.0; rc.close = 1.0; rc.pole = Vector3(0.35 if side == "r" else -0.35, -1.0, 0.2)
	sk.add_child(rc); return rc
# the wrist goes to a hand's length short of the knob
func _wrist(side: String, kn: Vector3) -> Vector3:
	var sh: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("upperarm_" + side)).origin
	var d := sh - kn; d.y = 0.0   # level with the knob: it is at her shoulder's height, and a wrist above it hung limp
	return kn + d.normalized() * 0.085 + Vector3(0, -0.02, 0)

func _to(s: int):
	step = s; t = 0.0
	match s:
		1: rh = _hand("r")
		2:
			from = rig.global_position
			Sound.one(st, "door_open", -4.0, st.gp(5.0, 0.0, 1.0))
			if ap.has_animation("walk/walk"): ap.play("walk/walk", 0.25, 0.7)
		3:
			main.walk_to(k, OUT, func(): _to(4), 0.0)
			lh = _hand("l")
		4: from = rig.global_position
		5:
			from = rig.global_position
			if ap.has_animation("walk/walk"): ap.play("walk/walk", 0.25, 0.75)

func _process(dt: float):
	if step == 0: return
	t += dt
	match step:
		1:
			rh.target = _wrist("r", _knob(true)); rh.w = smoothstep(0.0, 0.5, t)
			if t > 0.72: _to(2)
		2:
			th = PUSH * smoothstep(0.05, 0.6, t)
			rig.global_position = from.lerp(st.gp(STEP[0], STEP[1], Z), smoothstep(0.0, 0.6, t))
			rh.target = _wrist("r", _knob(true))
			if t > 0.55: _to(3)
		3:
			var a := clampf(t / 0.95, 0.0, 1.0)
			th = lerpf(PUSH, WIDE, 1.0 - (1.0 - a) * (1.0 - a))
			rh.target = _wrist("r", _knob(true)); rh.w = move_toward(rh.w, 0.0, dt / 0.35)
			var y: float = rig.global_position.z + 6.3
			lh.target = _wrist("l", _knob(true))
			lh.w = move_toward(lh.w, 1.0 if not full and y < 0.2 and y > -0.62 and _near("l", _knob(true)) else 0.0, dt / 0.3)
		4:
			lh.w = move_toward(lh.w, 0.0, dt / 0.3)
			rh.target = _wrist("r", _knob(false)); rh.w = smoothstep(0.0, 0.4, t)
			th = lerpf(WIDE, DRAWN, smoothstep(0.35, 0.95, t))
			if t > 0.8: _to(5)
		5:
			var u := smoothstep(0.0, 1.25, t)
			th = minf(th, DRAWN * (1.0 - u))
			rig.global_position = from.lerp(st.gp(SHUT[0], SHUT[1], Z), smoothstep(0.0, 1.15, t))
			rh.target = _wrist("r", _knob(false))
			if t > 1.25: _end(); return
	piv.rotation.y = rest + deg_to_rad(th)
	if main.S.has(k + "_col"): (main.S[k + "_col"] as Node3D).global_position = rig.global_position
	if "--doordbg" in OS.get_cmdline_user_args() and Engine.get_process_frames() % 3 == 0:
		print("DOOROUT s%d t%.2f th%.0f at %.2f,%.2f yaw%.0f rw%.2f lw%.2f gap%.2f reach r%.2f l%.2f" % [step, t, th, rig.global_position.x + 4.8, rig.global_position.z + 6.3, rad_to_deg(rig.global_rotation.y), rh.w if rh else 0.0, lh.w if lh else 0.0, _gap(), _far("r", _knob(step < 4)), _far("l", _knob(true))])

# how far a knob is past the arm's length
func _far(side: String, q: Vector3) -> float:
	var g := func(n: String) -> Vector3: return sk.global_transform * sk.get_bone_global_pose(sk.find_bone(n + side)).origin
	var sh: Vector3 = g.call("upperarm_"); var el: Vector3 = g.call("lowerarm_"); var ha: Vector3 = g.call("hand_")
	return q.distance_to(sh) - sh.distance_to(el) - el.distance_to(ha)
func _near(side: String, q: Vector3) -> bool: return _far(side, q) < 0.2   # (her fingers, and her shoulder goes with the arm)

# her middle to the leaf (check: she is 0.2 deep)
func _gap() -> float:
	var h := Vector2(piv.global_position.x, piv.global_position.z); var d := Vector2(cos(deg_to_rad(th)), -sin(deg_to_rad(th)))
	var p := Vector2(rig.global_position.x, rig.global_position.z) - h
	return p.distance_to(d * clampf(p.dot(d), 0.0, 1.08))

func _end():
	piv.rotation.y = rest; step = 0
	Sound.one(st, "door_close", -8.0, st.gp(5.0, 0.0, 1.0))
	if main.has_meta("door_by_hand"): main.remove_meta("door_by_hand")
	for h in [rh, lh]:
		if h: h.queue_free()
	done.call(); queue_free()
