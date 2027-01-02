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
	["hoodie", "natsuki_hoodie", [1.08, 0.6, F2 + 0.68], "上着", "二階.上着"],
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
# 2026-12-29（ユーザー、版381 #21「一階、二階の部屋にある物や痕跡、もっと調べられるように」）: docs/資料/部屋の物の文_2026-12-29.md. One is there only when its
# block is in ch3.txt (the lines wait for the user's word); each is seen only from its own room (_item_open)
const MORE_ITEMS := [
	["m_boots", "lived_boots", [5.42, 0.70, 0.10], "長靴", "一階.長靴"],
	["m_gloves", "lived_gloves", [5.80, 1.12, 0.75], "手袋", "一階.手袋"],
	["m_axe", "", [0.90, 4.20, 0.20], "手斧", "一階.手斧"],
	["m_chair", "", [1.35, 7.03, 0.80], "椅子", "一階.椅子"],
	["m_mugs", "", [2.75, 6.55, 0.79], "マグカップ", "一階.マグカップ"],
	["m_mark", "", [2.55, 5.22, 0.0], "床の印", "一階.床の印"],
	["m_curry", "", [8.3, 7.5, 0.90], "カレーの材料", "一階.カレー"],
	["m_cal", "", [6.08, 5.78, 1.42], "カレンダー", "一階.カレンダー"],
	["m_memo", "", [9.60, 4.33, 1.15], "メモ", "一階.メモ"],
	["m_cups", "", [7.20, 3.92, 0.93], "湯呑み", "一階.湯呑み"],
	["m_potato", "", [9.37, 6.87, 0.20], "じゃがいも", "一階.じゃがいも"],
	["m_novel", "", [0.40, 2.05, F2 + 0.63], "本", "二階.文庫本"],
	["m_script", "", [1.95, 5.75, F2 + 0.01], "台本", "二階.台本"],
	["m_primer", "", [8.55, 1.05, F2 + 0.72], "本", "二階.入門書"],
	["m_laundry", "wash_basket_clothes", [7.82, 7.39, F2 + 0.35], "洗濯かご", "二階.洗濯かご"],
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
var gen_far_db := -15.0        # (sound.gd) the more she shuts, the more the engine under the floor is what is left to hear
var mio_n := 0                  # the ones she taped herself (2026-12-10: three of the five)
var seal_order: Array = []     # 第5章 peels them in this order
var front_seen := false
var cellar_said := false
var candle: Node3D
var flame: Node3D
var candle_light: OmniLight3D; var her_light: OmniLight3D; var her_fill: OmniLight3D; var her_glow: OmniLight3D
# 2026-12-31（ユーザー、6C のろうそくの真琴「お化けみたいに見える」）: her light came from the flame and from Mio's side alike, so her face was one flat orange
# shape with no shade, and her sweater, a hand from the flame, had none of it. Held, the light is on the candle's side of her (to her right, level with
# the flame: further back, the shade by her nose was a blue hole at two metres), little comes back off Mio, and the sweater by the flame is warm. No shadow of its own: main.gd's budget of shadows takes such a light off the people (mask 0). [right-, up, front (m), her light, what comes back, the sweater's]
const HK := [-0.40, 0.05, 0.05, 2.5, 0.45, 0.35]
var her_by := false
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
		for fk in ["said_nail", "said_rule", "lean", "leaned", "door_0230", "talked_kiryu_1am", "talked_makoto_1am", "stay_watch", "stay_knock", "stay_air", "asked1_0", "asked1_1", "asked1_2", "asked1_3", "asked1_4", "yard_seen", "anbako_seen", "anbako_answer", "anbako_dark", "anb1", "anb2", "anb3", "anb4", "anb5"]: if get_flag(fk, null) != null: set_flag(fk, null)   # 2026-11-21 (review): this chapter played again keeps none of its last run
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
	card_t = 2.75; card_next = start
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
	_hair_edge.call_deferred("makoto", 0.03)   # her head before the dark hall (0時・0時半)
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
var one_fill: OmniLight3D; var one_hand: OmniLight3D   # one_hand: low, on the camera in his hands (見直し2回目「両手と、持っている黒い物が一つの塊」)
func _one_fill():
	if one_fill == null and not "--noonefill" in OS.get_cmdline_user_args():
		one_fill = OmniLight3D.new(); one_fill.light_color = Color(1.0, 0.9, 0.78); one_fill.light_energy = 0.55; one_fill.omni_range = 3.2; one_fill.omni_attenuation = 0.5
		one_fill.shadow_enabled = false; one_fill.light_specular = 0.05; one_fill.light_volumetric_fog_energy = 0.0; one_fill.light_cull_mask = 1 << 14; add_child(one_fill)
		one_fill.global_position = gp(5.7, 6.1, F2 + 1.9)
		for q: MeshInstance3D in main.S.kiryu_node.find_children("*", "MeshInstance3D", true, false): q.layers |= 1 << 14
# 2時, below by the front door: the fresnel burns behind his head, and he said his last words to her with no face. The same
# light, come back off the door and the wall by her, goes with him
func _one_fill_tick():
	if one_fill == null and stage in ["t2", "t2walk", "lock"]: _one_fill()
	if one_fill == null or not main.S.has("kiryu_node"): return
	var r := _rig("kiryu")
	if r == null or r.global_position.y > 0.4: return
	var to: Vector3 = player.global_position - r.global_position; to.y = 0.0
	if r.global_position.y < -0.4 or to.length() < 0.3:
		one_fill.light_energy = 0.0
		if one_hand: one_hand.light_energy = 0.0
		return
	to = to.normalized(); one_fill.light_energy = 0.55
	if one_hand == null: one_hand = one_fill.duplicate(); one_hand.omni_range = 0.95; one_hand.omni_attenuation = 0.6; one_hand.light_specular = 0.4; add_child(one_hand)
	one_hand.light_energy = 0.9; one_hand.global_position = r.global_position + to * 0.75 - Vector3.UP.cross(to) * 0.25 + Vector3.UP * 1.05
	one_fill.global_position = r.global_position + to * 1.3 + Vector3.UP.cross(to) * 0.6 + Vector3.UP * 1.8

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
	# 2026-12-26: the landing's lantern stands at his feet and lit him from under the chin: a black shape with a patch for a face. What
	# comes back off the walls, on him only
	_one_fill()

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
var front_wind: AudioStreamPlayer3D
func _gaps():
	_close_other_windows()
	var front := AudioStreamPlayer3D.new(); front_wind = front; front.stream = Sound.stream("ch3_gapfront", true); front.unit_size = 1.6; front.max_db = 0.0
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
	wm.emission_enabled = true; wm.emission = Color(1.0, 0.86, 0.68); wm.emission_energy_multiplier = 0.75   # (as in 第5章: lit from behind the same candle was a black stick)
	stick.material_override = wm; stick.position.y = 0.06; candle.add_child(stick)
	var saucer := MeshInstance3D.new(); var sm := CylinderMesh.new(); sm.top_radius = 0.045; sm.bottom_radius = 0.04; sm.height = 0.01
	saucer.mesh = sm; var sw := StandardMaterial3D.new(); sw.albedo_color = Color(0.012, 0.018, 0.024); sw.roughness = 1.0; sw.metallic_specular = 0.0; saucer.material_override = sw; candle.add_child(saucer)   # (blue enamel: white, the candle, its plate and her hand were one pale lump. 見直し2回目)
	flame = Node3D.new(); flame.position.y = 0.125; candle.add_child(flame)
	var f := MeshInstance3D.new(); var fm := SphereMesh.new(); fm.radius = 0.007; fm.height = 0.028
	f.mesh = fm; f.position.y = 0.013
	var fmat := StandardMaterial3D.new(); fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fmat.albedo_color = Color(1.0, 0.78, 0.4); fmat.emission_enabled = true; fmat.emission = Color(1.0, 0.7, 0.3); fmat.emission_energy_multiplier = 4.0
	f.material_override = fmat; f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; flame.add_child(f)
	candle_light = OmniLight3D.new(); candle_light.light_color = Color(1.0, 0.66, 0.34); candle_light.light_energy = 0.26
	candle_light.omni_range = 2.6; candle_light.omni_attenuation = 1.4; candle_light.shadow_enabled = true; candle_light.shadow_opacity = 0.55
	candle_light.light_volumetric_fog_energy = 0.2; candle_light.position.y = 0.16
	candle.add_child(candle_light)
	# 2026-12-26（別の担当の見直し「両手が白い塊、指が読めない」）: a hand's breadth from the flame her hands took nine times what her face
	# does and burnt to paper. She has the same candle by a light of her own that falls off less, as bright on her face as it was
	her_light = candle_light.duplicate(); her_light.omni_attenuation = 0.35; her_light.shadow_enabled = false; her_light.light_volumetric_fog_energy = 0.0; her_light.light_cull_mask = 1 << 16; candle.add_child(her_light)
	her_glow = her_light.duplicate(); her_glow.omni_attenuation = 1.0; her_glow.omni_range = 0.55; her_glow.position = Vector3(0, 0.16, 0); her_glow.light_specular = 0.0; candle.add_child(her_glow)
	candle_light.light_cull_mask = 0xFFFFF & ~(1 << 16)
	# (2026-12-31: at Mio's own place, two metres off, it reached her no more and the block was still there. It is by her now, before her left cheek)
	# 見直し2回目（別の担当「1時半の大写しで、鼻の横に黒い塊」）: the side of her nose turned from the flame had nothing on it at all. What comes back off Mio, close to her
	her_fill = her_light.duplicate(); her_fill.omni_attenuation = 0.8; her_fill.omni_range = 1.5; her_fill.light_specular = 0.0; main.add_child(her_fill)
	for q: MeshInstance3D in main.S.makoto_node.find_children("*", "MeshInstance3D", true, false): q.layers = (q.layers & ~1) | (1 << 16)
	preload("res://scripts/faceink.gd").put_hands(main.S.makoto_node)
	preload("res://scripts/candleskin.gd").put(main)
	var rim := MeshInstance3D.new(); var tm := TorusMesh.new(); tm.inner_radius = 0.0425; tm.outer_radius = 0.0475; tm.rings = 32; tm.ring_segments = 6   # (its enamel edge, as in 第5章)
	rim.mesh = tm; var rw := StandardMaterial3D.new(); rw.albedo_color = Color(0.05, 0.07, 0.16); rw.roughness = 0.5; rim.material_override = rw; rim.position.y = 0.0095; rim.scale = Vector3(1.0, 0.6, 1.0); candle.add_child(rim)
	add_child(candle)
	candle.visible = false

# held before her, at the height of her hands: it follows her body, not a bone (the talk clips move the hands about)
# 2026-11-17 夜（ユーザー「ロウソク、持っているように見せたい」）: both her hands go to it (reach.gd): the right under the
# saucer, the left cupped beside the flame's side
var candle_hands := []
var candle_arms: Node = null
var candle_up := 0.0
var candle_up_at := Vector3.ZERO
var head_rc: Node
func _candle_tick(dt: float):
	candle_k = move_toward(candle_k, 1.0 if candle_at != Vector3.INF else 0.0, dt / 0.9)
	for rc in candle_hands: rc.w = move_toward(rc.w, 1.0 if (candle and candle.visible and candle_k < 0.6) else 0.0, dt * 3.5)
	if is_instance_valid(candle_arms) and candle_hands.size() > 0: candle_arms.amount = minf(candle_arms.amount, candle_hands[0].w)
	if candle and her_by != candle.visible: her_by = candle.visible; _her_ink(her_by)
	if candle == null or not candle.visible: return
	var r := _rig("makoto")
	if candle_at != Vector3.INF: candle_set = candle_at
	candle.global_position = (r.global_transform * Vector3(0.0, 0.88, 0.27)).lerp(candle_set, smoothstep(0.0, 1.0, candle_k))   # 試作304（#22「ロウソクの皿を掌で支える」）: lower, before her chest, not at her chin
	# while Mio tapes by her she holds the flame up to the slit, at the near end: it leans as long as anything comes in
	var by: bool = not trace.is_empty() and is_instance_valid(hw) and hw.on and trace.gq.key == "g1" and mk_at == "g1" and not main.walking("makoto")
	candle_up = move_toward(candle_up, 1.0 if by and not hw.leaving else 0.0, dt / 0.9)
	if candle_up > 0.0 and is_instance_valid(hw):
		if by: candle_up_at = hw.P(0.16, 0.110, 0.15)
		candle.global_position = candle.global_position.lerp(candle_up_at, smoothstep(0.0, 1.0, candle_up))
		if "--candledbg" in OS.get_cmdline_user_args() and candle_up >= 1.0 and candle_hands.size() == 2: print("CANDLE plan(%.2f, %.2f) y=%.2f wrist=%s arm=%s fwd=%s" % [_plan_x(candle.global_position), candle.global_position.z + 6.3, candle.global_position.y, candle_hands[0].hand_at, candle_hands[0].arm_dir, r.global_basis.z])
	if candle_hands.is_empty() and main.S.has("makoto_node"):
		var sk: Skeleton3D = main.S.makoto_node.find_children("*", "Skeleton3D", true, false)[0]
		for sd in ["r", "l"]:
			var rc: Node = load("res://scripts/reach.gd").new()
			rc.side = sd; rc.target_node = candle
			rc.offset = Vector3.ZERO
			sk.add_child(rc); candle_hands.append(rc)
		# 2027-01-02（ユーザー「9…をなおして」、人物の体の一覧 9）: with the candle in her hands both elbows stood out at her sides. They hang by her ribs
		candle_arms = load("res://scripts/handfix.gd").new(); candle_arms.name = "candle_arms"; candle_arms.kind = "arms"; candle_arms.amount = 0.0
		candle_arms.poles = {"l": Vector3(0.35, -1.0, -0.4), "r": Vector3(0.3, -1.0, -0.5)}; candle_arms.spin = {"l": 0.7, "r": 0.7}; sk.add_child(candle_arms)
	if candle_hands.size() == 2:
		var b := r.global_basis
		# 2026-11-28（ユーザー試作298 #26「真琴の右手は下からお皿を支えて」）: the wrist below the saucer's near edge, the palm up
		# under it (reach.gd palm_up); it held the saucer's rim from the side
		# 試作304（#22「ロウソクの皿を掌で支える」）: the hand flat under it (flat_dir), the wrist a palm's length back
		candle_hands[0].offset = b * Vector3(-0.01, lerpf(-0.04, -0.028, candle_up), _arg_f("--wristback=", -0.115))   # right: under the saucer, the near side
		candle_hands[0].flat_dir = b * Vector3(0.15, 0.0, 1.0)
		candle_hands[0].curl = 0.0 if not mk_tape.is_empty() and mk_tape.get("stood", false) else _arg_f("--curl=", 0.30)
		candle_hands[0].palm_up = not "--nopalmup" in OS.get_cmdline_user_args()
		candle_hands[0].palm_sign = _arg_f("--palmsign=", -1.0)   # (flat_dir: checked on a still, 試作304)
		# 試作339（洗い出し 第3章 1時半「ろうそくが左の手首を突き抜けて見える」）: the left wrist 6 cm off the stick's middle put
		# the hand on the flame's side through the stick. 8.5 cm out and 3 cm nearer her: the hand curves round the flame outside it
		candle_hands[1].offset = b * Vector3(0.085, 0.03, -0.05)     # left: cupped at its side
		var lay: bool = not mk_tape.is_empty() and mk_tape.has("hand")
		var lh = candle_hands[1]
		if lay:   # her left hand is at the boards, drawing the tape out (2026-12-23)
			var tk: float = mk_tape.k
			lh.offset = (candle_hands[1].offset as Vector3).lerp((mk_tape.hand as Vector3) - candle.global_position, tk)
			lh.close = 0.0 if mk_tape.flat else 0.55 * tk
			lh.palm_up = tk > 0.05; lh.palm_dir = Vector3(-float(mk_tape.gq.n[0]), 0.0, -float(mk_tape.gq.n[1])); lh.flat_dir = Vector3.UP * 0.9 - (mk_tape.lf as Vector3) * 0.4
		else: lh.close = 0.0; lh.palm_up = false; lh.flat_dir = Vector3.ZERO
		if candle_up > 0.0: lh.w = minf(lh.w, 1.0 - candle_up)
		if lay and mk_tape.get("stood", false):   # the candle stands by: the right hand holds the strip's end while the left draws it out, and both tear it
			var rh = candle_hands[0]; var hk: float = mk_tape.get("hk", 0.0)
			lh.offset = (mk_tape.hand as Vector3) - candle.global_position; lh.w = float(mk_tape.k)
			rh.offset = (mk_tape.hold as Vector3) - candle.global_position; rh.w = hk
			rh.palm_dir = lh.palm_dir; rh.flat_dir = Vector3.UP * 0.9 + (mk_tape.lf as Vector3) * 0.4; rh.palm_up = true
		else: candle_hands[0].palm_dir = Vector3.UP
		if is_instance_valid(candle_arms): candle_arms.amount = move_toward(candle_arms.amount, minf(candle_hands[0].w, candle_hands[1].w) * (1.0 - candle_up) if not lay else 0.0, dt / 0.5)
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
			var lean: float = (0.25 + 0.35 * k + candle_up * 0.45 * (hw.open_f if is_instance_valid(hw) else 0.0)) * (1.0 + 0.15 * sin(t_now * 9.0))
			flame.basis = Basis(Vector3.UP.cross(to.normalized()).normalized(), lean) * flame.basis
	flame.basis *= Basis.from_scale(Vector3.ONE.lerp(Vector3(1.25, 1.9, 1.25), candle_up))   # (held up to be read: it is the sign of what still comes in)
	candle_light.light_energy = (0.26 + 0.04 * sin(t_now * 17.0) + 0.025 * sin(t_now * 5.3)) * candle_far * (1.0 - 0.5 * candle_up)
	# 2026-12-31（採点「目張りのろうそくの影が消えた」、ユーザー「すべて直しましょう」）: the living room's lantern throws the hand that holds the candle large on the boards.
	# Its shadows were made thin for the antlers (main.gd, 2026-12-30), and this one went with them: full while her tape is at this gap, thin again after
	var ll = main.lights.get("lantern_living")
	if ll is Light3D and is_instance_valid(ll) and not "--oldlsh" in OS.get_cmdline_user_args():
		(ll as Light3D).shadow_opacity = lerpf(0.3, 1.0, smoothstep(0.0, 1.0, candle_up))
	candle_light.omni_range = 2.6 * lerpf(1.0, 1.7, clampf((candle_far - 1.0) / 1.6, 0.0, 1.0))
	if her_fill: her_fill.global_position = r.global_transform * Vector3(0.42, 1.28, 0.50); her_fill.light_energy = candle_light.light_energy * lerpf(HK[4], 1.5, candle_k) if candle.is_visible_in_tree() else 0.0
	if her_light:
		her_light.light_energy = candle_light.light_energy * lerpf(HK[3], 1.3, candle_k); her_light.omni_range = candle_light.omni_range
		her_light.global_position = candle.global_position + Vector3.UP * 0.16 + r.global_basis * Vector3(HK[0], HK[1], HK[2]) * (1.0 - candle_k)
		her_glow.light_energy = candle_light.light_energy * HK[5] * (1.0 - candle_k)   # (set down, it lights her from its own place, as before)
# her head's own print (faceink.gd): by the flame without the thickening of what is dark (at two metres her eyes were two holes; with too little of it she had no mouth), and not pressed flat
func _her_ink(on: bool):
	for q: MeshInstance3D in main.S.makoto_node.find_children("*", "MeshInstance3D", true, false):
		if String(q.name).ends_with("_body"): continue
		for i in q.get_surface_override_material_count():
			var d := q.get_surface_override_material(i)
			if d == null or not d.next_pass is ShaderMaterial: continue
			for p in ([["knee", 2.5], ["top", 5.0], ["far_k", 3.4], ["thin", 0.6]] if on else [["knee", 0.85], ["top", 1.6], ["far_k", 4.5], ["thin", 0.0]]): d.next_pass.set_shader_parameter(p[0], p[1])

# set down on a thing (a world place), or, with INF, taken up in her hands again
var candle_at := Vector3.INF
var candle_set := Vector3.ZERO
var candle_k := 0.0
var candle_far := 1.0          # how far its light carries (its glow goes ahead of her round a corner)
func _candle_put(at: Vector3, now := false):
	candle_at = at
	if now: candle_k = 1.0 if at != Vector3.INF else 0.0

# ---------------------------------------------------------------- upstairs
# Mio's paperback on the night table is a plain box in the house's file: from a step away a white block. Its own mesh stays
# (the lightmap has it); over it a cover, its spine and a strip round the foot of the cover, the paper left showing at three sides
func _paperback():
	if get_node_or_null("paperback"): return
	var root := Node3D.new(); root.name = "paperback"; add_child(root)
	root.global_transform = Transform3D(Basis(Vector3.UP, 0.35), gp(0.41, 2.00, F2 + 0.6385))   # (rooms2.py book_mio: its top; joined into the house's mesh)
	var mk := func(col: Color, size: Vector3, at: Vector3):
		var b := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = size; b.mesh = bm
		var m := StandardMaterial3D.new(); m.albedo_color = col; m.roughness = 0.6; b.material_override = m
		b.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; root.add_child(b); b.position = at
	var dark := Color(0.10, 0.13, 0.17)
	mk.call(dark, Vector3(0.114, 0.0018, 0.174), Vector3(0, 0.0009, 0))            # the cover
	mk.call(dark, Vector3(0.0022, 0.0235, 0.174), Vector3(-0.0562, -0.0100, 0))    # the spine
	mk.call(Color(0.62, 0.57, 0.46), Vector3(0.1145, 0.0008, 0.044), Vector3(0, 0.0021, 0.064))   # the strip
	mk.call(Color(0.62, 0.57, 0.46), Vector3(0.012, 0.0006, 0.070), Vector3(0.030, 0.0021, -0.030))   # its title, down the cover
	mk.call(Color(0.40, 0.10, 0.07), Vector3(0.004, 0.0007, 0.060), Vector3(0.012, 0.0004, 0.112))   # the ribbon, out at the foot

func _up_items():
	_paperback()
	for it in UP_ITEMS + MORE_ITEMS.filter(func(e): return D.has(String(e[4]))):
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
		if it[0] == "m_cups": Sound.cups(self, pos)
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
	_hall_fill_tick(dt); _one_fill_tick()
	_kcam_tick()
	if follow_kiryu > 0.0:
		follow_kiryu -= dt
		var kf := _rig("kiryu")
		if kf:
			var to: Vector3 = (kf.global_position + Vector3(0, 1.45, 0)) - player.get_node("Head/Camera").global_position
			player.yaw = lerp_angle(player.yaw, atan2(-to.x, -to.z), minf(1.0, dt * 3.0))
			player.pitch = lerpf(player.pitch, asin(clampf(to.normalized().y, -1.0, 1.0)), minf(1.0, dt * 3.0))
	if card_t > 0.0:
		card_t -= main.card_dt(dt)
		card.visible = true; player.move_enabled = false; player.look_enabled = false
		if card_t <= 0.0:
			card.visible = false; player.look_enabled = true
			_begin(card_next)
		return
	if not hw_tested: _hw_test()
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
		"mk_to_mio": _turn_plan("makoto", [player.global_position.x + 4.8, player.global_position.z + 6.3])   # 2026-12-28: she asks Mio, not the wall
		"mk_to_taiga": _turn_plan("makoto", AT0.taiga)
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
		"slam3":   # 2026-12-25: Natsuki pulls the taped back door once, and it holds (not the wind: 【扉の番.三時】)
			var bd := gp(9.96, 5.3, 1.0)
			Sound.one(self, "ch3_rattle", 6.0, bd); Sound.one(self, "door_close", -2.0, bd)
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
			_clear_box(lines_box); last_who = ""   # 2026-12-28（採点 版380 の提案4）: the cut takes the words from the cellar door with it; they stood on under the hall, as her testimony at the top left pushes nothing out of the foot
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
		if is_instance_valid(silence_lb): silence_lb.text = sil(silence_t)
		if demo3 and cur.has("nail") and "--ch3nail" in OS.get_cmdline_user_args() and silence_t > 3.0: _say_nail(); return
		if silence_t >= silence_len:
			silence_t = -1.0
			if cur.has("nail"): _strike_nail()
			_next()
		return
	if demo3 and cur.has("choose") and not cur.get("chosen", false):
		read_t += dt
		if read_t > 2.0:
			read_t = 0.0; choice_idx = 0
			for arg in OS.get_cmdline_user_args():   # check only: --c3pick=words: the answer with these words in it
				if arg.begins_with("--c3pick="):
					for i in (cur.choose as Array).size(): if String(cur.choose[i]).contains(arg.substr(9)): choice_idx = i
			_show_choice(); _choose()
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
	var hall: OmniLight3D
	var hers: OmniLight3D   # 見直し2回目（別の担当「真琴の横顔が目鼻のない平らな面」）: what her phone's beam gives back on her own face
	var phone: Node3D
	func _ready():
		beam = SpotLight3D.new(); beam.light_color = Color(0.93, 0.95, 1.0); beam.light_energy = ch._arg_f("--wbeam=", 1.5); beam.spot_range = 2.2
		beam.spot_angle = 24.0; beam.spot_attenuation = 0.9; beam.spot_angle_attenuation = 1.4; beam.shadow_enabled = true; beam.shadow_bias = 0.02
		beam.light_volumetric_fog_energy = 0.4; beam.light_specular = 0.25; add_child(beam)
		back = OmniLight3D.new(); back.name = "wound_back"; back.light_color = Color(1.0, 0.86, 0.74); back.light_energy = ch._arg_f("--wback=", 0.55); back.omni_range = 2.0
		back.omni_attenuation = 1.1; back.shadow_enabled = false; back.light_specular = 0.05; back.light_volumetric_fog_energy = 0.0; add_child(back)
		# what comes back off his arm, on the three of them only (so close to the wall it would burn the panelling out)
		back.light_cull_mask = 1 << 9
		# 2026-12-26（撮り直しで見つけた：最初の数行、桐生と真琴が黒い影で、顔が崩れて見える）: until the light is on the arm nothing
		# reached the other two. The hall's own light, come back off the wall by Mio, on the three of them
		hall = OmniLight3D.new(); hall.name = "wound_hall"; hall.light_color = Color(1.0, 0.92, 0.82); hall.light_energy = ch._arg_f("--whall=", 0.45); hall.omni_range = 4.5
		hall.omni_attenuation = 0.4; hall.shadow_enabled = false; hall.light_specular = 0.05; hall.light_volumetric_fog_energy = 0.0; hall.light_cull_mask = 1 << 9; add_child(hall)
		hers = OmniLight3D.new(); hers.name = "wound_hers"; hers.light_color = Color(0.93, 0.95, 1.0); hers.light_energy = 0.5; hers.omni_range = 0.9; hers.omni_attenuation = 0.7
		hers.shadow_enabled = false; hers.light_specular = 0.05; hers.light_volumetric_fog_energy = 0.0; hers.light_cull_mask = 1 << 17; add_child(hers)
		for q: MeshInstance3D in ch.main.S.makoto_node.find_children("*_head", "MeshInstance3D", true, false): q.layers |= 1 << 17
		preload("res://scripts/faceink.gd").put_hands(ch.main.S.taiga_node)   # (the arm in the beam: its shape, not a white patch)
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
		beam.light_energy = ch._arg_f("--wbeam=", 1.5) * lerpf(0.3, 1.0, k); back.light_energy = ch._arg_f("--wback=", 0.55) * lerpf(0.08, 1.0, k)
		var mh := _bone("makoto", "head") + Vector3.UP * 0.08; var tv := _bone("taiga", "head") - mh; tv.y = 0.0; var pv: Vector3 = ch.player.global_position - mh; pv.y = 0.0
		hers.global_position = mh + (tv.normalized() + pv.normalized() * 0.8).normalized() * 0.5; hers.light_energy = 0.5 * (1.0 - 0.6 * k)
		var arm := _bone("taiga", "hand_" + ch.arm_side).lerp(_bone("taiga", "lowerarm_" + ch.arm_side), 0.4)
		var at := (_bone("taiga", "head") + Vector3.DOWN * 0.12).lerp(arm, smoothstep(0.0, 1.0, k))
		var from: Vector3 = phone.global_position if phone and phone.is_visible_in_tree() else _bone("makoto", "hand_l") + Vector3.UP * 0.1
		if phone: phone.visible = true; (phone as SpotLight3D).light_energy = 0.0
		if from.distance_to(at) > 0.05: beam.look_at_from_position(from, at, Vector3.UP if absf((at - from).normalized().y) < 0.95 else Vector3.RIGHT)
		hall.light_energy = ch._arg_f("--whall=", 0.45) * (1.0 - 0.6 * k); hall.global_position = ch.player.global_position + Vector3.UP * 1.9 - ch.player.global_basis.x * 0.7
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
	# 2027-01-01（遊んだ記録、取り消し線.png）: the words stand in two rows since they are wrapped, and the one line was as long as both, between
	# them. A line through each row, as long as it
	var fs := nail_lb.get_theme_font_size("font_size"); var lh := font.get_height(fs) + nail_lb.get_theme_constant("line_spacing")
	var rows := nail_lb.text.split("\n")
	for i in rows.size():
		var st := Strike.new(); st.u = u
		st.w = font.get_string_size(rows[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		st.position = Vector2(maxf(nail_lb.size.x - st.w, 0.0) * (0.5 if nail_lb.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER else 0.0), i * lh); st.modulate.a = 0.6; st.size = Vector2(st.w, font.get_height(fs)); st.mouse_filter = Control.MOUSE_FILTER_IGNORE
		nail_lb.add_child(st)
	nail_lb.add_theme_color_override("font_color", Color(paper.r, paper.g, paper.b, 0.62))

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
		if gq.sealed or gq.key in MK_SEALS or gq.key != _next_gap() and not (gq.key == "g3" and _mk_busy()): continue
		var to: Vector3 = (gq.at as Vector3) - cam.global_position
		if _aim_ok(to, 1.9, 32.0): return gq   # 試作281 (story.gd _aim_ok)
		if gq.key == "g5" and _panel_ok(gq.at, 0.12, 0.92, 1.5, 16.0, Vector3.BACK): return gq   # (as tall as the door: anywhere up its height)
	return {}

func _looking_at(p: Vector3, reach: float, deg: float) -> bool:
	var cam: Camera3D = player.get_node("Head/Camera")
	var to := p - cam.global_position
	return _aim_ok(to, reach, deg)   # 試作281 (story.gd)

func _seal_tick(dt: float):
	if anb == null and not "--noanbako" in OS.get_cmdline_user_args() and not _gap("g1").sealed: anb = preload("res://scripts/anbako.gd").new(); add_child(anb); anb.setup(self); anb._make()
	if anb and anb.vp: anb.flash_tick(dt, _gap("g1").sealed)
	_mk_tape_tick(dt)
	_lights_tick(dt)
	if not trace.is_empty() or not ftry.is_empty(): hw.tick(dt); note_lb.text = hw.note(); _front_shut(); return
	_makoto_follow(dt)
	# 試作127（ユーザー「虚空に向かって話している。変。直す。」）: when she speaks (or Mio does) she turns to Mio
	if mode == TALK and not main.walking("makoto") and (mk_tape.is_empty() or float(mk_tape.t) < 0.0):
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
	if not mk_tape.is_empty(): return false   # (her hands are full, and what there is to ask her is about the candle)
	return _looking_at(r.global_position + Vector3(0, 1.3, 0), 2.4, 20.0)

func _makoto_near(p: Vector3) -> bool:
	# 試作334: she stays at the dining room's gap (「こっちは、私が。澪さん、台所の奥、お願いします。」): the kitchen's Mio tapes
	# without her candle, by the kitchen's lantern and the seam's own light (it waited for her there for ever)
	if mk_at == "g2" and _next_gap() == "g3": return true
	if not mk_tape.is_empty() and (mk_tape.gq.at as Vector3).distance_to(p) < 0.4: return false   # (her own hands are at that one)
	if _mk_busy() and p.distance_to(_gap("g3").at) < 0.4: return true    # and Mio need not wait for her to be through
	return candle and mk_at != "" and mk_at == _next_gap() and candle.global_position.distance_to(p) < 2.2

# 試作127（ユーザー「真琴、主人公にぶつかったり、壁を通り抜けたりする」「「風の音とろうそくの炎が隙間の方へ傾く」が機能していない。
# 真琴がどこにいるかよくわからない＆挙動不審」）: she no longer trails Mio (a straight line to a point behind her went through
# walls, and a step behind Mio is a step into her). She goes ahead, by the ways the playthrough walks (laid on the --ch3map),
# to the next gap in a fixed order, stands by it with the candle and waits; only that gap's wind is heard. After the fifth
# she goes to the front door. Her spots stand off the place Mio stands to tape.
const SEAL_ORDER_FIXED := ["g1", "g2", "g3", "g4", "g5"]
const MK_WAY := {
	"g1": [[4.95, 5.4], [4.8, 3.95], [4.3, 3.6], [3.6, 3.7], [2.7, 2.8], [2.7, 1.2], [2.0, 0.62]],
	# 試作277（ユーザー「1つ目のテープを貼ったら、真琴がこちらに向かってくる。向かって左側の方の通路から」）: by the west passage
	# (x 1.0〜1.3 on the --ch3map), not up the east one where Mio stands after the first tape
	"g2": [[1.17, 1.05], [1.2, 2.6], [1.45, 2.85], [1.6, 3.4], [1.6, 4.6], [1.25, 5.1], [0.75, 5.5], [0.62, 5.8], [0.47, 5.95]],   # (2026-12-25: right up to the wall)
	"g3": [[0.62, 6.0], [0.6, 5.5], [0.95, 4.6], [1.6, 4.0], [3.1, 3.7], [4.1, 3.7], [4.3, 3.9], [4.3, 5.2], [5.0, 5.9], [5.5, 5.9], [5.8, 6.2], [6.5, 6.2], [6.6, 6.8]],
	"g4": [[7.4, 6.6], [7.9, 6.3], [8.95, 6.3], [9.53, 6.45]],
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

func _gap_n(k: String) -> Array:
	for gd in GAPS:
		if gd.key == k: return gd.n
	return [0, 1]

# 2026-12-25: she has begun on the dining room's: the kitchen's wind is up at once, and the two of them tape at the same time
func _mk_busy() -> bool: return mk_at == "g2" and not mk_tape.is_empty() and float(mk_tape.t) >= 0.0 and not _gap("g3").sealed
func _gap(k: String) -> Dictionary:
	for gq in gaps: if gq.key == k: return gq
	return {}

var mk_wind := ""
var mk_ask := false
func _makoto_follow(_dt: float):
	# 2026-12-25（八回目の採点）: she praised Mio's hands through two walls, and went straight on to last year. She says it when she has
	# come through the kitchen past Mio's strip, has done the vent, and they stand together again
	if mk_ask and mode == FREE and mk_tape.is_empty() and mk_say == "" and _gap("g4").sealed and not main.walking("makoto") and _rig("makoto").global_position.distance_to(player.global_position) < 3.4:
		mk_ask = false; talk_with = "makoto"; var qa: Array = B("目張り.貼った.2"); qa.append_array(B("目張り.問い")); _start(qa); return
	if mk_say != "" and mode == FREE: var ks := mk_say; mk_say = ""; _makoto_seal(ks); return
	if mode != FREE or main.walking("makoto") or mk_tape.has("take"): return
	var k := _next_gap()
	if _mk_busy() and mk_wind != "g3":
		mk_wind = "g3"; var p3: AudioStreamPlayer3D = _gap("g3").player; p3.volume_db = -6.0
		if p3.stream and not p3.playing: p3.play(randf() * 4.0)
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
		mk_at = k; mk_going = ""
		if k in MK_SEALS: _turn_plan("makoto", [float(last[0]) - float(_gap_n(k)[0]), float(last[1]) - float(_gap_n(k)[1])], 0.6)
		else: _turn_plan("makoto", _gap_at(k), 0.6)
		if k in MK_SEALS: mk_say = k)
var mk_say := ""               # hers to say when Mio's hands are free (she got there while Mio was at the front door)

# 2026-12-10（ユーザーが採った「作業の長さを詰める」）: of the five, Mio tapes the living room, the kitchen and the back door; the
# dining room and the vent Makoto tapes herself (真琴「こっちは、私が。」). 第5章 still peels all five: Mio takes off the ones she
# did not put on
const MK_SEALS := ["g2", "g4"]
# 2026-12-23（ユーザー「作業前からテープが貼られている。アクションもできない」）: the strip came up on the boards by itself 1.8 s after her
# line, before Mio was round the corner. Now she waits with the roll in her hand until Mio can see her (or has gone on past),
# and lays it: the left hand draws the strip along the slit
# 2026-12-25（ユーザー、試作360 #14「真琴が貼る時の動き、点検して。変。」）: she stood where the walk ended, 1.6 m off and side-on (the turn to
# the wall was worked out and thrown away), and her arm was drawn out to the boards from there. Now she goes up to the wall and
# faces it; the candle stays in her right palm; the left hand sets the end down, draws the roll along the slit with her chest
# turning after it, tears it off with a jerk, and goes back along the strip with the flat of the palm
const STAND := {"g2": [1.13, 6.1, 0.745]}   # where she stands the candle while she tapes (plan): the dining table's near corner. Elsewhere it stays in her hand
var mk_tape := {}   # {gq, t, wait, ...}
var mk_hw: Node     # her own strips (handwork.gd: only its drawing of a strip; Mio's hands may be at another gap meanwhile)
var mk_turn: Node      # bend.gd
const MK_T := {"to": 0.8, "draw": 2.0, "tear": 0.45, "press": 1.5, "back": 0.7}
func _makoto_seal(k: String):
	talk_with = "makoto"
	_start(B("目張り.真琴が貼る.%s" % k))
	for gq in gaps:
		if gq.key == k and not gq.sealed: mk_tape = {"gq": gq, "t": -1.0, "wait": 0.0}

func _mk_tape_tick(dt: float):
	if mk_tape.is_empty(): return
	var gq: Dictionary = mk_tape.gq
	var r := _rig("makoto")
	if (gq.sealed and not mk_tape.has("take")) or r == null:
		if is_instance_valid(mk_hw): mk_hw.other_end()
		mk_tape = {}; return
	var nn := Vector3(gq.n[0], 0.0, gq.n[1])
	if mk_tape.has("take"):   # done: round to the table, and the candle back in her hand
		if main.walking("makoto"): return
		if not mk_tape.take:
			mk_tape.take = true; _candle_put(Vector3.INF)
		if candle_k <= 0.0: mk_tape = {}
		return
	if float(mk_tape.t) < 0.0 and STAND.has(gq.key) and not mk_tape.get("stood", false):   # the candle on the table first: it is behind her
		if mode != FREE or main.walking("makoto"): return
		var sp := gp(STAND[gq.key][0], STAND[gq.key][1], STAND[gq.key][2])
		if not mk_tape.has("faced"): mk_tape.faced = true; main.turn_person("makoto", atan2(sp.x - r.global_position.x, sp.z - r.global_position.z)); return
		main.phones(false, ["makoto"]); _candle_put(sp); mk_tape.stood = true; return
	if float(mk_tape.t) < 0.0 and mk_tape.get("stood", false) and candle_k < 1.0: return
	if float(mk_tape.t) < 0.0:
		# her line was said to Mio: back to the wall first
		if mode != FREE or main.walking("makoto"): return
		var yw := atan2(-nn.x, -nn.z); var od := wrapf(yw - r.global_rotation.y, -PI, PI)
		if absf(od) > 0.12:
			if absf(od) > main.TURN_MIN: main.turn_person("makoto", yw)
			else: r.global_transform = Transform3D(Basis(Vector3.UP, r.global_rotation.y + od * minf(1.0, dt * 4.0)), r.global_position)
			return
		mk_tape.wait += dt
		var cam: Camera3D = player.get_node("Head/Camera")
		var d := cam.global_position.distance_to(gq.at)
		var sees: bool = d < 4.2 and cam.is_position_in_frustum(gq.at) and not _wall_between(cam.global_position, (gq.at as Vector3) + nn * 0.25)
		if not ((sees and float(mk_tape.wait) > 1.0) or float(mk_tape.wait) > 14.0 or (d > 4.8 and float(mk_tape.wait) > 3.0)): return
		mk_tape.t = 0.0
		if mk_hw == null: mk_hw = preload("res://scripts/handwork.gd").new(); add_child(mk_hw); mk_hw.setup(self)
		var s: Dictionary = mk_hw.find_slit(main.S.env_node, gq.at, nn)
		mk_hw._frame(s, nn)
		# the whole slit, from its right end: as many strips as her arm's reach asks for, a step to the left between them (one strip
		# before her left a metre of the light still showing)
		var lf := Vector3.UP.cross(-nn)                                       # her left, as she faces the wall
		var c: float = (r.global_position - mk_hw.o).dot(mk_hw.ud); var sg: float = signf(lf.dot(mk_hw.ud))
		var n_p := maxi(1, int(ceil((mk_hw.L - 0.06) / 0.80))); var span: float = mk_hw.L / n_p
		var parts := []
		for i in n_p:
			var p_a: float = i * span - (0.03 if i > 0 else 0.0); var p_b: float = (i + 1) * span
			parts.append([p_a, p_b] if sg > 0.0 else [mk_hw.L - p_a, mk_hw.L - p_b])
		mk_tape.parts = parts; mk_tape.pi = 0; mk_tape.sg = sg; mk_tape.lf = lf; mk_tape.c0 = c; mk_tape.y0 = r.global_position; mk_tape.done = []
		mk_tape.a = parts[0][0]; mk_tape.b = parts[0][1]
		var roll := MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = 0.046; cy.bottom_radius = 0.046; cy.height = 0.048
		roll.mesh = cy; roll.material_override = mk_hw.tape_mat(); roll.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; add_child(roll); mk_tape.roll = roll
		# a little of the candle on her hand, on her alone: it was the wall's own blue, and what it held could not be told
		var hl2 := OmniLight3D.new(); hl2.light_color = Color(1.0, 0.82, 0.62); hl2.omni_range = 0.50; hl2.light_energy = 0.07; hl2.shadow_enabled = false; hl2.light_specular = 0.0; hl2.light_cull_mask = 1 << 11; hl2.light_volumetric_fog_energy = 0.0; add_child(hl2); mk_tape.hl2 = hl2; roll.tree_exiting.connect(hl2.queue_free)
		for gi in (main.S.makoto_node as Node).find_children("*", "GeometryInstance3D", true, false): (gi as GeometryInstance3D).layers |= 1 << 11
		mk_tape.strip = null; mk_tape.snd = 0.0
		if mk_turn == null:
			mk_turn = load("res://scripts/bend.gd").new(); var sk: Skeleton3D = main.S.makoto_node.find_children("*", "Skeleton3D", true, false)[0]
			sk.add_child(mk_turn)
			if not candle_hands.is_empty(): sk.move_child(mk_turn, (candle_hands[0] as Node).get_index())
		print("STORY makoto tape %s L=%.2f a=%.2f b=%.2f off=%.2f" % [gq.key, mk_hw.L, mk_tape.a, mk_tape.b, absf((r.global_position - mk_hw.o).dot(nn))])
		mk_tape.go = true; mk_hw.other_begin(); mk_hw.lit = true
	if mk_tape.get("go", false):   # to where this strip is laid from
		mk_hw.t += dt; mk_hw.other_tick(dt, "roll")   # (what she has not come to yet goes on shining)
		if not mk_tape.get("sent", false):
			mk_tape.sent = true
			var want: float = (float(mk_tape.a) + float(mk_tape.b)) * 0.5 - float(mk_tape.sg) * 0.12
			var dv: Vector3 = mk_hw.ud * (want - (r.global_position - mk_hw.o).dot(mk_hw.ud)); dv.y = 0.0
			if dv.length() > 0.14:
				var q3: Vector3 = r.global_position + dv
				main.walk_to("makoto", [[q3.x + 4.8, q3.z + 6.3, 0.0]], Callable(), atan2(-nn.x, -nn.z))
				return
		if main.walking("makoto"): return
		mk_tape.go = false; mk_tape.sent = false
	mk_tape.t += dt; mk_hw.t += dt; mk_hw.other_tick(dt, "pull" if float(mk_tape.t) < 3.25 else "press")
	var t: float = mk_tape.t
	var t1: float = MK_T.to; var t2: float = t1 + MK_T.draw; var t3: float = t2 + MK_T.tear; var t4: float = t3 + MK_T.press; var t5: float = t4 + MK_T.back
	var a: float = mk_tape.a; var b: float = mk_tape.b
	var u: float; var off := 0.055; var w := 1.0
	if t < t1: u = a; w = smoothstep(0.0, 1.0, t / t1); off = lerpf(0.16, 0.055, smoothstep(0.5, 1.0, t / t1))
	elif t < t2: u = lerpf(a, b, smoothstep(0.0, 1.0, (t - t1) / (t2 - t1)))
	elif t < t3: u = b; off = 0.055 + 0.09 * smoothstep(0.35, 0.6, (t - t2) / (t3 - t2))          # the jerk that tears it
	elif t < t4: u = lerpf(b, a, smoothstep(0.12, 0.95, (t - t3) / (t4 - t3))); off = lerpf(0.145, 0.028, smoothstep(0.0, 0.14, (t - t3) / (t4 - t3)))
	else: u = a; w = 1.0 - smoothstep(0.0, 1.0, (t - t4) / (t5 - t4)); off = 0.06
	var p: Vector3 = mk_hw.P(u, 0.0)
	mk_tape.k = w
	mk_tape.hold = mk_hw.P(a - float(mk_tape.sg) * 0.012, 0.0) + nn * 0.03 - Vector3.UP * 0.035   # her right hand, on the end
	mk_tape.hk = smoothstep(t1 * 0.4, t1, t) * (1.0 - smoothstep(t3 + 0.1, t3 + 0.6, t))
	if t >= t2 and t < t3: mk_tape.hold = (mk_tape.hold as Vector3).lerp(mk_hw.P(b - float(mk_tape.sg) * 0.09, 0.0) + nn * 0.03 - Vector3.UP * 0.035, smoothstep(0.0, 0.5, (t - t2) / (t3 - t2)))   # over to where it is torn
	mk_tape.flat = t > t3                                                     # the palm on the strip; before it the hand is round the roll
	mk_tape.hand = p + nn * off - Vector3.UP * (0.035 if t > t3 else 0.012) + (mk_tape.lf as Vector3) * 0.01
	# her chest goes after her hand
	var q := clampf((u - (r.global_position - mk_hw.o).dot(mk_hw.ud)) * float(mk_tape.sg), -0.3, 0.6)
	mk_turn.yaw = move_toward(mk_turn.yaw, 0.55 * q * w, dt * 0.8); mk_turn.side = move_toward(mk_turn.side, 0.12 * q * w, dt * 0.25)
	var roll2: Node3D = mk_tape.roll
	roll2.global_transform = Transform3D(Basis(mk_hw.ud, nn, mk_hw.ud.cross(nn)) * Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, u / 0.046), p + nn * (off - 0.005))
	(mk_tape.hl2 as Node3D).global_position = (mk_tape.hand as Vector3) + nn * 0.16 - Vector3.UP * 0.02
	roll2.visible = t > t1 * 0.35 and t < t3 + 0.12
	if t >= t1 and mk_tape.strip == null:
		mk_tape.strip = mk_hw._new_strip(a, 0.0); mk_hw.strips.append(mk_tape.strip); Sound.one(self, "ch3_tape", -4.0, p)
	if mk_tape.strip != null and t < t3:
		var st0: Dictionary = mk_tape.strip; st0.u1 = u; mk_hw.cur = st0; mk_hw._ribbon(st0)
		if t < t2:
			mk_tape.snd += dt
			if float(mk_tape.snd) > 0.30: mk_tape.snd = 0.0; mk_hw._pitch(Sound.one(self, "ch3_tape", -10.0, p), 0.93, 1.1)
	elif mk_tape.strip != null and not (mk_tape.strip as Dictionary).has("live"):
		var s2: Dictionary = mk_tape.strip; var pr: PackedFloat32Array = s2.press
		if pr.is_empty(): pr.resize(maxi(2, int(ceil(mk_hw._len(s2) / 0.025))) + 1); pr.fill(0.0); Sound.one(self, "tape_rip", -10.0, p)
		for i in pr.size():
			if (float(i) / (pr.size() - 1)) * absf(b - a) >= absf(u - a) - 0.03 and t > t3 + 0.2: pr[i] = 1.0
		if t >= t4: pr.fill(1.0); mk_hw.cur = null
		s2.press = pr; mk_hw._ribbon(s2)
		(gq.player as AudioStreamPlayer3D).volume_db = lerpf(-6.0, -40.0, (float(mk_tape.pi) + clampf((t - t3) / (t4 - t3), 0.0, 1.0)) / (mk_tape.parts as Array).size())
	if t > t5 and int(mk_tape.pi) + 1 < (mk_tape.parts as Array).size():
		mk_tape.pi += 1; mk_tape.a = mk_tape.parts[mk_tape.pi][0]; mk_tape.b = mk_tape.parts[mk_tape.pi][1]; mk_tape.t = 0.0; mk_tape.strip = null; mk_tape.k = 0.0
		mk_turn.yaw = 0.0; mk_turn.side = 0.0; (mk_tape.roll as Node3D).visible = false; mk_tape.go = true
		return
	if t > t5:
		(mk_tape.roll as Node).queue_free(); SEAL_STRIPS[String(gq.key)] = mk_hw.record(); mk_hw.other_end()   # (hers too are peeled as she laid them)
		if mk_tape.get("stood", false):
			mk_tape = {"gq": gq, "take": false, "t": 0.0}
			# 2026-12-29（ユーザー、版381「真琴がめりこんでる」）: an arm's reach from the boards, she turned where she stood and her elbow and her
			# back went into the wall. A step out into the room first, then round to the table
			var cp := gp(STAND[gq.key][0], STAND[gq.key][1], 0.0); var so := r.global_position + nn * maxf(0.0, 0.66 - absf((r.global_position - mk_hw.o).dot(nn)))
			main.walk_to("makoto", [[so.x + 4.8, so.z + 6.3, 0.0]], func(): pass, atan2(cp.x - so.x, cp.z - so.z))
		else: mk_tape = {}
		mk_turn.yaw = 0.0; mk_turn.side = 0.0
		_seal(gq, true); (gq.tape as Node3D).visible = false; sealed_n += 1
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
		if gq.sealed or wind_dim.has(gq.key): continue
		if gq.key == k:
			p.volume_db = -6.0
			if p.stream and not p.playing: p.play(randf() * 4.0)
		else:
			# 2026-12-25 夜（採点6回目）: the others are not silent. The whole house whistles at half past twelve, and each one she
			# shuts is one voice less; until then only the next one was heard, and shutting it brought the next one on
			p.volume_db = -23.0
			if p.stream and not p.playing: p.play(randf() * 4.0)

# ---------------------------------------------------------------- 手の仕事：0時半の目張り（2026-12-25 作り直し、handwork.gd）
# 試作282・297・311・321・333・360 と直してきた遊び（一定の速さで伸びる帯、短い帯の重ね貼り、速く引くとしわ）はやめた。
# ユーザー（360 #15）「シワのことだけいうのも変。塞げているかどうかの話になるはず」：いまは、ふさげたかどうかだけ。
# 三か所は同じ手つきで、少しずつ違う：居間（真琴のろうそくのそばで覚える）、台所（一人で、耳とランタンだけで）、勝手口（縦に長く、
# 腕の長さが足りないので継ぐ）。最後の玄関の下は、同じ手つきなのに付かない。
var trace := {}                # the gap she is at ({} when her hands are free)
var hw: Node
func _hand_work() -> Node:
	if not is_instance_valid(hw):
		hw = preload("res://scripts/handwork.gd").new(); hw.name = "handwork"; add_child(hw); hw.setup(self); hw.hint_cb = _hw_hint
	hw.auto = demo_on; hw.lit = true
	return hw

func _slit_of(gq: Dictionary) -> Array:
	var n := Vector3(float(gq.n[0]), 0.0, float(gq.n[1])).normalized()
	# the back door's edge is the corner between the leaf (x 9.98) and the frame that stands 5 cm out before it: the tape goes across it
	if gq.key == "g5": n = Vector3(-1.0, 0.0, -1.0).normalized()
	return [{"s0": gp(9.962, 5.320, 0.06), "s1": gp(9.962, 5.320, 1.975), "h": 0.014, "corner": 0.024} if gq.key == "g5" else preload("res://scripts/handwork.gd").find_slit(main.S.env_node, gq.at, n), n]

# 2026-12-25: a slit no one has shut shows its light all the while, so that she sees where to go next, and what she left
func _lights_tick(dt: float):
	gen_far_db = (-15.0 if player.global_position.y < 1.5 else -25.0) + 1.1 * mini(sealed_n, 5) + (2.5 if sealed_n >= 5 else 0.0)
	for gq in gaps:
		if gq.sealed:
			if gq.has("hl"): gq.hl.other_end(); (gq.hl as Node).queue_free(); gq.erase("hl")
			if gq.key == "g5" and g5_l: g5_l.light_energy = move_toward(g5_l.light_energy, 0.0, dt * 0.8)
			continue
		if player.global_position.distance_to(gq.at) > 10.0: continue
		if not gq.has("hl"):
			var hl: Node = preload("res://scripts/handwork.gd").new(); add_child(hl); hl.setup(self)
			var sn := _slit_of(gq); hl._frame(sn[0], sn[1]); hl.other_begin(); gq["hl"] = hl; return   # (one a frame)
		var busy: bool = not trace.is_empty() and trace.gq == gq or not mk_tape.is_empty() and mk_tape.gq == gq and float(mk_tape.t) >= 0.0
		if busy: gq.hl.other_show(false); continue
		gq.hl.strips = gq.get("half", []); gq.hl.t += dt; gq.hl.other_tick(dt, "roll")
		if gq.key == "g5" and not "--nog5lit" in OS.get_cmdline_user_args(): _g5_lit(gq, dt)

# 2027-01-01（遊んだ記録 7「勝手口の縦の目張りの隙間が分かりにくい」）: the back door's gap is a thread of light in a corner. When it is the one to
# shut, the storm's light comes in through it over the leaf and the frame, and moves with the gusts
var g5_l: OmniLight3D
func _g5_lit(gq: Dictionary, _dt: float):
	if g5_l == null:
		g5_l = OmniLight3D.new(); g5_l.light_color = Color(0.74, 0.86, 1.0); g5_l.omni_range = 1.25; g5_l.omni_attenuation = 1.1; g5_l.shadow_enabled = false; g5_l.light_specular = 0.0
		g5_l.light_volumetric_fog_energy = 0.0; g5_l.light_energy = 0.0; add_child(g5_l)
	var want := (0.42 + 0.20 * sin(t_now * 1.7) + 0.06 * sin(t_now * 7.3)) if stage == "seal" and _next_gap() == "g5" else 0.0
	g5_l.light_energy = lerpf(g5_l.light_energy, want, 0.12); g5_l.global_position = (gq.at as Vector3) + Vector3(-0.30, 0.15 + 0.35 * sin(t_now * 0.9), 0.06)

func _trace_start(gq: Dictionary):
	if not trace.is_empty(): return
	var sn := _slit_of(gq); var s: Dictionary = sn[0]; var n: Vector3 = sn[1]
	trace = {"gq": gq}; note_lb.text = ""
	_hand_work().quit_cb = func(): trace = {}; note_lb.text = ""; gq["half"] = hw.strips   # (she stood back: what holds stays on)
	_hand_work().expo = {"g1": 0.45, "g3": 0.42, "g5": 0.55}.get(gq.key, 1.0)
	hw.flame_u = 0.16 if gq.key == "g1" and mk_at == "g1" else 9.0
	hw.flap = gq.key == "g3" and not hw.flap_done; hw.flapped = false   # (the one she does alone: the wind has it off once under her hand)
	hw.begin_lay(gq, s, n, {"g1": 0.04, "g3": 0.0, "g5": 0.07}.get(gq.key, 0.30), _trace_end, false, gq.get("half", []))
	if gq.key == "g1" and mk_at == "g1":   # a step in to the wall by the slit's near end: from where she waits her arm is 14 cm short of it
		var bp: Vector3 = hw.P(-0.12, 0.0, 0.40)
		main.walk_to("makoto", [[bp.x + 4.8, bp.z + 6.3, 0.0]], Callable(), PI - 0.15)
	print("STORY slit %s len=%.2f h=%.3f y=%.2f" % [gq.key, hw.L, hw.h, (s.s0 as Vector3).y])

# check only: --hwtest=g1|g3|g5|front: her hands at that gap at once
var hw_tested := false
func _hw_test():
	hw_tested = true
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--hwtest="): continue
		var k := a.substr(9)
		if k.begins_with("mk"):   # Makoto's own (mk2, mk4), Mio two metres behind her
			var gk := "g" + k.substr(2); var w: Array = MK_WAY[gk]; var at: Array = w[w.size() - 1]; var gn := _gap_n(gk)
			_clear_page(); cur = {}; script_q = []; mode = FREE; stage = "seal"; candle.visible = true; _candle_put(Vector3.INF, true)
			for gq0 in gaps: if int(String(gq0.key).substr(1)) < int(k.substr(2)): gq0.sealed = true
			_put("makoto", at, _face(at, [float(at[0]) - float(gn[0]), float(at[1]) - float(gn[1])]))
			player.global_position = gp(float(at[0]) + float(gn[0]) * 1.5, float(at[1]) - 0.5, 0.0); mk_at = gk; _makoto_seal(gk); return
		var q: Array = {"g1": [2.6, 0.75], "g3": [7.4, 7.15], "g5": [9.35, 5.2], "front": [5.0, 1.0]}[k]
		player.global_position = gp(q[0], q[1], 0.0); _clear_page(); cur = {}; script_q = []; mode = FREE; stage = "seal"
		if k == "front": _front_try_start(); return
		if k in ["g1", "g5"]:   # she stands by with the candle, as in play
			var w1: Array = MK_WAY[k]; var a1: Array = w1[w1.size() - 1]
			candle.visible = true; _candle_put(Vector3.INF, true); _put("makoto", a1, _face(a1, _gap_at(k))); main.phones(false, ["makoto"]); mk_at = k
		for gq in gaps:
			if gq.key == k:
				var to: Vector3 = (gq.at as Vector3) - player.get_node("Head/Camera").global_position
				player.yaw = atan2(-to.x, -to.z); player.pitch = -0.1; _trace_start(gq)

# what the one with the candle says while Mio's hands are at it (she is at the dining room's while Mio does the kitchen's)
var hw_lb := 0.0
func _hw_hint(what: String, where: String):
	if what == "wet": _say_tes(B("目張り.玄関.拭く")[0].text); return
	var alone: bool = trace.get("gq", {}).get("key", "") == "g3" or not ftry.is_empty()   # (or no one there: the front door)
	const PRESS := ["目張り.押さえて", "目張り.押さえて.ひとり"]
	const OPEN := {"": "目張り.まだ", "lo": "目張り.まだ.左", "hi": "目張り.まだ.右"}
	const OPEN_TALL := {"": "目張り.まだ", "lo": "目張り.まだ.下", "hi": "目張り.まだ.上"}   # the back door's gap stands
	var tall: bool = trace.get("gq", {}).get("key", "") == "g5"
	var key: String = PRESS[int(alone)] if what == "press" else ("目張り.まだ.ひとり" if alone else (OPEN_TALL if tall else OPEN)[where])
	var e: Dictionary = B(key)[0]
	if e.get("testimony", false): _say_tes(e.text)
	else:
		if demo3: print("SAY %s：%s" % [e.who, e.text])
		var r = _line_row(e.who, "", SAY_SIZE, "say"); r[1].text = _wrap_row(Tw(e.text))
		get_tree().create_timer(4.0).timeout.connect(func(): if is_instance_valid(r[0]): (r[0] as Node).queue_free())

func _trace_end():
	var gq: Dictionary = trace.gq
	trace = {}; note_lb.text = ""
	gq["strips"] = hw.strips.duplicate()   # (暗箱: anbako.gd takes up the end of these)
	SEAL_STRIPS[String(gq.key)] = hw.record()   # 第5章 peels the very strips she laid here (2026-12-20)
	gq["by_hand"] = true
	_seal_done(gq)

# the front door's foot (試作304 #19「何度かやって、でも貼れないみたいな」): the same hands on wet wood. It falls; she dries the wood with
# her sleeve and lays it again; it holds, and for two seconds the wind stops; then the wet comes through and it lets go
var ftry := {}
func _front_try_start():
	var y_door: float = FRONT_DOOR[1] + 0.06 - 6.3
	var y0 := -0.18 + 0.026   # the door's foot, on the sill: the entrance is 18 cm below the hall (at 0.024 the light came through the middle of a plank)
	var s := {"s0": Vector3(FRONT_DOOR[0] - 4.8 - 0.43, y0, y_door), "s1": Vector3(FRONT_DOOR[0] - 4.8 + 0.43, y0, y_door), "h": 0.018}
	ftry = {"on": true}; note_lb.text = ""
	_front_slit(s.s0, s.s1)
	_hand_work().expo = 1.0; hw.flap = false; hw.flapped = false; hw.flame_u = 9.0; hw.keep_wet = front_tries
	hw.quit_cb = func(): front_tries = hw.keep_wet; ftry = {}; note_lb.text = ""; front_slit.visible = true
	hw.begin_lay({"player": front_wind}, s, Vector3(0, 0, 1), 0.25, _front_try_end, true)

func _front_shut():   # the light under the door goes with what is open
	if ftry.is_empty() or not is_instance_valid(front_slit): return
	front_slit.visible = hw.open_f > 0.02 or not hw.on

var front_tries := 0
func _front_said() -> Array:   # (Makoto's word on it only from beside her: come here first, she is still at a window)
	var near: bool = player.global_position.distance_to(_rig("makoto").global_position) < 4.0
	return B("目張り.玄関").filter(func(l): return near or l.get("testimony", false) or l.get("who", "") != "真琴")
func _front_try_end():
	if is_instance_valid(front_slit): front_slit.visible = true
	ftry = {}; note_lb.text = ""   # (the fallen strips stay on the tiles)
	front_seen = true
	var q: Array = _front_said()
	if sealed_n >= 5: q.append_array(B("目張り.終わり"))
	_start(q)

func _press_seal():
	var gq := _near_gap()
	if gq.is_empty() or not _makoto_near(gq.at): return false
	_trace_start(gq)
	return true

func _seal_done(gq: Dictionary):
	_seal(gq)
	if gq.get("by_hand", false):
		if gq.tape is Node3D: (gq.tape as Node3D).visible = false   # her own strips are there; the neat one _seal lays is hidden
		wind_dim.erase(gq.key); (gq.player as AudioStreamPlayer3D).stop()   # it stopped under her hand
	sealed_n += 1; mio_n += 1
	talk_with = "makoto"
	var q: Array = []
	if gq.key == "g5": q.append_array(B("目張り.勝手口"))
	elif mio_n == 1: q.append_array(B("目張り.貼った.1"))
	if mio_n == 2: mk_ask = true   # (she is at the dining room's: the kitchen is left to its quiet)
	if sealed_n >= 5: q.append_array(B("目張り.五つ"))
	if not q.is_empty(): _start(q)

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
		if k == "blanket" and has_blanket or String(k).begins_with("m_") and not _item_open(k): continue
		var to: Vector3 = (it.pos as Vector3) - cam.global_position
		var reach := 3.2 if k == "window" else 1.9
		if not _aim_ok(to, reach, 22.0): continue   # 試作281: 16° was narrow (story.gd _aim_ok)
		var a := (-cam.global_basis.z).angle_to(to)
		if a < ba: ba = a; best = k
	return best

# the things of 版381 #21: not through a wall or a shut door; not the genkan's once she has the blanket (「座る」 is there); none downstairs while
# the dark-box is on (the tape turned back, the screen in her hands, the rooms dark: E is for those)
func _item_open(k: String) -> bool:
	var p: Vector3 = up_items[k].pos; var eye: Vector3 = (player.get_node("Head/Camera") as Node3D).global_position
	if k in ["m_boots", "m_gloves"] and has_blanket: return false
	if p.y < 2.0 and anb and (anb.flap or anb.held or anb.is_dark()): return false
	if not main.own_side(k, eye, p): return false
	return not _wall_between(eye, p + (eye - p).normalized() * 0.45)   # (the last 45 cm may be the thing's own box)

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

# 2026-12-26（ユーザーの指示文「暗箱」、1回目は居間だけ）: no one asks for it and nothing tells of it (anbako.gd). --noanbako: without it
var anb: Node3D; var anb_fresh := false
func _up_tick(_dt: float):
	if anb == null and not "--noanbako" in OS.get_cmdline_user_args(): anb = preload("res://scripts/anbako.gd").new(); add_child(anb); anb.setup(self)
	if anb and not anb_fresh: anb_fresh = true; anb.fresh()
	if anb: anb.tick(_dt)
	if not trace.is_empty(): hw.tick(_dt); note_lb.text = hw.note() if hw.on else ""; return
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
	if who == "taiga" and k == "m_cal":   # (the calendar hangs beside his door: whichever she looks straight at)
		var ec: Camera3D = player.get_node("Head/Camera")
		if (-ec.global_basis.z).angle_to((up_items[k].pos as Vector3) - ec.global_position) < deg_to_rad(11.0): who = ""
	if who != "" and k != "blanket": look_at_k = ""; one_k = who; note_lb.text = T("［%s］" % ONE_NAME[who]); return
	one_k = ""
	if anb and k == "" and anb.note() != "": note_lb.text = T(anb.note()); return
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
	if anb and look_at_k == "" and one_k == "" and anb.press(): note_lb.text = ""; return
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
	if is_instance_valid(hw) and hw.on and hw.phase == "sealed" and not trace.is_empty(): tes_t = maxf(tes_t, tes_text.length() / 20.0 + hold)   # (it is quiet now: "still whistling" goes)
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
					# (2026-12-26: 0.7 s later was too late: she bent down with the flame still at her chest, and her face went into it)
					_candle_put(gp(5.04, 2.34, 0.005))
					get_tree().create_timer(0.85).timeout.connect(func(): Sound.one(self, "tripod_bump", -26.0, gp(5.04, 2.34, 0.0)); _line_face("makoto", candle, Color(1.0, 0.68, 0.36), 1.3, 3.0)), _face([4.7, 2.27], SIT_AT))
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
			"nap": _nap()
			"dim": _shade(); create_tween().tween_property(doze_rect, "color:a", 1.0, 2.0).set_trans(Tween.TRANS_SINE)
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
		# 2026-12-25（ユーザー、試作360 #18）: the old machine-made one still came 1.5 s after it, from the caption that is not shown (story.gd
		# NOTE_SFX): said here to be played already. Both are longer and louder now (sound/cut_moan.py), at the cellar door
		if n.contains("うめき"):
			Sound.one(self, "ch3_moan1" if n.contains("地下から") else "ch3_moan2", 2.0, gp(5.5, 4.6, -0.6)); Sound.last_at["ch3_moan1"] = Time.get_ticks_msec(); _hear("cellar")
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
	if cel_i < cel_segs.size() and _cellar_seen(): note_lb.text = T(String(cel_segs[cel_i][0]))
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
	note_lb.text = T(String(D.lines("二時.鍵")[0])) if _looking_at(gp(FRONT_DOOR[0], FRONT_DOOR[1], FRONT_DOOR[2]), 2.3, 25.0) or _panel_ok(gp(FRONT_DOOR[0], FRONT_DOOR[1], FRONT_DOOR[2]), 0.42, 0.9, 1.9, 14.0) else ""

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

func _cellar_seen() -> bool:
	if "--oldpanel" in OS.get_cmdline_user_args(): return _looking_at(_cellar_at(), 1.7, 30.0)
	if _looking_at(_cellar_at(), 1.7, 30.0): return true
	# on the stair her eyes are over the door's head: looking straight before her she has its lintel. Down on the stair, turned to it, near it, is enough
	var c := _cellar_at(); var p: Vector3 = player.global_position
	return p.y < -0.6 and p.z - c.z < 1.5 and p.z > c.z and absf(p.x - c.x) < 0.7 and absf(wrapf(player.yaw, -PI, PI)) < deg_to_rad(28.0) and player.pitch < 0.3

# from up the stair she goes the last steps down to it (her knuckles are where her eye is: from there they knocked on air)
func _to_cellar():
	var c := _cellar_at(); var p: Vector3 = player.global_position
	if demo_on or p.z - c.z < 1.0: return
	var to_z := c.z + 0.62; var sec := clampf((p.z - to_z) / 1.1, 0.35, 0.9)
	var y0 := rad_to_deg(player.yaw); var y1 := y0 + wrapf(0.0 - y0, -180.0, 180.0)
	player.auto_path = [[0.0, p.x, p.z, y0, rad_to_deg(player.pitch)], [sec, c.x, to_z, y1, -24.0]]; player.auto_t = 0.0
	get_tree().create_timer(sec + 0.1).timeout.connect(func(): player.auto_path = [])

func _press_cellar():
	if cel_i >= cel_segs.size() or not _cellar_seen(): return
	note_lb.text = ""
	var q: Array = (cel_segs[cel_i][1] as Array).duplicate(true)
	cel_i += 1
	if cel_i == cel_segs.size():
		q.append({"do": "to_hall"}); q.append({"do": "kiryu_look"})
		q.append_array(B("扉の番.二時"))
	print("STORY ch3 cellar %d t=%.1f" % [cel_i, t_now])
	_to_cellar()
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
	if not ch.is_empty(): for i in (ch[0].choose as Array).size(): if i < 4 or has_flag("anbako_answer"): ask_left.append(i)   # (the fifth: 暗箱, only of one she had an answer from)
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
	ask_q = _only_if(((ch.then as Array)[idx] as Array).duplicate(true))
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
	for k in 5: set_flag("asked1_%d" % k, null)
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
		"ask":
			if 4 in ask_left: ask_sel = ask_left.find(4)   # (a run with --anb asks of the light first)
			_ask()
		"rule": if "--ch3rule" in OS.get_cmdline_user_args(): _ask()
		_: _door_to(a)

# ---------------------------------------------------------------- 三時 (2026-11-20 13時35分 ③): she dozes; the back door slams
# ---------------------------------------------------------------- 三時 (2026-12-05 2階の案): once up to Makoto's room
const MK_BED3 := [8.9, 0.72]          # rooms2.py bed3 (Makoto's room, the east end upstairs)
const MK_PHONE3 := [9.58, 1.58, 0.63] # on bed3's nightstand (rooms2.py bed3_table, 9.62, 1.62), z above F2
var mk_glow: OmniLight3D
var up3_said := false
func _up3_start():
	stage = "up3"; t_stage = 0.0; note_lb.text = ""   # (［扉］, the last thing she looked at on her watch, went upstairs with her)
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
	if not ("--r4old" in OS.get_cmdline_user_args()):
		var sk: Skeleton3D = _rig("makoto").find_children("*", "Skeleton3D", true, false)[0]
		if sk:
			var G := func(n: String) -> Vector3: return sk.global_transform * sk.get_bone_global_pose(sk.find_bone(n)).origin
			var hd: Vector3 = G.call("head"); var mi1: Vector3 = G.call("middle_01_r"); var ha: Vector3 = G.call("hand_r")
			var al := (mi1 - ha).normalized(); var at := mi1 + al * 0.075 - Vector3.UP * 0.034
			# under her fingers, its face up: the hand is dark on the lit glass
			var up := (Vector3.UP + (hd - at).normalized() * 0.0).normalized(); var lg := (al - up * al.dot(up)).normalized()
			ph.global_transform = Transform3D(Basis(up.cross(lg), up, lg), at); var zz := up
			print("R4 head plan(%.2f,%.2f,%.2f) hand plan(%.2f,%.2f,%.2f)" % [hd.x + 4.8, hd.z + 6.3, hd.y - gp(0, 0, F2).y, ha.x + 4.8, ha.z + 6.3, ha.y - gp(0, 0, F2).y])
			mk_glow.light_energy = _arg_f("--h3lit=", 0.55); mk_glow.omni_range = 0.8; mk_glow.shadow_enabled = true; mk_glow.global_position = at + zz * 0.022 + al * 0.13
			# the glass lights the pillow, not the back of the hand on it: her fingers are cut out against it
			for m6 in sk.find_children("*", "MeshInstance3D", true, false): (m6 as MeshInstance3D).layers = 1 << 11
			mk_glow.light_cull_mask = 0xFFFFFFFF & ~(1 << 11)
			# 2027-01-02 (review of the newest main: her head was lost behind the blanket): the lantern on the nightstand finds her sleeve, so that her
			# black hair stands out from it as one comes in
			for m7 in sk.find_children("*", "MeshInstance3D", true, false):   # (her clothes only: on her hair as well, it was all one blue)
				if not String(m7.name).ends_with("_head"): (m7 as MeshInstance3D).layers |= 1 << 6
			var lw := OmniLight3D.new(); lw.light_color = Color(1.0, 0.80, 0.58); lw.light_energy = _arg_f("--sll=", 1.2); lw.omni_range = 1.3; lw.light_specular = 0.0
			lw.shadow_enabled = false; lw.light_cull_mask = 1 << 6; lw.light_volumetric_fog_energy = 0.0; lw.set_meta("own_shadow", true); main.add_child(lw); lw.global_position = gp(9.30, 1.65, F2 + 1.25)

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
		if not ("--r4old" in OS.get_cmdline_user_args()):
			# 4回目の手1: she fell asleep with it in her hand. Turned to the room; what shows at the blanket's mouth is the hand on the pillow, the phone in it, and what its light finds of her cheek and hair
			var sw := func(n: String) -> String: return n.substr(0, n.length() - 1) + ("r" if n.ends_with("l") else "l")
			var lm := []
			for l in MK_LIMBS: lm.append([sw.call(l[0]), sw.call(l[1]), Vector3(-l[2].x, l[2].y, l[2].z)])
			lm[2] = ["upperarm_r", "lowerarm_r", Vector3(-0.05, -0.10, 0.99)]; lm[3] = ["lowerarm_r", "hand_r", Vector3(0.10, 0.98, 0.15)]   # the upper arm out before her, the forearm up along the pillow
			fps_s.lie_as(sk, rig, gp(9.04, 0.66, F2 + 0.64 - _arg_f("--mkdrop=", 0.06)), PI / 2.0, -MK_ROLL, MK_SPINE, lm, fps_s.LIE_TRUNK, [["thigh_l", "calf_l"], ["thigh_r", "calf_r"], ["calf_r", "foot_r"], ["calf_l", "foot_l"]])
			# 2027-01-02（人物の体の一覧 21）: her head had been let down to the mattress with the pillow under it (the neck broken back 80 degrees), her hip
			# stood off the bed, her sleeves were torn at the shoulders (blender/mend_arm.py), her eyes were open: handfix.gd sleep()
			var hf = load("res://scripts/handfix.gd").new(); var mt := gp(0, 0, F2 + MK_MAT[4]).y
			hf.sleep(sk, rig, gp(_arg_f("--slx=", 9.46), _arg_f("--sly=", 1.06), F2 + MK_MAT[4] + _arg_f("--slh=", 0.07)), mt + 0.108, mt); hf.free()
			if main.faces.has("makoto") and main.faces.makoto.tex.has("closed"):
				var mf: Dictionary = main.faces.makoto; mf.held = "closed"
				for q: MeshInstance3D in rig.find_children("*_head", "MeshInstance3D", true, false):   # (the head she wears by now has a material of its own, not the one main.gd blinks)
					for si in q.mesh.get_surface_count():
						var d := q.get_active_material(si) as StandardMaterial3D
						if d and String(d.resource_name).ends_with("_face"): d = d.duplicate(); d.albedo_texture = mf.tex.closed; d.next_pass = null; q.set_surface_override_material(si, d)   # (the drawn lines are an open eye's)
			for f in ["index", "middle", "pinky"]:
				var a1: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone(f + "_01_r")).origin; var a3: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone(f + "_03_r")).origin
				print("R4 finger %s knuckle y=%.3f end y=%.3f len %.3f, plan %.2f,%.2f" % [f, a1.y, a3.y, a1.distance_to(a3), a3.x + 4.8, a3.z + 6.3])
		else: fps_s.lie_as(sk, rig, gp(9.04, 0.80, F2 + 0.64), PI / 2.0, MK_ROLL, MK_SPINE, MK_LIMBS, fps_s.LIE_TRUNK, fps_s.LIE_REST)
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
	["thigh_r", "calf_r", Vector3(0.0, -0.87, 0.49)], ["calf_r", "foot_r", Vector3(0.0, -0.97, -0.24)],
	["thigh_l", "calf_l", Vector3(0.05, -0.83, 0.56)], ["calf_l", "foot_l", Vector3(0.0, -0.95, -0.30)],
	["foot_r", "ball_r", Vector3(0.0, -0.75, 0.66)], ["foot_l", "ball_l", Vector3(0.0, -0.75, 0.66)]]
const MK_LAYER := 1 << 18   # the light on her alone (on the wall by the bed it was a round glow from nothing)
const MK_MAT := [7.96, 0.30, 9.84, 1.14, 0.64]   # rooms2.py bed(): bed3's mattress, plan x0 y0 x1 y1 and its top over F2

# the blanket over her: a sheet on a grid over the mattress, at each point as high as her body under it (her bones as
# capsules, fps.gd FLESH their thickness) plus the cloth, eased so it falls between her and the mattress as cloth does;
# past the mattress's long sides it hangs down. It starts at her shoulders: her head is out on the pillow
func _mk_cover(sk: Skeleton3D, mat: Material):
	if sk.has_method("force_update_all_bone_transforms"): sk.force_update_all_bone_transforms()
	var FL: Dictionary = load("res://scripts/fps.gd").FLESH
	var segs := [["pelvis", "spine_02"], ["spine_02", "spine_03"], ["spine_03", "neck_01"], ["thigh_l", "calf_l"], ["calf_l", "foot_l"],
		["thigh_r", "calf_r"], ["calf_r", "foot_r"], ["foot_l", "ball_l"], ["foot_r", "ball_r"], ["upperarm_l", "lowerarm_l"], ["lowerarm_l", "hand_l"], ["upperarm_r", "lowerarm_r"], ["pelvis", "thigh_l"], ["pelvis", "thigh_r"]]
	var caps := []
	for sg in segs:
		var i0 := sk.find_bone(sg[0]); var i1 := sk.find_bone(sg[1])
		if i0 < 0 or i1 < 0: continue
		var r := maxf(float(FL.get(sg[0], 0.06)), 0.05) * (_arg_f("--mkr=", 1.12) if sg[0] in ["pelvis", "thigh_l", "thigh_r"] else 1.15)
		if String(sg[0]).begins_with("calf"): r = 0.115   # (her trousers' wide hems: they came through the wool as a dark slit)
		caps.append([sk.global_transform * sk.get_bone_global_pose(i0).origin, sk.global_transform * sk.get_bone_global_pose(i1).origin, r])
	var sh: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("neck_01")).origin
	var top := F2 + MK_MAT[4]
	var y_top: float = gp(0, 0, top).y
	var x0: float = MK_MAT[0] - 0.02; var x1: float = minf(MK_MAT[2] + 0.02, _plan_x(sh) - 0.09); if not ("--r4old" in OS.get_cmdline_user_args()): x1 = _plan_x(sh) + _arg_f("--h3up=", -0.28); segs.append(["neck_01", "head"])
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
			row.append(maxf(h + 0.02, lerpf(0.12, 0.045 + 0.088 * exp(-(pow(px - 8.60, 2.0) + pow(pyy - 1.0, 2.0)) / 0.085), smoothstep(8.30, 8.55, px))))   # (and over the bed's own blanket, bunched at the foot, and the open book on the mattress)
			rrow.append(h + 0.02 if h > 0.0 else 0.015)
		H.append(row); R.append(rrow)
	# cloth: it does not follow every hollow. From each high point it falls away at a slope, as cloth over a body does (a
	# tent, not a skin: 試作338 the max-only easing kept every bone's ridge, the upper arm a peak); then eased, and never
	# lower than the body under it
	var du_m: float = (x1 - x0) / NU; var dv_m: float = (MK_MAT[3] - MK_MAT[1] + 2.0 * hang) / NV
	var SL := _arg_f("--mkslope=", 1.15); var RU := 7   # 2026-12-27: 0.55 made one flat-topped box of her and the bed; steeper, the wool lies in at her waist and behind her knees
	var RV := int(ceil(RU * du_m / dv_m))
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
	for it in 2:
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
	# the shape the wool shows, a sleeper's: foot, knee drawn up, hip, waist, shoulder, one ridge from one to the next, each as high and as wide as it
	# is on a woman lying on her side (the capsules alone gave a bed made over something flat)
	var B := func(n: String) -> Vector3: return sk.global_transform * sk.get_bone_global_pose(sk.find_bone(n)).origin
	var hip: Vector3 = B.call("pelvis"); var knee: Vector3 = B.call("calf_l"); var foot: Vector3 = B.call("foot_l")
	# (2027-01-02, ユーザー「布団のかたちがお尻のところからすとんと落ちすぎ？足がないのかなと思ってしまう」: from 40 cm at the hip it fell to 23 within a hand's breadth. Her legs lie longer, and the ridge runs down them)
	var rid := [[foot, 0.36, 0.115], [foot.lerp(knee, 0.45), 0.27, 0.105], [knee, 0.45, 0.145], [knee.lerp(hip, 0.5), 0.43, 0.165], [hip, 0.54, 0.20], [hip.lerp(sh, 0.5), 0.27, 0.18], [hip.lerp(sh, 0.88), 0.40, 0.24], [sh, 0.34, 0.20]]
	if not ("--r4old" in OS.get_cmdline_user_args()): for q in rid: q[1] *= 0.66
	for iu in NU + 1:
		for iv in NV + 1:
			var w := gp(lerpf(x0, x1, float(iu) / NU), lerpf(MK_MAT[1] - hang, MK_MAT[3] + hang, float(iv) / NV), top); var best := 0.0
			for k in rid.size() - 1:
				var a: Vector3 = rid[k][0]; var b: Vector3 = rid[k + 1][0]; var ab := Vector3(b.x - a.x, 0, b.z - a.z)
				var t := clampf(Vector3(w.x - a.x, 0, w.z - a.z).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0); var e := t * t * (3.0 - 2.0 * t)
				var q := a.lerp(b, t); var d := Vector2(w.x - q.x, w.z - q.z).length() / lerpf(float(rid[k][2]), float(rid[k + 1][2]), e)
				best = maxf(best, lerpf(float(rid[k][1]), float(rid[k + 1][1]), e) * exp(-0.8 * d * d))
			var near_top := smoothstep(0.0, 0.20, x1 - lerpf(x0, x1, float(iu) / NU))
			H[iu][iv] = maxf(float(H[iu][iv]), best * near_top)
	for it in 4:   # eased, never lower than she is under it (her arm stood up as one sharp peak, a tent pole)
		var E := []
		for iu in NU + 1:
			var row := []
			for iv in NV + 1:
				var sm := 0.0
				for du in [-1, 0, 1]:
					for dv in [-1, 0, 1]: sm += float(H[clampi(iu + du, 0, NU)][clampi(iv + dv, 0, NV)])
				row.append(maxf(sm / 9.0, float(R[iu][iv]) + 0.012 if it < 3 else 0.0))
			E.append(row)
		H = E
	if "--mkprobe" in OS.get_cmdline_user_args():
		var pr := ""
		for iu in range(0, NU + 1, 2): pr += " %.2f:%.2f" % [lerpf(x0, x1, float(iu) / NU), (H[iu] as Array).max()]
		print("MKPROFILE", pr)
	print("MKRIDGE foot(%.2f %.2f) knee(%.2f %.2f) hip(%.2f %.2f) neck(%.2f %.2f)" % [_plan_x(foot), foot.z + 6.3, _plan_x(knee), knee.z + 6.3, _plan_x(hip), hip.z + 6.3, _plan_x(sh), sh.z + 6.3])
	# 2026-12-27（採点 90点2回目「二階で眠る真琴が、黒い箱に見える」）: folds. The wool is drawn from her hip and her shoulder down to the
	# mattress on both sides: shallow ridges running out from her, deepest half way down, gone on her and at the edges
	for iu in NU + 1:
		for iv in NV + 1:
			var pu: float = lerpf(x0, x1, float(iu) / NU); var pv: float = lerpf(MK_MAT[1] - hang, MK_MAT[3] + hang, float(iv) / NV)
			var top_h := 0.0
			for b in NV + 1: top_h = maxf(top_h, float(H[iu][b]))
			var fall := clampf(1.0 - float(H[iu][iv]) / maxf(top_h, 0.01), 0.0, 1.0)
			var a := (pu - x0) * 34.0 + 2.2 * sin(pv * 5.0 + pu * 3.0) + 1.3 * sin(pu * 9.0)
			var edge := clampf((x1 - pu) / 0.12, 0.0, 1.0)
			H[iu][iv] = float(H[iu][iv]) + (0.007 if not ("--r4old" in OS.get_cmdline_user_args()) else 0.016) * sin(a) * smoothstep(0.08, 0.45, fall) * edge
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for iu in NU + 1:
		for iv in NV + 1:
			var px: float = lerpf(x0, x1, float(iu) / NU)
			var pyy: float = lerpf(MK_MAT[1] - hang, MK_MAT[3] + hang, float(iv) / NV)
			var off := 0.0
			var wide := 0.05 * smoothstep(0.0, 0.05, maxf(MK_MAT[1] - pyy, pyy - MK_MAT[3])) * (1.0 - smoothstep(x1 - 0.10, x1, px))   # (over the bed's own blanket, which came through it in rags by the foot)
			if pyy < MK_MAT[1]: off = -(MK_MAT[1] - pyy) * 1.1; pyy = MK_MAT[1] - 0.015 - (MK_MAT[1] - pyy) * 0.06 - wide
			elif pyy > MK_MAT[3]: off = -(pyy - MK_MAT[3]) * 1.1; pyy = MK_MAT[3] + 0.015 + (pyy - MK_MAT[3]) * 0.06 + wide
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
		if not "--mkdark" in OS.get_cmdline_user_args():
			m2.albedo_color = Color(m2.albedo_color.r * 1.9, m2.albedo_color.g * 2.1, m2.albedo_color.b * 2.2)   # the brown wool printed as one black block at 3:00
			# high on the wall's side: the whole length of her has a lit top and a dark near side (from the window's side it lit the near side flat, and
			# her hip and her legs were one tone with the wall)
			var wl := OmniLight3D.new(); wl.light_color = Color(0.72, 0.82, 1.0); wl.light_energy = _arg_f("--mklit=", 0.16 if not ("--r4old" in OS.get_cmdline_user_args()) else 0.45); wl.omni_range = 2.6; wl.omni_attenuation = 0.9
			wl.light_cull_mask = MK_LAYER; wl.light_specular = 0.0; wl.light_volumetric_fog_energy = 0.0; wl.shadow_enabled = false; wl.light_bake_mode = Light3D.BAKE_DISABLED
			mk_sleep.add_child(wl); wl.global_position = gp(_arg_f("--mklx=", 9.0), MK_MAT[1] + 0.05, F2 + _arg_f("--mklh=", 1.45))
	for gi: GeometryInstance3D in [mi] + sk.find_children("*", "GeometryInstance3D", true, false): gi.layers |= MK_LAYER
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
	if mk_glow: mk_glow.light_energy = (0.45 + 0.05 * sin(t_now * 1.3)) * (_arg_f("--h3lit=", 1.6) if not ("--r4old" in OS.get_cmdline_user_args()) else 1.0)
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

# from three o'clock to a little before half past: her eyes close on the dark hall, and open on it
func _nap():
	_shade()
	var p0: float = player.pitch
	var tw := create_tween()
	tw.tween_property(doze_rect, "color:a", 1.0, 2.6).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(player, "pitch", p0 - 0.10, 2.6).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func(): main.clock_at(3, 25))
	tw.tween_interval(1.6)
	tw.tween_property(doze_rect, "color:a", 0.0, 1.8).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(player, "pitch", p0, 1.8).set_trans(Tween.TRANS_SINE)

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
static var SEAL_STRIPS := {}   # gap key -> handwork.record() of her own strips (第5章 lays them again, and peels them)

# ---------------------------------------------------------------- input
func _unhandled_input(e):
	if card_t > 0.0 or stage == "end": return
	if not trace.is_empty() or not ftry.is_empty():   # her hands are at the tape (handwork.gd reads the held key itself)
		if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: hw.mouse((e as InputEventMouseMotion).relative)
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
					var q: Array = [] if front_seen else _front_said()
					q.append_array(B("目張り.終わり"))
					front_seen = true
					_start(q)
				elif not front_seen:
					front_seen = true; _start(_front_said())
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
	steps.append(["walk", [[2.6, 3.5], [1.0, 4.3], [0.8, 4.7]]])   # g2: Makoto tapes it (seen from the room's near end: between the wall and the table she has the way)
	# 試作334: Makoto now stays at the dining room's gap (her own) while Mio goes on to the kitchen: round her, not through
	# where she stands (plan 1.25, 5.1): down the west side and through the opening into the living room
	steps.append(["walk", [[0.95, 4.3], [3.1, 3.7], [4.1, 3.7], [4.3, 3.9], [4.3, 5.2], [5.0, 5.9], [5.5, 5.9], [5.8, 6.2], [6.5, 6.2], [7.4, 7.1]]]); steps.append(["gap", "g3"])
	steps.append(["walk", [[7.4, 6.8], [7.9, 6.3], [9.4, 6.3], [9.5, 6.2]]])   # g4: Makoto tapes it
	steps.append(["walk", [[9.5, 4.9]]]); steps.append(["gap", "g5"])
	steps.append(["walk", [[8.2, 4.9], [6.9, 6.2], [5.7, 6.2], [5.5, 6.3]]]); steps.append(["aim", gp(5.5, 5.62, 1.0)]); steps.append(["press"]); steps.append(["wait_free"])
	steps.append(["walk", [[5.5, 6.0], [5.1, 6.0], [4.8, 5.7], [4.8, 4.2], [4.3, 3.7], [4.2, 3.4], [4.3, 3.2], [4.3, 2.9], [4.6, 2.6], [4.6, 1.9], [4.8, 1.5], [5.0, 1.2]]])
	steps.append(["aim", gp(FRONT_GAP[0], FRONT_GAP[1], 0.4)]); steps.append(["press"])
	steps.append(["wait_stage", "up"]); steps.append(["wait_free"])
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--anb="): steps.append_array(_demo_anb(int(a.substr(6)))); break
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

# check only: --anb=N: she finds the living room's picture, and puts the lantern out N times (0: she only sees it)
func _demo_anb(n: int) -> Array:
	var q: Array = [["walk", [[4.6, 2.6], [4.3, 2.9], [4.2, 3.4], [3.6, 3.7], [2.7, 2.8], [2.6, 0.9]]], ["aimf", func(): return anb.hole], ["sleep", 1.0], ["press"], ["until", func(): return anb.flap and trace.is_empty()], ["sleep", 1.0]]
	q.append_array([["walk", [[2.75, 2.2], [2.75, 3.6], [2.6, 4.6]]], ["aimf", func(): return anb._lamp_at("candle_dining")], ["sleep", 0.6], ["press"], ["sleep", 1.0]])
	q.append_array([["walk", [[2.75, 3.6], [2.75, 2.3]]], ["aimf", func(): return anb._lamp_at("lantern_living")], ["sleep", 0.6], ["press"]])
	q.append_array([["aimf", func(): return gp(1.6, 6.0, 1.2)], ["sleep", 21.0]])
	q.append_array([["walk", [[2.6, 0.9], [1.25, 0.85], [1.2, 1.6]]], ["aimf", func(): return anb._cloth_mid()], ["sleep", 0.6], ["press"], ["walk", [[1.25, 2.2], [1.35, 2.65], [1.65, 3.3], [1.85, 4.05], [2.2, 3.5], [2.3, 2.85], [2.38, 2.62]]], ["aimf", func(): return anb._cloth_mid()], ["sleep", 1.0], ["press"], ["walk", [[2.6, 1.6]]], ["aimf", func(): return anb._cloth_mid()]])
	q.append(["until", func(): return anb.nat == "wave" or anb.nat == "gone"]); q.append(["sleep", 5.0])
	for i in n: q.append_array([["aimf", func(): return anb._lamp_at("lantern_living")], ["sleep", 0.5], ["press"], ["sleep", 0.9], ["press"], ["sleep", 0.4]])
	q.append_array([["aimf", func(): return anb._cloth_mid()], ["until", func(): return n == 0 and anb.nat == "gone" or anb.said], ["sleep", 9.0], ["walk", [[2.7, 2.8], [3.6, 3.7], [4.2, 3.4], [4.3, 2.9], [4.6, 2.6]]], ["sleep", 3.0]])
	return q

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
		"until":
			done = (s[1] as Callable).call()
			if dwait > 90.0: _dfail("until: step %d never came" % ds); done = true
		"aimf":
			var caf: Camera3D = player.get_node("Head/Camera"); var taf: Vector3 = (s[1] as Callable).call() - caf.global_position; var kaf := 1.0 - exp(-dt * 4.0)
			player.yaw = lerp_angle(player.yaw, atan2(-taf.x, -taf.z), kaf); player.pitch = lerpf(player.pitch, asin(clampf(taf.normalized().y, -1.0, 1.0)), kaf)
			done = (-caf.global_basis.z).angle_to(taf) < deg_to_rad(2.0) or dwait > 4.0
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
			if gq.sealed and mode == FREE: done = true
			if dwait > (110.0 if TranslationServer.get_locale() == "ja" else 220.0): _dfail("gap %s: cannot seal (Mio %s, candle %s)" % [s[1], _plan_of(player), _plan_of(candle) if candle else []]); _seal(gq); sealed_n += 1; done = true   # (40: 25 was cut fine — the talk after g3 runs long, and her boards by hand make its seam a little longer)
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
	bm.size = Vector3(s0.distance_to(s1), 0.014, 0.004); front_slit.mesh = bm
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.55, 0.66, 0.9); front_slit.material_override = m
	front_slit.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; front_slit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(front_slit)
	front_slit.global_position = s0.lerp(s1, 0.5) + Vector3(0, -0.014, -0.008)
	# a little of it on the tiles inside: the band the gap lets in
	var band := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(s0.distance_to(s1), 0.12); band.mesh = pm
	# (it goes out away from the door and toward its ends: a plain band read as a sheet of blue glass on the tiles)
	var bsh := Shader.new(); bsh.code = """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
void fragment() { float k = exp(-UV.y * 4.5) * (1.0 - UV.y) * smoothstep(0.0, 0.14, UV.x) * smoothstep(1.0, 0.86, UV.x); ALBEDO = vec3(0.22, 0.28, 0.42) * k; }"""
	var bmat := ShaderMaterial.new(); bmat.shader = bsh; band.material_override = bmat
	band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; front_slit.add_child(band)
	band.position = Vector3(0, -0.006, 0.065)
