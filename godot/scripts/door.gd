## 段階1の縦切り：第2章 23:00、扉の前の沈黙（docs/企画書.md「扉（第2章・23:00）」）。
## 夜の場面で、遊んでここまで来たとき（main.gd FROM_STORY）か --door のときだけ main.gd が作る。
##
## She is not asked to do anything. She stands in the hall, a few steps from the door Taiga is holding shut, and can
## look where she likes. Natsuki is on the other side. The transcript goes on as it did all evening, and where Mio
## should have said something it writes what the transcriber heard: （沈黙）, with the seconds counting up while the
## player stands there. W does not walk: the view leans half a step toward the door and comes back.
## When Natsuki has gone the interviewer's question comes back on a card, with the length of Mio's silences under it.
extends "res://scripts/story.gd"
const Sound = preload("res://scripts/sound.gd")

# 試作278（ユーザー点検2、2026-11-23）: she stood on the hall's axis 2.6 m from the door (Blender 0.12, 3.80), the walls
# running to it. Now by the west wall of the genkan step, 1.55 m from the door and 22° off the axis: the door and Taiga
# against it seen from the side, the hall behind her
const MIO_AT := [-0.38, 4.85]         # Blender x, y of her feet (plan 4.42, 1.45; at 1.2 Taiga filled half the frame)
const DOOR_AT := [0.20, 6.30, 1.45]
# [seconds after the card, who, words, how] | [t, "silence"] | [t, "note", words] | [t, "leave"] | [t, "end"]
# written in story/ch2_23.txt 【扉.流れ】 (the times, the words, who they are said to), read in _ready
var LINES := []
var LIF := []                  # 2026-11-20: a line's ［flag］ (the night's record), judged when its second comes; "" for none
# E while she looks at the door (試作33「扉、調べられるようにしたい」): she does not speak in the hall (the silence goes on
# counting); what comes is her answer months later, set apart at the top of the page. One look each, in this order
# (【扉.見る1】…: a second line is the one for after Natsuki has gone).
var DOOR_LOOKS := []
var looked := 0
var dlook := {}                # the answer being typed: {lb, text, typed}
var li := 0
const OFF_LEN := 11.3          # the silence after 「……澪は？」 to 「……わかった。」 (58.2 -> 69.5)
const OFF_WARP := 26.0         # the orange plate's buckle at its end, px at 1080
var off_t0 := -1.0             # when that silence began (-1: not in it)
var off_clock := 0.0
var long_next := false         # the next silence is the long one (「入れて」 was offered)
var silence := {}              # the open （沈黙） line: {lb, t0}
var silent_total := 0.0
var lean_tw: Tween
var end_card: Control
var ended := -1.0
var speaker := ""
var slip := Vector2.ZERO

func _ready():
	for e in B("扉.流れ"):
		LIF.append(String(e.get("if", "")))
		if e.has("do"): LINES.append([e.t, e.do])
		elif e.has("note"): LINES.append([e.t, "note", e.note])
		else: LINES.append([e.t, e.who, e.text, "testimony" if e.get("testimony", false) else {"澪": "to_mio", "扉": "to_door"}.get(e.get("to", ""), "")])
	# 試作282（ユーザー「このシーンで扉は選択できないようにする」）: the door is not looked at with E any more; only the lock
	# is reached for. 【扉.見る】 stays in the text, unread (--doorlooks brings it back for comparison)
	var n := 1
	while OS.get_cmdline_user_args().has("--doorlooks") and D.has("扉.見る%d" % n):
		var l: Array = D.lines("扉.見る%d" % n); DOOR_LOOKS.append(l[0] if l.size() == 1 else l); n += 1
	player = main.player
	font = Type.say()
	offscreen = ["ラジオ", "夏希"]   # behind the door
	u = get_viewport().get_visible_rect().size.y / 1080.0
	_page()
	_lookers()
	_night_cam()
	_end_card()
	call_deferred("_strike_walk")
	if not "--nodoorgap" in OS.get_cmdline_user_args(): call_deferred("_door_gap")
	# 試作281（ユーザー「細い窓越しに見える腕が変。いっそのこと、ここに夏希の手を映さなくてもいいかもね」）: behind the door she is only
	# her light on the slit and her knocking; her body is not drawn (the node stays, its visible is the story's "she has gone")
	if main.S.has("natsuki_node"):
		for gi in (main.S.natsuki_node as Node).find_children("*", "GeometryInstance3D", true, false): (gi as GeometryInstance3D).visible = false
	get_tree().create_timer(0.5).timeout.connect(func(): _face_light("taiga", 0.3, "kiryu"))   # 点検3: Kiryu holds his phone up to him: his face against the door
	_taiga_fill()
	if not "--taigapush" in OS.get_cmdline_user_args(): call_deferred("_taiga_ready")
	# 2026-11-28（ユーザー試作298 #21「桐生はこちらを向いているように」）: he stood behind the tripod with his back to her and spoke
	# to her over his shoulder. The camera runs on its own; he stands beside it turned to her
	if not "--kiryuback" in OS.get_cmdline_user_args(): get_tree().create_timer(0.3).timeout.connect(_kiryu_to_mio)
	player.global_position = Vector3(MIO_AT[0], 0.0, -MIO_AT[1])
	var to := g(DOOR_AT) - Vector3(MIO_AT[0], 1.52, -MIO_AT[1])
	player.yaw = atan2(-to.x, -to.z); player.pitch = deg_to_rad(-3.0)
	# 試作282（レビュー 5-5「一点透視の廊下」）: not square on to the door down the hall: it stands at the left third, the
	# hall's wall and the stair's side cut across the frame. The player turns to it as before
	player.yaw += deg_to_rad(-17.0)
	for a2 in OS.get_cmdline_user_args():
		if a2.begins_with("--storystate=door_"): call_deferred("_jump", float(a2.substr(18)))
		if a2.begins_with("--doorlook="):   # stills: the n-th look at the door (0..2), typed out
			looked = int(a2.substr(11)); call_deferred("_look_door"); get_tree().create_timer(0.2).timeout.connect(func(): dlook.typed = 999.0; _type(dlook.lb, String(dlook.text), 999))
		if a2.begins_with("--yawpitch="):   # stills only: turn Mio's head (degrees, added to the default)
			var yp := a2.substr(11).split(",")
			player.yaw += deg_to_rad(float(yp[0])); player.pitch = deg_to_rad(float(yp[1]))

# the small camera she put on the handrail at the start of the evening, still recording (第11章's tape is this)
func _night_cam():
	_fixed_cam()
	if PLACED.has("pos"):
		fixed_cam.global_transform = Transform3D(PLACED.basis, PLACED.pos)
	else:
		var ta := _target_angles()
		fixed_cam.global_transform = Transform3D(Basis.from_euler(Vector3(ta[1], ta[0], 0.0), EULER_ORDER_YXZ), g([TARGET_POS[0], TARGET_POS[1], _rail_z(TARGET_POS[1]) + 0.065]))
	(fixed_cam.get_node("rec") as OmniLight3D).light_energy = 0.6
	var dm := (fixed_cam.get_node("recdot") as MeshInstance3D).material_override as StandardMaterial3D
	dm.emission_energy_multiplier = 6.0

func _end_card():
	pass

# not a chapter's door but the exchange: the question, and under it, in the transcript's rows, what she answered.
# It cuts in over the hall, as the chapter cards do.
func _show_end():
	end_card = main.make_card(self, [["「扉を開けなかったのは、なぜですか？」", 64, 60, ""],
		[T("（沈黙・%s秒）") % num(int(round(silent_total))), 52, 0, "澪"]], Type.card(), false)
	page.visible = false

func _process(dt):
	if main.card.visible: return
	t_now += dt
	player.move_enabled = false
	main.story_talking = true
	if ended >= 0.0:
		ended += dt
		# ステップ D: the question stays up, and then the night goes on at 3:30 (第4章). 第3章 is not made yet.
		if ended > (8.0 if OS.get_cmdline_user_args().has("--demo") else 14.0) and not demo_on:
			demo_on = true
			if OS.get_cmdline_user_args().has("--demo"): print("DEMO door t=%.1f fails=%d" % [t_now, DEMO_FAILS])
			if ResourceLoader.exists("res://scripts/ch3.gd"): main.to_chapter("ch3")   # ステップ F: 第3章（夜中）
			elif ResourceLoader.exists("res://scripts/fps.gd"): main.to_chapter("ch4")
			elif OS.get_cmdline_user_args().has("--demo"): print("DEMO DONE t=%.1f fails=%d" % [t_now, DEMO_FAILS]); get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--demo"): _demo_door(dt)
	if not unlock_q.is_empty() or unlock_hold > 0.0:
		t_now -= dt   # 2026-11-20: the night stands while she is at the lock
		_unlock_tick(dt)
	while li < LINES.size() and t_now >= float(LINES[li][0]):
		if LIF[li] == "" or has_flag(LIF[li]): _event(LINES[li])
		li += 1
	# the door she is looking at, and her answer about it being typed
	var cam: Camera3D = player.get_node("Head/Camera")
	var at_door := (-cam.global_basis.z).angle_to(g(DOOR_AT) - cam.global_position) < deg_to_rad(13.0)
	note_lb.text = T("［扉］") if at_door and absf(cam.global_position.y - g(DOOR_AT).y) < 1.6 and looked < DOOR_LOOKS.size() else ""
	if _lock_open() and _lock_looked() and unlock_q.is_empty(): note_lb.text = T("［Ｅ　鍵］")
	if dlook.has("lb") and dlook.typed < String(dlook.text).length():
		dlook.typed = min(float(String(dlook.text).length()), dlook.typed + dt * 20.0)
		_type(dlook.lb, String(dlook.text), int(dlook.typed))
	# the words being typed
	if cur.has("text") and typed < String(cur.text).length():
		typed = min(float(String(cur.text).length()), typed + dt * (20.0 if cur.get("testimony", false) else 15.0))
		_type(cur_lb, String(cur.text), int(typed))
	main.talk_now = cur.get("who_key", "") if cur.has("text") and typed < String(cur.text).length() else ""
	# the silence, counted; and while it lasts the print's blue plate slips off register, a pixel every two seconds
	# (her memory of the hall does not hold together there), and snaps back when someone speaks
	var want := Vector2.ZERO
	if silence.has("lb") and is_instance_valid(silence.lb):
		var secs := t_now - float(silence.t0)
		(silence.lb as Label).text = sil(secs)
		want = Vector2(-0.85, 0.53) * min(secs * 0.55, 9.0)
	# 2026-12-26（ユーザー「23時の沈黙で、版がずれて画がゆがむ」）: in the long silence after 「……澪は？」 the orange plate goes on
	# leaving the blue (46 px at its end, as in the PV of 12-22) and from the fourth second it buckles. Saying 「入れて」, or
	# a hand on the lock, does not bring it back; Natsuki's 「……わかった。」 does, at once
	var warp := 0.0
	if off_t0 >= 0.0:
		var os := t_now - off_t0
		off_clock += dt
		want = Vector2(-0.85, 0.53) * maxf(minf(os * 0.55, 9.0), 46.0 * pow(clampf(os / OFF_LEN, 0.0, 1.0), 1.6))
		warp = OFF_WARP * smoothstep(3.6, OFF_LEN, os)
		slip = want
	else: slip = want if want.length() > slip.length() else slip.move_toward(want, dt * 40.0)
	if main.PRINT_V == 2 and main.riso:
		main.riso.set_shader_parameter("slip", slip)
		if off_t0 >= 0.0: main.riso.set_shader_parameter("bare", _bare_skin())
		main.riso.set_shader_parameter("warp", warp); main.riso.set_shader_parameter("warp_t", off_clock)
	_update_looks()
	if t_now >= TB_TURN: _taiga_back(t_now > TB_TURN + 1.5)
	if tb: tb.bow = move_toward(tb.bow, 1.0 if gap_left >= 0.0 and t_now > gap_left + 2.0 else 0.0, dt * 0.35)
	_gap_tick(dt)

# Taiga's head, hands and forearms in the frame, for the print (riso2.gdshader bare): uv, radius over the frame's height, 1 = in it
func _bare_skin() -> PackedVector4Array:
	var out := PackedVector4Array([Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO])
	if not main.S.has("taiga_node"): return out
	var sk: Skeleton3D = (main.S.taiga_node as Node).find_children("*", "Skeleton3D", true, false)[0]
	var cam := get_viewport().get_camera_3d(); var vp := get_viewport().get_visible_rect().size
	var i := 0
	for b in [["head", 0.24], ["hand_l", 0.24], ["hand_r", 0.24], ["lowerarm_l", 0.2], ["lowerarm_r", 0.2]]:   # (2026-12-26: his arms hang bare in the frame now)
		var bi := sk.find_bone(b[0])
		if bi >= 0:
			var at: Vector3 = sk.global_transform * sk.get_bone_global_pose(bi).origin
			if not cam.is_position_behind(at):
				var c := cam.unproject_position(at)
				out[i] = Vector4(c.x / vp.x, c.y / vp.y, cam.unproject_position(at + cam.global_basis.y * float(b[1])).distance_to(c) / vp.y, 1.0)
		i += 1
	return out

# ---------------------------------------------------------------- 2026-11-20 12時28分（ユーザー「もう一つの形にする」）: the lock
# Between 8 and 68 s she can go to the lock and turn it (once). Taiga throws his weight on the door as it gives and locks it
# again, his hand left on the lock. Her hands could move; her mouth could not: no line of hers. Kept as "tried".
var unlock_done := false
var unlock_q: Array = []
var unlock_hold := 0.0
func _lock_open() -> bool:
	return not unlock_done and t_now >= 8.0 and t_now <= 68.0 and ended < 0.0

func _lock_at() -> Vector3:
	var k := _front_knob(g(DOOR_AT))
	if k: return ((k as MeshInstance3D).global_transform * (k as MeshInstance3D).get_aabb()).get_center()
	return g([DOOR_AT[0] + 0.32, DOOR_AT[1], 1.0])

func _lock_looked() -> bool:
	var cam: Camera3D = player.get_node("Head/Camera")
	var to := _lock_at() - cam.global_position
	var a := (-cam.global_basis.z).angle_to(to)
	return a < deg_to_rad(9.0) and a < (-cam.global_basis.z).angle_to(g(DOOR_AT) - cam.global_position)

func _unlock():
	unlock_done = true; note_lb.text = ""
	_close_silence()
	unlock_q = B("扉.開ける")
	# 試作282（ユーザー「鍵を開けようとしたあと視点が変。鍵を開けるまでいかなくていい。開けようとしたら諌められる位の流れで」）:
	# she does not walk to it (the eye was carried into the door and Taiga's arm). Her weight goes toward the lock, her hand is
	# on it; Taiga stops her before it turns. The eye stays where it was
	if lean_tw and lean_tw.is_valid(): lean_tw.kill()
	lean_tw = create_tween()
	lean_tw.tween_property(player, "lean", 0.09, 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	lean_tw.tween_interval(1.6)
	lean_tw.tween_property(player, "lean", 0.0, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	unlock_hold = 0.5
	print("STORY door unlock t=%.1f" % t_now)

func _unlock_tick(dt: float):
	if cur.has("text") and typed < String(cur.text).length(): return
	unlock_hold -= dt
	if unlock_hold > 0.0 or unlock_q.is_empty(): return
	var e: Dictionary = unlock_q.pop_front()
	unlock_hold = 0.0
	if e.has("do"):
		match String(e.do):
			"touch":   # her fingers on the thumb-turn: it clicks against the latch, it does not turn
				Sound.one(self, "lock", -14.0, _lock_at())
				unlock_hold = 0.5
			"unlock":
				Sound.one(self, "lock", -4.0, _lock_at())
				var r0: float = main.S.get("door_rot", 0.0)
				var tw := create_tween()
				tw.tween_method(func(v: float): main.S["door_rot"] = v, r0, r0 + 0.16, 0.35).set_trans(Tween.TRANS_SINE).set_delay(0.3)
				main.set_meta("door_rot0", r0)
				Sound.one(self, "door_open", -6.0, g(DOOR_AT))
				unlock_hold = 0.7
			"taiga_lean":
				var r1: float = main.get_meta("door_rot0", 0.0)
				var tw2 := create_tween()
				tw2.tween_method(func(v: float): main.S["door_rot"] = v, float(main.S.get("door_rot", r1)), r1, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				Sound.one(self, "body_fall", -4.0, g(DOOR_AT)); Sound.one(self, "door_close", 0.0, g(DOOR_AT))
				get_tree().create_timer(0.5).timeout.connect(func(): Sound.one(self, "lock", -6.0, _lock_at()))
				unlock_hold = 0.9
			_: _flag_do(String(e.do))
		return
	if e.has("note"):
		_line_row("", e.note, 22, "note"); cur = {}
		unlock_hold = 1.4
		return
	cur = {"who": e.who, "text": _wrap_row(Tw(String(e.text))), "who_key": WHO_KEY.get(e.who, ""), "testimony": e.get("testimony", false)}
	typed = 0.0
	var r = _line_row(String(e.who), "", SAY_SIZE, "say")
	cur_lb = r[1]
	unlock_hold = 0.8 + String(e.text).length() * 0.05

# 2026-12-22: Taiga pushes with his face to the door; as he says 「開けんなよ」 he swings round and puts his back to it (backdoor.gd)
const BackDoor := preload("res://scripts/backdoor.gd")
const ReachB := preload("res://scripts/reach.gd")
const TB_TURN := 13.1                  # s: he starts round just before the words
const TB_AT := [0.15, 6.30 - 0.36]     # his heels (Blender x, y): a foot's length from the wood; the middle of the door (見直し2回目: at 0.24 the jamb cut his shoulder and arm in two)
const TB_LEAN := 8.0                   # degrees back onto it
var tb: BackDoor
var tb_done := false
var tb_hands: Array = []
var tb_push: Node = null

func _taiga_ready():
	var r: Node3D = main._rig_of("taiga") if main.S.has("taiga_node") else null
	if r == null: return
	main._talk_anims("taiga", main.S.taiga_node)
	var sk: Skeleton3D = r.find_children("*", "Skeleton3D", true, false)[0]
	tb = BackDoor.new(); tb.name = "backdoor"; tb.main = main; sk.add_child(tb)
	for s in ["l", "r"]:
		var h := ReachB.new(); h.name = "door_" + s; h.side = s; h.w = 0.0; sk.add_child(h); tb_hands.append(h)
	# 2027-01-02（ユーザー「3…をなおして」、人物の体の一覧 3）: his hands lay 17 cm under his shoulders, the wrists bent back by 120 degrees and the arms
	# straight. The palms at the height of his shoulders, the elbows bent; till he turns his back to it
	tb_push = load("res://scripts/handfix.gd").new(); tb_push.name = "push"; tb_push.kind = "door"; sk.add_child(tb_push)
	# and they were on the air, 14 cm short of the wood: he stands that much nearer, the palms on it (door_front's face, plan y 0.02)
	tb_push.wood = g([0.0, 6.28, 0.0]).z; r.global_position.z -= 0.12

func _taiga_back(now := false):
	if tb == null or tb_done: return
	tb_done = true
	var r: Node3D = main._rig_of("taiga")
	var ap: AnimationPlayer = main.S.taiga_node.find_children("*", "AnimationPlayer", true, false)[0]
	var at := g([TB_AT[0], TB_AT[1], 0.0]); at.y = r.global_position.y
	tb.look = player.global_position + Vector3(0, 1.5, 0)
	var yaw := atan2(tb.look.x - at.x, tb.look.z - at.z) * 0.45     # square to the door, a little of him toward her
	var goal := (Basis(Vector3.RIGHT, deg_to_rad(-TB_LEAN)) * Basis(Vector3.UP, yaw)).scaled(r.global_basis.get_scale())
	var arm0 := "--tarm0" in OS.get_cmdline_user_args()   # (check only: as it was)
	# 2026-12-26（ユーザー「大河の腕の人体構造的な不自然さ」）: 0.98 m was the height of his elbow; with the door behind it the elbow had
	# nowhere to go and folded the wrong way. The arms hang now, all but straight, the palms on the wood beside his thighs
	for i in 2:   # palms flat on the wood behind him, a hand's width out from the hips
		var h = tb_hands[i]
		h.target = g([TB_AT[0] + (0.33 if i == 0 else -0.33), 6.30 - 0.045, 0.98 if arm0 else 0.77])
		h.soft = 0.05; h.palm_up = true; h.palm_sign = -1.0; h.palm_dir = Vector3(0, 0, -1); h.flat_dir = Vector3(0.35 if i == 0 else -0.35, -1.0, 0.0)   # the fingers down and a little out
		h.pole = Vector3(0.5 if i == 0 else -0.5, -0.3, 0.8)
		if not arm0: h.pole = Vector3(1.0 if i == 0 else -1.0, 0.0, 0.2)   # out to the side (it was forward: an elbow bent the wrong way)
	ap.play("talk/idle", 0.0 if now else 0.8)
	if now:
		r.global_transform = Transform3D(goal, at); tb.back = 1.0
		if tb_push: tb_push.amount = 0.0
		for h in tb_hands: h.w = 1.0
		return
	var from := r.global_transform; var q0 := from.basis.get_rotation_quaternion(); var sc := from.basis.get_scale()
	var y0 := q0.get_euler(EULER_ORDER_YXZ); var y1 := goal.get_rotation_quaternion().get_euler(EULER_ORDER_YXZ)
	var dy := wrapf(y1.y - y0.y, -PI, PI)
	var tw := create_tween()
	tw.tween_method(func(k: float):
		# upright through the middle of the turn, then he drops back onto the door
		var e := Vector3(lerpf(y0.x, 0.0, smoothstep(0.0, 0.45, k)) + y1.x * smoothstep(0.6, 1.0, k), y0.y + dy * smoothstep(0.05, 0.85, k), 0.0)
		r.global_transform = Transform3D(Basis.from_euler(e, EULER_ORDER_YXZ).scaled(sc), from.origin.lerp(at, smoothstep(0.1, 1.0, k)))
		tb.back = smoothstep(0.1, 0.9, k)
		if tb_push: tb_push.amount = 1.0 - smoothstep(0.02, 0.35, k)
		for h in tb_hands: h.w = smoothstep(0.6, 1.0, k), 0.0, 1.0, 1.5)
	tw.tween_callback(func(): Sound.one(self, "body_fall", -14.0, g(DOOR_AT)))

func _event(e: Array):
	if e.size() == 2 and _flag_do(String(e[1])): return
	_finish_line()
	if OS.get_cmdline_user_args().has("--demo"): print("SAY %.1f " % float(e[0]), "：".join(e.slice(1, 3)) if e.size() > 2 else "＞" + String(e[1]))
	match e[1]:
		"silence":
			_close_silence()
			var r = _line_row("澪", "（沈黙）")
			silence = {"lb": r[1], "t0": t_now}
			cur = {}
			if long_next and not "--slip9" in OS.get_cmdline_user_args(): off_t0 = t_now   # (--slip9: check only, as it was)
			long_next = false
		"note":
			_close_silence()
			_line_row("", e[2], 22, "note"); cur = {}
		"struck":
			# 試作282（レビュー 5-2、ユーザー OK 2026-11-25）: 「……澪は？」のあと、言えたはずの「入れて」が一度だけ出る。
			# 選べない。書き起こしの二重線が引かれてから、（沈黙）が数え始める（21時「聞くよ」と同じ、手で引く線）
			_close_silence()
			var rs = _line_row("澪", T("入れて"), SAY_SIZE, "say")
			var lb: Label = rs[1]
			lb.text = T("入れて")
			var st := Strike.new(); st.u = u; st.anim = 0.7
			st.w = font.get_string_size(lb.text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(SAY_SIZE * u)).x
			st.size = Vector2(st.w, font.get_height(int(SAY_SIZE * u))); st.mouse_filter = Control.MOUSE_FILTER_IGNORE
			lb.add_child(st)
			cur = {}
		"offer":
			# 2026-12-05（決定事項、レビュー②）: 「入れて」 comes as a choice of hers, one line in the choosing hand, for nine
			# seconds. Not chosen, it goes and leaves nothing: the silence goes on counting under where it was
			_close_silence()
			var ro = _line_row("", T("入れて"), SAY_SIZE, "choose")
			(ro[0] as Control).modulate.a = 1.0
			(ro[1] as Label).add_theme_color_override("font_color", paper)
			offer = {"row": ro[0], "t0": t_now}; long_next = true
		"offer_end":
			if offer.has("row") and is_instance_valid(offer.row):
				var tw := create_tween(); tw.tween_property(offer.row, "modulate:a", 0.0, 0.6); tw.tween_callback((offer.row as Node).queue_free)
			offer = {}
		"leave":
			gap_left = t_now
			# she goes: the knocking stops, the door settles, her light leaves the glass
			main.S.erase("knocks")
			if main.door_pivot: main.door_pivot.position = main.S.door_rest; main.door_pivot.rotation.y = main.S.door_rot
			if main.lights.has("blue"): main.lights.blue.light_energy = 1.4
			if main.S.has("natsuki_node"): main.S.natsuki_node.visible = false
		"end":
			_close_silence()
			ended = 0.0
			_show_end()
		_:
			_close_silence()
			if off_t0 >= 0.0 and e[1] == "夏希": off_t0 = -1.0; slip = Vector2.ZERO
			cur = {"who": e[1], "text": _wrap_row(Tw(e[2])), "who_key": WHO_KEY.get(e[1], ""), "testimony": e.size() > 3 and e[3] == "testimony"}
			typed = 0.0
			var r = _line_row(e[1], "", SAY_SIZE, "testimony" if cur.testimony else "say")
			cur_lb = r[1]
			speaker = cur.who_key
			if e.size() > 3 and e[3] in ["to_mio", "to_door"]: S_look = [cur.who_key, e[3]]
			print("STORY door t=%.1f %s" % [t_now, e[1]])

var S_look := ["", ""]

var offer := {}               # (レビュー②) 「入れて」 on offer: {row, t0}
var let_in_said := false
# she says it: written in the transcript as hers, and a beat later the transcriber's line through it (as she remembers it,
# it was never said). Taiga's hand stays on the door; the silence counts again from here
func _say_let_in():
	if not offer.has("row"): return
	if is_instance_valid(offer.row): (offer.row as Node).queue_free()
	offer = {}; let_in_said = true
	set_flag("said_let_in", true)
	print("STORY door let_in t=%.1f" % t_now)
	_close_silence()
	var rs = _line_row("澪", T("入れて"), SAY_SIZE, "say")
	var lb: Label = rs[1]
	lb.text = T("入れて")
	cur = {}
	get_tree().create_timer(1.6).timeout.connect(func():
		if not is_instance_valid(lb): return
		var st := Strike.new(); st.u = u; st.anim = 0.7
		st.w = font.get_string_size(lb.text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(SAY_SIZE * u)).x
		st.size = Vector2(st.w, font.get_height(int(SAY_SIZE * u))); st.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lb.add_child(st)
		get_tree().create_timer(1.0).timeout.connect(func():
			if ended >= 0.0 or silence.has("lb"): return
			var r = _line_row("澪", "（沈黙）")
			silence = {"lb": r[1], "t0": t_now}))

func _close_silence():
	if silence.has("lb"):
		var secs := t_now - float(silence.t0)
		silent_total += secs
		if is_instance_valid(silence.lb): (silence.lb as Label).text = sil(secs)
	silence = {}

# Kiryu turns to her when he says it to her, to the door when he says it through the door; the rest keep to their loops
func _update_looks():
	var eye: Vector3 = (player.get_node("Head/Camera") as Camera3D).global_position
	for k in looks:
		var lm: Look = looks[k]
		var on: bool = (S_look[0] == k) and cur.has("text") and cur.get("who_key", "") == k
		lm.want = 1.0 if on else 0.0
		lm.target = g(DOOR_AT) if S_look[1] == "to_door" else eye

func _unhandled_input(e):
	if main.card.visible or ended >= 0.0: return
	var press: bool = (e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_E) or (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED)
	if press and offer.has("row"): _say_let_in(); return   # (レビュー②) while it is on offer, Ｅ／click says it
	if press and _lock_open() and _lock_looked() and unlock_q.is_empty(): _unlock(); return
	if press and note_lb.text != "" and unlock_q.is_empty(): _look_door(); return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_W, KEY_UP]:
		# the step she does not take: the weight goes forward and comes back
		if lean_tw and lean_tw.is_valid(): lean_tw.kill()
		lean_tw = create_tween()
		lean_tw.tween_property(player, "lean", 0.07, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		lean_tw.tween_property(player, "lean", 0.0, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

# check stills: start the scene at t seconds (the lines before it already on the page)
func _jump(t: float):
	while li < LINES.size() and float(LINES[li][0]) <= t:
		t_now = float(LINES[li][0]); _event(LINES[li]); li += 1
		if cur.has("text"): typed = String(cur.text).length(); _type(cur_lb, String(cur.text), int(typed))
	t_now = t

# the unattended playthrough: she turns to the door three times and looks (E), as a player who tries the door would
const DEMO_LOOKS := [20.0, 60.0, 80.0]
func _demo_door(dt: float):
	if "--letin" in OS.get_cmdline_user_args() and offer.has("row") and t_now > 59.5: _say_let_in()   # (the check of the other way: she says it)
	if "--doortry" in OS.get_cmdline_user_args() and not unlock_done and t_now > 36.0:   # (the check of the other way: she goes to the lock)
		var cam0: Camera3D = player.get_node("Head/Camera")
		var to0 := _lock_at() - cam0.global_position
		var k0 := 1.0 - exp(-dt * 5.0)
		player.yaw = lerp_angle(player.yaw, atan2(-to0.x, -to0.z), k0)
		player.pitch = lerp(player.pitch, asin(clamp(to0.normalized().y, -1.0, 1.0)), k0)
		if _lock_looked(): _unlock()
		elif t_now > 46.0: DEMO_FAILS += 1; print("DEMO FAIL door: cannot look at the lock t=%.1f" % t_now); unlock_done = true
		return
	if looked >= DEMO_LOOKS.size() or looked >= DOOR_LOOKS.size() or t_now < DEMO_LOOKS[looked]: return
	var cam: Camera3D = player.get_node("Head/Camera")
	var to := g(DOOR_AT) - cam.global_position
	var k := 1.0 - exp(-dt * 4.0)
	player.yaw = lerp_angle(player.yaw, atan2(-to.x, -to.z), k)
	player.pitch = lerp(player.pitch, asin(clamp(to.normalized().y, -1.0, 1.0)), k)
	if (-cam.global_basis.z).angle_to(to) < deg_to_rad(6.0): _look_door()
	elif t_now > DEMO_LOOKS[looked] + 6.0: DEMO_FAILS += 1; print("DEMO FAIL door: cannot look at the door  t=%.1f" % t_now); looked += 1

func _look_door():
	var l = DOOR_LOOKS[looked]
	var text: String = l if l is String else String(l[1] if main.S.has("natsuki_node") and not main.S.natsuki_node.visible else l[0])
	looked += 1
	if OS.get_cmdline_user_args().has("--demo"): print("SAY 澪＊：", text)
	text = _wrap_row(Tw(text))
	var r = _line_row("澪", "", SAY_SIZE, "testimony")
	dlook = {"lb": r[1], "text": text, "typed": 0.0}
	# she leans to it, as with W
	if lean_tw and lean_tw.is_valid(): lean_tw.kill()
	lean_tw = create_tween()
	lean_tw.tween_property(player, "lean", 0.05, 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	lean_tw.tween_property(player, "lean", 0.0, 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	print("STORY door look %d t=%.1f" % [looked, t_now])


# the keys along the top: walking is there, struck through like the words she did not say
func _strike_walk():
	var f: Label = main.foot
	if f == null: return
	var fs := int(19 * u)
	var st := Strike.new(); st.u = u; st.col = Color(main.CARD_INK.r, main.CARD_INK.g, main.CARD_INK.b, 0.9)
	st.w = font.get_string_size(T("ＷＡＳＤ 歩く"), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	st.size = Vector2(st.w, font.get_height(fs)); st.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f.add_child(st)

func _kiryu_to_mio():
	var r: Node3D = main._rig_of("kiryu")
	if r == null: return
	# 2026-12-20（ユーザー試作333「桐生ももう少しカメラから離れて」）: a step (35 cm) away from the tripod's column, on the level
	var ax: Vector3 = main.b2g([-0.45, 4.70, 0.0])
	var off := r.global_position - ax; off.y = 0.0
	if off.length() > 0.01 and off.length() < 1.2: r.global_position += off.normalized() * 0.35
	var d: Vector3 = player.global_position - r.global_position
	if Vector2(d.x, d.z).length() < 0.2: return
	var yaw := atan2(d.x, d.z)
	var tw := create_tween(); tw.tween_property(r, "rotation:y", r.rotation.y + wrapf(yaw - r.rotation.y, -PI, PI), 0.9).set_trans(Tween.TRANS_SINE)

# ---------------------------------------------------------------- 2026-12-10（レビューで採った件「23時の扉の約100秒」）
# The camera does not move; only the light in the gap under the door changes. Outside, her phone and the night lie
# along the floor of the porch, and a band of it comes in under the door onto the genkan. Each time she moves in front
# of the door the band breaks and comes back; whoever looks down at the foot of the door sees her two feet as shadows
# in it. When she has gone the band is whole.
const GAP_SH := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 col = vec3(0.62, 0.72, 1.0);
uniform float level = 1.0;
uniform float cut = 0.0;       // 0 whole, 1 the gap dark (she is right against it)
uniform vec2 feet = vec2(0.42, 0.58);
uniform float fw = 0.075;      // a foot's width, as a part of the door's width
uniform float feet_a = 1.0;    // 0 when she has gone
varying vec2 uvv;
void vertex() { uvv = UV; }
void fragment() {
	float x = uvv.x, y = uvv.y;                      // x along the door, y away from it (0 at the door)
	float band = exp(-y * 5.5) * smoothstep(0.0, 0.06, x) * smoothstep(1.0, 0.94, x);
	float sp = fw * (1.0 + y * 2.2);                  // the shadows widen as they come in
	float s1 = 1.0 - smoothstep(sp * 0.7, sp, abs(x - feet.x));
	float s2 = 1.0 - smoothstep(sp * 0.7, sp, abs(x - feet.y));
	float sh = clamp(s1 + s2, 0.0, 1.0) * feet_a * (1.0 - smoothstep(0.35, 0.7, y));
	ALBEDO = col * band * level * (1.0 - cut) * (1.0 - 0.92 * sh);
	ALPHA = 1.0;
}
"""
var gap_mat: ShaderMaterial
var gap_left := -1.0
var gap_cut := 0.0
var gap_feet := Vector2(0.42, 0.58)
var gap_next := 6.0           # when she next moves
var gap_move := {}            # {t0, from, to, dur}
var gap_rng := RandomNumberGenerator.new()

func _door_gap():
	if main.door_pivot == null: return
	var box := AABB(); var first := true
	for mi in main.door_pivot.find_children("*", "MeshInstance3D", true, false):
		if not (mi as MeshInstance3D).visible: continue
		var b: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
		if b.size.y < 1.2: continue   # the leaf, not the knob or the slit glass
		box = b if first else box.merge(b); first = false
	if first: return
	var along: Vector3 = Vector3.RIGHT if box.size.x >= box.size.z else Vector3.BACK
	var width: float = max(box.size.x, box.size.z)
	var c: Vector3 = box.get_center()
	var inward: Vector3 = (player as Node3D).global_position - c; inward.y = 0.0
	inward = (inward - along * inward.dot(along)).normalized()
	var face: Vector3 = c + inward * (min(box.size.x, box.size.z) * 0.5 + 0.004)
	# the floor on this side of the door
	var y0: float = box.position.y
	var q := PhysicsRayQueryParameters3D.create(face + inward * 0.2 + Vector3.UP * 0.6, face + inward * 0.2 + Vector3.DOWN * 2.0)
	q.exclude = [player.get_rid()] if player is CollisionObject3D else []
	var hit: Dictionary = player.get_world_3d().direct_space_state.intersect_ray(q)
	if hit: y0 = (hit.position as Vector3).y
	var depth := 0.9
	var m := MeshInstance3D.new()
	var pm := PlaneMesh.new(); pm.size = Vector2(width, depth)
	m.mesh = pm
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gap_mat = ShaderMaterial.new(); var sh := Shader.new(); sh.code = GAP_SH; gap_mat.shader = sh
	m.material_override = gap_mat
	add_child(m)
	# PlaneMesh lies in XZ, its UV.x along X and UV.y along +Z: turn it so x runs along the door and y away from it
	var bx: Vector3 = along; var bz: Vector3 = inward
	if bx.cross(Vector3.UP).dot(bz) > 0.0: bx = -bx   # keep the basis right-handed (x, up, z)
	m.global_transform = Transform3D(Basis(bx, Vector3.UP, bz), Vector3(face.x, y0 + 0.004, face.z) + bz * depth * 0.5)
	gap_rng.seed = 23
	print("DOORGAP w=%.2f y0=%.2f at=%s" % [width, y0, str(m.global_position)])

func _gap_tick(dt: float):
	if gap_mat == null: return
	var gone := gap_left >= 0.0
	var want_cut := 0.0
	if not gone:
		if t_now >= gap_next and gap_move.is_empty():
			# she shifts: a step to one side, or up against the door (the band goes dark for a moment, then back)
			var against := gap_rng.randf() < 0.35
			var mid := gap_rng.randf_range(0.32, 0.68)
			var sp := gap_rng.randf_range(0.13, 0.17)
			gap_move = {"t0": t_now, "from": gap_feet, "to": Vector2(mid - sp * 0.5, mid + sp * 0.5), "dur": gap_rng.randf_range(0.6, 1.1), "against": against}
		if not gap_move.is_empty():
			var k: float = clamp((t_now - float(gap_move.t0)) / float(gap_move.dur), 0.0, 1.0)
			# one foot, then the other
			var a: Vector2 = gap_move.from; var b: Vector2 = gap_move.to
			gap_feet = Vector2(lerp(a.x, b.x, smoothstep(0.0, 0.6, k)), lerp(a.y, b.y, smoothstep(0.4, 1.0, k)))
			if gap_move.against: want_cut = sin(k * PI) * 0.9
			if k >= 1.0:
				gap_move = {}; gap_next = t_now + gap_rng.randf_range(5.0, 11.0)
		# each knock: her weight on the door, the band flickers
		if main.S.has("knocks") and main.door_pivot and main.S.has("door_rest"):
			var j: float = abs((main.door_pivot.position - main.S.door_rest).z) / 0.012
			want_cut = max(want_cut, 0.5 * clamp(j, 0.0, 1.0))
	gap_cut = move_toward(gap_cut, want_cut, dt * 6.0)
	gap_mat.set_shader_parameter("cut", gap_cut)
	gap_mat.set_shader_parameter("feet", gap_feet)
	gap_mat.set_shader_parameter("feet_a", 1.0 - clamp((t_now - gap_left) / 1.5, 0.0, 1.0) if gone else 1.0)
	gap_mat.set_shader_parameter("level", 0.55 if gone else 0.85)

# 2026-12-26（別の担当の見直し「大河の右肩から先が切れて見える」）: only his face and the flank by the door frame were lit; his black
# shirt was one with his shadow on the door, and the lit flank read as a cut-out. What the phone's screen throws on the rest of him
func _taiga_fill():
	if not main.S.has("taiga_node") or "--notfill" in OS.get_cmdline_user_args(): return
	var l := OmniLight3D.new(); l.name = "taiga_fill23"; l.light_color = Color(0.82, 0.88, 1.0); l.light_energy = 0.9; l.omni_range = 2.6; l.omni_attenuation = 0.7
	l.shadow_enabled = false; l.light_specular = 0.1; l.light_volumetric_fog_energy = 0.0; l.light_cull_mask = 1 << 15; l.light_bake_mode = Light3D.BAKE_DISABLED
	for q: MeshInstance3D in main.S.taiga_node.find_children("*_body", "MeshInstance3D", true, false): q.layers |= 1 << 15   # (not his hair)
	add_child(l); l.global_position = Vector3(4.35 - 4.8, 1.35, 1.65 - 6.3)
