## Someone goes out by the front door, in one unbroken movement (2026-12-22、ユーザー「こっちを向いている状態からドアの方を振り向いて
## ドアを開けて出て行って扉を閉めるみたいな流れにしたい」). Before this (story.gd _front_open_by and a walk) the about-face was the walk's
## own swing of the yaw, half a second with no step in it; the door ran on its own clock beside a hand that let go of it; and
## outside it shut by itself.
##   1 she turns where she stands, stepping (main.gd's turn clips), to the knob
##   2 the right hand takes the knob, a breath, the latch
##   3 the leaf comes to her: the hand stays on the knob (the arm follows the leaf), her feet step back out of its way
##   4 she goes out past the leaf's outer face; the left hand, on that side, takes the outer knob as she passes, and from there
##     the leaf goes only where that arm can hold it: it is she who draws it to
##   5 out on the porch she has come round to it, and pulls it shut
extends Node
const Sound = preload("res://scripts/sound.gd")
const Z := -0.18                          # the genkan's floor and the porch's
const AT := [5.22, 0.74, Z]              # plan: where she stands to the door
const BACK := [5.36, 1.02, Z]            # a step back, out of the leaf's sweep
const OUT := [[5.33, 0.62, Z], [5.30, 0.10, Z], [5.24, -0.36, Z]]   # out, close by the jamb: the leaf's outer knob at her left hand
const ROUND := -1.40                     # out there she comes round to her left, side on to the leaf, that hand still on it (yaw; west is -PI/2)
const WIDE := 62.0
var st: Node; var main: Node; var k := ""; var done := Callable()
var rig: Node3D; var ap: AnimationPlayer; var sk: Skeleton3D; var piv: Node3D
var rest := 0.0; var th := 0.0
var step := 0; var t := 0.0
var rh: Node; var lh: Node
var from := Vector3.ZERO
var said := false

func go(story: Node, who: String, cb: Callable):
	st = story; main = story.main; k = who; done = cb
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
	var rc: Node = load("res://scripts/reach.gd").new(); rc.side = side; rc.palm_up = true; rc.palm_dir = Vector3.DOWN; rc.close = 1.0; rc.pole = Vector3(0.35 if side == "r" else -0.35, -1.0, 0.2)
	sk.add_child(rc); return rc
# the wrist goes to a hand's length short of the knob
func _wrist(side: String, kn: Vector3) -> Vector3:
	var sh: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("upperarm_" + side)).origin
	return kn + (sh - kn).normalized() * 0.085 + Vector3(0, 0.015, 0)

func _to(s: int):
	step = s; t = 0.0
	match s:
		1: rh = _hand("r")
		2:
			from = rig.global_position
			Sound.one(st, "door_open", -4.0, st.gp(5.0, 0.0, 1.0))
			if ap.has_animation("walk/walk"): ap.play("walk/walk", 0.25, -0.62)
		3:
			main.walk_to(k, OUT, func(): _to(4), ROUND)
			lh = _hand("l")
		4: from = Vector3(th, 0, 0)

func _process(dt: float):
	if step == 0: return
	t += dt
	match step:
		1:
			rh.target = _wrist("r", _knob(true)); rh.w = smoothstep(0.0, 0.5, t)
			if t > 0.72: _to(2)
		2:
			th = WIDE * smoothstep(0.0, 1.75, t)
			var b: Vector3 = st.gp(BACK[0], BACK[1], Z)
			rig.global_position = from.lerp(b, smoothstep(0.05, 1.05, t))
			if t > 1.0 and not said:
				said = true
				if ap.has_animation(main.stand_of(k)): ap.play(main.stand_of(k), 0.3)
			_let_go(dt)
			if t > 1.45: _to(3)
		3:
			if th < WIDE and lh.w < 0.05: th = minf(th + 40.0 * dt, WIDE)
			_let_go(dt)
			var y: float = rig.global_position.z + 6.3
			lh.target = _wrist("l", _knob(false))
			if y < 0.88: lh.w = move_toward(lh.w, 1.0, dt / 0.3)
			if lh.w > 0.7:
				var lim := th
				while lim > 16.0 and not _holds(lim) and _clear(lim - 0.5): lim -= 0.5   # (never through her, and the last of it is for the pull)
				th = move_toward(th, lim, dt * 110.0)
		4:
			lh.target = _wrist("l", _knob(false))
			th = from.x * (1.0 - smoothstep(0.0, 0.9, t))
			if t > 0.92: _end(); return
	piv.rotation.y = rest + deg_to_rad(th)
	if main.S.has(k + "_col"): (main.S[k + "_col"] as Node3D).global_position = rig.global_position
	if "--doordbg" in OS.get_cmdline_user_args() and Engine.get_process_frames() % 4 == 0:
		print("DOOROUT s%d t%.2f th%.0f at %.2f,%.2f yaw%.0f rw%.2f lw%.2f holds%s" % [step, t, th, rig.global_position.x + 4.8, rig.global_position.z + 6.3, rad_to_deg(rig.global_rotation.y), rh.w if rh else 0.0, lh.w if lh else 0.0, _holds(th)])

func _let_go(dt: float):
	if rh == null: return
	rh.target = _wrist("r", _knob(true))
	if th > 50.0 or step == 3: rh.w = move_toward(rh.w, 0.0, dt / 0.4)

# is the leaf at a clear of her body?
func _clear(a: float) -> bool:
	var h := Vector2(piv.global_position.x, piv.global_position.z); var d := Vector2(cos(deg_to_rad(a)), sin(deg_to_rad(a)))
	var p := Vector2(rig.global_position.x, rig.global_position.z) - h
	var u := clampf(p.dot(d), 0.0, 1.08)
	return p.distance_to(d * u) > 0.27

# can the left arm still hold the outer knob with the leaf at a?
func _holds(a: float) -> bool:
	var keep := piv.rotation.y
	piv.rotation.y = rest + deg_to_rad(a)
	var q := _knob(false); piv.rotation.y = keep
	var g := func(n: String) -> Vector3: return sk.global_transform * sk.get_bone_global_pose(sk.find_bone(n)).origin
	var sh: Vector3 = g.call("upperarm_l"); var el: Vector3 = g.call("lowerarm_l"); var ha: Vector3 = g.call("hand_l")
	if "--doordbg" in OS.get_cmdline_user_args() and Engine.get_process_frames() % 24 == 0: print("DOOROUT arm %.2f at %.2f sh %s" % [sh.distance_to(el) + el.distance_to(ha), q.distance_to(sh), sh + Vector3(4.8, 0, 6.3)])
	return q.distance_to(sh) < sh.distance_to(el) + el.distance_to(ha) + 0.14   # (her fingers, and her shoulder goes back with the arm)

func _end():
	piv.rotation.y = rest; step = 0
	Sound.one(st, "door_close", -8.0, st.gp(5.0, 0.0, 1.0))
	if main.has_meta("door_by_hand"): main.remove_meta("door_by_hand")
	for h in [rh, lh]:
		if h: h.queue_free()
	done.call(); queue_free()
