## 手の遊び②：20時、一階の窓の板打ち（決定事項 2026-12-01 19時30分、試し）。
## ユーザーが選んだ3つ：(1) 長さの違う板から選び、位置と傾きを自分で決めて窓に当てる（雑だと隙間が残り、外の光が筋になって入る）
## (2) 釘打ちに手応え：振りの強さ（Ｅ を押す長さ）と打つ場所（マウス）。窓枠の外（壁・枠の上）に打たないと板は留まらず、
##     浅いと板が浮き、強すぎると腕が震えて釘が曲がり、それると、かなづちが枠を叩いて跡が残る
## (3) 二人で打つ：窓ごとに相手が替わり（大河・真琴・夏希）、向こう端を押さえ、打ち方にひとこと返す
## 点数は無い。Mio's boards, nails, dents and the gaps she left stay in the house (flag "mio_boards", apply()): later
## chapters show them, and the lightning comes through her gaps.
## The title's OPTIONS (WINDOWS BY HAND / ONE KEY, title.gd boards_by_hand) or --boards=key give the old one-key windows.
extends Node

const Sound := preload("res://scripts/sound.gd")
# the ground floor's windows (blender/house4.py F1_WALLS): [axis, fixed, a, b, outer, wall lo, wall hi] in plan metres
const WINS := [
	["X", 0.0, 0.6, 1.8, -1, 0.0, 4.0], ["X", 0.0, 2.4, 3.4, -1, 0.0, 4.0], ["X", 0.0, 6.6, 7.6, -1, 6.0, 10.0], ["X", 0.0, 8.4, 9.4, -1, 6.0, 10.0],
	["X", 8.0, 1.2, 2.8, 1, 0.0, 4.0], ["X", 8.0, 6.8, 8.0, 1, 6.0, 8.6],
	["Y", 0.0, 1.0, 1.8, -1, 0.0, 4.6], ["Y", 0.0, 5.4, 7.0, -1, 4.6, 8.0],
	["Y", 10.0, 1.0, 2.4, 1, 0.0, 3.6], ["Y", 10.0, 6.0, 6.4, 1, 5.35, 6.6]]
const SILL := 0.85
const TOP := 2.10
const PLANE := 0.107          # the boards' middle, in from the wall's line (rooms2.boards)
const TH := 0.022             # a board's thickness
# 試作310 の感想（ユーザー「板のサイズは選ばないでOK」「板をすべて使ったら、次の窓へいくように」「途中でやめる選択肢はなくす」）:
# one length, six to a window; the window is done when they are all up (or it is shut)
const KINDS := [["板", 0.32, 6]]   # name, length over the window's width, how many
const DEER_X := 2.1           # the deer head on the living room's front wall (blender/furnish.py deer, rooms2.DEER_X)
const DEER_LAP := 0.07        # her boards stop this far past the casing on its side. 2026-12-11（ユーザー、試作321 #6「板の位置、やけに右によっている気がする。もう少し左に。ただ、鹿の剥製には被らせたくない」）: 0.03 → 0.07 (the deer plaque, 0.22 m round its middle 0.30 off the casing, ends 0.08 past it)
const WHO := ["taiga", "natsuki"]   # 2026-12-05（レビュー③、ユーザー「一階の窓を2つ」）: two windows, Taiga then Natsuki
const JP := {"taiga": "大河", "makoto": "真琴", "natsuki": "夏希"}
const GOOD := [0.28, 1.05]    # E held this long: a full blow (story.gd HAM_GOOD)
const HEAD_R := 0.013         # the hammer's face: further off the nail's head than this and it misses

var st: Node
var main: Node
var player: Node3D
var on := false
var W := {}                   # the window: o (floor, middle of the opening, on the boards' plane), s (along), out (into the room), w, key
var who := ""
var phase := ""               # walk | pick | place | nail
var piles := []               # [{k, len, nodes: [MeshInstance3D], at: Vector3}]
var placed := []              # this window's boards [{node, s, h, tilt, len, w, proud, kind}]
var bd := {}                  # the board in her hands
var nails := []               # its nails [{n, p: Vector2 (s, h), sunk, bent}]
var nail_cur := {}            # the nail she is on (not yet in: it follows the mouse)
var aim := Vector2.ZERO       # where the hammer goes (s, h)
var swing := "ready"
var hold := 0.0
var ang := 0.0
var need_release := false
var said := {}
var scars := []               # [{p: Vector3, n: Vector3, on: Node3D}]
var bent_n := 0
var miss_n := 0
var loose_n := 0
var fell_n := 0
var arrived := false
var back_to := Vector3.ZERO
func who_at() -> bool: return arrived or who == ""
var mat: Material
var steel: StandardMaterial3D
var reach_l: Node
var reach_r: Node
var board_hold: Node
var hand_lt: OmniLight3D
const HAND_LT := 0.55
const HIS := 1 << 17                # his own meshes, while he holds the wood: in this layer instead of the first
var his := {}
var phone_off := []
var phone_lt: SpotLight3D
var phone_lt_at := Vector3.ZERO
var grip: Node3D              # the partner's hands' place on the board
var pile_hi := -1
var t := 0.0
var dm_t := 0.0               # the unattended run's own clock
var done_cb: Callable
# the light: a bolt now and then behind the window, through what she left open
var bolt: SpotLight3D
var beams := []               # [MeshInstance3D] (ShaderMaterial, "k")
var flash_t := 3.0
var flash_age := 9.0

const FREE := 0                # story.gd's mode (enum {FREE, TALK, END})
const TALK := 1

func _init(story: Node = null):
	if story: st = story; main = story.main; player = story.player

# ================================================================ a window
# 2026-12-22（改善点の提案 9、ユーザー「9はそれで。ただし、途中から手伝う流れを自然にすること」）: Taiga starts on the window by
# himself while she fetches the other box of nails from the cellar's rack (story.gd _boards_take). He gets PRE of the six up,
# heard through the floor over her head, and his nails run out: she comes back with the box, he holds and she nails the last
# two. The work goes on only while she is down there: his boards are never seen to appear
const PRE := 4
const PRE_BLOW := 0.62        # seconds between his blows
const PRE_GAP := 2.6          # and between one board and the next
var pre := []                 # his boards, as placed holds them
var pre_spot := Vector3.ZERO
var pre_t := 0.0
var pre_blows := 0
var pre_ready := false        # he stands at the window, waiting for her
var pre_on := false

func _setup(win_c: Vector3, env_boards: Array):
	W = _window(win_c)
	W["env"] = []
	for b in env_boards: W.env.append(String((b as Node).name)); (b as Node3D).visible = false
	mat = board_mat(env_boards[0].get_active_material(0) if env_boards.size() > 0 else null)
	steel = StandardMaterial3D.new(); steel.albedo_color = Color(0.09, 0.09, 0.1); steel.metallic = 0.2; steel.roughness = 0.55

func prepare(win_c: Vector3, env_boards: Array):
	_setup(win_c, env_boards)
	who = "taiga"; pre = []; pre_on = true; pre_t = 0.0; pre_blows = 0; pre_ready = false; phase = ""
	W["sp"] = _partner_side()
	pre_spot = _spot(W.sp)
	W["prep"] = true
	var mid: Vector3 = W.o + W.out * 1.5
	var to_win: Vector3 = (W.o + W.s * W.sp * W.w * 0.5) - pre_spot
	st.taiga_moving = true
	main.walk_to("taiga", [_plan(mid), _plan(pre_spot)], func():
		main.carry_boards("taiga", false); main.set_stand("taiga", "talk/idle", 0.3)
		Sound.one(self, "tripod_bump", -10.0, pre_spot); pre_ready = true; st.taiga_moving = false
		_piles(); _light(), atan2(to_win.x, to_win.z))
	print("BOARDS prepare %s spot plan %s" % [W.key, str(_plan(pre_spot))])

# where the partner stands: beside the window's end, the first place where nothing stands
func _spot(sp: int) -> Vector3:
	for o in [0.5, 0.75, 1.0]:
		for side in [sp, -sp]:
			for k in [0.5, 0.35, 0.7]:
				var c: Vector3 = W.o + W.s * side * (W.w * 0.5 + k) + W.out * o
				c.y = player.global_position.y
				if _clear(c): W["sp"] = side; return c
	return W.o + W.s * sp * (W.w * 0.5 + 0.5) + W.out * 0.5

func _pre_board():   # one more of his up: level, close on the last, a nail in the frame at each end
	var rng := RandomNumberGenerator.new(); rng.seed = 40 + pre.size()
	var w := rng.randf_range(0.205, 0.225); var L: float = W.w + 0.32
	var h: float = SILL - 0.02 + w * 0.5
	if not pre.is_empty(): h = float(pre[-1].h) + float(pre[-1].w) * 0.5 - 0.008 + w * 0.5
	var b := {"s": -float(W.deer) * 0.14 + rng.randf_range(-0.03, 0.03), "h": h, "tilt": deg_to_rad(rng.randf_range(-0.9, 0.9)), "len": L, "w": w, "proud": 0.0, "kind": 0, "t0": 0.0, "loose": false}
	var keep := placed; placed = pre; b.proud = _proud_for(b); placed = keep
	var n := _board_mesh(L, w); add_child(n); b["node"] = n; n.global_transform = _board_tf(b)
	var ns := []
	bd = b
	for e in [-1.0, 1.0]:
		aim = _board_pt(e, rng.randf_range(-0.4, 0.4)); _new_nail(); nail_cur.sunk = 1.0; _nail_pose(nail_cur)
		(nail_cur.n as Node3D).reparent(n, true); ns.append(nail_cur)
	nail_cur = {}; bd = {}; b["nails"] = ns
	pre.append(b)
	if not piles.is_empty() and piles[0].nodes.size() > 2: (piles[0].nodes.pop_back() as Node).queue_free()

func pre_all():
	while pre.size() < PRE: _pre_board()

func _pre_tick(dt: float):
	if not pre_ready or pre.size() >= PRE: return
	var below: bool = player.global_position.y < -0.9   # she is in the cellar: he works, and she hears it through the floor
	if not below:
		if not pre.is_empty() or pre_blows > 0: pre_all()   # (coming up: the last of them is in)
		return
	pre_t -= dt
	if pre_t > 0.0: return
	Sound.one(self, "nail%d" % (randi() % 5 + 1), -9.0, W.o + Vector3.UP * 1.2)
	pre_blows += 1; pre_t = PRE_BLOW * randf_range(0.9, 1.15)
	if pre_blows >= 4: pre_blows = 0; pre_t = PRE_GAP; _pre_board()

func begin(win_c: Vector3, env_boards: Array, n_done: int, then: Callable):
	done_cb = then
	var prep: bool = pre_on
	if not prep: _setup(win_c, env_boards)
	else: pre_all()
	pre_on = false
	on = true; phase = "walk"; placed = []; bd = {}; nails = []; nail_cur = {}; said = {}; scars = []
	bent_n = 0; miss_n = 0; loose_n = 0; t = 0.0; need_release = true; arrived = false
	who = WHO[clampi(n_done, 0, WHO.size() - 1)]
	if not main.S.has(who + "_node"): who = ""
	if prep: placed = pre.duplicate(); W["pre"] = placed.size()
	# where each stands: the partner at one end, Mio before the window a little to the other side
	var sp: int = _partner_side() if not prep else int(W.sp)
	W["sp"] = sp
	var spot := pre_spot
	if who != "" and not prep:
		# 試作310 の感想 #17（ユーザー「人がめり込んでいる」）: beside the window's end was the kitchen counter. The first place
		# by the window, at their end and then the other, a little further out each time, where nothing stands
		spot = _spot(sp); sp = int(W.sp)
	# 2026-12-29（ユーザー、版381 #10「机の上に立っているみたいになってる」）: 95 cm off the dining room's window is in the row of chairs, over the
	# table's edge: looking down she saw them under her. Where something stands there she stands up to the wall, in front of it
	var c0: Vector3 = W.o + W.out * 0.95 - W.s * sp * 0.22; c0.y = player.global_position.y
	W["off"] = 0.95 if _clear(c0) else 0.64
	var me: Vector3 = W.o + W.out * float(W.off) - W.s * sp * 0.22
	back_to = player.global_position
	player.auto_path = []   # (the unattended run steers her by it: it would pull her back and turn her head)   # (her place before the window may be in a chair's or a table's box: she goes back here after)
	player.global_position = Vector3(me.x, player.global_position.y, me.z)
	W["me"] = player.global_position
	player.yaw = atan2(W.out.x, W.out.z)   # looking at the wall (-out)
	player.pitch = _down()
	player.look_enabled = true
	_piles()
	_light()
	if who != "" and prep:
		arrived = true; phase = "pick"
		# him first, his hands on the board, as he says it; then the boards at her feet (not if the player has looked away)
		var hd: Vector3 = pre_spot + Vector3.UP * 1.45 - (player.get_node("Head/Camera") as Camera3D).global_position
		var y1: float = player.yaw; var y0 := atan2(-hd.x, -hd.z)
		player.yaw = lerp_angle(y1, y0, 0.75); player.pitch = deg_to_rad(-6.0)
		var yk: float = player.yaw
		_bark("途中")
		get_tree().create_timer(2.4).timeout.connect(func():
			if not on or phase != "pick" or absf(wrapf(player.yaw - yk, -PI, PI)) > 0.12: return
			var tw := create_tween().set_parallel(true)
			tw.tween_property(player, "yaw", player.yaw + wrapf(y1 - player.yaw, -PI, PI), 0.6).set_trans(Tween.TRANS_SINE)
			tw.tween_property(player, "pitch", _down(), 0.6).set_trans(Tween.TRANS_SINE))
	elif who != "":
		if who == "taiga": main.carry_boards("taiga", false)
		var mid: Vector3 = W.o + W.out * 1.5
		var rig: Node3D = main._rig_of(who)
		var to_win: Vector3 = (W.o + W.s * sp * W.w * 0.5) - spot
		var yaw_end: float = atan2(to_win.x, to_win.z)
		var path := [_plan(rig.global_position), _plan(mid), _plan(spot)]
		main.walk_to(who, path, func():
			main.set_stand(who, "talk/idle", 0.3); arrived = true
			phase = "pick" if phase == "walk" else phase
			if placed.is_empty() and bd.is_empty(): _bark("始め")
			else: said["始め"] = true, yaw_end)
	else:
		phase = "pick"
	get_tree().create_timer(4.0).timeout.connect(func(): if on and phase == "walk": phase = "pick")   # (never wait long on someone's feet)
	print("BOARDS hand window %s w=%.2f who=%s side=%d off=%.2f" % [W.key, W.w, who, sp, W.off])

func _clear(c: Vector3) -> bool:   # room for a body standing here (the house's colliders)
	var q := PhysicsShapeQueryParameters3D.new(); var sh := SphereShape3D.new(); sh.radius = 0.24; q.shape = sh
	q.exclude = [player.get_rid()] if player is CollisionObject3D else []
	var space: PhysicsDirectSpaceState3D = player.get_world_3d().direct_space_state
	for h in [0.45, 1.1]:
		q.transform = Transform3D(Basis(), c + Vector3.UP * h)
		for r in space.intersect_shape(q, 4):
			var col = r.get("collider")
			if col is CharacterBody3D or (col is Node and main.has_method("_rig_of") and (col as Node).name.begins_with("chr")): continue
			return false
	return true

func _plan(g: Vector3) -> Array: return [g.x + 4.8, g.z + 6.3, 0.0]

func _window(c: Vector3) -> Dictionary:
	var best := {}; var bd2 := 1e9
	for w in WINS:
		var inward: float = -float(w[4])
		var mid: float = (float(w[2]) + float(w[3])) * 0.5
		var o: Vector3; var s: Vector3; var out: Vector3
		if w[0] == "X":
			o = st.gp(mid, float(w[1]) + inward * PLANE, 0.0); s = st.gp(1, 0, 0) - st.gp(0, 0, 0); out = st.gp(0, inward, 0) - st.gp(0, 0, 0)
		else:
			o = st.gp(float(w[1]) + inward * PLANE, mid, 0.0); s = st.gp(0, 1, 0) - st.gp(0, 0, 0); out = st.gp(inward, 0, 0) - st.gp(0, 0, 0)
		var d: float = Vector2(o.x - c.x, o.z - c.z).length()
		if d < bd2:
			bd2 = d
			best = {"o": o, "s": s.normalized(), "out": out.normalized(), "w": float(w[3]) - float(w[2]), "key": "%s%s_%s" % [w[0], str(w[1]), str(mid)],
				"lo": float(w[5]) - mid, "hi": float(w[6]) - mid,
					# ユーザー「釘を打つ位置が剥製と被る場面があるのでそうならないように」: the side the deer is on (+1 along s, -1, 0 none)
					"deer": (1 if float(w[3]) <= DEER_X else -1) if (w[0] == "X" and float(w[1]) == 0.0 and float(w[3]) < 4.0) else 0}
	# the along axis in Godot runs with the plan's: the wall's ends in it (for a 'Y' wall the plan's +y is along s too)
	return best

func _partner_side() -> int:
	# the end away from where she came up to the window (they would stand in her way out), if the wall has room there
	var need: float = W.w * 0.5 + 0.75
	var room_hi: float = W.hi - need; var room_lo: float = -W.lo - need
	var her: float = (player.global_position - W.o).dot(W.s)
	var away := -1 if her > 0.0 else 1
	if (room_hi if away > 0 else room_lo) >= 0.0: return away
	return 1 if room_hi >= room_lo else -1

# a point on the boards' plane (front face of a board at this proud) from (along, height)
func _at(p: Vector2, proud := 0.0) -> Vector3:
	return W.o + W.s * p.x + Vector3.UP * p.y + W.out * (proud + TH * 0.5)

func _bark(ev: String):
	if who == "" or said.has(ev): return
	said[ev] = true
	var lines: Array = st.B("板.手.%s.%s" % [JP[who], ev])
	if lines.is_empty(): return
	st.talk_with = who
	st._start(lines)

# ---------------------------------------------------------------- the piles at her feet
func _down() -> float: return deg_to_rad(-42.0 if float(W.get("off", 0.95)) > 0.8 else -62.0)   # at the boards by her feet

func _piles():
	for p in piles:
		for n in p.nodes: if is_instance_valid(n): n.queue_free()
	piles = []
	var rng := RandomNumberGenerator.new(); rng.seed = hash(W.key)
	for i in KINDS.size():
		var L: float = W.w + float(KINDS[i][1])
		var at: Vector3 = W.o + W.out * (0.28 + i * 0.2) - W.s * W.sp * 0.1
		var p := {"k": i, "len": L, "nodes": [], "at": at + Vector3.UP * 0.02}
		var pr: bool = W.has("prep")
		for j in (int(KINDS[i][2]) if not on or not pr else int(KINDS[i][2]) - placed.size()):
			var w := rng.randf_range(0.2, 0.28) if not pr else rng.randf_range(0.235, 0.255)
			var n := _board_mesh(L, w)
			add_child(n)
			n.global_transform = Transform3D(Basis(W.s, W.out, -Vector3.UP).rotated(Vector3.UP, rng.randf_range(-0.04, 0.04)), at + Vector3.UP * (TH * 0.5 + j * TH) + W.s * rng.randf_range(-0.03, 0.03))
			n.set_meta("w", w)
			p.nodes.append(n)
		piles.append(p)

# the house's boards are baked into its lightmap (their material came out black on a board that is not): a plain wood
# of our own, with the house's grain if it has one
static func board_mat(src: Material) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = Color(0.5, 0.4, 0.3); m.roughness = 0.85
	if src is BaseMaterial3D and (src as BaseMaterial3D).albedo_texture:
		m.albedo_texture = (src as BaseMaterial3D).albedo_texture; m.albedo_color = Color(0.85, 0.8, 0.75)
		m.uv1_scale = Vector3(2.0, 0.5, 1.0)
	return m

func _board_mesh(L: float, w: float) -> MeshInstance3D:
	var n := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(L, w, TH); n.mesh = bm
	n.material_override = mat
	n.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC   # (a static one that was never baked takes no light from the lightmap's probes: it stood black)
	return n

# ---------------------------------------------------------------- per frame (story.gd _process)
func tick(dt: float):
	t += dt
	_light_tick(dt)
	if pre_on: _pre_tick(dt)
	if not on:
		if pre_on: _partner_hands()
		return
	player.move_enabled = false
	# 2026-12-23（ユーザー、試作349「アクションができない」、板打ちの窓の前）: a body or a table's box there pushed her on toward the
	# window, over the pile: it lay straight under her, lower than she can look, and was never offered. She is held in her place
	if W.has("me") and player is CharacterBody3D:
		# 2026-12-25（ユーザー、試作360「腕が長過ぎる気持ち悪い見せ方変えて」）: she drove both ends' nails from one spot a metre off the
		# wall, 1.3 m from the far one, and her arm was drawn out to reach it. She steps over to the nail, and up to the wall
		var mp: Vector3 = W.me
		if phase in ["nail", "place"] and not bd.is_empty():
			var sx: float = (clampf(aim.x, -W.w * 0.5 - 0.05, W.w * 0.5 + 0.05) * 0.8) if phase == "nail" else 0.0
			var foot: Vector3 = W.o + W.s * sx + W.out * (0.66 if phase == "nail" else minf(0.85, float(W.get("off", 0.95))))
			mp = Vector3(foot.x, mp.y, foot.z)
		else: mp = W.o + W.out * float(W.get("off", 0.95)) - W.s * float(W.sp) * 0.22
		var now := Vector2(player.global_position.x, player.global_position.z); var tgt := Vector2(mp.x, mp.z)
		if not W.has("walked"): W["walked"] = now
		now = (W.walked as Vector2)
		now = now.move_toward(tgt, dt * minf(1.0, 0.12 + now.distance_to(tgt) * 3.0)); W["walked"] = now
		mp.x = now.x; mp.z = now.y
		player.global_position.x = mp.x; player.global_position.z = mp.z; player.velocity.x = 0.0; player.velocity.z = 0.0
	var held: bool = Input.is_key_pressed(KEY_E) or (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED)
	if st.demo_on: held = _demo_held(dt)
	if st.mode != FREE: need_release = true; held = false
	if need_release:
		if not held: need_release = false
		held = false
	match phase:
		"pick": _pick_tick(held)
		"place": _place_pose()
		"nail": _nail_tick(dt, held)
	_partner_hands()

func note() -> String:
	match phase:
		"walk": return ""
		"pick":
			# 2026-12-20（ユーザー試作333「［足もとの板を取る］はなしでOK。［E　板を取る］だけ残す」）
			if pile_hi >= 0: return st.T("［Ｅ　板を取る］")
			return ""
		"place": return st.T("［マウスで動かす　ホイールで傾ける　Ｅ　ここに当てる］")
		"nail":
			if nails.is_empty() and float(nail_cur.get("sunk", 0.0)) <= 0.0: return st.T("［マウスで釘の場所　Ｅ を押したまま振り上げて、離して打つ］")
	return ""

func _pick_tick(held: bool):
	var cam: Camera3D = player.get_node("Head/Camera")
	var eye := cam.global_position; var fw := -cam.global_basis.z
	pile_hi = -1; var best := 0.2
	for i in piles.size():
		if piles[i].nodes.is_empty(): continue
		# the pile's long line: the nearest point on it to the look
		var a: Vector3 = piles[i].at; var L: float = piles[i].len
		var k := clampf((eye + fw * (a - eye).length() - a).dot(W.s), -L * 0.5, L * 0.5)
		var p: Vector3 = a + W.s * k
		var an := fw.angle_to(p - eye)
		if an < best: best = an; pile_hi = i
	# (one length of board since 試作310: wherever she looks, the next board is the one there is)
	if pile_hi < 0:
		for i in piles.size():
			if not piles[i].nodes.is_empty(): pile_hi = i; break
	if held and pile_hi >= 0: need_release = true; _take(pile_hi)

func _take(i: int):
	var p: Dictionary = piles[i]
	var n: MeshInstance3D = p.nodes.pop_back()
	var w: float = n.get_meta("w")
	var h := _lowest_open() + w * 0.5 - 0.02
	bd = {"node": n, "s": -float(W.deer) * 0.14, "h": h, "tilt": 0.0, "len": p.len, "w": w, "proud": 0.0, "kind": p.k, "t0": t}
	phase = "place"; _step_in(true)
	player.look_enabled = false
	Sound.one(self, "tripod_bump", -16.0, n.global_position)
	var to := _board_tf(bd)
	var tw := create_tween(); tw.tween_property(n, "global_transform", to, 0.45).set_trans(Tween.TRANS_SINE)
	_look_at(Vector2(0.0, h), 0.45)

func _lowest_open() -> float:   # the lowest row of the opening still mostly open (slivers by a tilted board's end do not count)
	var cov := _coverage(placed)
	for r in range(cov.rows):
		var n := 0
		for c in range(cov.cols): if not cov.cells[r * cov.cols + c]: n += 1
		if n > cov.cols * 0.3: return SILL + r * cov.step
	return TOP - 0.2

func _board_tf(b: Dictionary) -> Transform3D:
	var bs := Basis(W.s, Vector3.UP, W.out) * Basis(Vector3.BACK, float(b.tilt))
	return Transform3D(bs, _at(Vector2(b.s, b.h), float(b.proud)) - W.out * TH * 0.5)

func _look_at(p: Vector2, secs: float):
	var cam: Camera3D = player.get_node("Head/Camera")
	var to: Vector3 = _at(p) - cam.global_position
	var want := atan2(to.y, Vector2(to.x, to.z).length())
	var tw := create_tween().set_parallel(true)
	tw.tween_property(player, "pitch", want, secs).set_trans(Tween.TRANS_SINE)
	# and back round to the window (she turned to the boards at her feet)
	var yw: float = atan2(W.out.x, W.out.z)
	tw.tween_property(player, "yaw", player.yaw + wrapf(yw - player.yaw, -PI, PI), secs).set_trans(Tween.TRANS_SINE)

# how far the board sits off the wall: on top of any of hers it overlaps (they lap like the house's own)
func _proud_for(b: Dictionary) -> float:
	var pr := 0.0
	for o in placed:
		var ha: float = float(b.w) * 0.5 + absf(sin(float(b.tilt))) * float(b.len) * 0.5
		var hb: float = float(o.w) * 0.5 + absf(sin(float(o.tilt))) * float(o.len) * 0.5
		if absf(float(b.h) - float(o.h)) < ha + hb - 0.004 and absf(float(b.s) - float(o.s)) < (float(b.len) + float(o.len)) * 0.5:
			pr = maxf(pr, float(o.proud) + TH)
	return minf(pr, TH * 2.0)

func _place_pose():
	if bd.is_empty(): return
	var lim: float = W.w * 0.5 + float(bd.len) * 0.5 - 0.08
	bd.s = clampf(bd.s, -lim, lim)
	bd.h = clampf(bd.h, SILL - 0.2, TOP + 0.2)
	bd.tilt = clampf(bd.tilt, deg_to_rad(-14.0), deg_to_rad(14.0))
	if W.deer != 0:   # its end on the deer's side no further than the casing
		var ext: float = float(bd.len) * 0.5 * cos(float(bd.tilt)) + float(bd.w) * 0.5 * absf(sin(float(bd.tilt)))
		var d := float(W.deer)
		bd.s = d * minf(d * float(bd.s), W.w * 0.5 + DEER_LAP - ext)
	bd.proud = _proud_for(bd)
	var n: MeshInstance3D = bd.node
	if t - float(bd.t0) < 0.47: return   # (the lift from the floor runs its tween first)
	n.global_transform = _board_tf(bd)
	_eye_to(Vector2(bd.s, bd.h))   # her eye follows the board

func _eye_to(p: Vector2, k := 0.08):
	var cam: Camera3D = player.get_node("Head/Camera")
	var to: Vector3 = _at(p) - cam.global_position
	player.pitch = lerpf(player.pitch, atan2(to.y, Vector2(to.x, to.z).length()), k)
	player.yaw = lerp_angle(player.yaw, atan2(-to.x, -to.z), k)

func input(e: InputEvent) -> bool:
	if not on: return false
	if phase == "place":
		if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			bd.s += e.relative.x * 0.0012; bd.h -= e.relative.y * 0.0012; return true
		if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			bd.tilt += deg_to_rad(1.5) * (1.0 if e.button_index == MOUSE_BUTTON_WHEEL_UP else -1.0); return true
		if (e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_E) or (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
			_set_board(); return true
	if phase == "nail":
		if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			aim += Vector2(e.relative.x, -e.relative.y) * 0.0006
			_clamp_aim(); return true
		# 試作313 #13（ユーザー「右クリックで次の板、なしにする」）: the board is done when two nails hold it (_blow)
	return phase in ["pick", "place", "nail", "walk"]

# ---------------------------------------------------------------- nailing (her hammer and arm: story.gd _ham_hand, _ham_pose)
func _set_board():
	phase = "nail"; need_release = true; nails = []
	Sound.one(self, "tripod_bump", -12.0, (bd.node as Node3D).global_position)
	said["始め"] = true   # (she was quicker than their feet)
	_bark("押さえる")
	# the first nail: at her end of the board, over the frame
	aim = _board_pt(-float(W.sp), 0.0)
	_new_nail()
	st.ham_out = W.out; st.ham_side = Vector3.UP.cross(W.out).normalized()
	st.ham_board = 0; st.ham_hits = 0; st.ham_st = "ready"; st.ham_hold = 0.0
	st.ham_nails = [{"at": _at(aim, float(bd.proud)), "sunk": 0.0}]
	st._ham_hand()
	ang = 14.0; swing = "ready"

func _board_pt(end: float, across: float) -> Vector2:   # a point on the board: end -1..1 along it, across -1..1
	var u := Vector2(cos(float(bd.tilt)), sin(float(bd.tilt))); var v := Vector2(-u.y, u.x)
	return Vector2(bd.s, bd.h) + u * (end * (float(bd.len) * 0.5 - 0.05)) + v * (across * (float(bd.w) * 0.5 - 0.03))

func _clamp_aim():
	var u := Vector2(cos(float(bd.tilt)), sin(float(bd.tilt))); var v := Vector2(-u.y, u.x)
	var d := aim - Vector2(bd.s, bd.h)
	var a := clampf(d.dot(u), -float(bd.len) * 0.5 + 0.02, float(bd.len) * 0.5 - 0.02)
	var b := clampf(d.dot(v), -float(bd.w) * 0.5 + 0.015, float(bd.w) * 0.5 - 0.015)
	aim = Vector2(bd.s, bd.h) + u * a + v * b

func _new_nail():
	var nail := Node3D.new(); add_child(nail)
	var sh := MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = 0.0034; cy.bottom_radius = 0.0034; cy.height = 0.06
	sh.mesh = cy; sh.material_override = steel; sh.rotation.x = PI / 2; sh.position = Vector3(0, 0, -0.03); nail.add_child(sh)
	var hd := MeshInstance3D.new(); var cy2 := CylinderMesh.new(); cy2.top_radius = 0.0095; cy2.bottom_radius = 0.0095; cy2.height = 0.003
	hd.mesh = cy2; hd.material_override = steel; hd.rotation.x = PI / 2; nail.add_child(hd)
	nail_cur = {"n": nail, "p": aim, "sunk": 0.0, "bent": false}
	_nail_pose(nail_cur)

func _nail_pose(nl: Dictionary):
	var nn := nl.n as Node3D
	if bool(nl.bent): return
	var at := _at(nl.p, float(bd.proud))
	nn.global_position = at + W.out * (0.04 * (1.0 - float(nl.sunk)))
	nn.look_at(nn.global_position - W.out, Vector3.UP)

func _nail_tick(dt: float, held: bool):
	if nail_cur.is_empty(): return
	if float(nail_cur.sunk) <= 0.0: nail_cur.p = aim   # not in yet: the nail goes where she puts it
	_nail_pose(nail_cur)
	_eye_to(Vector2(bd.s, bd.h).lerp(aim, 0.85), 0.08 if swing == "ready" else 0.15)   # (she stands before the nail now (2026-12-25): at 0.45, from there, the nail and her hammer were at the edge of the picture)
	match swing:
		"ready":
			ang = move_toward(ang, 14.0, dt * 60.0)
			if held: swing = "raise"; hold = 0.0
		"raise":
			hold += dt
			ang = lerpf(14.0, st.HAM_UP, smoothstep(0.0, 0.42, hold))
			if not held: swing = "down"
		"down":
			ang = move_toward(ang, 0.0, dt * 900.0)
			if ang <= 0.0: _blow(); swing = "back"; hold = 0.0
		"back":
			hold += dt
			if hold > 0.25: swing = "ready"
	# the hammer over where she aims (the nail's head once it is started); the arm shakes when held too long
	var shake := 0.0
	if swing == "raise" and hold > GOOD[1]: shake = minf(1.0, (hold - GOOD[1]) * 1.4)
	var wob := Vector2(sin(t * 41.0), sin(t * 33.0 + 1.0)) * 0.012 * shake
	if nail_cur.is_empty(): return   # (that blow drove the board's last nail home)
	if swing == "raise" or swing == "ready": nail_cur["wob"] = wob
	st.ham_st = "raise" if swing == "raise" else "ready"; st.ham_hold = hold; st.ham_hits = 0
	st.ham_nails = [{"at": _at(aim, float(bd.proud)), "sunk": float(nail_cur.sunk)}]
	st.ham_ang = ang
	st._ham_pose()

func _blow():
	var nl := nail_cur
	var wob: Vector2 = nl.get("wob", Vector2.ZERO)
	var hit := aim + wob
	var head: Vector2 = nl.p
	var at := _at(head, float(bd.proud))
	# off the nail's head: the hammer comes down on the wood beside it
	if (hit - head).length() > HEAD_R:
		miss_n += 1
		var on_board := _on_board(hit, bd)
		_scar(hit, float(bd.proud) if on_board else -TH)
		Sound.one(self, "knock_weak", -6.0, at)
		_bark("外した")
		return
	if hold > GOOD[1] and float(nl.sunk) < 0.9:   # held too long: the arm shook, the nail bends over
		bent_n += 1
		Sound.one(self, "tripod_bump", -8.0, at)
		var nn := nl.n as Node3D
		nn.rotate_object_local(Vector3.RIGHT, deg_to_rad(randf_range(38.0, 55.0)))
		nl.bent = true; nl.sunk = maxf(float(nl.sunk), 0.3)
		nails.append(nl)
		_bark("曲がった")
		aim = head + Vector2(cos(float(bd.tilt)), sin(float(bd.tilt))) * (0.03 * -signf(head.x - float(bd.s)))   # a new one beside it
		_clamp_aim(); _new_nail()
		return
	var add := 0.17 if hold < GOOD[0] else 0.5
	nl.sunk = minf(1.0, float(nl.sunk) + add)
	Sound.one(self, "nail%d" % (randi() % 5 + 1), -6.0 if add > 0.3 else -14.0, at)   # 2026-12-14（2-33）: not the 3:30 blow
	_nail_pose(nl)
	if float(nl.sunk) >= 1.0:
		nails.append(nl); nail_cur = {}
		var good := 0
		for n2 in nails: if not bool(n2.bent): good += 1
		if good >= 2: get_tree().create_timer(0.35).timeout.connect(_board_done); return
		# the next: at the other end
		var first: Vector2 = nails[0].p
		aim = _board_pt(signf(float(bd.s) - first.x) if absf(float(bd.s) - first.x) > 0.01 else float(W.sp), 0.0)
		_new_nail()

func _on_board(p: Vector2, b: Dictionary) -> bool:
	var u := Vector2(cos(float(b.tilt)), sin(float(b.tilt))); var v := Vector2(-u.y, u.x)
	var d := p - Vector2(b.s, b.h)
	return absf(d.dot(u)) <= float(b.len) * 0.5 and absf(d.dot(v)) <= float(b.w) * 0.5

func _scar(p: Vector2, proud: float):
	var q := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(0.026, 0.018); q.mesh = qm
	var m := StandardMaterial3D.new(); m.albedo_color = Color(0.16, 0.11, 0.07, 0.85); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.roughness = 1.0
	q.material_override = m
	add_child(q)
	var at: Vector3 = _at(p, proud) + W.out * 0.0015
	q.global_transform = Transform3D(Basis(W.s, Vector3.UP, W.out).rotated(W.out, randf_range(-0.5, 0.5)), at)
	if proud >= 0.0 and not bd.is_empty(): q.reparent(bd.node, true)
	scars.append({"node": q, "p": at})

func _next_board():
	var started := nails.size() + (1 if not nail_cur.is_empty() and float(nail_cur.sunk) > 0.0 else 0)
	if started < 2: return
	if not nail_cur.is_empty():
		if float(nail_cur.sunk) > 0.0: nails.append(nail_cur)
		else: (nail_cur.n as Node).queue_free()
	nail_cur = {}
	_board_done()

# the board as it ends up: held where a nail went into the frame or the wall, loose where it went into the window's open
func _board_done():
	if bd.is_empty(): return
	if is_instance_valid(st.ham): st.ham.queue_free()
	var hold_l := false; var hold_r := false; var shallow := 0.0
	for nl in nails:
		var p: Vector2 = nl.p
		var into_wall: bool = absf(p.x) > W.w * 0.5 + 0.004 or p.y < SILL - 0.004 or p.y > TOP + 0.004
		if W.deer != 0 and p.x * float(W.deer) > W.w * 0.5 - DEER_LAP - 0.02: into_wall = true   # (the casing on the deer's side)
		if bool(nl.bent) or not into_wall: continue
		if float(nl.sunk) < 0.6: shallow = maxf(shallow, 1.0 - float(nl.sunk));
		if float(nl.sunk) < 0.35: continue
		if p.x < float(bd.s): hold_l = true
		else: hold_r = true
	var n: MeshInstance3D = bd.node
	print("BOARDS board s=%.2f h=%.2f tilt=%.1f len=%.2f nails=%s hold=%s/%s" % [bd.s, bd.h, rad_to_deg(bd.tilt), bd.len, str(nails.map(func(x): return [snapped(x.p.x, 0.01), snapped(x.p.y, 0.01), snapped(x.sunk, 0.01), x.bent])), hold_l, hold_r])
	if not hold_l and not hold_r:   # nothing holds it: it comes down
		Sound.one(self, "tripod_bump", -4.0, n.global_position)
		var tw := create_tween(); tw.tween_property(n, "global_position", n.global_position - Vector3.UP * (float(bd.h) - 0.05) + W.out * 0.25, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		var nodes_here := [n]
		for nl in nails: nodes_here.append(nl.n)
		tw.tween_callback(func():
			for x in nodes_here: if is_instance_valid(x): x.queue_free()
			# back on her pile
			var p: Dictionary = piles[int(bd.kind)]
			var nn := _board_mesh(float(p.len), float(bd.w)); add_child(nn); nn.set_meta("w", bd.w)
			nn.global_transform = Transform3D(Basis(W.s, W.out, -Vector3.UP), (p.at as Vector3) + Vector3.UP * (TH * 0.5 + p.nodes.size() * TH))
			p.nodes.append(nn)
			bd = {}; nails = []; phase = "pick"; _step_in(false); player.look_enabled = true)
		_bark("落ちた")
		fell_n += 1
		return
	var loose := false
	if hold_l != hold_r:   # one end only: it swings down round that nail a little and stands off the wall
		loose = true
		var piv := Vector2.ZERO
		for nl in nails: if not bool(nl.bent) and ((nl.p.x < float(bd.s)) == hold_l): piv = nl.p
		var dt := deg_to_rad(5.0) * (-1.0 if hold_l else 1.0)
		var c := Vector2(bd.s, bd.h) - piv
		c = c.rotated(dt)
		bd.s = piv.x + c.x; bd.h = piv.y + c.y; bd.tilt = float(bd.tilt) + dt
	if shallow > 0.0 or loose:
		loose_n += 1
		bd.proud = float(bd.proud) + 0.006 + 0.012 * shallow
	bd["loose"] = loose or shallow > 0.0
	for nl in nails: (nl.n as Node3D).reparent(n, true)   # the nails go with the board (a loose one swings on its nail)
	create_tween().tween_property(n, "global_transform", _board_tf(bd), 0.12)
	bd["nails"] = nails.duplicate()
	placed.append(bd)
	if bd.loose: _bark("浮いた")
	bd = {}; nails = []
	var cov := _coverage(placed)
	var left := 0
	for p in piles: left += p.nodes.size()
	# 試作313 #11（ユーザー「板を並べずに重ねても、次の場面に進めるようになっている。窓全体を覆わなければ次へと進めないように」）:
	# the window is done only when it is covered (slivers of under 2 % may stay: the lightning still finds them). When her pile is
	# gone with the window still open, the partner hands her one more
	# 試作315 #6（ユーザー「もう一枚って言われるのは木1枚分以上のスペースがあいているとき。2枚以上空いているときは台詞の内容も
	#変える」）: what is left open is counted in boards (_boards_open). Under one board's room the window is done, its slivers
	# kept (the partner's 隙間 line); one board's room or more and her pile gone, the partner hands her that many
	var need := _boards_open(cov)
	# 2026-12-20（ユーザー試作333「ここ、もう一枚木の板が打てるようにしたほうがいいかな」）: a gap under one board's room no
	# longer ends the window at once. Once per window there is one more board for it (from her pile, or handed to her)
	var spare_ok: bool = need == 0 and cov.open >= 0.02 and not W.get("spare", false)
	if spare_ok: W["spare"] = true
	if cov.open < 0.02 or (need == 0 and not spare_ok): get_tree().create_timer(0.5).timeout.connect(_end_window)
	else:
		if left == 0: _one_more(maxi(need, 1))
		phase = "pick"; _step_in(false); player.look_enabled = true
		create_tween().tween_property(player, "pitch", _down(), 0.5).set_trans(Tween.TRANS_SINE)
		if placed.size() - int(W.get("pre", 0)) == 1: _bark("最後" if W.has("pre") else "次")

func _one_more(n := 1):
	var p: Dictionary = piles[0]
	n = clampi(n, 1, 3)
	for i in n:
		var w := randf_range(0.2, 0.28)
		var nn := _board_mesh(float(p.len), w); add_child(nn); nn.set_meta("w", w)
		nn.global_transform = Transform3D(Basis(W.s, W.out, -Vector3.UP), (p.at as Vector3) + Vector3.UP * (TH * 0.5 + i * TH * 1.05))
		p.nodes.append(nn)
	Sound.one(self, "tripod_bump", -14.0, (p.at as Vector3))
	var ev := "足りない" if n == 1 else "足りない2"
	said.erase(ev)   # (each time: it is what tells her the window is not yet done)
	_bark(ev)
	print("BOARDS one more (open %.3f)" % _coverage(placed).open)

# 試作315 #6: how many boards' room is still open. A band of rows each at least half open is room for a board where it is
# 20 cm (the narrowest board) high or more; an open patch that no band shows (her boards slanted across) counts by its area
const BOARD_ROOM := 0.20
func _boards_open(cov: Dictionary) -> int:
	var n := 0; var run := 0
	for r in cov.rows + 1:
		var half := false
		if r < cov.rows:
			var o := 0
			for c in cov.cols: if cov.cells[r * cov.cols + c] == 0: o += 1
			half = o * 2 >= int(cov.cols)
		if half: run += 1
		else:
			n += int(floor(run * float(cov.step) / BOARD_ROOM)); run = 0
	var by_area := int(floor(float(cov.open) * (TOP - SILL) / BOARD_ROOM))
	return maxi(n, by_area)

# the opening on a 1 cm grid: what of it her boards cover
func _coverage(bs: Array) -> Dictionary:
	var step := 0.01
	var x0: float = -W.w * 0.5; var y0 := SILL
	var cols := int(ceil(W.w / step)); var rows := int(ceil((TOP - SILL) / step))
	var cells := PackedByteArray(); cells.resize(cols * rows)
	var open := 0
	for r in rows:
		for c in cols:
			var p := Vector2(x0 + (c + 0.5) * step, y0 + (r + 0.5) * step)
			var cv := false
			for b in bs:
				if _on_board(p, b): cv = true; break
			cells[r * cols + c] = 1 if cv else 0
			if not cv: open += 1
	return {"cells": cells, "cols": cols, "rows": rows, "step": step, "x0": x0, "y0": y0, "open": float(open) / float(cols * rows)}

# the open cells merged into rectangles (along each row, then down rows of the same span)
func _gaps(cov: Dictionary) -> Array:
	var rects := []
	var runs_prev := {}
	for r in cov.rows:
		var runs := {}
		var c := 0
		while c < cov.cols:
			if cov.cells[r * cov.cols + c] == 0:
				var c0 := c
				while c < cov.cols and cov.cells[r * cov.cols + c] == 0: c += 1
				var k := "%d_%d" % [c0, c]
				if runs_prev.has(k): runs[k] = runs_prev[k]; rects[runs[k]][3] = r + 1
				else: rects.append([c0, c, r, r + 1]); runs[k] = rects.size() - 1
			else: c += 1
		runs_prev = runs
	var out := []
	for q in rects:
		var a := Vector2(cov.x0 + q[0] * cov.step, cov.y0 + q[2] * cov.step)
		var b := Vector2(cov.x0 + q[1] * cov.step, cov.y0 + q[3] * cov.step)
		if (b.x - a.x) * (b.y - a.y) >= 0.0002: out.append([a, b])
	return out

func _end_window():
	if not on: return
	on = false; phase = ""
	if is_instance_valid(st.ham): st.ham.queue_free()
	if is_instance_valid(torch): torch.queue_free()   # (they pick their phone up again)
	for p in piles:
		for n in p.nodes: if is_instance_valid(n): n.queue_free()
	piles = []
	var cov := _coverage(placed)
	var gaps := _gaps(cov)
	for g in gaps: _beam(g[0], g[1])
	_hands_off()
	player.look_enabled = true
	player.global_position = back_to
	# (the partner now stands where she had pressed Ｅ, at the window's end: she would come back inside them and stick.
	# Then she stays where she stood to work)
	var prig: Node3D = main._rig_of(who) if who != "" else null
	# Then she steps out of them, away from where they stand (at the wall itself, where she worked, she stuck too)
	if prig:
		var away := Vector2(back_to.x - prig.global_position.x, back_to.z - prig.global_position.z)
		if away.length() < 0.75:
			# into the room from them (W.out points into the room): between them and the wall she would be shut in
			# (試作312 の通し: the table on one side, the partner on the other)
			away = Vector2(W.out.x, W.out.z).normalized() * 0.75
			player.global_position = Vector3(prig.global_position.x + away.x, back_to.y, prig.global_position.z + away.y)
	print("BOARDS back to plan %.2f,%.2f" % [player.global_position.x + 4.8, player.global_position.z + 6.3])
	if who != "": main.set_stand(who, "talk/idle", 0.3)
	_record(gaps, cov.open)
	print("BOARDS hand window %s done boards=%d open=%.3f gaps=%d bent=%d miss=%d loose=%d t=%.1f" % [W.key, placed.size(), cov.open, gaps.size(), bent_n, miss_n, loose_n, st.t_now])
	if cov.open > 0.03: _bark("隙間")
	else: _bark("終わり")
	var open: float = cov.open
	var go := func(): done_cb.call(open)
	if st.mode == TALK: _after_talk(go)
	else: go.call()

func _after_talk(f: Callable):
	if st.mode == TALK: get_tree().create_timer(0.2).timeout.connect(_after_talk.bind(f)); return
	f.call()

# 2027-01-02（最新の本体のレビュー「板に届いていない大河の手」）: he held it up from where he waits, half a metre off the wall, his hands in the air beside it.
# While she has a board up he steps in to its end, and back to his place for the next
func _step_in(near: bool):
	if who == "" or not main.S.has(who + "_node") or not W.has("sp"): return
	var rig: Node3D = main._rig_of(who)
	if near:
		var c: Vector3 = W.o + W.s * float(W.sp) * (float(bd.len) * 0.5 + 0.02) + W.out * 0.40; c.y = rig.global_position.y
		W["wait_at"] = W.get("wait_at", rig.global_position); W["wait_yaw"] = W.get("wait_yaw", rig.global_rotation.y)
		var f: Vector3 = W.o + W.s * float(W.sp) * (float(bd.len) * 0.5 - 0.20) - c
		main.walk_to(who, [_plan(c)], func(): main.set_stand(who, "talk/idle", 0.3), atan2(f.x, f.z))
	elif W.has("wait_at"):
		main.walk_to(who, [_plan(W.wait_at)], func(): main.set_stand(who, "talk/idle", 0.3), float(W.wait_yaw))

# ---------------------------------------------------------------- the partner's hands on the far end
func _partner_hands():
	if who == "" or not main.S.has(who + "_node"): return
	var want := phase in ["place", "nail"] and not bd.is_empty()
	# 2026-12-23（ユーザー、試作349「大河が板を持っているように見えない」）: waiting for her, his palms were laid on the last board up
	# and read as a man feeling a wall. He has the next board up instead: its far end in his two hands at his chest, the other end
	# on the floor before her. ［板を取る］ is her lifting that end
	var next: Node3D = null
	if not want and (pre_ready if pre_on else (arrived and phase == "pick")) and not piles.is_empty() and not (piles[0].nodes as Array).is_empty(): next = piles[0].nodes[-1]
	if (want or next != null) and reach_r == null:
		grip = Node3D.new(); add_child(grip)
		reach_r = st._reach(who, null, Vector3.ZERO); reach_r.side = "r"
		reach_l = st._reach(who, null, Vector3.ZERO); reach_l.side = "l"
		for m8: MeshInstance3D in (main.S[who + "_node"] as Node).find_children("*", "MeshInstance3D", true, false):
			if m8.layers & 1: his[m8] = m8.layers; m8.layers = (m8.layers & ~1) | HIS
		# 2027-01-02: and his phone, lit, was still in the right one: a white glare over both hands, the board held by a hand that held something else. It is out of
		# sight while he has the wood; its light stays in the room, from his chest (without it the wall they work at was one flat dark)
		for m in (main.S[who + "_node"] as Node).find_children("*", "", true, false):
			if (m is MeshInstance3D and m.get_parent() is BoneAttachment3D and (String(m.name).ends_with("_scr") or String(m.name).contains("phone") or m.get_parent().find_child("torch", true, false) != null) or m is OmniLight3D and m.name == "screen") and m.visible: m.visible = false; phone_off.append(m)
			elif m is SpotLight3D and m.name == "torch": 
				phone_lt = m; phone_lt_at = m.position; m.light_energy *= 1.5
				var bm7 := m.get_node_or_null("beam") as Node3D
				if bm7 and bm7.visible: bm7.visible = false; phone_off.append(bm7)
	if is_instance_valid(phone_lt):
		var psk: Skeleton3D = phone_lt.get_parent().get_parent() as Skeleton3D
		if psk: phone_lt.global_position = psk.global_transform * psk.get_bone_global_pose(psk.find_bone("neck_01")).origin + psk.global_basis.z.normalized() * 0.16
	if reach_r == null: return
	if next != null:
		var L: float = piles[0].len; var bw: float = next.get_meta("w"); var sp := float(W.sp)
		var far: Vector3 = W.o + W.s * sp * (W.w * 0.5 + 0.16) + W.out * 0.40 + Vector3.UP * 1.06
		var up_y: float = (1.06 - bw * 0.5 - 0.02)
		var u: Vector3 = (W.s * sp * sqrt(maxf(L * L - up_y * up_y, 0.01)) + Vector3.UP * up_y).normalized()   # from her end up to his
		var v: Vector3 = (Vector3.UP - u * u.y).normalized()
		var x: Vector3 = u * sp   # (the mesh's length is along W.s: _board_tf)
		var want_tf := Transform3D(Basis(x, v, x.cross(v)), far - u * L * 0.5)
		next.global_transform = want_tf if not next.has_meta("up") and pre_on else next.global_transform.interpolate_with(want_tf, 1.0 - exp(-get_process_delta_time() * 6.0))
		next.set_meta("up", true)
		var tf := next.global_transform; var uu: Vector3 = tf.basis.x.normalized() * sp; var vv: Vector3 = tf.basis.y.normalized()
		var end: Vector3 = tf.origin + uu * (L * 0.5 - 0.10)
		# 2027-01-02（ユーザー「17…をなおして」、人物の体の一覧 17）: both hands lay open on it, one over the other, the right elbow folded the wrong way.
		# One closes over its upper edge, the other comes up under the lower one (handfix.gd)
		if board_hold == null or not is_instance_valid(board_hold):
			board_hold = load("res://scripts/handfix.gd").new(); board_hold.name = "board_hold"; board_hold.kind = "board"; board_hold.amount = 0.0; board_hold.hand = 0.90; board_hold.spread = 0.12; reach_r.get_parent().add_child(board_hold)
		board_hold.top_r = sp * (W.s as Vector3).cross(W.out).y > 0.0
		# 2027-01-02（ユーザー「大河の手が大きくない？」）: measured it is a man's hand, but in the print the hand, the forearm behind it and the board's end were one
		# blue and read as one great hand. The torch's light comes back off the wood onto his skin (on him alone): the hands are cut out from the board
		if hand_lt == null or not is_instance_valid(hand_lt):
			hand_lt = OmniLight3D.new(); hand_lt.name = "hand_lt"; hand_lt.omni_range = 0.65; hand_lt.light_energy = 0.0; hand_lt.light_color = Color(1.0, 0.90, 0.78); hand_lt.light_specular = 0.0; hand_lt.light_cull_mask = HIS; add_child(hand_lt)
		hand_lt.global_position = tf.origin + uu * (L * 0.5 - 0.02) + W.out * 0.34 + Vector3.UP * 0.20; hand_lt.light_energy = move_toward(hand_lt.light_energy, HAND_LT, 0.05)
		board_hold.board = {"tf": tf, "len": L, "w": bw, "sp": sp, "out": W.out}
		for r in [reach_r, reach_l]: r.w = move_toward(r.w, 0.0, 0.06)
	if is_instance_valid(board_hold): board_hold.amount = move_toward(board_hold.amount, 1.0 if next != null else 0.0, 0.06)
	if next == null and is_instance_valid(hand_lt): hand_lt.queue_free(); hand_lt = null
	if next != null: pass
	elif want:
		var far := _board_pt(float(W.sp) * 0.92, 0.0)
		var u := Vector2(cos(float(bd.tilt)), sin(float(bd.tilt))); var v := Vector2(-u.y, u.x)
		# the palms flat on it, the fingers up; what is given is the wrist's place: a palm's length below and its own thickness off the wood
		for q in [reach_r, reach_l]: q.palm_up = true; q.palm_dir = -W.out; q.flat_dir = Vector3.UP * 0.9 - (W.s as Vector3) * float(W.sp) * 0.25; q.palm_sign = -1.0; q.open_hand = true
		# the hand on the board's middle side a shoulder's width in and high, the other at the very end and low
		var in_r := (-(W.s as Vector3) * float(W.sp)).dot((-(W.out as Vector3)).cross(Vector3.UP)) > 0.0
		var hi: Node = reach_r if in_r else reach_l; var lo: Node = reach_l if in_r else reach_r
		hi.target = _at(far + v * float(bd.w) * 0.16 - u * float(W.sp) * 0.30, float(bd.proud)) + W.out * 0.028 - Vector3.UP * 0.07
		lo.target = _at(far - v * float(bd.w) * 0.16 - u * float(W.sp) * 0.02, float(bd.proud)) + W.out * 0.028 - Vector3.UP * 0.07
		reach_r.w = move_toward(reach_r.w, 1.0, 0.06); reach_l.w = move_toward(reach_l.w, 1.0, 0.06)
	else:
		reach_r.w = move_toward(reach_r.w, 0.0, 0.06); reach_l.w = move_toward(reach_l.w, 0.0, 0.06)

func _hands_off():
	for r in [reach_r, reach_l]:
		if r != null and is_instance_valid(r): r.queue_free()
	if is_instance_valid(board_hold): board_hold.queue_free()
	for b in phone_off: if is_instance_valid(b): b.visible = true
	if is_instance_valid(phone_lt): phone_lt.position = phone_lt_at; phone_lt.light_energy /= 1.5
	phone_off = []; phone_lt = null
	if is_instance_valid(hand_lt): hand_lt.queue_free()
	for m8 in his: if is_instance_valid(m8): m8.layers = his[m8]
	his = {}; hand_lt = null
	reach_r = null; reach_l = null; board_hold = null

# ---------------------------------------------------------------- the storm behind the window
func _light():
	if is_instance_valid(bolt): bolt.queue_free()
	bolt = SpotLight3D.new(); bolt.light_color = Color(0.78, 0.84, 1.0); bolt.light_energy = 0.0
	bolt.spot_range = 7.0; bolt.spot_angle = 38.0; bolt.shadow_enabled = true; bolt.light_volumetric_fog_energy = 0.0
	add_child(bolt)
	var c: Vector3 = W.o + Vector3.UP * 1.5
	bolt.look_at_from_position(c - W.out * 2.2 + Vector3.UP * 1.2, c + W.out * 2.0 - Vector3.UP * 0.9, Vector3.UP)
	flash_t = 2.5
	# the partner's phone, set on the sill beside them, its torch on the window (原案の試作98：照らしている): without it the
	# boards were black (only the lightmap lights the room at 20:00, and her boards are not in it)
	if is_instance_valid(torch): torch.queue_free()
	torch = SpotLight3D.new(); torch.light_color = Color(0.86, 0.9, 1.0); torch.light_energy = 2.2
	torch.spot_range = 3.5; torch.spot_angle = 50.0; torch.spot_attenuation = 1.2; torch.shadow_enabled = true; torch.light_volumetric_fog_energy = 0.0
	# 試作313 #9: the torch lights her arm and hammer as it lights the board (left out of it, they went black at night); they
	# cast no shadow on the board (story.gd _ham_hand), which is what made the dark blot over the nail
	add_child(torch)
	var tp: Vector3 = W.o + W.s * float(W.sp) * (W.w * 0.5 + 0.45) + W.out * 0.55 + Vector3.UP * 1.15
	torch.look_at_from_position(tp, W.o + Vector3.UP * 1.45 - W.s * float(W.sp) * 0.15, Vector3.UP)
	# 2027-01-02: that is where he stands with his arms up: it was 10 cm from his armpit, two white blots on a dark shirt that read as holes. It lights
	# everything but him (HIS); his shadow still falls on the boards (moved clear of him, it turned them from blue to orange)
	torch.name = "wall_torch"; torch.light_cull_mask = 1 | 4 | (1 << 19)     # the room, what is outside, her arm and hammer (he is in 2, 10, 12 and 13 as well)

var torch: SpotLight3D

func _light_tick(dt: float):
	if not is_instance_valid(bolt) and beams.is_empty(): return
	flash_t -= dt; flash_age += dt
	if flash_t <= 0.0:
		flash_t = randf_range(7.0, 12.0); flash_age = 0.0
		if on: get_tree().create_timer(randf_range(0.6, 1.6)).timeout.connect(func(): Sound.one(self, ["thunder1", "thunder2", "thunder3"][randi() % 3], -16.0))
	var p := func(x: float, c: float, w: float) -> float: return exp(-pow((x - c) / w, 2.0))
	var f: float = p.call(flash_age, 0.0, 0.035) + 0.6 * p.call(flash_age, 0.12, 0.03) + 0.25 * p.call(flash_age, 0.3, 0.05)
	if is_instance_valid(bolt): bolt.light_energy = 18.0 * f if on else 0.0
	for b in beams:
		# 2026-12-11（ユーザー、試作321 #10「窓の隙間から射してくる光は、雷がなったときだけにする？」）: no standing glow, the flash only
		if is_instance_valid(b): (b.material_override as ShaderMaterial).set_shader_parameter("k", 0.35 * f)

const BEAM_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add;
uniform float k = 0.03;
void fragment() {
	float along = UV.y;
	ALBEDO = vec3(0.8, 0.86, 1.0);
	ALPHA = k * (1.0 - along) * (1.0 - along);
}
"""

# a streak of the outside's light through one gap, out across the room and down
func _beam(a: Vector2, b: Vector2):
	beams.append(beam_mesh([_at(a, -TH), _at(Vector2(b.x, a.y), -TH), _at(b, -TH), _at(Vector2(a.x, b.y), -TH)], W.out, W.s, main))

static func beam_mesh(c: Array, out: Vector3, s: Vector3, parent: Node) -> MeshInstance3D:
	var dir: Vector3 = (out * 1.0 - Vector3.UP * 0.42 + s * 0.12).normalized() * 2.4
	var mid: Vector3 = (c[0] + c[2]) * 0.5
	var stl := SurfaceTool.new(); stl.begin(Mesh.PRIMITIVE_TRIANGLES)
	var far := []
	for q in c: far.append(mid + dir + ((q as Vector3) - mid) * 1.6)
	for i in 4:
		var j := (i + 1) % 4
		for v in [[c[i], 0.0], [c[j], 0.0], [far[j], 1.0], [c[i], 0.0], [far[j], 1.0], [far[i], 1.0]]:
			stl.set_uv(Vector2(0.0, float(v[1]))); stl.add_vertex(v[0])
	var m := MeshInstance3D.new(); m.mesh = stl.commit()
	var sm := ShaderMaterial.new(); var sh := Shader.new(); sh.code = BEAM_SHADER; sm.shader = sh
	m.material_override = sm; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m

# ---------------------------------------------------------------- what stays in the house
func _record(gaps: Array, open: float):
	var f: Dictionary = Engine.get_meta("night_flags", {})
	var all: Array = f.get("mio_boards", [])
	var rec := {"key": W.key, "env": W.env, "open": open, "boards": [], "nails": [], "scars": [], "gaps": []}
	for b in placed:
		rec.boards.append({"tf": (b.node as Node3D).global_transform, "len": b.len, "w": b.w, "loose": b.get("loose", false)})
		for nl in b.get("nails", []):
			if is_instance_valid(nl.n): rec.nails.append((nl.n as Node3D).global_transform)
	for s in scars: if is_instance_valid(s.node): rec.scars.append((s.node as Node3D).global_transform)
	for g in gaps: rec.gaps.append([_at(g[0], -TH), _at(Vector2(g[1].x, g[0].y), -TH), _at(g[1], -TH), _at(Vector2(g[0].x, g[1].y), -TH), W.out, W.s])
	all.append(rec)
	f["mio_boards"] = all
	f["mio_bent"] = int(f.get("mio_bent", 0)) + bent_n
	f["mio_dents"] = int(f.get("mio_dents", 0)) + miss_n
	Engine.set_meta("night_flags", f)
	# from here on the house's own nodes: named board_* so later chapters' finders (ch3 seams, ch5 boards) see them
	var root: Node3D = main.S.env_node
	var i := 0
	for b in placed:
		var n: Node3D = b.node
		var gt := n.global_transform
		n.get_parent().remove_child(n); root.add_child(n); n.global_transform = gt
		n.name = "board_mio_%s_%d" % [W.key.replace(".", "_"), i]; i += 1
	for s in scars:
		if not is_instance_valid(s.node) or (s.node as Node).get_parent() != self: continue
		(s.node as Node3D).reparent(root, true); (s.node as Node).name = "mio_dent"

# later chapters (main.gd, the whole house with the boards up): her boards in place of the house's own on her windows
static func apply(m: Node):
	var f: Dictionary = Engine.get_meta("night_flags", {})
	var all: Array = f.get("mio_boards", [])
	if all.is_empty() or not m.S.has("env_node"): return
	var root: Node3D = m.S.env_node
	if root.find_child("mio_boards", false, false) != null: return
	var holder := Node3D.new(); holder.name = "mio_boards"; root.add_child(holder)
	var bmat: Material = null
	for mi in root.find_children("board_*", "MeshInstance3D", true, false):
		bmat = board_mat((mi as MeshInstance3D).get_active_material(0))
		break
	var steel := StandardMaterial3D.new(); steel.albedo_color = Color(0.09, 0.09, 0.1); steel.metallic = 0.2; steel.roughness = 0.55
	var dent := StandardMaterial3D.new(); dent.albedo_color = Color(0.16, 0.11, 0.07, 0.85); dent.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var hid := 0
	for rec in all:
		for nm in rec.env:
			var e := root.find_child(String(nm), true, false) as Node3D
			if e: e.visible = false; e.name = "old_" + String(nm); hid += 1   # (not board_* any more: the finders take hers)
		var i := 0
		for b in rec.boards:
			var n := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(float(b.len), float(b.w), TH); n.mesh = bm; n.material_override = bmat; n.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
			n.name = "board_mio_%s_%d" % [String(rec.key).replace(".", "_"), i]; i += 1
			holder.add_child(n); n.global_transform = b.tf
			if b.loose: n.set_meta("loose", true)
		for tf in rec.nails:
			var nail := Node3D.new(); holder.add_child(nail); nail.global_transform = tf
			var sh := MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = 0.0034; cy.bottom_radius = 0.0034; cy.height = 0.06
			sh.mesh = cy; sh.material_override = steel; sh.rotation.x = PI / 2; sh.position = Vector3(0, 0, -0.03); nail.add_child(sh)
			var hd := MeshInstance3D.new(); var cy2 := CylinderMesh.new(); cy2.top_radius = 0.0095; cy2.bottom_radius = 0.0095; cy2.height = 0.003
			hd.mesh = cy2; hd.material_override = steel; hd.rotation.x = PI / 2; nail.add_child(hd)
		for tf in rec.scars:
			var q := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(0.026, 0.018); q.mesh = qm; q.material_override = dent
			holder.add_child(q); q.global_transform = tf
	# the light through what she left open: with the lightning (main.lights.bolt), and at 4:30 the dawn, steady
	var tk = load("res://scripts/boarding.gd").new()
	tk.name = "mio_light"; tk.main = m; holder.add_child(tk)
	for rec in all:
		for g in rec.gaps: tk.beams.append(beam_mesh(g.slice(0, 4), g[4], g[5], holder))
	print("BOARDS applied %d windows of hers, %d streaks, %d of the house's boards hidden (of %d named)" % [all.size(), tk.beams.size(), hid, all.reduce(func(a, r): return a + r.env.size(), 0)])

func _process(_dt: float):
	if st != null or main == null: return   # (the 20:00 one is ticked by story.gd)
	var k := 0.0   # (#10: the lightning only; the dawn at 4:30 stays)
	if main.TIME == "t0430": k = 0.09
	elif main.lights.has("bolt") and is_instance_valid(main.lights.bolt): k += 0.35 * clampf(float(main.lights.bolt.light_energy) / 22.0, 0.0, 1.0)
	for b in beams:
		if is_instance_valid(b): (b.material_override as ShaderMaterial).set_shader_parameter("k", k)

# ---------------------------------------------------------------- the unattended run: a fair hand, with one long swing
var dm_hold := 0.0
func _demo_held(dt: float) -> bool:
	dm_t += dt
	match phase:
		"pick":
			# look down at the middle pile (the fitting length), then take it
			var i := 0
			if piles[i].nodes.is_empty(): _end_window(); return false
			var cam: Camera3D = player.get_node("Head/Camera")
			var to: Vector3 = (piles[i].at as Vector3) - cam.global_position
			player.yaw = lerp_angle(player.yaw, atan2(-to.x, -to.z), 0.1)
			player.pitch = lerpf(player.pitch, atan2(to.y, Vector2(to.x, to.z).length()), 0.1)
			if dm_t > 1.2 and pile_hi == i: dm_t = 0.0; return true
			if dm_t > 2.5: dm_t = 0.0; _take(i)
		"place":
			if dm_t > 1.4:
				dm_t = 0.0; bd.s = -float(W.deer) * 0.14; bd.h = _lowest_open() + float(bd.w) * 0.5 - 0.015; bd.tilt = deg_to_rad(0.8) * (1.0 if placed.size() % 2 else -1.0)
				_place_pose(); _set_board()
		"nail":
			if nail_cur.is_empty(): return false
			if float(nail_cur.sunk) <= 0.0 and not nail_cur.has("dm"):
				nail_cur["dm"] = true
				# the end that has no good nail yet, right at its end (over the frame)
				var e := -float(W.sp)
				for n2 in nails:
					if not bool(n2.bent) and signf((n2.p as Vector2).x - float(bd.s)) == e: e = -e
				var u := Vector2(cos(float(bd.tilt)), sin(float(bd.tilt)))
				aim = Vector2(bd.s, bd.h) + u * e * (float(bd.len) * 0.5 - 0.025); _clamp_aim()
			if float(nail_cur.sunk) > 0.0:   # once it is started the hammer goes to its head (one blow beside it on the third board, to show the dent)
				aim = (nail_cur.p as Vector2) + (Vector2(0.0, 0.024) if placed.size() - int(W.get("pre", 0)) == (1 if W.has("pre") else 2) and nails.is_empty() and miss_n == 0 else Vector2.ZERO)
			var long: bool = placed.size() == (int(W.pre) if W.has("pre") else 1) and nails.is_empty()   # one bent nail, to show it
			var want := 1.3 if long and float(nail_cur.sunk) <= 0.0 else 0.6
			if swing == "ready" and dm_t > 0.5: dm_t = 0.0; dm_hold = 0.0; return true
			if swing == "raise":
				dm_hold += dt
				return dm_hold < want
	return false
