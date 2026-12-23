## ステップ F：第3章「隔離」 0時〜3時半の前（docs/資料/第3章の設計_2026-11-16.md）。台詞は story/ch3.txt。
## 家まるごとの23時の光（発電機の電球、ランタン、ろうそく、板の窓）で動く。main.gd が play="ch3" で作り、終わると第4章へ。
##
## 零時：地下から上がってきた大河。真琴が傷を素手で押さえる。桐生「四時間か」。言えたはずの一言の所は（沈黙）。大河は自分で
##   地下へ下り、閂をかける。澪は手すりの定点のカメラのテープを替える。
## 零時半：目張り。隙間ごとに風の音がその場所から鳴り、真琴のろうそくの炎がそちらへ傾く。Ｅでテープ。5か所。玄関の下は貼れない。
## 一時：区切り（2026-11-18 レビュー5）。時計は止まり、家を歩ける。台所の真琴、地下の扉越しの大河、二階の桐生と一度ずつ話せる。
##   二階へ毛布を取りに。寝室3つと洗面所の物を調べられる（澪の証言が出る）。毛布を持って玄関で「座る」と一時半へ。
## 一時半〜三時：扉の番。玄関の上がり框に毛布で座ったまま、見る・聞くだけ。音のするほうを見て Ｅ で証言の文。
##   二時、桐生が下りてきてカメラを外し、「俺でもだ」と出ていく。鍵を閉めるのはプレイヤー。二時半、ノックと欠けた声。三時、裏で何かが鳴る。
extends "res://scripts/story.gd"
const Sound = preload("res://scripts/sound.gd")

const F2 := 2.75                       # the upstairs floor (house4: H1 2.45 + .3)
const ZBASE := -2.45                   # the cellar's floor
# where they stand at midnight (plan metres), and whom they face
# 試作340（中断した直しの見直し 12-22「横並びは集合写真に見える。傷を調べる手元を画の中心にする」）: from where Mio stands the
# cut arm is in the middle: Makoto side on at the left, Taiga at the right, three quarters to Mio, the arm held out
# between them in the light of Makoto's phone; that light, coming back off the arm, is what their faces are seen by.
# Kiryu stands in the dark at the back of the hall, between the two, and comes half a step out when he speaks
const AT0 := {"taiga": [5.02, 5.98], "makoto": [4.36, 5.84], "kiryu": [4.62, 7.25]}
const KR0_NEAR := [4.66, 6.72]
# 試作278（ユーザー点検2「零時・23時・3時半の構図を、一点透視の廊下から外す」2026-11-23）: she stood in the hall's middle
# (4.55, 4.25) and looked up it: the walls ran to a point behind Taiga. Now at the west wall, a step from Makoto, turned to
# the cellar doorway at 45°: the doorway and the two in it side on, the hall only a sliver at the right
const MIO0 := [4.4, 4.5]
var face_lights := []
const MIO0_LOOK := [4.7, 5.9]
const TAIGA_DOWN := [[5.5, 5.75, 0.0], [5.5, 5.55, 0.0], [5.5, 2.65, ZBASE], [5.5, 2.1, ZBASE]]
const CAM_Y := 2.85                    # the small camera on the handrail (story.gd _house_ready)
# the gaps (plan x, y, z of the tape; the sound comes from there) and what the transcript calls them
const GAPS := [
	{"key": "g1", "at": [2.6, 0.13, 1.45], "n": [0, 1], "name": "板の隙間", "snd": "ch3_gap1"},     # the living room's front window
	{"key": "g2", "at": [0.13, 6.2, 1.5], "n": [1, 0], "name": "板の隙間", "snd": "ch3_gap2"},      # the dining room's west window
	{"key": "g3", "at": [7.4, 7.87, 1.5], "n": [0, -1], "name": "板の隙間", "snd": "ch3_gap3"},     # the kitchen's north window
	{"key": "g4", "at": [9.87, 6.2, 1.55], "n": [-1, 0], "name": "換気口", "snd": "ch3_gap4"},      # the kitchen's small east window
	{"key": "g5", "at": [9.96, 5.30, 1.0], "n": [-1, 0], "name": "勝手口の縁", "snd": "ch3_gap5"},   # the back door's edge
]
const FRONT_GAP := [5.0, 0.08, -0.1]   # under the front door: it stays
const FRONT_DOOR := [5.0, 0.03, 1.0]
const SIT_AT := [5.0, 1.62]            # the step up from the genkan, the door before her
const SIT_EYE := 0.84
const KNEEL_EYE := 1.0   # 試作315 #14: on her knees at the door (near, ear)
const STAND_EYE := 1.52
# upstairs: what she can look at, and the block it gives (the node in env.glb gives the place; the plan point if not found)
const UP_ITEMS := [
	["blanket", "bed1b_blanket", [1.2, 3.62, F2 + 0.6], "毛布", "二階.毛布"],
	["hoodie", "natsuki_hoodie", [1.25, 0.6, F2 + 0.66], "上着", "二階.上着"],
	["bag_n", "bag_natsuki", [2.75, 0.55, F2 + 0.15], "鞄", "二階.夏希の鞄"],
	["bag_m", "bag_mio", [2.55, 3.85, F2 + 0.2], "鞄", "二階.澪の鞄"],
	["window", "", [1.5, 0.06, F2 + 1.3], "窓", "二階.窓"],
	["makeup", "makeup_box", [3.6, 5.0, F2 + 0.78], "道具箱", "二階.メイク道具"],
	["case", "case_cam", [2.6, 4.65, F2 + 0.18], "ケース", "二階.カメラのケース"],
	["shiori", "bag_taiga", [1.0, 6.15, F2 + 0.28], "鞄", "二階.しおり"],
	["food", "crew_crate", [2.55, 6.05, F2 + 0.22], "箱", "二階.食料"],
	["torch", "torch_kiryu", [2.85, 4.75, F2 + 0.36], "懐中電灯", "二階.懐中電灯"],
	["sweets", "bag_makoto", [7.3, 0.5, F2 + 0.2], "鞄", "二階.お菓子"],
	["reflector", "makoto_reflector", [9.9, 3.75, F2 + 0.33], "レフ板", "二階.レフ板"],
	["bath", "bath_water", [9.2, 7.27, F2 + 0.5], "風呂", "二階.風呂"],
	# 試作232（ユーザー「調べられるようにしたい」「人が住んでいる感」。台詞は筋のスレッドと合わせた 2026-11-20）
	["mark", "", [6.02, 2.93, F2 + 1.51], "壁の跡", "二階.四角い跡"],
	["note_n", "", [2.51, 0.88, F2 + 0.02], "ノート", "二階.撮影ノート"],
	["book_m", "", [7.11, 1.04, F2 + 0.05], "本", "二階.看護の教科書"],
	["tapes_k", "", [3.11, 4.51, F2 + 0.06], "テープ", "二階.映画"],
	["batt_t", "", [1.55, 6.38, F2 + 0.04], "電池", "二階.備え"],
	["photo", "", [4.03, 5.275, 1.54], "写真", "廊下.写真"],
]
# 試作232: in 零時半 (the tape round with Makoto) the hall's photograph, and a word with Makoto, once each
const HALL_PHOTO := [4.03, 5.275, 1.54]
var photo_said := false
var mk_seal_said := false
# what she can turn to while she keeps the door (plan points), the word under the frame, and the block
const SOUNDS := {
	"door": [[5.0, 0.03, 0.5], "扉", "扉の番.音.扉"],
	"gen": [[5.5, 5.6, 0.5], "発電機", "扉の番.音.発電機"],
	"car": [[4.14, 0.0, 1.1], "外", "扉の番.音.車"],
	"cellar": [[5.5, 5.6, 0.9], "地下", "扉の番.音.地下"],
	"cough": [[5.5, 3.6, 2.4], "二階", "扉の番.音.咳"],
	"steps": [[5.5, 3.6, 2.4], "二階", "扉の番.音.足音"],
	"knock": [[5.0, 0.03, 1.2], "扉", "扉の番.音.ノック"],
	"back": [[5.0, 7.6, 1.0], "裏", "扉の番.音.裏"],
}

var stage := "card"     # card | t0 | tape | seal | up | back | watch | t2 | lock | flow | end
var card: Control
var card_t := 0.0
var card_mute := false
var card_vol := 0.0   # (the player's VOLUME, title.gd _apply_vol)
var card_next := ""
var t_stage := 0.0
var flow: Array = []
var fi := 0
var flow_key := ""
var flow_after := ""
var dn                         # doors.gd
var front_leaf: MeshInstance3D
var door_rest := 0.0
var door_pos := Vector3.ZERO
var knock_ts: Array = []
var gaps := []                 # {key, at (Godot), player, sealed, tape}
var sealed_n := 0
var mio_n := 0                  # the ones she taped herself (2026-12-10: three of the five)
var seal_order: Array = []     # 第5章 peels them in this order
var front_seen := false
var cellar_said := false
var candle: Node3D
var flame: Node3D
var candle_light: OmniLight3D
var up_items := {}             # key -> {pos, name, block, seen}
var has_blanket := false
var blanket_view: MeshInstance3D
var shiori: MeshInstance3D
var car_glow: OmniLight3D
var s_heard := {}                # sound key -> the clock it was last s_heard (what she can turn to)
var said := {}                 # blocks already said once
var tes_t := -1.0              # an answer being typed at the top left
var tes_text := ""
var tes_lb: Label
var silence_t := -1.0
var silence_lb: Label
var silence_len := 9.0
var kiryu_tally: Node3D
var sit_tw: Tween
var demo3 := false
var demo_steps: Array = []
var ds := 0
var dwait := 0.0
var follow_t := 0.0
var wind_dim := {}             # gap key -> fading out (s)
var look_at_k := ""
var start_at := "t0"
# 2026-11-20 練り直し（docs/資料/台本下書き_2026-11-20/ch3.txt）
var nail_lb: Label             # 0時: the line she can say in the silence
var cel_segs: Array = []       # 2時: at the barred door, [prompt, entries] in turn
var cel_i := 0
var barred: Dictionary = {}    # the barred door (out of doors.gd while she is at it: E is the story's here)
var grab_arms: Array = []
var ask_on := false            # 2時半: the questions through the door
var ask_left: Array = []       # indices into 【二時半.問い】's choose
var ask_sel := 0
var ask_q: Array = []          # what is said for the one asked (the flow waits)
var ask_hold := 0.0
var rule_on := false
var door_pos3 := "sit"         # sit | near | ear
var pos_tw: Tween
var rec230 := {}               # door_0230: the record 第8章 and 第11章 give back
var last_ask_t := 8.0
var doze_rect: ColorRect
var mirror_done := false

func _ready():
	player = main.player
	if not ("--keepflags" in OS.get_cmdline_user_args()):
		for fk in ["said_nail", "said_rule", "lean", "leaned", "door_0230", "talked_kiryu_1am", "talked_makoto_1am", "stay_watch", "stay_knock", "stay_air", "asked1_0", "asked1_1", "asked1_2", "asked1_3"]: if get_flag(fk, null) != null: set_flag(fk, null)   # 2026-11-21 (review): this chapter played again keeps none of its last run
	font = Type.say()
	u = get_viewport().get_visible_rect().size.y / 1080.0
	offscreen = ["ラジオ", "大河"]   # 大河's lines from behind the cellar door keep his name (the midnight ones are said in the hall: the rule shows it once)
	_load_file("ch3")
	T1_TALK = {}
	_page()
	_lookers()
	main.generator(true)
	for e in main.torches:
		if is_instance_valid(e[0]): (e[0] as Node3D).visible = false
	main.phones(false)
	_hide("natsuki")   # she is in the car (her collider goes too)
	if main.S.has("natsuki_node"): (main.S.natsuki_node as Node3D).visible = false
	main.TALK = {}
	_night_cam()
	_gaps()
	_candle()
	_up_items()
	_car_glow()
	call_deferred("_front_door_mine")
	demo3 = "--demo" in OS.get_cmdline_user_args() or DEMO_HOUSE
	if "--ch3map" in OS.get_cmdline_user_args(): _map.call_deferred()
	demo_on = demo3
	start_at = "t0"; var start := "t0"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ch3pose="): pose_dbg = Array(a.substr(10).split(",")).map(func(x): return float(x))   # check stills: upstairs, she stands here (plan x, y, yaw°)
		if a.begins_with("--ch3at="): start = a.substr(8); start_at = start     # check stills and the playthrough of one part: t0 | seal | up | watch | t2 | t230 | t3
	if main.CH3_AT != "": start = main.CH3_AT; start_at = start; main.CH3_AT = ""   # the index's 2時半の扉 (main.gd INDEX)
	var c: Array = D.lines("三.カード")
	card = main.make_card(self, [[c[0], 46, 40], [c[1], 150, 90], [c[2], 36, 0]], Type.card())
	card_t = 2.75; card_next = start; card_mute = true
	if start != "t0": card_t = 0.3
	_place_for(start)
	print("STORY ch3 start=", start)

static func _load_file(file: String):
	D.load_all()
	if D.blocks.has("三.カード"): return
	var p := "res://story/%s.txt" % file
	if not FileAccess.file_exists(p): print("SCRIPT ERROR 台本: no file ", p); return
	var key := ""
	for raw in FileAccess.get_file_as_string(p).split("\n"):
		var ln := String(raw).strip_edges()
		if ln == "" or ln.begins_with("//"): continue
		if ln.begins_with("【") and ln.ends_with("】"): key = ln.substr(1, ln.length() - 2); D.blocks[key] = []
		elif key != "": D.blocks[key].append(String(raw).rstrip(" \t\r"))

# ---------------------------------------------------------------- the stage
func _face(from: Array, to: Array) -> float:
	return atan2(to[0] - from[0], to[1] - from[1])

# a person turns on the spot to a plan point (their feet stay)
func _turn_plan(k: String, to: Array, sec := 0.8):
	var r: Node3D = main._rig_of(k)
	if r == null: return
	var d: Vector3 = gp(to[0], to[1], 0.0) - r.global_position
	var yaw := atan2(d.x, d.z)
	create_tween().tween_property(r, "rotation:y", r.rotation.y + wrapf(yaw - r.rotation.y, -PI, PI), sec).set_trans(Tween.TRANS_SINE)

func _put(k: String, at: Array, yaw: float, z := 0.0):
	if main.S.has(k + "_node"):
		main.place_person(k, [at[0] - 4.8, 6.3 - at[1], z], yaw)
		_rig(k).visible = true

func _rig(k: String) -> Node3D:
	return main._rig_of(k)

func _hide(k: String):
	if main.S.has(k + "_node"):
		_rig(k).visible = false
		if main.S.has(k + "_col"): (main.S[k + "_col"] as Node3D).global_position = Vector3(0, -50, 0)

# 試作282（ユーザー「桐生がパッと消えた」「真琴がパッと出る」）: a person put away at the end of a walk goes only when she
# cannot see them: in her frame (and not behind her), they wait there till she looks away
func _seen(k: String) -> bool:
	var r := _rig(k)
	if r == null or not r.visible: return false
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null: return false
	for h in [0.3, 1.0, 1.6]:
		var p: Vector3 = r.global_position + Vector3(0, h, 0)
		if cam.is_position_in_frustum(p) and cam.global_position.distance_to(p) < 14.0: return true
	return false

func _hide_unseen(k: String, then := Callable()):
	if not _seen(k) or card_t > 0.0:
		_hide(k)
		if then.is_valid(): then.call()
		return
	get_tree().create_timer(0.3).timeout.connect(_hide_unseen.bind(k, then))

func _plan_of(n: Node3D) -> Array:
	return [n.global_position.x + 4.8, n.global_position.z + 6.3]

func _look_from(a: Array, b: Array, eye := 1.52, bz := 1.3):
	var to: Vector3 = gp(b[0], b[1], bz) - (gp(a[0], a[1], 0.0) + Vector3(0, eye, 0))
	player.yaw = atan2(-to.x, -to.z); player.pitch = asin(clampf(to.normalized().y, -1.0, 1.0))

func _stand(eye: float):
	player.eye_height = eye; player.get_node("Head").position.y = eye

# 2026-11-17 夜（ユーザー「ここ、立ち上がるアクション入れよう」）: from the floor to her feet: the head goes forward over
# the knees first, then up (a hand on the wall), the blanket's sound; she can walk once she is up
func _stand_up():
	var e0: float = player.eye_height
	var p0: float = player.pitch
	player.move_enabled = false
	Sound.one(self, "ch3_blanket", -16.0, player.global_position)
	var tw := create_tween()
	tw.tween_method(func(k: float):
		var lean := sin(k * PI)                                   # forward, then back upright
		_stand(lerpf(e0, STAND_EYE, smoothstep(0.15, 1.0, k)) - 0.08 * lean)
		player.pitch = p0 - deg_to_rad(16.0) * lean
		player.get_node("Head").position.z = -0.12 * lean, 0.0, 1.0, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func(): player.get_node("Head").position.z = 0.0; player.move_enabled = true)

func _place_for(st: String):
	match st:
		"t0", "tape":
			for k in AT0:
				var to: Array = MIO0
				if k == "taiga": to = [(AT0.makoto[0] + MIO0[0]) * 0.5, (AT0.makoto[1] + MIO0[1]) * 0.5]
				elif k == "makoto": to = AT0.taiga
				_put(k, AT0[k], _face(AT0[k], to))
				main.set_stand(k, "talk/idle", 0.0)
			player.global_position = gp(MIO0[0], MIO0[1], 0.0); _look_from(MIO0, MIO0_LOOK, 1.52, 1.22)
			if face_lights.is_empty():
				main.phones(true, ["makoto"]); main.phones(false, ["kiryu", "taiga"])
				var wl := WoundLight.new(); wl.ch = self; add_child(wl); face_lights.append(wl)
		"seal":
			for fl in face_lights:
				if is_instance_valid(fl): fl.queue_free()
			face_lights.clear()
			main.phones(false, ["kiryu", "makoto"])
			_hide("taiga"); _put("kiryu", [1.6, 1.2], _face([1.6, 1.2], [1.9, 1.85]))   # in the living room by the lantern
			main.set_stand("kiryu", "talk/sit_b", 0.0)
			_put("makoto", [4.75, 6.1], _face([4.75, 6.1], [4.6, 5.0])); main.set_stand("makoto", "talk/idle", 0.0)
			player.global_position = gp(4.6, 5.1, 0.0); _look_from([4.6, 5.1], [4.75, 6.1])
		"up":
			sealed_n = 5
			for gq in gaps: _seal(gq, true)
			_place_one()
			player.global_position = gp(4.75, 1.9, 0.0); _look_from([4.75, 1.9], [5.5, 3.5])
		"watch", "t2", "t230", "t3":
			_hide("taiga"); _hide("makoto")
			_put("kiryu", [1.6, 1.2], 0.0); main.set_stand("kiryu", "talk/sit_b", 0.0)
			if st != "t2": _hide("kiryu")
			sealed_n = 5; has_blanket = true
			for gq in gaps: _seal(gq, true)
			_sit()

# 一時 (2026-11-18 レビュー5): where they are while the clock stands: Makoto in the kitchen with the candle, Kiryu on the
# landing upstairs taping its window, Taiga behind the barred door (a voice only)
const KR_HALL := [4.35, 3.7]           # 試作176 A14: Kiryu in the hall at 0:30, a step off Mio (4.6, 5.1), before he goes up
# 試作340（中断した直しの見直し「長く立つ所では、ろうそくを台に置く。持つのは歩くときと手渡すときだけ」）: at one her candle
# stands on the kitchen's counter and she by it, her hands her own (minutes with it held before her froze her whole pose)
const MK_ONE := [6.98, 6.98]
const CANDLE_ONE := [6.55, 7.37, 0.885]   # (the counter's front edge, clear of the kettle: before her and to her right, half her face in it)
const KR_ONE := [4.9, 7.5]
const CELLAR_DOOR := [5.5, 5.62]
func _place_one():
	_hide("taiga")
	_put("makoto", MK_ONE, _face(MK_ONE, [5.7, 6.2])); main.set_stand("makoto", "talk/idle", 0.0)
	mk_at = "one"; mk_going = ""
	_candle_put(gp(CANDLE_ONE[0], CANDLE_ONE[1], CANDLE_ONE[2]), true)
	# 2026-11-27（ユーザー赤字 #200「壁に向かって何をしているのかが謎。最初から正面向いているでいいかな？」）: he faces the stair
	# head, where Mio comes up (it was the window wall)
	_put("kiryu", KR_ONE, _face(KR_ONE, [5.5, 5.7]), F2); main.set_stand("kiryu", "talk/idle", 0.0)
	_fidget("kiryu", KR_ONE)

# 2026-12-21（ユーザー、試作338「人が写っているところはその動きも含めて…つぶさに見て」; 1時 Kiryu waited on the landing for
# three minutes in one pose, arms straight down, fingers spread）: while he waits there with nothing in his hands, now and then
# he shifts into the thinking stand (a hand up to his face) and back, at uneven times. Stops once he has been moved on
func _fidget(k: String, at: Array):
	if "--nofidget" in OS.get_cmdline_user_args(): return
	var wait := randf_range(9.0, 16.0)
	get_tree().create_timer(wait).timeout.connect(func():
		if not main.S.has(k + "_node") or main.walkers.has(k): return
		var rig: Node3D = main._rig_of(k)
		if rig == null or not rig.is_visible_in_tree(): return
		if Vector2(rig.global_position.x + 4.8 - float(at[0]), rig.global_position.z + 6.3 - float(at[1])).length() > 0.3: return
		var cur := String(main.stand_anim.get(k, ""))
		if cur == "talk/idle": main.set_stand(k, "talk/think", 0.8)
		elif cur == "talk/think": main.set_stand(k, "talk/idle", 0.8)
		else: return
		_fidget(k, at))

# the small camera on the handrail, recording (2026-11-15: always there by 20:00)
func _night_cam():
	_fixed_cam()
	fixed_cam.global_position = g([0.30, CAM_Y, _rail_z(CAM_Y) + 0.065])
	fixed_cam.rotation.y = 0.0
	var ta := _target_angles()
	fixed_cam.global_basis = Basis.from_euler(Vector3(ta[1], ta[0], 0.0), EULER_ORDER_YXZ)
	_rec3(true)

# the camera's own lamp and dot (no finder in this chapter: story._set_rec would reach for it)
func _rec3(on: bool):
	recording = on
	var l := fixed_cam.get_node_or_null("rec") as OmniLight3D
	if l: l.light_energy = 1.2 if on else 0.0
	var d := fixed_cam.get_node_or_null("recdot") as MeshInstance3D
	if d and d.material_override is StandardMaterial3D: (d.material_override as StandardMaterial3D).emission_energy_multiplier = 16.0 if on else 0.0

# the front door is this chapter's: locked (22時, Mio locked it), its gap the one that stays, opened for Kiryu at two
func _front_door_mine():
	await get_tree().physics_frame; await get_tree().physics_frame
	dn = main.get_node_or_null("Doors")
	if dn:
		for k in dn.doors.keys():
			if dn.doors[k].pivot == main.door_pivot: front_leaf = k; dn.doors.erase(k)
	if main.door_pivot:
		door_rest = float(main.S.get("door_rot", 0.0)); door_pos = main.S.get("door_rest", main.door_pivot.position)
		main.door_pivot.rotation.y = door_rest; main.door_pivot.position = door_pos
	main.set_meta("knock_by_scene", true)
	if dn: dn.open_key("door_kitchen")   # they have been through it all evening (the water, the candles): it stands open
	if start_at != "t0": _shut_key("door_cellar")
	if "--ch3map" in OS.get_cmdline_user_args(): _shut_key("door_cellar")

# ---------------------------------------------------------------- the gaps: where the wind gets in
func _gaps():
	_close_other_windows()
	var front := AudioStreamPlayer3D.new(); front.stream = Sound.stream("ch3_gapfront", true); front.unit_size = 1.6; front.max_db = 0.0
	front.volume_db = -8.0; add_child(front); front.global_position = gp(FRONT_GAP[0], FRONT_GAP[1], FRONT_GAP[2] + 0.1)
	if front.stream: front.play()
	for gd in GAPS:
		var p := AudioStreamPlayer3D.new(); p.stream = Sound.stream(gd.snd, true); p.unit_size = 1.4; p.max_db = 0.0
		p.volume_db = -60.0; p.attenuation_filter_cutoff_hz = 6000.0
		add_child(p); p.global_position = gp(gd.at[0], gd.at[1], gd.at[2])
		gaps.append({"key": gd.key, "at": gp(gd.at[0], gd.at[1], gd.at[2]), "n": gd.n, "name": gd.name, "player": p, "sealed": false, "tape": null})

# 2026-12-23（ユーザー「テープを止めていない窓は隙間がなかったと分かるように」）: on the windows that get no tape the boards lap over
# one another: no line of dark between them
func _close_other_windows():
	var n := 0
	for o in main.S.env_node.find_children("board_*", "MeshInstance3D", true, false):
		var m := o as MeshInstance3D
		if String(m.name).begins_with("board_cellar") or String(m.name).begins_with("board_mio"): continue
		var c := (m.global_transform * m.get_aabb()).get_center(); var near := false
		for gd in GAPS:
			var gc := gp(gd.at[0], gd.at[1], gd.at[2])
			if Vector2(gc.x - c.x, gc.z - c.z).length() < 0.95: near = true
		if near: continue
		var bs := m.global_transform.basis; var ax := 0
		for i in 3: if absf(bs[i].normalized().y) > absf(bs[ax].normalized().y): ax = i
		var sc := m.scale; sc[ax] *= 1.12; m.scale = sc; n += 1
	print("STORY ch3 lapped boards ", n)

func _seal(gq: Dictionary, quiet := false):
	if gq.sealed: return
	gq.sealed = true
	seal_order.append(gq.key)
	# the tape: a strip of grey cloth tape over the gap, on the boards' inside face
	var mi := MeshInstance3D.new(); var bm := BoxMesh.new()
	var along_x: bool = gq.n[0] == 0
	bm.size = Vector3(0.34 if along_x else 0.004, 0.05, 0.004 if along_x else 0.34)
	mi.mesh = bm
	var m := StandardMaterial3D.new(); m.albedo_color = Color(0.16, 0.16, 0.17); m.roughness = 0.55; m.metallic = 0.1
	mi.material_override = m; mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(mi)
	mi.global_position = gq.at + Vector3(gq.n[0] * 0.006, 0.0, gq.n[1] * 0.006)
	mi.rotation.z = randf_range(-0.06, 0.06)
	# 試作127（ユーザー「扉の縁に貼られていない」）: the strip stood 11 cm in front of the middle of the back door. Down the
	# seam on the latch side (plan y 5.35, hinge at 4.4): one strip on the leaf's inside face (plan x 9.98), one on the jamb
	if gq.key == "g5":
		bm.size = Vector3(0.003, 1.86, 0.065); mi.rotation.z = 0.0
		mi.global_position = gp(9.977, 5.318, 0.97)
		var j := MeshInstance3D.new(); var jb := BoxMesh.new(); jb.size = Vector3(0.05, 1.86, 0.003); j.mesh = jb
		j.material_override = m; j.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; mi.add_child(j)
		j.global_position = gp(9.958, 5.348, 0.97)
	gq.tape = mi
	if quiet:
		(gq.player as AudioStreamPlayer3D).stop()
	else:
		Sound.one(self, "ch3_tape", -4.0, gq.at)
		wind_dim[gq.key] = 0.0

# ---------------------------------------------------------------- Makoto's candle
func _candle():
	if not main.S.has("makoto_node"): return
	for kap in main.S.makoto_node.find_children("*", "AnimationPlayer", true, false):   # the kneel goes down and stays (ch5.gd _borrow_clips)
		if (kap as AnimationPlayer).has_animation_library("talk"):
			for nm in ["kneel", "kneel_up"]:
				var lib: AnimationLibrary = (kap as AnimationPlayer).get_animation_library("talk")
				if lib.has_animation(nm): lib.get_animation(nm).loop_mode = Animation.LOOP_NONE
	candle = Node3D.new(); candle.name = "ch3_candle"
	var stick := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.011; cm.bottom_radius = 0.012; cm.height = 0.12
	stick.mesh = cm; var wm := StandardMaterial3D.new(); wm.albedo_color = Color(0.92, 0.9, 0.84); wm.roughness = 0.6
	stick.material_override = wm; stick.position.y = 0.06; candle.add_child(stick)
	var saucer := MeshInstance3D.new(); var sm := CylinderMesh.new(); sm.top_radius = 0.045; sm.bottom_radius = 0.04; sm.height = 0.01
	saucer.mesh = sm; var sw := StandardMaterial3D.new(); sw.albedo_color = Color(0.85, 0.84, 0.8); saucer.material_override = sw; candle.add_child(saucer)
	flame = Node3D.new(); flame.position.y = 0.125; candle.add_child(flame)
	var f := MeshInstance3D.new(); var fm := SphereMesh.new(); fm.radius = 0.007; fm.height = 0.028
	f.mesh = fm; f.position.y = 0.013
	var fmat := StandardMaterial3D.new(); fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fmat.albedo_color = Color(1.0, 0.78, 0.4); fmat.emission_enabled = true; fmat.emission = Color(1.0, 0.7, 0.3); fmat.emission_energy_multiplier = 4.0
	f.material_override = fmat; f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; flame.add_child(f)
	candle_light = OmniLight3D.new(); candle_light.light_color = Color(1.0, 0.66, 0.34); candle_light.light_energy = 0.26
	candle_light.omni_range = 2.6; candle_light.omni_attenuation = 1.4; candle_light.shadow_enabled = true
	candle_light.light_volumetric_fog_energy = 0.2; candle_light.position.y = 0.16
	candle.add_child(candle_light)
	add_child(candle)
	candle.visible = false

# held before her, at the height of her hands: it follows her body, not a bone (the talk clips move the hands about)
# 2026-11-17 夜（ユーザー「ロウソク、持っているように見せたい」）: both her hands go to it (reach.gd): the right under the
# saucer, the left cupped beside the flame's side
var candle_hands := []
var head_rc: Node
func _candle_tick(dt: float):
	candle_k = move_toward(candle_k, 1.0 if candle_at != Vector3.INF else 0.0, dt / 0.9)
	for rc in candle_hands: rc.w = move_toward(rc.w, 1.0 if (candle and candle.visible and candle_k < 0.98) else 0.0, dt * 3.0)
	if candle == null or not candle.visible: return
	var r := _rig("makoto")
	if candle_at != Vector3.INF: candle_set = candle_at
	candle.global_position = (r.global_transform * Vector3(0.0, 0.88, 0.27)).lerp(candle_set, smoothstep(0.0, 1.0, candle_k))   # 試作304（#22「ロウソクの皿を掌で支える」）: lower, before her chest, not at her chin
	if candle_hands.is_empty() and main.S.has("makoto_node"):
		var sk: Skeleton3D = main.S.makoto_node.find_children("*", "Skeleton3D", true, false)[0]
		for sd in ["r", "l"]:
			var rc: Node = load("res://scripts/reach.gd").new()
			rc.side = sd; rc.target_node = candle
			rc.offset = Vector3.ZERO
			sk.add_child(rc); candle_hands.append(rc)
	if candle_hands.size() == 2:
		var b := r.global_basis
		# 2026-11-28（ユーザー試作298 #26「真琴の右手は下からお皿を支えて」）: the wrist below the saucer's near edge, the palm up
		# under it (reach.gd palm_up); it held the saucer's rim from the side
		# 試作304（#22「ロウソクの皿を掌で支える」）: the hand flat under it (flat_dir), the wrist a palm's length back
		candle_hands[0].offset = b * Vector3(-0.01, -0.04, _arg_f("--wristback=", -0.075))   # right: under the saucer, the near side
		candle_hands[0].flat_dir = b * Vector3(0.15, 0.0, 1.0)
		candle_hands[0].palm_up = not "--nopalmup" in OS.get_cmdline_user_args()
		candle_hands[0].palm_sign = _arg_f("--palmsign=", -1.0)   # (flat_dir: checked on a still, 試作304)
		# 試作339（洗い出し 第3章 1時半「ろうそくが左の手首を突き抜けて見える」）: the left wrist 6 cm off the stick's middle put
		# the hand on the flame's side through the stick. 8.5 cm out and 3 cm nearer her: the hand curves round the flame outside it
		candle_hands[1].offset = b * Vector3(0.085, 0.03, -0.05)     # left: cupped at its side
		var lay: bool = not mk_tape.is_empty() and mk_tape.has("hand")
		var lh = candle_hands[1]
		if lay:   # her left hand is at the boards, drawing the tape out (2026-12-23)
			var tk := smoothstep(0.0, 1.0, minf(float(mk_tape.t) / 0.6, (2.5 - float(mk_tape.t)) / 0.35 + 0.4))
			lh.offset = (candle_hands[1].offset as Vector3).lerp((mk_tape.hand as Vector3) - candle.global_position, tk)
			lh.close = 0.6 * tk
		else: lh.close = 0.0
		candle_hands[0].pole = b * Vector3(-1.0, -1.0, -0.3); candle_hands[1].pole = b * Vector3(1.0, -1.0, -0.3)
	# 試作127（ユーザー「ろうそくの炎が傾くってのは目に見えない＆重くなる原因になるのではないかと懸念」）: no lean to the
	# gaps any more (Makoto stands by the gap instead): the flame only shivers
	flame.basis = Basis(Vector3.RIGHT, 0.05 * sin(t_now * 13.0))
	# 試作311 (#22, ユーザー了承「炎がそちらへ傾く」): a draught near her (a gap still open, or a leak left whistling) bends the
	# flame toward it, more the louder it is. Only the nearest, within 1.6 m
	var best: AudioStreamPlayer3D = null; var bd := 1.6
	for gq in gaps:
		var wp: AudioStreamPlayer3D = gq.player
		if wp == null or not wp.playing or wp.volume_db < -32.0: continue
		var d := wp.global_position.distance_to(flame.global_position)
		if d < bd: bd = d; best = wp
	if best:
		var to := flame.global_transform.basis.inverse() * (best.global_position - flame.global_position)
		to.y = 0.0
		if to.length() > 0.01:
			var k := clampf((best.volume_db + 32.0) / 26.0, 0.0, 1.0) * (1.0 - bd / 1.6)
			var lean := (0.25 + 0.35 * k) * (1.0 + 0.15 * sin(t_now * 9.0))
			flame.basis = Basis(Vector3.UP.cross(to.normalized()).normalized(), lean) * flame.basis
	candle_light.light_energy = (0.26 + 0.04 * sin(t_now * 17.0) + 0.025 * sin(t_now * 5.3)) * candle_far
	candle_light.omni_range = 2.6 * lerpf(1.0, 1.7, clampf((candle_far - 1.0) / 1.6, 0.0, 1.0))

# set down on a thing (a world place), or, with INF, taken up in her hands again
var candle_at := Vector3.INF
var candle_set := Vector3.ZERO
var candle_k := 0.0
var candle_far := 1.0          # how far its light carries (its glow goes ahead of her round a corner)
func _candle_put(at: Vector3, now := false):
	candle_at = at
	if now: candle_k = 1.0 if at != Vector3.INF else 0.0

# ---------------------------------------------------------------- upstairs
func _up_items():
	for it in UP_ITEMS:
		var pos: Vector3 = gp(it[2][0], it[2][1], it[2][2])
		if it[1] != "":
			var found: Array = main.S.env_node.find_children(String(it[1]) + "*", "MeshInstance3D", true, false)
			if not found.is_empty():
				var mi := found[0] as MeshInstance3D
				var bb: AABB = mi.global_transform * mi.get_aabb()
				pos = bb.get_center() + Vector3(0, bb.size.y * 0.3, 0)
				if it[0] == "blanket": blanket_mesh = mi
			else: print("CH3 item %s: no node %s, at the plan point" % [it[0], it[1]])
		up_items[it[0]] = {"pos": pos, "name": it[3], "block": it[4], "seen": false}
	# the old schedule in Taiga's bag (the one thing put here for this chapter): a folded sheet on top of the bag
	shiori = MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.15, 0.004, 0.21); shiori.mesh = bm
	var pm := StandardMaterial3D.new(); pm.albedo_color = Color(0.93, 0.92, 0.88); pm.roughness = 0.9
	shiori.material_override = pm; add_child(shiori)
	shiori.global_position = up_items.shiori.pos + Vector3(0.05, 0.02, 0.0); shiori.rotation.y = 0.5; shiori.rotation.z = 0.12
var blanket_mesh: MeshInstance3D

# Natsuki in the car on the drive: her phone's screen, a faint cool light inside it (0:00 to 1:30)
func _car_glow():
	var cars: Array = main.S.env_node.find_children("ext_car*", "MeshInstance3D", true, false)
	if cars.is_empty(): print("CH3 no ext_car"); return
	var mi := cars[0] as MeshInstance3D
	var bb: AABB = mi.global_transform * mi.get_aabb()
	car_glow = OmniLight3D.new(); car_glow.light_color = Color(0.78, 0.86, 1.0); car_glow.light_energy = 0.9
	car_glow.omni_range = 1.4; car_glow.omni_attenuation = 1.2; car_glow.shadow_enabled = false; car_glow.light_volumetric_fog_energy = 0.4
	add_child(car_glow)
	car_glow.global_position = bb.get_center() + Vector3(0, 0.15, 0)

# the blanket in her arms, and then round her: the edge of it at the bottom of the frame
func _blanket_view(on: bool, sitting := false):
	if blanket_view == null:
		blanket_view = MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.9, 0.08, 0.4); blanket_view.mesh = bm
		var m: Material = null
		if blanket_mesh: m = blanket_mesh.get_active_material(0)
		if m == null:
			var sm := StandardMaterial3D.new(); sm.albedo_color = Color(0.45, 0.4, 0.35); sm.roughness = 0.95; m = sm
		blanket_view.material_override = m; blanket_view.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		blanket_view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		player.get_node("Head/Camera").add_child(blanket_view)
	blanket_view.visible = on
	blanket_view.position = Vector3(0.0, -0.42, -0.36) if sitting else Vector3(0.05, -0.38, -0.34)
	blanket_view.rotation = Vector3(deg_to_rad(-30.0 if sitting else -40.0), 0.0, deg_to_rad(4.0))

# ---------------------------------------------------------------- cards
func _card(text: String, next: String, t := 1.5):
	if card: card.queue_free()
	var hm: Array = {"零時": [0, 0], "零時半": [0, 30], "一時": [1, 0], "一時半": [1, 30], "二時": [2, 0], "二時半": [2, 30], "三時": [3, 0]}.get(text.strip_edges(), [])
	if not hm.is_empty(): main.clock_at(hm[0], hm[1])   # the kitchen clock (main.gd _clock_tick)
	card = main.make_card(self, [[text, 52, 0]], Type.card())
	card_t = t; card_next = next
	_clear_page(); _set_mission("")

var follow_kiryu := 0.0   # 試作310 #26: seconds left that her eyes keep on Kiryu as he walks to the tripod
# 2026-12-05（ユーザー、試作315 #9「玄関、暗くて見えない」）: the fresnel's spill down the hall, as far as the front door. Only
# while it burns (fres_off at 三時) and only in the hall's front part, so the rooms keep their dark
var hall_fill: OmniLight3D; var fres_gone := false
func _hall_fill_tick(dt: float):
	if hall_fill == null:
		hall_fill = OmniLight3D.new(); hall_fill.light_color = Color(1.0, 0.9, 0.78); hall_fill.light_energy = 0.0
		hall_fill.omni_range = 2.6; hall_fill.omni_attenuation = 1.3; hall_fill.shadow_enabled = false; hall_fill.light_specular = 0.05
		add_child(hall_fill); hall_fill.global_position = gp(4.95, 1.75, 2.0)
	var p: Vector3 = player.global_position
	var near: bool = not fres_gone and p.y < 1.0 and p.z + 6.3 < 3.0 and absf(p.x + 4.8 - 5.0) < 1.4
	hall_fill.light_energy = move_toward(hall_fill.light_energy, 0.32 if near else 0.0, dt * 0.6)

func _process(dt):
	t_now += dt; t_stage += dt
	_hall_fill_tick(dt)
	_kcam_tick()
	if follow_kiryu > 0.0:
		follow_kiryu -= dt
		var kf := _rig("kiryu")
		if kf:
			var to: Vector3 = (kf.global_position + Vector3(0, 1.45, 0)) - player.get_node("Head/Camera").global_position
			player.yaw = lerp_angle(player.yaw, atan2(-to.x, -to.z), minf(1.0, dt * 3.0))
			player.pitch = lerpf(player.pitch, asin(clampf(to.normalized().y, -1.0, 1.0)), minf(1.0, dt * 3.0))
	if card_t > 0.0:
		card_t -= dt
		card.visible = true; player.move_enabled = false; player.look_enabled = false
		# 2026-12-20（ユーザー試作333「扉を開けなかったのはなぜですか？→第三章のカード表示の間に入る雨音なくす」）: the chapter's
		# card (its question) is silent; the house's sound comes back as the card goes
		if card_mute and AudioServer.get_bus_volume_db(0) > -79.0: card_vol = AudioServer.get_bus_volume_db(0); AudioServer.set_bus_volume_db(0, -80.0)
		if card_t <= 0.0:
			card.visible = false; player.look_enabled = true
			if card_mute:
				card_mute = false
				create_tween().tween_method(func(v: float): AudioServer.set_bus_volume_db(0, v), card_vol - 40.0, card_vol, 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			_begin(card_next)
		return
	if mode == TALK: _talk_tick(dt)
	_update_looks()
	_candle_tick(dt)
	_wind_tick(dt)
	_knock_tick()
	_tes_tick(dt)
	main.talk_now = cur.get("who_key", "") if mode == TALK and cur.has("who") and typed < float(String(cur.get("text", "")).length()) else ""
	main.story_talking = (mode == TALK)
	var free_walk := stage in ["tape", "seal", "up", "back", "t2walk", "lock", "up3", "back3"]
	player.move_enabled = mode == FREE and free_walk
	match stage:
		"tape": _tape_tick()
		"swap": _swap_tick(dt)
		"seal": _seal_tick(dt)
		"up", "back": _up_tick(dt)
		"up3", "back3": _up3_tick(dt)
		"flow": _flow_tick(dt)
		"lock": _lock_tick()
		"t2walk": _t2walk_tick()
	_watch_look()
	if demo3: _demo_tick(dt)

func _begin(st: String):
	t_stage = 0.0
	print("STORY ch3 %s t=%.1f" % [st, t_now])
	match st:
		"t0":
			stage = "t0"; talk_with = "taiga"
			_start(B("零時.会話"))
		"tape":
			stage = "tape"; _set_mission("桐生さんに言われて、定点のカメラのテープを替えました。")
		"seal":
			stage = "seal"; candle.visible = true; _candle_put(Vector3.INF, true)
			_start(B("零時半.会話"))
		"up":
			stage = "up"; candle.visible = true
			_set_mission("二階の寝室から、毛布を取ってきました。")
		"watch", "watch15":   # (--ch3at=watch starts here, sat)
			_hide("makoto"); _hide("kiryu"); candle.visible = false
			_flow_start("扉の番.一時半", "t2card")
		"t2":
			# 試作127（B7、ユーザー「ここ、立ち上がった方がいいかな」）: she gets up, the blanket on her shoulders, to see the
			# cellar door; Kiryu comes down the stair as she goes
			stage = "t2walk"; kiryu_sent = true   # (2026-11-20: he comes only when she pushes the barred door)
			_stand_up(); _blanket_view(true, false)
			_cellar_ready()
			_start(B("二時.地下へ"))
		"t230":
			_sit()
			_t230_start()
			_flow_start("扉の番.二時半", "t3card")
		"t3":
			# 2026-11-21 (review): a lean held over the card stayed: she is back on the step, her head upright
			if door_pos3 != "sit" and door_pos3 != "": _door_to("sit")
			player.get_node("Head").rotation.z = 0.0
			_flow_start("扉の番.三時", "end")
		"end":
			_end()

# ---------------------------------------------------------------- 零時
func _do(what: String):
	if _flag_do(what): return   # 2026-11-20 the night's record (story.gd FLAG_DOS)
	print("STORY ch3 do %s t=%.1f" % [what, t_now])
	match what:
		# 試作291: the line's face light (story.gd _line_face). 0時: Kiryu's phone, already on Taiga, is held up to his face;
		# 一時: the candle in Makoto's hands, on her face as she says she is going hazy (the first sign of the gas)
		"face_taiga":
			if "--noface" in OS.get_cmdline_user_args(): return   # check stills: the moment as it was
			var ph: Node3D = null
			if main.S.has("kiryu_node"): ph = main.S.kiryu_node.find_child("screen", true, false) as Node3D
			if ph == null and main.S.has("kiryu_node"): ph = main.S.kiryu_node.find_child("kphone", true, false) as Node3D
			# he steps out of the cellar doorway's shadow toward Mio as he offers himself (from her place the jamb hid his head)
			# 2026-11-28（ユーザー試作298 #22「大河が壁をすり抜けてくる。桐生の方に一歩踏み出して、桐生も大河の方を向く」）: the step to
			# 5.0, 5.4 crossed the cellar wall's line (y 5.6) left of its door. A step toward Kiryu now, on his own side of it,
			# and Kiryu turns to him
			main.walk_to("taiga", [[4.9, 6.08, 0.0]], func(): pass, _face([4.9, 6.08], KR0_NEAR))
			_turn_plan("kiryu", [4.9, 6.08])
			# 2026-12-01（ユーザー、試作303「真琴が虚空に向かって語りかけているようなアニメーションが続く。しかも腕が大河の体を突き抜け
			# ながら」）: she stayed where she had held his arm, her talking hands going on at the place he had left, and through him
			# as he stepped past her. She steps back out of his way, turns to him, and only stands
			main.set_stand("makoto", "talk/idle")
			main.walk_to("makoto", [[4.34, 5.7, 0.0]], func(): pass, _face([4.34, 5.7], [4.9, 6.08]))
			_line_face("taiga", ph, Color(0.82, 0.88, 1.0), 1.6, 3.0)
		"face_makoto": _line_face("makoto", candle, Color(1.0, 0.68, 0.36), 0.9)
		"taiga_arm":
			talk_with = "makoto"
			for fl in face_lights: if fl is WoundLight: fl.to_arm = true
		"makoto_press":
			# 試作127（ユーザー「カメラ位置のせいで、真琴が何をやっているかわからない」）: she stood between Mio and Taiga, her
			# back to Mio. She goes round to his west side: from Mio's place she is seen side on, her hands on his arm
			# (試作340: she stands side on to Mio from the start; she only takes the arm)
			_pulse_on()
		"kiryu_near":   # out of the dark as he speaks, half a step
			main.walk_to("kiryu", [[KR0_NEAR[0], KR0_NEAR[1], 0.0]], func(): pass, _face(KR0_NEAR, AT0.makoto))
		"makoto_wipe":
			_pulse_off()
			main.set_stand("makoto", "talk/think")
			get_tree().create_timer(2.5).timeout.connect(func(): if main.stand_anim.get("makoto", "") == "talk/think": main.set_stand("makoto", "talk/idle"))
		"taiga_down":
			talk_with = ""
			if dn: dn.open_key("door_cellar"); dn.open_key("door_barred")
			main.walk_to("taiga", TAIGA_DOWN, func():
				_hide("taiga")
				_bar_shut())
		"cam_stop":   # 2026-11-18 the tape ran out: the clunk on the rail and the red lamp out (第6章 opens on the same sound)
			Sound.one(self, "tape_clunk", -4.0, fixed_cam.global_position if fixed_cam else player.global_position)
			_rec3(false)
		"camera_go":
			script_q.clear(); mode = FREE
			get_tree().create_timer(0.2).timeout.connect(func(): _begin("tape"))
		"to0030":
			script_q.clear(); mode = FREE
			get_tree().create_timer(2.0).timeout.connect(func(): _place_for("seal"); _card(D.lines("零時半.カード")[0], "seal"))
		"mk_phone": _mk_phone3()
		"slam3": _slam()
		"back3":
			script_q.clear(); mode = FREE
			stage = "back3"; t_stage = 0.0
			_set_mission("玄関の前に、戻りました。")
		"upstairs":
			script_q.clear(); mode = FREE
			get_tree().create_timer(0.6).timeout.connect(func(): _begin("up"))
		"to0100":
			script_q.clear(); mode = FREE
			get_tree().create_timer(1.2).timeout.connect(func(): _place_one(); _card(D.lines("一時.カード")[0], "up"))
		"cellar_voice":
			Sound.one(self, "ch3_murmur", -10.0, gp(5.5, 5.4, -0.6)); _hear("cellar")
		"silence":
			_silence_open()
		"silence_nail":   # 2026-11-20 12時31分④: the silence, and the one line she could say in it (E)
			# 2026-12-20（ユーザー試作333「ここの沈黙表記なくす」）: the silence stays and is still counted, unwritten
			_silence_open(false); silence_len = 12.0
			# 2026-12-23（ユーザー「ここ、澪の台詞だと分かりづらいね」）: her name before it, as before every line that is said
			var nr = _line_row("澪", String(D.lines("零時.釘")[0]), SAY_SIZE, "choose")
			nail_lb = nr[1]; cur["nail"] = true
			for c in lines_box.get_children(): (c as Control).modulate.a = 1.0
			foot_was = main.foot.text if main.foot else ""
			_foot("マウス 見る　Ｅ 言う")
		"cellar_knock":
			_cellar_knock()
		"cellar_knob":
			_cellar_jolt()
		"kiryu_grab":
			_kiryu_grab()
		"mirror_pass":
			pass
		"to_hall":   # 2026-11-20: up from the cellar stair; the talk in the hall (第8章 films it there), he by the tripod with the camera
			_shade().color.a = 1.0
			create_tween().tween_property(_shade(), "color:a", 0.0, 0.9).set_delay(0.25)
			for a in grab_arms: (a as Node3D).visible = false
			player.global_position = gp(MIO_WAIT[0], MIO_WAIT[1], 0.0); player.velocity = Vector3.ZERO
			player.get_node("Head").rotation.z = 0.0
			_look_from(MIO_WAIT, TAKE_AT, STAND_EYE, 1.45)
			# 2026-11-28（ユーザー試作298 #27「階段から瞬間移動してきたのかと思ってしまう」）: he was put by the tripod as the cut
			# came. He comes up out of the cellar door with her and walks down the hall to the tripod, in her sight
			if "--kiryuput" in OS.get_cmdline_user_args():
				_put("kiryu", TAKE_AT, _face(TAKE_AT, MIO_WAIT)); main.set_stand("kiryu", "talk/idle", 0.0)
			else:
				_put("kiryu", [5.3, 5.25], _face([5.3, 5.25], TAKE_AT)); main.set_stand("kiryu", "talk/idle", 0.0)
				main.walk_to("kiryu", [[4.95, 4.4, 0.0], [4.45, 3.85, 0.0], [TAKE_AT[0], TAKE_AT[1], 0.0]], _kiryu_cam, _face(TAKE_AT, MIO_WAIT))
		"shake":
			var y0: float = player.yaw
			var tw := create_tween()
			for i in 2:
				tw.tween_property(player, "yaw", y0 + 0.07, 0.16).set_trans(Tween.TRANS_SINE)
				tw.tween_property(player, "yaw", y0 - 0.07, 0.2).set_trans(Tween.TRANS_SINE)
			tw.tween_property(player, "yaw", y0, 0.16)
		"kiryu_come":   # 試作176 A14: from the lantern into the hall, where Mio will see him when he speaks
			main.set_stand("kiryu", "talk/idle", 0.0)   # 2026-12-23: he came off the sofa with the sitting still his: in the hall he sat down on the air for the whole talk
			main.walk_to("kiryu", [[1.6, 0.95, 0.0], [2.7, 0.95, 0.0], [2.7, 2.8, 0.0], [3.6, 3.7, 0.0], [KR_HALL[0], KR_HALL[1], 0.0]], Callable(), _face(KR_HALL, [4.6, 5.1]))
		"kiryu_look":   # she turns to him (he is there, or nearly: the talk before took longer than his walk)
			talk_with = "kiryu"
			# 試作310 の感想 #26（ユーザー「立ち位置変えて、桐生と喋っているように（後半の桐生パートと齟齬が起こらないように）」）:
			# she turned to where he was as the cut came (by the cellar door) and he walked on down the hall to the tripod, out of
			# her sight while he spoke. Her eyes go with him till he stands there (第8章 films her from there, facing him)
			follow_kiryu = 6.0
			var kr := _rig("kiryu")
			if kr:
				var to: Vector3 = (kr.global_position + Vector3(0, 1.45, 0)) - player.get_node("Head/Camera").global_position
				var tw := create_tween(); tw.set_parallel(true)
				tw.tween_property(player, "yaw", player.yaw + wrapf(atan2(-to.x, -to.z) - player.yaw, -PI, PI), 0.9).set_trans(Tween.TRANS_SINE)
				tw.tween_property(player, "pitch", asin(clampf(to.normalized().y, -1.0, 1.0)), 0.9).set_trans(Tween.TRANS_SINE)
		"kiryu_up":   # 試作127 B5「2階は桐生がやっておく」: from the hall up the stair, a roll of tape in his hand
			talk_with = ""
			main.walk_to("kiryu", [[4.3, 3.6, 0.0], [4.8, 2.9, 0.0], [5.5, 2.45, 0.0], [5.5, 5.7, F2], [5.0, 6.3, F2], [5.0, 7.3, F2]], func(): _hide_unseen("kiryu"))
		"kiryu_rec":
			_kiryu_tally()
		"kiryu_out":
			script_q.clear(); mode = FREE
			_kiryu_out()
		"next":
			pass
		_: super._do(what)

# a door someone else shut (no "locked" line)
func _shut_key(key: String):
	if not dn: return
	for d in dn.doors.keys():
		if dn.doors[d].key == key and dn.doors[d].is_open: dn.toggle(d)

# the cellar's barred door shuts behind him: the bar drops on its brackets, from his side
func _bar_shut():
	_shut_key("door_cellar")   # the top one too (open, it lies across the way to the kitchen)
	if dn:
		for k in dn.doors.keys():
			var s: Dictionary = dn.doors[k]
			if s.key == "door_barred":
				if s.is_open: dn.toggle(k)
				s.locked = "開かない。"
	get_tree().create_timer(0.8).timeout.connect(func(): Sound.one(self, "ch3_bar", -6.0, gp(5.5, 2.5, ZBASE + 1.0)))

# the silence where she could have said it: counted, as at the door at eleven (one only in this chapter)
func _silence_open(shown := true):
	silence_lb = _line_row("澪", "（沈黙）")[1] if shown else null; silence_t = 0.0
	script_q.push_front({"do": "next"})
	cur = {"silence": true}

func _talk_tick(dt):
	if cur.has("silence"):
		silence_t += dt
		if is_instance_valid(silence_lb): silence_lb.text = T("（沈黙・%s秒）") % num(int(silence_t))
		if demo3 and cur.has("nail") and "--ch3nail" in OS.get_cmdline_user_args() and silence_t > 3.0: _say_nail(); return
		if silence_t >= silence_len:
			silence_t = -1.0
			if cur.has("nail"): _strike_nail()
			_next()
		return
	if demo3 and cur.has("choose") and not cur.get("chosen", false):
		read_t += dt
		if read_t > 2.0: read_t = 0.0; choice_idx = 0; _show_choice(); _choose()
		return
	super._talk_tick(dt)

func _advance():
	if cur.has("silence"):
		if cur.has("nail") and silence_t >= 0.0: _say_nail()
		return   # the silence is not hers to cut short (but the line she could say, she can)
	super._advance()

var foot_was := ""
func _foot_back():
	if main.foot: (main.foot as Label).text = foot_was

func _foot(t: String):
	var f: Label = main.foot
	if f: f.text = T(t + "　　Ｆ１２ 画面の保存　Ｅｓｃ マウス解放"); f.set_meta("say", true)

# 0時: she says it. The silence ends; the "next" it held goes; the lines of 【零時.釘】 come in its place
func _say_nail():
	silence_t = -1.0
	if not script_q.is_empty() and script_q[0].get("do", "") == "next": script_q.pop_front()
	var q: Array = D.entries("零時.釘"); q.remove_at(0)   # (the first is the line as she could say it)
	for i in range(q.size() - 1, -1, -1): script_q.push_front(q[i])
	# 試作281（ユーザー「このあと「釘で切ったの、見てた～～」がダブる」）: the line she could say stays, as said, where it stood;
	# the silence goes from under it, and the script no longer has her say it a second time
	if is_instance_valid(silence_lb) and silence_lb.get_parent(): silence_lb.get_parent().queue_free()
	nail_lb = null
	cur = {}; _foot_back()
	print("STORY ch3 said_nail t=%.1f" % t_now)
	_next()

# 0時's one light (試作340): Makoto's phone, held in her left hand, on his face as she says he is sweating, then down onto the
# cut arm; what comes back off the arm (a small warm light there, no shadow) is on both their faces and on her hands
class WoundLight extends Node3D:
	var ch: Node
	var to_arm := false
	var k := 0.0
	var beam: SpotLight3D
	var back: OmniLight3D
	var phone: Node3D
	func _ready():
		beam = SpotLight3D.new(); beam.light_color = Color(0.93, 0.95, 1.0); beam.light_energy = ch._arg_f("--wbeam=", 1.5); beam.spot_range = 2.2
		beam.spot_angle = 24.0; beam.spot_attenuation = 0.9; beam.spot_angle_attenuation = 1.4; beam.shadow_enabled = true; beam.shadow_bias = 0.02
		beam.light_volumetric_fog_energy = 0.4; beam.light_specular = 0.25; add_child(beam)
		back = OmniLight3D.new(); back.name = "wound_back"; back.light_color = Color(1.0, 0.86, 0.74); back.light_energy = ch._arg_f("--wback=", 1.5); back.omni_range = 2.0
		back.omni_attenuation = 1.1; back.shadow_enabled = false; back.light_specular = 0.05; back.light_volumetric_fog_energy = 0.0; add_child(back)
		# what comes back off his arm, on the three of them only (so close to the wall it would burn the panelling out)
		back.light_cull_mask = 1 << 9
		for w in ["taiga", "makoto", "kiryu"]:
			if ch.main.S.has(w + "_node"):
				for gi in (ch.main.S[w + "_node"] as Node).find_children("*", "GeometryInstance3D", true, false): (gi as GeometryInstance3D).layers |= 1 << 9
		for ba in ch.main.S.makoto_node.find_children("*", "BoneAttachment3D", true, false):
			var t := ba.find_child("torch", true, false) as SpotLight3D
			if t: phone = t; print("STORY wound light: phone on ", (ba as BoneAttachment3D).bone_name)
	func _bone(who: String, b: String) -> Vector3:
		var sk: Skeleton3D = ch.main.S[who + "_node"].find_children("*", "Skeleton3D", true, false)[0]
		var i := sk.find_bone(b)
		return sk.global_transform * sk.get_bone_global_pose(i).origin
	func _process(dt):
		if ch.main.S.has("taiga_node") == false: return
		k = move_toward(k, 1.0 if to_arm else 0.0, dt / 0.7)
		# (on his face both are a hand from it: at the arm's strength his head was a white shape with no face for the first lines)
		beam.light_energy = ch._arg_f("--wbeam=", 1.5) * lerpf(0.3, 1.0, k); back.light_energy = ch._arg_f("--wback=", 1.5) * lerpf(0.08, 1.0, k)
		var arm := _bone("taiga", "hand_" + ch.arm_side).lerp(_bone("taiga", "lowerarm_" + ch.arm_side), 0.4)
		var at := (_bone("taiga", "head") + Vector3.DOWN * 0.12).lerp(arm, smoothstep(0.0, 1.0, k))
		var from: Vector3 = phone.global_position if phone and phone.is_visible_in_tree() else _bone("makoto", "hand_l") + Vector3.UP * 0.1
		if phone: phone.visible = true; (phone as SpotLight3D).light_energy = 0.0
		if from.distance_to(at) > 0.05: beam.look_at_from_position(from, at, Vector3.UP if absf((at - from).normalized().y) < 0.95 else Vector3.RIGHT)
		back.global_position = at + (ch.player.global_position + Vector3.UP * 1.4 - at).normalized() * 0.3 + Vector3.UP * 0.1
var arm_side := "r"

# 試作281（ユーザー「ここ、脈取っているように見せたい」）: she takes his wrist, the one on her side: her left hand under it,
# two fingers of her right on the inside of it, a little above the hand (reach.gd, both arms)
var pulse_rc := []
func _pulse_on():
	if not main.S.has("taiga_node") or not main.S.has("makoto_node"): return
	var tsk: Skeleton3D = (main.S.taiga_node as Node).find_children("*", "Skeleton3D", true, false)[0]
	var mk: Node3D = main._rig_of("makoto")
	var best := "hand_l"; var bd := 1e9
	for b in ["hand_l", "hand_r"]:
		var bi := tsk.find_bone(b)
		if bi < 0: continue
		var d := (tsk.global_transform * tsk.get_bone_global_pose(bi).origin).distance_to(mk.global_position)
		if d < bd: bd = d; best = b
	arm_side = best.substr(5, 1)
	# 試作281（レビュー「手首を取っていない」）: his wrist hung at his hip, and her hands stopped short of it. He holds the cut
	# arm out a little, at her chest's height between them, and she takes it there
	var trig: Node3D = main._rig_of("taiga")
	var mid: Vector3 = trig.global_position.lerp(mk.global_position, 0.45) + Vector3.UP * 1.05
	var hold = _reach("taiga", null, mid); hold.side = best.substr(5, 1)
	# 試作313 #20（ユーザー「大河の腕があらぬ方向に曲がってる」）: the elbow's pole was reach.gd's world one (down and toward world -z):
	# for him, facing her, -z lay to his front or side and the elbow bent out and up. His own: down, behind him and out to that side
	var fwd: Vector3 = mk.global_position - trig.global_position; fwd.y = 0.0; fwd = fwd.normalized()
	var sh_i := tsk.find_bone("upperarm_" + String(hold.side))
	var out: Vector3 = (tsk.global_transform * tsk.get_bone_global_pose(sh_i).origin - trig.global_position) if sh_i >= 0 else Vector3.ZERO
	out.y = 0.0; out = (out - fwd * out.dot(fwd)).normalized()
	hold.pole = (Vector3.DOWN - fwd * 0.55 + out * 0.45).normalized()
	create_tween().tween_property(hold, "w", 1.0, 0.5).set_trans(Tween.TRANS_SINE)
	var ba := BoneAttachment3D.new(); ba.bone_name = best; tsk.add_child(ba)
	var under := Node3D.new(); ba.add_child(under); under.position = Vector3(0, -0.02, 0)
	var fingers := Node3D.new(); ba.add_child(fingers); fingers.position = Vector3(0, -0.05, 0.0)
	pulse_rc = [ba, hold]
	# 試作282（ユーザー「真琴の腕が大河の手をすり抜ける」）: reach.gd puts her wrist on the point, so her hand went on past it,
	# into his. Her wrists stop a hand's length short of his wrist, on her side of it: the left a little under, the right over
	var back: Vector3 = (mk.global_position + Vector3.UP * 1.3) - mid; back.y = 0.0; back = back.normalized()
	# 試作339（洗い出し 第3章 0時「押さえる手が腕に触れず宙に浮く」）: a whole hand short (13/11 cm) left a gap in the air
	# between her fingers and his arm. 8.5/7.5 cm: her fingers lie on his wrist, her palm still short of it. --pulseold: the old gap
	var g := 1.0 if "--pulseold" in OS.get_cmdline_user_args() else 0.0
	for pr in [["l", under, back * 0.2 + Vector3.UP * 0.2], ["r", fingers, back * lerpf(0.075, 0.11, g) + Vector3.UP * lerpf(0.03, 0.035, g)]]:
		var rc = _reach("makoto", pr[1], mk.global_position + Vector3.UP)
		rc.side = pr[0]; rc.offset = pr[2]
		# 試作313 #20: her elbows, too, down and out to their own sides (not reach.gd's world -z)
		var msk: Skeleton3D = (main.S.makoto_node as Node).find_children("*", "Skeleton3D", true, false)[0]
		var mi_ := msk.find_bone("upperarm_" + String(pr[0]))
		var mo: Vector3 = (msk.global_transform * msk.get_bone_global_pose(mi_).origin - mk.global_position) if mi_ >= 0 else Vector3.ZERO
		mo.y = 0.0; mo = (mo + back * mo.dot(back) * -1.0).normalized()
		rc.pole = (Vector3.DOWN + back * 0.3 + mo * 0.5).normalized()
		pulse_rc.append(rc)
		create_tween().tween_property(rc, "w", 1.0, 0.6).set_trans(Tween.TRANS_SINE)

func _pulse_off():
	for n in pulse_rc:
		if not is_instance_valid(n): continue
		if n is BoneAttachment3D: get_tree().create_timer(0.7).timeout.connect(n.queue_free)
		else:
			var tw := create_tween(); tw.tween_property(n, "w", 0.0, 0.5); tw.tween_callback(n.queue_free)
	pulse_rc = []

# not said: the transcriber's double line through it, as through the choices not taken
func _strike_nail():
	_foot_back()
	if not is_instance_valid(nail_lb): return
	var st := Strike.new(); st.u = u
	st.w = font.get_string_size(nail_lb.text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(SAY_SIZE * u)).x
	st.size = nail_lb.size; st.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nail_lb.add_child(st)
	nail_lb.add_theme_color_override("font_color", Color(paper.r, paper.g, paper.b, 0.38))

# ---------------------------------------------------------------- the tape in the small camera
func _cam_near() -> bool:
	var cam: Camera3D = player.get_node("Head/Camera")
	var to := fixed_cam.global_position - cam.global_position
	# 2026-11-28（ユーザー試作298 #23「テープ替え、もう少し近づいてからでないとアクションできないように」）: 1.9 m let her start it
	# from across the landing. Within an arm and a step now
	return _aim_ok(to, 1.15, 24.0)   # 試作281: 1.7 m and 18° were narrow (story.gd _aim_ok)

func _tape_tick():
	if mode != FREE: return
	note_lb.text = T(String(D.lines("零時.テープ")[0])) if _cam_near() else ""

# 手の遊び④（決定事項 2026-11-23 7時33分）：定点のカメラのテープ替え＝手順。暗がりで、手が震える。
# 一、横のふたを押す（ふたが開いて、古いテープが少し出る）。二、古いテープを抜く。三、新しいテープを差す。四、裏の録画を押す。
# 三と四は、ふたの口・ボタンを見て Ｅ。外れると、テープがカメラに当たって鳴り、手の震えが少し増える。ゲージも文字も出さない。
var swap := {}
func _swap_tape():
	note_lb.text = ""
	var cam: Camera3D = player.get_node("Head/Camera")
	var sx := 1.0 if (fixed_cam.global_basis.x).dot(cam.global_position - fixed_cam.global_position) > 0.0 else -1.0
	swap = {"step": 0, "sx": sx, "shake": 1.0, "t": 0.0, "hand": null, "old": null, "cool": 0.0}
	stage = "swap"
	_swap_do()   # 一（ふた）は、カメラを見て押した Ｅ で開く

func _swap_point(step: int) -> Vector3:
	var lp := Vector3(0.03 * float(swap.sx), 0.0, 0.0) if step == 2 else Vector3(0.012, 0.046, 0.067)
	return fixed_cam.global_transform * lp

func _swap_aimed(step: int) -> bool:
	var cam: Camera3D = player.get_node("Head/Camera")
	var to := _swap_point(step) - cam.global_position
	var f := -cam.global_basis.z
	var off := (to - f * to.dot(f)).length()   # how far the point sits from the line of sight
	return to.dot(f) > 0.0 and off < 0.06   # 試作281（ユーザー「どうしたらいいかわからず混乱した」）: .035 was a pinpoint

func _cassette() -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.062, 0.012, 0.047); mi.mesh = bm
	var m := StandardMaterial3D.new(); m.albedo_color = Color(0.08, 0.08, 0.085); m.roughness = 0.4; mi.material_override = m
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	return mi

func _swap_press():
	if float(swap.cool) > 0.0: return
	var st := int(swap.step)
	if st >= 2 and not _swap_aimed(st):
		# off the slot / the button: the tape knocks the camera, the hand shakes more
		swap.shake = minf(1.8, float(swap.shake) + 0.25); swap.cool = 0.5
		Sound.one(self, "tripod_bump", -16.0, fixed_cam.global_position)
		if swap.hand: (swap.hand as Node3D).position.x += randf_range(-0.01, 0.01)
		print("STORY ch3 swap miss step %d" % st)
		return
	_swap_do()

func _swap_do():
	var st := int(swap.step)
	var cam: Camera3D = player.get_node("Head/Camera")
	swap.cool = 0.6
	match st:
		0:   # the lid: it springs, the old tape shows
			Sound.one(self, "tape_clunk", -8.0, fixed_cam.global_position)
			var o := _cassette(); fixed_cam.add_child(o); o.position = Vector3(0.018 * float(swap.sx), 0.0, 0.0); o.rotation.z = PI / 2.0
			create_tween().tween_property(o, "position:x", 0.04 * float(swap.sx), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			swap.old = o
		1:   # the old one out, into her pocket (it holds 0時 and before)
			var o: Node3D = swap.old
			if o: create_tween().tween_property(o, "position:x", 0.12 * float(swap.sx), 0.3).finished.connect(o.queue_free)
			Sound.one(self, "cassette_in", -16.0, fixed_cam.global_position)
			var h := _cassette(); cam.add_child(h); h.position = Vector3(0.06, -0.11, -0.3); h.rotation = Vector3(0.3, 0.2, PI / 2.0)
			swap.hand = h
			_say_tes(B("零時.抜いた")[0].text)   # 2026-12-10: the rewind's meaning, taught before the last cut
		2:   # the new one in
			var h: Node3D = swap.hand
			if h: h.queue_free(); swap.hand = null
			Sound.one(self, "cassette_in", -6.0, fixed_cam.global_position)   # 試作127: the cassette in (soundreality tape-cassette-insert)
		3:   # the button on the back: it records again
			Sound.one(self, "tape_clunk", -12.0, fixed_cam.global_position)
			_rec3(false)   # already out since cam_stop (the tape ran out); on again once the button is in
			get_tree().create_timer(0.5).timeout.connect(func(): _rec3(true))
			cam.rotation = Vector3.ZERO
			note_lb.text = ""
			swap = {}
			stage = "tape_done"
			_start(B("零時.替えた"))
			return
	swap.step = st + 1

func _swap_tick(dt: float):
	if swap.is_empty(): return
	swap.t = float(swap.t) + dt
	swap.cool = maxf(0.0, float(swap.cool) - dt)
	# the hand shakes: the view with it (small, uneven; more after each miss)
	# 2026-12-20（ユーザー試作333「ここ震えなくす」）: no shake at all (試作281 had made it .0035 → .0012)
	var t := float(swap.t); var a := 0.0
	var cam: Camera3D = player.get_node("Head/Camera")
	cam.rotation = Vector3(a * (sin(t * 23.0) + 0.6 * sin(t * 37.0 + 1.3)), a * (sin(t * 19.0 + 0.4) + 0.5 * sin(t * 41.0)), 0.0)
	if swap.hand: (swap.hand as Node3D).position.y = -0.11 + a * 2.0 * sin(t * 29.0)
	# 試作281: what the hand does next, in the same corner as every other［Ｅ］
	var stp := int(swap.step)
	if stp == 1: note_lb.text = T("［Ｅ　古いテープを抜く］")
	elif stp == 2: note_lb.text = T("［Ｅ　新しいテープを差す］") if _swap_aimed(2) else T("（横の、ふたの口を見る）")
	elif stp == 3: note_lb.text = T("［Ｅ　録画を押す］") if _swap_aimed(3) else T("（裏の、録画のボタンを見る）")
	if demo_on and float(swap.cool) <= 0.0 and t > 0.9 * float(swap.step):
		_swap_do()   # the unattended run: each step in turn, a hand that does not miss

# ---------------------------------------------------------------- 零時半: the gaps
func _near_gap() -> Dictionary:
	var cam: Camera3D = player.get_node("Head/Camera")
	for gq in gaps:
		if gq.sealed or gq.key != _next_gap() or gq.key in MK_SEALS: continue
		var to: Vector3 = (gq.at as Vector3) - cam.global_position
		if _aim_ok(to, 1.9, 32.0): return gq   # 試作281 (story.gd _aim_ok)
	return {}

func _looking_at(p: Vector3, reach: float, deg: float) -> bool:
	var cam: Camera3D = player.get_node("Head/Camera")
	var to := p - cam.global_position
	return _aim_ok(to, reach, deg)   # 試作281 (story.gd)

func _seal_tick(dt: float):
	_mk_tape_tick(dt)
	if not trace.is_empty(): _trace_tick(dt); return
	if not ftry.is_empty(): _front_try_tick(dt); return
	_makoto_follow(dt)
	# 試作127（ユーザー「虚空に向かって話している。変。直す。」）: when she speaks (or Mio does) she turns to Mio
	if mode == TALK and not main.walking("makoto"):
		var rig: Node3D = main._rig_of("makoto")
		if rig and rig.visible:
			var y1 := _face([rig.global_position.x + 4.8, rig.global_position.z + 6.3], [player.global_position.x + 4.8, player.global_position.z + 6.3])
			var y0 := rig.global_rotation.y
			# 2026-12-02 向き替え: a big turn is stepped (main.turn_person), a small one eases as before
			if absf(wrapf(y1 - y0, -PI, PI)) > main.TURN_MIN: main.turn_person("makoto", y1)
			else: rig.global_transform = Transform3D(Basis(Vector3.UP, y0 + wrapf(y1 - y0, -PI, PI) * minf(1.0, dt * 2.5)), rig.global_position)
	if mode != FREE: note_lb.text = ""; return
	var gq := _near_gap()
	if not gq.is_empty() and _makoto_near(gq.at): note_lb.text = T(String(D.lines("目張り.案内")[0]))
	elif _looking_at(gp(FRONT_GAP[0], FRONT_GAP[1], 0.4), 2.2, 30.0): note_lb.text = T("［玄関の下］")
	elif _looking_at(gp(5.5, 5.62, 1.0), 1.8, 25.0) and not cellar_said: note_lb.text = T("［地下の扉］")
	elif not photo_said and _looking_at(gp(HALL_PHOTO[0], HALL_PHOTO[1], HALL_PHOTO[2]), 2.2, 16.0): note_lb.text = T("［写真］")
	elif not mk_seal_said and _mk_seal_looked(): note_lb.text = T("［真琴］")
	else: note_lb.text = ""

func _mk_seal_looked() -> bool:
	var r: Node3D = main._rig_of("makoto")
	if r == null or not r.visible or main.walking("makoto"): return false
	return _looking_at(r.global_position + Vector3(0, 1.3, 0), 2.4, 20.0)

func _makoto_near(p: Vector3) -> bool:
	# 試作334: she stays at the dining room's gap (「こっちは、私が。澪さん、台所の奥、お願いします。」): the kitchen's Mio tapes
	# without her candle, by the kitchen's lantern and the seam's own light (it waited for her there for ever)
	if mk_at == "g2" and _next_gap() == "g3": return true
	return candle and mk_at != "" and mk_at == _next_gap() and candle.global_position.distance_to(p) < 2.2

# 試作127（ユーザー「真琴、主人公にぶつかったり、壁を通り抜けたりする」「「風の音とろうそくの炎が隙間の方へ傾く」が機能していない。
# 真琴がどこにいるかよくわからない＆挙動不審」）: she no longer trails Mio (a straight line to a point behind her went through
# walls, and a step behind Mio is a step into her). She goes ahead, by the ways the playthrough walks (laid on the --ch3map),
# to the next gap in a fixed order, stands by it with the candle and waits; only that gap's wind is heard. After the fifth
# she goes to the front door. Her spots stand off the place Mio stands to tape.
const SEAL_ORDER_FIXED := ["g1", "g2", "g3", "g4", "g5"]
const MK_WAY := {
	"g1": [[4.95, 5.4], [4.8, 3.95], [4.3, 3.6], [3.6, 3.7], [2.7, 2.8], [2.7, 1.2], [1.95, 0.75]],
	# 試作277（ユーザー「1つ目のテープを貼ったら、真琴がこちらに向かってくる。向かって左側の方の通路から」）: by the west passage
	# (x 1.0〜1.3 on the --ch3map), not up the east one where Mio stands after the first tape
	"g2": [[1.17, 1.05], [1.2, 2.6], [1.45, 2.85], [1.6, 3.4], [1.6, 4.6], [1.25, 5.1]],
	"g3": [[1.6, 5.2], [3.1, 3.7], [4.1, 3.7], [4.3, 3.9], [4.3, 5.2], [5.0, 5.9], [5.5, 5.9], [5.8, 6.2], [6.5, 6.2], [6.6, 6.8]],
	"g4": [[7.4, 6.6], [7.9, 6.3], [8.95, 6.0]],
	"g5": [[8.85, 4.9]],
	# 試作176 A13（ユーザー「ここ歩くとき、真琴が三脚をすり抜けてくる」）: the genkan's tripod stands at plan (4.35, 1.6) with its legs
	# .45 out; she ended at 4.55, 1.8, in them. Now down the hall's right side to the door's side of it, .6 m off the column
	"front": [[8.2, 4.9], [6.9, 6.2], [5.7, 6.2], [5.1, 6.0], [4.8, 5.7], [4.8, 4.2], [4.3, 3.7], [4.2, 3.4], [4.3, 3.2], [4.4, 2.9], [4.8, 2.5], [4.95, 2.15]],   # (試作339: 15 cm west, to keep her candle hand off the newel's top, closed the way to the front door: the playthrough stuck there. Back where it was)
}
var mk_at := ""        # the gap (or "front") she stands at, "" while she walks
var mk_going := ""

func _next_gap() -> String:
	for k in SEAL_ORDER_FIXED:
		for gq in gaps:
			if gq.key == k and not gq.sealed: return k
	return "front"

func _gap_at(k: String) -> Array:
	for gd in GAPS:
		if gd.key == k: return [gd.at[0], gd.at[1]]
	return [FRONT_DOOR[0], FRONT_DOOR[1]]

var mk_wind := ""
func _makoto_follow(_dt: float):
	if mode != FREE or main.walking("makoto"): return
	var k := _next_gap()
	if mk_at == k or mk_going == k: return
	# 2026-12-20（ユーザー試作333「「こっちは私が」って言った真琴が台所まで着いてくる。変。」）: after her own (the dining room's)
	# she stays at it while Mio does the kitchen's; then she comes through for the vent, hers too
	if k == "g3" and mk_at == "g2":
		if mk_wind != k: mk_wind = k; _wind_for(k)
		return
	var from_g2 := mk_at == "g2" and k == "g4"
	mk_going = k; mk_at = ""
	_wind_for(k)
	var way: Array = (MK_WAY["g3"] + MK_WAY["g4"]) if from_g2 else MK_WAY[k]
	var pts := []
	for w in way: pts.append([w[0], w[1], 0.0])
	var last: Array = way[way.size() - 1]
	main.walk_to("makoto", pts, func():
		mk_at = k; mk_going = ""; _face([last[0], last[1]], _gap_at(k))
		if k in MK_SEALS: _makoto_seal(k))

# 2026-12-10（ユーザーが採った「作業の長さを詰める」）: of the five, Mio tapes the living room, the kitchen and the back door; the
# dining room and the vent Makoto tapes herself (真琴「こっちは、私が。」). 第5章 still peels all five: Mio takes off the ones she
# did not put on
const MK_SEALS := ["g2", "g4"]
# 2026-12-23（ユーザー「作業前からテープが貼られている。アクションもできない」）: the strip came up on the boards by itself 1.8 s after her
# line, before Mio was round the corner. Now she waits with the roll in her hand until Mio can see her (or has gone on past),
# and lays it: the left hand draws the strip along the slit
var mk_tape := {}   # {gq, t, mi, a, b, wait}
func _makoto_seal(k: String):
	talk_with = "makoto"
	_start(B("目張り.真琴が貼る.%s" % k))
	for gq in gaps:
		if gq.key == k and not gq.sealed: mk_tape = {"gq": gq, "t": -1.0, "wait": 0.0, "l": 0.34}

func _mk_tape_tick(dt: float):
	if mk_tape.is_empty(): return
	var gq: Dictionary = mk_tape.gq
	var r := _rig("makoto")
	if gq.sealed or r == null: mk_tape = {}; return
	var along := Vector3(1, 0, 0) if gq.n[0] == 0 else Vector3(0, 0, 1)
	var nn := Vector3(gq.n[0], 0.0, gq.n[1])
	if float(mk_tape.t) < 0.0:
		mk_tape.wait += dt
		var cam: Camera3D = player.get_node("Head/Camera")
		var d := cam.global_position.distance_to(gq.at)
		var sees: bool = d < 4.2 and cam.is_position_in_frustum(gq.at) and not _wall_between(cam.global_position, (gq.at as Vector3) + nn * 0.25)
		if not ((sees and float(mk_tape.wait) > 0.8) or float(mk_tape.wait) > 14.0 or (d > 4.8 and float(mk_tape.wait) > 3.0)): return
		mk_tape.t = 0.0
		# from the side by her to the far side, along the slit
		var sgn: float = 1.0 if ((gq.at as Vector3) - r.global_position).dot(along) >= 0.0 else -1.0
		mk_tape.a = (gq.at as Vector3) - along * sgn * 0.17; mk_tape.b = (gq.at as Vector3) + along * sgn * 0.17
		var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3.ONE; mi.mesh = bm
		var m := StandardMaterial3D.new(); m.albedo_color = Color(0.16, 0.16, 0.17); m.roughness = 0.55; m.metallic = 0.1
		mi.material_override = m; mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; mi.visible = false; add_child(mi); mk_tape.mi = mi
		var roll := MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = 0.042; cy.bottom_radius = 0.042; cy.height = 0.048
		roll.mesh = cy; roll.material_override = m; roll.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; add_child(roll); mk_tape.roll = roll
		Sound.one(self, "ch3_tape", -4.0, gq.at)
	mk_tape.t += dt
	var u := smoothstep(0.0, 1.0, (float(mk_tape.t) - 0.6) / 1.5)
	var p: Vector3 = (mk_tape.a as Vector3).lerp(mk_tape.b, u)
	var hand: Vector3 = p + nn * 0.05
	mk_tape.hand = hand
	(mk_tape.roll as Node3D).global_position = p + nn * 0.045 + Vector3(0, 0.0, 0)
	(mk_tape.roll as Node3D).visible = float(mk_tape.t) > 0.45 and float(mk_tape.t) < 2.6
	var mi2: MeshInstance3D = mk_tape.mi
	mi2.visible = u > 0.01
	mi2.global_position = ((mk_tape.a as Vector3) + p) * 0.5 + nn * 0.006
	var L := maxf(0.34 * u, 0.002)
	mi2.scale = Vector3(L if gq.n[0] == 0 else 0.004, 0.05, 0.004 if gq.n[0] == 0 else L)
	if float(mk_tape.t) > 2.5:
		mi2.queue_free(); (mk_tape.roll as Node).queue_free(); mk_tape = {}
		_seal(gq, true); wind_dim[gq.key] = 0.0; sealed_n += 1
		if sealed_n >= 5: _start(B("目張り.五つ"))

func _wall_between(a: Vector3, b: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(a, b); q.exclude = [player.get_rid()]
	for k in ["makoto", "kiryu", "taiga"]:
		if main.S.has(k + "_col") and is_instance_valid(main.S[k + "_col"]): q.exclude += [(main.S[k + "_col"] as CollisionObject3D).get_rid()]
	return not main.get_world_3d().direct_space_state.intersect_ray(q).is_empty()

# only the gap she goes to is heard (the front's stays, under the door)
func _wind_for(k: String):
	for gq in gaps:
		var p: AudioStreamPlayer3D = gq.player
		if gq.sealed or wind_dim.has(gq.key) or gq.get("weak", false): continue
		if gq.key == k:
			p.volume_db = -6.0
			if p.stream and not p.playing: p.play(randf() * 4.0)
		else:
			p.volume_db = -60.0; p.stop()

# ---------------------------------------------------------------- 手の遊び②：0時半のテープ貼り（試作283 で遊び方から作り直し）
# 試作282（ユーザー「窓にテープを貼るあそび、まだ微妙に直ってない。視点が動いて貼れない。遊び方から考え直したほうが早いかも」）:
# 281 は澪の目のまま視点を止め、マウスを動かした量でテープを伸ばした。視点は澪の頭なので、ほかの動き（向きを合わせる動き、
# 震え、話の始まり）がそのまま画を揺らし、マウスは「見る」と「貼る」の二役で、どちらに効いているか分からなかった。
# いま：Ｅ で、隙間の寄りの画に切り替わる（澪の目ではない、据えたカメラ。マウスは何もしない）。Ｅ（か左ボタン）を押しているあいだ、
# テープが一定の速さで隙間に沿って伸び、ロールのはがれる音が続く。伸びたぶんだけ、その隙間の風の音が細くなり、真琴の炎が起き上がる。
# 離すと止まり、また押すと続きから。失敗はない（手は失敗させない、第6章と同じ）。貼り終えると「ビッ」と切る音で、澪の目に戻る。
var trace := {}
const TRACE_SECS := 1.7        # holding, one strip (the back door's long edge: twice that)
func _trace_start(gq: Dictionary):
	if not trace.is_empty(): return
	if gq.has("crumpled") and is_instance_valid(gq.crumpled): (gq.crumpled as Node).queue_free(); gq.erase("crumpled")
	var mi := MeshInstance3D.new(); var bm := BoxMesh.new()
	var along_x: bool = gq.n[0] == 0
	bm.size = Vector3(0.34 if along_x else 0.004, 0.05, 0.004 if along_x else 0.34); mi.mesh = bm
	var m := StandardMaterial3D.new(); m.albedo_color = Color(0.16, 0.16, 0.17); m.roughness = 0.45; m.metallic = 0.1   # 試作278: lighter, it was lost on the wall
	mi.material_override = m; mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(mi); mi.global_position = gq.at + Vector3(gq.n[0] * 0.006, 0.0, gq.n[1] * 0.006)
	if gq.key == "g5": bm.size = Vector3(0.003, 1.86, 0.065); mi.global_position = gp(9.977, 5.318, 0.97)
	mi.scale = Vector3(0.02, 1, 1) if along_x and gq.key != "g5" else (Vector3(1, 0.02, 1) if gq.key == "g5" else Vector3(1, 1, 0.02))
	trace = {"gq": gq, "mi": mi, "p": 0.0, "snd": 0.0, "hold": false, "along_x": along_x}
	if gq.key != "g5":
		if "--tapeold" in OS.get_cmdline_user_args(): _multi_start(gq, mi, along_x)
		else: _seam_start(gq, mi, along_x)
	elif not "--tapeold" in OS.get_cmdline_user_args(): _seam_start_door(gq, mi)
	player.look_enabled = false; player.move_enabled = false
	Sound.one(self, "ch3_tape", -10.0, gq.at)
	# the close shot: a set camera a little off the gap's face, slightly from above and from the side the strip starts on
	var n3 := Vector3(float(gq.n[0]), 0.0, float(gq.n[1]))
	if n3.length() < 0.1: n3 = (player.global_position - (gq.at as Vector3)) * Vector3(1, 0, 1)
	n3 = n3.normalized()
	var mid: Vector3 = mi.global_position if not trace.has("seam") else (trace.s0 as Vector3).lerp(trace.s1 as Vector3, 0.5)
	var side := n3.cross(Vector3.UP).normalized()
	var dist := (2.0 if trace.has("seam") else 1.25) if gq.key == "g5" else (0.62 if not trace.has("seam") else maxf(0.62, float(trace.seam_len) * 0.95))
	var cc := Camera3D.new(); cc.fov = 50.0; cc.near = 0.02
	add_child(cc)
	var eye: Vector3 = mid + n3 * dist + Vector3.UP * (0.0 if gq.key == "g5" else 0.16) - side * dist * 0.25
	# never below the floor (the gaps by the floor) nor inside a wall: the eye stays in the room
	eye.y = maxf(eye.y, player.global_position.y + 0.18)
	cc.look_at_from_position(eye, mid, Vector3.UP)
	cc.make_current()
	trace["cc"] = cc
	note_lb.text = T("［Ｅ（押したまま）　貼る］") if gq.key == "g5" and not trace.has("seam") else T("［マウス　ロールを引く　　Ｅ（押したまま）　貼る、離して　切る］") if trace.has("seam") else T("［マウス　ずらす　　Ｅ（押したまま）　引き出す、離して　切る］")

# holding E (or the left button) lays the strip at an even pace; the gap's wind thins as it goes
func _trace_tick(dt: float):
	if trace.is_empty(): return
	var held: bool = bool(trace.hold) or Input.is_key_pressed(KEY_E) or (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED)
	if trace.has("seam"): _seam_tick(dt, held); return
	if trace.has("cover"): _multi_tick(dt, held); return
	if not held: return
	var gq: Dictionary = trace.gq
	var step := dt / (TRACE_SECS * (2.0 if gq.key == "g5" else 1.0))
	trace.p = minf(1.0, float(trace.p) + step)
	trace.snd = float(trace.snd) + step
	if float(trace.snd) > 0.14:
		trace.snd = 0.0
		var pl := Sound.one(self, "ch3_tape", -15.0, gq.at)
		if pl is AudioStreamPlayer3D: (pl as AudioStreamPlayer3D).pitch_scale = randf_range(0.92, 1.12)
	var mi := trace.mi as MeshInstance3D
	var k: float = maxf(0.02, float(trace.p))
	if gq.key == "g5": mi.scale = Vector3(1, k, 1)
	elif trace.along_x: mi.scale = Vector3(k, 1, 1)
	else: mi.scale = Vector3(1, 1, k)
	var wp: AudioStreamPlayer3D = gq.player
	if wp: wp.volume_db = lerpf(-6.0, -30.0, float(trace.p))
	if float(trace.p) >= 1.0: _trace_end()

func _trace_end():
	var gq: Dictionary = trace.gq
	Sound.one(self, "ch3_tape", -6.0, gq.at)   # cut from the roll
	if trace.has("cc") and is_instance_valid(trace.cc):
		(trace.cc as Camera3D).queue_free()
	(player.get_node("Head/Camera") as Camera3D).make_current()
	player.look_enabled = true; player.move_enabled = true; note_lb.text = ""
	(trace.mi as Node).queue_free()
	if trace.has("roll") and is_instance_valid(trace.roll): (trace.roll as Node).queue_free()
	var strips: Array = trace.get("strips", [])
	# 試作311 (#22): what the seam was left with: wrinkled pieces, pieces off the slit, and where the leak is
	var wr := 0; var miss := 0; var leak_at := Vector3.ZERO
	if trace.has("bins"):
		var bins: Array = trace.bins; var nb := bins.size()
		var s0: Vector3 = trace.s0; var s1: Vector3 = trace.s1
		for bi in nb:
			if int(bins[bi]) == 2: wr += 1
			if int(bins[bi]) == 3: miss += 1
			if int(bins[bi]) != 1: leak_at += s0.lerp(s1, (float(bi) + 0.5) / nb)
		if wr + miss > 0: leak_at /= float(wr + miss)
	if trace.has("glow"):   # (#14) the line goes out under good tape; a leak goes on, faint
		var gl: Array = trace.glow
		for bi in gl.size():
			if int((trace.bins as Array)[bi]) == 1: (gl[bi] as Node).queue_free()
			else: (gl[bi] as MeshInstance3D).set_instance_shader_parameter("glow", 0.3)
	trace = {}
	if not strips.is_empty():   # her own strips stay (the neat one _seal lays is hidden under them)
		# 2026-12-20（ユーザー試作333 3時半「テープ、貼ったときと同じ形にしよう」）: 第5章 lays the very strips she laid here
		var rec := []
		for st in strips:
			if st is MeshInstance3D and is_instance_valid(st) and (st as MeshInstance3D).mesh:
				rec.append([(st as MeshInstance3D).global_transform, (st as MeshInstance3D).mesh, (st as MeshInstance3D).material_override])
		SEAL_STRIPS[String(gq.key)] = rec
		gq["leak"] = "しわ" if wr >= miss and wr > 0 else ("ずれ" if miss > 0 else "")
		_seal_done(gq)
		if gq.tape is Node3D: (gq.tape as Node3D).visible = false
		wind_dim[gq.key] = 0.6
		if String(gq.leak) != "":
			# the leak goes on, thin and high, from where it is (and the flame leans to it: _candle_tick)
			wind_dim.erase(gq.key)
			var wp: AudioStreamPlayer3D = gq.player
			wp.global_position = leak_at; wp.volume_db = lerpf(-24.0, -14.0, clampf(float(wr + miss) / 6.0, 0.0, 1.0)); wp.pitch_scale = 1.6
			if wp.stream and not wp.playing: wp.play()
			gq["weak"] = true
		return
	wind_dim[gq.key] = 0.6   # what is left of its wind fades from where the strip left it
	_seal_done(gq)

# 試作297（赤字 #11「テープのミニゲーム、なんか別の形のほうがいいかな……一列だけ貼って終わりっていうのも冷める」）:
# a gap is not one strip. The roll is held to the boards (the mouse moves it along the gap, left and right); holding Ｅ pulls
# tape off it, letting go tears it (a short strip, laid a little crooked, each the other way: the crossed, hurried tape of a
# boarded window). Where the gap is still open the wind still comes through and Makoto's flame still leans; three or four
# strips close it. No failing (a strip over one already there only thickens it).
const MULTI_BINS := 12
const STRIP_MAX := 0.15        # metres one pull gives at most
const STRIP_SECS := 0.55       # holding, a full strip
func _multi_start(gq: Dictionary, mi: MeshInstance3D, along_x: bool):
	mi.visible = false
	var cover := []; cover.resize(MULTI_BINS); cover.fill(0.0)
	trace["cover"] = cover; trace["u"] = 0.15; trace["strips"] = []; trace["cur"] = null; trace["was"] = false; trace["len"] = 0.0
	var roll := MeshInstance3D.new(); var rm := TorusMesh.new(); rm.inner_radius = 0.022; rm.outer_radius = 0.034; roll.mesh = rm
	var m := StandardMaterial3D.new(); m.albedo_color = Color(0.16, 0.16, 0.17); m.roughness = 0.5; roll.material_override = m
	roll.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; add_child(roll)
	roll.basis = Basis(Vector3.RIGHT, PI * 0.5) if along_x else Basis(Vector3.FORWARD, PI * 0.5)
	trace["roll"] = roll

# 2026-11-28（試作298の感想24「板にテープ貼るミニゲーム、案がほしい」、案を決めた）: a gap is the whole seam between the window's
# frame and its boards, end to end (60-90 cm), as the back door's edge is: what made that one feel done was that the tape
# closed the door's whole gap. Holding Ｅ runs the roll along the seam in one strip; letting go cuts it there, and the next
# press goes on from that end. The wind and Makoto's flame stay with what is still open. Done, one line runs end to end.
# (--tapeold: 試作297's short crossed strips, to compare)
const SEAM_SPEED := 0.32       # metres a second, holding
func _seam_start(gq: Dictionary, mi: MeshInstance3D, along_x: bool):
	mi.visible = false
	var axis := Vector3(1, 0, 0) if along_x else Vector3(0, 0, 1)
	var c: Vector3 = gq.at
	var lo := -0.17; var hi := 0.17
	# the window's boards round the gap give the seam's two ends (env.glb board_*, the wall's axis)
	var found := false
	var nn := Vector3(float(gq.n[0]), 0.0, float(gq.n[1]))
	var abs_ := []
	var face := -99.0
	for b in main.S.env_node.find_children("board_*", "MeshInstance3D", true, false):
		var m := b as MeshInstance3D
		if String(m.name).begins_with("board_cellar") or not m.is_visible_in_tree(): continue
		var ab: AABB = m.global_transform * m.get_aabb()
		var bc := ab.get_center()
		if Vector2(bc.x - c.x, bc.z - c.z).length() > 0.9 or absf(bc.y - c.y) > 0.9: continue
		abs_.append(ab)
		face = maxf(face, maxf((ab.position - c).dot(nn), (ab.end - c).dot(nn)))   # the boards' inside face
		var a0: float = (ab.position - c).dot(axis); var a1: float = (ab.end - c).dot(axis)
		if not found: lo = minf(a0, a1); hi = maxf(a0, a1); found = true
		else: lo = minf(lo, minf(a0, a1)); hi = maxf(hi, maxf(a0, a1))
	if not found or hi - lo < 0.3: lo = -0.3; hi = 0.3
	lo += 0.02; hi -= 0.02
	# 試作313 #22（ユーザー「テープがぶつ切りになっているのには違和感がある。実際に隙間がある場所に張りたい」）: the slit came
	# from the boards' boxes in the world, and a board nailed a little crooked has a box taller than itself: the boxes
	# overlapped, no slit was found, and the tape ran across the middle of a board at the wind's height. Now each board's
	# own top and bottom edge (its mesh frame), the slit the pair of edges nearest the wind's place, and the seam runs
	# from where the two boards begin to overlap to where they stop, at the slit's own slant
	var edges := []   # [top_y_at(a), bottom_y_at(a), a0, a1] per board, as lines in the seam's axis
	for b in main.S.env_node.find_children("board_*", "MeshInstance3D", true, false):
		var m := b as MeshInstance3D
		if String(m.name).begins_with("board_cellar") or not m.is_visible_in_tree(): continue
		var wab: AABB = m.global_transform * m.get_aabb()
		var bc := wab.get_center()
		if Vector2(bc.x - c.x, bc.z - c.z).length() > 0.9 or absf(bc.y - c.y) > 0.9: continue
		var la: AABB = m.get_aabb(); var sz := la.size
		# (sorted, so that two equal sides never give the same axis twice: a board's box can tie, and 3 - 0 - 0 was no axis)
		# (2026-12-11 #14: by the sides as they stand in the world: a board that is a unit box scaled by its node had three
		# equal sides, and its "length" came out as its thickness: no slit was found next to it)
		var bs := m.global_transform.basis
		var wsz := Vector3(sz.x * bs.x.length(), sz.y * bs.y.length(), sz.z * bs.z.length())
		var ord := [0, 1, 2]; ord.sort_custom(func(i, j): return wsz[i] > wsz[j])
		var ax_l: int = ord[0]; var ax_h: int = ord[1]
		var lc := la.get_center()
		var hv := Vector3.ZERO; hv[ax_h] = sz[ax_h] * 0.5
		var lv := Vector3.ZERO; lv[ax_l] = sz[ax_l] * 0.5
		var T := m.global_transform
		var ends := []
		for sg in [1.0, -1.0]:   # the top edge's two ends, then the bottom's
			var e0: Vector3 = T * (lc + hv * sg - lv); var e1: Vector3 = T * (lc + hv * sg + lv)
			ends.append([e0, e1] if (e1 - e0).dot(axis) >= 0.0 else [e1, e0])
		var hi_e: Array = ends[0] if (ends[0][0] as Vector3).y + (ends[0][1] as Vector3).y > (ends[1][0] as Vector3).y + (ends[1][1] as Vector3).y else ends[1]
		var lo_e: Array = ends[1] if hi_e == ends[0] else ends[0]
		var fc := -99.0   # (#14: this board's own inside face, the tape lies on the slit's two boards, not on the deepest of all)
		for k in 8: fc = maxf(fc, (T * (lc + Vector3(sz.x * (0.5 if k & 1 else -0.5), sz.y * (0.5 if k & 2 else -0.5), sz.z * (0.5 if k & 4 else -0.5))) - c).dot(nn))
		edges.append({"top": hi_e, "bot": lo_e, "a0": ((hi_e[0] as Vector3) - c).dot(axis), "a1": ((hi_e[1] as Vector3) - c).dot(axis), "cy": bc.y, "f": fc})
	edges.sort_custom(func(p, q): return float(p.cy) < float(q.cy))
	var y_at := func(e: Array, a: float) -> float:
		var p0: Vector3 = e[0]; var p1: Vector3 = e[1]
		var a0: float = (p0 - c).dot(axis); var a1: float = (p1 - c).dot(axis)
		return lerpf(p0.y, p1.y, clampf((a - a0) / maxf(a1 - a0, 0.001), 0.0, 1.0))
	var best := 99.0; var cy0 := c.y
	var face_s := -99.0
	var slit := []   # [a_lo, a_hi, y at a_lo, y at a_hi]
	# (2026-12-11 #14: the board above is the nearest one over it, not the next by height: a window boarded in two columns
	# put a board of the other column between them, and 321's g1 found no slit at all)
	for i in edges.size():
		var lw: Dictionary = edges[i]; var up := {}; var a_lo := 0.0; var a_hi := 0.0; var gap := 99.0
		for j in edges.size():
			if j == i: continue
			var cj: Dictionary = edges[j]
			if float(cj.cy) <= float(lw.cy): continue
			var l0 := maxf(minf(float(lw.a0), float(lw.a1)), minf(float(cj.a0), float(cj.a1))) + 0.02
			var h0 := minf(maxf(float(lw.a0), float(lw.a1)), maxf(float(cj.a0), float(cj.a1))) - 0.02
			if h0 - l0 < 0.25: continue
			var g: float = y_at.call(cj.bot, (l0 + h0) * 0.5) - y_at.call(lw.top, (l0 + h0) * 0.5)
			if g > -0.005 and g < gap: gap = g; up = cj; a_lo = l0; a_hi = h0
		if up.is_empty(): continue
		var am := (a_lo + a_hi) * 0.5
		if gap < 0.002 or gap > 0.12: continue
		var ym: float = (y_at.call(up.bot, am) + y_at.call(lw.top, am)) * 0.5
		if absf(ym - cy0) < best and absf(ym - cy0) < 0.5:
			best = absf(ym - cy0)
			trace["slit_h"] = gap
			face_s = maxf(float(lw.f), float(up.f))
			slit = [a_lo, a_hi, (y_at.call(up.bot, a_lo) + y_at.call(lw.top, a_lo)) * 0.5, (y_at.call(up.bot, a_hi) + y_at.call(lw.top, a_hi)) * 0.5]
	if not slit.is_empty():
		lo = slit[0]; hi = slit[1]; c.y = (float(slit[2]) + float(slit[3])) * 0.5
	if face_s > -50.0 and not "--tapenolight" in OS.get_cmdline_user_args(): face = face_s
	var off := nn * ((face + 0.004) if face > -50.0 else 0.012)
	if "--seamdbg" in OS.get_cmdline_user_args():
		print("SEAMDBG face=%.3f slit face=%.3f" % [face, face_s])
		for q in main.find_children("*", "MeshInstance3D", true, false):
			var mq := q as MeshInstance3D
			if not mq.is_visible_in_tree(): continue
			var qb: AABB = mq.global_transform * mq.get_aabb()
			if qb.size.length() > 6.0: continue
			if qb.end.y < 0.8 or qb.position.y > 1.4: continue
			var qc := qb.get_center()
			if Vector2(qc.x - c.x, qc.z - c.z).length() > 0.8: continue
			print("SEAMDBG mesh %s %s" % [mq.name, str(qb)])
	trace["seam"] = true; trace["s0"] = c + off + axis * lo; trace["s1"] = c + off + axis * hi
	if not slit.is_empty():   # (the slit's slant)
		trace.s0 = Vector3((trace.s0 as Vector3).x, float(slit[2]), (trace.s0 as Vector3).z)
		trace.s1 = Vector3((trace.s1 as Vector3).x, float(slit[3]), (trace.s1 as Vector3).z)
	gq.player.global_position = (trace.s0 as Vector3).lerp(trace.s1 as Vector3, 0.5)
	trace["seam_len"] = hi - lo; trace["at"] = 0.0; trace["strips"] = []; trace["cur"] = null
	var nb := maxi(8, int(round((hi - lo) / SEAM_BIN)))
	var bins := []; bins.resize(nb); bins.fill(0)
	trace["bins"] = bins; trace["off"] = 0.0; trace["mv"] = Vector2.ZERO; trace["drift"] = 0.0; trace["last_bin"] = -1
	var roll := MeshInstance3D.new(); var rm := TorusMesh.new(); rm.inner_radius = 0.022; rm.outer_radius = 0.034; roll.mesh = rm
	var rmat := StandardMaterial3D.new(); rmat.albedo_color = Color(0.16, 0.16, 0.17); rmat.roughness = 0.5; roll.material_override = rmat
	roll.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; add_child(roll)
	roll.basis = Basis(Vector3.RIGHT, PI * 0.5) if along_x else Basis(Vector3.FORWARD, PI * 0.5)
	trace["roll"] = roll
	_seam_glow(gq)
	# the wind's sound sits at the open part's middle (where the flame leans)
	print("STORY seam %s len=%.2f y=%.2f slit=%.2f boards=%d" % [gq.key, hi - lo, c.y, best, edges.size()])
	if "--seamdbg" in OS.get_cmdline_user_args():
		for e in edges: print("SEAMDBG cy=%.3f a=%.2f..%.2f top=%s bot=%s" % [float(e.cy), float(e.a0), float(e.a1), str(e.top), str(e.bot)])

# 試作313 #24（ユーザー「扉だけテープ張りの操作感が変わってない」）: the back door's edge was still 283's hold-Ｅ bar. The same
# hand as the windows now: the seam on the latch side, from the sill up to the head (plan y 5.335, the leaf's inside face 9.975),
# the mouse up and down runs the roll, held Ｅ presses, too fast creases, off the line misses
func _seam_start_door(gq: Dictionary, mi: MeshInstance3D):
	mi.visible = false
	var s0 := gp(9.972, 5.335, 0.06); var s1 := gp(9.972, 5.335, 1.88)
	trace["seam"] = true; trace["s0"] = s0; trace["s1"] = s1
	var nn := Vector3(float(gq.n[0]), 0.0, float(gq.n[1])).normalized()
	trace["sd"] = nn.cross((s1 - s0).normalized()).normalized()
	trace["seam_len"] = s0.distance_to(s1); trace["at"] = 0.0; trace["strips"] = []; trace["cur"] = null
	var nb := maxi(8, int(round(float(trace.seam_len) / SEAM_BIN)))
	var bins := []; bins.resize(nb); bins.fill(0)
	trace["bins"] = bins; trace["off"] = 0.0; trace["mv"] = Vector2.ZERO; trace["drift"] = 0.0; trace["last_bin"] = -1
	var roll := MeshInstance3D.new(); var rm := TorusMesh.new(); rm.inner_radius = 0.022; rm.outer_radius = 0.034; roll.mesh = rm
	var rmat := StandardMaterial3D.new(); rmat.albedo_color = Color(0.16, 0.16, 0.17); rmat.roughness = 0.5; roll.material_override = rmat
	roll.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; add_child(roll); roll.basis = Basis(Vector3.RIGHT, PI * 0.5)
	trace["roll"] = roll
	_seam_glow(gq)

# 試作311（#22、ユーザー 2026-12-02 11時41分「浮きの演出は入れなくていいかな。他全てオッケー」）: the tape is a hand's work now.
# The mouse pulls the roll along the gap; Ｅ (or the left button) held presses the tape off it onto the seam, letting go cuts it.
# Pulled too fast, the tape wrinkles and does not take there; strayed off the line (up or down, the hand drifts a little on its
# own), it misses the slit. Either way the wind still gets through at that spot. Tape laid over it again closes it. When the
# whole seam is covered and the hand lets go, it is done, whatever is left: a leak goes on whistling thin from where it is,
# and Makoto's flame leans to it. No score; Makoto says one line. Nothing is lifted again later.
# 2026-12-11（ユーザー、試作321 #14「テープ貼る場面、どこに貼ったらいいか、どうすれば上手く貼れるのかがつかめない」、
# 案「隙間から漏れる光の筋をなぞる」）: the slit shows itself as a thin line of the storm's light coming through, brighter when the
# lightning goes. Where good tape is laid the line goes out; under a wrinkled or strayed piece it still leaks, dimmer. So where to
# tape is the light, and whether it took is the light going out. (--tapenolight: without, to compare)
const GLOW_SH := """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
instance uniform float glow = 1.0;
instance uniform float core_w = 0.16;
void fragment() {
	float d = abs(UV.y - 0.5) * 2.0;
	float core = smoothstep(core_w, core_w * 0.4, d);
	float halo = exp(-d * d * 7.0) * 0.22;
	ALBEDO = vec3(0.72, 0.80, 1.0) * (core * 1.5 + halo) * glow;
}
"""
func _seam_glow(gq: Dictionary):
	if "--tapenolight" in OS.get_cmdline_user_args(): return
	var s0: Vector3 = trace.s0; var s1: Vector3 = trace.s1
	var dir := (s1 - s0).normalized()
	var nn := Vector3(float(gq.n[0]), 0.0, float(gq.n[1])).normalized()
	var upv := nn.cross(dir).normalized()
	if upv.y < 0.0 or (absf(upv.y) < 0.01 and upv.dot(trace.get("sd", upv)) < 0.0): upv = -upv
	var nb: int = (trace.bins as Array).size()
	var seg := s0.distance_to(s1) / nb
	var sh := Shader.new(); sh.code = GLOW_SH
	var mat := ShaderMaterial.new(); mat.shader = sh
	var q := QuadMesh.new(); q.size = Vector2(seg * 1.04, clampf(float(trace.get("slit_h", 0.0)) * 2.4, 0.06, 0.16))
	var glow := []
	for bi in nb:
		var g := MeshInstance3D.new(); g.mesh = q; g.material_override = mat
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		add_child(g)
		g.global_transform = Transform3D(Basis(dir, upv, dir.cross(upv)), s0.lerp(s1, (float(bi) + 0.5) / nb) + nn * 0.002)
		g.set_instance_shader_parameter("glow", 1.0)
		g.set_instance_shader_parameter("core_w", clampf(float(trace.get("slit_h", 0.0)) / q.size.y, 0.16, 0.5))
		glow.append(g)
	trace["glow"] = glow; trace["glow_v"] = []
	(trace.glow_v as Array).resize(nb); (trace.glow_v as Array).fill(1.0)

func _seam_glow_tick(dt: float):
	if not trace.has("glow"): return
	var bins: Array = trace.bins; var glow: Array = trace.glow; var gv: Array = trace.glow_v
	var bolt := 0.0
	if main.lights.has("bolt") and is_instance_valid(main.lights.bolt): bolt = clampf(float(main.lights.bolt.light_energy) / 22.0, 0.0, 1.0)
	var t := Time.get_ticks_msec() * 0.001
	for bi in glow.size():
		var want := 1.0 if int(bins[bi]) == 0 else (0.0 if int(bins[bi]) == 1 else 0.4)
		gv[bi] = move_toward(float(gv[bi]), want, dt * 4.0)
		var fl := 0.85 + 0.15 * sin(t * 3.1 + bi * 0.7) * sin(t * 1.7)
		(glow[bi] as MeshInstance3D).set_instance_shader_parameter("glow", float(gv[bi]) * (fl + 2.5 * bolt))
		(glow[bi] as MeshInstance3D).visible = float(gv[bi]) > 0.001

const SEAM_BIN := 0.03         # metres of seam one piece of tape lays
const SEAM_FAST := 0.55        # metres a second: faster than this, it wrinkles
const SEAM_MISS := 0.018       # metres off the slit's middle: the tape misses it
const SEAM_MOUSE := 0.0008     # metres the roll moves for a pixel of the mouse
func _seam_tick(dt: float, held: bool):
	var gq: Dictionary = trace.gq
	var L: float = trace.seam_len
	var s0: Vector3 = trace.s0; var s1: Vector3 = trace.s1
	var dir := (s1 - s0).normalized()
	var bins: Array = trace.bins
	var nb := bins.size()
	var cc: Camera3D = trace.cc if trace.has("cc") else null
	var sd: Vector3 = trace.get("sd", Vector3.UP)   # off the line: up for a window's slit, sideways for the door's seam
	# the mouse moves the roll the way the seam runs on the screen (left-right for a window, up-down for the door: 試作313 #24)
	var ax := Vector2(1.0, 0.0); var sx := Vector2(0.0, 1.0)
	if cc:
		ax = Vector2(cc.global_basis.x.dot(dir), cc.global_basis.y.dot(dir)).normalized()
		sx = Vector2(cc.global_basis.x.dot(sd), cc.global_basis.y.dot(sd)).normalized()
	var mv: Vector2 = trace.mv; trace.mv = Vector2.ZERO
	var at0: float = trace.at
	if bool(trace.hold):   # the run: an even hand along the line
		held = float(trace.at) < L   # (and lets go at the end)
		trace.at = minf(L, float(trace.at) + dt * 0.3); trace.off = move_toward(float(trace.off), 0.0, dt * 0.1)
		if "--tapebad" in OS.get_cmdline_user_args():   # (the check only: a stretch pulled too fast, a stretch off the line)
			var u := float(trace.at) / L
			if u > 0.25 and u < 0.4: trace.at = minf(L, float(trace.at) + dt * 0.6)
			trace.off = 0.03 if (u > 0.55 and u < 0.7) else 0.0
	else:
		trace.at = clampf(float(trace.at) + (mv.x * ax.x - mv.y * ax.y) * SEAM_MOUSE, 0.0, L)
		# the hand drifts off the line a little on its own (a slow wander), and the mouse brings it back
		trace.drift = float(trace.drift) + dt
		var wander := 0.004 * sin(float(trace.drift) * 1.3) + 0.003 * sin(float(trace.drift) * 2.9 + 1.0)
		trace.off = clampf(float(trace.off) + (mv.x * sx.x - mv.y * sx.y) * SEAM_MOUSE + (wander * dt * 3.0 if held else 0.0), -0.06, 0.06)
	var off: float = trace.off
	var speed := absf(float(trace.at) - at0) / maxf(dt, 0.001)
	var p := s0 + dir * float(trace.at) + sd * off
	(trace.roll as Node3D).global_position = p + Vector3(gq.n[0] * 0.03, -0.035, gq.n[1] * 0.03)
	if held and not bool(trace.get("was", false)):
		Sound.one(self, "ch3_tape", -12.0, p)
		# 試作313 #22: one press, one strip off the roll (it was a box for every 3 cm of seam, each set a little apart)
		var rmi := MeshInstance3D.new(); rmi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		var rm := StandardMaterial3D.new(); rm.vertex_color_use_as_albedo = true; rm.roughness = 0.6; rm.cull_mode = BaseMaterial3D.CULL_DISABLED
		rmi.material_override = rm; add_child(rmi)
		trace["run"] = {"mi": rmi, "pts": [[at0, off, 1]], "layer": (trace.strips as Array).size() % 3}
		(trace.strips as Array).append(rmi)
	if held and trace.get("run") != null:
		var pts: Array = trace.run.pts
		var kind_now := 2 if speed > SEAM_FAST else (3 if absf(off) > SEAM_MISS else 1)
		if absf(float(trace.at) - float(pts[-1][0])) > 0.004: pts.append([float(trace.at), off, kind_now]); _seam_ribbon(gq)
	if held:
		# every piece of seam the roll passes over while pressed gets tape: good, wrinkled, or off the line
		var b0 := clampi(int(at0 / L * nb), 0, nb - 1); var b1 := clampi(int(float(trace.at) / L * nb), 0, nb - 1)
		var kind := 1
		if speed > SEAM_FAST: kind = 2
		elif absf(off) > SEAM_MISS: kind = 3
		for bi in range(mini(b0, b1), maxi(b0, b1) + 1):
			if int(bins[bi]) == 1: continue                  # tape over good tape changes nothing
			if kind != 1 and int(bins[bi]) != 0: continue    # a bad piece over a bad one: still a leak
			bins[bi] = kind
		trace.last_bin = b1
		if absf(float(trace.at) - at0) > 0.0005:
			trace.snd = float(trace.snd) + dt
			if float(trace.snd) > (0.07 if kind == 2 else 0.12):
				trace.snd = 0.0
				var pl := Sound.one(self, "ch3_tape", -17.0 if kind != 2 else -13.0, p)
				if pl is AudioStreamPlayer3D: (pl as AudioStreamPlayer3D).pitch_scale = randf_range(0.95, 1.15) * (1.25 if kind == 2 else 1.0)
	if not held and bool(trace.get("was", false)):   # cut
		Sound.one(self, "ch3_tape", -7.0, p)
		trace.last_bin = -1; trace["run"] = null
	trace["was"] = held
	# the wind: from what is still open or leaking, quieter as the seam closes
	var open_n := 0; var leak_mid := 0.0
	for bi in nb:
		if int(bins[bi]) != 1: open_n += 1; leak_mid += (float(bi) + 0.5) / nb * L
	var wp: AudioStreamPlayer3D = gq.player
	if wp:
		wp.volume_db = lerpf(-30.0, -6.0, float(open_n) / nb) if open_n > 0 else -40.0
		if open_n > 0: wp.global_position = s0 + dir * (leak_mid / open_n)
	_seam_glow_tick(dt)
	var covered := true
	for v in bins:
		if int(v) == 0: covered = false; break
	if covered and not held: _trace_end()
	if not trace.has("shot") and not trace.is_empty():   # --tapeshot=png: a still mid-game (the check only)
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--tapeshot=") and float(trace.at) / L > 0.6 and held:
				trace["shot"] = true
				get_viewport().get_texture().get_image().save_png(a.substr(11)); print("TAPESHOT ", a.substr(11)); get_tree().create_timer(0.3).timeout.connect(get_tree().quit)

# the strip of this press, as the roll went: flat on the slit, off it where the hand strayed, and where it was pulled too fast
# narrower and creased off the wood (a lighter crease catches the light). One ribbon, end to end
func _seam_ribbon(gq: Dictionary):
	var run: Dictionary = trace.run
	var pts: Array = run.pts
	if pts.size() < 2: return
	var s0: Vector3 = trace.s0; var s1: Vector3 = trace.s1
	var dir := (s1 - s0).normalized()
	var nn := Vector3(float(gq.n[0]), 0.0, float(gq.n[1])).normalized()
	var upv := nn.cross(dir).normalized()
	if upv.y < 0.0: upv = -upv
	var lift := nn * (0.0006 + 0.0004 * float(run.layer))
	var stl := SurfaceTool.new(); stl.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev := []
	for i in pts.size():
		var q: Array = pts[i]
		var k := int(q[2])
		var w := 0.048 if k != 2 else 0.036
		var crease := nn * (0.005 * absf(sin(float(q[0]) * 160.0)) if k == 2 else 0.0)
		var c := s0 + dir * float(q[0]) + (trace.get("sd", Vector3.UP) as Vector3) * float(q[1]) + lift + crease
		var col := Color(0.16, 0.16, 0.17) if k != 2 else Color(0.27, 0.27, 0.28)
		var cur := [c - upv * w * 0.5, c + upv * w * 0.5, col]
		if not prev.is_empty():
			for v in [[prev[0], prev[2]], [cur[0], cur[2]], [cur[1], cur[2]], [prev[0], prev[2]], [cur[1], cur[2]], [prev[1], prev[2]]]:
				stl.set_color(v[1]); stl.set_normal(nn); stl.add_vertex(v[0])
		prev = cur
	(run.mi as MeshInstance3D).mesh = stl.commit()

# one piece of tape over one bin of the seam: flat on the line (good), crumpled (pulled too fast), or off the slit
func _seam_piece(gq: Dictionary, bi: int, nb: int, kind: int, off: float):
	var L: float = trace.seam_len
	var s0: Vector3 = trace.s0; var s1: Vector3 = trace.s1
	var dir := (s1 - s0).normalized()
	var seg := L / nb
	var st := MeshInstance3D.new(); var bm := BoxMesh.new()
	var w := 0.05 if kind != 2 else 0.036   # a wrinkled piece gathers up narrower
	bm.size = Vector3(seg * 1.12, w, 0.002) if trace.along_x else Vector3(0.002, w, seg * 1.12); st.mesh = bm
	# 試作311: the light cloth tape of 283 was lost on the lamp-lit boards in the print (grey came out the boards' own tone).
	# 「撮影のテープなら、ある」: the crew's black gaffer tape, as everywhere this night (ch5 peels the same). Creases catch the light
	var m := StandardMaterial3D.new(); m.roughness = 0.62 if kind != 2 else 0.32; m.metallic = 0.0
	m.albedo_color = Color(0.16, 0.16, 0.17).lightened(randf() * 0.04 + (0.12 if kind == 2 else 0.0))
	st.material_override = m; st.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; add_child(st)
	var nn := Vector3(float(gq.n[0]), 0.0, float(gq.n[1])).normalized()
	var c := s0 + dir * ((float(bi) + 0.5) * seg) + Vector3.UP * off + nn * (0.0005 * float((trace.strips as Array).size() % 3))
	var bs := Basis(nn, deg_to_rad(randf_range(-1.0, 1.0)))
	if kind == 2:   # the creases: the piece buckles off the wood, each a little differently
		bs = Basis(nn, deg_to_rad(randf_range(-14.0, 14.0))) * Basis(dir.cross(nn).normalized(), deg_to_rad(randf_range(-35.0, 35.0)))
		c += nn * 0.006
	st.global_transform = Transform3D(bs, c)
	(trace.strips as Array).append(st)

func _gap_point(gq: Dictionary, u: float) -> Vector3:
	var along := Vector3(1, 0, 0) if trace.along_x else Vector3(0, 0, 1)
	return (gq.at as Vector3) + Vector3(gq.n[0] * 0.012, 0.0, gq.n[1] * 0.012) + along * (u - 0.5) * 0.34

func _multi_tick(dt: float, held: bool):
	var gq: Dictionary = trace.gq
	var cover: Array = trace.cover
	if bool(trace.hold):   # the run: the roll to the first open place
		var first := 0
		while first < MULTI_BINS and float(cover[first]) >= 1.0: first += 1
		var want: float = clampf((float(first) + 0.05) / MULTI_BINS, 0.0, 1.0)   # (a strip covers from the bin it starts in: +0.08 started past the open bin, and the run never closed it)
		if trace.cur == null: trace.u = move_toward(float(trace.u), want, dt * 1.2)
		held = trace.cur != null or absf(float(trace.u) - want) < 0.02
		if trace.cur != null and float(trace.len) >= STRIP_MAX: held = false
	elif trace.cur == null:
		trace.u = clampf(float(trace.u) + Input.get_last_mouse_velocity().x * dt * 0.0012, 0.0, 1.0)
	var at := _gap_point(gq, float(trace.u))
	(trace.roll as Node3D).global_position = at + Vector3(gq.n[0] * 0.03, -0.035, gq.n[1] * 0.03)
	if held and trace.cur == null:   # a new strip from the roll
		var st := MeshInstance3D.new(); var bm := BoxMesh.new()
		bm.size = Vector3(1.0, 0.048, 0.003) if trace.along_x else Vector3(0.003, 0.048, 1.0); st.mesh = bm
		var m := StandardMaterial3D.new(); m.albedo_color = Color(0.16, 0.16, 0.17).darkened(randf() * 0.06); m.roughness = 0.5; m.metallic = 0.1
		st.material_override = m; st.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; add_child(st)
		var n_strip: int = (trace.strips as Array).size()
		var tilt: float = deg_to_rad([14.0, -11.0, 7.0, -16.0, 4.0][n_strip % 5] + randf_range(-3.0, 3.0))
		st.set_meta("u0", float(trace.u)); st.set_meta("tilt", tilt)
		trace.cur = st; trace.len = 0.0
		Sound.one(self, "ch3_tape", -12.0, gq.at)
	if trace.cur != null:
		var st: MeshInstance3D = trace.cur
		if held:
			trace.len = minf(STRIP_MAX, float(trace.len) + dt * STRIP_MAX / STRIP_SECS)
			trace.snd = float(trace.snd) + dt
			if float(trace.snd) > 0.12:
				trace.snd = 0.0
				var pl := Sound.one(self, "ch3_tape", -17.0, gq.at)
				if pl is AudioStreamPlayer3D: (pl as AudioStreamPlayer3D).pitch_scale = randf_range(0.95, 1.15)
		var u0: float = st.get_meta("u0"); var L: float = maxf(0.004, float(trace.len))
		var c := _gap_point(gq, u0) + (Vector3(1, 0, 0) if trace.along_x else Vector3(0, 0, 1)) * L * 0.5
		var axis := Vector3(float(gq.n[0]), 0.0, float(gq.n[1])).normalized()
		st.global_transform = Transform3D(Basis(axis, float(st.get_meta("tilt"))) * Basis.from_scale(Vector3(L, 1, 1) if trace.along_x else Vector3(1, 1, L)), c)
		trace.u = clampf(u0 + L / 0.34, 0.0, 1.0)
		if not held or float(trace.len) >= STRIP_MAX:   # torn off
			Sound.one(self, "ch3_tape", -7.0, gq.at)
			var a := int(floor(u0 * MULTI_BINS)); var b := int(ceil((u0 + L / 0.34) * MULTI_BINS))
			for i in range(maxi(0, a), mini(MULTI_BINS, b)): cover[i] = 1.0
			(trace.strips as Array).append(st); trace.cur = null
	var k := 0.0
	for v in cover: k += float(v)
	k /= MULTI_BINS
	var wp: AudioStreamPlayer3D = gq.player
	if wp: wp.volume_db = lerpf(-6.0, -30.0, k)
	if k >= 0.99 and trace.cur == null: _trace_end()
	if not trace.has("shot"):   # --tapeshot=png: a still mid-game (the check only)
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--tapeshot=") and k > 0.3 and trace.cur != null and float(trace.len) > 0.09:
				trace["shot"] = true
				get_viewport().get_texture().get_image().save_png(a.substr(11)); print("TAPESHOT ", a.substr(11)); get_tree().create_timer(0.3).timeout.connect(get_tree().quit)

# 試作304（#19）: the front door's foot. The same close shot and the same hold-Ｅ run of the roll as the window seams; but the
# wood is wet from the rain under it: each strip, cut, lifts at its end, curls off the door and drops to the wet tiles. Three
# tries; after the third Mio lets the roll down and Makoto says what both see (目張り.玄関). Nothing to fail: it cannot be done
var ftry := {}
const FTRY_N := 3
func _front_try_start():
	# 試作310 の感想 #23（ユーザー「玄関の下のテープを貼ろうとしたら画面が外になっていた」）: the plan's y was turned the wrong way
	# (6.3 - y): the strip and the camera stood 12 m out in the wood. Godot z = plan y - 6.3; the room is toward +z
	var y_door: float = FRONT_DOOR[1] + 0.06 - 6.3    # (godot z of the door's inside face)
	var s0 := Vector3(FRONT_DOOR[0] - 4.8 - 0.36, 0.035, y_door)
	var s1 := Vector3(FRONT_DOOR[0] - 4.8 + 0.36, 0.035, y_door)
	var roll := MeshInstance3D.new(); var rm := TorusMesh.new(); rm.inner_radius = 0.022; rm.outer_radius = 0.034; roll.mesh = rm
	var rmat := StandardMaterial3D.new(); rmat.albedo_color = Color(0.16, 0.16, 0.17); rmat.roughness = 0.5; roll.material_override = rmat
	roll.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; add_child(roll); roll.basis = Basis(Vector3.RIGHT, PI * 0.5)
	var cc := Camera3D.new(); cc.fov = 50.0; cc.near = 0.02; add_child(cc)
	var mid := s0.lerp(s1, 0.5)
	cc.look_at_from_position(mid + Vector3(-0.15, 0.42, 0.72), mid + Vector3(0, 0.06, 0), Vector3.UP)
	cc.make_current()
	player.look_enabled = false; player.move_enabled = false
	ftry = {"s0": s0, "s1": s1, "at": 0.0, "n": 0, "cur": null, "cc": cc, "roll": roll, "snd": 0.0, "wait": 0.0, "fallen": [], "mv": 0.0}
	Sound.one(self, "ch3_tape", -10.0, mid)
	# 2026-12-20（ユーザー試作333「ここも他のテープ張りと同じ動作に。あと、扉の下が開いていることがわかるようにしたい。そこにテープを
	# 貼ろうとする」）: the same hands as at the windows (the mouse moves the roll along, E held pulls it out, let go cuts), and
	# under the door a slit of the night: the strips go across it
	note_lb.text = T("［マウス　ずらす　　Ｅ（押したまま）　引き出す、離して　切る］")
	_front_slit(s0, s1)

func _front_try_tick(dt: float):
	var s0: Vector3 = ftry.s0; var s1: Vector3 = ftry.s1
	var L := s0.distance_to(s1); var dir := (s1 - s0).normalized()
	if float(ftry.wait) > 0.0:
		ftry.wait = float(ftry.wait) - dt
		if float(ftry.wait) <= 0.0 and int(ftry.n) >= FTRY_N: _front_try_end()
		return
	var held: bool = Input.is_key_pressed(KEY_E) or (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED)
	if demo_on: held = float(ftry.at) < 0.32 + 0.08 * int(ftry.n)   # (the playthrough: three pulls, each a little longer)
	if ftry.cur == null:   # (the mouse moves the roll along the door's foot, as at the window seams)
		ftry.at = clampf(float(ftry.at) + float(ftry.mv) * 0.0012, 0.0, L - 0.06); ftry.mv = 0.0
		if demo_on and int(ftry.n) == 0 and float(ftry.at) == 0.0: ftry.at = 0.08
	var p := s0 + dir * float(ftry.at)
	(ftry.roll as Node3D).global_position = p + Vector3(0, 0.03, 0.035)
	if held and ftry.cur == null:
		var st := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(1.0, 0.05, 0.002); st.mesh = bm
		var m := StandardMaterial3D.new(); m.albedo_color = Color(0.16, 0.16, 0.17); m.roughness = 0.45; m.metallic = 0.05
		st.material_override = m; st.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; add_child(st)
		st.set_meta("a0", float(ftry.at))
		ftry.cur = st
		Sound.one(self, "ch3_tape", -12.0, p)
	if ftry.cur != null:
		var st: MeshInstance3D = ftry.cur
		if held:
			ftry.at = minf(L, float(ftry.at) + dt * SEAM_SPEED)
			ftry.snd = float(ftry.snd) + dt
			if float(ftry.snd) > 0.12:
				ftry.snd = 0.0
				var pl := Sound.one(self, "ch3_tape", -17.0, p)
				if pl is AudioStreamPlayer3D: (pl as AudioStreamPlayer3D).pitch_scale = randf_range(0.95, 1.15)
		var a0: float = st.get_meta("a0"); var ln := maxf(0.004, float(ftry.at) - a0)
		st.global_transform = Transform3D(Basis.from_scale(Vector3(ln, 1, 1)), s0 + dir * (a0 + ln * 0.5))
		if not held or float(ftry.at) >= L:   # cut: and it lets go of the wet wood
			Sound.one(self, "ch3_tape", -7.0, p)
			ftry.cur = null; ftry.n = int(ftry.n) + 1
			var t0 := st.global_transform
			var tw := create_tween()
			tw.tween_interval(0.35)
			# its far end lifts first, then the whole strip curls off and lies on the tiles, darker where it is wet
			tw.tween_property(st, "global_transform", Transform3D(t0.basis.rotated(Vector3.RIGHT, 0.5).rotated(Vector3.UP, 0.12), t0.origin + Vector3(0, -0.006, 0.02)), 0.45).set_trans(Tween.TRANS_SINE)
			tw.tween_property(st, "global_transform", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5).rotated(Vector3.UP, randf_range(-0.3, 0.3)) * Basis.from_scale(Vector3(maxf(0.004, ln * 0.8), 1, 1)), t0.origin + Vector3(0, -0.03, 0.07)), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_callback(func(): (st.material_override as StandardMaterial3D).albedo_color = Color(0.16, 0.16, 0.17); Sound.one(self, "ch3_gapfront", -14.0, t0.origin))
			(ftry.fallen as Array).append(st)
			ftry.at = a0   # (the next try from where this one began: nothing of it held)
			ftry.wait = 1.4 if int(ftry.n) < FTRY_N else 2.0

func _front_try_end():
	if is_instance_valid(ftry.cc): (ftry.cc as Camera3D).queue_free()
	if is_instance_valid(ftry.roll): (ftry.roll as Node).queue_free()
	(player.get_node("Head/Camera") as Camera3D).make_current()
	player.look_enabled = true; player.move_enabled = true; note_lb.text = ""
	ftry = {}   # (the fallen strips stay on the tiles)
	front_seen = true
	var q: Array = B("目張り.玄関")
	if sealed_n >= 5: q.append_array(B("目張り.終わり"))
	_start(q)

func _press_seal():
	var gq := _near_gap()
	if gq.is_empty() or not _makoto_near(gq.at): return false
	_trace_start(gq)
	return true

func _seal_done(gq: Dictionary):
	var was_weak: bool = gq.get("weak", false)
	gq.erase("weak")
	_seal(gq)
	if was_weak: wind_dim[gq.key] = 0.8   # the thin wind fades from where it was, not from full
	sealed_n += 1; mio_n += 1
	talk_with = "makoto"
	var q: Array = []
	var leak := String(gq.get("leak", ""))
	if leak != "": q.append_array(B("目張り.%s" % leak))   # 試作311 (#22): one line on how it went, no score
	if gq.key == "g5": q.append_array(B("目張り.勝手口"))
	elif leak != "" and mio_n == 1: q.append_array(B("目張り.貼った.1.漏れ"))
	else: q.append_array(B("目張り.貼った.%d" % mini(mio_n, 2)))
	if mio_n == 2: q.append_array(B("目張り.問い"))
	if sealed_n >= 5: q.append_array(B("目張り.五つ"))
	_start(q)

func _wind_tick(dt: float):
	for k in wind_dim.keys():
		wind_dim[k] += dt
		for gq in gaps:
			if gq.key != k: continue
			var p: AudioStreamPlayer3D = gq.player
			p.volume_db = lerpf(-6.0, -60.0, clampf(wind_dim[k] / 1.6, 0.0, 1.0))
			if wind_dim[k] > 1.7: p.stop(); wind_dim.erase(k)

# ---------------------------------------------------------------- 零時四十五分: upstairs
func _item_looked() -> String:
	var cam: Camera3D = player.get_node("Head/Camera")
	var best := ""; var ba := 99.0
	for k in up_items:
		var it: Dictionary = up_items[k]
		if k == "blanket" and has_blanket: continue
		var to: Vector3 = (it.pos as Vector3) - cam.global_position
		var reach := 3.2 if k == "window" else 1.9
		if not _aim_ok(to, reach, 22.0): continue   # 試作281: 16° was narrow (story.gd _aim_ok)
		var a := (-cam.global_basis.z).angle_to(to)
		if a < ba: ba = a; best = k
	return best

# 2026-12-23（ユーザー、試作349「中盤までゾンビの存在をプレイヤーにもう少し信じさせたい」）: seen with her own eyes, and true: as she takes
# the blanket it lightens over the front window. Down by the car someone stands in the rain, not moving, the face up to the house,
# one arm going up, slowly, and falling. It is Natsuki, who saw Mio at the window and got out and waved (she says so to Kiryu at
# 2時, ch8.txt). When Mio looks again there is no one. --noyard: without it
var yard_t := -1.0             # since the flash; -1 before
var yard_seen := false
var yard_look := 0.0
var yard_gone := false
var yard_arm: SkeletonModifier3D
var yard_flash: Array = []
const YARD_AT := [4.65, -8.5]   # plan: beside the car, her middle 0.86 m from its nearest point. Nearer the house (4.6, -5.6) the sill and the curtain hid her from anyone not right at the glass
func _car_rids() -> Array[RID]:
	var ex: Array[RID] = []
	for sb in main.S.env_node.find_children("*", "StaticBody3D", true, false):
		if String(sb.name).begins_with("ext_car") or String(sb.get_parent().name).begins_with("ext_car"): ex.append((sb as StaticBody3D).get_rid())
	return ex
func _yard_on():
	if yard_t >= 0.0 or not main.S.has("natsuki_node") or "--noyard" in OS.get_cmdline_user_args(): return
	yard_t = 0.0
	var win := gp(1.5, 0.06, F2 + 1.3)
	# 2026-12-23（ユーザー「車にめり込んでない？」）: 1.9 m from the car's middle was over its back corner, and the ray for the ground
	# stopped on the car's own box: she stood in the air at the roof's height. On the ground now
	var at := gp(YARD_AT[0], YARD_AT[1], 0.0)
	var d := win - at; d.y = 0.0; d = d.normalized()
	var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 2.5, at - Vector3.UP * 6.0); q.exclude = _car_rids() + [player.get_rid()]
	var hit: Dictionary = player.get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty(): at.y = (hit.position as Vector3).y
	var n: Node3D = main.S.natsuki_node; n.visible = true
	main.set_stand("natsuki", "talk/idle", 0.0)
	var r := _rig("natsuki"); r.visible = true; r.global_transform = Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)), at)
	var sk: Skeleton3D = n.find_children("*", "Skeleton3D", true, false)[0]
	yard_arm = load("res://scripts/reach.gd").new(); yard_arm.side = "r"; yard_arm.w = 1.0; yard_arm.pole = -d * 0.2 + Vector3.DOWN; sk.add_child(yard_arm)
	for i in 2:   # the sky's light: behind her, on the car and the grass, so that she is a dark shape (lit from the house's side she was lost in the grain); and in at the window
		var l := OmniLight3D.new(); l.light_color = Color(0.80, 0.88, 1.0); l.light_energy = 0.0; l.shadow_enabled = false; l.light_specular = 0.3; l.light_volumetric_fog_energy = 0.0   # (the fog at the glass lit by it washed the whole view flat, and her with it)
		l.omni_range = 9.0 if i == 0 else 5.0; l.omni_attenuation = 0.6; add_child(l); yard_flash.append(l)
	yard_flash[0].global_position = at - d * 3.0 + Vector3.UP * 2.6; yard_flash[1].global_position = win + Vector3(0, 0.4, 0.45)
	get_tree().create_timer(1.6).timeout.connect(func(): Sound.one(self, "thunder2", -9.0, at + Vector3.UP * 12.0))
	print("STORY ch3 someone by the car at plan(%.1f, %.1f)" % [at.x + 4.8, at.z + 6.3])

func _yard_tick(dt: float):
	if yard_t < 0.0 or yard_gone: return
	yard_t += dt
	var cyc := fmod(yard_t, 7.0)   # it lightens again, so whoever is slow to the window sees it too
	var fl := exp(-pow((cyc - 0.35) / 0.05, 2.0)) + 0.7 * exp(-pow((cyc - 0.55) / 0.10, 2.0)) + 0.35 * exp(-pow((cyc - 0.95) / 0.22, 2.0))
	yard_flash[0].light_energy = 0.4 + 6.0 * fl; yard_flash[1].light_energy = 0.7 * fl
	var r := _rig("natsuki"); var b := r.global_basis
	var up := smoothstep(0.0, 2.2, fmod(yard_t, 5.2)) * (1.0 - smoothstep(2.6, 4.2, fmod(yard_t, 5.2)))   # slow up, and let fall: a tired wave through the rain on the glass
	yard_arm.target = r.global_position + b * Vector3(-0.30 - 0.12 * up, lerpf(0.80, 1.72, up), 0.10 + 0.22 * up)
	var cam: Camera3D = player.get_node("Head/Camera"); var to: Vector3 = r.global_position + Vector3.UP * 1.3 - cam.global_position
	var win := gp(1.5, 0.06, F2 + 1.3)
	var at_win: bool = Vector2(cam.global_position.x - win.x, cam.global_position.z - win.z).length() < 3.4 and player.global_position.y > F2 - 0.5
	var looking: bool = at_win and Vector2(cam.global_position.x - win.x, cam.global_position.z - win.z).length() < 1.7 and (-cam.global_basis.z).angle_to(to) < deg_to_rad(32.0)   # (1.7: from farther in, the sill hides her)
	yard_look = yard_look + dt if looking else 0.0
	if looking and not yard_seen and (fl > 0.5 or yard_look > 1.5):
		yard_seen = true; set_flag("yard_seen", true); print("STORY ch3 yard seen")
		get_tree().create_timer(1.8).timeout.connect(func(): _say_tes(B("二階.窓.人")[0].text))
	elif (yard_seen and yard_t > 3.0 and not (at_win and (-cam.global_basis.z).angle_to(to) < deg_to_rad(52.0))) or player.global_position.y < F2 - 1.2:
		yard_gone = true; _hide("natsuki"); (main.S.natsuki_node as Node3D).visible = false
		yard_arm.queue_free()
		for l in yard_flash: (l as Node).queue_free()
		if up_items.has("window"): up_items.window.block = "二階.窓.いない" if yard_seen else "二階.窓"

func _up_tick(_dt: float):
	if yard_t < 0.0 and "--yardnow" in OS.get_cmdline_user_args() and t_now > 8.0: _yard_on()   # check only
	_yard_tick(_dt)
	if car_glow: car_glow.light_energy = 0.9 + 0.1 * sin(t_now * 0.7)
	_wash_mirror_tick()
	if mode != FREE: return
	# 試作313 #25（ユーザー「階段から登ったタイミングで桐生から声をかけられて、この会話をする」、310 #24 に続いて2度目）: the
	# talk waited for her to look at him. He calls her as she comes up off the top step, and the talk is that one
	if not T1_TALK.has("kiryu") and _rig("kiryu") != null and _rig("kiryu").visible and player.global_position.y > F2 - 0.4:
		var mp := _plan_of(player)
		if Vector2(float(mp[0]) - 5.5, float(mp[1]) - 5.7).length() < 0.9: _talk_one("kiryu", true); return
	var k := _item_looked()
	look_at_k = k
	var who := _one_looked()
	if who != "" and k != "blanket": look_at_k = ""; one_k = who; note_lb.text = T("［%s］" % ONE_NAME[who]); return
	one_k = ""
	if k == "blanket": note_lb.text = T(String(D.lines("二階.毛布")[0]))
	elif k != "": note_lb.text = T("［%s］" % up_items[k].name)
	elif has_blanket and _looking_at(gp(FRONT_DOOR[0], FRONT_DOOR[1], 0.6), 2.4, 30.0) and player.global_position.y < 0.5: note_lb.text = T(String(D.lines("二階.戻る")[0]))
	else: note_lb.text = ""

# ---------------------------------------------------------------- 2026-11-20 ジャンプスケア④：二階の洗面所の鏡
# The basin's mirror (rooms2.py wash_mirror: plan x 6.08, y 4.95..5.65, F2 + 1.05..1.75, facing east) is clouded (B3, 2026-11-17):
# it shows the room behind her as a grey haze and never her. The first time she stands at it and looks in, someone crosses
# the room behind her in the glass (Kiryu, sealing the tub's window), one board of the floor sounds; she turns and it is him.
const WASH_MIRROR := [6.085, 5.30, 1.40]   # its middle (z above F2)
# 2026-11-28（ユーザー試作298 #25「振り返ったら桐生が消えていた」）: the way ended at 8.7, 5.95, behind the bath's partition
# (x 8.0, its opening y 5.4..6.4): she turned and he was gone. He stops in the opening now, turned to her for his line, then
# back to the tub's window, taping it (the scare stays; what he was doing is in sight)
const WASH_PATH := [[6.35, 7.05], [7.4, 6.2], [8.2, 5.6]]   # (at the opening's south side: the way into the bath, y 6.2, stays clear)
var pose_dbg := []
var wm_vp: SubViewport
var wm_cam: Camera3D
var wm_quad: MeshInstance3D
const CLOUD_SH := """shader_type spatial;
render_mode cull_back;
uniform sampler2D refl : source_color, filter_linear;
void fragment() {
	vec2 uv = vec2(1.0 - UV.x, UV.y);
	vec3 c = vec3(0.0);
	for (int i = -2; i <= 2; i++) for (int j = -2; j <= 2; j++) c += texture(refl, uv + vec2(float(i), float(j)) * 0.006).rgb;
	c /= 25.0;
	float edge = smoothstep(0.0, 0.25, min(min(UV.x, 1.0 - UV.x), min(UV.y, 1.0 - UV.y)));
	ALBEDO = vec3(0.16, 0.17, 0.17);            // the fogged glass: only as light as the room is
	ROUGHNESS = 0.6;
	EMISSION = c * 0.75 * edge;                  // what it shows, already lit by the room's own light
}"""
func _wash_mirror_make():
	wm_vp = SubViewport.new(); wm_vp.size = Vector2i(192, 192); wm_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(wm_vp)
	wm_cam = Camera3D.new(); wm_cam.near = 0.1; wm_cam.far = 12.0
	wm_cam.cull_mask = 0xFFFFF & ~128   # (Mio's own body/shadow layers are not in it: she is never in the glass)
	wm_vp.add_child(wm_cam)
	wm_quad = MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(0.68, 0.68); wm_quad.mesh = q
	var sm := ShaderMaterial.new(); var sh := Shader.new(); sh.code = CLOUD_SH; sm.shader = sh
	sm.set_shader_parameter("refl", wm_vp.get_texture()); wm_quad.material_override = sm
	wm_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	main.add_child(wm_quad)
	wm_quad.global_transform = Transform3D(Basis(Vector3.UP, PI / 2.0), gp(WASH_MIRROR[0] + 0.006, WASH_MIRROR[1], F2 + WASH_MIRROR[2]))   # its face to the east (+x)

func _wash_mirror_tick():
	if not pose_dbg.is_empty() and mode == FREE:
		player.global_position = gp(pose_dbg[0], pose_dbg[1], F2); player.velocity = Vector3.ZERO
		player.yaw = deg_to_rad(pose_dbg[2]); player.pitch = deg_to_rad(-6.0)
		if mirror_done: pose_dbg = []
	var at := gp(WASH_MIRROR[0], WASH_MIRROR[1], F2 + WASH_MIRROR[2])
	var cam: Camera3D = player.get_node("Head/Camera")
	var near: bool = player.global_position.y > F2 - 0.6 and cam.global_position.distance_to(at) < 3.2
	if not near:
		if wm_vp: wm_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	if wm_vp == null: _wash_mirror_make()
	wm_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var n := Vector3(1, 0, 0)
	var e := cam.global_position
	var refl := e - 2.0 * (e - at).dot(n) * n
	wm_cam.global_transform = Transform3D(Basis.looking_at((at - refl).normalized(), Vector3.UP), refl)
	wm_cam.fov = clampf(rad_to_deg(2.0 * atan(0.34 / maxf(refl.distance_to(at), 0.2))), 10.0, 90.0)
	if mirror_done or mode != FREE: return
	var looking: bool = (-cam.global_basis.z).angle_to(at - e) < deg_to_rad(22.0) and e.distance_to(at) < 1.6
	if not looking: return
	mirror_done = true
	print("STORY ch3 mirror t=%.1f" % t_now)
	# 試作310 の感想 #24（ユーザー「毛布を取って1階に降りるとき桐生が音で驚かせるのなしにする。で、桐生から声がかけられるように」）:
	# the glass only shows the haze now; Kiryu speaks to her once she has the blanket (_press_up)
	if not "--mirrorscare" in OS.get_cmdline_user_args(): return
	# 試作304（#21「桐生が消えている。廊下の音が鳴るじゃなくて別のプチジャンプスケアにしよう。音も入れて」）: he no longer leaves
	# his window to cross behind her in the glass (from the stair he was seen gone). He stays at his taping; as she looks into
	# the glass, two blows of his hammer land on the other side of its wall, a hand from her face: the glass jumps on the
	# wall and its bottles rattle. Then his voice from the hall
	var wall := at + Vector3(-0.25, 0.0, 0.0)
	Sound.one(self, "wall_blow", -2.0, wall)   # 2026-12-14（2-33）: a hammer behind the wall, not the 3:30 blow (4 dB down)
	get_tree().create_timer(0.32).timeout.connect(func(): Sound.one(self, "wall_blow", -4.0, wall); Sound.one(self, "ch3_rattle", -8.0, at))
	if wm_quad:
		var q0: Transform3D = wm_quad.global_transform
		var tw := create_tween()
		for i in 6:
			var d := Vector3(0.0, 0.006 * (1.0 if i % 2 == 0 else -1.0), 0.004 * (1.0 if i % 2 == 1 else -1.0)) * (1.0 - i / 6.0)
			tw.tween_property(wm_quad, "global_transform", Transform3D(q0.basis.rotated(Vector3.RIGHT, 0.01 * (1.0 - i / 6.0) * (1.0 if i % 2 == 0 else -1.0)), q0.origin + d), 0.05)
		tw.tween_property(wm_quad, "global_transform", q0, 0.08)
	var head: Node3D = player.get_node("Head")
	var hr := head.rotation
	var tw2 := create_tween()
	tw2.tween_property(head, "rotation", hr + Vector3(0.05, 0.0, 0.02), 0.06)
	tw2.tween_property(head, "rotation", hr, 0.35).set_trans(Tween.TRANS_SINE)
	get_tree().create_timer(1.6).timeout.connect(func():
		if mode == FREE and stage in ["up", "back"]: _start(B("二階.鏡")))   # (not over a talk begun in that second)

# 一時: whom she can talk to, once each (T1_TALK keeps who: 第10章・第11章)
const ONE_NAME := {"makoto": "真琴", "kiryu": "桐生", "taiga": "地下の扉"}
var one_k := ""
static var T1_TALK := {}
func _one_looked() -> String:
	if mode != FREE: return ""
	for w in ["makoto", "kiryu"]:
		if T1_TALK.has(w): continue
		var r := _rig(w)
		if r == null or not r.visible: continue
		if _looking_at(r.global_position + Vector3(0, 1.3, 0), 2.4, 18.0): return w
	if not T1_TALK.has("taiga") and player.global_position.y < 0.5 and _looking_at(gp(CELLAR_DOOR[0], CELLAR_DOOR[1], 1.0), 1.9, 25.0): return "taiga"
	return ""

func _talk_one(w: String, called := false):
	T1_TALK[w] = true
	note_lb.text = ""; one_k = ""
	talk_with = w if w != "taiga" else ""
	if w == "makoto" or w == "kiryu":
		var r := _rig(w); var me := _plan_of(r); var mio := _plan_of(player)
		r.global_transform = Transform3D(Basis(Vector3.UP, _face(me, mio)), r.global_position)
	print("STORY ch3 one %s t=%.1f" % [w, t_now])
	_start((B("一時.桐生.呼ぶ") if called else []) + B({"makoto": "一時.真琴", "kiryu": "一時.桐生", "taiga": "一時.大河"}[w]))

func _press_up():
	if one_k != "": _talk_one(one_k); return
	var k := look_at_k
	if k == "blanket" and not has_blanket:
		has_blanket = true
		Sound.one(self, "ch3_blanket", -6.0, up_items.blanket.pos)
		if blanket_mesh: blanket_mesh.visible = false
		_blanket_view(true)
		stage = "back"
		_say_tes(B("二階.取った")[0].text)
		_set_mission("毛布を持って、玄関に戻りました。")
		get_tree().create_timer(0.7).timeout.connect(_yard_on)
		get_tree().create_timer(1.4).timeout.connect(func():   # (#24) his voice from the bath, where he is taping
			if mode == FREE and stage == "back" and not T1_TALK.has("kiryu"): talk_with = "kiryu"; _start(B("二階.桐生の声")))
		return
	if k != "":
		var e: Array = B(up_items[k].block)
		up_items[k].seen = true
		if not e.is_empty(): _say_tes(e[0].text)
		return
	if stage == "back" and has_blanket and _looking_at(gp(FRONT_DOOR[0], FRONT_DOOR[1], 0.6), 2.4, 30.0) and player.global_position.y < 0.5:
		note_lb.text = ""
		_sit_down()

# 一時の区切り: she sits on the step with the blanket round her, and the clock goes on to half past
func _sit_down():
	_sit(); stage = "sat"
	Sound.one(self, "ch3_blanket", -10.0, player.global_position)
	print("STORY ch3 sat t=%.1f talked=%s" % [t_now, ",".join(T1_TALK.keys())])
	get_tree().create_timer(1.2).timeout.connect(func(): _card(D.lines("一時半.カード")[0], "watch15"))

# her answer, months later, at the top left: typed, it stays a while and fades
func _say_tes(text: String):
	if demo3: print("SAY 澪＊：", text)
	var r = _line_row("澪", "", SAY_SIZE, "testimony")
	tes_lb = r[1]; tes_text = _wrap_row(Tw(text)); tes_t = 0.0
	tes_box.modulate.a = 1.0

func _tes_tick(dt: float):
	if tes_t < 0.0 or not is_instance_valid(tes_lb): return
	tes_t += dt
	_type(tes_lb, tes_text, int(tes_t * 20.0))
	var hold := 2.5 + tes_text.length() * 0.08
	if tes_t * 20.0 > tes_text.length() + hold * 20.0:
		tes_box.modulate.a = clampf(1.0 - (tes_t - tes_text.length() / 20.0 - hold) / 1.2, 0.0, 1.0)
		if tes_box.modulate.a <= 0.0: tes_t = -1.0; _clear_box(tes_box); tes_box.modulate.a = 1.0

# ---------------------------------------------------------------- 一時から: she keeps the door
func _sit():
	stage = "watch"
	player.move_enabled = false
	player.global_position = gp(SIT_AT[0], SIT_AT[1], 0.0)
	player.velocity = Vector3.ZERO
	_stand(SIT_EYE)
	_look_from(SIT_AT, [5.0, 0.0], SIT_EYE, 0.7)
	_blanket_view(true, true)
	_foot_keys()

func _foot_keys():
	var f: Label = main.foot
	if f: f.text = T("マウス 見る　Ｅ 聞く　　Ｆ１２ 画面の保存　Ｅｓｃ マウス解放")

func _hear(k: String):
	s_heard[k] = t_now

func _watch_look():
	if not stage in ["watch", "flow", "t2", "lock"]: return
	if stage in ["lock", "t2walk"] or mode == TALK: return
	if stage == "flow" and flow_key == "扉の番.二時半" and (ask_on or rule_on): return   # (the question she can ask is there)
	var cam: Camera3D = player.get_node("Head/Camera")
	var best := ""; var ba := 99.0
	for k in SOUNDS:
		if k in ["door", "gen"]: pass
		elif not s_heard.has(k) or t_now - float(s_heard[k]) > 40.0: continue
		if said.has(SOUNDS[k][2]): continue
		var to: Vector3 = gp(SOUNDS[k][0][0], SOUNDS[k][0][1], SOUNDS[k][0][2]) - cam.global_position
		var a := (-cam.global_basis.z).angle_to(to)
		if a < deg_to_rad(15.0) and a < ba: ba = a; best = k
	look_at_k = best
	note_lb.text = T("［%s］" % SOUNDS[best][1]) if best != "" else ""

func _press_watch():
	var k := look_at_k
	if k == "" or said.has(SOUNDS[k][2]): return
	said[SOUNDS[k][2]] = true
	_say_tes(D.lines(SOUNDS[k][2])[0])
	print("STORY ch3 s_heard %s t=%.1f" % [k, t_now])

# the timed parts (扉の番.*): lines at their second, the sounds with them
func _flow_start(key: String, after: String):
	flow = []
	for e in D.entries(key):   # not B(): a ［flag］ line is judged when its second comes (said_rule is set during the flow)
		if not e.has("t"): continue
		flow.append(e)
	fi = 0; flow_key = key; flow_after = after; t_stage = 0.0
	stage = "flow"
	_clear_page()

func _flow_tick(_dt: float):
	if flow_key == "扉の番.二時半": _t230_tick(_dt)
	if not ask_q.is_empty() or ask_hold > 0.0:
		t_stage -= _dt   # 2026-11-20: his side waits while she asks and he answers
		_ask_tick(_dt)
	while fi < flow.size() and t_stage >= float(flow[fi].t):
		_flow_event(flow[fi]); fi += 1
	if cur.has("text") and typed < String(cur.text).length():
		if not is_instance_valid(cur_lb): cur = {}; return   # an answer at the top left took its row (2026-11-18: the cough came while it typed)
		typed = min(float(String(cur.text).length()), typed + _dt * (20.0 if cur.get("testimony", false) else 15.0))
		_type(cur_lb, String(cur.text), int(typed))

func _flow_event(e: Dictionary):
	if e.has("if") and not has_flag(String(e["if"])): return
	if demo3: print("SAY %.1f %s" % [float(e.t), (String(e.who) + "：" + String(e.text)) if e.has("who") else ("＞" + String(e.do)) if e.has("do") else String(e.get("note", ""))])
	if e.has("do"):
		if _flag_do(String(e.do)): return
		match String(e.do):
			"next":
				match flow_after:
					"watch15": _card(D.lines("一時半.カード")[0], "watch15")
					"t2card": _card(D.lines("二時.カード")[0], "t2")
					"t3card": _card(D.lines("三時.カード")[0], "t3")
					_: _begin(flow_after)
			"end": _begin("end")
			"car_door":
				Sound.one(self, "car_door", -16.0, gp(6.5, -6.0, 0.5)); _hear("car")
			"cellar_voice":
				Sound.one(self, "ch3_murmur", -10.0, gp(5.5, 5.4, -0.6)); _hear("cellar")
				get_tree().create_timer(6.0).timeout.connect(func(): Sound.one(self, "ch3_murmur", -11.0, gp(5.5, 5.4, -0.6)))
				get_tree().create_timer(12.0).timeout.connect(func(): Sound.one(self, "ch3_murmur", -12.0, gp(5.5, 5.4, -0.6)))
			"thud":
				Sound.one(self, "ch3_thud", -2.0, gp(5.5, 2.6, ZBASE + 0.8)); _hear("cellar")
			"makoto_come":
				# 試作282（ユーザー「この絵の直前、真琴がパッと出る」）: she was put down in the hall, 3 m before Mio. She comes from the
				# kitchen, where she kept the candle at one, through its door and down the hall, the candle with her
				_put("makoto", [6.6, 6.4], -PI / 2.0); main.set_stand("makoto", "talk/idle", 0.0); candle.visible = true
				# 2026-12-11（ユーザー、試作321 #15「真琴が廊下に置かれたスタンドを通り抜けてくる」）: straight down the hall's middle
				# went through the fresnel's stand (plan 4.7, 3.4, its feet .25 out). Round it as MK_WAY.front does
				main.walk_to("makoto", [[5.6, 6.4, 0.0], [5.1, 6.0, 0.0], [4.8, 5.7, 0.0], [4.8, 4.2, 0.0], [4.3, 3.7, 0.0], [4.2, 3.4, 0.0], [4.3, 3.2, 0.0], [4.4, 2.9, 0.0], [4.7, 2.27, 0.0]], func():   # (at 4.6 her left foot was in the apple box by the wall)
					# 試作340: she gets down on one knee by Mio, who sits, and sets the candle on the boards between them: her face in its
					# light, level with Mio's, for the forty seconds of the talk
					main.set_stand("makoto", "talk/kneel", 0.3)
					create_tween().tween_property(self, "candle_far", 1.0, 1.5)
					get_tree().create_timer(0.7).timeout.connect(func(): _candle_put(gp(5.04, 2.34, 0.005)); Sound.one(self, "tripod_bump", -26.0, gp(5.04, 2.34, 0.0)); _line_face("makoto", candle, Color(1.0, 0.68, 0.36), 1.3, 3.0)), _face([4.7, 2.27], SIT_AT))
				# the light first: her candle's glow swings up the wall at the hall's end before she is round the corner
				_candle_put(Vector3.INF, true); candle_far = 2.6
				talk_with = "makoto"
			"makoto_head":
				# (on her knee: a hand to her brow, her head down a little)
				var hsk: Skeleton3D = main.S.makoto_node.find_children("*", "Skeleton3D", true, false)[0]
				var brow := BoneAttachment3D.new(); brow.bone_name = "head"; hsk.add_child(brow)
				var bp := Node3D.new(); brow.add_child(bp)
				head_rc = _reach("makoto", bp, Vector3.ZERO); head_rc.side = "r"
				head_rc.offset = _rig("makoto").global_basis * Vector3(-0.05, 0.06, 0.15)
				head_rc.pole = _rig("makoto").global_basis * Vector3(-0.6, -1.0, 0.2)
				create_tween().tween_property(head_rc, "w", 1.0, 0.8).set_trans(Tween.TRANS_SINE)
				create_tween().tween_property(head_rc, "w", 0.0, 0.8).set_delay(6.5).set_trans(Tween.TRANS_SINE)
			"makoto_up":
				talk_with = ""; _line_face_off()
				_candle_put(Vector3.INF)
				var kap: AnimationPlayer = main.S.makoto_node.find_children("*", "AnimationPlayer", true, false)[0]
				var up_s := 0.3
				if kap.has_animation("talk/kneel_up"):
					main.set_stand("makoto", "talk/kneel_up", 0.2); main.stand_anim["makoto"] = "talk/idle"
					up_s = kap.get_animation("talk/kneel_up").length - 0.2
				get_tree().create_timer(up_s).timeout.connect(func(): main.walk_to("makoto", [[4.7, 2.4, 0.0], [5.5, 2.45, 0.0], [5.5, 5.7, F2], [5.0, 6.3, F2], [5.0, 7.3, F2]], func(): _hide_unseen("makoto", func(): candle.visible = false)))
				get_tree().create_timer(7.0).timeout.connect(func(): Sound.one(self, "ch3_cough", -8.0, gp(8.5, 1.5, F2 + 0.8)); _hear("cough"))
				get_tree().create_timer(13.0).timeout.connect(func(): Sound.one(self, "ch3_steps", -10.0, gp(2.5, 5.5, F2 + 0.2)); _hear("steps"))
			"knock":
				Sound.one(self, "knock", -2.0, gp(FRONT_DOOR[0], FRONT_DOOR[1], 1.2)); _hear("knock")
				for i in 3: knock_ts.append(t_now + 0.42 * i)
			"leave":
				pass
			"rattle":
				Sound.one(self, "ch3_rattle", -9.0, gp(9.8, 4.9, 1.0)); _hear("back")
			"ask_open": ask_on = true; last_ask_t = t_stage
			"ask_close": ask_on = false; _t230_record(true)
			"rule_open": rule_on = true
			"rule_close": rule_on = false
			"doze": _doze()
			"fres_off":   # (fres_gone: the hall fill goes with it)  試作310 #36: the fresnel's lamp blows; its stand is put away (gone from 3:30 on: main.gd _stand_gone)
				var fl = main.lights.get("fresnel_key")
				if fl != null and is_instance_valid(fl): fl.visible = false
				fres_gone = true
				Sound.one(self, "dial_tick", -6.0, main.b2g([main.FRESNEL_AT[0], main.FRESNEL_AT[1], 1.6]))
				for mi in main.S.env_node.find_children("*", "MeshInstance3D", true, false):
					for pre in ["fresnel", "fres_lens", "barndoor", "yoke", "csarm", "cscol", "csleg"]:
						if String(mi.name).begins_with(pre): mi.visible = false
			"slam": _slam()
			"wall_drag":   # 2026-12-23（#38）: Natsuki, coming back alone from the road, a hand on the wall, round to the back door (its slam is heard next)
				for i in 5: get_tree().create_timer(i * 0.95).timeout.connect(func(): Sound.one(self, "ch4_drag%d" % (1 + i % 3), -10.0 - 1.5 * i, gp(10.6 if i > 1 else 5.6 + 2.6 * i, -0.4 if i < 2 else -0.4 + 1.6 * (i - 1), 1.0)))
			"cough3": Sound.one(self, "ch3_cough", -8.0, gp(8.6, 1.3, F2 + 0.8)); _hear("cough")
			"up3": _up3_start()
			"silence":
				_line_row("澪", "（沈黙）")
			_: print("CH3 unknown do ", e.do)
		return
	if e.has("note"):
		_line_row("", String(e.note), 22, "note"); cur = {}
		var n := String(e.note)
		# 2026-12-20（ユーザー試作333「ここで鳴る音、必ず差し替える」＝うめき声）: two moans of their own (音の素材のスレッド、
		# 音/うめき声_2026-12-20), 6 dB under the old one in the file: played 6 dB up
		if n.contains("うめき"): Sound.one(self, "ch3_moan1" if n.contains("地下から") else "ch3_moan2", -6.0 if n.contains("地下から") else 0.0, gp(5.5, 2.6, ZBASE + 1.0)); _hear("cellar")
		if n.contains("大河くんの声"): _hear("cellar")
		return
	cur = {"who": e.who, "text": _wrap_row(Tw(String(e.text))), "who_key": WHO_KEY.get(e.who, ""), "testimony": e.get("testimony", false)}
	typed = 0.0
	var r = _line_row(String(e.who), "", SAY_SIZE, "testimony" if cur.testimony else "say")
	cur_lb = r[1]
	if e.who == "大河": Sound.one(self, "ch3_murmur", -12.0, gp(5.5, 5.4, -0.6))

# the front door jumps in its frame with each knock
func _knock_tick():
	if main.door_pivot == null: return
	var j := 0.0
	for kt in knock_ts:
		var d := t_now - float(kt)
		if d >= 0.0 and d < 0.12: j = maxf(j, 0.004 * (1.0 - d / 0.12))
	main.door_pivot.position = door_pos + main.door_pivot.global_basis.z * j
	knock_ts = knock_ts.filter(func(x): return t_now - float(x) < 0.5)

# ---------------------------------------------------------------- 二時: Kiryu
const KIRYU_DOWN := [[5.0, 6.3, F2], [5.5, 5.7, F2], [5.5, 2.55, 0.0]]
var kiryu_sent := false
func _t2walk_tick():
	if mode != FREE: note_lb.text = ""; return
	if cel_i < cel_segs.size() and _looking_at(_cellar_at(), 1.7, 30.0): note_lb.text = T(String(cel_segs[cel_i][0]))
	else: note_lb.text = ""
	if kiryu_sent: return
	# 試作232（ユーザー「地下を見に行こうとしたらここで会話が始まった。変」）: he set off only once she had walked 0.9 m, and
	# reached the hall when she was already at the cellar door: the talk caught her there, out of nowhere. He comes down as soon
	# as she stands, so she meets him on the stair on her way, and he stops at its foot
	kiryu_sent = true; _kiryu_comes()

func _kiryu_comes():
	stage = "t2walk"
	_put("kiryu", [5.0, 6.6], PI, F2)
	main.set_stand("kiryu", "talk/idle", 0.0)
	main.walk_to("kiryu", KIRYU_DOWN, func():
		# the big camera off its tripod (the tripod stays: 第4章)
		for mi in main.S.env_node.find_children("*", "MeshInstance3D", true, false):
			var nm := String(mi.name)
			if (nm.begins_with("vcam_") or nm == "lcd" or nm.begins_with("lcd_") or nm.begins_with("recled")) and main.ARGS.has("nobigcam"): (mi as Node3D).visible = false
		_kiryu_cam()
		# he turns to her where she is (the hall, on her way to the cellar door) and she to him
		_kiryu_lcd()
		var me := [5.5, 2.55]; var mio := [player.global_position.x + 4.8, player.global_position.z + 6.3]
		# 試作339（洗い出し 第3章 2時 桐生「階段を下りきる一コマで内股・指を立てた形」）: he was spun to her in one frame at the
		# stair's foot, mid-blend from the stair clip to the stand. Now he steps round (main.turn_person). --krsnap: the old spin
		var k := _rig("kiryu")
		if main.ARGS.has("krsnap"): k.global_transform = Transform3D(Basis(Vector3.UP, _face(me, mio)), k.global_position)
		else: main.turn_person("kiryu", _face(me, mio))
		var to: Vector3 = (k.global_position + Vector3(0, 1.45, 0)) - player.get_node("Head/Camera").global_position
		var tw := create_tween(); tw.set_parallel(true)
		tw.tween_property(player, "yaw", player.yaw + wrapf(atan2(-to.x, -to.z) - player.yaw, -PI, PI), 0.8).set_trans(Tween.TRANS_SINE)
		tw.tween_property(player, "pitch", asin(clampf(to.normalized().y, -1.0, 1.0)), 0.8).set_trans(Tween.TRANS_SINE)
		_set_mission("")
		talk_with = "kiryu"; stage = "t2"
		_start(B("扉の番.二時")))

# 試作282（ユーザー「桐生の顔も照らされているのが自然、表情を見せたい」）: the camera off the tripod is in his hands with its
# screen open; that screen's light is on his face from below and in front (gone with him: FaceLight follows his rig's visibility)
func _kiryu_lcd():
	if not main.S.has("kiryu_node"): return
	var r := _rig("kiryu")
	var scr := Node3D.new(); scr.name = "kcam_lcd"; r.add_child(scr); scr.position = Vector3(0.08, 1.22, 0.3)
	var sks: Array = (main.S.kiryu_node as Node).find_children("*", "Skeleton3D", true, false)
	if sks.is_empty(): return
	var f := FaceLight.new(); f.sk = sks[0]; f.src = scr
	f.head = f.sk.find_bone("head")
	if f.head < 0: f.head = f.sk.find_bone("mixamorig_Head")
	f.light_color = Color(0.8, 0.87, 1.0); f.light_energy = 0.55; f.spot_range = 1.2; f.spot_angle = 18.0
	f.spot_attenuation = 0.8; f.spot_angle_attenuation = 2.0; f.shadow_enabled = false; f.light_volumetric_fog_energy = 0.0; f.light_specular = 0.08
	main.add_child(f)

# 2026-12-23（docs/仕上げに回す物.md 342「カメラを三脚から外して持って出るはずの桐生の手に、大きいカメラの形が無い」）: it was only
# hidden from the tripod. It goes from the tripod into his hands now, its lens the way he faces, a palm under it and a hand at
# its side; at the door his right hand is wanted, and it stays on his left
var kcam: Node3D
var kcam_arms := {}
const KCAM_AT := Vector3(0.0, 1.03, 0.30)
func _kiryu_cam():
	if main.ARGS.has("nobigcam") or not main.S.has("kiryu_node"): return
	var parts := []; var bb := AABB(); var lens := Vector3.INF; var back := Vector3.INF
	for mi in main.S.env_node.find_children("*", "MeshInstance3D", true, false):
		var nm := String(mi.name)
		if not (mi as Node3D).is_visible_in_tree(): continue
		if nm.begins_with("vcam_") or nm == "lcd" or nm.begins_with("lcd_") or nm.begins_with("recled"):
			var a: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
			if nm.begins_with("vcam_hood"): lens = a.get_center()
			if nm.begins_with("vcam_batt") and back == Vector3.INF: back = a.get_center()
			bb = a if parts.is_empty() else bb.merge(a); parts.append(mi)
	print("STORY kiryu's camera: ", parts.size(), " parts, ", bb.size, " at ", bb.get_center())
	if parts.is_empty(): return
	var r := _rig("kiryu")
	kcam = Node3D.new(); kcam.name = "kcam"; r.add_child(kcam)
	var f := (lens - back) if lens != Vector3.INF and back != Vector3.INF else Vector3(0, 0, -1)
	f.y = 0.0; f = f.normalized()
	kcam.global_transform = Transform3D(Basis(f.cross(Vector3.UP) * -1.0, Vector3.UP, f), bb.get_center())   # its +z is the lens
	for mi in parts:
		if mi.get_parent() in parts: continue
		var gt: Transform3D = (mi as Node3D).global_transform
		mi.get_parent().remove_child(mi); kcam.add_child(mi); (mi as Node3D).global_transform = gt
	var tw := create_tween(); tw.tween_property(kcam, "transform", Transform3D(Basis(Vector3.UP, deg_to_rad(-22.0)) * Basis(Vector3.RIGHT, deg_to_rad(12.0)), KCAM_AT), 0.8).set_trans(Tween.TRANS_SINE)
	var ksk: Skeleton3D = r.find_children("*", "Skeleton3D", true, false)[0]
	for s in ["l", "r"]:
		var h := load("res://scripts/reach.gd").new() as SkeletonModifier3D; h.set("side", s); h.set("target_node", kcam); ksk.add_child(h); kcam_arms[s] = h
		create_tween().tween_property(h, "w", 1.0, 0.7).set_trans(Tween.TRANS_SINE)

func _kcam_tick():
	if kcam == null or not is_instance_valid(kcam): return
	var b := _rig("kiryu").global_basis; var rt := b.x; var fw := b.z   # (his left is +x)
	for s in kcam_arms:
		var h: Node = kcam_arms[s]; var sg := 1.0 if s == "l" else -1.0
		h.offset = rt * sg * (0.02 if s == "l" else 0.075) + Vector3.DOWN * (0.082 if s == "l" else 0.03) - fw * (0.09 if s == "l" else 0.10)
		h.pole = Vector3.DOWN + rt * sg * 0.35 - fw * 0.2
		h.close = 0.45
		if s == "l": h.palm_up = true; h.flat_dir = fw - rt * 0.5

func _kiryu_tally():
	if not main.S.has("kiryu_node"): return
	kiryu_tally = Node3D.new()
	var dot := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.006; sm.height = 0.012; dot.mesh = sm
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(1, 0.15, 0.05)
	m.emission_enabled = true; m.emission = Color(1, 0.15, 0.05); m.emission_energy_multiplier = 6.0
	dot.material_override = m; kiryu_tally.add_child(dot)
	var l := OmniLight3D.new(); l.light_color = Color(1, 0.12, 0.04); l.light_energy = 0.4; l.omni_range = 0.25; l.shadow_enabled = false
	kiryu_tally.add_child(l)
	if is_instance_valid(kcam): kcam.add_child(kiryu_tally); kiryu_tally.position = Vector3(0.03, 0.055, 0.06)   # on the camera, by the lens
	else: _rig("kiryu").add_child(kiryu_tally); kiryu_tally.position = Vector3(0.1, 1.38, 0.22)
	Sound.one(self, "dial_tick", -14.0, _rig("kiryu").global_position + Vector3(0, 1.3, 0))

func _kiryu_out():
	# 2026-11-17 夜（ユーザー「桐生が壁を抜けて出ていく。丁寧に描く」）: he turns the lock, takes the knob, the door comes to him
	# and he steps back with it (it swung through him before), then out through the open side and along the porch
	Sound.one(self, "ch3_lock", -8.0, gp(5.0, 0.05, 1.0))
	if kcam_arms.has("r"):   # the door takes his right hand
		var h: Node = kcam_arms.r; kcam_arms.erase("r")
		var tw := create_tween(); tw.tween_property(h, "w", 0.0, 0.35); tw.tween_callback(h.queue_free)
	# 2026-12-22: the same unbroken movement as Natsuki's at 22時 (scripts/doorout.gd): he pulls it to after him himself
	var d: Node = load("res://scripts/doorout.gd").new(); add_child(d)
	d.go(self, "kiryu", func():
		_hide("kiryu")
		stage = "lock"; t_stage = 0.0
		_start(B("二時.鍵")))

func _lock_tick():
	if mode != FREE: note_lb.text = ""; return
	note_lb.text = T(String(D.lines("二時.鍵")[0])) if _looking_at(gp(FRONT_DOOR[0], FRONT_DOOR[1], FRONT_DOOR[2]), 2.3, 25.0) else ""

func _lock_now():
	if stage != "lock": return
	stage = "locked"; note_lb.text = ""; _set_mission("")
	Sound.one(self, "ch3_lock", -6.0, gp(5.0, 0.05, 1.0))
	_start(B("二時.閉めた"))

# 二時.閉めた ends in ＞next: on to 二時半
func _next():
	# the counted silence holds the talk: story._next goes straight on after a ＞ (it went on with the next line in the same frame, and the silence was never seen)
	if cur.has("silence") and silence_t >= 0.0: return
	if script_q.is_empty() and stage == "locked" and mode == TALK:
		super._next()
		stage = "wait"
		get_tree().create_timer(2.0).timeout.connect(func(): _card(D.lines("二時半.カード")[0], "t230"))
		return
	if script_q.is_empty() and stage == "tape_done" and mode == TALK:
		super._next(); return
	super._next()

# ---------------------------------------------------------------- 二時 (2026-11-20 12時31分①、13時35分、14時8分): the barred door
# She goes down the cellar stair to the barred door (the bar on Taiga's side; he took it off at half past one). E, in turn:
# she calls him, turns the knob (the door is heavy; behind it something slides down against it), pushes, and Kiryu, come
# down behind her, takes her wrist. The talk is there, on the stair.
func _cellar_ready():
	cel_segs = []; cel_i = 0
	var seg = null
	for e in D.entries("二時.地下の扉"):
		if e.has("note") and String(e.note).begins_with("［Ｅ"): seg = [String(e.note), []]; cel_segs.append(seg)
		elif seg != null: seg[1].append(e)
	if dn and barred.is_empty():
		for k in dn.doors.keys():
			if dn.doors[k].key == "door_barred":
				barred = dn.doors[k]; barred["leaf"] = k; dn.doors.erase(k); break   # E here is the story's (doors.gd said 「開かない。」)

func _cellar_at() -> Vector3:
	if not barred.is_empty() and is_instance_valid(barred.leaf): return (barred.leaf as MeshInstance3D).global_transform * (barred.leaf as MeshInstance3D).get_aabb().get_center()
	return gp(5.5, 2.45, ZBASE + 1.0)

func _press_cellar():
	if cel_i >= cel_segs.size() or not _looking_at(_cellar_at(), 1.7, 30.0): return
	note_lb.text = ""
	var q: Array = (cel_segs[cel_i][1] as Array).duplicate(true)
	cel_i += 1
	if cel_i == cel_segs.size():
		q.append({"do": "to_hall"}); q.append({"do": "kiryu_look"})
		q.append_array(B("扉の番.二時"))
	print("STORY ch3 cellar %d t=%.1f" % [cel_i, t_now])
	_start(q)

# the knob turns; the door gives a finger's width and is heavy; behind it a weight slides and knocks against it
func _cellar_jolt():
	var at := _cellar_at()
	get_tree().create_timer(0.35).timeout.connect(func():
		Sound.one(self, "body_fall", -8.0, at)
		Sound.one(self, "ch3_thud", -1.0, at))
	if barred.is_empty(): return
	var piv: Node3D = barred.pivot
	var r0: float = piv.rotation.y
	var dir := signf(float(barred.open) - float(barred.rest))
	if absf(float(barred.open) - float(barred.rest)) < 0.1: dir = 1.0
	var tw := create_tween()
	tw.tween_property(piv, "rotation:y", r0 + dir * 0.045, 0.35).set_trans(Tween.TRANS_SINE)
	tw.tween_property(piv, "rotation:y", r0 + dir * 0.01, 0.06)
	tw.tween_property(piv, "rotation:y", r0 + dir * 0.02, 0.25).set_trans(Tween.TRANS_SINE)

const MIO_WAIT := [4.75, 5.0]   # (ch8.gd: at the cellar door, the hall before her)
const TAKE_AT := [4.32, 3.1]    # (by the tripod, the camera off it. 試作340: at x 5.05 he stood behind the stair's rails for the whole of 「頭を潰せば」: on the wall's side, clear of the rails and of the light's pole)
func _shade() -> ColorRect:
	if doze_rect == null:
		var cl := CanvasLayer.new(); cl.layer = 11; add_child(cl)
		doze_rect = ColorRect.new(); doze_rect.color = Color(0, 0, 0, 0); doze_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		doze_rect.set_anchors_preset(Control.PRESET_FULL_RECT); cl.add_child(doze_rect)
	return doze_rect

func _cellar_z(y: float) -> float:
	return ZBASE * clampf((5.55 - y) / 2.9, 0.0, 1.0)

# she pushes: her hand on the door; from behind, his on her wrist. The camera stays (the hand comes into the foot of the frame)
func _kiryu_grab():
	_set_mission("")
	# (the big camera stays on its tripod till he takes it off in her sight, in the hall: _kiryu_cam)
	for mi in (main.S.env_node.find_children("*", "MeshInstance3D", true, false) if main.ARGS.has("nobigcam") else []):
		var nm := String(mi.name)
		if nm.begins_with("vcam_") or nm == "lcd" or nm.begins_with("lcd_") or nm.begins_with("recled"): (mi as Node3D).visible = false
	var me := _plan_of(player)
	var ky := minf(float(me[1]) + 0.75, 5.2)
	_put("kiryu", [5.5, ky], _face([5.5, ky], me), _cellar_z(ky))
	main.set_stand("kiryu", "talk/idle", 0.0)
	Sound.one(self, "ch3_blanket", -4.0, player.global_position)
	if barred.has("pivot"):   # the door goes back as her hand is pulled from it
		var piv: Node3D = barred.pivot
		create_tween().tween_property(piv, "rotation:y", float(barred.rest), 0.3)
	_grab_arms_make()
	if grab_arms.size() == 3:
		var hm: Node3D = grab_arms[0]; var hk: Node3D = grab_arms[1]
		# 試作313 #26（ユーザー「ここ腕を出す速度、ちょっと遅くしたい」）: her hand came in all at once and his 0.14 s after. Hers
		# comes up from under the frame to the door over 0.45 s, his takes her wrist 0.3 s after it is there
		var at_m: Vector3 = hm.get_meta("at") if hm.has_meta("at") else hm.position
		hm.set_meta("at", at_m)
		hm.position = at_m + Vector3(-0.02, -0.22, 0.12); hm.visible = true; (grab_arms[2] as Node3D).visible = true
		hk.position = hk.get_meta("from"); hk.visible = false
		var tw := create_tween()
		tw.tween_property(hm, "position", at_m, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.tween_interval(0.3)
		tw.tween_callback(func(): hk.visible = true)
		tw.tween_property(hk, "position", hk.get_meta("at") as Vector3, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_interval(2.4)
		tw.tween_property(hm, "position", at_m + Vector3(0.05, -0.12, 0.1), 0.6).set_trans(Tween.TRANS_SINE)
		tw.parallel().tween_property(hk, "position", (hk.get_meta("at") as Vector3) + Vector3(0.05, -0.12, 0.1), 0.6).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(func():
			for a in grab_arms: (a as Node3D).visible = false)
	talk_with = "kiryu"; stage = "t2"
	print("STORY ch3 kiryu_grab t=%.1f" % t_now)

# 試作313 #26（ユーザー「ノックする腕も出したほうがいいか」）: calling to him, she knocks on the barred door: her hand comes up into
# the frame and knocks twice, and goes
func _cellar_knock():
	_grab_arms_make()
	if grab_arms.size() != 3: return
	var hm: Node3D = grab_arms[0]
	var at_m: Vector3 = hm.get_meta("at") if hm.has_meta("at") else hm.position
	hm.set_meta("at", at_m)
	var k0 := at_m + Vector3(0.0, 0.06, 0.05)   # the knuckles a little off the door
	hm.position = k0 + Vector3(-0.02, -0.24, 0.12); hm.visible = true; (grab_arms[2] as Node3D).visible = true
	var tw := create_tween()
	tw.tween_property(hm, "position", k0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	for i in 2:
		tw.tween_property(hm, "position", k0 + Vector3(0, 0, -0.05), 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(func(): Sound.one(self, "knock1", -9.0, _cellar_at()))
		tw.tween_property(hm, "position", k0, 0.16).set_trans(Tween.TRANS_SINE)
	tw.tween_interval(0.5)
	tw.tween_property(hm, "position", k0 + Vector3(-0.02, -0.24, 0.12), 0.5).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func(): hm.visible = false; (grab_arms[2] as Node3D).visible = false)

func _grab_arms_make():
	if grab_arms.is_empty():
		var dm := Vector3(0.30, -0.50, 0.81).normalized()
		var hm := _fp_arm("mio", "r", dm, Vector3(0, 0.35, 1), 0.15)
		var dk := Vector3(0.62, -0.42, 0.66).normalized()
		var hk := _fp_arm("kiryu", "r", dk, Vector3(0, 1, 0.1), 0.85)
		if hm and hk:
			hm.position = Vector3(0.10, -0.13, -0.42)
			hk.position = hm.position + dm * 0.10 + dk * 0.075 + Vector3(0, 0.035, 0)
			hk.set_meta("at", hk.position); hk.set_meta("from", hk.position + dk * 0.3)
			var fl := OmniLight3D.new(); fl.light_color = Color(1.0, 0.85, 0.7); fl.light_energy = 0.18; fl.omni_range = 0.7
			fl.shadow_enabled = false; fl.position = Vector3(0.0, 0.1, -0.15); hm.get_parent().add_child(fl)
			grab_arms = [hm, hk, fl]

# ---------------------------------------------------------------- 二時半 (2026-11-20 12時、14時8分、14時14分): through the door
# Kiryu's voice is clear; only Natsuki's comes broken, from a little off the door. She can ask (each once, in any order),
# keep still, go to the door, lay her ear on it. All of it is kept (door_0230): 第8章 plays it back from his side of the door,
# 第11章 from the tape.
const T230_AT := {"sit": [5.0, 1.62], "near": [5.0, 0.86], "ear": [5.0, 0.6]}
func _t230_start():
	ask_left = []
	var ch: Array = D.entries("二時半.問い")
	if not ch.is_empty(): for i in (ch[0].choose as Array).size(): ask_left.append(i)
	ask_sel = 0; ask_q = []; ask_hold = 0.0; ask_on = false; rule_on = false
	door_pos3 = "sit"; last_ask_t = 8.0
	rec230 = {"pos": [[0.0, "sit"]], "asks": [], "silences": [], "said_rule": false, "ear_voice": 0.0}
	set_flag("lean", false)
	_foot("マウス 見る　Ｗ 扉に寄る　Ｓ 下がる　右ボタン 耳を当てる　ホイール 選ぶ　Ｅ 問う")

func _t230_input(e) -> bool:
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		if ask_left.size() > 1: ask_sel = posmod(ask_sel + (-1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1), ask_left.size())
		return true
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode in [KEY_W, KEY_UP]: _door_to("near" if door_pos3 == "sit" else door_pos3); return true
		if e.keycode in [KEY_S, KEY_DOWN]: _door_to("sit"); return true
		if e.keycode in [KEY_A, KEY_D, KEY_LEFT, KEY_RIGHT] and ask_left.size() > 1:
			ask_sel = posmod(ask_sel + (-1 if e.keycode in [KEY_A, KEY_LEFT] else 1), ask_left.size()); return true
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_RIGHT:
		if e.pressed and door_pos3 != "ear": _door_to("ear")
		elif not e.pressed and door_pos3 == "ear": _door_to("near")
		return true
	return false

# where she is: sat on the step, at the door on her knees, her ear on it (the head turned, the cheek to the wood)
func _door_to(p: String):
	if p == door_pos3: return
	var was := door_pos3
	door_pos3 = p
	(rec230.pos as Array).append([snappedf(t_stage, 0.1), p])
	if p == "ear": set_flag("leaned", true)
	if p == "ear" or was == "ear": set_flag("lean", p == "ear")
	if pos_tw and pos_tw.is_valid(): pos_tw.kill()
	var at: Array = T230_AT[p]
	var to: Vector3 = gp(at[0], at[1], 0.0); to.y = player.global_position.y
	var head: Node3D = player.get_node("Head")
	var yaw_door := atan2(0.0, 1.0)   # (facing the door: plan -y)
	var cam_to := gp(5.0, 0.0, 0.8) - (to + Vector3(0, SIT_EYE if p == "sit" else KNEEL_EYE, 0))
	yaw_door = atan2(-cam_to.x, -cam_to.z)
	pos_tw = create_tween().set_parallel(true)
	var dur := 0.9 if was == "sit" or p == "sit" else 0.5
	# 試作315 #14（ユーザー「動くと、座っている視点のママ移動する。不自然」）: she slid to the door at the sitting eye. Now she
	# comes up onto her knees to go (the head up and a little forward, a shuffle of two), and down again where she stops: on
	# the step she sits (SIT_EYE), at the door she kneels (KNEEL_EYE)
	var e0: float = player.eye_height
	var e1: float = SIT_EYE if p == "sit" else KNEEL_EYE
	pos_tw.tween_method(func(k: float):
		var up := sin(k * PI)
		_stand(lerpf(e0, e1, smoothstep(0.2, 0.9, k)) + 0.16 * up + 0.025 * sin(k * TAU * 2.0) * up)
		head.position.z = -0.06 * up, 0.0, 1.0, dur + 0.15).set_trans(Tween.TRANS_SINE)
	pos_tw.tween_property(player, "global_position", to, dur).set_trans(Tween.TRANS_SINE).set_delay(0.1)
	pos_tw.tween_property(head, "rotation:z", 0.22 if p == "ear" else 0.0, 0.5).set_trans(Tween.TRANS_SINE)
	pos_tw.tween_property(player, "yaw", yaw_door + (deg_to_rad(62.0) if p == "ear" else 0.0), 0.6).set_trans(Tween.TRANS_SINE)
	pos_tw.tween_property(player, "pitch", 0.0 if p == "ear" else asin(clampf(cam_to.normalized().y, -1.0, 1.0)), 0.6).set_trans(Tween.TRANS_SINE)
	Sound.one(self, "ch3_blanket", -14.0, player.global_position)
	print("STORY ch3 door %s t=%.1f" % [p, t_stage])

func _t230_tick(dt: float):
	if door_pos3 == "ear" and t_stage >= 16.0 and t_stage <= 24.0: rec230.ear_voice = float(rec230.ear_voice) + dt
	if demo3: _t230_demo()
	if mode == TALK or stage != "flow": return
	var ch: Array = D.entries("二時半.問い")
	if not ask_q.is_empty() or ask_hold > 0.0: note_lb.text = ""
	elif rule_on: note_lb.text = T("［Ｅ　言う］　") + Tw(String(D.entries("二時半.ルール")[0].choose[0]))
	elif ask_on and not ask_left.is_empty() and not ch.is_empty():
		# 試作282（ユーザー「1/4の表記がよくわからない」）: the count read as a score. Now it says what the keys do
		var more := ("　" + T("［Ａ・Ｄ　ほかの問い］")) if ask_left.size() > 1 else ""
		note_lb.text = T("［Ｅ　問う］　") + Tw(String(ch[0].choose[ask_left[ask_sel]])) + more
	elif ask_on: note_lb.text = ""

func _ask() -> bool:
	if not ask_q.is_empty() or ask_hold > 0.0: return true
	if rule_on:
		rule_on = false; rec230.said_rule = true
		ask_q = ((D.entries("二時半.ルール")[0].then as Array)[0] as Array).duplicate(true)
		(rec230.asks as Array).append([snappedf(t_stage, 0.1), "rule"])
		print("STORY ch3 ask rule t=%.1f" % t_stage)
		return true
	if not ask_on or ask_left.is_empty(): return false
	var ch: Dictionary = D.entries("二時半.問い")[0]
	var idx: int = ask_left[ask_sel]
	ask_q = ((ch.then as Array)[idx] as Array).duplicate(true)
	ask_left.remove_at(ask_sel); ask_sel = 0
	var gap := t_stage - last_ask_t
	if gap >= 6.0: (rec230.silences as Array).append([snappedf(last_ask_t, 0.1), snappedf(gap, 0.1)])
	last_ask_t = t_stage
	(rec230.asks as Array).append([snappedf(t_stage, 0.1), idx])
	print("STORY ch3 ask %d %s t=%.1f" % [idx, ch.choose[idx], t_stage])
	return true

# what she asked and what he answered, one line after another; his side of the door goes on after
func _ask_tick(dt: float):
	if cur.has("text") and typed < String(cur.text).length(): return
	ask_hold -= dt
	if ask_hold > 0.0 or ask_q.is_empty(): return
	var e: Dictionary = (ask_q.pop_front() as Dictionary).duplicate()
	e["t"] = t_stage
	_flow_event(e)
	ask_hold = 0.9 + String(e.get("text", e.get("note", ""))).length() * 0.05
	if e.has("do"): ask_hold = 0.0

func _t230_record(final: bool):
	if final:
		var gap := 63.0 - last_ask_t
		if gap >= 6.0: (rec230.silences as Array).append([snappedf(last_ask_t, 0.1), snappedf(gap, 0.1)])
		last_ask_t = 63.0
	rec230["said_rule"] = has_flag("said_rule")
	set_flag("door_0230", rec230.duplicate(true))
	# 試作281（別のスレッド「選んだ返事が、まだ後で拾われない」）: the first thing she asked through the door, for 証言一 to quote
	for k in 4: set_flag("asked1_%d" % k, null)
	for a in rec230.asks:
		if typeof(a[1]) == TYPE_INT: set_flag("asked1_%d" % int(a[1])); break
	print("STORY ch3 door_0230 ", JSON.stringify(rec230))

# the unattended playthrough: to the door, the ear on it for Natsuki's voice, two questions, (with --ch3rule) the rule
var d230 := 0
func _t230_demo():
	var plan := [[9.0, "near"], [10.0, "ear"], [13.0, "ask"], [25.0, "near"], [30.5, "ask"], [44.0, "sit"], [50.0, "rule"]]
	if d230 >= plan.size() or t_stage < float(plan[d230][0]): return
	var a: String = plan[d230][1]; d230 += 1
	match a:
		"ask": _ask()
		"rule": if "--ch3rule" in OS.get_cmdline_user_args(): _ask()
		_: _door_to(a)

# ---------------------------------------------------------------- 三時 (2026-11-20 13時35分 ③): she dozes; the back door slams
# ---------------------------------------------------------------- 三時 (2026-12-05 2階の案): once up to Makoto's room
const MK_BED3 := [8.9, 0.72]          # rooms2.py bed3 (Makoto's room, the east end upstairs)
const MK_PHONE3 := [9.58, 1.58, 0.63] # on bed3's nightstand (rooms2.py bed3_table, 9.62, 1.62), z above F2
var mk_glow: OmniLight3D
var up3_said := false
func _up3_start():
	stage = "up3"; t_stage = 0.0
	_stand_up(); _blanket_view(true, false)
	_set_mission("真琴ちゃんの部屋を、見に行きました。")
	_mk_phone3()

# her phone by the bed, face up, lit (a message come in): the one light in the room
func _mk_phone3():
	if mk_glow: return
	var ph := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.075, 0.008, 0.155); ph.mesh = bm
	var body := StandardMaterial3D.new(); body.albedo_color = Color(0.04, 0.04, 0.05); body.roughness = 0.3; ph.material_override = body
	main.add_child(ph); ph.global_position = gp(MK_PHONE3[0], MK_PHONE3[1], F2 + MK_PHONE3[2]); ph.rotation.y = 0.4
	var scr := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(0.066, 0.14); scr.mesh = q
	var sm := StandardMaterial3D.new(); sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sm.albedo_color = Color(0.78, 0.86, 1.0)
	scr.material_override = sm; ph.add_child(scr); scr.position = Vector3(0, 0.0045, 0); scr.rotation.x = -PI / 2.0
	mk_glow = OmniLight3D.new(); mk_glow.light_color = Color(0.7, 0.8, 1.0); mk_glow.light_energy = 0.5; mk_glow.omni_range = 1.6
	mk_glow.shadow_enabled = false; mk_glow.light_specular = 0.1
	main.add_child(mk_glow); mk_glow.global_position = gp(MK_PHONE3[0], MK_PHONE3[1], F2 + MK_PHONE3[2] + 0.12)
	_mk_sleeper3()

# 真琴ちゃんは、毛布をかぶって、眠っていました: her shape under the blanket, head and all (she went up at 1:30 and was put away
# out of sight; no lying clip). Four soft lumps in the bed's own blanket cloth, on her side facing the wall, breathing slowly
const MK_LUMPS := [[8.0, 0.68, 0.62, 0.46, 0.09, 0.19], [8.58, 0.66, 0.68, 0.33, 0.15, 0.27], [9.08, 0.7, 0.7, 0.27, 0.16, 0.25], [9.47, 0.74, 0.78, 0.15, 0.11, 0.14]]
var mk_sleep: Node3D
func _mk_sleeper3():
	if mk_sleep: return
	var mat: Material = null
	var bl = main.S.env_node.find_child("bed3_blanket*", true, false)
	if bl is MeshInstance3D and (bl as MeshInstance3D).mesh: mat = (bl as MeshInstance3D).get_active_material(0)
	if mat == null:   # (the beds' blankets are joined into the house's static mesh: its cloth is found by the material's name)
		for mi in main.S.env_node.find_children("*", "MeshInstance3D", true, false):
			var ms: Mesh = (mi as MeshInstance3D).mesh
			if ms == null: continue
			for si in ms.get_surface_count():
				var sm0: Material = ms.surface_get_material(si)
				if sm0 and String(sm0.resource_name).to_lower().contains("blanket2"): mat = sm0; break
			if mat: break
	if mat == null:
		var sm := StandardMaterial3D.new(); sm.albedo_color = Color(0.36, 0.3, 0.26); sm.roughness = 0.95; mat = sm
	mk_sleep = Node3D.new(); main.add_child(mk_sleep); mk_sleep.global_position = gp(8.7, 0.7, F2 + 0.6)
	# 2026-12-20（ユーザー試作333「もう少し人間が寝ているように見せたい」）: Makoto herself lies in the bed on her side, facing the
	# wall, her head on the pillow end (by the phone), and one long blanket over her from the neck down (--mklumps: the four lumps)
	var rig := _rig("makoto") if main.S.has("makoto_node") else null
	if rig and not "--mklumps" in OS.get_cmdline_user_args():
		rig.visible = true
		var ap := rig.find_children("*", "AnimationPlayer", true, false)
		if ap.is_empty(): ap = (main.S.makoto_node as Node).find_children("*", "AnimationPlayer", true, false)
		if not ap.is_empty(): (ap[0] as AnimationPlayer).stop()
		var sk: Skeleton3D = rig.find_children("*", "Skeleton3D", true, false)[0]
		if "--mkold" in OS.get_cmdline_user_args():
			_mk_sleeper3_old(rig, mat); return
		# 2026-12-21（ユーザー、試作338「人間が人間らしい…かたち」; the who-camera: a black capsule body and a round black head
		# on top of a blanket, a bag, not a sleeper): she lay in her standing pose, turned flat, under two stretched spheres.
		# Now she sleeps as people do: on her side toward the wall, knees drawn up, the lower arm under the pillow's edge, the
		# upper one before her; and the bed's own blanket (put away) is laid over her from the shoulders, its height everywhere
		# her body's under it, hanging down at the bed's sides
		var fps_s = load("res://scripts/fps.gd")
		fps_s.lie_as(sk, rig, gp(9.17, 0.84, F2 + 0.64), PI / 2.0, MK_ROLL, MK_SPINE, MK_LIMBS, fps_s.LIE_TRUNK, fps_s.LIE_REST)
		var dm := sk.get_node_or_null("damp")
		if dm: dm.set("avg", {})   # damp.gd would ease her into this from her standing pose over seconds: start its average here
		for b in main.S.env_node.find_children("bed3_blanket*", "", true, false): if b is Node3D: (b as Node3D).visible = false
		_mk_cover(sk, mat)
		print("CH3 makoto lies in bed3")
		if "--mkprobe" in OS.get_cmdline_user_args():
			for bn in ["head", "neck_01", "pelvis", "calf_l", "calf_r", "foot_l", "hand_l", "hand_r"]:
				var bp: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone(bn)).origin
				print("MKPROBE %s plan(%.2f, %.2f) h=%.2f" % [bn, _plan_x(bp), bp.z + 6.3, bp.y - gp(0, 0, F2).y])
		return
	for L in MK_LUMPS:
		var mi := MeshInstance3D.new(); var sp := SphereMesh.new(); sp.radius = 1.0; sp.height = 2.0; sp.radial_segments = 24; sp.rings = 12
		mi.mesh = sp; mi.material_override = mat; mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		mk_sleep.add_child(mi); mi.global_position = gp(L[0], L[1], F2 + L[2]); mi.scale = Vector3(L[3], L[4], L[5])

# her pose asleep, in her own frame as she stood (x her left, y toward her head, z before her): see fps.gd lie_as
const MK_ROLL := 1.45     # on her right side, a little back from it
const MK_SPINE := {"spine_01": [0.10, 0.0, 0.0], "spine_02": [0.12, 0.0, 0.0], "spine_03": [0.10, 0.0, 0.0], "neck_01": [0.12, 0.0, 0.0], "head": [0.08, 0.0, 0.0]}
const MK_LIMBS := [
	["upperarm_r", "lowerarm_r", Vector3(0.0, 0.35, 0.94)], ["lowerarm_r", "hand_r", Vector3(0.05, 0.92, 0.30)],   # the lower arm up by her face
	["upperarm_l", "lowerarm_l", Vector3(0.15, -0.45, 0.88)], ["lowerarm_l", "hand_l", Vector3(-0.05, 0.25, 0.96)],   # the upper one before her
	["thigh_r", "calf_r", Vector3(0.0, -0.55, 0.83)], ["calf_r", "foot_r", Vector3(0.0, -0.92, -0.38)],
	["thigh_l", "calf_l", Vector3(0.05, -0.50, 0.86)], ["calf_l", "foot_l", Vector3(0.0, -0.88, -0.45)],
	["foot_r", "ball_r", Vector3(0.0, -0.75, 0.66)], ["foot_l", "ball_l", Vector3(0.0, -0.75, 0.66)]]
const MK_MAT := [7.96, 0.30, 9.84, 1.14, 0.64]   # rooms2.py bed(): bed3's mattress, plan x0 y0 x1 y1 and its top over F2

# the blanket over her: a sheet on a grid over the mattress, at each point as high as her body under it (her bones as
# capsules, fps.gd FLESH their thickness) plus the cloth, eased so it falls between her and the mattress as cloth does;
# past the mattress's long sides it hangs down. It starts at her shoulders: her head is out on the pillow
func _mk_cover(sk: Skeleton3D, mat: Material):
	if sk.has_method("force_update_all_bone_transforms"): sk.force_update_all_bone_transforms()
	var FL: Dictionary = load("res://scripts/fps.gd").FLESH
	var segs := [["pelvis", "spine_02"], ["spine_02", "spine_03"], ["spine_03", "neck_01"], ["thigh_l", "calf_l"], ["calf_l", "foot_l"],
		["thigh_r", "calf_r"], ["calf_r", "foot_r"], ["upperarm_l", "lowerarm_l"], ["lowerarm_l", "hand_l"], ["upperarm_r", "lowerarm_r"], ["pelvis", "thigh_l"], ["pelvis", "thigh_r"]]
	var caps := []
	for sg in segs:
		var i0 := sk.find_bone(sg[0]); var i1 := sk.find_bone(sg[1])
		if i0 < 0 or i1 < 0: continue
		var r := maxf(float(FL.get(sg[0], 0.06)), 0.05) * 1.15
		caps.append([sk.global_transform * sk.get_bone_global_pose(i0).origin, sk.global_transform * sk.get_bone_global_pose(i1).origin, r])
	var sh: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("neck_01")).origin
	var top := F2 + MK_MAT[4]
	var y_top: float = gp(0, 0, top).y
	var x0: float = MK_MAT[0] - 0.02; var x1: float = minf(MK_MAT[2] + 0.02, _plan_x(sh) + 0.01)
	var hang := 0.32
	var NU := 34; var NV := 60
	var H := []   # rows along her (u, plan x), across (v, plan y including the hanging sides)
	var R := []   # her body alone, no floor (the blanket's top edge lies on her and on the mattress)
	for iu in NU + 1:
		var row := []; var rrow := []
		for iv in NV + 1:
			var px: float = lerpf(x0, x1, float(iu) / NU)
			var pyy: float = lerpf(MK_MAT[1] - hang, MK_MAT[3] + hang, float(iv) / NV)
			var w := gp(px, pyy, top)
			var h := 0.0
			for c in caps:
				var a: Vector3 = c[0]; var b: Vector3 = c[1]
				var ab := Vector3(b.x - a.x, 0.0, b.z - a.z)
				var t := clampf(Vector3(w.x - a.x, 0.0, w.z - a.z).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
				var q := a.lerp(b, t)
				var d := Vector2(w.x - q.x, w.z - q.z).length()
				if d < c[2]: h = maxf(h, q.y - y_top + sqrt(c[2] * c[2] - d * d))
			row.append(maxf(h + 0.02, 0.10))   # (and over the bed's own blanket, bunched at the foot)
			rrow.append(h + 0.02 if h > 0.0 else 0.015)
		H.append(row); R.append(rrow)
	# cloth: it does not follow every hollow. From each high point it falls away at a slope, as cloth over a body does (a
	# tent, not a skin: 試作338 the max-only easing kept every bone's ridge, the upper arm a peak); then eased, and never
	# lower than the body under it
	var du_m: float = (x1 - x0) / NU; var dv_m: float = (MK_MAT[3] - MK_MAT[1] + 2.0 * hang) / NV
	var SL := 0.55; var RU := 7; var RV := int(ceil(RU * du_m / dv_m))
	var C := []
	for iu in NU + 1:
		var row := []
		for iv in NV + 1:
			var best := float(H[iu][iv])
			for a in range(maxi(iu - RU, 0), mini(iu + RU, NU) + 1):
				for b in range(maxi(iv - RV, 0), mini(iv + RV, NV) + 1):
					var hb := float(H[a][b]) - SL * Vector2((a - iu) * du_m, (b - iv) * dv_m).length()
					if hb > best: best = hb
			row.append(best)
		C.append(row)
	for it in 4:
		var C2 := []
		for iu in NU + 1:
			var row := []
			for iv in NV + 1:
				var sm := 0.0; var n := 0
				for du in [-1, 0, 1]:
					for dv in [-1, 0, 1]:
						sm += float(C[clampi(iu + du, 0, NU)][clampi(iv + dv, 0, NV)]); n += 1
				row.append(sm / n)
			C2.append(row)
		C = C2
	for iu in NU + 1:
		# the top edge, pulled up to her neck: over the last 0.16 m it comes down onto her shoulder and the mattress, not
		# a cut wall (試作338 mknew7: the tent stood on at full height to the edge, a box's end)
		var k := clampf(1.0 - (x1 - lerpf(x0, x1, float(iu) / NU)) / 0.16, 0.0, 1.0)
		k = k * k * (3.0 - 2.0 * k)
		for iv in NV + 1:
			var c := maxf(float(C[iu][iv]), float(H[iu][iv]) - 0.01)
			C[iu][iv] = lerpf(c, maxf(float(R[iu][iv]), 0.015), k)
	H = C
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for iu in NU + 1:
		for iv in NV + 1:
			var px: float = lerpf(x0, x1, float(iu) / NU)
			var pyy: float = lerpf(MK_MAT[1] - hang, MK_MAT[3] + hang, float(iv) / NV)
			var off := 0.0
			if pyy < MK_MAT[1]: off = -(MK_MAT[1] - pyy) * 1.1; pyy = MK_MAT[1] - 0.015 - (MK_MAT[1] - pyy) * 0.06
			elif pyy > MK_MAT[3]: off = -(pyy - MK_MAT[3]) * 1.1; pyy = MK_MAT[3] + 0.015 + (pyy - MK_MAT[3]) * 0.06
			var p := gp(px, pyy, top + float(H[iu][iv]) + off)
			st.set_uv(Vector2(float(iu) / NU * 1.6, float(iv) / NV * 1.4))
			st.add_vertex(p)
	for iu in NU:
		for iv in NV:
			var a := iu * (NV + 1) + iv; var b := a + NV + 1
			st.add_index(a); st.add_index(b); st.add_index(a + 1)
			st.add_index(a + 1); st.add_index(b); st.add_index(b + 1)
	st.generate_normals()
	var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = mat
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	if mat is BaseMaterial3D:
		var m2 := (mat as BaseMaterial3D).duplicate() as BaseMaterial3D; m2.cull_mode = BaseMaterial3D.CULL_DISABLED; mi.material_override = m2
	mk_sleep.add_child(mi); mi.global_transform = Transform3D.IDENTITY   # (its points are where they lie in the world)

func _plan_x(w: Vector3) -> float:
	return w.x + 4.8

func _mk_sleeper3_old(rig: Node3D, mat: Material):
	rig.global_transform = Transform3D(Basis(Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)), gp(7.95, 0.74, F2 + 0.66))
	var bs := SphereMesh.new(); bs.radius = 1.0; bs.height = 2.0; bs.radial_segments = 32; bs.rings = 16
	var bk := MeshInstance3D.new(); bk.mesh = bs; bk.material_override = mat; bk.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	mk_sleep.add_child(bk); bk.global_position = gp(8.62, 0.74, F2 + 0.62); bk.scale = Vector3(0.74, 0.21, 0.34)
	var bf := MeshInstance3D.new(); bf.mesh = bs; bf.material_override = mat; bf.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	mk_sleep.add_child(bf); bf.global_position = gp(9.2, 0.72, F2 + 0.64); bf.scale = Vector3(0.16, 0.2, 0.3)

var back3_said := false
func _up3_tick(_dt: float):
	if mk_glow: mk_glow.light_energy = 0.45 + 0.05 * sin(t_now * 1.3)
	if mk_sleep: mk_sleep.scale = Vector3(1.0, 1.0 + 0.018 * sin(t_now * 1.7), 1.0)   # her breath, slow
	if mode != FREE: return
	var mp := _plan_of(player)
	if stage == "up3":
		# at her room's door or in it (upstairs, the east end): she sees her, and the phone
		var in_room: bool = player.global_position.y > F2 - 0.4 and float(mp[0]) > 6.0 and float(mp[1]) < 3.4
		if in_room and not up3_said:
			up3_said = true; _set_mission("")
			_start(B("三時.真琴"))
	elif stage == "back3":
		note_lb.text = ""
		# she did not go to see (三時.真琴, and her answer in 証言 三): the kitchen side is not hers to walk now. A soft wall at the
		# hall's east side (plan x 6.0 is its wall; the kitchen door at y 6.0-6.85), and her words once
		if player.global_position.y < 0.5 and float(mp[0]) > 5.9 and float(mp[1]) > 5.0:
			player.global_position.x = 5.9 - 4.8; player.velocity = Vector3.ZERO
			if not back3_said:
				back3_said = true; _say_tes("裏のほうへは、足が向きませんでした。")
		if player.global_position.y < 0.5 and Vector2(float(mp[0]) - SIT_AT[0], float(mp[1]) - SIT_AT[1]).length() < 0.8:
			_set_mission("")
			_sit()
			_flow_start("扉の番.三時.眠気", "end")

func _doze():
	_shade()
	var tw := create_tween()   # the lids: heavy, up again, heavier
	tw.tween_property(doze_rect, "color:a", 0.55, 1.4).set_trans(Tween.TRANS_SINE)
	tw.tween_property(doze_rect, "color:a", 0.25, 0.5).set_trans(Tween.TRANS_SINE)
	tw.tween_property(doze_rect, "color:a", 0.86, 2.0).set_trans(Tween.TRANS_SINE)
	# 2026-12-20（ユーザー試作333「真っ暗になるまでフェードアウトして」）: on down to black before the chapter's question
	tw.tween_property(doze_rect, "color:a", 1.0, 2.4).set_trans(Tween.TRANS_SINE)
	doze_rect.set_meta("tw", tw)
	var p0: float = player.pitch
	create_tween().tween_property(player, "pitch", p0 - 0.08, 3.9).set_trans(Tween.TRANS_SINE)

func _slam():
	var at := gp(9.96, 5.3, 1.0)
	Sound.one(self, "door_close", 6.0, at)
	Sound.one(self, "ch3_rattle", 2.0, at)
	Sound.one(self, "body_fall", -6.0, at)
	_hear("back")
	if doze_rect:
		var tw0 = doze_rect.get_meta("tw") if doze_rect.has_meta("tw") else null
		if tw0 and (tw0 as Tween).is_valid(): (tw0 as Tween).kill()
		create_tween().tween_property(doze_rect, "color:a", 0.0, 0.07)

# ---------------------------------------------------------------- the end: the chapter's question again, then 第四章
func _end():
	stage = "end"
	_clear_page(); note_lb.text = ""
	if car_glow: car_glow.visible = false
	if card: card.queue_free()
	card = main.make_card(self, [[D.lines("三.終わり")[0], 64, 0]], Type.card())   # 2026-12-05（ユーザー、試作315 #15「センターに表示させたい」）: the question, centred
	card.visible = true
	get_tree().create_timer(5.0 if demo3 else 8.0).timeout.connect(func():
		if demo3: print("DEMO ch3 t=%.1f fails=%d seal=%s" % [t_now, DEMO_FAILS, ",".join(seal_order)]); DEMO_HOUSE = true
		if demo3 and "--ch3only" in OS.get_cmdline_user_args(): print("DEMO DONE ch3"); get_tree().quit(); return
		SEAL_ORDER = seal_order.duplicate()
		main.to_chapter("ch4"))
static var SEAL_ORDER: Array = []   # 第5章 peels the tape in the order she put it on
static var SEAL_STRIPS := {}   # gap key -> [[global transform, mesh, material]] of her own strips (第5章 lays them again)

# ---------------------------------------------------------------- input
func _unhandled_input(e):
	if card_t > 0.0 or stage == "end": return
	if not trace.is_empty():
		# 試作311（#22 テープ貼りの作り直し）: on a seam the mouse pulls the roll along the gap (and off it, if the hand strays)
		if trace.has("seam") and e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			trace.mv = (trace.mv as Vector2) + (e as InputEventMouseMotion).relative
		return   # 試作283: held keys are read in _trace_tick
	if not ftry.is_empty():
		if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: ftry.mv = float(ftry.mv) + (e as InputEventMouseMotion).relative.x
		return
	if stage == "flow" and flow_key == "扉の番.二時半" and _t230_input(e): return
	var press: bool = (e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_E) or (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED)
	if mode == TALK:
		if cur.has("choose") and e is InputEventKey and e.pressed and e.keycode in [KEY_W, KEY_UP, KEY_A, KEY_LEFT]: _move_choice(-1); return
		if cur.has("choose") and e is InputEventKey and e.pressed and e.keycode in [KEY_S, KEY_DOWN, KEY_D, KEY_RIGHT]: _move_choice(1); return
		if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and cur.has("choose"):
			_move_choice(-1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1); return
		if press: _advance()
		return
	if not press: return
	_press()

func _press():
	match stage:
		"tape":
			if _cam_near(): _swap_tape()
		"swap": _swap_press()
		"seal":
			if _press_seal(): return
			if _looking_at(gp(FRONT_GAP[0], FRONT_GAP[1], 0.4), 2.2, 30.0):
				talk_with = "makoto"
				# 試作304（#19「ここでも貼るミニゲームは入れたい。何度かやって、でも貼れないみたいな」）: the first time, she tries
				# the tape on the door's foot as at the windows; the strip will not take on the wet wood (three tries)
				if not front_seen and ftry.is_empty():
					_front_try_start(); return
				if not ftry.is_empty(): return
				if sealed_n >= 5:
					var q: Array = [] if front_seen else B("目張り.玄関")
					q.append_array(B("目張り.終わり"))
					front_seen = true
					_start(q)
				elif not front_seen:
					front_seen = true; _start(B("目張り.玄関"))
				return
			if _looking_at(gp(5.5, 5.62, 1.0), 1.8, 25.0) and not cellar_said:
				cellar_said = true; talk_with = "makoto"; _start(B("目張り.地下の扉")); return
			if not photo_said and _looking_at(gp(HALL_PHOTO[0], HALL_PHOTO[1], HALL_PHOTO[2]), 2.2, 16.0):
				photo_said = true; _say_tes(B("廊下.写真")[0].text); return
			if not mk_seal_said and _mk_seal_looked():
				mk_seal_said = true; talk_with = "makoto"; _start(B("目張り.真琴")); return
		"up", "back":
			_press_up()
		"t2walk":
			_press_cellar()
		"flow":
			if flow_key == "扉の番.二時半" and _ask(): return
			_press_watch()
		"watch", "t2":
			_press_watch()
		"lock":
			if _looking_at(gp(FRONT_DOOR[0], FRONT_DOOR[1], FRONT_DOOR[2]), 2.3, 25.0): _lock_now()

# ---------------------------------------------------------------- the unattended playthrough (--demo): every step a player has to take
func _near_bodies(p: Vector3) -> String:
	# what she is stuck against (the playthrough's log: a name to look for)
	var q := PhysicsShapeQueryParameters3D.new(); var sh := SphereShape3D.new(); sh.radius = 0.45
	q.shape = sh; q.transform = Transform3D(Basis(), p + Vector3(0, 0.6, 0)); q.exclude = [player.get_rid()]
	var out := []
	for h in player.get_world_3d().direct_space_state.intersect_shape(q, 12):
		var c: Object = h.collider
		if c is Node3D:
			var n3 := c as Node3D; var ext := ""
			for ch in n3.get_children():
				ext += " " + String(ch.name)
				if ch is CollisionShape3D: ext += ":" + str((ch as CollisionShape3D).shape)
				if ch is CollisionShape3D and (ch as CollisionShape3D).shape is BoxShape3D: ext += " box %s" % str(((ch as CollisionShape3D).shape as BoxShape3D).size)
			if n3.has_meta("src"): ext += " src " + str(n3.get_meta("src"))
			out.append("%s/%s at %s%s%s" % [n3.get_parent().name, n3.name, str(_plan_of(n3)), ext, (" meta " + str(n3.get_meta_list())) if n3.get_meta_list().size() else ""])
	return ", ".join(out)

func _demo_script():
	var steps := []
	# 零時: the talk runs by itself; then the camera on the handrail
	steps.append(["wait_stage", "tape"])
	steps.append(["walk", [[4.55, 3.4]]]); steps.append(["aim", g([0.30, CAM_Y, _rail_z(CAM_Y) + 0.065])]); steps.append(["press_if", "tape"])
	steps.append(["wait_stage", "seal"]); steps.append(["wait_free"])
	# 零時半: five gaps, the cellar door once, the front last (routes laid on the --ch3map of the house: the narrow
	# way past the lamp stand at x 4.3, the dining table, the open kitchen door)
	steps.append(["walk", [[4.6, 4.2], [4.1, 3.7], [3.6, 3.7], [2.7, 2.8], [2.7, 0.7], [2.6, 0.6]]]); steps.append(["gap", "g1"])
	steps.append(["walk", [[2.6, 3.5], [0.7, 5.4], [0.7, 6.0], [0.5, 6.2]]])   # g2: Makoto tapes it
	# 試作334: Makoto now stays at the dining room's gap (her own) while Mio goes on to the kitchen: round her, not through
	# where she stands (plan 1.25, 5.1): down the west side and through the opening into the living room
	steps.append(["walk", [[0.45, 5.6], [0.5, 5.0], [0.95, 4.3], [3.1, 3.7], [4.1, 3.7], [4.3, 3.9], [4.3, 5.2], [5.0, 5.9], [5.5, 5.9], [5.8, 6.2], [6.5, 6.2], [7.4, 7.1]]]); steps.append(["gap", "g3"])
	steps.append(["walk", [[7.4, 6.8], [7.9, 6.3], [9.4, 6.3], [9.5, 6.2]]])   # g4: Makoto tapes it
	steps.append(["walk", [[9.5, 4.9]]]); steps.append(["gap", "g5"])
	steps.append(["walk", [[8.2, 4.9], [6.9, 6.2], [5.7, 6.2], [5.5, 6.3]]]); steps.append(["aim", gp(5.5, 5.62, 1.0)]); steps.append(["press"]); steps.append(["wait_free"])
	steps.append(["walk", [[5.5, 6.0], [5.1, 6.0], [4.8, 5.7], [4.8, 4.2], [4.3, 3.7], [4.2, 3.4], [4.3, 3.2], [4.3, 2.9], [4.6, 2.6], [4.6, 1.9], [4.8, 1.5], [5.0, 1.2]]])
	steps.append(["aim", gp(FRONT_GAP[0], FRONT_GAP[1], 0.4)]); steps.append(["press"])
	steps.append(["wait_stage", "up"]); steps.append(["wait_free"])
	# 一時の区切り: Taiga through the cellar door, Makoto in the kitchen, then up the stair (Kiryu on the landing),
	# every one of the things in the rooms, the blanket, down to the door, and sit
	steps.append(["walk", [[4.8, 1.6], [4.6, 1.9], [4.6, 2.6], [4.3, 2.9], [4.3, 3.2], [4.2, 3.4], [4.3, 3.7], [4.8, 4.2], [4.8, 5.7], [5.1, 6.0], [5.5, 6.3]]])
	steps.append(["one", "taiga"]); steps.append(["wait_free"])
	steps.append(["walk", [[5.7, 6.2], [6.0, 6.2]]]); steps.append(["one", "makoto"]); steps.append(["wait_free"])
	steps.append(["walk", [[5.5, 6.2], [5.1, 6.0], [4.8, 5.7], [4.8, 4.2], [4.3, 3.7], [4.2, 3.4], [4.3, 3.2], [4.3, 2.9], [4.6, 2.6], [4.8, 1.9], [5.0, 1.9], [5.5, 2.4], [5.5, 5.75], [5.5, 6.0]]])
	steps.append(["one", "kiryu"]); steps.append(["wait_free"])
	steps.append(["walk", [[5.2, 6.0], [4.8, 5.6], [4.8, 4.4], [4.1, 3.7], [3.2, 3.7], [2.6, 3.1]]]); steps.append(["item", "bag_m"])
	steps.append(["walk", [[2.3, 3.1], [2.1, 2.9], [1.4, 2.9], [1.2, 2.7]]]); steps.append(["item", "blanket"])
	steps.append(["walk", [[1.2, 1.6], [1.3, 1.5]]]); steps.append(["item", "hoodie"])
	steps.append(["walk", [[2.5, 1.5], [3.5, 0.5]]]); steps.append(["item", "bag_n"])
	steps.append(["walk", [[3.1, 0.9], [2.6, 0.9], [2.2, 1.3], [1.7, 1.3], [1.5, 1.5]]]); steps.append(["item", "window"])
	steps.append(["walk", [[1.5, 1.7], [3.1, 3.3], [3.7, 3.3], [4.3, 3.9], [4.3, 6.7], [4.2, 6.8], [3.8, 6.8], [3.7, 6.6], [2.8, 5.7], [2.1, 5.7], [1.8, 6.0]]]); steps.append(["item", "food"])
	steps.append(["walk", [[1.6, 5.7]]]); steps.append(["item", "shiori"])
	steps.append(["walk", [[2.3, 5.7], [2.6, 5.4]]]); steps.append(["item", "case"]); steps.append(["item", "torch"]); steps.append(["item", "makeup"])
	steps.append(["walk", [[2.9, 5.9], [3.8, 6.8], [4.2, 6.8], [4.3, 6.7], [4.3, 3.1], [5.1, 2.3], [5.4, 2.3], [5.9, 1.8], [6.5, 1.8], [7.1, 1.2], [6.9, 0.9], [6.6, 0.7]]]); steps.append(["item", "sweets"])
	steps.append(["walk", [[7.1, 1.1], [7.1, 1.6], [9.1, 3.6], [9.2, 3.6]]]); steps.append(["item", "reflector"])
	steps.append(["walk", [[8.2, 3.6], [7.7, 3.1], [7.4, 3.1], [6.1, 1.8], [5.6, 1.8], [4.8, 2.6], [4.8, 5.9], [5.8, 6.9], [7.2, 6.9], [7.9, 6.2], [9.2, 6.2]]]); steps.append(["item", "bath"])
	steps.append(["walk", [[6.9, 6.2], [6.2, 6.9], [5.7, 6.8], [5.7, 6.2], [5.5, 6.0], [5.5, 5.6], [5.5, 2.4], [5.0, 1.9], [4.8, 1.6], [5.0, 1.3]]])
	steps.append(["aim", gp(FRONT_DOOR[0], FRONT_DOOR[1], 0.6)]); steps.append(["press"])
	# 一時から: turn to each sound as it comes, and press
	steps.append(["wait_stage", "flow"])
	for k in ["door", "gen", "car", "cellar", "cough", "steps"]: steps.append(["hear", k])
	# 二時 (2026-11-20): down the cellar stair to the barred door; call, the knob, push; Kiryu's hand; then up to the front door
	steps.append(["wait_stage", "t2walk"]); steps.append(["wait_free"])
	steps.append(["walk", [[4.8, 1.9], [4.6, 2.6], [4.3, 2.9], [4.3, 3.2], [4.2, 3.4], [4.3, 3.7], [4.8, 4.2], [4.8, 5.7], [5.0, 5.9]]])
	steps.append(["open", "door_cellar"]); steps.append(["sleep", 1.2]); steps.append(["walk", [[5.5, 5.9], [5.5, 5.5], [5.5, 3.0]]])
	for i in 3: steps.append(["cellar", i])
	steps.append(["wait_stage", "lock"]); steps.append(["wait_free"])
	steps.append(["walk", [[4.8, 4.2], [4.3, 3.7], [4.3, 2.9], [4.6, 2.5], [4.8, 1.9], [5.0, 1.3]]])
	steps.append(["aim", gp(FRONT_DOOR[0], FRONT_DOOR[1], FRONT_DOOR[2])]); steps.append(["press"])
	steps.append(["wait_stage", "flow"]); steps.append(["hear", "knock"])
	steps.append(["wait_card", "t3"])
	# 三時 (2026-12-05 2階の案): up to Makoto's room; the slam below; back down to the step
	steps.append(["wait_stage", "up3"]); steps.append(["sleep", 1.8])
	steps.append(["walk", [[5.0, 1.9], [5.5, 2.4], [5.5, 5.75], [5.5, 6.0]]])   # the stair is slower than the path's clock: the top first
	steps.append(["walk", [[5.2, 6.0], [4.8, 5.6], [4.8, 2.6], [5.4, 1.62]]])
	steps.append(["open", "door2_bed3"]); steps.append(["sleep", 1.2]); steps.append(["walk", [[6.1, 1.62], [6.7, 1.7]]])
	steps.append(["wait_stage", "back3"]); steps.append(["wait_free"])
	steps.append(["walk", [[6.1, 1.62], [5.4, 1.62], [4.8, 2.6], [4.8, 5.6], [5.2, 6.0], [5.5, 6.0]]]); steps.append(["walk", [[5.5, 5.6], [5.5, 2.4], [5.0, 1.9], [5.0, 1.62]]])
	steps.append(["wait_stage", "flow"])
	return steps

func _demo_tick(dt):
	if demo_steps.is_empty():
		demo_steps = _demo_script(); ds = 0
		var mark: Array = {"seal": ["wait_stage", "seal"], "up": ["wait_stage", "up"], "watch": ["wait_stage", "flow"], "t2": ["wait_stage", "t2walk"], "t3": ["wait_stage", "up3"]}.get(start_at, [])
		if not mark.is_empty():
			while ds < demo_steps.size() and not (demo_steps[ds][0] == mark[0] and demo_steps[ds][1] == mark[1]): ds += 1
	if ds >= demo_steps.size() or card_t > 0.0: return
	var s: Array = demo_steps[ds]
	dwait += dt
	var done := false
	match String(s[0]):
		"wait_stage":
			done = stage == s[1] or (s[1] == "flow" and stage == "flow")
			if dwait > 400.0: _dfail("never reached stage %s (at %s)" % [s[1], stage]); done = true
		"wait_card":
			done = card_next == s[1] and card_t <= 0.0 and stage in ["flow", "t2"] and t_stage > 1.0
			if dwait > 300.0: _dfail("never reached %s" % s[1]); done = true
		"wait_free":
			done = mode == FREE and dwait > 0.5
			if dwait > 120.0: _dfail("the talk did not end"); done = true
		"walk":
			if player.auto_path.is_empty() and dwait < 0.1:
				var p: Vector3 = player.global_position
				var path := [[0.0, p.x, p.z, rad_to_deg(player.yaw), -6.0]]
				var t := 0.3; var prev := p
				for q in s[1]:
					var to: Vector3 = gp(q[0], q[1], 0.0); to.y = prev.y
					var d := Vector2(to.x - prev.x, to.z - prev.z)
					t += d.length() / 1.1 + 0.2
					path.append([t, to.x, to.z, rad_to_deg(atan2(-d.x, -d.y)), -6.0])
					prev = to
				player.auto_path = path; player.auto_t = 0.0
				s.append(t)
			elif s.size() > 2 and player.auto_t > float(s[2]) + 0.6:
				# on the stair's ramp she is slower than the path's clock: the path holds its last point, give her time
				var last: Array = s[1][-1]
				var at: Vector3 = gp(last[0], last[1], 0.0)
				var off := Vector2(player.global_position.x - at.x, player.global_position.z - at.z).length()
				if off > 0.3 and player.auto_t < float(s[2]) + 12.0: return
				if off > 0.6: _dfail("walk: stuck at %s on the way to %s (against %s)" % [_plan_of(player), last, _near_bodies(player.global_position)])
				player.auto_path = []; done = true
		"aim":
			var cam: Camera3D = player.get_node("Head/Camera")
			var to: Vector3 = (s[1] as Vector3) - cam.global_position
			var k := 1.0 - exp(-dt * 6.0)
			player.yaw = lerp_angle(player.yaw, atan2(-to.x, -to.z), k)
			player.pitch = lerpf(player.pitch, asin(clampf(to.normalized().y, -1.0, 1.0)), k)
			done = (-cam.global_basis.z).angle_to(to) < deg_to_rad(4.0) or dwait > 4.0
		"press":
			if mode == FREE:
				var st0 := stage
				_press(); done = true
				if stage == st0 and st0 == "lock": _dfail("lock: not taken from %s" % [_plan_of(player)])
		"press_if":
			if mode == FREE:
				if stage == s[1]: _press()
				if stage == s[1]: _dfail("pressed, still at %s (no camera in reach?)" % stage)
				done = true
		"gap":
			var gq: Dictionary = {}
			for x in gaps: if x.key == s[1]: gq = x
			if s.size() < 3: s.append(0)
			var cam2: Camera3D = player.get_node("Head/Camera")
			var to2: Vector3 = (gq.at as Vector3) - cam2.global_position
			var k2 := 1.0 - exp(-dt * 6.0)
			player.yaw = lerp_angle(player.yaw, atan2(-to2.x, -to2.z), k2)
			player.pitch = lerpf(player.pitch, asin(clampf(to2.normalized().y, -1.0, 1.0)), k2)
			if dwait > 1.2 and mode == FREE and not gq.sealed and trace.is_empty(): _press()
			if not trace.is_empty(): trace.hold = true   # (the run holds E)
			if gq.sealed and mode == FREE: done = true
			if dwait > 40.0: _dfail("gap %s: cannot seal (Mio %s, candle %s)" % [s[1], _plan_of(player), _plan_of(candle) if candle else []]); _seal(gq); sealed_n += 1; done = true   # (40: 25 was cut fine — the talk after g3 runs long, and her boards by hand make its seam a little longer)
		"open":
			if dn: dn.open_key(s[1])
			print("DEMO open %s at plan(%.2f, %.2f) y=%.2f" % [s[1], player.global_position.x + 4.8, player.global_position.z + 6.3, player.global_position.y])
			done = true
		"sleep":
			done = dwait >= float(s[1])
		"cellar":
			var cam6: Camera3D = player.get_node("Head/Camera")
			var to6: Vector3 = _cellar_at() - cam6.global_position
			var k6 := 1.0 - exp(-dt * 6.0)
			player.yaw = lerp_angle(player.yaw, atan2(-to6.x, -to6.z), k6)
			player.pitch = lerpf(player.pitch, asin(clampf(to6.normalized().y, -1.0, 1.0)), k6)
			if dwait > 1.0 and mode == FREE and cel_i == int(s[1]):
				_press_cellar()
				if cel_i == int(s[1]): _dfail("cellar %d: cannot reach the barred door from %s (%.1f m)" % [s[1], _plan_of(player), to6.length()])
				done = true
			elif dwait > 30.0: _dfail("cellar %d: the talk did not end" % s[1]); done = true
		"one":
			var tp: Vector3 = gp(CELLAR_DOOR[0], CELLAR_DOOR[1], 1.0) if s[1] == "taiga" else _rig(s[1]).global_position + Vector3(0, 1.3, 0)
			var cam5: Camera3D = player.get_node("Head/Camera")
			var to5: Vector3 = tp - cam5.global_position
			var k5 := 1.0 - exp(-dt * 6.0)
			player.yaw = lerp_angle(player.yaw, atan2(-to5.x, -to5.z), k5)
			player.pitch = lerpf(player.pitch, asin(clampf(to5.normalized().y, -1.0, 1.0)), k5)
			if T1_TALK.has(s[1]): done = mode == FREE   # 試作313 #25: Kiryu called her at the top of the stair (the talk is had, or going on)
			elif dwait > 1.0 and one_k == s[1] and mode == FREE: _talk_one(s[1]); done = true
			elif dwait > 6.0: _dfail("one %s: cannot talk from %s (%.1f m)" % [s[1], _plan_of(player), to5.length()]); done = true
		"item":
			var it: Dictionary = up_items[s[1]]
			var cam3: Camera3D = player.get_node("Head/Camera")
			var to3: Vector3 = (it.pos as Vector3) - cam3.global_position
			var k3 := 1.0 - exp(-dt * 6.0)
			player.yaw = lerp_angle(player.yaw, atan2(-to3.x, -to3.z), k3)
			player.pitch = lerpf(player.pitch, asin(clampf(to3.normalized().y, -1.0, 1.0)), k3)
			if dwait > 1.0 and look_at_k == s[1]:
				_press_up(); done = true
			elif dwait > 5.0: _dfail("item %s: cannot look at it from %s (%.1f m)" % [s[1], _plan_of(player), to3.length()]); done = true
		"hear":
			if s.size() < 3: s.append(0.0)
			if not s_heard.has(s[1]) and not (s[1] in ["door", "gen"]):
				s[2] = float(s[2]) + dt; dwait = 0.0   # the time to turn counts from the sound
				if float(s[2]) > 200.0: _dfail("never s_heard %s" % s[1]); done = true
			else:
				var q: Array = SOUNDS[s[1]][0]
				var cam4: Camera3D = player.get_node("Head/Camera")
				var to4: Vector3 = gp(q[0], q[1], q[2]) - cam4.global_position
				var k4 := 1.0 - exp(-dt * 5.0)
				player.yaw = lerp_angle(player.yaw, atan2(-to4.x, -to4.z), k4)
				player.pitch = lerpf(player.pitch, asin(clampf(to4.normalized().y, -1.0, 1.0)), k4)
				if look_at_k == s[1] and mode == FREE: _press_watch(); done = true
				elif dwait > 30.0: _dfail("cannot turn to %s" % s[1]); done = true
	if done: ds += 1; dwait = 0.0

func _dfail(what: String):
	DEMO_FAILS += 1
	print("DEMO FAIL ch3: %s t=%.1f" % [what, t_now])

# --ch3map: where a body fits, floor by floor (to lay the playthrough's routes): '#' blocked, '.' free
func _map():
	for k in ["mio", "natsuki", "kiryu", "taiga", "makoto", "yota"]: _hide(k)   # the house only, not the people in it
	for i in 120: await get_tree().physics_frame
	if dn:
		for d in dn.doors: print("MAPDOOR %s open=%s locked=%s rot=%.2f" % [dn.doors[d].key, dn.doors[d].is_open, dn.doors[d].locked, (dn.doors[d].pivot as Node3D).rotation.y])
	var sp: PhysicsDirectSpaceState3D = player.get_world_3d().direct_space_state
	var sh := CapsuleShape3D.new(); sh.radius = 0.18; sh.height = 1.2
	var q := PhysicsShapeQueryParameters3D.new(); q.shape = sh; q.exclude = [player.get_rid()]
	for pq in [[5.95, 6.4], [5.9, 6.2], [6.05, 6.5], [3.3, 2.5], [3.0, 0.3]]:
		q.transform = Transform3D(Basis.IDENTITY, gp(pq[0], pq[1], 0.85))
		var hits := sp.intersect_shape(q, 4)
		print("MAPHIT %s %s" % [pq, ", ".join(hits.map(func(h): return "%s<%s>" % [str(h.collider.name), str(h.collider.get_parent().name) if h.collider.get_parent() else ""]))])
	for fl in [[0.0, "1F"], [F2, "2F"]]:
		print("MAP ", fl[1], "  x -0.4..10.4 step 0.1 →, y 8..-0.6 ↓")
		var y := 8.0
		while y >= -0.6:
			var row := ""
			var x := -0.4
			while x <= 10.4:
				q.transform = Transform3D(Basis.IDENTITY, gp(x, y, fl[0] + 0.85))
				row += "#" if not sp.intersect_shape(q, 1).is_empty() else "."
				x += 0.1
			print("MAP %5.2f %s" % [y, row])
			y -= 0.1
	get_tree().quit()


# 試作277（ユーザー「ここの真琴、短いスパンで同じような動きを繰り返す」、23時）: "think" is a short Mixamo clip; looped, the same
# gesture came every few seconds. Once through, then the plain stand for 4〜7 s, then again, while nothing else is set on her
func _vary(k: String, a: String, b: String):
	if not main.S.has(k + "_node"): return
	var ap: AnimationPlayer = main.S[k + "_node"].find_children("*", "AnimationPlayer", true, false)[0]
	if not ap.has_animation(a) or not ap.has_animation(b): return
	var len_a: float = ap.get_animation(a).length
	get_tree().create_timer(len_a).timeout.connect(func():
		if main.stand_anim.get(k, "") != a: return
		main.set_stand(k, b, 0.6); main.stand_anim[k] = a   # (still "think" for the next turn; the body stands meanwhile)
		get_tree().create_timer(randf_range(4.0, 7.0)).timeout.connect(func():
			if main.stand_anim.get(k, "") != a or main.walkers.has(k): return
			main.set_stand(k, a, 0.6); _vary(k, a, b)))

# the slit under the front door: the porch's night light on the wet stone, seen through the 1.5 cm under the leaf
var front_slit: MeshInstance3D
func _front_slit(s0: Vector3, s1: Vector3):
	if is_instance_valid(front_slit): return
	front_slit = MeshInstance3D.new(); var bm := BoxMesh.new()
	bm.size = Vector3(s0.distance_to(s1) + 0.3, 0.014, 0.004); front_slit.mesh = bm
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.55, 0.66, 0.9); front_slit.material_override = m
	front_slit.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; front_slit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(front_slit)
	front_slit.global_position = s0.lerp(s1, 0.5) + Vector3(0, -0.026, -0.008)
	# a little of it on the tiles inside: the band the gap lets in
	var band := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(s0.distance_to(s1) + 0.2, 0.12); band.mesh = pm
	var bmat := StandardMaterial3D.new(); bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; bmat.albedo_color = Color(0.22, 0.28, 0.42, 0.6); band.material_override = bmat
	band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; front_slit.add_child(band)
	band.position = Vector3(0, -0.006, 0.065)

