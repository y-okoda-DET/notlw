## 段階1の縦切り：第1章 夕方を遊べる形にする（歩く・調べる・話す・撮影準備のパズル）。
## main.gd が夕方の場面で（確認用の撮影でないとき）作る。
##
## The words on screen are set as the transcript of Mio's interview, months later: what people say is a line with
## the speaker's name, what Mio says when she looks at things is her testimony in the polite past tense, and when
## she chooses what to say, the lines she did not say stay on the page struck through, like a corrected transcript.
## The type is knocked out of the print (paper colour) with the blue plate a little off register behind it.
##
## The puzzle: Kiryu hands Mio storyboard #12 and the small fixed camera. She carries it, looks through it (right
## mouse), compares with the board (Tab) and sets it down (E) on something it can rest on: the stair's handrail, the
## newel post, the shoe cabinet, the apple box, the floor. Kiryu judges the frame. When it matches she starts it
## recording; the shoot begins and the power goes.
##
## 第2章 20:00 (the same set, the power gone): the interviewer's next question on a card, then the radio. Taiga's radio
## (the manager's, for the outages) is on the apple box. She takes it, holds it up (right mouse) and turns the dial with
## the mouse. There is no sound yet (段階4): what comes out of it is what the transcript could make of it - the words,
## "……" where the signal dropped, （雑音） between stations. Tuned dead on, one thing never comes through: the name of
## the place. The same hand on the same kind of dial gets the tape to speak in 第11章.
extends Node
const Type = preload("res://scripts/type.gd")

var main            # main.gd
var player
var ink := Color(0.0, 0.2, 0.42)
var paper := Color(0.945, 0.925, 0.875)
var u := 1.0
var font: Font

# ---------------------------------------------------------------- the set (Blender metres; main.b2g maps to Godot)
const DOOR_C := 0.2
const YF := 6.3
const ZG := -0.18
# the frame Kiryu drew: from the stair's handrail, two thirds of the way up the hall, down onto the genkan
const TARGET_POS := [0.30, 2.90, 1.84]
const TARGET_LOOK := [0.26, 6.30, 0.40]
const FINDER_FOV := 64.0          # vertical, the small camcorder at its wide end (4:3)
# what the camera can rest on: [kind, ...]. Rails are segments (the camera's clamp sits on top).
var RESTS := [
	["rail", [0.30, 3.65, 1.20], [0.30, 0.95, 3.69]],    # handrail: newel cap at the foot up to near the top (filled in _ready)
	["point", [0.30, 3.65, 1.19], 0.09],                 # the newel cap
	["box", [0.97, 5.60, 0.75], [0.20, 0.55]],           # shoe cabinet top (half sizes x, y)
	["box", [-0.56, 3.95, 0.20], [0.08, 0.10]],   # 試作313 #6: the south end is the radio's            # the apple box (stage.APPLEBOX, its long side along the wall: APPLEBOX_RZ) (its top at .20: export_dusk applebox; .24 left the camera 4 cm in the air)
]
static var PLACED := {}        # where she set the small camera (Godot): the 23:00 scene shows it there, still recording
var items := {}     # key -> {pos (Godot), r, kind, name}

# ---------------------------------------------------------------- state
enum {FREE, TALK, END}
var mode := FREE
var has_board := false
var mission_box: HBoxContainer
var mission_lb: Label
var mission := ""
var board_note: Label
var holding_cam := false
var repick_after := false   # 試作282: after Kiryu's word on a wrong place, the camera comes back to her hand
var cam_placed := false
var cam_ok := false
var recording := false
var tries := 0
var talked := {}
var finder := false
var board_up := false
var focus := ""
var fixed_cam: Node3D          # the little camera (in the hand, or set down)
var finder_cam: Camera3D
var finder_rest := {}          # where it would rest now: {pos: Vector3 (Godot), ok: bool, what: String}
var placed := {}               # {pos, yaw, pitch}

# ---------------------------------------------------------------- page (the transcript)
var page: Control
var lines_box: VBoxContainer
var tes_box: VBoxContainer     # Mio's answers to the interviewer (testimony)
var offscreen: Array = ["ラジオ"]   # voices from off the frame: these lines keep the speaker's name
var named := {}                     # who has had their name shown in this conversation (試作34「名前はその会話の最初だけ」)
var last_who := ""                   # who spoke the line before (試作89: a name on every change of speaker; ユーザー「やめとけ、外に出るな。の前、桐生の名前がない」)
var note_lb: Label             # the bracketed stage note (what she is looking at)
var board_layer: CanvasLayer
var board_rect: TextureRect
var board_shadow: ColorRect
var finder_layer: CanvasLayer
var finder_ui: Control
var tc_lb: Label
var script_q: Array = []       # the conversation running: entries {who, text} | {choose: [..], then: [[..], ..]} | {do: "name"}
var cur: Dictionary = {}
var typed := 0.0
var cur_lb: Label
var choice_idx := 0
var choice_lbs: Array = []
var wait_after := 0.0
var end_t := -1.0
var demo: Array = []
var demo_i := 0
var demo_t := 0.0
var t_now := 0.0

func _ready():
	player = main.player
	font = Type.say()
	u = get_viewport().get_visible_rect().size.y / 1080.0
	if house:
		_house_ready()
		if DEMO_HOUSE or "--demo" in OS.get_cmdline_user_args(): _demo_house()
		if "--boardnow" in OS.get_cmdline_user_args():   # checks only: straight to the three windows (by hand: boarding.gd), played by the demo
			get_tree().create_timer(_arg_f("--boardat=", 20.0)).timeout.connect(func():
				_boards_start(); script_q.clear(); mode = FREE
				if BOARD_WINS == 1: main.set_meta("boardnow", true); _taiga_starts(); _nails_take(); script_q.clear(); mode = FREE
				else: _boards_take()
				player.global_position = gp(4.26, 6.0, 0.0) + Vector3.UP * player.global_position.y
				demo_on = true; demo_i = 0; demo_t = 0.0
				demo = [["gop", 4.26, 6.29], ["gop", 3.6, 6.7], ["gop", 3.25, 6.85], ["use", "taiga"], ["until_free"],
					["gop", 3.76, 6.74], ["gop", 4.89, 6.54], ["gop", 6.21, 6.54], ["gop", 6.61, 6.94], ["usewin", 7.4, 8.0], ["until_free"],
					["gop", 8.36, 6.41], ["gop", 8.66, 6.34], ["usewin", 10.0, 6.2], ["until_free"], ["wait", _arg_f("--boardwait=", 3.0)], ["say", "BOARDNOW DONE"]] + ([["cut"]] if "--boardcut" in OS.get_cmdline_user_args() else [["quit"]])
				if BOARD_WINS <= 2:   # (レビュー3) two windows: not the kitchen's east one
					for j in range(demo.size()):
						if demo[j][0] == "usewin" and is_equal_approx(float(demo[j][1]), 10.0): demo = demo.slice(0, j - 2) + demo.slice(j + 2); break
				if BOARD_WINS == 1:   # (#7) one window: not the dining room's either
					for j in range(demo.size()):
						if demo[j][0] == "usewin" and is_equal_approx(float(demo[j][1]), 7.4): demo = demo.slice(0, j) + demo.slice(j + 2); break)
		if "--hamnow" in OS.get_cmdline_user_args():   # stills only: straight to the hammer at the cellar window
			get_tree().create_timer(_arg_f("--hamat=", 40.0)).timeout.connect(func():
				_boards_start(); player.global_position = gp(CELLAR_WIN[0] + 0.95, CELLAR_WIN[1], -1.88); _hammer_start()
				if "--hamlast" in OS.get_cmdline_user_args():   # stills only: the last board, two nails in, the third to go
					for j in ham_nails.size(): (ham_nails[j].n as Node3D).visible = false
					ham_board = cellar_boards.size() - 1; _ham_show(ham_board); ham_hits = 1; _ham_next()
					for j in 1:
						ham_nails[j].sunk = 1.0; (ham_nails[j].n as Node3D).visible = true; (ham_nails[j].n as Node3D).global_position = ham_nails[j].at
					(ham_b[ham_board] as Node3D).global_position = (ham_org[ham_board] as Vector3) + ham_out * 0.0)
		return
	# the handrail's top line (house4.stairs_up): z_rail(y) = 2.295 + (y_plan - 4.215) * .9167, plan y = 6.3 - Y
	var a := _rail_z(3.65); var b := _rail_z(0.95)
	RESTS[0] = ["rail", [0.30, 3.65, a + 0.065], [0.30, 0.95, b + 0.065]]
	if house: RESTS[1] = ["point", [0.30, 3.65, _rail_z(3.75) + 0.10], 0.09]   # 試作125: the newel ends at the rail now (house4.stairs_up)
	_items()
	if main.SCENE == "house": _guestbook()
	_page()
	_board()
	_finder()
	_fixed_cam()
	_lookers()
	_radio()
	_card2()
	for a2 in OS.get_cmdline_user_args():
		if a2 == "--demo": _demo_script()
		if a2 == "--honbanat":   # (check: straight to the take, the small camera already on the rail)
			get_tree().create_timer(1.0).timeout.connect(func():
				_set_rec(false); fixed_cam.global_position = g([TARGET_POS[0], TARGET_POS[1], _rail_z(TARGET_POS[1]) + 0.065]); cam_placed = true
				player.global_position = Vector3(-0.1, 0.0, -3.3); demo = []; mode = TALK; script_q = [{"do": "rec"}]; _next())
		if a2 == "--noteat":   # (check, #4: E on the cellar door's notice from where the user stood; the door must stay shut)
			get_tree().create_timer(1.0).timeout.connect(func():
				player.global_position = Vector3(0.0, 0.0, 0.14); demo_on = true; demo_i = 0; demo_t = 0.0
				demo = [["use", "note"], ["wait", 3.0], ["quit"]])
			get_tree().create_timer(4.5).timeout.connect(func():
				for c in main.get_children():
					if "npc_open" in c and "doors" in c:
						for m in c.doors: if c.doors[m].key == "door_cellar": print("NOTEAT cellar door open=", c.doors[m].is_open, " focus=", focus))
		if a2.begins_with("--storystate="): call_deferred("_state", a2.substr(13))
	if main.DEV_STATE != "": call_deferred("_state", main.DEV_STATE); main.DEV_STATE = ""   # 開発用の章選び（main.gd F5）

func _rail_z(Y: float) -> float:
	# 2026-11-15 (ユーザー「ここにおく」、122 で見て): house4.stairs_up's rail has its middle (z 2.295) at plan y 4.215 (half
	# a run toward the top, Y() turns the sign), not 3.985: the line ran .2 m over the rail and the camera set on it floated
	return 2.295 + ((6.3 - Y) - 4.215) * 0.9167 + 0.025

const D := preload("res://scripts/daihon.gd")   # the words: godot/story/*.txt (書式は godot/story/README.md)
func B(key: String, arg := "") -> Array:
	return D.entries(key, arg)   # a ［flag］ line stays in and is judged when it comes (_next, and each chapter's own timed lines)

# 2026-11-20 練り直し：その夜にしたこと（記録）。Engine の meta "night_flags"（証言・監督の章・第11章が読む）。
# 台本の「［名前］ 行」は has_flag(名前) のときだけ、「［not_名前］」は無いときだけ出る
static func set_flag(k: String, v = true):
	var f: Dictionary = Engine.get_meta("night_flags", {})
	f[k] = v; Engine.set_meta("night_flags", f)
	print("STORY flag ", k, "=", v)

static func has_flag(k: String) -> bool:
	if k.begins_with("not_"): return not has_flag(k.substr(4))
	var f: Dictionary = Engine.get_meta("night_flags", {})
	var v = f.get(k)
	return v != null and not (v is bool and not v)   # (a record may be a number or a Dictionary: 3 != false is an error in GDScript, and the line would never come)

static func get_flag(k: String, def = null):
	return (Engine.get_meta("night_flags", {}) as Dictionary).get(k, def)

func _only_if(es: Array) -> Array:
	var out := []
	for e in es:
		if e is Dictionary and e.has("if") and not has_flag(String(e["if"])): continue
		if e is Dictionary and e.has("then"):
			var t2 := []
			for sub in e.then: t2.append(_only_if(sub))
			e = e.duplicate(); e.then = t2
		out.append(e)
	return out

# a ＞name that is only a mark in the night's record (said_nail, talked_kiryu_1am, ...): set it, and say it was one
const FLAG_DOS := ["said_nail", "talked_kiryu_1am", "said_rule", "guestbook_hidden", "went_out_4am", "hands_cut", "tried", "tape_seen",
	"stay_watch", "stay_knock", "stay_air", "promise_told", "promise_later", "promise_quiet",
	"car_quiet", "car_with", "car_kiryu", "side_yes", "side_think", "side_no"]   # 2026-12-26: 第1章の返事が、監督の章と第6章の終わりで返る。 試作281: 零時半、玄関に残る訳（証言一で拾う）
func _flag_do(d: String) -> bool:
	if d in FLAG_DOS:
		for g in ["car_", "side_"]: if d.begins_with(g): for o in FLAG_DOS: if o.begins_with(g) and o != d and has_flag(o): set_flag(o, null)   # (one answer to one question, the chapter played again too)
		set_flag(d); return true
	return false

# 2026-11-20 a hand in the first person (blender/export_mio_arms.py: the wrist at the origin, the fingers -Z, the palm -Y,
# the sleeve +Z): who's arm, along d (the sleeve's way, in the camera's frame), the back of the hand toward up; fingers curled
# by k (0 open .. 1 a fist). Under the camera, hidden until shown (ch8's knocking fist; ch3's hand on her wrist)
func _fp_arm(who: String, side: String, d: Vector3, up: Vector3, k: float) -> Node3D:
	var path := "res://props/%s_arm_%s.glb" % [who, side]
	if not ResourceLoader.exists(path): return null
	var root := Node3D.new(); root.name = "%s_arm_%s" % [who, side]
	var inst: Node3D = (load(path) as PackedScene).instantiate()
	d = d.normalized()
	var yb := (up - d * up.dot(d)).normalized()
	inst.basis = Basis(yb.cross(d), yb, d)
	root.add_child(inst)
	var sk: Skeleton3D = inst.find_children("*", "Skeleton3D", true, false)[0]
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; m.extra_cull_margin = 0.6
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var to_h := Transform3D(); var nd: Node3D = sk
	while nd != root: to_h = nd.transform * to_h; nd = nd.get_parent()
	var to_a := inst.transform.affine_inverse() * to_h
	var pose := []; var axes := []   # axes: [bone, rest, the axis it closes about, its share, thumb] (handwork.gd closes them as it works)
	for f in ["index", "middle", "ring", "pinky", "thumb"]:
		for j in 3:
			var bi := sk.find_bone("%s_0%d_%s" % [f, j + 1, side])
			if bi < 0: continue
			var gb: Basis = (to_a * sk.get_bone_global_rest(bi)).basis.orthonormalized()
			var ax: Vector3 = (gb.y.cross(Vector3.DOWN)).normalized()
			if f == "thumb":
				var o: Vector3 = (to_a * sk.get_bone_global_rest(bi)).origin
				ax = gb.y.cross((Vector3(0.0, -0.035, -0.075) - o).normalized()).normalized()
			var w: float = (1.3 * 0.6 * [0.30, 0.55, 0.40][j]) if f == "thumb" else (1.65 * [0.80, 1.05, 0.70][j])
			var q0 := sk.get_bone_rest(bi).basis.get_rotation_quaternion(); var la := (gb.inverse() * ax).normalized()
			axes.append([bi, q0, la, w, f == "thumb"])
			pose.append([bi, q0 * Quaternion(la, k * w)])
	root.set_meta("axes", axes)
	player.get_node("Head/Camera").add_child(root); root.visible = false
	for b in pose: sk.set_bone_pose_rotation(b[0], b[1])   # once it is in the tree (a pose set before was reset)
	return root

func g(v: Array) -> Vector3:
	return Vector3(v[0], v[2], -v[1])

func _items():
	var add = func(key: String, p: Array, r: float, kind: String, name: String):
		items[key] = {"pos": g(p), "r": r, "kind": kind, "name": name}
	add.call("kiryu", [-0.32, 4.78, 1.55], 0.30, "talk", "桐生")
	add.call("natsuki", [0.36, 4.19, 1.48], 0.28, "talk", "夏希")
	add.call("makoto", [0.95, 3.86, 1.42], 0.28, "talk", "真琴")
	add.call("taiga", [0.26, 6.47, 1.40], 0.32, "talk", "大河")
	add.call("tape", [0.35, 4.10, 0.0], 0.16, "look", "床のテープ")
	add.call("camcorder", [-0.45, 4.47, 1.36], 0.16, "look", "桐生のカメラ")
	add.call("fresnel", [-0.10, 2.90, 1.95], 0.22, "look", "照明")
	add.call("note", [0.72, 0.67, 1.45], 0.13, "look", "扉の貼り紙")
	add.call("shoes", [0.30, 5.55, -0.12], 0.35, "look", "靴")
	add.call("fixedcam", [-0.55, 3.92, 0.30], 0.18, "take", "小さいカメラ")
	add.call("radio", [RADIO_AT[0], RADIO_AT[1], RADIO_AT[2] + 0.07], 0.16, "look", "ラジオ")
	if main.SCENE == "house": add.call("guestbook", GB_AT, 0.16, "look", "宿帳")
	# 2026-11-28（ユーザー試作298 #9「鹿の剥製、ストーブ、映写機、スクリーン、それぞれEで…テキストは任せます」）: the living room's
	# things, where the house has them (their meshes' middles)
	if main.SCENE == "house":
		_mesh_look("deer", "furn_deer", 0.3, "鹿の剥製"); _mesh_look("stove", "furn_stove", 0.35, "ストーブ")
		_mesh_look("proj", "furn_proj", 0.2, "映写機"); _mesh_look("screen", "furn_screen", 0.5, "スクリーン")
		# 2026-12-29（ユーザー、版381 #21「もっと調べられるようにしたい」）: each only when its lines are in ch1.txt
		_more_look("m_plan", gp(4.08, 2.85, 1.62), 0.15, "段取り", "調べる.段取り"); _more_look("m_conte", gp(4.08, 2.50, 1.13), 0.14, "絵コンテ", "調べる.絵コンテ")

# a thing to look at, where the house's mesh of that name is (the middle of its box). Nothing when the house has none
func _mesh_look(key: String, prefix: String, r: float, name: String):
	if main.S.get("env_node") == null: return
	var found: Array = main.S.env_node.find_children(prefix + "*", "MeshInstance3D", true, false)
	if found.is_empty(): print("STORY look %s: no %s" % [key, prefix]); return
	var bb: AABB = (found[0] as MeshInstance3D).global_transform * (found[0] as MeshInstance3D).get_aabb()
	for mi in found.slice(1): bb = bb.merge((mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb())
	items[key] = {"pos": bb.get_center(), "r": r, "kind": "look", "name": name}

# 2026-11-20 練り直し（ユーザー 12時56分）：玄関の靴箱の上の宿帳。去年の八月の頁が開きやすい（何度も開かれた癖）。
# 澪が見て「閉じて、棚に戻す」を選べば消える（guestbook_hidden）。見なかった・そのままにした人には、真琴が先に読んでいる（【真琴.宿帳】）
const GB_AT := [0.83, 5.62, 0.745]     # house4.genkan_fit: the shoe cabinet's top (plan x 5.6..5.94, y .1..1.3; z ZG + .91)
var guestbook: Node3D
func _guestbook():
	guestbook = Node3D.new(); guestbook.name = "guestbook"; add_child(guestbook)
	guestbook.position = g(GB_AT); guestbook.rotation = Vector3(0, deg_to_rad(84.0), 0)
	var cover := StandardMaterial3D.new(); cover.albedo_color = Color(0.13, 0.20, 0.17); cover.roughness = 0.7
	var paper_m := StandardMaterial3D.new(); paper_m.albedo_color = Color(0.86, 0.83, 0.74); paper_m.roughness = 0.95
	var ink_m := StandardMaterial3D.new(); ink_m.albedo_color = Color(0.25, 0.27, 0.35); ink_m.roughness = 0.9
	var box = func(sz: Vector3, at: Vector3, m: Material, rz := 0.0):
		var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = sz; mi.mesh = bm; mi.material_override = m
		mi.position = at; mi.rotation = Vector3(0, 0, rz); guestbook.add_child(mi)
	# open, the spine down the middle: the two covers, the two blocks of pages bowed up a little toward the spine
	box.call(Vector3(0.155, 0.004, 0.215), Vector3(-0.079, 0.002, 0), cover, -0.04)
	box.call(Vector3(0.155, 0.004, 0.215), Vector3(0.079, 0.002, 0), cover, 0.04)
	box.call(Vector3(0.145, 0.012, 0.205), Vector3(-0.075, 0.009, 0), paper_m, -0.07)
	box.call(Vector3(0.145, 0.009, 0.205), Vector3(0.075, 0.008, 0), paper_m, 0.07)
	# 2026-11-21（宿帳の画）: the pages written in, readable when she leans over it: ruled rows, last August's names in their
	# own hands (the five of last year), and under them, in another ink, the caretaker's line. Drawn once into a texture
	for side in [-1.0, 1.0]:
		var vp := SubViewport.new(); vp.size = Vector2i(420, 594); vp.transparent_bg = false
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE; guestbook.add_child(vp)
		var bg := ColorRect.new(); bg.color = Color(0.86, 0.83, 0.74); bg.size = Vector2(420, 594); vp.add_child(bg)
		for r in 10:   # the ruled lines
			var ln := ColorRect.new(); ln.color = Color(0.62, 0.66, 0.74); ln.position = Vector2(18, 92 + r * 52); ln.size = Vector2(384, 2); vp.add_child(ln)
		var rows: Array = ([["八月　十二日", 0.0], ["映画研究会", 0.0], ["桐生", 0.04], ["大河", -0.03], ["夏希", 0.02], ["澪", -0.02], ["陽太", 0.05]] if side < 0
			else [["八月　十四日　退出", 0.0], ["", 0.0], ["玄関灯、", 0.0], ["朝まで点いていた", 0.0], ["（管理　小野）", 0.0]])
		for i in rows.size():
			var lb := Label.new(); lb.text = String(rows[i][0]); lb.add_theme_font_override("font", Type.say())
			var mgr: bool = side > 0 and i >= 2
			lb.add_theme_font_size_override("font_size", 44 if i >= 2 or side > 0 else 34)
			lb.add_theme_color_override("font_color", Color(0.45, 0.12, 0.10) if mgr else Color(0.14, 0.16, 0.26))
			lb.position = Vector2(30 + (i * 13) % 40, 36 + i * 52); lb.rotation = float(rows[i][1])
			vp.add_child(lb)
		var q := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(0.140, 0.198); q.mesh = qm
		var pm := StandardMaterial3D.new(); pm.albedo_texture = vp.get_texture(); pm.roughness = 0.95; q.material_override = pm
		q.position = Vector3(side * 0.075, (0.0156 if side < 0 else 0.0126), 0); q.rotation = Vector3(-PI / 2.0, 0, 0)
		guestbook.add_child(q)
	# a ballpoint on a string, beside it
	box.call(Vector3(0.006, 0.006, 0.13), Vector3(0.19, 0.003, 0.02), ink_m)

# ================================================================ the words, in the player's language
# Every string on screen is written here in Japanese and looked up in lang/text.csv (keys = the Japanese, one column
# per language; NOTES.md「画面の文章と言語」). A language without a column, or a line without a translation, shows the
# Japanese. Translate whole lines before they are typed out letter by letter, never the pieces.
# The Japanese column of the table carries the phrase breaks (U+200B, put there by lang/extract.py with BudouX): Tw()
# keeps them for text that is wrapped (wrap() breaks only there), T() drops them for everything else.
const ZW := "\u200b"
const Pad = preload("res://scripts/pad.gd")
static func Tw(s: String) -> String:
	return s if s == "" else Pad.swap(String(TranslationServer.translate(s)))   # (2026-12-10: the pad's buttons in the prompts)

static func T(s: String) -> String:
	return Tw(s).replace(ZW, "")

static func Tl(lines: Array) -> Array:
	return lines.map(func(x): return Tw(String(x)))

# Break a line to fit the width, between phrases only (and at spaces, for a translation): never inside a word, never
# before 、。」. A text with no phrase marks (an untranslated key) falls back to breaking after punctuation, then anywhere.
# The breaks are settled before the line is typed out, so a word never jumps to the next line half-typed.
static func wrap_text(text: String, font: Font, fs: int, width: float) -> String:
	if text == "": return text
	var pieces: Array = []
	var cur_p := ""
	var marked := text.contains(ZW) or text.contains(" ")
	for ch in text:
		if ch == ZW:
			pieces.append(cur_p); cur_p = ""; continue
		cur_p += ch
		if ch == " " or (not marked and ch in "、。」）！？…"): pieces.append(cur_p); cur_p = ""
	if cur_p != "": pieces.append(cur_p)
	# greedy by phrase, but when a line has to break, break at its last 、。」？ instead if that keeps the line at least
	# half full (a sentence breaks where it breathes, not wherever the width runs out)
	var out := ""; var line: Array = []
	var sz := func(arr: Array) -> float: return font.get_string_size("".join(arr), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	for p0 in pieces:
		var p: String = p0
		if not line.is_empty() and sz.call(line + [p]) > width:
			var cut := line.size()
			for marks in [["。」？！", 0.4], ["、", 0.5]]:   # a sentence's end first, then a comma
				for i in range(line.size() - 1, 0, -1):
					if String(line[i - 1]).replace("　", "").right(1) in marks[0] and sz.call(line.slice(0, i)) >= width * marks[1]:
						cut = i; break
				if cut < line.size(): break
			out += "".join(line.slice(0, cut)).rstrip(" 　") + "\n"; line = line.slice(cut)
			if not line.is_empty(): line[0] = String(line[0]).lstrip("　")
			if not line.is_empty() and sz.call(line + [p]) > width:
				out += "".join(line).rstrip(" ") + "\n"; line = []
		while font.get_string_size(p, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > width and p.length() > 1:   # a piece wider than the line
			var k := p.length() - 1
			while k > 1 and font.get_string_size(p.substr(0, k), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > width: k -= 1
			out += p.substr(0, k) + "\n"; p = p.substr(k)
		line.append(p)
	return out + "".join(line)

func _wrap_row(text: String, size := SAY_SIZE) -> String:
	var w: float = (0.84 if in_fin and size < 30.0 else 0.56) * get_viewport().get_visible_rect().size.x   # a subtitle's measure: about 30 characters (at the finder her answers have the whole width of its rim: one line)
	return wrap_text(text, font, int(size * u), w)

# numbers in the transcript: kanji while the words are Japanese (also where no translation exists yet), figures in a translation
static func num(n: int) -> String:
	return _kan(n) if T("（沈黙・%s秒）") == "（沈黙・%s秒）" else str(n)

# 「（沈黙・〇秒）」 read as a broken number (採点 90点2回目): the seconds are written once there is one
static func sil(sec: float) -> String:
	return T("（沈黙）") if sec < 1.0 else T("（沈黙・%s秒）") % num(int(sec))

static func _kan(n: int) -> String:
	var d := ["", "一", "二", "三", "四", "五", "六", "七", "八", "九"]
	if n <= 0: return "〇"
	if n < 10: return d[n]
	if n < 100: return ("" if n / 10 == 1 else d[n / 10]) + "十" + d[n % 10]
	return ("" if n / 100 == 1 else d[n / 100]) + "百" + (_kan(n % 100) if n % 100 > 0 else "")

# ================================================================ the page
func _label(size: float, col := Color(0, 0, 0, 0), shadow := true) -> Label:
	var lb := Label.new()
	lb.add_theme_font_override("font", font)
	# 2026-12-10（UI の検証「字幕（ふつう/はっきり）」）: the pool under it twice as dark. 2026-12-14（ユーザー、やること一覧 あと10
	# 「字は大きくしない」）: the type stays its size (it was a fifth larger)
	var big := bool(preload("res://scripts/title.gd").pref("subs", false))
	lb.add_theme_font_size_override("font_size", int(size * u))
	lb.add_theme_color_override("font_color", paper if col.a == 0.0 else col)
	# no outline, no hard shadow: a wide thin pool of the print's darkest ink under the line (type.gd, docs/フォント設計.md)
	if shadow:
		Type.soft(lb, u)
		if big: (lb.get_node("soft") as Control).set("kk", 2.0)
	lb.autowrap_mode = TextServer.AUTOWRAP_OFF
	lb.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED   # translated by T() before it is set (typed text is partial)
	return lb

# 2026-12-26（採点「のぞき窓で、澪の文と STBY、字幕と時刻が重なる」）: while the picture is the camera's, the page's words leave it. What she
# answers and has to do stands on the dark rim over the picture, what is said on the rim under it, one line at a time
var in_fin := false
func _fin_page(on: bool):
	if on == in_fin or lines_box == null or "--oldfin" in OS.get_cmdline_user_args(): return
	in_fin = on
	for b in [tes_box, mission_box]:
		b.offset_top = (18.0 if on else 92.0) * u; b.anchor_right = 0.95 if on else 0.62
	lines_box.offset_bottom = (-10.0 if on else -64.0) * u
	note_lb.anchor_left = 0.012 if on else 0.075
	if mission != "": mission_lb.text = _wrap_row(Tw(mission), 24.0)
	_fit_lines()

func _page():
	var layer := CanvasLayer.new(); layer.layer = 13; add_child(layer)
	page = Control.new(); page.set_anchors_preset(Control.PRESET_FULL_RECT); page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(page)
	# what is said in the hall: centred at the foot of the frame like a film's subtitles, two lines at most, no names
	# (the one speaking turns to her); only a voice from off the frame gets its name (試作33: big, left, names every line)
	lines_box = VBoxContainer.new()
	lines_box.anchor_left = 0.1; lines_box.anchor_right = 0.9; lines_box.anchor_top = 1.0; lines_box.anchor_bottom = 1.0
	lines_box.offset_bottom = -64 * u; lines_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	lines_box.add_theme_constant_override("separation", int(4 * u))
	page.add_child(lines_box)
	# what Mio tells the interviewer months later: not in the hall but over it, top left, smaller, under a short rule,
	# the way a transcript sets the answer apart from what it quotes
	tes_box = VBoxContainer.new()
	tes_box.anchor_left = 0.075; tes_box.anchor_right = 0.62; tes_box.anchor_top = 0.0; tes_box.anchor_bottom = 0.0
	tes_box.offset_top = 92 * u
	tes_box.add_theme_constant_override("separation", int(8 * u))
	page.add_child(tes_box)
	# 試作97: what she set out to do, in the same transcript hand as her answers (top left, under a short rule), so it is
	# not taken for the bracketed key under it (ユーザー「ミッション表記とアクション表記、混同してしまう」). It stays
	# until the next one; while she answers something else it steps aside.
	mission_box = HBoxContainer.new(); mission_box.add_theme_constant_override("separation", int(14 * u))
	mission_box.anchor_left = 0.075; mission_box.anchor_right = 0.62; mission_box.offset_top = 92 * u
	var mrule := ColorRect.new(); mrule.color = Color(paper.r, paper.g, paper.b, 0.85)
	mrule.custom_minimum_size = Vector2(26 * u, 2 * u); mrule.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mission_box.add_child(mrule)
	mission_lb = _label(24); Type.band(mission_lb, 0.20); mission_box.add_child(mission_lb)
	mission_box.visible = false
	page.add_child(mission_box)
	note_lb = _label(26); Type.band(note_lb, 0.28)   # (2027-01-02: 「［Ｅ テープを貼る］」 on the lantern-lit boards could not be read: what the spoken lines have, where the print is light only)
	note_lb.anchor_left = 0.075; note_lb.anchor_top = 1.0; note_lb.anchor_bottom = 1.0
	note_lb.offset_top = -50 * u; note_lb.offset_bottom = -16 * u
	page.add_child(note_lb)

# one line: kind "say" (said in the hall: centred), "testimony" (her answer, months later: top left), "note" (the
# bracketed stage note), "choose" (what she could say). Typed in by _type() so a centred line does not slide as it grows.
const SAY_SIZE := 32.0   # ユーザー 2026-11-11: 32 is the default (46 and 42 were too loud for the picture)
# 試作304（#1「必要じゃないト書きはとりたい。入れなければいけない音も入れたい」）: a bracketed note that only says what is heard
# or done（（ノックの音）（間）（閂の音））is no longer printed: the sound says it. If nothing played its sound around it, the
# note plays it (NOTE_SFX). Notes with words after the bracket（（声）……ねえ。）and the ［Ｅ …］ prompts stay
const NOTE_SFX := [["ノック", "knock", -4.0], ["うめき", "ch3_moan1", -8.0], ["閂", "ch3_bar", -6.0], ["鍵の音", "lock", -8.0],
	["扉の閉まる", "door_close", -8.0], ["叩きつけ", "shutter_slam", -4.0], ["夏希が咳", "natsuki_cough_door", -8.0], ["扉の向こうで、咳", "natsuki_cough_door", -10.0], ["咳", "ch3_cough", -8.0], ["足音", "ch3_steps", -10.0],
	["サイレン", "siren_far", -14.0], ["車のドア", "car_door", -14.0], ["倒れ", "ch3_thud", -4.0], ["ずれ", "ch3_thud", -6.0],
	["鈍い音", "ch3_thud", -4.0], ["裂ける", "tape_rip", -6.0], ["発電機の音が止まる", "generator_stop", -8.0], ["カチッ", "tape_clunk", -6.0],
	["滑る", "c7_slip", -8.0], ["笑い声", "c7_laugh", -12.0], ["肩で押す", "ch3_rattle", -6.0]]
static func note_hidden(text: String) -> bool:
	var t := text.strip_edges()
	return t.begins_with("（") and t.ends_with("）") and t.count("（") == 1 and not "--allnotes" in OS.get_cmdline_user_args()
func _note_sound(text: String):
	for e in NOTE_SFX:
		if not text.contains(String(e[0])): continue
		var nm: String = e[1]
		get_tree().create_timer(1.5).timeout.connect(func():
			var SN = preload("res://scripts/sound.gd")
			if Time.get_ticks_msec() - int(SN.last_at.get(nm, -100000)) > 4500: SN.one(self, nm, float(e[2]), null))
		return
# 2026-12-14（英語の下訳）: the callers hand the line over already translated; the sound notes are told apart (and their
# sound found) by the Japanese, so an English line is looked up back to its key first (lang/text.csv.import compress=false:
# a compressed table cannot list its keys)
static var _rev := {}
static var _rev_loc := ""
static func key_of(text: String) -> String:
	var loc := TranslationServer.get_locale()
	if loc.begins_with("ja"): return text
	if _rev_loc != loc:
		_rev = {}; _rev_loc = loc
		var tr := TranslationServer.get_translation_object(loc)
		if tr:
			for k in tr.get_message_list(): _rev[String(tr.get_message(k)).strip_edges()] = String(k)
	return String(_rev.get(text.strip_edges(), text))
var shown_notes := []   # notes printed although they only name a sound, and their sound not played (fps.gd: 3:30)
var said_n := 0   # lines put on the page (pause.gd: nothing is said while the game is stopped)
func _line_row(who: String, text: String, size := SAY_SIZE, kind := "say") -> Array:
	said_n += 1
	var jk := key_of(text) if kind == "note" else text
	if kind == "note" and note_hidden(jk) and not jk.strip_edges() in shown_notes:
		_note_sound(jk)
		var orow := HBoxContainer.new(); var olb := _label(size); olb.text = text; orow.add_child(olb)
		orow.queue_free()   # (never shown: the callers get a row that is gone, as a pushed-out line is)
		return [orow, olb]
	var tes := kind == "testimony"
	if not tes and kind != "choose": _choice_unplace()
	var box: VBoxContainer = tes_box if tes else lines_box
	if tes: _clear_box(tes_box)
	if kind == "note":   # 2026-12-27（採点「（うめき声）が三段に積み重なる」）: the same sound again takes the place of the line it was, it does not stand under it
		for c in box.get_children(): if String(c.get_meta("note", "")) == jk: box.remove_child(c); c.queue_free()
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation", int(14 * u))
	if kind == "note": row.set_meta("note", jk)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN if tes else BoxContainer.ALIGNMENT_CENTER
	if tes:
		var rule := ColorRect.new(); rule.color = Color(paper.r, paper.g, paper.b, 0.85)
		rule.custom_minimum_size = Vector2(26 * u, 2 * u); rule.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(rule)
	elif who != "" and (kind == "say" or kind == "choose"):   # 試作282（ユーザー「台詞の前に話者の名前が一切表示されないところがある。全体点検して」）: every spoken line carries its name (字幕の決まり。前は話す人が替わったときだけで、同じ人が続くと名前が無かった)
		named[who] = true
		var w := _label(23); w.text = T(who) + "　"; w.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(w)
	var sz := 26.0 if tes else size
	var t := _label(sz); t.text = _wrap_row(Tw(text), sz)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if tes else HORIZONTAL_ALIGNMENT_CENTER
	if tes: t.add_theme_constant_override("line_spacing", int(6 * u))
	Type.band(t, 0.20 if tes else CHOICE_BAND if kind == "choose" else 0.20)   # (what is said: half as dark, or it reads as a plate under the words) 2026-12-26: under what is said too（採点「スマホの白に字が重なる」、ch5「ゾンビなんて、いない。」）
	row.add_child(t)
	box.add_child(row)
	if kind == "say" and who != "": last_who = who
	if kind == "choose":
		row.set_meta("choice", true)
		# 試作278（独立レビュー「車の選択肢が白い窓の上で灰色に重なって読めない」）: the pool under a choice is three times as dark,
		# so the one not picked (paper at .38) still reads over the bright glass
		# 試作281（ユーザー「袋文字にはしない…じゃないと他の地の文となにか違いがあるのではないかと感じてしまう」）: the
		# darker pool of 278/279 read as outlined letters. A choice has the same shadow as any line; it is kept off people
		# and bright glass by where it sits (_choice_place), not by a heavier shadow
	if not tes: _fit_lines()
	return [row, t]

# 字幕の決まり（試作277、ユーザー「表示する台詞行数は最大3行にしよう」。docs/字幕の決まり.md）：足もとの字幕は、折り返しを
# 含めて3行まで。新しい行は必ず残し、古い行から消す。選択肢（線を引いた物も）は、そのあとの最初の一行と一緒に残す。
# The subtitles at the foot: three printed lines at most, the wrapped lines counted. Called when a row comes and when
# a typed row gets its full text (the rows are laid out before they are typed in).
const MAX_SUB_LINES := 3
static func row_lines(row: Node) -> int:
	var n := 0
	for c in row.get_children():
		if c is Label and (c as Label).text != "" and not String((c as Label).text).ends_with("　"): n = maxi(n, String((c as Label).text).count("\n") + 1)
	return maxi(n, 1)
func _fit_lines():
	if lines_box == null: return
	var most := MAX_SUB_LINES
	if in_fin:
		most = 1
		for c in lines_box.get_children():
			if c.has_meta("choice"): most = MAX_SUB_LINES
	# 2026-12-31（採点「台詞の履歴と返事が同じ場所に重なる」）: over the answers stands the one line they answer, nothing older
	if not "--oldmis" in OS.get_cmdline_user_args() and lines_box.get_children().any(func(c): return c.has_meta("choice")):
		while lines_box.get_child_count() > 1 and not lines_box.get_child(0).has_meta("choice") and not lines_box.get_child(1).has_meta("choice"):
			var c1 := lines_box.get_child(0); lines_box.remove_child(c1); c1.queue_free()
	while lines_box.get_child_count() > 1:
		var total := 0
		for c in lines_box.get_children(): total += row_lines(c)
		if total <= most: break
		var c0 := lines_box.get_child(0)
		var after := 0
		for k in range(lines_box.get_child_count() - 1, -1, -1):
			if lines_box.get_child(k).has_meta("choice"): break
			after += 1
		if c0.has_meta("choice") and after <= 1: break
		# 2026-11-28（ユーザー試作298 #3「この直前、台詞が表示されていない」、行きの車の「澪。ちょっとだけ、いい？」）: three answers
		# fill the three lines and pushed out the question they answer. The line just before the answers stays while they are open
		if not c0.has_meta("choice") and lines_box.get_child_count() > 1 and lines_box.get_child(1).has_meta("choice") and after == 0: break
		lines_box.remove_child(c0); c0.queue_free()
	for i in range(lines_box.get_child_count()):   # the line before fades back
		(lines_box.get_child(i) as Control).modulate.a = 1.0 if i == lines_box.get_child_count() - 1 else 0.45

# type a line in: the whole line is laid out from the start, the characters show one by one
# A line on the clock takes the page while the one before it is still being typed (English is longer: ch4 1.5 s stayed at
# "toward the back do", 2026-12-30). The one before is finished first, never left cut in the middle of a word
func _finish_line():
	if "--cutline" in OS.get_cmdline_user_args(): return   # (check only: as it was)
	if cur.has("text") and is_instance_valid(cur_lb) and typed < String(cur.text).length():
		typed = String(cur.text).length(); _type(cur_lb, String(cur.text), int(typed))

func _type(lb: Label, full: String, n: int):
	if not is_instance_valid(lb): return
	if lb.text != full:
		lb.text = full
		if lines_box and lb.get_parent() and lb.get_parent().get_parent() == lines_box: _fit_lines()
	lb.visible_characters = -1 if n >= full.length() else n
	# 左上の証言（試作277、ユーザー「左上の表示、適度なタイミングで消えるように」）：打ち終えたら、読める長さだけ置いて消える。
	# 場面の会話が続いていても残らない（docs/字幕の決まり.md）。The testimony at the top left goes once it has been read.
	if n >= full.length() and full != "" and tes_box and lb.get_parent() and lb.get_parent().get_parent() == tes_box and not lb.has_meta("going"):
		lb.set_meta("going", true)
		var row := lb.get_parent() as Control
		var hold := clampf(full.length() / 7.0 + 2.0, 4.0, 9.0)
		var tw := create_tween(); tw.tween_interval(hold); tw.tween_property(row, "modulate:a", 0.0, 1.2)
		tw.tween_callback(func(): if is_instance_valid(row) and row.get_parent() == tes_box: tes_box.remove_child(row); row.queue_free())

func _clear_box(b: Container):
	for c in b.get_children(): b.remove_child(c); c.queue_free()

func _clear_page():
	_clear_box(lines_box); _clear_box(tes_box)

# ================================================================ storyboard and finder
func _board():
	# above the print: the board is the print's own paper, drawn on in its blue ink (a grey pencil sheet put
	# through the print came out blank: the second print leaves mid-tones as paper), with the blue plate off register
	board_layer = CanvasLayer.new(); board_layer.layer = 12; add_child(board_layer)
	board_shadow = ColorRect.new(); board_shadow.color = Color(0.0, 0.33, 0.6, 0.85); board_layer.add_child(board_shadow)
	board_rect = TextureRect.new()
	var p := "res://ui/conte_12.png"   # ユーザーの手描き（2026-12-26）。英語は字だけ書き直した紙
	if TranslationServer.get_locale().begins_with("en") and ResourceLoader.exists("res://ui/conte_12_en.png"): p = "res://ui/conte_12_en.png"
	if ResourceLoader.exists(p): board_rect.texture = load(p)
	board_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	board_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	board_layer.add_child(board_rect)
	board_layer.visible = false
	# 試作97: what she is to do now, written in the board's margin in its blue ink
	board_note = _label(22, Color(0.0, 0.33, 0.6), false)   # ink on the board's paper: no shadow under it
	board_note.anchor_left = 0.05; board_note.anchor_right = 0.95; board_note.anchor_top = 0.9; board_note.anchor_bottom = 0.98
	board_rect.add_child(board_note)

func _place_board():
	var vs := get_viewport().get_visible_rect().size
	if finder:   # small, held beside the finder to compare
		board_rect.size = Vector2(vs.y * 0.42 * 1.414, vs.y * 0.42)
		board_rect.position = Vector2(vs.x * 0.015, vs.y * 0.49)   # clear of the bracketed note under it (paper type on the board's paper does not read)
		board_rect.rotation = deg_to_rad(-2.5)
	else:        # held up in the left hand
		board_rect.size = Vector2(vs.y * 0.62 * 1.414, vs.y * 0.62)
		board_rect.position = Vector2(vs.x * 0.06, vs.y * 0.21)   # its lower edge clear of two lines of subtitle (white on the paper does not read)
		board_rect.rotation = deg_to_rad(-4.0)
	board_shadow.size = board_rect.size; board_shadow.rotation = board_rect.rotation
	board_shadow.position = board_rect.position + Vector2(7, 6) * u

class FinderFrame extends Control:
	# the camcorder's flip-out screen: a 4:3 picture in a dark bezel, the camera's own marks in its corners
	var tc := ""
	var rec := false
	var fnt: Font
	var u := 1.0
	func _draw():
		var s := size
		var h := s.y * 0.86; var w := h * 4.0 / 3.0
		var x0 := (s.x - w) / 2.0; var y0 := (s.y - h) / 2.0
		var bez := Color(0.05, 0.05, 0.055)
		draw_rect(Rect2(0, 0, s.x, y0), bez); draw_rect(Rect2(0, y0 + h, s.x, s.y - y0 - h), bez)
		draw_rect(Rect2(0, y0, x0, h), bez); draw_rect(Rect2(x0 + w, y0, s.x - x0 - w, h), bez)
		var lc := Color(0.92, 0.92, 0.88)
		var fs := int(32 * u)   # DotGothic16: the camera's own marks, at twice its 16 px grid
		draw_string(fnt, Vector2(x0 + 26 * u, y0 + 46 * u), "● REC" if rec else "STBY", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1.0, 0.35, 0.15) if rec else lc)
		draw_string(fnt, Vector2(x0 + w - 230 * u, y0 + 46 * u), tc, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, lc)
		draw_string(fnt, Vector2(x0 + 26 * u, y0 + h - 24 * u), "WIDE", HORIZONTAL_ALIGNMENT_LEFT, -1, int(26 * u), lc)
		# the battery, three bars
		var bx := x0 + w - 110 * u; var by := y0 + h - 48 * u
		draw_rect(Rect2(bx, by, 70 * u, 28 * u), lc, false, 2.0 * u)
		for i in range(3): draw_rect(Rect2(bx + (5 + i * 21) * u, by + 5 * u, 17 * u, 18 * u), lc)
		draw_rect(Rect2(bx + 70 * u, by + 8 * u, 6 * u, 12 * u), lc)
		# centre mark
		var c := Vector2(x0 + w / 2.0, y0 + h / 2.0)
		draw_line(c - Vector2(18 * u, 0), c + Vector2(18 * u, 0), lc, 2.0 * u); draw_line(c - Vector2(0, 18 * u), c + Vector2(0, 18 * u), lc, 2.0 * u)

func _finder():
	finder_layer = CanvasLayer.new(); finder_layer.layer = 8; add_child(finder_layer)
	var f := FinderFrame.new(); f.fnt = Type.cam(); f.u = u
	f.set_anchors_preset(Control.PRESET_FULL_RECT); f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	finder_layer.add_child(f); finder_ui = f
	finder_layer.visible = false
	finder_cam = Camera3D.new(); finder_cam.fov = FINDER_FOV; finder_cam.near = 0.03
	finder_cam.attributes = CameraAttributesPractical.new()
	main.add_child(finder_cam)

# the small camcorder: a palm-sized body, the lens, the flip screen folded, a clamp under it
func _fixed_cam():
	if not ("--norecdot" in OS.get_cmdline_user_args()) and rec_glow == null: _rec_glow.call_deferred()
	fixed_cam = Node3D.new(); fixed_cam.name = "fixedcam"
	# silver, like the consumer camcorders of the time: a black one in her hand vanished into the dark of the print
	var dark := StandardMaterial3D.new(); dark.albedo_color = Color(0.62, 0.62, 0.6); dark.roughness = 0.35; dark.metallic = 0.5
	var mk = func(mesh: Mesh, mat: Material, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
		var mi := MeshInstance3D.new(); mi.mesh = mesh; mi.material_override = mat; mi.position = pos; mi.rotation = rot
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		fixed_cam.add_child(mi); return mi
	# the model: blender/camcorder.py build_small (godot/props/minicam.glb; ユーザー「主人公が持つカメラもクオリティアップ」
	# 2026-11-06). Raised .025 so the clamp's flat foot (.097 under the model's centre) sits where the old box clamp's did
	# (.072 under the origin)
	var ps: PackedScene = load("res://props/minicam.glb")
	if ps:
		var m3: Node3D = ps.instantiate(); m3.position = Vector3(0, 0.025, 0); fixed_cam.add_child(m3)
		for mi in m3.find_children("*", "MeshInstance3D", true, false): (mi as MeshInstance3D).gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	else:
		var body := BoxMesh.new(); body.size = Vector3(0.055, 0.065, 0.115)
		mk.call(body, dark, Vector3(0, 0.0, 0.0))
	var led := OmniLight3D.new(); led.name = "rec"; led.light_color = Color(1.0, 0.2, 0.08); led.light_energy = 0.0
	led.omni_range = 0.35; led.shadow_enabled = false; led.position = Vector3(0.012, 0.05, 0.08)
	fixed_cam.add_child(led)
	var dot := SphereMesh.new(); dot.radius = 0.0055; dot.height = 0.011   # 試作97: 8 mm was lost in the print (ユーザー「赤いランプ、つくようにしたい」)
	var dm := StandardMaterial3D.new(); dm.albedo_color = Color(0.25, 0.05, 0.03); dm.emission_enabled = true; dm.emission = Color(1, 0.2, 0.05); dm.emission_energy_multiplier = 0.0
	# 試作97: the tally on the front over the lens, and a second one on the back by the start button, the one she sees
	# when it sits on the rail facing the hall (in 96 one dot floated 14 mm over the top, from the boxed stand-in)
	var d := mk.call(dot, dm, Vector3(0.02, 0.053, -0.055)) as MeshInstance3D; d.name = "recdot"
	var d2 := mk.call(dot, dm, Vector3(0.012, 0.046, 0.067)) as MeshInstance3D; d2.name = "recdot2"
	d.visible = false; rec_dot = d2   # 2026-11-14: one dot (below)
	# 試作98 (ユーザー「見えなかった。カメラの後ろ側にいると見えない？」): the two dots sat in the model's skin. They go
	# where the model's box ends, 3 mm proud of it: the front over the lens, the back, and one on top that every side sees
	var bb := AABB(); var first := true
	for mi in fixed_cam.find_children("*", "MeshInstance3D", true, false):
		if mi == d or mi == d2: continue
		var tr := Transform3D.IDENTITY; var nd: Node = mi
		while nd and nd != fixed_cam:
			if nd is Node3D: tr = (nd as Node3D).transform * tr
			nd = nd.get_parent()
		var a: AABB = tr * (mi as MeshInstance3D).get_aabb()
		bb = a if first else bb.merge(a); first = false
	if not first:
		var top := bb.end.y + 0.003; var cx := bb.get_center().x
		d.position = Vector3(cx + bb.size.x * 0.3, top - 0.012, bb.position.z - 0.003)
		d2.position = Vector3(cx + bb.size.x * 0.3, top - 0.012, bb.end.z + 0.003)
		(fixed_cam.get_node("rec") as OmniLight3D).position = d2.position + Vector3(0, 0, 0.01)
	# 2026-11-14（ユーザー「赤いランプが変な場所にでてる。カメラに重なるカタチで。光は1つでOK」）：前・後ろ・上の3つの点と、
	# 0.35m 照らす光があった。残すのは、澪が見る後ろの1つだけ。光はその点のまわりだけ（壁に赤い染みを作らない）
	var rl := fixed_cam.get_node("rec") as OmniLight3D; rl.omni_range = 0.1
	main.add_child(fixed_cam)
	fixed_cam.global_position = g([-0.55, 3.92, 0.20 + 0.072])   # the middle of the apple box (at -.72, 3.81 it hung past the edge, 試作61)
	fixed_cam.rotation.y = 0.6

# 停電で目が暗くなっても（main.power_cut の tonemap_exposure 0）、録画の赤い点だけは見えている（ユーザー 2026-11-14）。
# 3D の光は露出で消えるので、点の見える所に、刷りの下（layer 9）で小さな赤を描く
var rec_dot: MeshInstance3D
class RecGlow extends Control:
	var st
	func _draw():
		if not ("--norecdot" in OS.get_cmdline_user_args()): _draw_eye(); return
		if st == null or not st.recording or st.rec_dot == null or not is_instance_valid(st.rec_dot) or not st.rec_dot.is_visible_in_tree(): return
		var env: Environment = st.main.env
		if env == null or env.tonemap_exposure > 0.6: return
		var cam := get_viewport().get_camera_3d()
		if cam == null or cam.is_position_behind(st.rec_dot.global_position): return
		var p := cam.unproject_position(st.rec_dot.global_position)
		var d := maxf(cam.global_position.distance_to(st.rec_dot.global_position), 0.3)
		var a := clampf((0.6 - env.tonemap_exposure) / 0.4, 0.0, 1.0)
		var r := clampf(5.0 / d, 2.0, 9.0) * get_viewport_rect().size.y / 1080.0
		draw_circle(p, r * 2.2, Color(0.9, 0.12, 0.04, 0.25 * a))
		draw_circle(p, r, Color(1.0, 0.25, 0.08, a))
	# 2026-12-09 プロデューサーの目の試し、2026-12-10 本体に（ユーザーが採った）：赤い点＝定点の目。点が点いていて、見る人が定点の画角の中にいて、
	# 間に物がなければ、距離によらず数ピクセルの橙で見える（本物のランプと同じ：見えるなら、撮られている）
	func _draw_eye():
		if st == null or st.fixed_cam == null or not is_instance_valid(st.fixed_cam) or not st.fixed_cam.is_inside_tree(): return
		var dmi := st.fixed_cam.get_node_or_null("recdot") as MeshInstance3D
		if dmi == null or not (dmi.material_override is StandardMaterial3D) or (dmi.material_override as StandardMaterial3D).emission_energy_multiplier <= 0.0: return
		var cam := get_viewport().get_camera_3d()
		if cam == null: return
		var fc: Node3D = st.fixed_cam
		var at: Vector3 = fc.global_position + Vector3(0, 0.05, 0)
		if "--recdotdbg" in OS.get_cmdline_user_args() and Engine.get_process_frames() % 120 == 0: print("RECDOT cam plan(%.2f, %.2f) y=%.2f fwd=%s viewer plan(%.2f, %.2f)" % [at.x + 4.8, at.z + 6.3, at.y, str(-fc.global_basis.z), cam.global_position.x + 4.8, cam.global_position.z + 6.3])
		if cam.is_position_behind(at): return
		var fwd := -fc.global_basis.z.normalized()
		var to := (cam.global_position - at).normalized()
		var ang := rad_to_deg(acos(clampf(fwd.dot(to), -1.0, 1.0)))
		var dbg := "--recdotdbg" in OS.get_cmdline_user_args()
		if dbg: print("RDBG ang=%.1f cam=%s" % [ang, str(cam.global_position)])
		# 2026-12-11（ユーザー、試作321 #5「見えるはずの位置からでもカメラの赤いランプが見えなくなるときがある」）: at 38° it went out
		# within a step to one side (the camera on the stair's rail, seen from under it). Full to 46°, fading out by 62°
		var lim0 := 38.0 if "--oldrecang" in OS.get_cmdline_user_args() else 46.0; var lim1 := 38.0 if "--oldrecang" in OS.get_cmdline_user_args() else 62.0
		if ang > lim1: return
		var fa := 1.0 if ang <= lim0 else 1.0 - (ang - lim0) / (lim1 - lim0)
		# 2026-12-10（本体に入れるとき）: hidden behind walls. The ray starts 45 cm out from the camera (the rail and the stair's own
		# walls hold it) and stops short of her (her own body is left out)
		var dist := cam.global_position.distance_to(at)
		if dist > 0.6:
			var q := PhysicsRayQueryParameters3D.create(at + to * 0.45, cam.global_position - to * 0.15)
			if st.player: q.exclude = [st.player.get_rid()]
			var hit := cam.get_world_3d().direct_space_state.intersect_ray(q)
			if dbg and not hit.is_empty(): print("RDBG hit ", hit.collider, " ", hit.collider.get_parent(), " at ", hit.position)
			if not hit.is_empty(): return
		var p := cam.unproject_position(at)
		if dbg: print("RDBG p=", p)
		if not get_viewport_rect().has_point(p): return
		var k := get_viewport_rect().size.y / 1080.0
		# ユーザー 2026-12-09「白い縁はなし、前のデザインで」：1回目の橙の点に戻す
		# 2026-12-20（ユーザー試作333「カメラの赤い光、もう少しぼやっと」）: no hard edge: rings that fade out from a small core
		for ring in [[26.0, 0.035], [20.0, 0.05], [15.0, 0.08], [11.0, 0.13], [8.0, 0.22], [5.5, 0.4], [3.5, 0.75]]:
			draw_circle(p, float(ring[0]) * k, Color(1.0, 0.424, 0.184, float(ring[1]) * fa))
	func _process(_dt): queue_redraw()
var rec_glow: RecGlow
func _rec_glow():
	var lay := CanvasLayer.new(); lay.layer = 9; add_child(lay)
	if not ("--norecdot" in OS.get_cmdline_user_args()): lay.layer = 11   # over the print, in its own orange ink (under the transcript)
	rec_glow = RecGlow.new(); rec_glow.st = self; rec_glow.set_anchors_preset(Control.PRESET_FULL_RECT); rec_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lay.add_child(rec_glow)

func _set_rec(on: bool):
	recording = on
	if rec_glow == null: _rec_glow()
	(fixed_cam.get_node("rec") as OmniLight3D).light_energy = 1.2 if on else 0.0
	var dm := (fixed_cam.get_node("recdot") as MeshInstance3D).material_override as StandardMaterial3D
	dm.emission_energy_multiplier = 16.0 if on else 0.0
	(finder_ui as FinderFrame).rec = on

# ================================================================ the one she talks to turns to her
# Only the neck and the head, a little (at most 32 degrees), and only while they talk with her; the 20 s loop of
# their bodies goes on underneath. Makoto stands with her back half to Mio, holding the bounce board: she turns from
# the waist up (spine, then neck; never the head bone, whose weights reach her jaw: NOTES.md), up to 60 degrees.
class Look extends SkeletonModifier3D:
	var target := Vector3.ZERO
	var w := 0.0
	var want := 0.0
	var v := Vector3.ZERO          # the face's forward, in the head bone's frame
	var head := -1
	var chain := [["neck_01", 0.4], ["head", 0.6]]   # bones from the root up, and each one's share of the turn
	var max_yaw := 0.56
	var yaw_now := 0.0
	var max_pitch := 0.0          # 試作291: >0 also tips the chain up/down to the eye (off by default; 4時 Makoto on the cellar stair)
	var lift := 0.0               # 試作304（#10）: the head raised this much more (rad) over the clip, eased in and out with w
	var bones: Array = []
	var props: Array = []          # [node, where it stands]: what she holds turns with her
	var carry := -1
	func hold(things: Array, bone: String):
		var sk := get_skeleton()
		carry = sk.find_bone(bone)
		if carry < 0: return
		for n in things: props.append([n, (n as Node3D).global_transform])   # [node, where it stands]
	func setup(fwd_world: Vector3):
		var sk := get_skeleton()
		head = sk.find_bone("head")
		bones = []
		for c in chain: bones.append([sk.find_bone(c[0]), c[1]])
		if head < 0: return
		var hb := sk.global_basis * sk.get_bone_global_pose(head).basis
		v = (hb.inverse() * fwd_world).normalized()
	func _process_modification():
		var sk := get_skeleton()
		if sk == null or head < 0 or v == Vector3.ZERO: return
		w = move_toward(w, want, get_process_delta_time() * 1.6)
		if w <= 0.001:
			for pr in props: (pr[0] as Node3D).global_transform = pr[1]
			return
		var gp := sk.get_bone_global_pose(head)
		var hw := sk.global_transform * gp
		var f := hw.basis * v; f.y = 0.0
		var to := target - hw.origin; to.y = 0.0
		if f.length() < 0.01 or to.length() < 0.01: return
		# 2026-11-29（ユーザー、試作300「真琴がぐにゃっとなる」、3時半の流し）: with Mio behind her she wrung her spine and neck the
		# whole 60° toward her, and the yaw jumped as Mio crossed her back. Someone well behind is not turned to; the turn eases
		var raw := f.normalized().signed_angle_to(to.normalized(), Vector3.UP)
		var aim := 0.0 if absf(raw) > max_yaw + 0.5 else clampf(raw, -max_yaw, max_yaw)
		yaw_now = move_toward(yaw_now, aim, get_process_delta_time() * 1.4)
		var yaw := yaw_now
		var e := w * w * (3.0 - 2.0 * w)
		var up_sk := (sk.global_basis.inverse() * Vector3.UP).normalized()
		for pair in bones:
			if pair[0] < 0 or pair[1] <= 0.0: continue
			var p := sk.get_bone_global_pose(pair[0])
			if pair[0] == carry:   # what she holds turns with this bone, about the bone's own root, as her arms do
				var piv := sk.global_transform * p.origin
				var r := Transform3D(Basis(Vector3.UP, yaw * e * pair[1]), Vector3.ZERO)
				for pr in props: (pr[0] as Node3D).global_transform = Transform3D.IDENTITY.translated(piv) * r * Transform3D.IDENTITY.translated(-piv) * pr[1]
			sk.set_bone_global_pose(pair[0], Transform3D(Basis(up_sk, yaw * e * pair[1]) * p.basis, p.origin))
		if max_pitch > 0.0 or lift > 0.0:
			var t3 := target - (sk.global_transform * sk.get_bone_global_pose(head)).origin
			var th := Vector3(t3.x, 0.0, t3.z)
			if th.length() > 0.05:
				var pit := clampf(atan2(t3.y, th.length()), -max_pitch, max_pitch) + lift
				var ax := (sk.global_basis.inverse() * th.normalized().cross(Vector3.UP)).normalized()
				for pair in bones:
					if pair[0] < 0 or pair[1] <= 0.0 or pair[0] == carry: continue
					var p2 := sk.get_bone_global_pose(pair[0])
					sk.set_bone_global_pose(pair[0], Transform3D(Basis(ax, pit * e * pair[1]) * p2.basis, p2.origin))

var looks := {}
var look_over := {}   # k -> Callable: where a scene has them look, whatever else goes on (take.gd)
var glance := {}   # k -> [looking at her, seconds left]
var look_eye := Vector3.ZERO   # stills (--lookfrom): where she turns to when the camera is elsewhere
func _lookers():
	for k in ["kiryu", "natsuki", "makoto", "taiga"]:
		if not main.S.has(k + "_node"): continue
		var sks: Array = main.S[k + "_node"].find_children("*", "Skeleton3D", true, false)
		if sks.is_empty(): continue
		var sk: Skeleton3D = sks[0]
		var lm := Look.new()
		if k == "makoto":
			# one spine bone: the reflector turns about it exactly. 2026-11-18（試作166 の感想「真琴の顔が動きでゆがむ」）: half of a
			# 60° turn in neck_01 alone twisted the skin of her jaw and face; the head takes its share as the others' does
			lm.chain = [["spine_03", 0.4], ["neck_01", 0.25], ["head", 0.35]]; lm.max_yaw = 0.6   # 試作304（#15「真琴の頭が動きとともに歪む」）: 60° wrung her hair and jaw; a third less
		elif k == "taiga" or k == "kiryu":
			# 試作304（#14「ここ、首がちょっと変？」、23時の扉の大河）: the turn to Mio was all in his neck and head; the chest takes
			# a share, as a man turning to look over his shoulder does
			lm.chain = [["spine_02", 0.15], ["spine_03", 0.25], ["neck_01", 0.25], ["head", 0.35]]; lm.max_yaw = 0.5
		sk.add_child(lm)
		var fwd := (sk.global_basis * Vector3(0, 0, 1)); fwd.y = 0.0
		lm.setup(fwd.normalized())
		if k == "makoto":
			# the reflector is the room's, not hers: without this her hands turned away and left it in the air (ユーザー指摘)
			var held: Array = []
			for mi in main.S.env_node.find_children("reflector*", "MeshInstance3D", true, false): held.append(mi)
			if main.lights.has("refl"): held.append(main.lights.refl)
			if not "--nohold" in OS.get_cmdline_user_args(): lm.hold(held, "spine_03")   # --nohold: the before, for stills
		looks[k] = lm

# 試作315 #19（ユーザー「6章の始まり、左上のテキスト、前からの修正が未だに反映されていない」）: ch6 runs its own
# _process and never called _update_looks, so its mission line (the motive ◇ among them) was never shown. ch8 is not Mio's view (281)
var mission_off := false   # (暗箱: an errand done with does not stand over the dark she is looking at)
# 2026-12-31（採点「用の済んだ字を早く消す」、ユーザー「すべて直しましょう」）: the errand stood at the top left all through the taping and the
# boarding. It is read once and goes; it comes back, once, when she has stood with nothing in her hands for a while (she may have
# forgotten it), or has walked about for long without getting anywhere. --oldmis: as it was
const MIS_IDLE := 9.0
const MIS_LONG := 40.0
var mis_on := true        # the line is being shown (or waits for the page to be free)
var mis_seen := 0.0       # how long it has been readable this time
var mis_still := 0.0      # stood still, free, her hands empty
var mis_away := 0.0       # since it went
var mis_a := 0.0
var mis_at := Vector3.INF
func _hands_busy() -> bool:
	if ham_on or is_instance_valid(board_hand): return true
	var h = get("hw")
	return h != null and is_instance_valid(h) and bool(h.get("on"))
func _mission_vis():
	if mission_box == null: return
	var free := mission != "" and not mission_off and tes_box.get_child_count() == 0 and mission_top
	if "--oldmis" in OS.get_cmdline_user_args(): mission_box.visible = free; return
	var dt := get_process_delta_time()
	if mis_on:
		if free and mis_a > 0.5: mis_seen += dt
		if mis_seen > clampf(mission.length() / 7.0 + 2.5, 5.0, 8.0): mis_on = false; mis_still = 0.0; mis_away = 0.0
	elif mission != "":
		var busy := mode != FREE or _hands_busy()
		if mis_at.distance_to(player.global_position) > 0.25 or busy or Input.is_anything_pressed(): mis_still = 0.0; mis_at = player.global_position
		else: mis_still += dt
		if not busy: mis_away += dt
		if mis_still > MIS_IDLE or (mis_away > MIS_LONG and not busy): mis_on = true; mis_seen = 0.0
	mis_a = move_toward(mis_a, 1.0 if free and mis_on else 0.0, dt / (0.4 if mis_on else 1.0)) if free else 0.0
	mission_box.visible = free and mis_a > 0.01
	mission_box.modulate.a = mis_a

func _update_looks():
	# 試作127（ユーザー「5箇所貼ったら…「最後に、玄関を見ました。」を左上に表示させる。※左上表示されないこともしばしば」）:
	# the chapters (ch3, ch5, 22時) run their own _process and never set this: the line showed only where a page left it on.
	# Every chapter calls _update_looks each frame
	# 試作281（ユーザー「陽太パート。左上の文字は澪の独白にしたいから、陽太のやるべきことは別の方法で示したい」）: the top left is
	# Mio's alone. In 去年の夏 what Yota is up to is on his storyboard (Tab) and in his own mouth, not there (mission_top)
	_mission_vis()
	var eye: Vector3 = look_eye if look_eye != Vector3.ZERO else (player.get_node("Head/Camera") as Camera3D).global_position
	for k in looks:
		var lm: Look = looks[k]
		lm.target = eye
		lm.want = 1.0 if (mode == TALK and talk_with == k and not "--nolook" in OS.get_cmdline_user_args()) else 0.0   # --nolook: stills, the pose before she turns
		# 試作281（ユーザー「もう少しみんながラジオに聞き耳を立てているように」）: while the radio speaks, the ones not talking to her
		# turn their heads to it (the set where it stands or in her hands)
		if radio_on and is_instance_valid(radio) and lm.want < 0.5:
			lm.target = radio.global_position; lm.want = 0.9
		# 試作304（#10「夏希がしゃべるときずっとスマホ見てるの不自然。台詞のタイミングで顔を上げる」）: on her own lines she
		# lifts her eyes from the phone to the one she talks to (Mio's eye), and goes back to it after
		# 2026-12-11（ユーザー、試作321 #13「桐生が生きているキャラに見えない」）: out of talk they stood as if she were not there.
		# Someone standing within 3.5 m of her glances at her now and then (2.5 to 5 s, then away 3 to 8 s), a little (--noglance)
		if lm.want < 0.5 and not "--nolook" in OS.get_cmdline_user_args() and not "--noglance" in OS.get_cmdline_user_args() and not main.walking(k):
			var rg: Node3D = main._rig_of(k)
			var gl: Array = glance.get(k, [false, randf_range(1.0, 4.0)])
			gl[1] -= get_process_delta_time()
			if gl[1] <= 0.0: gl[0] = not gl[0]; gl[1] = randf_range(2.5, 5.0) if gl[0] else randf_range(3.0, 8.0)
			glance[k] = gl
			if gl[0] and rg.is_visible_in_tree() and rg.global_position.distance_to(player.global_position) < 3.5:
				lm.target = eye; lm.want = 0.6
		# 2026-12-21（ユーザー、試作338「人間が人間らしい動き」）: while someone else talks, the others near them turn to the one
		# talking (not to Mio, not into the air). --nolook covers this too
		var tn := String(main.talk_now)
		if lm.want < 0.5 and tn != "" and tn != k and main.S.has(tn + "_node") and not "--nolook" in OS.get_cmdline_user_args():
			var sr: Node3D = main._rig_of(tn); var mr: Node3D = main._rig_of(k)
			if sr.is_visible_in_tree() and mr.is_visible_in_tree() and sr.global_position.distance_to(mr.global_position) < 5.0:
				lm.target = sr.global_position + Vector3(0, 1.5, 0); lm.want = 0.7
		if k == "natsuki":
			var speaking: bool = mode == TALK and WHO_KEY.get(String(cur.get("who", "")), "") == "natsuki"
			lm.lift = 0.42 if ch2 else 0.0   # (kept while w eases out, so the head comes down smoothly; 20時 only, where she reads her phone)
			if speaking and lm.want < 0.5: lm.target = eye; lm.want = 1.0
		if look_over.has(k): lm.target = (look_over[k] as Callable).call(); lm.want = 1.0

# ================================================================ where the camera would rest
func _rest_for(eye: Vector3, dir: Vector3) -> Dictionary:
	# along her reach (25 cm to 1.4 m out), the first thing near the line that a camera could sit on
	var best := {"ok": false}
	var tt := 0.25
	while tt <= 1.4 and not best.ok:
		var want := eye + dir * tt
		var lim := 0.12 + tt * 0.08
		for r in RESTS:
			var p := Vector3.ZERO; var what := ""
			match r[0]:
				"rail":
					var a := g(r[1]); var b := g(r[2])
					var ab := b - a; var t: float = clamp((want - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
					p = a + ab * t; what = "手すり"
				"point":
					p = g(r[1]); what = "親柱"
				"box":
					var c := g(r[1]); var h: Array = r[2]
					p = Vector3(clamp(want.x, c.x - h[0], c.x + h[0]), c.y, clamp(want.z, c.z - h[1], c.z + h[1])); what = "台"
			var dd := p.distance_to(want)
			if dd < lim: best = {"ok": true, "pos": p, "what": what}; lim = dd
		tt += 0.05
	return best

# ================================================================ per frame
func _process(dt):
	if guestbook and guestbook.visible and has_flag("guestbook_hidden"): guestbook.visible = false   # 閉じて、棚の奥に戻した
	t_now += dt
	if main.card.visible: return
	_demo_tick(dt)
	(finder_ui as FinderFrame).tc = "0:%02d:%02d" % [int(t_now / 60.0) % 60, int(t_now) % 60]
	finder_ui.queue_redraw()
	if mode == END: _end_tick(dt); return
	if ham_on: _ham_tick(dt)
	if board_hand: board_hand.tick(dt)
	if house: _house_tick(dt)
	if ch2: _radio_tick(dt)
	# the head and the camera
	var head: Node3D = player.get_node("Head")
	var cam: Camera3D = head.get_node("Camera")
	var eye: Vector3 = cam.global_position
	var dir: Vector3 = -cam.global_transform.basis.z
	if finder and holding_cam:
		# the spot is chosen when she lifts it to her eye (where she is looking then); after that she only aims it
		if not finder_rest.get("ok", false): finder_rest = _rest_for(eye, dir)
		var p: Vector3 = finder_rest.pos if finder_rest.get("ok", false) else eye + dir * 0.3
		finder_cam.global_transform = Transform3D(Basis.from_euler(Vector3(player.pitch, player.yaw, 0.0), EULER_ORDER_YXZ), p)
		finder_cam.current = true
	elif ham_on and is_instance_valid(ham_cam):
		ham_cam.current = true   # 試作281: this line took the hammer's cut back to her eye every frame
	else:
		cam.current = true
	finder_layer.visible = finder and holding_cam
	_fin_page(finder and holding_cam)
	# 2026-11-14（ユーザー「カメラを覗くと家の外の杉の木が消える」）：のぞく位置は手すりや壁ぎわで、壁の遮蔽の箱（main._house_cheaper）の
	# 中や裏に入り、窓の外の杉が隠れていた。のぞいている間は遮蔽を切る
	var occ: bool = not (finder and holding_cam) and not main.ARGS.has("noocc")
	if main.get_viewport().use_occlusion_culling != occ: main.get_viewport().use_occlusion_culling = occ
	board_layer.visible = board_up and has_board
	if board_layer.visible: _place_board()
	# the camera in the hand: low on the right, as she carries it
	if holding_cam:
		var hand := cam.global_transform * Transform3D(Basis.from_euler(Vector3(0.12, 0.95, 0.04)), Vector3(0.2, -0.14, -0.42))
		fixed_cam.global_transform = hand
		fixed_cam.visible = not finder
		if OS.get_cmdline_user_args().has("--storydbg"): print("HELD ", fixed_cam.global_position, " cam ", cam.global_position, " vis ", fixed_cam.is_visible_in_tree())
	# what she is looking at
	if ham_on:   # 試作281: the hammer's key stayed blank in 280 (the line below cleared it every frame)
		note_lb.text = "" if ham_any else T(HAM_KEY)
	elif board_hand and board_hand.on and mode == FREE:
		note_lb.text = board_hand.note()
	elif mode == FREE:
		focus = _focus(eye, dir)
		if holding_radio:
			note_lb.text = T("［マウスで目盛りを合わせる］") if radio_up else ""
		elif finder and holding_cam:
			note_lb.text = T("［Ｅ　%sに置く］") % T(finder_rest.what) if finder_rest.get("ok", false) else T("［ここには置けない］")
		elif focus != "":
			var it = items[focus]
			note_lb.text = "［%s］" % T(it.name)
		else:
			note_lb.text = ""
	else:
		note_lb.text = ""
	if mode == TALK: _talk_tick(dt)
	_update_looks()
	player.move_enabled = (mode == FREE) and not (board_hand and board_hand.on)
	# who is talking moves their mouth (main.gd _update_faces)
	main.talk_now = _speaking(dt) if mode == TALK and cur.has("who") else ""
	main.story_talking = (mode == TALK)

# 試作282（ユーザー「口を閉じているからか喋っているように見えない」、車の夏希）: the mouth moved only while the line was typed
# (24 or 15 letters a second, under a second for most lines) and stood shut while it was read. It moves for as long as the
# line takes to say: about 7.5 letters a second
var speak_lb: Object = null
var speak_t := 0.0
func _speaking(dt: float) -> String:
	if not cur.has("text"): return ""
	if cur_lb != speak_lb: speak_lb = cur_lb; speak_t = 0.0
	speak_t += dt
	var n := String(cur.text).replace("\n", "").replace("\u200b", "").length()
	return String(cur.get("who_key", "")) if speak_t < n / 7.5 + 0.2 else ""

# 試作281（ユーザー「アクションできるオブジェクトなのに［E］が表示されないことがしばしば」「他でもないか確認して」）:
# one rule for "she is looking at it" everywhere. A thing low by the floor is 1.3 m under the eye; measured straight,
# its height used up most of the reach, and she had to stand over it. The height counts for less, and a low thing takes
# a wider look (it is small in the eye). ch6.gd _pick_target was the first
# 2027-01-01（ユーザー「すべて直しましょう」、遊んだ記録 3・7）: a door is looked at anywhere on its leaf, not only at one point of it (from the
# stair her level eyes were on the door's top, and the point was 50° under them). c the leaf's middle, hw / hh its halves (m, along
# x / z as `along`), reach on the floor. --oldpanel: one point, as before
func _panel_ok(c: Vector3, hw: float, hh: float, reach: float, deg: float, along := Vector3.RIGHT) -> bool:
	var cam := player.get_node("Head/Camera") as Camera3D
	if absf(c.y - cam.global_position.y) > 2.3: return false
	for i in range(-2, 3):
		for j in range(-3, 4):
			var to := c + along * (hw * i / 2.0) + Vector3.UP * (hh * j / 3.0) - cam.global_position
			if Vector2(to.x, to.z).length() < reach and (-cam.global_basis.z).angle_to(to) < deg_to_rad(deg): return true
	return false

func _aim_ok(to: Vector3, reach: float, deg: float) -> bool:
	var cam := player.get_node("Head/Camera") as Camera3D
	if absf(to.y) > 2.1: return false   # 2026-12-29（ユーザー、版381「二階にいてもテープを貼るが出てくる」）: it is on another floor
	var dist := Vector3(to.x, to.y * 0.45, to.z).length()
	var d := deg + (8.0 if to.y < -0.8 else 0.0)
	return dist < reach and (-cam.global_basis.z).angle_to(to) < deg_to_rad(d)

# a small thing in the rooms: only when its lines are there, and only from its own room (no wall between)
func _more_look(k: String, p: Vector3, r: float, nm: String, block: String):
	if D.has(block): items[k] = {"pos": p, "r": r, "kind": "look", "name": nm, "block": block}
func _walled(eye: Vector3, p: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(eye, p + (eye - p).normalized() * 0.45); q.exclude = [player.get_rid()]   # (the last 45 cm may be the thing's own box)
	return not main.get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func _focus(eye: Vector3, dir: Vector3) -> String:
	var best := ""; var best_s := 9.0
	for k in items:
		var it = items[k]
		if k == "fixedcam" and (holding_cam or cam_placed or not has_board): continue
		if ch2 and k != "radio": continue          # after the power goes there is only the radio
		if house and k == "taiga" and taiga_moving: continue
		var to: Vector3 = it.pos - eye
		var d := Vector3(to.x, to.y * 0.45, to.z).length()   # 試作281: the height counts for less (_aim_ok)
		var lim := 2.6 if it.kind == "talk" or k == "w_cellar" else 1.9   # the cellar window: from the porch stair, a step above it
		if d > lim: continue
		var ang := acos(clamp(to.normalized().dot(dir), -1.0, 1.0))
		var allow: float = atan2(it.r, d) + 0.05
		if ang > allow: continue
		if it.has("block") and (_walled(eye, it.pos) or not main.own_side(k, eye, it.pos)): continue
		var s := ang / allow + d * 0.15
		if k == "taiga" and items.has("w_cellar") and taiga_at == "out": s += 0.6   # 試作281: he crouches beside the window she came to board; the window wins where both are in the look
		if s < best_s: best_s = s; best = k
	# the camera she set down can be picked up again
	if cam_placed and not cam_ok:
		var to2 := fixed_cam.global_position - eye
		if to2.length() < 1.6 and acos(clamp(to2.normalized().dot(dir), -1.0, 1.0)) < atan2(0.12, to2.length()) + 0.06:
			items["placed"] = {"pos": fixed_cam.global_position, "r": 0.12, "kind": "take", "name": "定点のカメラ"}
			return "placed"
	return best

# ================================================================ input
func _unhandled_input(e):
	if main.card.visible or mode == END: return
	if board_hand and board_hand.on and mode == FREE and board_hand.input(e): return
	if take and mode == FREE and take.input(e): return
	if e is InputEventMouseMotion and radio_up and mode == FREE and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		tune = clamp(tune + e.relative.x * 0.00035, 0.0, 1.0)   # the whole band is about 2900 px of the mouse
		return
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_E: _press()
		elif e.keycode == KEY_TAB: board_up = not board_up
		elif mode == TALK and cur.has("choose") and e.keycode in [KEY_W, KEY_UP]: _move_choice(-1)
		elif mode == TALK and cur.has("choose") and e.keycode in [KEY_S, KEY_DOWN]: _move_choice(1)
		elif mode == TALK and e.keycode in [KEY_SPACE, KEY_ENTER]: _press()
	elif e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_RIGHT:
			if holding_radio: radio_up = e.pressed   # also while a line is on screen (the line that says to right-click): it comes up when the line closes (試作33「顔の前に来なかった」)
			else: _set_finder(e.pressed)
		elif radio_up and mode == FREE and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			tune = clamp(tune + (0.0015 if e.button_index == MOUSE_BUTTON_WHEEL_UP else -0.0015), 0.0, 1.0)
		elif e.pressed and e.button_index == MOUSE_BUTTON_LEFT and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: _press()
		elif e.pressed and mode == TALK and cur.has("choose") and e.button_index == MOUSE_BUTTON_WHEEL_UP: _move_choice(-1)
		elif e.pressed and mode == TALK and cur.has("choose") and e.button_index == MOUSE_BUTTON_WHEEL_DOWN: _move_choice(1)

func _set_finder(on: bool):
	finder = on and holding_cam and mode == FREE
	finder_rest = {}

func _press():
	if ham_on: _ham_press(); return
	if mode == TALK: _advance(); return
	if board_hand and board_hand.on: return   # (her hands are on the board: boarding.gd reads E itself)
	if mode != FREE: return
	if finder and holding_cam:
		if finder_rest.get("ok", false): _place()
		return
	if focus == "": return
	var it = items[focus]
	if house and focus.begins_with("g_"): _gen_use(focus); return
	if house and focus.begins_with("w_"): _board_use(focus); return
	if house and focus == "nails": _nails_take(); return
	if house and focus == "taiga" and board_hand and board_hand.pre_on and nails_have and not taiga_moving:   # to him or to the window: the same
		for k in items: if String(k).begins_with("w_") and k != "w_cellar": _board_use(k); return
	match focus:
		"placed": _pick_up_again()
		"fixedcam": _take_cam()
		"radio":
			if ch2: _take_radio()
			else: talk_with = ""; _start(_conversation("radio"))
		_:
			talk_with = focus if items[focus].kind == "talk" else ""
			_start(_conversation(focus))

# ================================================================ the puzzle
func _take_cam():
	holding_cam = true
	_start(B("カメラ.取る") if not talked.has("cam_hint") else [])
	talked["cam_hint"] = true

func _pick_up_again():
	cam_placed = false; holding_cam = true; items.erase("placed")

func _place():
	finder = false
	holding_cam = false; cam_placed = true
	var p: Vector3 = finder_rest.pos
	fixed_cam.visible = true
	fixed_cam.global_transform = Transform3D(Basis.from_euler(Vector3(player.pitch, player.yaw, 0.0), EULER_ORDER_YXZ), p + Vector3(0, 0.0, 0))
	placed = {"pos": p, "yaw": player.yaw, "pitch": player.pitch}
	talk_with = "kiryu"
	tries += 1
	_start(_judge())

func _target_angles() -> Array:
	var tp := g(TARGET_POS); var tl := g(TARGET_LOOK)
	var d := (tl - tp).normalized()
	return [atan2(-d.x, -d.z), asin(d.y)]

func _judge() -> Array:
	var tp := g(TARGET_POS)
	var ta := _target_angles()
	var dp: Vector3 = placed.pos - tp
	var dyaw := wrapf(placed.yaw - ta[0], -PI, PI)
	var dpitch: float = placed.pitch - ta[1]
	var horiz := Vector2(dp.x, dp.z).length()
	print("STORY judge try %d horiz %.2f dz %.2f yaw %.1f pitch %.1f" % [tries, horiz, dp.y, rad_to_deg(dyaw), rad_to_deg(dpitch)])
	var k := B("カメラ.見る")
	if horiz < 0.5 and abs(dp.y) < 0.32 and abs(dyaw) < deg_to_rad(13) and abs(dpitch) < deg_to_rad(11):
		cam_ok = true
		return k + B("カメラ.合格")
	if tries >= 4 and horiz > 0.5: k += B("カメラ.ヒント手すり")
	elif dp.y < -0.32: k += B("カメラ.低い")
	elif horiz > 0.5: k += B("カメラ.場所が違う")
	elif abs(dyaw) >= deg_to_rad(13): k += B("カメラ.向き", "右" if dyaw > 0 else "左")
	elif dpitch > 0: k += B("カメラ.上向き")
	else: k += B("カメラ.下向き")
	# 試作282（ユーザー「カメラ拾い直すとき、カメラがどこにあるかがわからない」）: the small camera on the dark rail was hard
	# to find again. When Kiryu has said what is wrong she takes it back in her hand herself (no ［拾い直す］ to look for)
	repick_after = true
	return k

# ================================================================ conversations
func _conversation(key: String) -> Array:
	if key == "taiga" and boards_wait and not taiga_moving: return B("板.受け取る" if BOARD_WINS != 1 else "板.釘は下")   # 試作282; 2026-12-22 he sends her for the nails
	var n: int = talked.get(key, 0); talked[key] = n + 1
	if key.begins_with("m_") and items.has(key) and items[key].has("block"): return B(String(items[key].block))
	if house: return _house_conv(key, n)
	match key:
		"kiryu":
			if not has_board: return B("桐生.頼む")
			if cam_ok and not recording: return B("桐生.録画まだ")
			if not holding_cam and not cam_placed: return B("桐生.カメラは箱")
			return B("桐生.探して")
		"natsuki": return B("夏希.一回目" if n == 0 else "夏希.二回目から")
		"makoto":
			# 2026-11-20: if the guestbook is still out, she has read it: the first time Mio speaks to her, that comes first
			if main.SCENE == "house" and not has_flag("guestbook_hidden") and not has_flag("mk_guestbook"):
				set_flag("mk_guestbook"); talked[key] = n
				return B("真琴.宿帳")
			return B(["真琴.一回目", "真琴.二回目", "真琴.三回目から"][min(n, 2)])
		"taiga": return B("大河.一回目" if n == 0 else "大河.二回目から")
		"tape": return B("調べる.テープ")
		"camcorder": return B("調べる.桐生のカメラ")
		"fresnel": return B("調べる.照明")
		"note": return B("調べる.貼り紙")
		"shoes": return B("調べる.靴")
		"radio": return B("調べる.ラジオ")
		"deer": return B("調べる.鹿")
		"stove": return B("調べる.ストーブ")
		"proj": return B("調べる.映写機")
		"screen": return B("調べる.スクリーン")
		"guestbook":
			items.erase("guestbook"); focus = ""   # one look: the page is read once
			return B("宿帳.見る")
	return []

const WHO_KEY := {"桐生": "kiryu", "夏希": "natsuki", "真琴": "makoto", "大河": "taiga"}

func _start(entries: Array):
	if entries.is_empty(): return
	script_q = entries.duplicate(true)
	if fade_tw and fade_tw.is_valid(): fade_tw.kill()
	lines_box.modulate.a = 1.0; tes_box.modulate.a = 1.0
	print("STORY start ", focus, " t=%.1f" % t_now)
	mode = TALK
	_clear_page()
	named.clear(); last_who = ""
	rrow = {}
	radio_up = false
	_next()

var falter_next := false      # ＞falter: her next line stops once, at its 「……」, before she can go on
const FALTER := 0.8
var nod_hold := false
var hush_next := false
func _next():
	if nod_hold: return
	if script_q.is_empty():
		mode = FREE; cur = {}
		if repick_after and cam_placed and not cam_ok:
			repick_after = false; _pick_up_again(); preload("res://scripts/sound.gd").one(self, "tripod_bump", -18.0, fixed_cam.global_position)
		if ch2 and holding_radio: return
		if lines_box.get_child_count() > 0 or tes_box.get_child_count() > 0:
			fade_tw = create_tween().set_parallel(true)
			fade_tw.tween_property(lines_box, "modulate:a", 0.0, 1.6).set_delay(1.2)
			fade_tw.tween_property(tes_box, "modulate:a", 0.0, 1.6).set_delay(1.2)
			fade_tw.chain().tween_callback(func(): _clear_page(); lines_box.modulate.a = 1.0; tes_box.modulate.a = 1.0)
		return
	cur = script_q.pop_front()
	if cur is Dictionary and cur.has("if") and not has_flag(String(cur["if"])): _next(); return
	if demo_on: print("SAY %s%s" % [(String(cur.who) + "：") if cur.has("who") else "", str(cur.get("text", cur.get("note", cur.get("choose", cur.get("do", ("◇" + String(cur.mission)) if cur.has("mission") else "")))))])   # the unattended playthrough leaves what was said in the log
	if cur.has("text"): cur.text = _wrap_row(Tw(cur.text))
	typed = 0.0; wait_after = 0.0; read_t = 0.0
	if cur.has("do"):
		var d := String(cur.do)   # (_do may start another block and replace cur: 試作277 の通しで silence_nail・silence)
		# 試作282（ユーザー「「ゾンビなんていない」の台詞、ここもっと立たせたい」）: ＞hush clears the foot, holds a silence,
		# and the next line comes alone, a size larger, and stays
		# 試作304（#25「文字大きくするのは露骨すぎるから避けたい。間で効かせたい」）: the same size as every line; the silence
		# before it is longer instead, and it stays alone as before
		if d == "hush":
			_clear_page(); named.clear(); last_who = ""; hush_next = true
			nod_hold = true
			get_tree().create_timer(3.4).timeout.connect(func():
				nod_hold = false
				if mode != END: _next())
			return
		if d == "falter": falter_next = true; _next(); return
		_do(d)
		# 試作277（ユーザー「首を振ってから「そっか」にする」「首を振ってから、真琴の台詞を表示」）：首を振る・うなずくは、
		# 振り終えてから次の行へ。The head's shake or nod is over before the next line comes.
		if d in ["shake", "nod"]:
			nod_hold = true
			get_tree().create_timer(0.95).timeout.connect(func():
				nod_hold = false
				if mode != END: _next())
			return
		if mode != END: _next()
		return
	if cur.has("mission"):
		_set_mission(String(cur.mission)); _next(); return
	if cur.has("note"):
		var r = _line_row("", cur.note, 22, "note"); cur_lb = r[1]; typed = 999.0; return
	if cur.has("choose"):
		choice_lbs = []; choice_idx = 0
		for i in range(cur.choose.size()):
			var r = _line_row("", cur.choose[i], SAY_SIZE, "choose")
			choice_lbs.append(r[1])
		# 試作97: _line_row fades every row but the last one; the choices are all "now" (in 96 the first two were
		# faded by their rows, so the one chosen did not read white: ユーザー「選択しているものが白くならない」)
		for lb in choice_lbs: ((lb as Control).get_parent() as Control).modulate.a = 1.0
		_show_choice(); _choice_place()
		return
	cur["who_key"] = WHO_KEY.get(cur.who, "")
	if ch2 and cur.who_key != "": talk_with = cur.who_key
	var r2 = _line_row(cur.who, "", SAY_SIZE, "testimony" if cur.get("testimony", false) else "say")
	cur_lb = r2[1]
	if falter_next:
		falter_next = false
		var fi := maxi(String(cur.text).find("…", 1), String(cur.text).find("...", 1))   # (the English: "...")
		if fi > 0: cur["falter"] = fi; cur["falter_t"] = FALTER
	if hush_next: hush_next = false; cur["hush"] = true   # it stays a while alone (_talk_tick)

# 試作281（別のスレッド「選ぶ行は人物と明るい所を避けた位置に」：車の明るい窓、零時半の真琴の胸）: when the choices come,
# the lines slide sideways to where the frame is darkest and no one stands. Candidates along the foot (the middle first);
# each scored by the picture's brightness under it and by the people over it. Back to the middle with the next line
var choice_dx := 0.0
var mission_top := true   # 試作281: false in 去年の夏 (ch7.gd)
func _choice_place():
	# 試作282（ユーザー「車内シーン、選択肢が左下に出ている。会話がセンター下に出ていないものすべて点検」）: every line and every
	# choice sits at the bottom centre. The sideways move of 281 (away from people and bright glass) is off; the shadow under the
	# letters does that work. --choiceplace brings it back for comparison
	if not OS.get_cmdline_user_args().has("--choiceplace"): _choice_unplace(); return
	if lines_box == null or not is_instance_valid(lines_box): return
	await get_tree().process_frame
	if not cur.has("choose") or cur.get("chosen", false): return
	var vp := get_viewport(); var W := vp.get_visible_rect().size.x; var H := vp.get_visible_rect().size.y
	var bw := 0.0
	for c in lines_box.get_children(): bw = maxf(bw, (c as Control).get_combined_minimum_size().x)
	var bh := lines_box.size.y
	if bw <= 0.0 or bh <= 0.0: return
	bw += 40.0 * u
	var y1 := H - 64.0 * u; var y0 := y1 - bh
	var img: Image = null
	if DisplayServer.get_name() != "headless":
		img = vp.get_texture().get_image()
		if img: img.resize(96, int(96.0 * H / W), Image.INTERPOLATE_BILINEAR)
	var cam := vp.get_camera_3d()
	var people := []
	if cam and main:
		for k in ["mio", "kiryu", "natsuki", "makoto", "taiga"]:
			if not main.S.has(k + "_node"): continue
			var rig: Node3D = main._rig_of(k)
			if rig == null or not rig.is_visible_in_tree(): continue
			var lo := Vector2(INF, INF); var hi := Vector2(-INF, -INF); var any := false
			for h in [0.1, 0.9, 1.6]:
				for sx in [-0.28, 0.28]:
					var p: Vector3 = rig.global_position + Vector3.UP * h + cam.global_basis.x * sx
					if cam.is_position_behind(p): continue
					var q := cam.unproject_position(p); lo = lo.min(q); hi = hi.max(q); any = true
			if any: people.append(Rect2(lo, hi - lo))
	var best := 0.0; var bs := INF
	for f in [0.0, -0.18, 0.18, -0.3, 0.3]:
		var cx: float = W * 0.5 + W * float(f)
		var r := Rect2(cx - bw * 0.5, y0, bw, bh)
		if r.position.x < W * 0.03 or r.end.x > W * 0.97: continue
		var lum := 0.5
		if img:
			var sum := 0.0; var n := 0
			var ix0 := int(r.position.x / W * img.get_width()); var ix1 := int(r.end.x / W * img.get_width())
			var iy0 := int(r.position.y / H * img.get_height()); var iy1 := int(r.end.y / H * img.get_height())
			for iy in range(clampi(iy0, 0, img.get_height() - 1), clampi(iy1, 1, img.get_height())):
				for ix in range(clampi(ix0, 0, img.get_width() - 1), clampi(ix1, 1, img.get_width())):
					var c := img.get_pixel(ix, iy); sum += c.get_luminance(); n += 1
			if n > 0: lum = sum / n
		var over := 0.0
		for pr in people:
			var ov := r.intersection(pr)
			if ov.has_area(): over += ov.get_area() / r.get_area()
		var score: float = lum + 1.5 * over + 0.12 * absf(float(f))
		if score < bs: bs = score; best = float(f)
	choice_dx = W * best
	lines_box.offset_left = choice_dx; lines_box.offset_right = choice_dx
	if demo_on: print("CHOICE place %.2f" % best)

func _choice_unplace():
	if choice_dx == 0.0 or lines_box == null: return
	choice_dx = 0.0; lines_box.offset_left = 0.0; lines_box.offset_right = 0.0

# 2026-12-28（採点 版380 の提案4「選んでいない返事が、明るい床に沈む」、第6章の警察官）: the letters of the ones not picked are a
# little stronger, and the soft ink that Type.band lays where the print is light is deeper under a choice. No outline, no plate
const CHOICE_OFF := 0.64
const CHOICE_BAND := 0.52
func _show_choice():
	for i in range(choice_lbs.size()):
		var lb: Label = choice_lbs[i]
		lb.add_theme_color_override("font_color", paper if i == choice_idx else Color(paper.r, paper.g, paper.b, CHOICE_OFF))   # 試作278: .38 → .42 with the darker pool under it (Type.Soft kk): read over the bright glass, and still apart from the one picked
		# 試作279（独立レビュー「車の選択肢、どれを選んでいるか見分けられない」）: over the bright windscreen the letters' own
		# brightness does not tell; the pool under them does: the one picked sits in a dark pool, the others in a light one

# 試作281（ユーザー「選択肢が選べない時がある」、第5章の台所）: ch5.gd and ch8.gd take their own input and never moved
# the choice. One handler for them: W/S, the arrows, the wheel. True when it took the event
func _choice_input(e) -> bool:
	if mode != TALK or not cur.has("choose"): return false
	var d := 0
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode in [KEY_W, KEY_UP]: d = -1
		elif e.keycode in [KEY_S, KEY_DOWN]: d = 1
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP: d = -1
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN: d = 1
	if d == 0: return false
	_move_choice(d); get_viewport().set_input_as_handled(); return true

func _move_choice(d: int):
	if cur.get("chosen", false): return
	choice_idx = posmod(choice_idx + d, choice_lbs.size()); _show_choice()

# 試作278（ユーザー点検3「顔は作品の中の明かりで照らす」2026-11-23）: at night the faces fell to silhouettes. The phone in
# the hand is the light: a narrow cone from its screen up to the face only (the screen's own omni at 0.025 stays: wider,
# it lit the whole body white, 試作97). It follows the hand and the head each frame. No phone in the hand: nothing.
class FaceLight extends SpotLight3D:
	var sk: Skeleton3D
	var head := -1
	var src: Node3D
	var said := 0.0
	func _process(dt):
		if not is_instance_valid(sk) or not is_instance_valid(src) or head < 0: visible = false; return
		var hp: Vector3 = sk.global_transform * sk.get_bone_global_pose(head).origin + Vector3(0, 0.1, 0)
		var from: Vector3 = src.global_position
		visible = src.is_visible_in_tree() and from.distance_to(hp) > 0.05
		said += dt
		if said > 5.0: said = -1e9; print("STORY face_light on=%s from=%s head=%s" % [visible, from, hp])
		if visible: look_at_from_position(from, hp, Vector3.UP if absf((hp - from).normalized().y) < 0.95 else Vector3.RIGHT)

# 試作291（批評 5-5「夜の顔が影に沈む」、ユーザー OK 2026-11-25「それですすめて」）: on a few lines only (0時 大河, 1時 真琴,
# 4時 真琴; 2時 桐生 has his camera's screen), a light that is in the scene - a candle, a phone - is turned onto the face of
# whoever speaks, for that line, and goes again after it. The rest of the night keeps its dark, so the face is the event
# check stills only: --skipto=<s> draws the scene small until t_now reaches s; --faceshot=<png> saves one frame 1.6 s into
# the first line's face light (or where it would be, with --noface) and quits
var skip_to := -1.0
var shot_at := -1.0   # --shotat=<s> --faceshot=<png>: the same still at a set time (scenes with no face light)
func _save_shot(out: String):
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out); print("STORY faceshot ", out)
	if "--clothab" in OS.get_cmdline_user_args() and main.riso != null:
		# and the same frame printed with cloth_blue on (before / after in one run)
		for k in [[1.0, "_b"], [2.0, "_c"]]:
			main.riso.set_shader_parameter("cloth_blue", k[0])
			for i in 3: await RenderingServer.frame_post_draw
			var ob: String = out.get_basename() + k[1] + ".png"
			get_viewport().get_texture().get_image().save_png(ob); print("STORY faceshot ", ob)
	get_tree().quit()
func _enter_tree():
	var shot_out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--skipto="): skip_to = float(a.substr(9))
		if a.begins_with("--shotat="): shot_at = float(a.substr(9))
		if a.begins_with("--faceshot="): shot_out = a.substr(11)
	var shot_cam := []   # check stills: --shotcam=x,z,yaw,pitch puts the camera (the player) there for the last second before --shotat
	var shot_lead := 1.0   # (--shotlead=<s>: that many seconds before instead, for a run of contact frames)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shotcam="): shot_cam = Array(a.substr(10).split(",")).map(func(x): return float(x))
		if a.begins_with("--shotlead="): shot_lead = float(a.substr(11))
	if shot_at > 0.0 and shot_out != "":
		get_tree().process_frame.connect(func():
			if shot_cam.size() == 4 and shot_at > 0.0 and t_now >= shot_at - shot_lead:
				player.global_position = Vector3(shot_cam[0], player.global_position.y, shot_cam[1])
				player.yaw = deg_to_rad(shot_cam[2]); player.pitch = deg_to_rad(shot_cam[3]); player.move_enabled = false
			if shot_at > 0.0 and t_now >= shot_at: shot_at = -1.0; _save_shot(shot_out))
	if skip_to > 0.0:
		# the 3D drawn at a fifth of the size until then (the walking needs every frame; the drawing of them is what costs)
		get_tree().process_frame.connect(func():
			if skip_to > 0.0:
				var fast := t_now < skip_to and not "--skipslow" in OS.get_cmdline_user_args()   # --skipslow: only the small 3D (the 1時 walk breaks at 8x)
				get_viewport().scaling_3d_scale = 0.2 if t_now < skip_to else 1.0
				# and faster, with the physics stepped as finely as before (big steps broke the walking)
				Engine.time_scale = 8.0 if fast else 1.0
				Engine.physics_ticks_per_second = 480 if fast else 60
				Engine.max_physics_steps_per_frame = 64 if fast else 8
				if t_now >= skip_to: skip_to = -1.0; print("STORY skipto reached t=%.1f" % t_now))
var line_light: FaceLight
func _line_face(k: String, src: Node3D, col: Color, energy: float, rng := 2.4):
	_line_face_off()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--faceshot=") and not " --shotat=" in " " + " ".join(OS.get_cmdline_user_args()):
			var out := a.substr(11)
			get_tree().create_timer(1.6).timeout.connect(func(): _save_shot(out))
	if "--noface" in OS.get_cmdline_user_args(): return   # check stills: the same moment without it (before / after)
	if src == null or not main.S.has(k + "_node"): print("STORY line_face %s: no source or rig" % k); return
	var sks: Array = main.S[k + "_node"].find_children("*", "Skeleton3D", true, false)
	if sks.is_empty(): return
	var f := FaceLight.new(); f.sk = sks[0]; f.src = src
	f.head = f.sk.find_bone("head")
	if f.head < 0: f.head = f.sk.find_bone("mixamorig_Head")
	f.light_color = col; f.light_energy = 0.0; f.spot_range = rng; f.spot_angle = 16.0
	f.spot_attenuation = 0.9; f.spot_angle_attenuation = 2.0; f.shadow_enabled = false; f.light_volumetric_fog_energy = 0.0; f.light_specular = 0.1
	main.add_child(f); line_light = f
	# and Mio's eyes go to that face (she can look away again): the face is what this line is for
	var hp: Vector3 = f.sk.global_transform * f.sk.get_bone_global_pose(f.head).origin if f.head >= 0 else f.sk.global_position + Vector3(0, 1.5, 0)
	var to: Vector3 = hp - (player.get_node("Head/Camera") as Node3D).global_position
	var tw0 := create_tween(); tw0.set_parallel(true)
	tw0.tween_property(player, "yaw", player.yaw + wrapf(atan2(-to.x, -to.z) - player.yaw, -PI, PI), 0.9).set_trans(Tween.TRANS_SINE)
	tw0.tween_property(player, "pitch", asin(clampf(to.normalized().y, -1.0, 1.0)), 0.9).set_trans(Tween.TRANS_SINE)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--facemul="): energy *= float(a.substr(10))   # check stills: try a weaker / stronger light
	create_tween().tween_property(f, "light_energy", energy, 0.6).set_trans(Tween.TRANS_SINE)
	print("STORY line_face %s head=%s cam=%s" % [k, hp, (player.get_node("Head/Camera") as Node3D).global_position])
# 見直し2回目（別の担当「地下の大河、小さい横顔が白い斑だけで、目が読めない」）: by the generator only his chin was lit, from below. What comes
# back off the whitewashed wall, on him alone
func _gen_face():
	if not main.S.has("taiga_node"): return
	var l := OmniLight3D.new(); l.name = "gen_face"; l.light_color = Color(0.92, 0.95, 1.0); l.light_energy = 0.55; l.omni_range = 2.0; l.omni_attenuation = 0.6
	l.shadow_enabled = false; l.light_specular = 0.05; l.light_volumetric_fog_energy = 0.0; l.light_cull_mask = 1 << 12; l.light_bake_mode = Light3D.BAKE_DISABLED
	for q: MeshInstance3D in main.S.taiga_node.find_children("*", "MeshInstance3D", true, false): q.layers |= 1 << 12
	add_child(l); l.global_position = gp(9.25, 5.6, ZB + 1.75)
func _line_face_off():
	if line_light == null or not is_instance_valid(line_light): line_light = null; return
	var f := line_light; line_light = null
	var tw := create_tween(); tw.tween_property(f, "light_energy", 0.0, 0.9).set_trans(Tween.TRANS_SINE); tw.tween_callback(f.queue_free)

# by: whose phone it is (default: k's own; 23時 Taiga has none in his hands, Kiryu holds his up to him)
func _face_light(k: String, energy := 0.35, by := "") -> FaceLight:
	if not main.S.has(k + "_node"): print("STORY face_light %s: no rig" % k); return null
	var sks: Array = main.S[k + "_node"].find_children("*", "Skeleton3D", true, false)
	if sks.is_empty(): print("STORY face_light %s: no skeleton" % k); return null
	var sk: Skeleton3D = sks[0]
	var scr: Node3D = null
	var bk := k if by == "" else by
	if main.S.has(bk + "_node"):
		scr = main.S[bk + "_node"].find_child("screen", true, false) as Node3D
		if scr == null: scr = main.S[bk + "_node"].find_child(bk.substr(0, 1) + "phone", true, false) as Node3D   # the 23時 rigs: kphone, nphone
	if scr == null: print("STORY face_light %s: no phone in the hand" % k); return null
	var f := FaceLight.new(); f.sk = sk; f.src = scr
	f.head = sk.find_bone("head")
	if f.head < 0: f.head = sk.find_bone("mixamorig_Head")
	var d: float = scr.global_position.distance_to(sk.global_position + Vector3(0, 1.6, 0))
	f.light_color = Color(0.82, 0.88, 1.0); f.light_energy = energy * maxf(1.0, d * d / 0.36); f.spot_range = maxf(0.9, d + 0.6); f.spot_angle = 16.0 if d < 1.0 else 12.0   # (inverse square from the phone: the face gets what it would at 0.6 m)
	f.spot_attenuation = 0.8; f.spot_angle_attenuation = 2.0; f.shadow_enabled = false; f.light_volumetric_fog_energy = 0.0; f.light_specular = 0.08
	main.add_child(f)
	print("STORY face_light %s by %s head=%d d=%.2f" % [k, bk, f.head, d])
	return f

class Strike extends Control:
	# the transcriber's double line through what she did not say
	var w := 0.0
	var u := 1.0
	var col := Color(0.945, 0.925, 0.875, 0.9)
	var anim := 0.0   # 2026-11-14: >0 draws the lines by hand over this many seconds (21時「聞くよ」: seen being crossed out, not a glitch)
	var at := 0.0
	func _process(dt):
		if anim > 0.0 and at < anim: at += dt; queue_redraw()
	func _draw():
		var c := col
		var y := size.y * 0.52
		var k := 1.0 if anim <= 0.0 else clampf(at / anim, 0.0, 1.0)
		var k1 := clampf(k * 2.0, 0.0, 1.0); var k2 := clampf(k * 2.0 - 1.0, 0.0, 1.0)
		var x0 := -4 * u; var x1 := w + 4 * u
		if k1 > 0.0: draw_line(Vector2(x0, y - 4 * u), Vector2(lerpf(x0, x1, k1), y - 4 * u - u * k1), c, 2.0 * u)
		if k2 > 0.0: draw_line(Vector2(x0, y + 3 * u), Vector2(lerpf(x0, x1, k2), y + 3 * u - u * k2), c, 2.0 * u)

func _choose():
	cur["chosen"] = true
	# 2026-12-31（採点「前の台詞と選ばなかった返事が残る」）: what was said before the question goes with the answers not taken
	if not "--oldmis" in OS.get_cmdline_user_args():
		for row in lines_box.get_children():
			if row.has_meta("choice"): continue
			var tw0 := (row as Control).create_tween(); tw0.tween_property(row, "modulate:a", 0.0, 0.25)
			tw0.tween_callback(func(): if row.get_parent(): row.get_parent().remove_child(row); row.queue_free())
	# 試作281（別のスレッド「ふだんの会話の選択肢が、重い選択と同じ見え方」）: an everyday answer leaves no struck rows; the
	# ones not taken go at once. The heavy ones (2時半 at the door, the testimonies) keep their own forms and their strikes
	for i in range(choice_lbs.size()):
		if i == choice_idx: continue
		var row := (choice_lbs[i] as Control).get_parent() as Control
		if row == null: continue
		var tw := row.create_tween(); tw.tween_property(row, "modulate:a", 0.0, 0.25)   # bound to the row: when the page goes first, the tween goes with it
		tw.tween_callback(func(): if row.get_parent(): row.get_parent().remove_child(row); row.queue_free())
	var then: Array = cur.then[choice_idx]
	# 試作282（ユーザー「選択肢を選んだとき、字幕に同じ文が二重に表示されるの気持ち悪い」）: when what follows is Mio saying
	# the very words, the picked row goes too, before her line is typed (the line is the answer; the row was only its offer)
	# 試作313 #32（ユーザー「選択した台詞と発話する台詞が二行（薄くなった文字、普通の文字）で表示されるの違和感。普通の文字だけに」）:
	# the picked row always goes; what she said is the one ordinary line. When the answer does not begin with her own line, her
	# words (the row's) are put in as her line first
	var said0: Dictionary = then[0] if not then.is_empty() and then[0] is Dictionary else {}
	if String(said0.get("do", "")) == "falter" and then.size() > 1 and then[1] is Dictionary: said0 = then[1]   # (＞falter only says how her line is typed: it was said twice, 2026-12-26)
	var prow := (choice_lbs[choice_idx] as Control).get_parent() as Control if choice_idx < choice_lbs.size() else null
	if prow:
		var tw2 := prow.create_tween(); tw2.tween_property(prow, "modulate:a", 0.0, 0.2)
		tw2.tween_callback(func(): if prow.get_parent(): prow.get_parent().remove_child(prow); prow.queue_free())
	then = then.duplicate()
	if String(said0.get("who", "")) != "澪" and _spoken_pick(String(cur.choose[choice_idx])): then.push_front({"who": "澪", "text": String(cur.choose[choice_idx]).strip_edges()})
	for i in range(then.size() - 1, -1, -1): script_q.push_front(then[i])
	wait_after = 1.1
	_note_pick()

# 試作276 の感想（決定事項 2026-11-23「選んだ答えは記録し、証言で拾えるようにする」）: what she answered, by its words, in the
# night's record (said:<答えの言葉> = true), for the testimonies and the tape to pick up
func _note_pick():
	var words := String(cur.choose[choice_idx]).strip_edges()
	set_flag("said:" + words)
	var all: Array = (get_flag("said_all", []) as Array).duplicate()
	all.append(words); set_flag("said_all", all)

func _set_mission(words: String):
	if words != mission or words == "": mis_on = true; mis_seen = 0.0; mis_a = 0.0
	mission = words; mission_off = false
	mission_lb.text = _wrap_row(Tw(words), 24.0) if words != "" else ""
	if board_note: board_note.text = ("— " + Tw(words)) if words != "" else ""

func _talk_tick(dt):
	if cur.has("note"):   # 試作97: the bracketed note does not hold her either
		read_t += dt
		if read_t > AUTO_READ + 1.0: read_t = 0.0; _next()
		return
	if cur.has("choose"):
		if cur.get("chosen", false):
			wait_after -= dt
			if wait_after <= 0.0: _next()
		elif demo_on:   # 試作277: the unattended run takes the first answer (every chapter, now that all her replies are choices)
			read_t += dt
			if read_t > 2.0: read_t = 0.0; choice_idx = 0; _show_choice(); _choose()
		return
	if cur.has("text"):
		var n: int = String(cur.text).length()
		if typed < n:
			if cur.has("falter") and typed >= float(cur.falter) + 1.0 and float(cur.falter_t) > 0.0:
				cur["falter_t"] = float(cur.falter_t) - dt; return
			typed = min(float(n), typed + dt * (20.0 if cur.get("testimony", false) else 24.0))
			_type(cur_lb, String(cur.text), int(typed))
			read_t = -2.5 if cur.get("hush", false) else 0.0
		else:
			# 試作97: a line goes on by itself once there has been time to read it (ユーザー「台詞終わりEを押し忘れて、
			# 動けない」). E still hurries it; only the choices wait for her.
			read_t += dt
			# 2026-12-10（UI の検証「台詞を E で進める」）: LINES WAIT FOR E: a spoken line stays until E (the unattended run goes on)
			if e_adv and not demo_on: return
			if read_t > AUTO_READ + n * AUTO_PER_CHAR: read_t = 0.0; _next()

var e_adv := bool(preload("res://scripts/title.gd").pref("eadv", false))
const AUTO_READ := 1.3        # s after the line is all there
const AUTO_PER_CHAR := 0.075  # s more per character (reading Japanese at about 13 a second)
var read_t := 0.0

func _advance():
	if cur.has("choose"):
		if not cur.get("chosen", false): _choose()
		return
	if cur.has("text") and typed < String(cur.text).length():
		typed = String(cur.text).length(); _type(cur_lb, String(cur.text), int(typed)); return
	_next()

# 2026-12-22（改善点 2）: the take that goes wrong and Mio's two swings (take.gd). Its words: the user's OK of 2026-12-22 9:06
const TAKE_ON := true
var take: Node = null
func _do(what: String):
	if _flag_do(what): return   # 2026-11-20 the night's record (story.gd FLAG_DOS)
	print("STORY do ", what, " t=%.1f" % t_now)
	if what in ["zom_ready", "zom_in", "nat_laugh", "zom_off", "cam_off", "tripod_give", "zom_again", "tripod_down"]:
		if take == null: take = load("res://scripts/take.gd").new(); take.name = "take"; add_child(take)
		take.does(what); return
	match what:
		"face_off": _line_face_off()
		"house_lights": main.generator(true); _gen_flicker()
		"taiga_up": _walk_taiga("door")
		"taiga_reel": _taiga_reel()
		"taiga_change": _taiga_change()
		"boards_take": _boards_take()
		"taiga_starts": _taiga_starts()
		"boards_next": _boards_next()
		"boards_start": _boards_start()
		"boards_rest": _boards_show_rest()
		"board":
			has_board = true; board_up = true
		"rec_ready":
			script_q.append_array(B("録画.案内"))
		"rec":
			_set_rec(true)
			# she looks up from the little camera to the take: Natsuki on her mark (the view turns by itself, then is hers again)
			var to: Vector3 = items.natsuki.pos - (player.get_node("Head/Camera") as Camera3D).global_position
			var p: Vector3 = player.global_position; var y0 := rad_to_deg(player.yaw)
			var y1: float = y0 + wrapf(rad_to_deg(atan2(-to.x, -to.z)) - y0, -180.0, 180.0)
			player.auto_path = [[0.0, p.x, p.z, y0, rad_to_deg(player.pitch)], [2.2, p.x, p.z, y1, rad_to_deg(asin(to.normalized().y))]]
			player.auto_t = 0.0
			get_tree().create_timer(2.4).timeout.connect(func(): if demo.is_empty(): player.auto_path = [])
			script_q.append_array(B("本番.一回目" if TAKE_ON or "--honban" in OS.get_cmdline_user_args() else "録画.本番"))
		"blackout":
			mode = END; end_t = 0.0; script_q.clear()
			if cam_placed: PLACED = {"pos": fixed_cam.global_position, "basis": fixed_cam.global_basis}
			main.power_cut()
			_clear_page()
			# 試作232（ユーザー「第一章の最後、カメラの赤いランプ消す」）: the dot that stayed lit in the dark (2026-11-14) goes out
			# a beat after the power, with the camera
			get_tree().create_timer(1.2).timeout.connect(func(): if fixed_cam: _set_rec(false))
		"natsuki_phone_down":   # 2026-12-20（ユーザー試作333「夏希、外のラジオを見に行こうとするとき、携帯を下ろした方が自然か」）
			_phone_down("natsuki")
		"shutter_slam":   # 2026-11-20 14時8分（ジャンプスケア①）: the next window's storm shutter, not fastened, slams in the wind
			if ham_slammed_said: return   # (レビュー③) it slammed in the hammering already: the transcript only notes it
			if ham_slammed: ham_slammed_said = true
			var at := gp(CELLAR_WIN[0] + 0.05, CELLAR_WIN[1] - 0.6, CELLAR_WIN[2] + 2.3)
			var SND = preload("res://scripts/sound.gd")
			SND.one(self, "shutter_slam", 4.0, at); SND.one(self, "ch3_rattle", -4.0, at)   # 2026-11-21: a real slam (WrongRoom), the loose shutter shaking under it, quieter
			if taiga_aim:   # his light jumps with him
				var e0 := taiga_aim.light_energy
				var tw := create_tween()
				for k in [0.4, 1.6, 0.7, 1.2]: tw.tween_property(taiga_aim, "light_energy", e0 * k, 0.06)
				tw.tween_property(taiga_aim, "light_energy", e0, 0.2)
		"ch2_cut":
			# a cut, not a fade: the next thing is the card for 23:00 (the hours between are not told)
			mode = END; script_q.clear(); end_t = 100.0; _set_mission("")
			if demo_on: print("DEMO ch2_cut t=%.1f fails=%d" % [t_now, demo_fails]); DEMO_FAILS += demo_fails; DEMO_HOUSE = true   # the playthrough goes on at 21時 (ch2_21.gd), then the door (door.gd)
			main.to_chapter("h21")

func _end_tick(dt):
	end_t += dt
	if end_t > 2.4 and end_t < 9.0 and lines_box.get_child_count() == 0 and tes_box.get_child_count() == 0:
		var words: String = B("停電.証言")[0].text
		var r = _line_row("澪", words, SAY_SIZE, "testimony")
		r[1].text = ""
		cur = {"text": _wrap_row(Tw(words))}; cur_lb = r[1]; typed = 0.0
	if cur.has("text") and typed < String(cur.text).length():
		typed += dt * 14.0; _type(cur_lb, String(cur.text), int(typed))
	if end_t >= 100.0: return
	if end_t > 9.0 and card2_t < 0.0 and not ch2:
		_begin_ch2()
	if card2_t >= 0.0:
		card2_t += dt
		if card2_t > 2.75:   # 章カードは半分に（ユーザー 2026-11-14）
			# 試作91: 第2章 goes on in the whole house at 20:00 (dark outside, the people where the outage left them,
			# the generator in the cellar). Without the house pack, the old way: the radio in this hall
			if ResourceLoader.exists("res://assets/house/scene.json"): card2_t = -1.0; DEMO_HOUSE = demo_on; DEMO_FAILS += demo_fails; main.to_house_ch2()
			else: _ch2_start()

# check stills of the page, the board and the finder at full size without playing up to them
func _state(name: String):
	var put = func(x: float, y: float, yaw: float, pitch: float):
		player.global_position = Vector3(x, 0.0, -y); player.yaw = deg_to_rad(yaw); player.pitch = deg_to_rad(pitch)
	if name.begins_with("talk_"):   # mid-conversation with each of them: does the turned head sit right on the neck?
		var k := name.substr(5)
		var at := {"natsuki": [-0.2, 3.6, -43.0, -3.0], "makoto": [0.06, 3.3, -58.0, -3.0], "taiga": [0.2, 4.7, -2.0, -2.0], "kiryu": [-0.2, 3.6, 6.0, 0.0]}
		var q: Array = at[k]; put.call(q[0], q[1], q[2], q[3])
		for a2 in OS.get_cmdline_user_args():   # stills only: she keeps turning to Mio's place while the camera looks from x,y,yaw,pitch
			if a2.begins_with("--lookfrom="):
				var lf := a2.substr(11).split(","); look_eye = Vector3(q[0], 1.52, -q[1])
				put.call(float(lf[0]), float(lf[1]), float(lf[2]), float(lf[3]))
		talk_with = k; focus = k; _start(_conversation(k)); return
	if name.begins_with("page_"):   # a whole conversation written out on the page (the last rows): page_<who>[_<n>] | page_rule1
		var parts := name.substr(5).split("_")
		put.call(-0.2, 3.6, 6.0, 0.0)
		if parts[0] == "rule1":
			main.power_cut(false); main.TALK = {}; ch2 = true; _start(_rule1_lines().slice(0, -1))
		else:
			talked[parts[0]] = int(parts[1]) if parts.size() > 1 else 0
			talk_with = parts[0] if WHO_KEY.values().has(parts[0]) else ""; _start(_conversation(parts[0]))
		for k in 2:   # page_<who>_<n>_<choice>: take that choice and write out what follows
			while not cur.is_empty() and not cur.has("choose"):
				typed = 999.0
				if cur.has("text"): _type(cur_lb, String(cur.text), 1 << 20)
				_next()
			if k == 0 and cur.has("choose") and parts.size() > 2:
				choice_idx = int(parts[2]); _show_choice(); _choose()
				_next()
		return
	match name:
		"talk":
			put.call(-0.2, 3.6, 6.0, 0.0); talk_with = "kiryu"; focus = "kiryu"; _start(_conversation("kiryu"))
			_advance(); _next(); _advance()
		"choice":
			put.call(-0.2, 3.6, 6.0, 0.0); talk_with = "kiryu"; focus = "kiryu"; _start(_conversation("kiryu"))
			while not cur.has("choose"): typed = 999.0; _next()
			choice_idx = 2; _show_choice(); _choose()
		"board":
			put.call(-0.2, 3.6, 6.0, 0.0); has_board = true; board_up = true
		"finder":
			put.call(0.06, 2.9, -6.0, -21.0); has_board = true; holding_cam = true; board_up = true
			finder = true; finder_rest = {"ok": true, "pos": g([0.30, 2.90, _rail_z(2.90) + 0.065]), "what": "手すり"}
		"look":
			put.call(-0.2, 3.6, -48.0, -62.0)
		"note_look":   # the paper on the cellar door, from a step back (is it readable in the print?)
			put.call(0.72, -0.25, 0.0, -4.0)
		"carry":
			put.call(-0.2, 3.6, 0.0, -4.0); has_board = true; holding_cam = true
		"card2":
			main.power_cut(); mode = END; end_t = 9.5; _begin_ch2()
		"ch2":   # from the power cut on (the unattended playthrough goes on from here when --demo is given)
			demo = []; main.CARD_TIME = 0.0; main.power_cut(); mode = END; end_t = 9.5; _begin_ch2()
		"radio", "radio_up", "radio_off", "radio_news", "radio_half":
			# 第2章: the radio in her hand, held up to the dial, or tuned between stations
			main.power_cut(false); main.TALK = {}; ch2 = true; mode = FREE; items.radio.kind = "take"
			put.call(-0.20, 3.35, 2.0, -8.0); _take_radio(); script_q.clear(); mode = FREE; _clear_page()
			radio_up = name != "radio"
			tune = 0.43 if name == "radio_off" else (1017.0 - AM_LO) / (AM_HI - AM_LO)
			if name == "radio_half": tune = (1011.0 - AM_LO) / (AM_HI - AM_LO)   # a little off: words drop out
			if name in ["radio_news", "radio_half"]: bc_t = 2.9   # just before the second sentence (the place); shoot ~100 frames
		"radio_rclick":   # 試作33: right-click while the line that says so is still on screen, then close the line
			main.power_cut(false); main.TALK = {}; ch2 = true; mode = FREE; items.radio.kind = "take"
			put.call(-0.20, 3.35, 2.0, -8.0); _take_radio()
			await get_tree().create_timer(0.5).timeout
			var ev := InputEventMouseButton.new(); ev.button_index = MOUSE_BUTTON_RIGHT; ev.pressed = true
			Input.parse_input_event(ev)
			await get_tree().create_timer(0.3).timeout
			while mode == TALK: _press(); await get_tree().create_timer(0.3).timeout
		"radio_box":
			main.power_cut(false); main.TALK = {}; ch2 = true; mode = FREE; items.radio.kind = "take"
			put.call(-0.20, 3.35, 29.5, -62.0)

# ================================================================ unattended playthrough (for the check movie)
# steps: ["go", x, y, yaw_deg, pitch_deg, secs] (Blender x, y of the feet) | ["look", yaw, pitch, secs] | ["e"] | ["pick", i]
#        ["finder", on] | ["board", on] | ["wait", secs] | ["until_free"]
func _demo_script():
	demo_on = true
	demo = [
		["wait", 1.5],
		["gop", 4.25, 3.9], ["gop", 4.25, 3.1], ["gop", 4.6, 2.7],                     # past the lamp stand on the living-room side
		["use", "kiryu"], ["auto", 2], ["until_free"],                                   # 桐生: the job, the board
		["wait", 2.5], ["board", false],
		["use", "natsuki"], ["auto", 2], ["until_free"],
		["use", "tape"], ["until_free"],
		["use", "makoto"], ["auto", 0], ["until_free"],
		["use", "fixedcam"], ["until_free"],                                             # the small camera on the apple box
		# first try: set it on the apple box and aim at the door - too low
		["finder", true], ["wait", 0.6], ["look", 4.0, -4.0, 1.6], ["wait", 1.4], ["e"], ["until_free"],
		["wait", 0.8],   # 試作282: she takes it back herself
		# up the walkway beside the stair, onto the handrail
		["gop", 4.83, 2.97],
		["look", 0.0, -10.0, 1.0], ["board", true], ["wait", 2.2], ["board", false],
		["look", -148.0, 32.0, 1.6], ["finder", true], ["wait", 0.6],
		["look", -2.0, -22.0, 2.2], ["board", true], ["wait", 2.4], ["board", false], ["wait", 0.6], ["e"], ["until_free"],
		["until_end"],
	]

func _demo_tick(dt):
	if demo.is_empty() or demo_i >= demo.size(): return
	if not house and main.has_meta("boardnow"): return   # (stills only: the house's own story is played, not this one)
	var s: Array = demo[demo_i]
	if s[0] != "until_free" and board_hand and board_hand.get("on"): return   # (boarding by hand: boarding.gd plays itself, her feet stay at the window)
	demo_t += dt
	var done := false
	match s[0]:
		"wait": done = demo_t >= s[1]
		"go":
			if demo_t <= dt * 1.5:
				var p: Vector3 = player.global_position
				player.auto_path = [[0.0, p.x, p.z, rad_to_deg(player.yaw), rad_to_deg(player.pitch)], [float(s[5]), s[1], -s[2], s[3], s[4]]]
				player.auto_t = 0.0
			done = demo_t >= s[5] + 0.3
		"look":
			if demo_t <= dt * 1.5:
				var p2: Vector3 = player.global_position
				var y0 := rad_to_deg(player.yaw); var y1: float = y0 + wrapf(float(s[1]) - y0, -180.0, 180.0)
				player.auto_path = [[0.0, p2.x, p2.z, y0, rad_to_deg(player.pitch)], [float(s[3]), p2.x, p2.z, y1, s[2]]]
				player.auto_t = 0.0
			done = demo_t >= s[3] + 0.2
		"e": _press(); done = true
		"auto": S_auto = int(s[1]); done = true
		"finder": _set_finder(s[1]); done = true
		"board": board_up = s[1]; done = true
		"until_free":
			if mode == TALK: _demo_read()
			elif ham_on or (board_hand and board_hand.on): demo_t = 0.0   # (the hammer: _ham_tick strikes in time; by hand: boarding.gd plays itself)
			else:
				done = demo_t > 0.3
		"until_end": done = false
		"until_talk": done = mode == TALK
		"rup": radio_up = s[1]; done = true
		"tune":   # turn the dial to s[1] over s[2] seconds (eased), as a hand would
			if demo_t <= dt * 1.5: S_tune0 = tune
			var k: float = clamp(demo_t / float(s[2]), 0.0, 1.0)
			tune = lerp(S_tune0, float(s[1]), k * k * (3.0 - 2.0 * k))
			done = demo_t >= float(s[2])
		# ---- the steps the whole house needs (試作96): places are plan metres, things are named by their key in items
		"gop":   # ["gop", x, y, (pitch)] walk to a plan point at her own pace, turning to where she goes
			var q := gp(float(s[1]), float(s[2]), 0.0); var p3: Vector3 = player.global_position
			if mode == TALK: _demo_face(dt, rad_to_deg(player.yaw), rad_to_deg(player.pitch), p3.x, p3.z); _demo_hear(dt); return   # someone speaks: she stops and hears it out
			var d2 := Vector2(q.x - p3.x, q.z - p3.z)
			if demo_t <= dt * 1.5: demo_len = d2.length()
			var yaw_to := rad_to_deg(atan2(-d2.x, -d2.y)) if d2.length() > 0.25 else rad_to_deg(player.yaw)
			_demo_face(dt, yaw_to, float(s[3]) if s.size() > 3 else -7.0, q.x, q.z, 3.2)
			if d2.length() < 0.1: done = true
			elif demo_t > demo_len / 1.05 * 1.8 + 3.0: _demo_fail("gop %.2f,%.2f (%.2f m short, against %s)" % [s[1], s[2], d2.length(), _near_bodies(player.global_position)]); done = true
		"aim":   # ["aim", key, secs] turn to a thing
			if not items.has(s[1]): _demo_fail("aim: no " + String(s[1])); done = true
			else: _demo_aim(dt, items[s[1]].pos); done = demo_t >= float(s[2])
		"usewin":   # ["usewin", x, y] the window nearest this plan point (the w_ keys follow the house's node order, which a re-export changes)
			var bk := ""; var bdist := 1e9
			for k in items:
				if not String(k).begins_with("w_") or k == "w_cellar": continue
				var dd: float = (items[k].pos as Vector3).distance_to(gp(float(s[1]), float(s[2]), 1.4))
				if dd < bdist: bdist = dd; bk = k
			demo[demo_i] = ["use", bk]; demo_t = 0.0
		"use":   # ["use", key] turn to a thing and press E when it is the thing she is looking at ("placed": the camera she set down)
			var has: bool = items.has(s[1]) or (s[1] == "placed" and cam_placed)
			if not has: _demo_fail("use: no " + String(s[1])); done = true
			elif mode == FREE:
				var at: Vector3 = fixed_cam.global_position if s[1] == "placed" else items[s[1]].pos
				_demo_aim(dt, at)
				if focus == String(s[1]) and demo_t > 1.0: _press(); done = true
				elif demo_t > 5.0:
					_demo_fail("use: %s not in reach (looking at '%s', %.2f m)" % [s[1], focus, at.distance_to((player.get_node("Head/Camera") as Camera3D).global_position)])
					if items.has(s[1]): focus = String(s[1]); _press()
					done = true
		"until":   # ["until", what, value, secs] wait for the story: hs | taiga | stage (the radio's) | wins
			if mode == TALK: _demo_hear(dt); return
			var v = {"hs": hs, "taiga": taiga_at, "stage": radio_stage, "wins": wins_done, "cellar": cellar_done, "taiga_still": not taiga_moving}.get(s[1])
			done = v == s[2] or (typeof(v) == TYPE_INT and int(v) >= int(s[2]))
			if not done and demo_t > float(s[3]): _demo_fail("until %s %s (is %s)" % [s[1], str(s[2]), str(v)]); done = true
		"say": print("DEMO ", s[1], " t=%.1f" % t_now); done = true
		"cut": Engine.set_meta("ch2_left", true); _do("ch2_cut"); done = true   # (checks: on to 23:00 with what was done here)
		"dump":   # where the things are, in plan metres (for writing these steps)
			for k in items: print("DEMO item %s plan %.2f,%.2f z %.2f" % [k, items[k].pos.x + 4.8, 6.3 + items[k].pos.z, items[k].pos.y])
			print("DEMO mio plan %.2f,%.2f z %.2f" % [player.global_position.x + 4.8, 6.3 + player.global_position.z, player.global_position.y]); done = true
		"quit": print("DEMO QUIT t=%.1f fails=%d" % [t_now, demo_fails]); get_tree().quit(); done = true
	if done: demo_i += 1; demo_t = 0.0

var demo_len := 0.0
var demo_read_t := 0.0

# a line comes while she is walking or waiting: the step's own clock stands still while she reads it
func _demo_hear(dt: float):
	var keep := demo_t - dt
	demo_read_t += dt; demo_t = demo_read_t; _demo_read()
	if demo_t == 0.0: demo_read_t = 0.0
	demo_t = keep

# read each line, then go on; choose the given option (S_auto)
func _demo_read():
	if cur.has("choose") and not cur.get("chosen", false):
		if demo_t > 1.6:
			choice_idx = clamp(S_auto, 0, choice_lbs.size() - 1); _show_choice()
		if demo_t > 2.6: _advance(); demo_t = 0.0
	elif cur.has("text") and typed >= String(cur.text).length() and demo_t > 1.0 + String(cur.text).length() * 0.035:
		_advance(); demo_t = 0.0
	elif cur.has("note") and demo_t > 1.6:
		_advance(); demo_t = 0.0
var demo_fails := 0
static var DEMO_FAILS := 0       # steps that could not be done, over the scenes of one playthrough
static var DEMO_HOUSE := false   # the unattended playthrough came from 第1章: it goes on in the house

func _demo_fail(what: String):
	demo_fails += 1
	print("DEMO FAIL step %d: %s  t=%.1f (she is at plan %.2f,%.2f)" % [demo_i, what, t_now, player.global_position.x + 4.8, player.global_position.z + 6.3])

# the head turns as a person's does (no jump), the feet go to (x, z)
func _demo_face(dt: float, yaw_deg: float, pitch_deg: float, x: float, z: float, rate := 4.0):
	if board_hand and board_hand.get("on"): return   # (at a window by hand her eyes are on the board, whoever talks)
	var y0 := rad_to_deg(player.yaw); var k := 1.0 - exp(-dt * rate)
	var y := y0 + wrapf(yaw_deg - y0, -180.0, 180.0) * k
	var pt: float = lerp(rad_to_deg(player.pitch), pitch_deg, k)
	player.auto_path = [[0.0, x, z, y, pt]]; player.auto_t = 0.0

func _demo_aim(dt: float, at: Vector3):
	var eye: Vector3 = (player.get_node("Head/Camera") as Camera3D).global_position
	var to := at - eye; var p: Vector3 = player.global_position
	_demo_face(dt, rad_to_deg(atan2(-to.x, -to.z)), rad_to_deg(asin(clamp(to.normalized().y, -1.0, 1.0))), p.x, p.z, 5.0)

var S_auto := 0
var S_tune0 := 0.0
var fade_tw: Tween
var talk_with := ""

# ================================================================ 第2章 20:00: the radio
const RADIO_AT := [-0.56, 3.70, 0.20]     # on the apple box's south end, beside where the small camera was (Blender; z = the box's top)
# 試作313 #6（ラジオが宙に浮いている）: it stood at x -0.39, 2 cm past the box's edge. On the box, its face to the walkway
const RADIO_YAW := 10.0
const AM_LO := 531.0                      # the dial (blender/radio.py DIAL): AM, linear in kHz
const AM_HI := 1602.0
const NEEDLE_X0 := -0.076
const NEEDLE_X1 := 0.076
const STATIONS := [[594.0, 0.62, "music"], [1017.0, 0.94, "news"]]   # 2026-12-14 (2-23): the foreign station is gone. Before:   # 2026-11-13: three (ユーザー「この三種で」; the late-night talk show is gone)
# the bulletin, read at about eight characters a second. # is the place: whatever the signal, it never comes through
# (story/ch2_20.txt 【放送.臨時ニュース】)
var NEWS: Array = D.lines("放送.臨時ニュース")
var radio: Node3D
var radio_needle: Node3D
var radio_knob: Node3D
var radio_dial_mat: StandardMaterial3D
var radio_lamp: OmniLight3D
var ch2 := false
var holding_radio := false
var radio_up := false
var radio_on := false
var tune := 0.2                # the dial, 0..1 across the AM band
var bc_t := 0.0                # the stations' clock: they go on whether she listens or not
var rrow := {}                 # the radio's line being written
var heard := {}                # bulletin sentence -> times it came through clearly
var radio_since := -1.0
var radio_stage := 0           # 0: nothing yet  1: heard it once (Taiga asks where)  2: the end of the scene
var hint_said := 0
var card2: Control
var card2_t := -1.0
var demo_on := false

func _radio():
	var ps: PackedScene = load("res://props/radio.glb")
	if ps == null: return
	radio = ps.instantiate()
	main.add_child(radio)
	for mi in radio.find_children("*", "MeshInstance3D", true, false): (mi as MeshInstance3D).gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	radio_needle = radio.find_child("needle", true, false) as Node3D
	# 2026-11-13 (ユーザー「ラジオ、目盛りが見えない」): the needle was 1.2 mm, thinner than the print's dots. Three times as wide, and
	# unlit dark red so the dial lamp does not wash it out
	if radio_needle:
		radio_needle.scale = Vector3(2.0, 1.0, 1.0)   # 2026-11-14（ユーザー「濃さとかはそのままで太さを1/3に」）: 120 の 6 から
		for mi in ([radio_needle] if radio_needle is MeshInstance3D else []) + radio_needle.find_children("*", "MeshInstance3D", true, false):
			var nm := StandardMaterial3D.new(); nm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; nm.albedo_color = Color(0.3, 0.02, 0.01)
			(mi as MeshInstance3D).material_override = nm
	radio_knob = radio.find_child("knob", true, false) as Node3D
	var dial := radio.find_child("dial", true, false) as MeshInstance3D
	if dial:
		radio_dial_mat = (dial.get_active_material(0) as StandardMaterial3D).duplicate()
		dial.set_surface_override_material(0, radio_dial_mat)
	# the dial lamp: warm, small, only when it is on
	radio_lamp = OmniLight3D.new(); radio_lamp.light_color = Color(1.0, 0.72, 0.42); radio_lamp.light_energy = 0.0
	radio_lamp.omni_range = 0.8; radio_lamp.omni_attenuation = 1.6; radio_lamp.shadow_enabled = false
	radio_lamp.light_volumetric_fog_energy = 0.0; radio_lamp.light_specular = 0.1
	radio.add_child(radio_lamp); radio_lamp.position = Vector3(0.0, 0.097, 0.02)   # behind the front plate: it lights her side of the room, not its own face
	_radio_rest()
	_set_dial()

func _radio_rest():
	radio.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(RADIO_YAW)), g(RADIO_AT))

func _set_dial():
	if radio_needle: radio_needle.position.x = lerp(NEEDLE_X0, NEEDLE_X1, tune)
	if radio_knob: radio_knob.rotation.x = -tune * TAU * 5.0

func _radio_power(on: bool):
	radio_on = on
	if radio_dial_mat:
		radio_dial_mat.emission_enabled = on
		radio_dial_mat.emission = Color(1.0, 0.78, 0.5)
		radio_dial_mat.emission_texture = radio_dial_mat.albedo_texture
		radio_dial_mat.emission_energy_multiplier = 0.05   # 2026-11-13: lower, the ticks were washed out (0.09)
	radio_lamp.light_energy = 0.3 if on else 0.0

func _card2():
	# the second chapter's door, set as the first (main.gd make_card)
	card2 = main.make_card(self, [["第 二 章", 46, 40], ["籠城", 150, 90], ["最初に、おかしいと思ったのは、いつですか？", 36, 0]], Type.card())
	card2.visible = false

func _begin_ch2():
	card2.visible = true; card2_t = 0.0
	main.TALK = {}                   # nobody mouths their lines from the take any more
	_clear_page()

func _ch2_start():
	card2.visible = false; card2_t = -1.0
	ch2 = true; mode = FREE
	main.power_eyes_open()
	items.radio.kind = "take"
	talk_with = "taiga"
	_start(B("旧.ラジオへ"))
	if demo_on: _demo2()

func _take_radio():
	holding_radio = true; radio_since = t_now
	# 試作282（ユーザー「ラジオをつけたら音楽が流れている状態からスタート」）: it comes on where it was left: the music station
	tune = (STATIONS[0][0] - AM_LO) / (AM_HI - AM_LO)
	items.erase("radio")
	_radio_power(true)
	_torches(false)
	talk_with = ""
	_start(B("ラジオ.取る"))

# 2026-11-28（ユーザー試作298 #15「ラジオを聞いている間はスマホを懐中電灯代わりにするライトはなしで」）: while she listens, the
# others' phones are screens only (their torches off); on again when she puts it down
func _torches(on: bool):
	for e in main.torches:
		if is_instance_valid(e[0]): (e[0] as SpotLight3D).visible = on

func _radio_tick(dt):
	bc_t += dt
	if not holding_radio: return
	var cam: Camera3D = player.get_node("Head/Camera")
	var up := radio_up and mode == FREE
	var tf := Transform3D(Basis.from_euler(Vector3(0.25, -0.45, 0.06)), Vector3(0.22, -0.27, -0.47))
	if up: tf = Transform3D(Basis.from_euler(Vector3(0.12, 0.0, 0.0)), Vector3(0.0, -0.11, -0.29))   # the dial window at the middle of the view
	radio.global_transform = cam.global_transform * tf
	player.look_enabled = not up
	_set_dial()
	if mode == FREE: _radio_write()
	# Taiga remembers the manager's number when it will not come. 試作125 (ユーザー「周波数あわせてた場合も、この台詞が出る
	# のは不自然」): while she has the news, his clock waits
	var rq0 := _reception()
	if rq0[0] >= 0 and STATIONS[rq0[0]][2] == "news" and float(rq0[1]) > 0.35: radio_since = maxf(radio_since, t_now - (39.0 if hint_said == 0 else 84.0))
	if radio_stage == 0 and mode == FREE and hint_said == 0 and t_now - radio_since > 40.0:
		hint_said = 1; talk_with = "taiga"; radio_up = false
		_start(B("ラジオ.ヒント1"))
	elif radio_stage == 0 and mode == FREE and hint_said == 1 and t_now - radio_since > 85.0:
		hint_said = 2; talk_with = "taiga"; radio_up = false
		var f := _khz()
		_start(B("ラジオ.ヒント2", "右" if f < 1017.0 else "左"))
	# what they make of it
	var where: int = heard.get(1, 0) + heard.get(2, 0)
	if mode == FREE and radio_stage == 0 and where >= 1:
		radio_stage = 1; radio_up = false
		_start(B("ラジオ.どこだって"))
	elif mode == FREE and radio_stage == 1 and where >= 2 and heard.get(3, 0) >= 1:
		radio_stage = 2; radio_up = false
		_start(_rule1_lines())

func _rule1_lines() -> Array:
	return B("ラジオ.ルール1") + [{"do": "boards_start" if house else "ch2_cut"}]

func _khz() -> float:
	return AM_LO + tune * (AM_HI - AM_LO)

# which station she has, and how well (0..1)
func _reception() -> Array:
	var f := _khz()
	var best := -1; var q := 0.0
	for i in range(STATIONS.size()):
		var st: Array = STATIONS[i]
		var c: float = st[1] * exp(-pow((f - float(st[0])) / (11.0 if st[2] == "news" else 7.0), 2.0))   # the bulletin a little wider (合格の試し1「合わせが甘かった」)
		if st[2] == "news": c *= 1.0 - 0.1 * (0.5 + 0.5 * sin(bc_t * 1.3))   # the mountains: the signal swells and fades
		if c > q: q = c; best = i
	return [best, q]

# where the station's speaker is now: [sentence index, characters spoken so far (float), the sentence]
# 2026-11-14 (ユーザー「ラジオ、字幕と音声がずれてる」): the line follows the recording itself. radio_news.ogg is the user's
# reading (ニュース_元.wav from 1.2 s, 49.4 s with its tail), read through twice with「繰り返します」between; each sentence's
# span in it, found by its pauses (the second reading falls 24.9 s after the first). sound.gd starts the loop at
# fmod(bc_t, NEWS_LOOP), so the voice and the transcript are on the same clock even when the radio was off
# 2026-11-17: the last sentence re-read with the symptoms (cut_radio.py), 2.75 s longer in each reading
const NEWS_LOOP := 54.9
const NEWS_T := [[0, 0.35, 1.55], [1, 2.3, 8.6], [2, 9.2, 13.15], [3, 13.85, 16.45], [4, 17.45, 23.4], [5, 24.4, 24.95],
	[0, 28.3, 29.45], [1, 30.25, 36.25], [2, 36.85, 40.8], [3, 41.45, 44.1], [4, 45.0, 50.95]]
func _spoken(lines: Array) -> Array:
	var t := fmod(bc_t, NEWS_LOOP)
	var last: Array = NEWS_T[-1]
	for seg in NEWS_T:
		var i: int = seg[0]
		if i >= lines.size(): continue
		var n := float(String(lines[i]).length())
		if t < float(seg[1]): break
		if t < float(seg[2]): return [i, n * (t - float(seg[1])) / (float(seg[2]) - float(seg[1])), lines[i]]
		last = seg
	var k: int = mini(int(last[0]), lines.size() - 1)
	return [k, float(String(lines[k]).length()), lines[k]]

func _radio_note(text: String):
	if rrow.get("note", "") == text: return
	_radio_close()
	var r = _line_row("ラジオ", text)
	rrow = {"note": text, "lb": r[1]}

func _radio_close():
	# a sentence counts as heard when it came through from its start to its end, nearly all of it clear
	if rrow.has("sent") and rrow.station == "news" and rrow.written >= String(rrow.text).length() and rrow.n_all > 0 and rrow.from <= 2:
		if float(rrow.n_clear) / float(rrow.n_all) >= 0.75: heard[rrow.sent] = heard.get(rrow.sent, 0) + 1
		print("STORY radio sentence %d clear %d/%d" % [rrow.sent, rrow.n_clear, rrow.n_all])
	rrow = {}

func _radio_write():
	if rrow.has("lb") and not is_instance_valid(rrow.lb): rrow = {}
	var rq := _reception()
	var q: float = rq[1]
	if rq[0] < 0 or q < 0.12: _radio_note("（雑音）"); return
	var kind: String = STATIONS[rq[0]][2]
	if kind == "music": _radio_note("（音楽）"); return
	if kind == "foreign": _radio_note("（外国語の放送）"); return
	var sp := _spoken(Tl(NEWS))   # a translation keeps # where the place is
	var text: String = sp[2]
	if text.begins_with("（") or text.begins_with("("): _radio_note(text); return   # (試作339: the translated line has a half-width bracket)
	if rrow.get("station", "") != kind or rrow.get("sent", -1) != sp[0]:
		_radio_close()
		var r = _line_row("ラジオ", "")
		var from := int(sp[1])
		rrow = {"station": kind, "sent": sp[0], "text": text, "written": from, "from": from, "segs": [], "lb": r[1], "n_clear": 0, "n_all": 0}
		if from > 0: rrow.segs.append(["gap", ""])    # came in in the middle of it
	var upto := int(sp[1])
	while rrow.written < upto and rrow.written < text.length():
		var ch := text[rrow.written]
		rrow.written += 1
		if ch == ZW: _seg("ok", ch); continue   # a phrase break: not a sound, kept for wrapping the line
		# the signal, moment by moment: dropouts come in clumps
		var wob := 0.5 + 0.5 * sin(bc_t * 4.7 + 2.0 * sin(bc_t * 1.9)) * sin(bc_t * 0.83 + 1.0)
		var clear := q + 0.3 * (wob - 0.5) > 0.6
		# 試作134（ユーザー「聞こえてるのに、聞こえてないと処理されるのが問題」）: where sound.gd plays the voice itself clear (its
		# unmuffled gain exp(-(off/4.5)^2) above ~0.37), every character counts as heard, whatever the swell
		if rq[0] >= 0 and STATIONS[rq[0]][2] == "news" and absf(_khz() - float(STATIONS[rq[0]][0])) < 4.5: clear = true
		if ch == "~":   # the cause (化学工場, ガス): buried in static on the recording too (cut_radio.py), whatever the dial
			_seg("noise", ""); continue
		if ch == "#":
			# the place: it never comes through, but as broken sound, not as a transcriber's label (合格の試し1「露骨。がぎぐで……の方が自然」)
			_seg("name", _garble())
			continue
		rrow.n_all += 1
		if clear: rrow.n_clear += 1; _seg("ok", ch)
		elif q < 0.3: _seg("noise", "")
		else: _seg("gap", "")
	if is_instance_valid(rrow.lb): (rrow.lb as Label).text = _wrap_row(_segs_text(rrow.segs))
	if rrow.written >= text.length(): pass   # closed when the next sentence starts (so it is counted once)

# a place name torn by the signal: two or three syllables of it, different each time it is read out
func _garble() -> String:
	var syl := ["ガ", "ギ", "ザ", "ズ", "ミ", "ム", "ヌ", "グ", "ジ", "キ"]
	var rng := RandomNumberGenerator.new(); rng.seed = int(bc_t / 4.0) * 7919 + rrow.get("sent", 0)
	# 試作339（やること一覧 2-04「ラジオの聞き取れない地名の崩れた音（いまはカタカナ固定。英語用に音節2〜3個）」）: in English
	# the same torn syllables in Latin letters (a reader of English cannot hear katakana as sound)
	if TranslationServer.get_locale().begins_with("en"):
		var lat := ["ga", "gi", "za", "zu", "mi", "mu", "nu", "gu", "ji", "ki"]
		var o := "..."
		for k in rng.randi_range(2, 3): o += lat[rng.randi() % lat.size()] + (", " if k == 0 else "-")
		return o.trim_suffix("-") + "..."
	var out := "……"
	for k in rng.randi_range(2, 3): out += syl[rng.randi() % syl.size()] + ("、" if k == 0 else "")
	return out + "……"

func _seg(kind: String, ch: String):
	var segs: Array = rrow.segs
	if segs.size() > 0 and segs[-1][0] == kind and kind != "name":
		segs[-1][1] += ch
	else:
		segs.append([kind, ch])

func _segs_text(segs: Array) -> String:
	var out := ""
	for sg in segs:
		match sg[0]:
			"ok", "name": out += sg[1]
			"gap": out += T("……")
			"noise": out += T("（雑音）")
	return out

# the unattended playthrough goes on into 第2章: take the radio, sweep the dial past the other stations, find the
# bulletin, hear it through twice
func _demo2():
	var u := func(khz: float) -> float: return (khz - AM_LO) / (AM_HI - AM_LO)
	demo_i = 0; demo_t = 0.0
	demo = [
		["until_free"],
		["go", 0.06, 3.20, 20.0, -10.0, 1.4], ["go", -0.20, 3.35, 29.5, -62.0, 1.8], ["wait", 0.6], ["e"], ["until_free"],
		["look", 2.0, -8.0, 1.4], ["rup", true], ["wait", 1.0],
		["tune", u.call(600.0), 2.2], ["wait", 2.4],       # music
		["tune", u.call(745.0), 2.0], ["wait", 4.0],       # the talk show
		["tune", u.call(880.0), 1.6], ["wait", 1.5],       # nothing
		["tune", u.call(1040.0), 1.4], ["wait", 2.0],      # past it, half there
		["tune", u.call(1012.0), 1.2], ["wait", 2.5],
		["tune", u.call(1017.0), 0.8],
		["until_talk"], ["auto", 1], ["until_free"],      # 大河: where? - もう一回
		["rup", true], ["until_talk"], ["until_free"], ["until_end"],
	]

# ================================================================ 第2章 20:00 in the whole house (試作91)
# The order (決定事項 2026-11-09, ユーザー「賛成！」): the power goes; Taiga takes Mio down to the generator; she starts
# it (the fuel tap, the choke, the switch, the cord: the owner's tape says only 「チョーク 引いてから」); the change-over
# switch lights the lobby and the cellar only (the generator feeds a few circuits); Taiga: 「停電したら、まずラジオだ」;
# the radio on the apple box and Kiryu's rule 1; then the boards (the next prototype). main.gd made the people
# (export_t20: phones out, each with a small torch) and turned the generator's circuit off.
var house := false
var hs := 0                    # 0 the card, 1 dark: follow Taiga, 2 the generator, 3 the lights are on: back up, 4 the radio, 5 the boards
var gen := {"fuel": false, "choke": false, "sw": false, "run": false, "fails": 0, "fails_c": 0, "run_t": 0.0}
var taiga_at := "door"
var taiga_after := ""          # where he goes next, the moment Mio is not looking at him
var taiga_moving := false
const GEN_P := 9.45            # rooms2.GEN (plan): the generator against the cellar's east wall, its panel to the west
const GEN_Y := 6.3
const ZB := -2.45

func gp(x: float, y: float, z: float) -> Vector3:   # plan metres -> Godot
	return g([x - 4.8, 6.3 - y, z])

func _house_ready():
	_page(); _board(); _finder(); _fixed_cam(); _lookers(); _radio()
	has_board = true   # 試作97: she still has Kiryu's board from 第1章 (Tab: what she is to do is in its margin)
	# 試作97: her own phone, out like everyone's: its screen lights her hands and what is just before her (not a beam:
	# the torch is the others'). With the power out it is, with theirs, all the light there is (ユーザー: 停電のあいだの光はスマホだけ)
	var glow := OmniLight3D.new(); glow.name = "mio_phone"; glow.light_color = Color(0.8, 0.88, 1.0)
	glow.light_energy = 0.1; glow.omni_range = 1.2; glow.omni_attenuation = 1.3; glow.shadow_enabled = false
	glow.light_volumetric_fog_energy = 0.0; glow.light_specular = 0.05; glow.position = Vector3(0.12, -0.38, -0.32)
	player.get_node("Head/Camera").add_child(glow)
	if PLACED.is_empty() and "--placedemo" in OS.get_cmdline_user_args(): PLACED = {"pos": fixed_cam.global_position, "basis": fixed_cam.global_basis}   # checking only: as if she had set it at 17:30
	if PLACED.is_empty(): fixed_cam.visible = false
	else:
		fixed_cam.global_position = PLACED.pos; fixed_cam.global_basis = PLACED.basis; _set_rec(true)   # still recording
		# 2026-11-14（ユーザー「20時、カメラが浮いている」）: what it sat on at 17:30 may not be here at 20:00 (第1章's apple box
		# is the dusk's).
		# 2026-11-15（ユーザー「ここにおく」、117 の画に丸）: at 20:00 it is always on the handrail, a third of the way up
		# the stair (story y 2.85 = plan y 3.45, where her finder's rest on the rail is), whatever it sat on at 17:30
		var ry := 2.85
		fixed_cam.global_position = g([0.30, ry, _rail_z(ry) + 0.065])
	_changeover_lever()
	items = {}
	for k in ["kiryu", "natsuki", "makoto", "taiga"]: _person_item(k)
	# 試作176 A9（ユーザー「2章でも調べられるオブジェクトがある状態にしたい」）: as in 第3章 and 第6章, a thing looked at and E is
	# one line of Mio's (story/ch2_20.txt 【20時.見る.＊】). The same things as 第1章's, where they are at 20:00, and the fridge
	var look = func(key: String, p: Vector3, r: float, name: String): items[key] = {"pos": p, "r": r, "kind": "look", "name": name}
	look.call("h_fres", g([-0.10, 2.90, 1.95]), 0.22, "照明")
	look.call("h_cam", g([-0.45, 4.70, 1.36]), 0.16, "桐生のカメラ")
	look.call("h_tape", g([0.35, 4.10, 0.0]), 0.16, "床のテープ")
	look.call("h_shoes", g([0.30, 5.55, -0.12]), 0.35, "靴")
	look.call("h_fridge", g([4.55, 2.3, 1.1]), 0.35, "冷蔵庫")
	# 2026-11-28（ユーザー試作298 #13・#14）: upstairs the tub and the washing machine, and the water tank on the landing
	_mesh_look("h_bath", "bath_tub", 0.45, "浴槽"); _mesh_look("h_washer", "wash_machine", 0.35, "洗濯機"); _mesh_look("h_tank", "polytank_landing", 0.2, "ポリタンク")
	_more_look("m_curry", gp(8.3, 7.5, 0.90), 0.16, "カレーの材料", "20時.見る.カレー"); _more_look("m_clock", gp(6.1, 5.3, 1.95), 0.16, "時計", "20時.見る.時計")
	main.TALK = {}
	main.generator(false)
	if main.env: main.env.tonemap_exposure = 0.0
	# Mio where the take was: on the step above the genkan, facing the hall
	player.global_position = gp(4.95, 2.3, 0.0); player.yaw = PI; player.pitch = 0.0

func _person_item(k: String):
	if not main.T20.has(k) or not main.S.has(k + "_node"): return
	var p: Array = main.T20[k].pos if not (k == "taiga" and taiga_at == "gen") else main.T20.taiga_gen.pos
	items[k] = {"pos": g([p[0], p[1], p[2] + 1.5]), "r": 0.3, "kind": "talk", "name": {"kiryu": "桐生", "natsuki": "夏希", "makoto": "真琴", "taiga": "大河"}[k]}
	if k == "taiga" and taiga_at == "door" and taiga_aside: items[k].pos = gp(TAIGA_DOORWAY[0], TAIGA_DOORWAY[1], 1.5)

func _move_taiga(where: String):
	taiga_at = where
	var J: Dictionary = main.T20.taiga_gen if where == "gen" else main.T20.taiga
	main.place_person("taiga", J.pos, J.yaw)
	_person_item("taiga")
	if looks.has("taiga"):
		var sk: Skeleton3D = main.S.taiga_node.find_children("*", "Skeleton3D", true, false)[0]
		var fwd := sk.global_basis * Vector3(0, 0, 1); fwd.y = 0.0
		looks.taiga.setup(fwd.normalized())

# 試作282（ユーザー「ここの大河、部屋の前に立つ感じで（廊下を歩くときちょっと邪魔なので）」）: back from the cellar he stood
# where the hall meets the cellar's passage, in the way. Now one more step, into the doorway of the room to the north
# (the --ch3map: open at x 4.3〜4.7 from y 6.6 up), facing the hall
const TAIGA_DOORWAY := [4.5, 6.72, 0.0]
var taiga_aside := false
# 試作92: he walks (main.walk_to, Mixamo's legs): the hall's end, the cellar door, down the stair, round to the generator
const TAIGA_PATH := [[4.75, 6.05, 0.0], [5.2, 5.95, 0.0], [5.5, 5.8, 0.0], [5.5, 5.6, 0.0], [5.5, 2.6, ZB], [5.5, 2.15, ZB],
	[6.8, 2.2, ZB], [8.2, 4.6, ZB], [8.5, 6.35, ZB]]
func _walk_taiga(where: String):
	taiga_after = ""; taiga_moving = true
	var path: Array = TAIGA_PATH.slice(1) if where == "gen" else TAIGA_PATH.slice(0, -1)
	if where == "door": path.reverse(); path.append(TAIGA_DOORWAY); taiga_aside = true
	if where == "door" and taiga_at == "change": path.pop_front()   # from the change-over box, not back round the generator
	var dn = main.get_node_or_null("Doors")
	if dn: dn.open_key("door_cellar"); dn.open_key("door_barred")
	var J: Dictionary = main.T20.taiga_gen if where == "gen" else main.T20.taiga
	main.walk_to("taiga", path, func():
		taiga_moving = false; taiga_at = where; _person_item("taiga")
		if where == "door" and taiga_reel: taiga_reel.queue_free(); taiga_reel = null   # set down at the stair's top (the cord runs to the hall's light later)
		if looks.has("taiga"):
			var sk: Skeleton3D = main.S.taiga_node.find_children("*", "Skeleton3D", true, false)[0]
			var fwd := sk.global_basis * Vector3(0, 0, 1); fwd.y = 0.0
			looks.taiga.setup(fwd.normalized()), float(J.yaw))

# B2 (試作127, ユーザー「いつから延長ケーブルが？唐突感がある」): the orange cord of the hall's fresnel comes up from the
# cellar with Taiga. He takes the reel from beside the generator and carries it up in the hand without the phone; it hangs
# from his fist by its handle (godot/props/cord_reel.glb, Tripo, tripo/prep_props.py).
var taiga_reel: Node3D
var taiga_reel_bone := -1
func _taiga_reel():
	if taiga_reel: return
	var ps: PackedScene = load("res://props/cord_reel.glb")
	if ps == null: return
	var sk: Skeleton3D = main.S.taiga_node.find_children("*", "Skeleton3D", true, false)[0]
	var phone_bone := ""
	for ba in sk.find_children("*", "BoneAttachment3D", true, false):
		if ba.find_child("torch", true, false): phone_bone = (ba as BoneAttachment3D).bone_name
	taiga_reel_bone = sk.find_bone("hand_r" if phone_bone.ends_with("_l") else "hand_l")
	var r: Node3D = ps.instantiate()
	var aabb := AABB(); var first := true
	for mi in r.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = (mi as MeshInstance3D).get_aabb()
		aabb = b if first else aabb.merge(b); first = false
	var hold := Node3D.new(); main.add_child(hold); hold.add_child(r)
	var k := 0.36 / maxf(aabb.size.y, 0.01)       # a 30 m reel stands about 36 cm
	r.scale = Vector3.ONE * k
	r.position = -Vector3(aabb.get_center().x, aabb.end.y, aabb.get_center().z) * k   # the handle's top at the fist
	taiga_reel = hold
	print("TAIGA reel bone=%d" % taiga_reel_bone)

func _taiga_reel_tick():
	if taiga_reel == null or taiga_reel_bone < 0: return
	var sk: Skeleton3D = main.S.taiga_node.find_children("*", "Skeleton3D", true, false)[0]
	var hand: Vector3 = sk.global_transform * sk.get_bone_global_pose(taiga_reel_bone).origin
	var fwd := sk.global_basis * Vector3(0, 0, 1); fwd.y = 0.0
	taiga_reel.global_position = hand + Vector3(0, 0.02, 0)
	if fwd.length() > 0.01: taiga_reel.global_basis = Basis.looking_at(fwd.normalized().rotated(Vector3.UP, PI * 0.5), Vector3.UP)

func _house_tick(dt):
	# 2026-12-23（ユーザー、試作349「ここ大河に話しかけられるようにしたい」）: at the window he could not be looked at: his place was still
	# the doorway he had come up to. It is where he stands
	if board_hand and board_hand.pre_on and board_hand.pre_ready and items.has("taiga"):
		items.taiga.pos = (main._rig_of("taiga") as Node3D).global_position + Vector3.UP * 1.4
	_taiga_reel_tick()
	_helpers_tick()
	var cam: Camera3D = player.get_node("Head/Camera")
	var pz: float = player.global_position.y
	if hs == 0:
		hs = 1; main.power_eyes_open()
		talk_with = ""
		_start(B("停電.直後"))
		taiga_after = ""
		return
	# Taiga goes ahead (or back up) while she is not looking at him: there is no walking for the people yet
	if taiga_after != "" and taiga_after != taiga_at and mode == FREE:
		var head: Vector3 = items.taiga.pos
		if not cam.is_position_in_frustum(head) or head.distance_to(cam.global_position) > 7.0:
			_move_taiga(taiga_after); taiga_after = ""
	# 2026-12-25（ユーザー、試作360「ここカメラが切り替わるのやめる」）: no camera changed there. As she came up to the generator the light his phone
	# throws back came on whole, and the owner's tapes went off the machine, in the one frame of his first word: it read as a
	# cut to another shot. Both are done while she is still on the stair, and the light comes up slowly
	if hs == 1 and pz < -0.5 and not main.has_node("gen_spill"): _gen_marks()
	if hs == 1 and mode == FREE:
		if taiga_at == "door" and items.taiga.pos.distance_to(cam.global_position) < 2.4 and not talked.has("t_stair"):
			talked["t_stair"] = 1; talk_with = "taiga"
			_start(B("大河.先に下りる"))
			_walk_taiga("gen")
		elif pz < -0.4 and taiga_at == "door" and not taiga_moving: taiga_after = "gen"
		if taiga_at == "gen" and pz < ZB + 0.5 and player.global_position.distance_to(gp(GEN_P, GEN_Y, ZB)) < 3.6:
			hs = 2; _gen_items(); talk_with = "taiga"; gen.sw = true   # 2026-12-10: he puts the switch on himself
			_start(B("発電機.着いた"))
			_gen_face()
	if hs == 2 and not taiga_moving and taiga_at == "gen": main.torch_at["taiga"] = _gen_next()
	else: main.torch_at.erase("taiga")
	if hs > 2 and main.has_node("gen_spill"):
		var gs: Node = main.get_node("gen_spill"); gs.name = "gen_spill_out"
		var gt := create_tween(); gt.tween_property(gs, "light_energy", 0.0, 1.5); gt.tween_callback(gs.queue_free)
	# a running engine with the choke still out floods and dies
	if gen.run and gen.choke:
		gen.run_t += dt
		if gen.run_t > 28.0 and mode == FREE:   # was 14 (ユーザー 2026-11-14「引綱→チョークの猶予時間を今の倍に」)
			gen.run = false; gen.run_t = 0.0; talk_with = "taiga"
			_start(B("発電機.かぶる"))
	# 試作98: what she is to do with the radio comes up once she is by it (ユーザー「ラジオを触れる画面、触ってから表示させる」)
	if hs == 4 and mode == FREE and not talked.has("radio_near") and items.has("radio") \
			and (items.radio.pos as Vector3).distance_to(cam.global_position) < 1.7 \
			and (-cam.global_basis.z).dot(((items.radio.pos as Vector3) - cam.global_position).normalized()) > 0.6:   # 2026-11-13 (ユーザー「ラジオが選択できるように画面に出てきた。実際にはまだ選択できない」): only where E reaches it (1.9 m) and she faces it
		talked["radio_near"] = 1; talk_with = ""
		_start(B("ラジオ.近く"))
	if hs == 3 and pz > -0.3 and mode == FREE:
		hs = 4; ch2 = true; mode = FREE
		for k in items.keys(): if k.begins_with("g_"): items.erase(k)
		items["radio"] = {"pos": g([RADIO_AT[0], RADIO_AT[1], RADIO_AT[2] + 0.07]), "r": 0.16, "kind": "take", "name": "ラジオ"}
		talk_with = "taiga"
		_start(B("ラジオ.一階に戻った"))

func _gen_items():
	var add = func(key: String, p: Vector3, r: float, name: String): items[key] = {"pos": p, "r": r, "kind": "look", "name": name}
	var x := GEN_P - 0.3   # the panel's face
	add.call("g_fuel", gp(x, GEN_Y + 0.17, ZB + 0.56), 0.06, "燃料のつまみ")
	add.call("g_choke", gp(x, GEN_Y + 0.03, ZB + 0.44), 0.06, "チョーク")
	add.call("g_pull", gp(GEN_P, GEN_Y - 0.42, ZB + 0.42), 0.08, "引き綱")
	add.call("g_gauge", gp(GEN_P, GEN_Y + 0.1, ZB + 0.66), 0.07, "燃料の目盛り")
	if not main.has_node("gen_spill"): _gen_marks()

# 試作313 #7（ユーザー「発電機のテープ、読めないので、いっそのことなしにしようか。でも、どこでインタラクトできるのかはある程度
# 分かるようにもしたい」）: the owner's tapes go. What she can work is what is painted: the fuel tap's yellow lever, the red choke
# and switch, the pull's orange grip (the colours a generator's controls have; the print gives them its orange)
func _gen_marks():
	# 2026-12-23（ユーザー「これテープ読めないんだよね」）: they had never gone. The house is one joined mesh, there is no node by
	# that name; each tape is a surface of it, known by its material
	_hide_surfaces("crew_gen"); _hide_surfaces("crew_gas")
	# what his phone's light throws back off the wall and the concrete: without it only the spot he points at was there, and one
	# did not see that it was a machine, or him behind his arm. Out when the bulb comes on
	var spill := OmniLight3D.new(); spill.name = "gen_spill"; spill.light_color = Color(0.84, 0.89, 1.0); spill.light_energy = 0.0
	spill.omni_range = 2.6; spill.omni_attenuation = 1.1; spill.shadow_enabled = false; spill.light_specular = 0.2; spill.light_volumetric_fog_energy = 0.0
	main.add_child(spill); spill.global_position = gp(GEN_P - 1.0, GEN_Y - 0.25, ZB + 1.35)
	create_tween().tween_property(spill, "light_energy", _arg_f("--genlit=", 0.55), 3.0)   # (2027-01-02, 0.3: on the page it was all one dark, and each thing to do was looked for blind)
	var x := GEN_P - 0.3
	# they are the parts themselves, in their paint: a lever with a ball end, a knob on its stem, a rocker, a rounded grip on its cord.
	# (as flat boxes that shone they printed white, and one read them as blank tape again)
	var mk = func(at: Vector3, m: Mesh, col: Color, lie := Vector3.UP):
		var o := MeshInstance3D.new(); o.mesh = m
		var mt := StandardMaterial3D.new(); mt.albedo_color = col; mt.roughness = 0.5; mt.metallic_specular = 0.2
		mt.emission_enabled = true; mt.emission = col; mt.emission_energy_multiplier = 0.1   # (her phone's light is all there is down here)
		o.material_override = mt; main.add_child(o); o.global_position = at; o.name = "gen_mark"
		if lie != Vector3.UP: o.global_basis = Basis(Quaternion(Vector3.UP, lie.normalized()))
	var ball = func(r: float) -> Mesh:
		var m := SphereMesh.new(); m.radius = r; m.height = r * 2.0; return m
	var bar = func(r: float, h: float) -> Mesh:
		var m := CapsuleMesh.new(); m.radius = r; m.height = h; return m
	var rod = func(r: float, h: float) -> Mesh:
		var m := CylinderMesh.new(); m.top_radius = r; m.bottom_radius = r; m.height = h; return m
	var yellow := Color(0.95, 0.6, 0.02); var red := Color(0.85, 0.06, 0.02); var dark := Color(0.03, 0.03, 0.03)
	var off := gp(x - 1.0, 0, 0) - gp(x, 0, 0)    # off the panel's face, toward her
	var side := gp(0, 1.0, 0) - gp(0, 0, 0)
	var fu := gp(x, GEN_Y + 0.17, ZB + 0.56)
	mk.call(fu + off * 0.012, rod.call(0.022, 0.02), dark, off)
	mk.call(fu + off * 0.026 - side * 0.02 + Vector3(0, 0.004, 0), bar.call(0.008, 0.075), yellow, side + Vector3(0, -0.25, 0))
	mk.call(fu + off * 0.026 - side * 0.055 + Vector3(0, 0.013, 0), ball.call(0.014), yellow)
	var ch := gp(x, GEN_Y + 0.03, ZB + 0.44)
	mk.call(ch + off * 0.018, rod.call(0.006, 0.04), dark, off)
	mk.call(ch + off * 0.04, rod.call(0.02, 0.014), red, off)
	mk.call(gp(x, GEN_Y - 0.1, ZB + 0.56) + off * 0.012, rod.call(0.014, 0.016), red, off)
	var pu := gp(GEN_P, GEN_Y - 0.44, ZB + 0.42)
	mk.call(pu, bar.call(0.014, 0.11), Color(0.95, 0.3, 0.03), off)
	mk.call(pu - side * -0.035 + Vector3(0, 0.0, 0), rod.call(0.004, 0.07), dark, side)

# surfaces of the joined house whose material's name begins so: not drawn
func _hide_surfaces(pre: String):
	var sh := Shader.new(); sh.code = "shader_type spatial;\nrender_mode unshaded, shadows_disabled;\nvoid fragment() { discard; }\n"
	var none := ShaderMaterial.new(); none.shader = sh
	var n := 0
	for o in main.S.env_node.find_children("*", "MeshInstance3D", true, false):
		var mi := o as MeshInstance3D
		if mi.mesh == null: continue
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i)
			if m != null and m.resource_name.begins_with(pre): mi.set_surface_override_material(i, none); n += 1
	print("STORY hid ", n, " surfaces ", pre)

# 2026-12-23（ユーザー「どこに何があるのか、何をすればいいのかをそれとなくわかるようにしたい」）: Taiga's light is on the thing that
# comes next, and moves on when she has done it. Nothing is written; one looks where he points
func _gen_next() -> Vector3:
	var x := GEN_P - 0.3
	var fuel := gp(x, GEN_Y + 0.17, ZB + 0.56); var choke := gp(x, GEN_Y + 0.03, ZB + 0.44); var pull := gp(GEN_P, GEN_Y - 0.42, ZB + 0.42)
	if gen.run: return choke if gen.choke else Vector3.INF
	if not gen.fuel: return fuel
	if not gen.choke and gen.fails_c >= 1: return choke   # (the second thing he had forgotten: after it has coughed once)
	return pull

func _gen_use(key: String):
	talk_with = ""
	match key:
		"g_fuel":
			gen.fuel = not gen.fuel
			if not gen.fuel and gen.run: gen.run = false; _start(B("発電機.燃料.閉めて止まる")); return
			_start(B("発電機.燃料.開ける" if gen.fuel else "発電機.燃料.閉める"))
		"g_choke":
			if gen.run and gen.choke:
				gen.choke = false; gen.run_t = 0.0; talk_with = "taiga"
				_start(B("発電機.チョーク.戻して落ち着く"))
				return
			if gen.run: _start(B("発電機.チョーク.もう戻した")); return
			gen.choke = not gen.choke
			_start(B("発電機.チョーク.引く" if gen.choke else "発電機.チョーク.戻す"))
		"g_sw":
			gen.sw = not gen.sw
			if not gen.sw and gen.run: gen.run = false; _start(B("発電機.スイッチ.切って止まる")); return
			_start(B("発電機.スイッチ.入れる" if gen.sw else "発電機.スイッチ.切る"))
		"g_gauge":
			var k := B("発電機.目盛り")
			if not talked.has("gauge"):
				talked["gauge"] = 1; talk_with = "taiga"
				k += B("発電機.目盛り.大河")
			_start(k)
		"g_pull":
			if gen.run: _start(B("発電機.綱.もう回っている")); return
			if not gen.fuel or not gen.sw:
				gen.fails += 1
				var k := B("発電機.綱.空回り")
				if gen.fails >= 1: talk_with = "taiga"; k += B("発電機.綱.空回り.大河")
				_start(k); return
			if not gen.choke:
				gen.fails_c += 1
				var k := B("発電機.綱.咳")
				if gen.fails_c >= 1: talk_with = "taiga"; k += B("発電機.綱.咳.大河")   # (2026-12-23: at once; it was the second time)
				_start(k); return
			# 2027-01-02（最新の本体のレビュー「20時の地下：手順を短く」、ユーザー「全部渡す」）: it catches, he calls the choke, and it goes back in the same breath: one
			# thing fewer to find in the dark, and no engine to be flooded while she looks for it
			gen.run = true; gen.choke = false; gen.run_t = 0.0; talk_with = "taiga"
			_start(B("発電機.綱.かかる") + B("発電機.チョーク.戻して落ち着く"))
		"g_change":
			if not gen.run or gen.choke: _start(B("切り替え.点かない")); return
			if hs >= 3: _start(B("切り替え.もう下りている")); return
			hs = 3; talk_with = "taiga"
			# 試作282（ユーザー「切り替えスイッチを選択した瞬間に大河は延長コードを持っている状態に（澪が見ていないところで絵の切り替え）」）:
			# she is facing the switch; the reel is in his hand when she turns back (it appeared in his hand while she watched him)
			_taiga_reel()
			if co_lever: create_tween().tween_property(co_lever, "rotation:x", 0.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
			_start(B("切り替え.点く"))

# 2026-12-10（ユーザーが採った「作業の長さを詰める」：スイッチと切り替えは大河）: once the choke is back he walks to the grey
# box under the stair and throws the lever himself; the reel is in his other hand when he turns
const TAIGA_CHANGE := [6.75, 3.75, ZB]
func _taiga_change():
	if hs >= 3: return
	taiga_moving = true
	main.walk_to("taiga", [[8.2, 4.6, ZB], TAIGA_CHANGE], func():
		taiga_moving = false; taiga_at = "change"
		hs = 3; talk_with = "taiga"
		_taiga_reel()
		if co_lever: create_tween().tween_property(co_lever, "rotation:x", 0.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		_start(B("切り替え.点く")))

# 試作98: the change-over switch's lever (ユーザー「上下に動くレバー付けますか。シナリオに合わせて下がる」): it hangs
# from its pivot on the case's side (rooms2.py changeover_pivot), up before, down once she throws it
var co_lever: Node3D
func _changeover_lever():
	# 試作98 (ユーザー「地下、レバーついてない」): a thin black rod of 16 cm read as a crack in the dark. Now a lever one
	# knows at a glance: a small grey base on the box's side, a pale arm and a red ball, 30 cm long
	co_lever = Node3D.new(); co_lever.name = "changeover_lever"
	main.add_child(co_lever)
	co_lever.global_position = gp(6.135, 3.9, ZB + 1.38)
	var steel := StandardMaterial3D.new(); steel.albedo_color = Color(0.78, 0.78, 0.76); steel.metallic = 0.3; steel.roughness = 0.4
	var red := StandardMaterial3D.new(); red.albedo_color = Color(0.9, 0.12, 0.06); red.roughness = 0.4
	var grey := StandardMaterial3D.new(); grey.albedo_color = Color(0.32, 0.33, 0.33); grey.roughness = 0.6
	# the plate stays put (a sibling of the pivot): it faces out of the wall the lever stands on
	var plate := MeshInstance3D.new(); var pb := BoxMesh.new(); pb.size = Vector3(0.07, 0.12, 0.012)
	plate.mesh = pb; plate.material_override = grey; main.add_child(plate)
	plate.global_position = co_lever.global_position + Vector3(0, 0, 0.022)   # on the box's side (plan y 3.86), behind the swing
	var arm := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.011; cm.bottom_radius = 0.011; cm.height = 0.26
	arm.mesh = cm; arm.material_override = steel; arm.position = Vector3(0, -0.13, 0); co_lever.add_child(arm)
	var hub := MeshInstance3D.new(); var hm := CylinderMesh.new(); hm.top_radius = 0.022; hm.bottom_radius = 0.022; hm.height = 0.05
	hub.mesh = hm; hub.material_override = steel; hub.rotation.z = PI / 2   # its axle along the swing's; co_lever.add_child(hub)
	var ball := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.028; sm.height = 0.056
	ball.mesh = sm; ball.material_override = red; ball.position = Vector3(0, -0.28, 0); co_lever.add_child(ball)
	co_lever.rotation.x = PI if hs < 3 else 0.0

func _gen_flicker():
	# the bulbs come up unsteady on the engine (main.gd _house_flicker 'gen' keeps them breathing after)
	for k in ["lamp_lobby", "lamp_cellar", "lamp_cellarw"]:
		if not main.lights.has(k): continue
		var l: Light3D = main.lights[k]; var e: float = l.get_meta("e")
		l.set_meta("e", 0.0)
		var tw := create_tween()
		tw.tween_method(func(x): l.set_meta("e", e * x), 0.0, 0.6, 0.15)
		tw.tween_method(func(x): l.set_meta("e", e * x), 0.6, 0.2, 0.2)
		tw.tween_method(func(x): l.set_meta("e", e * x), 0.2, 1.0, 0.8)

func _house_conv(key: String, n: int) -> Array:
	var looks := {"h_fres": "照明", "h_cam": "桐生のカメラ", "h_tape": "床のテープ", "h_shoes": "靴", "h_fridge": "冷蔵庫", "h_bath": "浴槽", "h_washer": "洗濯機", "h_tank": "ポリタンク"}
	if looks.has(key): return B("20時.見る." + looks[key])
	match key:
		"kiryu":
			if hs == 5: return B("20時.桐生.板")
			if hs <= 2: return B("20時.桐生.暗い.一回目" if n == 0 else "20時.桐生.暗い.二回目から")
			return B("20時.桐生.点いた")
		"natsuki":
			if hs == 5 and BOARD_WINS > 1: return B("20時.夏希.板")   # (#8: her phone's light on a window: only when they each took one)
			return B("20時.夏希.暗い" if hs <= 2 else "20時.夏希.点いた")
		"makoto":
			if hs == 5 and BOARD_WINS > 1: return B("20時.真琴.板")
			if hs == 5: return B("20時.真琴.二回目から")
			return B("20時.真琴.一回目" if n == 0 else "20時.真琴.二回目から")
		"taiga":
			if hs == 5 and wins_done < BOARD_WINS: return B("20時.大河.板.一階")
			if hs == 5 and taiga_at == "out": return B("20時.大河.板.照らす")
			if hs == 5: return B("20時.大河.板.地下へ")
			if hs == 1: return B("20時.大河.地下へ")
			if hs == 2 and gen.run: return B("20時.大河.発電機.かかった" if gen.choke else "20時.大河.発電機.回った")   # 2026-11-13 (ユーザー「発電機が点いたんだから別の台詞に」)
			if hs == 2: return B("20時.大河.発電機")
			return B("20時.大河.戻ろう")
	return []

# 2026-11-13 (ユーザー「真琴たち、窓がないところを照らしてる。配置変える」): while the boards go up, Kiryu, Natsuki and Makoto
# each stand 0.9 m inside a window (the nearest one to where each was, not the same one twice) and face it, so the
# phone in the hand lights a window, not a wall
func _helpers_to_windows():
	if wins.is_empty(): return
	# 2026-12-11（ユーザー、試作321 #8「旧版のセリフと立ち位置が残っている」）: with one window to board (#7) the others had
	# still gone off each to a window of their own with a phone's light, from when every window was boarded. They stay
	# 2026-12-20（ユーザー試作333「板打ちを始める場面、夏希と真琴はそれぞれの持ち場にいるように」）: with one window, Natsuki and
	# Makoto go each to a window of their own again (Kiryu stays by the radio, as since 試作321 #8)
	var who_go := ["makoto", "natsuki", "kiryu"] if BOARD_WINS > 1 or "--helpers" in OS.get_cmdline_user_args() else ["makoto", "natsuki"]
	var mid := Vector3.ZERO
	for w in wins: mid += w.c
	mid /= wins.size()
	var taken := {0: true, 4: true, 5: true}   # the windows the demo (the playthrough) boards: keep Mio's way to them clear
	for k in who_go:
		var rig: Node3D = main._rig_of(k)
		if rig == null: continue
		var best := -1; var bd := 1e9
		# 2026-11-14 (ユーザー「真琴、別の窓（隣の部屋）を照らしていてほしい」): the living room's west window is behind the screen;
		# Makoto takes the dining room's west window, through the wide opening (plan x 0, y 5.4..7.0)
		var near_to: Vector3 = Vector3(-4.8, 1.4, -0.1) if k == "makoto" else rig.global_position
		for i in range(wins.size()):
			if taken.has(i): continue
			var d: float = (wins[i].c as Vector3).distance_to(near_to)
			if d < bd: bd = d; best = i
		if best < 0: continue
		taken[best] = true
		var c: Vector3 = wins[best].c
		var inward := mid - c; inward.y = 0.0
		if inward.length() < 0.01: continue
		var at := c + inward.normalized() * 0.9; at.y = 0.0
		var to := c - at
		# 2026-11-17 夜（ユーザー「桐生が喋り終わったらフッと消える」）: not at once in front of her; each goes to the window
		# when Mio is not looking at them (_helpers_tick)
		helpers_pending[k] = [[at.x, -at.z, 0.0], atan2(to.x, to.z), at + Vector3.UP * 1.5]   # 2026-11-13: +PI had them face the room (the light away from the window)

var helpers_pending := {}

# ---------------------------------------------------------------- someone opens the front door by hand (2026-11-17 夜)
# The leaf is 1.1 m (x 4.45..5.55, hinge at 4.45) and opens inward: whoever stood within 1.1 m of the hinge was swept through.
# They stop by the knob's side, put the hand on it (reach.gd), the door comes to them a little, they step back with it
# out of its way, let go, and it goes on open. then(rest) is called with the door's shut angle.
func _front_knob(near: Vector3) -> Node3D:
	if main.door_pivot == null: return null
	var best: Node3D = null; var bd := 1e9
	for mi in main.door_pivot.find_children("*knob*", "MeshInstance3D", true, false):
		var c: Vector3 = ((mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()).get_center()
		if c.distance_to(near) < bd: bd = c.distance_to(near); best = mi
	return best

# 2026-12-26（採点「耳が白くとがって出る」「22時の夏希は首が無く見える」）: dark hair before a dark wall prints as one black, and leaves
# the ears, or a jersey with no head on it. A thin edge on the hair where it turns away from the eye: the head's own outline
# (faceink.gd draws it: the hair and the face are one mesh)
func _hair_edge(k: String, amt := 0.05, ear := 0.85):
	amt = _farg_edge(amt)
	var r: Node3D = main._rig_of(k)
	if r == null: return
	for q: MeshInstance3D in r.find_children("*_head", "MeshInstance3D", true, false):
		for i in q.get_surface_override_material_count():
			var d := q.get_surface_override_material(i)
			if d and d.next_pass is ShaderMaterial: (d.next_pass as ShaderMaterial).set_shader_parameter("hair_edge", amt); (d.next_pass as ShaderMaterial).set_shader_parameter("ear", ear if amt > 0.0 else 0.0)
func _farg_edge(d: float) -> float:   # check only: --hairedge=N
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--hairedge="): return float(a.substr(11))
	return d

func _reach(k: String, to: Node3D, fallback: Vector3) -> Node:
	var sk: Skeleton3D = main.S[k + "_node"].find_children("*", "Skeleton3D", true, false)[0]
	var rc: Node = load("res://scripts/reach.gd").new()
	rc.target_node = to; rc.target = fallback
	sk.add_child(rc)
	return rc

func _front_open_by(k: String, then: Callable, zb := -0.18, wide := 85.0, via := [], face = atan2(0.0, -1.0)):
	if main.door_pivot == null: then.call(0.0); return
	var rest: float = main.door_pivot.rotation.y
	_porch_light(rest)
	main.set_meta("door_by_hand", "door_front")   # (doors.gd leaves it alone while it is swung by hand; the scene takes the meta off)
	var at := [5.3, 0.62, zb]
	main.walk_to(k, via + [at], func():
		var rig: Node3D = main._rig_of(k)
		var rc := _reach(k, _front_knob(rig.global_position + Vector3.UP), gp(5.4, 0.05, 1.0))
		var tw := create_tween()
		tw.tween_property(rc, "w", 1.0, 0.45).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(func(): preload("res://scripts/sound.gd").one(self, "door_open", -4.0, gp(5.0, 0.0, 1.0)))
		tw.tween_property(main.door_pivot, "rotation:y", rest + deg_to_rad(24.0), 0.6).set_trans(Tween.TRANS_SINE)
		# a step back with it, still facing the door
		# 試作232（ユーザー「扉を開けて出るアニメーションが変」）: she slid back 0.6 m on still feet while the door swung to 80°.
		# Half a step now (out of the leaf's sweep at 50°), and the door only so far as she needs to go through
		var back: Vector3 = gp(5.4, 0.88, zb)
		# 試作313 #18（ユーザー「家出るアニメーションが変。細かく見て、人間がドアを開けて外に出る一連として自然な流れに」）と #27
		# （「桐生が家を出る場面、扉をすり抜けて出ていっている」）: the half step back slid on still feet, and the door stopped at 52°,
		# its edge 0.67 m from the jamb where she went through it (a body is 0.45 wide: the leaf went through her shoulder).
		# Now her feet step back (the walk run backwards for the half step), she lets the knob go as the door passes her, and
		# swings it on wide open (85°, back against the hall wall's side) as she turns to go through the middle of the opening
		var ap: AnimationPlayer = main.S[k + "_node"].find_children("*", "AnimationPlayer", true, false)[0] if main.S.has(k + "_node") else null
		tw.tween_callback(func(): if ap and ap.has_animation("walk/walk"): ap.play("walk/walk", 0.2, -0.75))
		tw.tween_property(rig, "global_position", Vector3(back.x, rig.global_position.y, back.z), 0.8).set_trans(Tween.TRANS_SINE)
		tw.parallel().tween_property(main.door_pivot, "rotation:y", rest + deg_to_rad(52.0), 1.0).set_trans(Tween.TRANS_SINE)
		tw.parallel().tween_property(rc, "w", 0.0, 0.4).set_delay(0.35)
		tw.tween_callback(func():
			if ap and ap.has_animation(main.stand_of(k)): ap.play(main.stand_of(k), 0.25)
			if main.S.has(k + "_col"): (main.S[k + "_col"] as Node3D).global_position = rig.global_position
			rc.queue_free()
			create_tween().tween_property(main.door_pivot, "rotation:y", rest + deg_to_rad(wide), 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			then.call(rest)),
		face)
# 2026-11-28（ユーザー試作298 #20「扉が閉まっている状態で夏希が外に出ていく」、#28 桐生も）: the door did open, but at night the
# opening was as dark as the leaf, and she went out into black that read as the shut door. The storm's grey night comes in
# through the opening as far as the door is open (the porch side; none while it is shut), and the one going out is a shape
# against it
var porch: OmniLight3D
func _porch_light(rest: float):
	if porch != null or "--noporch" in OS.get_cmdline_user_args(): return
	porch = OmniLight3D.new(); porch.name = "porch_night"; porch.light_color = Color(0.62, 0.72, 0.9); porch.light_energy = 0.0
	porch.omni_range = 3.2; porch.omni_attenuation = 1.2; porch.shadow_enabled = true; porch.light_specular = 0.05
	main.add_child(porch); porch.global_position = gp(5.0, -0.9, 1.6)
	get_tree().process_frame.connect(func():
		if not is_instance_valid(porch) or main.door_pivot == null: return
		porch.light_energy = 0.9 * clampf(absf(wrapf(main.door_pivot.rotation.y - rest, -PI, PI)) / deg_to_rad(45.0), 0.0, 1.0))

func _helpers_tick():
	if helpers_pending.is_empty(): return
	var cam: Camera3D = player.get_node("Head/Camera")
	for k in helpers_pending.keys():
		if talk_with == k and mode == TALK: continue   # not while she is talking to them
		var rig: Node3D = main._rig_of(k)
		if rig == null: helpers_pending.erase(k); continue
		var seen := false
		for h in [0.3, 1.0, 1.6]:
			var p: Vector3 = rig.global_position + Vector3.UP * h
			if cam.is_position_in_frustum(p) and cam.global_position.distance_to(p) < 14.0:
				var hq := PhysicsRayQueryParameters3D.create(cam.global_position, p); hq.exclude = [player.get_rid()]
				var hit := get_viewport().world_3d.direct_space_state.intersect_ray(hq)
				if hit.is_empty() or (hit.position as Vector3).distance_to(p) < 0.4: seen = true
		if seen: continue
		var q: Array = helpers_pending[k]
		main.place_person(k, q[0], q[1])
		if items.has(k): items[k].pos = q[2]
		helpers_pending.erase(k)

# ================================================================ 第2章: the boards (試作92)
# After rule 1 Taiga brings boards up from the cellar and they board the ground floor's windows from inside (rooms2.boards,
# board_*, hidden until now). Mio does three windows herself (E on a window shows its boards); the others do the rest
# while she is busy. Then the cellar's small window, the generator's exhaust, which can only be boarded from outside: out
# by the back door, round the north-east corner. When it is done: the cut to 23:00 (ch2_cut).
var wins := []                 # [{"boards": [MeshInstance3D], "c": Vector3}], one per window
var wins_done := 0
var win_mine := []             # the ones she boarded herself
# 2026-12-05（決定事項、レビュー③「澪が手で打つ一階の窓は2つ」）: two windows, then 【板.残りはみんなが】; the cellar's four get the care
var BOARD_WINS: int:
	# 2026-12-11（ユーザー、試作321 #7「そもそも塞ぐ窓はひとつでいいかもね」）: one by hand (with Taiga), then the cellar's
	get: return (2 if "--boards2" in OS.get_cmdline_user_args() else 1) if (BOARDS_BY_HAND and not "--boards=key" in OS.get_cmdline_user_args()) else 3
var cellar_boards := []
var cellar_done := false
const CELLAR_WIN := [10.0, 6.45, -1.4]     # plan: the cellar's window in the east wall (rooms2.boards)

func _boards_start():
	hs = 5; ch2 = false
	holding_radio = false; radio_up = false; player.look_enabled = true; _torches(true)
	_radio_rest()
	items.erase("radio")
	var found := []
	for mi in main.S.env_node.find_children("board_*", "MeshInstance3D", true, false):
		mi.visible = false
		if String(mi.name).begins_with("board_cellar"): cellar_boards.append(mi)
		else: found.append(mi)
	# one window = the boards whose centres chain together within 0.45 m (a window's boards are 0.12-0.26 m apart, windows are a wall's length apart)
	wins = []
	var left := found.duplicate()
	while not left.is_empty():
		var grp := [left.pop_back()]
		var i := 0
		while i < grp.size():
			var a: Vector3 = (grp[i] as Node3D).global_position
			for j in range(left.size() - 1, -1, -1):
				if (left[j] as Node3D).global_position.distance_to(a) < 0.45: grp.append(left[j]); left.remove_at(j)
			i += 1
		var c := Vector3.ZERO
		for b in grp: c += (b as Node3D).global_position
		wins.append({"boards": grp, "c": c / grp.size()})
	# 試作282（ユーザー「ここ、まず大河の傍に行って、木材を受け取るのはどうだろう」）: the windows take boards only once she has
	# gone to Taiga and taken hers from him (【板.受け取る】, ＞boards_take)
	boards_wait = true
	print("STORY boards windows %d cellar %d" % [wins.size(), cellar_boards.size()])
	# 試作313 #8（ユーザー「ラジオの場面、桐生たちがいなくなっている」）: they left for the windows as soon as she looked away, while
	# Taiga was still down in the cellar. They stay by the radio until he has handed out the boards (_boards_take)
	talk_with = "taiga"
	# 試作125 (ユーザー「ここの大河、足が変だから普通に立っているように」): he stood in the 20:00 pose (a step half taken)
	if main.S.has("taiga_node"): main.set_stand("taiga", "talk/idle", 0.0)
	# 試作176 A8（ユーザー「ずっと大河を見てると、パッと切り替わって急に木を持っているのが気持ち悪い」）: the planks came into his
	# hands where he stood. He goes down the cellar stair for them, out of her sight, and comes up with them (as she says he did)
	if not main.S.has("taiga_node") or ARGS_HAS_NOWALK():
		main.carry_boards("taiga", true); script_q.append_array(B("板.始まり")); return
	var rig: Node3D = main._rig_of("taiga")
	var here := [rig.global_position.x + 4.8, rig.global_position.z + 6.3, 0.0]
	var down := [[5.2, 5.95, 0.0], [5.5, 5.8, 0.0], [5.5, 5.6, 0.0], [5.5, 3.6, ZB * (5.6 - 3.6) / 3.0]]
	var up := [[5.5, 5.6, 0.0], [5.5, 5.8, 0.0], [5.2, 5.95, 0.0], here]
	var dn = main.get_node_or_null("Doors")
	if dn: dn.open_key("door_cellar")
	taiga_moving = true
	main.walk_to("taiga", down, func():
		main.carry_boards("taiga", true)
		main.walk_to("taiga", up, func():
			taiga_moving = false
			if mode == FREE: _start(B("板.始まり"))
			else: script_q.append_array(B("板.始まり")), PI))

var boards_wait := false
var board_hand: Node = null   # 手の遊び②（boarding.gd）: the window she is boarding by hand
const BOARDS_BY_HAND := true   # false: 前の板打ち（窓に Ｅ ひとつで板が付く）に戻す
# 2026-12-22（改善点の提案 9、boarding.gd prepare）: one window, begun by Taiga; she goes down for the other box of nails, and
# comes back to him with four boards up
const NAILS_AT := [8.14, 1.5, 0.0]   # plan, on the second rack's third shelf (rooms2.py crack_1)
var nails_have := false
var nails_box: Node3D
func _taiga_starts():
	_helpers_to_windows()
	var best := -1; var bdd := 1e9
	for i in wins.size():
		var d: float = (wins[i].c as Vector3).distance_to(gp(2.0, 8.0, 1.4))
		if d < bdd: bdd = d; best = i
	if best < 0: return
	board_win = best
	if board_hand == null: board_hand = preload("res://scripts/boarding.gd").new(self); board_hand.name = "boarding"; add_child(board_hand)
	board_hand.prepare(wins[best].c, wins[best].boards)
	taiga_at = "door"
	nails_box = _nail_box(); main.add_child(nails_box)
	nails_box.global_position = gp(NAILS_AT[0], NAILS_AT[1], ZB + 0.925); nails_box.rotation.y = 0.25
	items["nails"] = {"pos": nails_box.global_position + Vector3.UP * 0.05, "r": 0.2, "kind": "take", "name": "釘の箱"}
var board_win := -1

func _nail_box() -> Node3D:
	var r := Node3D.new()
	var card := StandardMaterial3D.new(); card.albedo_color = Color(0.62, 0.46, 0.29); card.roughness = 0.95
	for q in [[Vector3(0.17, 0.075, 0.11), Vector3(0, 0.0375, 0)], [Vector3(0.174, 0.022, 0.114), Vector3(0, 0.069, 0)]]:
		var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = q[0]; m.mesh = bm; m.position = q[1]; m.material_override = card
		m.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC; r.add_child(m)
	var lb := Label3D.new(); lb.text = "釘"; lb.font = Type.say(); lb.font_size = 96; lb.pixel_size = 0.0005; lb.modulate = Color(0.1, 0.09, 0.08); lb.outline_size = 0; lb.shaded = true
	lb.position = Vector3(0, 0.03, -0.0565); lb.rotation.y = PI; r.add_child(lb)
	return r

func _nails_take():
	nails_have = true; boards_wait = false; items.erase("nails")
	preload("res://scripts/sound.gd").one(self, "tripod_bump", -14.0, nails_box.global_position)
	nails_box.visible = false
	items["w_%d" % board_win] = {"pos": wins[board_win].c, "r": 0.45, "kind": "look", "name": "窓"}
	talk_with = ""; _start(B("板.釘"))

func _boards_take():
	boards_wait = false
	_helpers_to_windows()
	for i in range(wins.size()):
		# 試作313 #12（ユーザー「三回目、意図しない位置で板打ち作業が始まる。本当はリビングのマドのはずなのに、スクリーンのところに
		# なってる」）: the living room's west window stands behind the screen (the others board it, 【板.残りはみんなが】)
		var pc: Vector3 = wins[i].c
		if pc.x + 4.8 < 0.4 and pc.z + 6.3 > 0.8 and pc.z + 6.3 < 2.0: continue
		items["w_%d" % i] = {"pos": wins[i].c, "r": 0.45, "kind": "look", "name": "窓"}
	if main.S.has("taiga_node"):
		preload("res://scripts/sound.gd").one(self, "tripod_bump", -14.0, main._rig_of("taiga").global_position + Vector3.UP)

func ARGS_HAS_NOWALK() -> bool: return "--boardsnow" in OS.get_cmdline_user_args()   # stills: the planks in his hands at once

func _board_use(key: String):
	talk_with = ""
	if key == "w_cellar":
		# only from outside: from the cellar the window is up by the ceiling, behind the old shelves
		if player.global_position.x < gp(CELLAR_WIN[0] + 0.15, 0.0, 0.0).x:
			_start(B("板.地下の窓.届かない")); return
		cellar_done = true; items.erase("w_cellar")
		_hammer_start()
		return
	var w: Dictionary = wins[int(key.substr(2))]
	items.erase(key)
	win_mine.append(int(key.substr(2)))
	if nails_box and nails_have and board_hand and board_hand.pre_on:   # the box goes down beside the boards
		var bw: Dictionary = board_hand.W
		nails_box.global_position = bw.o + bw.out * 0.62 - bw.s * bw.sp * 0.42; nails_box.rotation.y = atan2(-bw.out.x, -bw.out.z) + 0.2; nails_box.visible = true
	# 2026-12-01（決定事項 19時30分、試し）: by hand. ユーザー 20時31分「ダメだったらすぐに前のように戻せるように」: BOARDS_BY_HAND = false
	# (or --boards=key for a check) gives back the one-key windows; the code of both stays
	if BOARDS_BY_HAND and not "--boards=key" in OS.get_cmdline_user_args():
		if board_hand == null: board_hand = preload("res://scripts/boarding.gd").new(self); board_hand.name = "boarding"; add_child(board_hand)
		board_hand.begin(w.c, w.boards, wins_done, func(open: float): _board_after(open))
		return
	for b in w.boards: (b as Node3D).visible = true
	_board_after(-1.0)

func _board_after(open: float):
	talk_with = ""
	wins_done += 1
	var k := B(["板.一つ目", "板.二つ目", "板.三つ目"][min(wins_done - 1, 2)])
	if wins_done == 2 and open >= 0.0 and open < 0.02: k = B("板.二つ目.隙間なし")   # (by hand: the line about the gap only when she left one)
	if wins_done == BOARD_WINS:
		talk_with = "taiga"
		k += B("板.残りはみんなが")
	elif open >= 0.0 and not demo_on:   # (the unattended run walks to each window itself)  試作310 の感想（ユーザー「板をすべて使ったら、次の窓へいくように」）: by hand, on to the next window
		k = k + [{"do": "boards_next"}]
	_start(k)

func _boards_next():
	var best := ""; var bd2 := 1e9
	for key in items.keys():
		if not String(key).begins_with("w_") or key == "w_cellar": continue
		var d: float = (items[key].pos as Vector3).distance_to(player.global_position)
		if d < bd2: bd2 = d; best = key
	if best == "": return
	# a short dip to black: she carries the rest of the boards over (begin() sets her before the window)
	var cl := CanvasLayer.new(); cl.layer = 50; add_child(cl)
	var r := ColorRect.new(); r.color = Color(0, 0, 0, 0); r.set_anchors_preset(Control.PRESET_FULL_RECT); r.mouse_filter = Control.MOUSE_FILTER_IGNORE; cl.add_child(r)
	var tw := create_tween()
	tw.tween_property(r, "color:a", 1.0, 0.35)
	tw.tween_callback(func(): _board_use(best))
	tw.tween_interval(0.25)
	tw.tween_property(r, "color:a", 0.0, 0.45)
	tw.tween_callback(cl.queue_free)

# ---------------------------------------------------------------- 手の遊び①：地下の小窓の板打ち（決定事項 2026-11-23 7時33分）
# 試作281（ユーザー「何をすればいいのか混乱した。手とかなづちの絵が実際に打っているように見えない。カメラ設置シーンみたいな感じで
# ちょっと別の絵になってもいい。ベストなやり方を」）: a cut to the board from beside it, lit by Taiga's phone held over it. Her
# right hand and the hammer in it come in from the right. Ｅ held draws the hammer back; let go, it comes down on the nail.
# Drawn back well (a breath), the nail goes a third in; let go at once, it only taps; held too long, the arm shakes and the
# nail bends. Three nails a board, four boards.
# No gauge, no count: the nail heads and the sound say it. The bracketed key is there until the first nail is in
var ham_on := false
var ham: Node3D                 # the swing's pivot (her elbow), hammer and arm under it
var ham_cam: Camera3D
var ham_light: SpotLight3D
var ham_t := 0.0
var ham_board := 0
var ham_hits := 0
var ham_miss := 0
var ham_bent := 0
var ham_rest := []
var ham_nails := []             # this board's three nail heads [{n: Node3D, at: Vector3, sunk: float}]
var ham_st := "ready"           # ready | raise | swing | back
var ham_hold := 0.0
var ham_ang := 0.0
var ham_any := false
var ham_slammed := false       # (レビュー③) the shutter slammed on the fourth board's last blow
var ham_slammed_said := false
var ham_mid := Vector3.ZERO
var ham_out := Vector3.ZERO
var ham_side := Vector3.ZERO
const HAM_UP := 52.0            # the hammer drawn back (deg)
const HAM_GOOD := [0.28, 1.05]  # held this long: a full blow
func _hammer_start():
	ham_on = true; ham_board = 0; ham_hits = 0; ham_miss = 0; ham_t = 0.0; ham_bent = 0; ham_st = "ready"; ham_any = false
	player.move_enabled = false; player.look_enabled = false
	# 試作281: the cut is to a small set of its own, below the ground (HAM_SET): a piece of the wall with the window's black,
	# copies of the four boards laid as they lie on the house, the phone's light. Under the porch stair the house's own
	# geometry stood between any camera and the board. The house's boards are hidden till the cut ends, then stand nailed
	var wmid := Vector3.ZERO
	for bd in cellar_boards: wmid += (bd as Node3D).global_position
	wmid /= maxf(1.0, float(cellar_boards.size()))
	var bw := Basis(Vector3.UP.cross(Vector3.RIGHT).normalized(), Vector3.UP, Vector3.RIGHT)   # the house's (side, up, out) at the window
	var M := bw.inverse()                                                                   # → the set's (x, y, z)
	ham_set = Node3D.new(); ham_set.name = "ham_set"; main.add_child(ham_set); ham_set.global_position = HAM_SET
	ham_mid = HAM_SET; ham_out = Vector3.BACK; ham_side = Vector3.UP.cross(ham_out).normalized()
	var wallm := StandardMaterial3D.new(); wallm.albedo_color = Color(0.2, 0.17, 0.14); wallm.roughness = 0.9
	var wall := MeshInstance3D.new(); var wb := BoxMesh.new(); wb.size = Vector3(5.0, 3.5, 0.06); wall.mesh = wb; wall.material_override = wallm
	ham_set.add_child(wall); wall.position = Vector3(0, 0.1, -0.06)
	var hole := MeshInstance3D.new(); var hq := QuadMesh.new(); hq.size = Vector2(0.62, 0.42); hole.mesh = hq
	var holem := StandardMaterial3D.new(); holem.albedo_color = Color(0.0, 0.0, 0.0); holem.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hole.material_override = holem; ham_set.add_child(hole); hole.position = Vector3(0, 0, -0.028)
	var ground := MeshInstance3D.new(); var gb := BoxMesh.new(); gb.size = Vector3(5.0, 0.04, 3.0); ground.mesh = gb
	var gm := StandardMaterial3D.new(); gm.albedo_color = Color(0.06, 0.055, 0.05); gm.roughness = 1.0; ground.material_override = gm
	ham_set.add_child(ground); ground.position = Vector3(0, -0.62, 1.4)
	ham_rest = []; ham_b = []; ham_axis = []; ham_org = []; ham_face = []
	for bd in cellar_boards:
		var n := bd as MeshInstance3D
		n.visible = false
		var c := n.duplicate(0) as MeshInstance3D; ham_set.add_child(c)
		c.global_transform = Transform3D(M * n.global_basis, HAM_SET + M * (n.global_position - wmid))
		c.visible = false
		ham_b.append(c); ham_org.append(c.global_position)
		var ab := c.get_aabb()
		ham_rest.append(c.global_transform * ab.get_center())   # the board's middle (its origin is at one end)
		var li := 0   # the long way: the basis column scaled longest (the boards are unit cubes, scaled)
		for k in 3:
			if (c.global_basis[k] * ab.size[k]).length() > (c.global_basis[li] * ab.size[li]).length(): li = k
		var ax: Vector3 = c.global_basis[li].normalized()
		if ax.dot(ham_side) < 0.0: ax = -ax
		ham_axis.append(ax)
		var face := 0.0   # from the middle to the face toward her
		for k in 3: face += absf(c.global_basis[k].dot(ham_out)) * ab.size[k] * 0.5
		ham_face.append(face)
	# the camera: low beside the window, a little to her left of it, the board and the nail between it and her hand
	ham_cam = Camera3D.new(); ham_cam.fov = 46.0; main.add_child(ham_cam)
	var pc: Camera3D = player.get_node("Head/Camera")
	ham_cam.attributes = pc.attributes; ham_cam.near = 0.02; ham_cam.far = 3.0   # only the set
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.0, 0.0, 0.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.25, 0.3, 0.4); env.ambient_light_energy = 0.25
	if pc.environment: env.tonemap_mode = pc.environment.tonemap_mode
	elif main.env: env.tonemap_mode = main.env.tonemap_mode
	ham_cam.environment = env
	ham_cam.global_position = ham_mid + ham_out * 0.62 - ham_side * 0.42 + Vector3.UP * 0.16
	ham_cam.look_at(ham_mid + ham_out * 0.06 + ham_side * 0.05, Vector3.UP)
	ham_cam.make_current()
	# Taiga's phone over it (in the world: he stands on the porch stair holding it out)
	ham_light = SpotLight3D.new(); ham_light.light_color = Color(0.86, 0.9, 1.0); ham_light.light_energy = 1.3
	ham_light.spot_range = 3.0; ham_light.spot_angle = 48.0; ham_light.spot_attenuation = 1.4; ham_light.shadow_enabled = true
	ham_set.add_child(ham_light)
	ham_light.look_at_from_position(ham_mid + ham_out * 0.9 + ham_side * 0.3 + Vector3.UP * 0.75, ham_mid, Vector3.UP)
	# 試作310 の感想 #19（ユーザー「暗いので、横からスマホの光とかいれましょうか」）: Taiga's phone held low from the left,
	# raking across the boards (their grain, the nail heads and their shadows read), and brighter
	ham_light.light_energy = 0.42   # (2.6 with the pale new boards printed them blank)
	var side_l := SpotLight3D.new(); side_l.light_color = Color(0.88, 0.92, 1.0); side_l.light_energy = 0.55
	side_l.spot_range = 2.5; side_l.spot_angle = 40.0; side_l.spot_attenuation = 1.1; side_l.shadow_enabled = true; side_l.light_volumetric_fog_energy = 0.0
	ham_set.add_child(side_l)
	side_l.look_at_from_position(ham_mid - ham_side * 0.75 + ham_out * 0.35 + Vector3.UP * 0.12, ham_mid + ham_side * 0.1, Vector3.UP)
	# 2026-12-23: the set lies 60 m under the house, so the shadow budget (main.gd) took both for lamps far off and put them out a
	# moment after the cut: the boards were black. They are this picture's own
	for l in [ham_light, side_l]: l.set_meta("own_shadow", true)
	_ham_show(0)
	_ham_hand()
	note_lb.text = T(HAM_KEY)

const HAM_SET := Vector3(0.0, -60.0, 0.0)
const HAM_KEY := "［Ｅ を押したまま振り上げて、離して打つ］"
var ham_set: Node3D
var ham_b := []                 # the set's copies of the cellar boards
var ham_axis := []              # each copy's long way
var ham_org := []               # each copy's own origin
var ham_face := []              # middle → front face

func _ham_out(i: int) -> Vector3:   # the way out of the wall, toward her
	var cam: Camera3D = player.get_node("Head/Camera")
	var o: Vector3 = cam.global_position - (ham_rest[i] as Vector3); o.y = 0.0
	return o.normalized()

func _ham_show(i: int):
	ham_nails = []; ham_hits = 0
	if i >= ham_b.size(): return
	var n := ham_b[i] as Node3D
	# 2026-12-29（ユーザー、版381「釘を打つと他の釘が浮き上がったりする」「釘を打つ場所（それぞれの板材に3つ打つ必要がある？）も考え直して」）: two to a
	# board, one at each end, where the window's posts are (the middle one went in over the glass). One nail stands at a time. The board
	# was held 3 cm off and its nails measured from there: as it went back they were left standing in the air. They are measured from the wall now
	n.visible = true; n.global_position = (ham_org[i] as Vector3) + ham_out * HAM_OFF
	var ab := (n as MeshInstance3D).get_aabb(); var half := 0.0
	for k in 3: half = maxf(half, (n.global_basis[k] * ab.size[k]).length() * 0.5)
	ham_ends = [-(half - 0.075), half - 0.075]
	var up_a := Vector3.UP * (0.018 if i % 2 == 0 else -0.014)   # (by hand: not all in one line)
	# 2026-12-25（ユーザー、試作360「釘が見えない」）: bright steel on a pale board printed as the board. Dark wire nails with a wider head,
	# standing a little further out, and a shadow under each
	var steel := StandardMaterial3D.new(); steel.albedo_color = Color(0.09, 0.09, 0.1); steel.metallic = 0.2; steel.roughness = 0.55
	for j in 2:
		var nail := Node3D.new(); ham_set.add_child(nail)
		var sh := MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = 0.0034; cy.bottom_radius = 0.0034; cy.height = 0.06
		sh.mesh = cy; sh.material_override = steel; sh.rotation.x = PI / 2; sh.position = Vector3(0, 0, -0.03); nail.add_child(sh)
		var hd := MeshInstance3D.new(); var cy2 := CylinderMesh.new(); cy2.top_radius = 0.0095; cy2.bottom_radius = 0.0095; cy2.height = 0.003
		hd.mesh = cy2; hd.material_override = steel; hd.rotation.x = PI / 2; nail.add_child(hd)
		var at: Vector3 = (ham_rest[i] as Vector3) + ham_out * float(ham_face[i]) + (ham_axis[i] as Vector3) * float(ham_ends[j]) + up_a * (1.0 if j == 0 else -0.8)
		nail.global_position = at + ham_out * 0.04
		nail.look_at(nail.global_position - ham_out, Vector3.UP)   # 試作285（ユーザー「釘の頭の向きが逆」）: -Z local into the board, the shank there; the head at the origin, toward her
		nail.visible = j == 0
		ham_nails.append({"n": nail, "at": at, "sunk": 0.0})
	_ham_eye(i == 0)

const HAM_OFF := 0.012
var ham_ends := [-0.3, 0.3]
func _ham_eye(at_once := false):   # the camera to the nail that is next (the hammer and her hand in the lower right of the frame)
	if ham_nails.is_empty() or not is_instance_valid(ham_cam): return
	var bc: Vector3 = ham_nails[mini(ham_hits, ham_nails.size() - 1)].at
	var cp := bc + ham_out * 0.44 - ham_side * 0.46 + Vector3.UP * 0.12   # from the side: the swing's arc seen across, not end-on
	var tf := Transform3D(Basis(), cp).looking_at(bc + ham_out * 0.12 + ham_side * 0.06 - Vector3.UP * 0.1, Vector3.UP)   # 試作281: down a little, so her fist on the handle is in the frame
	if at_once: ham_cam.global_transform = tf
	else: create_tween().tween_property(ham_cam, "global_transform", tf, 0.45).set_trans(Tween.TRANS_SINE)
func _ham_next():
	if ham_hits >= ham_nails.size(): return
	(ham_nails[ham_hits].n as Node3D).visible = true; _ham_eye()

func _arg_f(pre: String, dflt: float) -> float:   # (stills: a number from the command line)
	for a in OS.get_cmdline_user_args():
		if a.begins_with(pre): return float(a.substr(pre.length()))
	return dflt

# the hammer, and her right forearm with it (props/mio_arm_r.glb), on a pivot at her elbow
func _ham_hand():
	if is_instance_valid(ham): ham.queue_free()
	ham = Node3D.new(); ham.name = "hammer"; main.add_child(ham)
	# at the blow: the head's face on the nail, the handle down from it to her fist, her forearm down and back toward her
	var hand_at := Vector3(0, -0.24, 0.035)        # in the pivot's frame below (x along the wall, y up, z out of it)
	var fore := Vector3(0.0, -0.55, 0.83).normalized()
	# 試作313 #9（ユーザー「板打ち…腕の表示どうにかならないかな？もっと良くしたい。他のゲームの腕を使うシーン研究して」、310 #11 に
	# 続いて2度目）: the forearm ran straight back from the nail to her eye, foreshortened into a pale blot at the bottom of the
	# picture, and the partner's phone, a metre off, burnt it white. Firewatch, What Remains of Edith Finch and Alien:
	# Isolation all bring the working arm in from the lower corner on the hand's own side, the forearm across the picture so
	# its length reads, the elbow out of frame; it is lit by the room, not by a lamp at arm's length. So: the elbow out to her
	# right (the camera's right along the wall), the forearm across and down to it, and the arm and hammer out of the
	# partner's torch (its cull mask): the lightning and the room still light them
	var camn := get_viewport().get_camera_3d()
	# 2026-12-29（ユーザー「手首が曲がってるのが変なのかな。…腕の形でトンカチをその方向に向かって打たない」）: the forearm went off to her right, out of the
	# plane the hammer swings in, and the wrist was broken to bring the fist back to the handle. A blow is one plane: the nail, the
	# handle, the forearm and the elbow all in it, the elbow the hinge, the wrist straight. That whole plane leans to her own side
	# (HAM_LEAN), so that the arm still comes in from the lower corner on the right
	if camn:
		var sgn := 1.0 if camn.global_basis.x.dot(ham_side) >= 0.0 else -1.0
		var fa := deg_to_rad(_arg_f("--hamfore=", 58.0 if ham_on else 28.0))   # between the handle and the forearm at the blow
		fore = Vector3(0.0, -cos(fa), sin(fa))
		ham.set_meta("lean", deg_to_rad(_arg_f("--hamlean=", 34.0 if ham_on else 18.0)) * sgn)
	var elbow := hand_at + fore * 0.27
	ham.set_meta("elbow", elbow)
	var grip := Node3D.new(); ham.add_child(grip)
	var tool := Node3D.new(); grip.add_child(tool); ham.set_meta("tool", tool)   # the hammer alone: cocked back at the wrist (_ham_pose)
	# 2026-12-29（ユーザー、版381「トンカチの形がおかしい。直して。ここモデリングしてもいいかもね」）: the claw hammer built here had a neck as thin as
	# its claw and read as no tool at all. A 玄能 as in a toolbox at home: one short barrel of iron, flat at both ends, its middle a
	# little boxy where the eye is, and the handle through it, its end showing on top with the wedge
	# 2026-12-29（ユーザー「トンカチ、物が良くなってない」）: the one built here from turned shapes was no better. The user's own Tripo 玄能 (props/genno.glb,
	# blender-side prep in tripo/prep_genno.py: brought to 32 cm, the head to 10.5 by 4 cm)
	var hy := 0.035   # the head's line (its near face is at z -0.0368, where the blow is measured from)
	var hz := 0.0157   # the handle's line through the head's middle
	var gen: Node3D = (load("res://props/genno.glb") as PackedScene).instantiate(); tool.add_child(gen)
	for mi: MeshInstance3D in gen.find_children("*", "MeshInstance3D", true, false):
		var gm := (mi.mesh.surface_get_material(0) as BaseMaterial3D).duplicate() as BaseMaterial3D
		gm.metallic = 0.0; gm.metallic_texture = null; gm.metallic_specular = 0.45; mi.material_override = gm
	var bright := StandardMaterial3D.new(); bright.albedo_color = Color(0.36, 0.36, 0.37); bright.metallic = 0.3; bright.roughness = 0.4
	for e1 in [[-0.0374, -0.0340], [0.0660, 0.0688]]:   # the two faces, worn bright (the model had a square hole in each)
		tool.add_child(_loft([[e1[0], hy, 0.0160, 0.0160, 2.0, 0.0, 0.0], [e1[1], hy, 0.0160, 0.0160, 2.0, 0.0, 0.0]], bright, 28))
	var arm := _fp_arm("mio", "r", fore, fore.cross(Vector3.UP), 0.95)
	if arm:
		arm.get_parent().remove_child(arm); grip.add_child(arm)
		arm.position = hand_at; arm.visible = true
		# 試作281（ユーザー「金づち、手が棒の部分を握ってない」）: the arm came with its wrist on the handle's line and the fist 7 cm off
		# it. Turn the arm so the fist's knuckle line runs along the handle, and set it so the handle passes through the curled fingers
		_ham_fit_fist(arm, grip, Vector3(0, -0.205, hz), fore)
		# 2026-12-23: the model ends at the elbow, and from where she stands now that end was in the picture, a sleeve cut off in the
		# air. The rest of the sleeve goes on from it to her shoulder, out of the frame at her own side (_ham_pose lays it)
		ham.set_meta("upper", [arm.get_child(0), _sleeve_on(ham, Color(0.17, 0.17, 0.174))])
		# 2026-12-25: a step nearer the nail, the light by her eye burnt the fist white and the grey sleeve went into the boards' own grey
		if not "--oldsleeve" in OS.get_cmdline_user_args(): preload("res://scripts/sleeve.gd").put_on(arm, Color(0.76, 0.74, 0.72))
		else: for mi in arm.find_children("*", "MeshInstance3D", true, false):
			var sm := (mi as MeshInstance3D).get_active_material(0)
			if sm is BaseMaterial3D: var dk := sm.duplicate() as BaseMaterial3D; dk.albedo_color = (sm as BaseMaterial3D).albedo_color * Color(0.76, 0.74, 0.72); (mi as MeshInstance3D).material_override = dk
	# 試作282（ユーザー「釘にかなづちがヒットしてない。当てて、釘が入り込んでいくようにする」）: the pivot put the grip's origin (the
	# handle's top) on the nail's head, so the face came down 3.5 cm above it and 3.7 cm into the board. Now the face's
	# middle (0, hy, -0.0368) is what lands on the head
	ham.set_meta("face", Vector3(0.0, hy, -0.0368))
	grip.position = -elbow - Vector3(0.0, hy, -0.0368)
	ham.set_meta("grip", grip)
	for mi in ham.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).layers = 1 | ARM_LAYER
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # no blot of her own arm over the nail
	# 試作313 #9 の後の画：夜は相手のスマホの光しかなく、腕とかなづちは板の手前で裏から照らされて黒い塊になった。部屋の
	# 照り返しの代わりに、目の少し上から腕の層（ARM_LAYER）だけを照らす弱い光（影なし）。形と袖の色が読める程度
	if camn:
		var fill := OmniLight3D.new(); fill.name = "arm_fill"
		fill.light_cull_mask = ARM_LAYER; fill.shadow_enabled = false
		fill.light_color = Color(0.86, 0.88, 0.95); fill.light_energy = 0.42; fill.omni_range = 2.2; fill.omni_attenuation = 1.2
		ham.add_child(fill); fill.top_level = true   # (stays by her eye while the hammer swings)
		fill.global_position = camn.global_position + camn.global_basis.y * 0.25 - camn.global_basis.x * 0.2
	_ham_pose()

const ARM_LAYER := 1 << 19    # the hammer and her arm: lights at arm's length leave this layer out (boarding.gd torch)
const STUMP := Vector3(0.033, -0.045, 0.297)   # the arm model's cut end (mio_arm_r.glb, in its own frame), and its half width
const STUMP_R := 0.0505

# the rest of her sleeve, from the arm model's cut end to her shoulder: [upper arm, elbow], in the world
func _sleeve_on(p: Node, col := Color(0.3, 0.305, 0.315), plaid := 0.0) -> Array:
	if not "--oldsleeve" in OS.get_cmdline_user_args(): return _sleeve_cloth(p, col, plaid)
	var knit := StandardMaterial3D.new(); knit.albedo_color = col; knit.roughness = 0.9
	var up_m := CylinderMesh.new(); up_m.top_radius = 1.12; up_m.bottom_radius = 1.0; up_m.height = 1.0; up_m.radial_segments = 28; up_m.rings = 1
	var jm := SphereMesh.new(); jm.radius = 1.0; jm.height = 2.0
	var out := []
	for m in [up_m, jm]:
		var mi := MeshInstance3D.new(); mi.mesh = m; mi.material_override = knit; p.add_child(mi); mi.top_level = true
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		out.append(mi)
	return out
# 2026-12-31（採点「板打ちの袖が平たい筒に見える」、ユーザー「すべて直しましょう」）: a straight tube with a ball at the elbow, of one tone. Now cloth: it bunches where
# the arm bends, the folds running slantwise round it and dying out up the arm, their hollows darker; the elbow is the same piece, drawn in to
# the forearm's end. One mesh in the tube's own measures (radius 1, length 1 from the elbow at -0.5), so _sleeve_lay lays it as before
static func _fold(th: float, m: float) -> float:   # -1 a hollow .. 1 a ridge, at th round the arm, m along it from the elbow (0..1)
	var a := sin(TAU * (m * 5.2 + 0.23 * sin(th + 0.6)) + 0.9 * sin(th * 2.0 + 1.1))
	var b := sin(TAU * (m * 3.1 - 0.34 * cos(th - 0.8)) + 1.7)
	var f := 1.0 - 2.0 * pow(absf(a), 0.65)
	return (f * (0.65 + 0.35 * sin(th + 2.0)) + 0.45 * b) * (0.30 + 0.70 * exp(-m * 3.2))
func _sleeve_cloth(p: Node, col: Color, plaid := 0.0) -> Array:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 56; var up := 72; var cap := 8
	for j in cap + up + 1:
		var m := maxf(0.0, float(j - cap) / up)
		var ca := float(cap - j) / cap * PI * 0.48 if j < cap else 0.0   # the elbow's round end, below the tube
		for i in seg + 1:
			var th := TAU * i / seg
			var f := _fold(fmod(th, TAU), m)
			var r := (1.0 + 0.12 * m + 0.115 * f) * cos(ca)
			st.set_smooth_group(0)
			st.set_uv(Vector2(th / TAU, m)); st.set_uv2(Vector2(clampf(0.5 + 0.5 * f, 0.0, 1.0), sin(ca)))
			st.set_normal(Vector3(cos(th), 0, sin(th)))
			st.add_vertex(Vector3(cos(th) * r, -0.5 + m - 0.16 * sin(ca), sin(th) * r))
	for j in cap + up:
		for i in seg:
			var q := j * (seg + 1) + i
			for v in [q, q + 1, q + seg + 1, q + 1, q + seg + 2, q + seg + 1]: st.add_index(v)
	st.generate_normals()
	var mat := ShaderMaterial.new(); var sh := Shader.new(); mat.shader = sh
	sh.code = """shader_type spatial;
uniform vec3 col; uniform float plaid = 0.0;
varying float fo; varying vec2 q;
void vertex() { fo = UV2.x; q = UV; }
void fragment() {
	// the knit: fine ribs along the arm, a stitch across them; the hollows of the folds hold the dark, their ridges take the light
	float rib = 0.5 + 0.5 * sin(q.x * 6.2832 * 46.0); float st = 0.5 + 0.5 * sin(q.y * 330.0 + rib * 2.4);
	float far = smoothstep(0.0, 0.6, fwidth(q.x) * 46.0);
	vec3 c = col * mix(0.44, 1.8, smoothstep(0.12, 0.95, fo)) * mix(0.86 + 0.20 * rib * (0.6 + 0.4 * st), 1.0, far);
	// Kiryu's check: broad dark bands both ways over the pale cloth, a thin light line in each
	float a = fract(q.x * 7.0); float b = fract(q.y * 7.5 + 0.2);
	float bands = 0.5 * step(0.45, a) + 0.5 * step(0.45, b); float thin = max(step(abs(a - 0.72), 0.035), step(abs(b - 0.72), 0.035));
	c = mix(c, col * mix(0.52, 1.30, smoothstep(0.10, 0.90, fo)) * mix(1.45, 0.45, bands) * (1.0 + 0.5 * thin), plaid);
	ALBEDO = c; ROUGHNESS = 0.95; SPECULAR = 0.15;
}
"""
	mat.set_shader_parameter("col", Vector3(col.r, col.g, col.b)); mat.set_shader_parameter("plaid", plaid)
	var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = mat; p.add_child(mi); mi.top_level = true
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	return [mi]
# 2026-12-24: the hand that holds the candle has its whole arm, and the sleeve of it is drawn out along its own line past the
# picture's edge (ch6.gd ARM_SHADER, LONG). A second sleeve put on at the cut end showed as a post with a round cap when she
# looked straight down: the arm comes up close under the eye there, and any join in it is seen
func _fore_whole(arm: Node3D, on := true):
	for mi in arm.find_children("*", "MeshInstance3D", true, false):
		var sm := (mi as MeshInstance3D).material_override as ShaderMaterial
		if not sm: continue
		sm.set_shader_parameter("GONE", 9.0 if on else 0.13); sm.set_shader_parameter("ENDK", 1.0 if on else 0.72)
		sm.set_shader_parameter("LONG", 5.0 if on else 0.0); (mi as MeshInstance3D).extra_cull_margin = 1.5 if on else 0.6

func _sleeve_lay(sl: Array, from: Vector3, to: Vector3, r := STUMP_R):
	var l := maxf(0.1, from.distance_to(to))
	(sl[0] as Node3D).global_transform = Transform3D(Basis(Quaternion(Vector3.UP, (to - from) / l)) * Basis.from_scale(Vector3(r, l, r)), (from + to) * 0.5)
	if sl.size() > 1: (sl[1] as Node3D).global_transform = Transform3D(Basis.from_scale(Vector3.ONE * STUMP_R), from)

func _ham_fit_fist(arm: Node3D, grip: Node3D, at: Vector3, fore: Vector3):
	var sk: Skeleton3D = arm.find_children("*", "Skeleton3D", true, false)[0]
	var inst := arm.get_child(0) as Node3D
	var bp := func(n: String) -> Vector3:
		var bi := sk.find_bone(n)
		return grip.global_transform.affine_inverse() * sk.global_transform * sk.get_bone_global_pose(bi).origin if bi >= 0 else Vector3.ZERO
	var hand := sk.find_bone("hand_r")
	if hand < 0 or sk.find_bone("index_01_r") < 0 or sk.find_bone("pinky_01_r") < 0: return
	# 2026-12-23: the whole arm was turned till the fist sat on the handle, and the forearm went where that took it: straight up,
	# its cut end over the hammer. The forearm goes out to her elbow as it should (fore), rolled so that the thumb's side is
	# toward the hammer's head, and the wrist makes up the rest
	var knuckles := func() -> Vector3: return (bp.call("index_01_r") - bp.call("pinky_01_r")).normalized()   # up the handle, toward the head
	var f0: Vector3 = ((grip.global_transform.affine_inverse() * inst.global_transform * STUMP) - bp.call("hand_r")).normalized()
	var frame := func(f: Vector3, up: Vector3) -> Basis:
		var u := (up - f * up.dot(f)).normalized()
		return Basis(u.cross(f), u, f)
	var turn: Basis = (frame.call(fore, Vector3.UP) as Basis) * (frame.call(f0, knuckles.call()) as Basis).inverse()
	arm.transform = Transform3D(turn, Vector3.ZERO) * arm.transform
	var bend := Basis(Quaternion(knuckles.call(), Vector3.UP))
	var in_s := (sk.global_transform.affine_inverse() * grip.global_transform).basis.orthonormalized()
	var hp := sk.get_bone_global_pose(hand)
	sk.set_bone_global_pose(hand, Transform3D(in_s * bend * in_s.inverse() * hp.basis, hp.origin))
	ham.set_meta("wrist", [sk, hand, sk.get_bone_global_pose(hand), in_s])
	var tip: Vector3 = (bp.call("middle_03_r") + bp.call("pinky_03_r")) * 0.5
	var fist: Vector3 = ((bp.call("index_01_r") + bp.call("pinky_01_r") + bp.call("middle_01_r")) / 3.0).lerp(tip, 0.55)
	arm.position += at - fist
	print("HAM fist wrist %.0f deg" % rad_to_deg(bend.get_rotation_quaternion().get_angle()))
	# 試作281（ユーザー「親指は腕に対して平行で柄に巻き付くように」）: the thumb lay along the handle. Swing it round the handle from
	# its root, across to meet the index finger's middle joint, and curl its two joints round it the same way
	var to_s := sk.global_transform.affine_inverse() * grip.global_transform
	var hax: Vector3 = (to_s.basis * Vector3.UP).normalized()      # the handle's line, in the skeleton's space
	var hc: Vector3 = to_s * at                                     # a point on it
	var t1 := sk.find_bone("thumb_01_r"); var t3 := sk.find_bone("thumb_03_r"); var i2 := sk.find_bone("index_02_r")
	if t1 < 0 or t3 < 0 or i2 < 0: return
	var flat := func(v: Vector3) -> Vector3: return (v - hc) - hax * (v - hc).dot(hax)
	var root: Vector3 = sk.get_bone_global_pose(t1).origin
	var tipv: Vector3 = flat.call(sk.get_bone_global_pose(t3).origin) - flat.call(root)
	var want: Vector3 = flat.call(sk.get_bone_global_pose(i2).origin) - flat.call(root)
	var swing := tipv.signed_angle_to(want, hax) * 0.8
	for pr in [[t1, swing], [sk.find_bone("thumb_02_r"), 0.35 * signf(swing)], [t3, 0.3 * signf(swing)]]:
		if int(pr[0]) < 0: continue
		var g0 := sk.get_bone_global_pose(int(pr[0]))
		sk.set_bone_global_pose(int(pr[0]), Transform3D(Basis(hax, float(pr[1])) * g0.basis, g0.origin))
	print("HAM thumb swing ", rad_to_deg(swing))

# a solid lofted along z through sections [z, y, half-width, half-height, squareness (2 round .. 6 boxy), tilt about x, x]
func _loft(secs: Array, mat: Material, seg := 28) -> MeshInstance3D:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_smooth_group(0)
	var rings := []
	for sc in secs:
		var ring := []
		for i in seg:
			var th := TAU * float(i) / float(seg)
			var c := cos(th); var sn := sin(th); var e: float = 2.0 / float(sc[4])
			var v := Vector3(float(sc[2]) * signf(c) * pow(absf(c), e), float(sc[3]) * signf(sn) * pow(absf(sn), e), 0.0)
			ring.append(Vector3(float(sc[6]), float(sc[1]), float(sc[0])) + Basis(Vector3.RIGHT, float(sc[5])) * v)
		rings.append(ring)
	for r in rings.size() - 1:
		for i in seg:
			var a0: Vector3 = rings[r][i]; var a1: Vector3 = rings[r][(i + 1) % seg]
			var b0: Vector3 = rings[r + 1][i]; var b1: Vector3 = rings[r + 1][(i + 1) % seg]
			st.add_vertex(a0); st.add_vertex(a1); st.add_vertex(b0)
			st.add_vertex(a1); st.add_vertex(b1); st.add_vertex(b0)
	for e2 in [0, rings.size() - 1]:   # the two ends, closed flat
		var ctr := Vector3.ZERO
		for v2 in rings[e2]: ctr += v2
		ctr /= float(seg)
		for i in seg:
			var p0: Vector3 = rings[e2][i]; var p1: Vector3 = rings[e2][(i + 1) % seg]
			if e2 == 0: st.add_vertex(ctr); st.add_vertex(p0); st.add_vertex(p1)
			else: st.add_vertex(ctr); st.add_vertex(p1); st.add_vertex(p0)
	st.index(); st.generate_normals()
	var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = mat
	return mi

func _ham_pose():
	if not is_instance_valid(ham) or ham_board >= cellar_boards.size(): return
	var nail_at: Vector3 = ham_nails[mini(ham_hits, ham_nails.size() - 1)].at if not ham_nails.is_empty() else ham_mid
	var nail_head: Vector3 = nail_at + ham_out * (0.04 * (1.0 - float(ham_nails[mini(ham_hits, ham_nails.size() - 1)].sunk))) if not ham_nails.is_empty() else ham_mid
	# 2026-12-30（採点 版382「腕が管のように折れて、画の中央をふさぐ」）: with one lean for every nail, a high nail at the board's far end put her elbow before
	# her face, and the sleeve doubled back from there. For each nail the plane takes the lean that lets the elbow out of the picture at the
	# foot or at her own side; not while she swings
	var lean := float(ham.get_meta("lean", 0.0)); var ec := get_viewport().get_camera_3d(); var low := 0.0
	if ec and not ham_on and not "--hamlow" in OS.get_cmdline_user_args():
		var sg := signf(lean) if lean != 0.0 else 1.0; var el0: Vector3 = ham.get_meta("elbow"); var ci := ec.global_transform.affine_inverse()
		if ham_ang < 15.5 or not ham.has_meta("lean_now"):
			var best := lean; var bc := 1e9
			for q in 20:
				var l := deg_to_rad(-20.0 + 5.0 * q); var p := ci * (nail_head + Basis(ham_side, Vector3.UP, ham_out) * Basis(Vector3.BACK, l * sg) * el0)
				var d := maxf(0.05, -p.z); var c := maxf(0.0, 1.15 - maxf(p.x / (d * 1.36), -p.y / (d * 0.767))) + 0.25 * absf(l - absf(lean))
				if c < bc: bc = c; best = l * sg
			ham.set_meta("lean_now", lerpf(float(ham.get_meta("lean_now", best)), best, 0.15))
		lean = float(ham.get_meta("lean_now"))
		# on her way from one end of the board to the other the arm hangs, and comes up as she faces the nail (seen from the side, the elbow is nearer
		# her eyes than the fist, and stood out before them)
		var lw := 0.0 if ham_st == "raise" or ham_ang > 15.0 else smoothstep(0.16, 0.42, (-ec.global_basis.z).angle_to(nail_at - ec.global_position))
		low = move_toward(float(ham.get_meta("low", lw)), lw, get_process_delta_time() * 4.0); ham.set_meta("low", low)
	ham.visible = low < 1.0
	var b := Basis(ham_side, Vector3.UP, ham_out) * Basis(Vector3.BACK, lean)
	var elbow: Vector3 = ham.get_meta("elbow")
	var shake := 0.0
	if ham_st == "raise" and ham_hold > HAM_GOOD[1]: shake = minf(1.0, (ham_hold - HAM_GOOD[1]) * 1.4)
	var wob := Vector3(sin(ham_t * 41.0), sin(ham_t * 33.0 + 1.0), 0.0) * 0.006 * shake
	var fc: Vector3 = ham.get_meta("face", Vector3.ZERO)
	# 2026-11-28（試作298の感想18「釘の頭とかなづちが当たってない」）: the grip is set back by -elbow - fc, so the face sits at the
	# pivot's -elbow; the pivot went at nail_head + elbow + fc, and the face landed fc off the head (3.5 cm up, 3.7 cm into the
	# board: HAMDBG). The pivot (her elbow) at nail_head + elbow puts the face's middle on the head
	var piv := nail_head + b * (elbow + (fc if "--hamold" in OS.get_cmdline_user_args() else Vector3.ZERO)) + wob
	ham.global_transform = Transform3D(b * Basis(Vector3.RIGHT, deg_to_rad(ham_ang)), piv - Vector3.UP * 0.7 * low)
	var grip := ham.get_meta("grip") as Node3D
	grip.position = -elbow - fc
	# the wrist cocks back as the hammer goes up, and is straight again at the blow
	if ham.has_meta("wrist"):
		var w: Array = ham.get_meta("wrist"); var sk := w[0] as Skeleton3D; var hp: Transform3D = w[2]; var in_s: Basis = w[3]
		var ck := Basis(Vector3.RIGHT, deg_to_rad(_arg_f("--hamcock=", 5.0)) * clampf(ham_ang / HAM_UP, 0.0, 1.0))
		sk.set_bone_global_pose(int(w[1]), Transform3D(in_s * ck * in_s.inverse() * hp.basis, hp.origin))
		var at: Vector3 = grip.global_transform.affine_inverse() * (sk.global_transform * hp.origin)
		(ham.get_meta("tool") as Node3D).transform = Transform3D(ck, at - ck * at)
	var cam := get_viewport().get_camera_3d()
	if ham.has_meta("upper") and cam:
		var u: Array = ham.get_meta("upper")
		var from: Vector3 = (u[0] as Node3D).global_transform * STUMP
		# 2026-12-30: her shoulder comes round with the arm (a fixed one at her right folded the sleeve back across the picture when the nail was on her left)
		var ex := (cam.global_transform.affine_inverse() * from).x
		var sx := 0.22 if ham_on or "--hamlow" in OS.get_cmdline_user_args() else clampf(ex + 0.10, -0.12, 0.22)
		_sleeve_lay(u[1], from, cam.global_position + cam.global_basis.x * sx - cam.global_basis.y * lerpf(0.46, 0.32, smoothstep(0.0, 0.22, sx)))

func _ham_tick(dt: float):
	ham_t += dt
	if is_instance_valid(ham_cam) and get_viewport().get_camera_3d() != ham_cam: ham_cam.make_current()   # (a card or the player's own camera work took it)
	if "--hamclose" in OS.get_cmdline_user_args() and is_instance_valid(ham) and is_instance_valid(ham_cam):   # stills only: close on her fist
		var fp: Vector3 = (ham.get_meta("grip") as Node3D).global_transform * Vector3(0, -0.17, 0.035)
		ham_cam.global_transform = Transform3D(Basis(), fp + ham_out * 0.2 - ham_side * 0.16 + Vector3.UP * 0.04).looking_at(fp, Vector3.UP)
	var held: bool = Input.is_key_pressed(KEY_E) or (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED)
	var fa := _arg_f("--hamang=", -1.0)   # stills only: the hammer held at this angle (0 = on the nail)
	if fa >= 0.0:
		ham_ang = fa; _ham_pose()
		if not has_meta("hamdbg") and not ham_nails.is_empty():   # stills only: where the face lands against the nail's head
			set_meta("hamdbg", true)
			var g: Node3D = ham.get_meta("grip")
			var nl: Dictionary = ham_nails[mini(ham_hits, ham_nails.size() - 1)]
			print("HAMDBG face=%s head=%s nail_node=%s out=%s" % [g.global_transform * (ham.get_meta("face") as Vector3), (nl.at as Vector3) + ham_out * 0.04, (nl.n as Node3D).global_position, ham_out])
		return
	if demo_on or "--hamlast" in OS.get_cmdline_user_args(): held = ham_st in ["ready", "raise"] and fmod(ham_t, 1.3) < 0.62
	match ham_st:
		"ready":
			ham_ang = move_toward(ham_ang, 14.0, dt * 60.0)
			if held: ham_st = "raise"; ham_hold = 0.0
		"raise":
			ham_hold += dt
			ham_ang = lerpf(14.0, HAM_UP, smoothstep(0.0, 0.42, ham_hold))
			if not held: ham_st = "swing"
		"swing":
			ham_ang = move_toward(ham_ang, 0.0, dt * 900.0)
			if ham_ang <= 0.0: _ham_blow(); ham_st = "back"; ham_hold = 0.0
		"back":
			ham_hold += dt
			if ham_hold > 0.25: ham_st = "ready"
	_ham_pose()

func _ham_press():
	pass   # 試作281: the blow is on letting go (_ham_tick)

func _ham_blow():
	if ham_board >= cellar_boards.size() or ham_nails.is_empty() or ham_hits >= ham_nails.size(): return
	var held := ham_hold
	var nl: Dictionary = ham_nails[mini(ham_hits, ham_nails.size() - 1)]
	var S := preload("res://scripts/sound.gd")
	if held > HAM_GOOD[1] and ham_miss < 2:   # held too long: the arm shook, the nail bends over
		ham_miss += 1; ham_bent += 1
		S.one(self, "tripod_bump", -8.0, nl.at)
		var nn := nl.n as Node3D
		nn.rotate_object_local(Vector3.RIGHT, deg_to_rad(randf_range(38.0, 55.0)))
		# 2026-12-20（ユーザー試作333「打ちミスったとき、釘が2本見えるのは不自然」）: the bent one is pulled and the new nail goes in
		# where it was (it was set beside it, and both stood there)
		var tb := create_tween(); tb.tween_interval(0.35); tb.tween_property(nn, "scale", Vector3.ONE * 0.01, 0.12); tb.tween_callback(nn.queue_free)
		_ham_new_nail(nl, nn)
		var fresh := nl.n as Node3D; fresh.visible = false
		get_tree().create_timer(0.5).timeout.connect(func(): if is_instance_valid(fresh): fresh.visible = true)
		return
	var add := 0.17 if held < HAM_GOOD[0] else 0.5
	# 2026-12-25（ユーザー、試作360「地下の小窓から伸びているホースなしに」）: there is no hose under the fourth board, and its last nail
	# goes home like the rest
	nl.sunk = minf(1.0, float(nl.sunk) + add)
	S.one(self, "nail%d" % (randi() % 5 + 1), -6.0 if add > 0.3 else -14.0, nl.at)   # 2026-12-14（2-33）: the nails' own strokes
	(nl.n as Node3D).global_position = nl.at + ham_out * (0.04 * (1.0 - float(nl.sunk)))
	var n := ham_b[ham_board] as Node3D
	var o := HAM_OFF * (1.0 - float(nl.sunk)) if ham_hits == 0 else 0.0
	var tw := create_tween(); tw.tween_property(n, "global_position", (ham_org[ham_board] as Vector3) + ham_out * o, 0.06)
	if float(nl.sunk) >= 1.0:
		ham_miss = 0; ham_hits += 1
		if not ham_any: ham_any = true; note_lb.text = ""
		if ham_hits < ham_nails.size(): get_tree().create_timer(0.35).timeout.connect(_ham_next)
		else:
			# 2026-12-20（ユーザー試作333「3本目を打ち終わった後、その段の左の釘にいくのなしに」）: the count went back to 0 here, and
			# for the 0.45 s before the next board the hammer went to this board's first nail. It stays on the last until _ham_show
			ham_board += 1
			if ham_board < cellar_boards.size(): get_tree().create_timer(0.45).timeout.connect(_ham_show.bind(ham_board))
			else: get_tree().create_timer(0.8).timeout.connect(_hammer_end)

func _ham_new_nail(nl: Dictionary, old: Node3D = null):
	if old == null: old = nl.n as Node3D
	if not is_instance_valid(old): return
	var nail := old.duplicate() as Node3D; ham_set.add_child(nail)
	nail.rotation = Vector3.ZERO; nail.scale = Vector3.ONE
	nail.global_transform = Transform3D(Basis(), Vector3.ZERO)
	nail.global_position = nl.at + ham_out * 0.04
	nail.look_at(nail.global_position - ham_out, Vector3.UP)
	nl.n = nail; nl.sunk = 0.0

func _hammer_end():
	ham_on = false
	if is_instance_valid(ham): ham.queue_free()
	if is_instance_valid(ham_light): ham_light.queue_free()
	if is_instance_valid(ham_cam): ham_cam.queue_free()
	if is_instance_valid(ham_set): ham_set.queue_free()
	for bd in cellar_boards: (bd as Node3D).visible = true   # the house's own, nailed where they were laid
	(player.get_node("Head/Camera") as Camera3D).make_current()
	note_lb.text = ""
	player.move_enabled = true
	player.look_enabled = true
	set_flag("nails_bent", ham_bent)
	print("STORY boards hammer done bent=%d t=%.1f" % [ham_bent, t_now])
	_start(B("板.地下の窓"))

func _boards_show_rest():
	for i in range(wins.size()):
		# 2026-12-29（ユーザー、版381「板打ち後、他の窓も作業が済んでいるはずが普通の窓のまま」）: since only one window is hers (試作321 #7) the
		# others were never in items, and this passed them all by. Every window but the one she did by hand
		items.erase("w_%d" % i)
		if i in win_mine: continue
		for b in wins[i].boards: (b as Node3D).visible = true
	items["w_cellar"] = {"pos": gp(CELLAR_WIN[0] + 0.3, CELLAR_WIN[1], CELLAR_WIN[2]), "r": 0.35, "kind": "look", "name": "地下の窓"}
	# 試作93: outside at night it was black (Mio has no light): Taiga goes out first, by the kitchen and the back door,
	# and stands on the back porch with his phone on the little window
	taiga_moving = true
	main.carry_boards("taiga", false)   # he sets them down by the stair and takes his phone out again
	var dn = main.get_node_or_null("Doors")
	# 試作313 #14（ユーザー「ここの扉、この時点では閉じている状態にする」）: the kitchen door he opens as he goes through and it
	# shuts behind him (doors.gd _npc_doors); only the back door stays open, where he waits outside
	if dn:
		dn.open_key("door_back")
		# 試作313 #14 の後の画：開いていたのは地下への扉（大河が板と発電機で通った）。上がってきたら閉めて出る
		dn.close_key("door_cellar")
	var from: Array = ([4.75, 6.05, 0.0] if not taiga_aside else TAIGA_DOORWAY) if taiga_at == "door" else [8.5, 6.35, ZB]
	# 試作310 の感想 #18（ユーザー「大河、家と階段の間（本来であれば通れない場所）を通っている」）: he went down the stair and
	# back under it, between it and the house. He stops on the stair now, crouched on a tread over the window
	# 試作313 #16（2度目、ユーザー 12-04「大河がまだめりこんでいるように見える」）: crouched on a tread, his side went into the
	# tread above him (the stair rises 17 cm every 26 cm) wherever on it he was. Down the stair to the slope and round its
	# open east side: he crouches on the ground beside it and lights the window under it (the stair's underside is a metre
	# over his head there)
	var out := [[5.6, 6.4, 0.0], [6.6, 6.4, 0.0], [7.6, 5.4, 0.0], [9.5, 4.9, 0.0], [10.55, 4.9, 0.0], [10.88, 5.8, 0.0],
		[10.88, 8.95, -1.94], [11.75, 8.95, -2.06], TAIGA_OUT]
	var path := [from] + out
	if taiga_at == "door" and taiga_aside: path = [TAIGA_DOORWAY, [4.75, 6.3, 0.0]] + out   # (out of the doorway first, the wall is east of it)
	if taiga_at == "gen": path = TAIGA_PATH.slice(0, -1); path.reverse(); path += out
	var w := gp(CELLAR_WIN[0], CELLAR_WIN[1], 0.0) - gp(TAIGA_OUT[0], TAIGA_OUT[1], 0.0)
	# 2026-11-14（ユーザー「大河が地面にめり込む。しゃがむなど」）: there he crouches to the low window (Mixamo's Crouching Idle),
	# his feet on the ground as it is there (the slope stood above the plan's -1.85)
	main.stand_anim["taiga"] = "talk/crouch"
	main.walk_to("taiga", path, func():
		var rg: Node3D = main._rig_of("taiga")
		var q := PhysicsRayQueryParameters3D.create(rg.global_position + Vector3.UP * 0.4, rg.global_position + Vector3.DOWN * 1.5)   # from 1.2 up it could land on the porch stair's treads over him
		if main.S.has("taiga_col"): q.exclude = [(main.S.taiga_col as CollisionObject3D).get_rid()]
		var hit: Dictionary = main.get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty(): rg.global_position.y = hit.position.y
		taiga_moving = false; taiga_at = "out"
		# 試作281（ユーザー「ここ大河に話しかけられるように」）: the point to look at is on him where the ground put him (was 1.5 over the
		# plan's ground, above his head where the slope is low), and wider
		items["taiga"] = {"pos": rg.global_position + Vector3.UP * 0.85, "r": 0.38, "kind": "talk", "name": "大河"}   # crouched: his head is about 0.9 up
		_aim_taiga_light(true), atan2(w.x, w.z))

# 試作313 #16（ユーザー「大河が家にめり込んでいる」、310 #17 #18 に続いて3度目）: at x 10.7 crouched toward the window his
# side went through the stair's house-side stringer (x 10.41, house4_ext back porch: the stair's middle is 10.88, its
# treads ±.45). In the tread's middle his knees stop 30 cm short of it; the phone's light still goes to the window
const TAIGA_OUT := [11.75, 6.7, -2.07]   # 試作313 #16 の後の画：10.88 ではしゃがんだ膝が家の側の桁に掛かった。20 cm 外へ。試作310 #18: on the stair's sixth tread, crouched at its house side, his phone over the edge onto the window. Before: 2026-11-15（ユーザー「めりこまない」）: crouched at 10.22 his knees and head went into the foundation; down the porch stair and back along the wall: the cellar window is under the stair, lit only from beside it (from the porch the stair hid it)
var taiga_aim: SpotLight3D
func _aim_taiga_light(on: bool):
	# his torch points ahead along the floor; here he holds it down over the rail onto the window: a light of the same
	# make from his hand, the phone's own turned down meanwhile
	var sk: Skeleton3D = main.S.taiga_node.find_children("*", "Skeleton3D", true, false)[0]
	var torch := sk.find_child("torch", true, false) as SpotLight3D
	if torch: torch.visible = not on
	if not on:
		if taiga_aim: taiga_aim.queue_free(); taiga_aim = null
		return
	var hand: Vector3 = torch.global_position if torch else gp(TAIGA_OUT[0], TAIGA_OUT[1], TAIGA_OUT[2] + 1.2)
	taiga_aim = SpotLight3D.new()
	taiga_aim.light_color = Color(0.86, 0.92, 1.0); taiga_aim.light_energy = 2.4; taiga_aim.spot_range = 5.0; taiga_aim.spot_angle = 26.0
	taiga_aim.spot_attenuation = 1.0; taiga_aim.spot_angle_attenuation = 1.6; taiga_aim.shadow_enabled = true; taiga_aim.light_volumetric_fog_energy = 0.25
	main.add_child(taiga_aim)
	taiga_aim.look_at_from_position(hand, gp(CELLAR_WIN[0] + 0.1, CELLAR_WIN[1], CELLAR_WIN[2]), Vector3.UP)

# ================================================================ the unattended playthrough of 第2章 in the whole house (試作96)
# The power is out: down to the generator behind Taiga, start it the way a first-time player would (the cord first, then
# the tape), the change-over switch, back up, the radio, three windows, the cellar window from outside, the cut to 23:00.
# Any step that cannot be done prints DEMO FAIL (the check reads the log); the last line is DEMO DONE.
func _demo_house():
	demo_on = true; DEMO_HOUSE = false; demo_i = 0; demo_t = 0.0
	var u := func(khz: float) -> float: return (khz - AM_LO) / (AM_HI - AM_LO)
	demo = [
		["until_free"],
		["gop", 4.95, 2.75], ["gop", 4.22, 3.05], ["gop", 4.2, 3.8], ["gop", 4.75, 4.5], ["until_free"], ["wait", 4.0],   # round the lamp stand; 大河: 先、下りる
		["gop", 4.75, 5.6], ["gop", 5.2, 5.95], ["gop", 5.5, 5.8], ["gop", 5.5, 2.6, -30.0], ["gop", 5.5, 2.15], ["gop", 6.8, 2.2], ["gop", 8.1, 4.6],
		["until", "taiga", "gen", 40.0], ["gop", 8.65, 5.65], ["until", "hs", 2, 10.0], ["until_free"],
		["use", "g_pull"], ["until_free"], ["use", "g_pull"], ["until_free"],     # the cord first: nothing (大河: スイッチ、入ってる？)
		["use", "g_fuel"], ["until_free"],
		["use", "g_pull"], ["until_free"],                                       # it coughs once
		["use", "g_pull"], ["until_free"], ["use", "g_choke"], ["until_free"],     # it coughs again (大河: チョークだ。赤いの)
		["use", "g_pull"], ["until_free"],   # it runs; the choke back
		["use", "g_gauge"], ["until_free"],
		["until", "hs", 3, 20.0], ["until_free"],
		["gop", 6.8, 2.2], ["gop", 5.5, 2.15], ["gop", 5.5, 2.6, 28.0], ["gop", 5.5, 5.8, 28.0],
		["gop", 5.14, 6.25], ["gop", 4.39, 6.2], ["until", "hs", 4, 10.0], ["until_free"],   # 試作282: Taiga steps into the north room's doorway: past him on the hall's south side
		["gop", 4.26, 3.9], ["gop", 4.26, 3.15], ["use", "radio"], ["until_free"],
		["rup", true], ["wait", 1.0],
		["tune", u.call(600.0), 2.2], ["wait", 2.4], ["tune", u.call(745.0), 2.0], ["wait", 4.0],
		["tune", u.call(1040.0), 1.8], ["wait", 2.0], ["tune", u.call(1017.0), 1.2],
		["until_talk"], ["auto", 1], ["until_free"],
		["rup", true], ["until", "hs", 5, 120.0], ["until_free"],
		["gop", 4.26, 5.9], ["until", "taiga_still", true, 60.0], ["until_free"], ] + ([["use", "taiga"], ["until_free"]] if BOARD_WINS > 1 else [
		# 2026-12-22: down to the rack for the nails, his hammer over her head, and up again to him
		["gop", 4.39, 6.2], ["gop", 5.14, 6.25], ["gop", 5.5, 5.8], ["gop", 5.5, 2.6, -30.0], ["gop", 5.5, 2.15], ["gop", 6.8, 2.2], ["gop", 7.85, 2.2], ["use", "nails"], ["until_free"],
		["gop", 6.8, 2.2], ["gop", 5.5, 2.15], ["gop", 5.5, 2.6, 28.0], ["gop", 5.5, 5.8, 28.0], ["gop", 5.14, 6.25], ["gop", 4.39, 6.2]]) + [   # 試作282: the boards from his hands first
		# three windows: the dining room's, the kitchen's two (the dining room and kitchen are reached from the hall; the living room can be walked into past Makoto’s north side since 試作96)
		["gop", 4.26, 6.29], ["gop", 3.6, 6.7], ["gop", 3.25, 6.85], ["use", "taiga"], ["until_free"],
		["gop", 3.76, 6.74], ["gop", 4.89, 6.54], ["gop", 6.21, 6.54], ["gop", 6.61, 6.94], ["usewin", 7.4, 8.0], ["until_free"],
		["gop", 8.36, 6.41], ["gop", 8.66, 6.34], ["usewin", 10.0, 6.2], ["until_free"],
		# out by the back door, down the porch stair, to the cellar's little window in Taiga's light
		["until", "taiga", "out", 60.0],
		["gop", 9.5, 4.9], ["gop", 10.55, 4.9], ["gop", 10.88, 5.8], ["gop", 10.88, 8.5, -20.0], ["gop", 10.88, 8.95], ["gop", 10.5, 8.4],
		["use", "w_cellar"], ["until_free"], ["wait", 4.0],
		["quit"],
	]
	if BOARD_WINS <= 2:   # (レビュー③) the third window (the kitchen's east one) is the others'
		for j in range(demo.size()):
			if demo[j][0] == "usewin" and is_equal_approx(float(demo[j][1]), 10.0): demo = demo.slice(0, j - 2) + demo.slice(j + 2); break
	if BOARD_WINS == 1:   # (#7) one window: not the dining room's either
		for j in range(demo.size()):
			if demo[j][0] == "usewin" and is_equal_approx(float(demo[j][1]), 7.4): demo = demo.slice(0, j) + demo.slice(j + 2); break
	# --demogo=x,y;x,y;... : only walk these plan points and say where she got to (to try a way through the house)
	for a2 in OS.get_cmdline_user_args():
		if a2.begins_with("--demogo="):
			demo = [["until_free"]]
			for q in a2.substr(9).split(";"): demo.append(["gop", float(q.get_slice(",", 0)), float(q.get_slice(",", 1))])
			demo += [["dump"], ["quit"]]

# ================================================================ the car on its four wheels (第8章 2026-11-19; 試作232 the
# same for 第7章's nights, ユーザー「自動車のタイヤがまだ埋もれてる」): moved here from ch8.gd so both chapters set it
var car_at := Vector3.ZERO     # the car's middle (Godot)
var car_r := 2.2
func _car_level(cars: Array):
	await get_tree().physics_frame
	await get_tree().physics_frame
	var body := cars[0] as MeshInstance3D
	for c in cars:
		if (c as MeshInstance3D).get_aabb().get_volume() > body.get_aabb().get_volume(): body = c
	var la := body.get_aabb(); var gt := body.global_transform
	# the long axis of the body, on the ground
	var axes := [gt.basis.x * la.size.x, gt.basis.y * la.size.y, gt.basis.z * la.size.z]
	var flat := axes.filter(func(a: Vector3): return absf(a.normalized().y) < 0.5)
	if flat.size() < 2: return
	flat.sort_custom(func(a: Vector3, b: Vector3): return a.length() > b.length())
	var fwd: Vector3 = (flat[0] as Vector3); var half_l := fwd.length() * 0.5; fwd.y = 0.0; fwd = fwd.normalized()
	var side: Vector3 = fwd.cross(Vector3.UP).normalized(); var half_w: float = (flat[1] as Vector3).length() * 0.5
	var c0 := Vector3(car_at.x, 0.0, car_at.z)
	# 2026-11-19 夜（ユーザー「まだタイヤがのめり込んでるように見える」）：車の外の地面でなく、四つの車輪それぞれの底と、
	# その真下の地面を測って合わせる。車輪の底＝車の前後左右の四半分ごとの、いちばん低い頂点
	var low := [1e9, 1e9, 1e9, 1e9]; var sum := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]; var cnt := [0, 0, 0, 0]
	var pts: Array = []
	for c in cars:
		var mi := c as MeshInstance3D
		if mi.mesh == null: continue
		var tf := mi.global_transform
		for v in mi.mesh.get_faces():
			var w: Vector3 = tf * v; var d := w - c0
			pts.append(Vector3(d.dot(fwd), w.y, d.dot(side)))
	for q in pts:
		if absf(q.x) < half_l * 0.3: continue
		var k := (0 if q.x > 0.0 else 1) * 2 + (0 if q.z > 0.0 else 1)
		if q.y < low[k]: low[k] = q.y
	for q in pts:
		if absf(q.x) < half_l * 0.3: continue
		var k := (0 if q.x > 0.0 else 1) * 2 + (0 if q.z > 0.0 else 1)
		if q.y < low[k] + 0.03: sum[k] += Vector2(q.x, q.z); cnt[k] += 1
	# the ground under each wheel (not the car's own collision)
	var ex: Array = [player.get_rid()]
	for sb in main.S.env_node.find_children("*", "StaticBody3D", true, false):
		if String(sb.name).begins_with("ext_car") or String(sb.get_parent().name).begins_with("ext_car"): ex.append((sb as StaticBody3D).get_rid())
	var rows := []
	for k in 4:
		if cnt[k] == 0: return
		var uv: Vector2 = sum[k] / float(cnt[k]); var wp: Vector3 = c0 + fwd * uv.x + side * uv.y
		var rq := PhysicsRayQueryParameters3D.create(Vector3(wp.x, low[k] + 1.2, wp.z), Vector3(wp.x, low[k] - 3.0, wp.z)); rq.exclude = ex
		var hit: Dictionary = player.get_world_3d().direct_space_state.intersect_ray(rq)
		if hit.is_empty(): return
		rows.append([uv.x, uv.y, low[k], float(hit.position.y)])
	# lift + a*u + b*v = ground - wheel, by least squares over the four wheels (a plane has three numbers: the fourth wheel
	# takes what is left, as a real car's springs do)
	var su := 0.0; var sv := 0.0; var suu := 0.0; var svv := 0.0; var suv := 0.0; var sd := 0.0; var sud := 0.0; var svd := 0.0
	for r in rows:
		var d: float = r[3] - 0.012 - r[2]
		su += r[0]; sv += r[1]; suu += r[0] * r[0]; svv += r[1] * r[1]; suv += r[0] * r[1]; sd += d; sud += r[0] * d; svd += r[1] * d
	var A := Basis(Vector3(4.0, su, sv), Vector3(su, suu, suv), Vector3(sv, suv, svv))
	if absf(A.determinant()) < 1e-6: return
	var sol: Vector3 = A.inverse() * Vector3(sd, sud, svd)
	var lift := sol.x; var a := sol.y; var b := sol.z
	var f2 := (fwd + Vector3.UP * a).normalized(); var s2 := (side + Vector3.UP * b).normalized()
	var u2 := s2.cross(f2).normalized()
	if u2.y < 0.0: u2 = -u2
	s2 = f2.cross(u2).normalized() * signf(f2.cross(u2).dot(side))
	var B0 := Basis(fwd, Vector3.UP, side); var B1 := Basis(f2, u2, s2)
	var rot := B1 * B0.inverse()
	var X := Transform3D(Basis.IDENTITY, c0 + Vector3(0, lift, 0)) * Transform3D(rot, Vector3.ZERO) * Transform3D(Basis.IDENTITY, -c0)
	for c in cars: (c as Node3D).global_transform = X * (c as Node3D).global_transform
	car_at = X * car_at
	# 車の下の影：夜で太陽の影が無く、白い車体が明るい地面にじかに接して「埋まって」見えた（ユーザー 2026-11-19 21時
	# 「ファインダー越しで見ると沈んで見える」）。車の下の地面だけを暗くして、車体と地面の間に暗い帯を作る
	var gy := 0.0
	for r in rows: gy += (float(r[3]) - a * float(r[0]) - b * float(r[1])) * 0.25
	var dl := half_l * 2.0 + 0.8; var dw := half_w * 2.0 + 0.8; var NX := 20; var NZ := 10
	var sp: PhysicsDirectSpaceState3D = player.get_world_3d().direct_space_state; var vs := PackedVector3Array(); var cs := PackedColorArray()
	for iz in NZ + 1:
		for ix in NX + 1:
			var fu := float(ix) / NX - 0.5; var fv := float(iz) / NZ - 0.5
			# 車の当たりの箱の中（下）から撃つ：上から撃つと屋根に当たる
			var wp2: Vector3 = c0 + fwd * (fu * dl) + side * (fv * dw) + Vector3(0, gy + a * fu * dl + b * fv * dw, 0)
			var rq2 := PhysicsRayQueryParameters3D.create(wp2 + Vector3(0, 0.2, 0), wp2 - Vector3(0, 2.0, 0)); rq2.exclude = ex
			var h2: Dictionary = sp.intersect_ray(rq2)
			if not h2.is_empty(): wp2 = h2.position
			vs.append(wp2 + Vector3(0, 0.025, 0))
			var e: float = minf((0.5 - absf(fu)) * dl, (0.5 - absf(fv)) * dw)
			cs.append(Color(0, 0, 0, 0.9 * smoothstep(0.0, 0.45, e)))
	var idx := PackedInt32Array()
	for iz in NZ:
		for ix in NX:
			var i0 := iz * (NX + 1) + ix
			idx.append_array([i0, i0 + 1, i0 + NX + 1, i0 + 1, i0 + NX + 2, i0 + NX + 1])
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = vs; arr[Mesh.ARRAY_COLOR] = cs; arr[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var sm := StandardMaterial3D.new(); sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sm.vertex_color_use_as_albedo = true
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; sm.cull_mode = BaseMaterial3D.CULL_DISABLED; sm.disable_fog = true
	var shm := MeshInstance3D.new(); shm.name = "car_shadow"; shm.mesh = am; shm.material_override = sm; shm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shm); shm.global_transform = Transform3D.IDENTITY
	print("CAR level: lift %.3f pitch %.1f roll %.1f" % [lift, rad_to_deg(atan(a)), rad_to_deg(atan(b))])
	for r in rows:
		var after: float = r[2] + lift + a * r[0] + b * r[1]
		print("CAR wheel (%.2f, %.2f): bottom %.3f ground %.3f -> bottom %.3f (%.3f %s the ground)" % [r[0], r[1], r[2], r[3], after, absf(after - r[3]), "under" if after < r[3] else "over"])

func _near_bodies(p: Vector3) -> String:
	# what she is stuck against (the playthrough's log: a name and a place to look for)
	var q := PhysicsShapeQueryParameters3D.new(); var sh := SphereShape3D.new(); sh.radius = 0.45
	q.shape = sh; q.transform = Transform3D(Basis(), p + Vector3(0, 0.6, 0)); q.exclude = [player.get_rid()]
	var out := []
	for h in player.get_world_3d().direct_space_state.intersect_shape(q, 12):
		var c: Object = h.collider
		if c is Node3D:
			var n3 := c as Node3D
			out.append("%s/%s at %.2f,%.2f" % [n3.get_parent().name, n3.name, n3.global_position.x + 4.8, n3.global_position.z + 6.3])
	return ", ".join(out)


# 試作313 #32: an answer that is a thing she does (（黙る）, そのままにする, 閉じて、棚に戻す, a number) is not said aloud
static func _spoken_pick(w: String) -> bool:
	w = w.strip_edges()
	if w == "" or w.begins_with("（") or w.is_valid_int(): return false
	for e in ["にする", "に戻す", "棚に戻す"]:
		if w.ends_with(e): return false
	return true

# her phone hand comes down to her side (over the clip's raised arm), and stays there: a hand on the outside of the thigh,
# a little forward of it (seated, it lies on her lap)
var phone_down := {}
func _phone_down(k: String):
	if phone_down.has(k) or not main.S.has(k + "_node"): return
	var sk: Skeleton3D = main.S[k + "_node"].find_children("*", "Skeleton3D", true, false)[0]
	var pv := sk.find_bone("pelvis"); var th := sk.find_bone("thigh_r"); var cf := sk.find_bone("calf_r")
	if pv < 0 or th < 0 or cf < 0: return
	var P: Vector3 = sk.global_transform * sk.get_bone_global_pose(pv).origin
	var T0: Vector3 = sk.global_transform * sk.get_bone_global_pose(th).origin
	var C0: Vector3 = sk.global_transform * sk.get_bone_global_pose(cf).origin
	var side := T0 - P; side.y = 0.0; side = side.normalized() if side.length() > 0.01 else Vector3.RIGHT
	var at := T0.lerp(C0, 0.4) + side * 0.12 + Vector3.UP * 0.06
	var rc := _reach(k, null, at)
	phone_down[k] = rc
	create_tween().tween_property(rc, "w", 1.0, 0.7).set_trans(Tween.TRANS_SINE)
	print("STORY phone_down %s at %s" % [k, at])

