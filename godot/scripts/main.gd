## 第2章 23:00 prototype. Builds the scene from the Blender exports (assets/*.glb, lights.json, scene.json).
## Keys: WASD/mouse walk and look, 1 one screen everywhere / 2 fine at the centre,
## C camera 12 / 18 / 12+slide / smooth, G GI, Q quality, P print on/off, Esc release mouse, F11 fullscreen.
## Unattended recording: godot --path . --write-movie out.png --fixed-fps 24 -- --record=walk
extends Node3D
const Type = preload("res://scripts/type.gd")
const Order = preload("res://scripts/order.gd")   # 後半の並び（2026-11-19）
const Title = preload("res://scripts/title.gd")   # タイトル画面（2026-11-28）
const Chapters = preload("res://scripts/chapters.gd")   # 章の目次（応募の版だけ、2-11）
const Pause = preload("res://scripts/pause.gd")   # 遊びの途中で止める（2026-12-14）

var CARD_TIME := 3.2
const LOOP := 20.0
const LIGHTNING_T := 14.0

var S := {}
var riso: ShaderMaterial
var player
var t0 := 0.0
var quality_high := true
var lights := {}
var fog_vol: FogVolume
var env: Environment
var anims: Array = []
var card: Control
var record := ""
var ARGS := {}
static var PRINT_V := 2              # 1: first print, 2: second print (V switches)
static var PRINT_EXP := {"night": 1.8, "dusk": 1.3, "house": 1.8}   # the printer's exposure per scene; - and = adjust
static var SET := {}             # every setting survives N (scene switch reloads the tree)
static var DUSK_K := {"sun": 1.0, "sky": 1.0, "key": 1.0}   # 夕方の光の強さ（太陽／戸口の空／フレネル）: 7-8, 9-0, [-] keys
static var DUSK_BASE := {}       # the lights' designed energies, to scale from
static var SCENE := ""            # "night" (第2章 23:00) or "dusk" (第1章 夕方) or "house" (段階2: the whole house, no people); N switches
static var TIME := ""             # 段階2, the house: dusk t20 t23 t02 t0330 t0430 (T steps through them)
const TIME_LABEL := {"dusk": "十七時半（夕方）", "t20": "二十時（停電）", "t23": "二十三時", "t02": "二時", "t0330": "三時半", "t0430": "四時半（夜明け）", "y21": "去年の夏 二十一時半", "y02": "去年の夏 二時"}
var ST := {}                      # the house's state at TIME (scene.json "state")
var BASE := "res://assets/"
var door_pivot: Node3D
var story                          # 段階1: the playable 第1章 (scripts/story.gd), dusk only, not in check runs
var talk_now := ""                 # whose mouth moves while a conversation runs
var story_talking := false
var door_scene := false            # 段階1: 第2章 23:00, the door (scripts/door.gd)

# 試作175（ユーザー、序章「三脚にのめり込んでいる」）: the fresnel's C-stand stood in the hall where Natsuki falls at 3:30
# (blender/stage.py FRESNEL, half a metre from her): her body went through its legs in 第4章, 第5章, 第6章 and 序章. From 3:30
# on it is not in the hall (the light was dead from the outage; nothing says who moved it)
const FRESNEL_AT := [-0.1, 2.9]
func _stand_gone() -> bool:
	return TIME in ["t0330", "t0430"]

static func b2g(v) -> Vector3:
	return Vector3(v[0], v[2], -v[1])

# 段階2: the whole house is its own pack (RULES_house.pck beside RULES.pck, build.sh), so that the zip stays under the
# 400MiB the user can send and a change to the story scenes alone does not send the house again (決定事項 2026-11-04).
# Looked for beside the executable, or where --housepack=<file> says (the check shots run the editor binary with
# --main-pack, which Godot keeps out of the arguments a script can read).
# 2026-12-14（やること一覧 2-19・2-20）: in the one zip for the judges the files carry the title's name
# (NightOfTheLivingWitness.exe / _house.pck / _iv.pck, build.sh), so the packs are looked for by the executable's own
# name first. A missing pack used to fall back without a word to the old chapter 2; now the game says so and stops.
static var DATA_MISSING := ""
# 2-20: the build number (version.txt, written by build.sh; "dev" in the editor), small in the settings corner and in the log
static var VERSION := ""
# 2026-12-29: the things of 版381 #21 that stand against an inner wall are looked at from their own side only (the walls are thinner than the
# 45 cm left for a thing's own box: the gloves of the genkan could be read through the study's wall). [axis 0 x / 1 z, the side the eye is on]
const OWN_SIDE := {"m_gloves": [0, -1], "m_laundry": [0, -1], "m_cal": [0, 1], "m_plan": [0, 1], "m_conte": [0, 1], "m_clock": [0, 1], "m_memo": [1, 1], "m_cups": [1, 1]}
static func own_side(k: String, eye: Vector3, p: Vector3) -> bool:
	if not OWN_SIDE.has(k): return true
	var a: Array = OWN_SIDE[k]
	return ((eye.x - p.x) if a[0] == 0 else (eye.z - p.z)) * float(a[1]) > -0.15
static func version() -> String:
	if VERSION == "":
		var f := FileAccess.open("res://version.txt", FileAccess.READ)
		VERSION = ("build " + f.get_as_text().strip_edges()) if f else "dev"
	return VERSION
func _house_pack():
	var ed := OS.get_executable_path().get_base_dir()
	var en := OS.get_executable_path().get_file().get_basename()
	var fs := [ed + "/" + en + "_house.pck", ed + "/RULES_house.pck"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--housepack="): fs.push_front(a.substr(12))
	# 試作231: the interview room (証言 一〜三) is a third pack, RULES_iv.pck, beside the house's (the body's zip was 521MiB)
	var ivs := [ed + "/" + en + "_iv.pck", ed + "/RULES_iv.pck"]
	for f in fs: ivs.push_front(String(f).get_base_dir() + "/RULES_iv.pck")
	for f in ivs:
		if FileAccess.file_exists(f):
			ProjectSettings.load_resource_pack(f, false)
			break
	for f in fs:
		if FileAccess.file_exists(f):
			ProjectSettings.load_resource_pack(f, false)
			break
	if OS.has_feature("template") and SCENES_RUN == 1:
		var miss := []
		if not FileAccess.file_exists("res://assets/house/scene.json"): miss.append(en + "_house.pck")
		if not FileAccess.file_exists("res://assets/interview/scene.json"): miss.append(en + "_iv.pck")
		if not miss.is_empty(): DATA_MISSING = ", ".join(miss)
	if Array(OS.get_cmdline_user_args()).any(func(x): return String(x).begins_with("--datamissing")): DATA_MISSING = "NightOfTheLivingWitness_house.pck"   # (check shot of the page)

# The data is not all there: say which file, in both languages, and stop (nothing else runs)
func _data_missing_stop():
	print("DATA_MISSING ", DATA_MISSING)
	var cl := CanvasLayer.new(); cl.layer = 200; add_child(cl)
	var bg := ColorRect.new(); bg.color = Color(0.06, 0.055, 0.05); bg.set_anchors_preset(Control.PRESET_FULL_RECT); cl.add_child(bg)
	var l := Label.new(); l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", Type.say()); l.add_theme_font_size_override("font_size", 26); l.add_theme_color_override("font_color", Color(0.92, 0.9, 0.85))
	l.text = ("ゲームのデータが足りません：%s\nzip の中のファイルを、すべて同じ場所に展開してください。\n\n"
		+ "Some game data is missing: %s\nPlease extract every file in the zip into the same folder.\n\n（Esc）") % [DATA_MISSING, DATA_MISSING]
	cl.add_child(l)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	set_process(false); set_physics_process(false)
	set_process_unhandled_input(false); set_process_input(true)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--datamissing="):   # check: the page saved to the file, then quit
			var path := a.substr(14)
			get_tree().create_timer(1.5).timeout.connect(func(): get_viewport().get_texture().get_image().save_png(path); get_tree().quit())

var _lt0 := 0
static var LT_DONE := false
func _lt(tag: String):
	if "--loadtime" in OS.get_cmdline_user_args(): print("LT %s %d" % [tag, Time.get_ticks_msec() - _lt0])
# 2026-12-14（やること一覧 2-08）: the developer's keys (F5 the chapters, P N T G V H C Q 1 2 7-0 [ ] - =, and their names
# along the top) work only when this is not the exported game, or a dev.txt lies next to the exe, or --dev. The game's own
# keys stay: W A S D, the arrows, E, Tab, F, R, Q (a window done), Enter, Space, Esc, the mouse, F11 and F12
static var DEV := false
static func dev_check() -> bool:
	if not OS.has_feature("template") or "--dev" in OS.get_cmdline_user_args(): return true
	return FileAccess.file_exists(OS.get_executable_path().get_base_dir().path_join("dev.txt"))

func _ready():
	_lt0 = Time.get_ticks_msec()
	DEV = dev_check()
	# 2026-12-10（UI の検証「パッドで遊べない」）: the pad, turned into keys and the mouse (scripts/pad.gd); it stays across the reloads
	if not get_tree().root.has_node("Hush"):
		var hs := Hush.new(); hs.name = "Hush"; hs.of = get_script(); get_tree().root.add_child.call_deferred(hs)
	if not get_tree().root.has_node("Pad"):
		var pd: Node = preload("res://scripts/pad.gd").new(); pd.name = "Pad"; get_tree().root.add_child.call_deferred(pd)
	if Chapters.build() and not get_tree().root.has_node("ChapterKey"):
		var ck: Node = Chapters.Key.new(); ck.name = "ChapterKey"; get_tree().root.add_child.call_deferred(ck)
	if SCENES_RUN > 0: f0 = Engine.get_process_frames()
	SCENES_RUN += 1
	_house_pack()
	if SCENES_RUN == 1: print("VERSION ", version(), " ", OS.get_name(), " ", RenderingServer.get_video_adapter_name())
	if DATA_MISSING != "":
		_data_missing_stop(); return
	get_tree().root.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED   # every string is translated by hand (story.gd T/Tw), with the phrase marks handled
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--record="): record = a.substr(9)
		if a.begins_with("--pose="): ARGS["pose"] = Array(a.substr(7).split(",")).map(func(x): return float(x))
		if a.begins_with("--hold="): ARGS["hold"] = a.substr(7)
		if a.begins_with("--moonk="): ARGS["moonk"] = a.substr(8)
		if a.begins_with("--at="): ARGS["at"] = a.substr(5)
		if a.begins_with("--livsh="): ARGS["livsh"] = a.substr(8)
		if a.begins_with("--chklight="): ARGS["chklight"] = a.substr(11)
		if a.begins_with("--poses="):   # check stills: "x,z,yaw,pitch;x,z,yaw,pitch;..." held 1.5 s each, then quit
			ARGS["poses"] = Array(a.substr(8).split(";")).map(func(q): return Array(q.split(",")).map(func(x): return float(x)))
		if a.begins_with("--shots="):   # check stills in one run: "x,z,yaw,pitch,eye,t;..." each its own fresh moment (see _shot_tick)
			ARGS["shots"] = Array(a.substr(8).split(";")).map(func(q): return Array(q.split(",")).map(func(x): return float(x)))
		if a.begins_with("--shotframes="): ARGS["shotframes"] = int(a.substr(13))
		if a == "--shotkeepfog": ARGS["shotkeepfog"] = true
		if a.begins_with("--print="): ARGS["print"] = float(a.substr(8))
		if a == "--nocard": CARD_TIME = 0.0
		if a.begins_with("--riso="): PRINT_V = int(a.substr(7))
		if a.begins_with("--pexp="): PRINT_EXP[SCENE if SCENE != "" else "night"] = float(a.substr(7)); ARGS["pexp"] = float(a.substr(7))
		if a.begins_with("--time=") and TIME == "": TIME = a.substr(7)
		if a.begins_with("--look="): ARGS["look"] = float(a.substr(7))
		if a == "--status": ARGS["status"] = true; SET["pin"] = true
		if a == "--bright": ARGS["bright"] = true
		if a.begins_with("--dusk="):   # check stills: the dusk light scales sun,sky,key (as the 7-0 [ ] keys set them)
			var v = Array(a.substr(7).split(",")).map(func(x): return float(x))
			DUSK_K.sun = v[0]; DUSK_K.sky = v[1]; DUSK_K.key = v[2]
		if a == "--noclip": ARGS["noclip"] = true   # check stills from outside the house: no walls, no gravity
		if a == "--bake-gi": ARGS["bake"] = true
		if a.begins_with("--gi="): ARGS["gi"] = a.substr(5)
		if a.begins_with("--gie="): ARGS["gie"] = a.substr(6)
		if a.begins_with("--lme="): ARGS["lme"] = a.substr(6)
		if a.begins_with("--fogd="): ARGS["fogd"] = float(a.substr(7))   # the outside's distance haze (check shots)
		if a.begins_with("--fogl="): ARGS["fogl"] = float(a.substr(7))
		if a.begins_with("--glassd="): ARGS["glassd"] = float(a.substr(9))
		if a == "--nowear": ARGS["nowear"] = true      # 段階2 使い込みの跡 off (before/after shots)
		if a == "--weardbg": ARGS["weardbg"] = true    # the wear decals in red (where they land)
		if a == "--minicam": ARGS["minicam"] = true    # check stills: 澪の小さなカメラ, the old boxes and the new model side by side
		if a.begins_with("--refl="): ARGS["refl"] = a.substr(7)   # 試作125: the reflector bounce scale (check shots)
		if a == "--stairold": ARGS["stairold"] = true   # 試作176: the stair pace as before (to compare)
		if a == "--turnold": ARGS["turnold"] = true   # 2026-12-02: people turn on the spot as before (the spin)
		# 試作339: the old forms, to compare (main.gd _round_corners, _flip_phone, _plaster, _neck_plug)
		if a in ["--cornerold", "--kpflip", "--noplaster", "--taiganeck"]: ARGS[a.substr(2)] = true
		if a.begins_with("--plr="): ARGS["plr"] = a.substr(6)
		if a == "--nolock": ARGS["nolock"] = true   # checks only: the stepped turn without the planted foot held
		if a == "--turnprobe": ARGS["turnprobe"] = true   # checks only: the planted foot's slide over each stepped turn
		if a.begins_with("--beam="): ARGS["beam"] = a.substr(7)   # 試作304: the phone beam's haze (0.04)
		if a == "--stairline": ARGS["stairline"] = true   # 試作304: the stair ways straight from landing to floor, as before (to compare)
		if a == "--leak": ARGS["leak"] = true   # 試作125: the lamps past the shadow budget light through walls as before (to compare)
		if a == "--sbdbg": ARGS["sbdbg"] = true
		if a == "--duskleak": ARGS["duskleak"] = true   # 試作175 A3: at dusk a lamp past the shadow budget lights where the eye sees it, as before (to compare)
		if a == "--skyshadow": ARGS["skyshadow"] = true   # 試作125: the night sky's shadow as before (to compare)
		if a.begins_with("--fogk="): ARGS["fogk"] = a.substr(7)
		if a.begins_with("--fresfog="): ARGS["fresfog"] = a.substr(10)
		if a.begins_with("--ptone="): ARGS["ptone"] = a.substr(8)
		if a.begins_with("--tf="): ARGS["tf"] = a.substr(5)       # Taiga's dusk fill/rim scale (check shots)
		if a.begins_with("--lamp="): ARGS["lamp"] = a.substr(7)   # the lobby bulb's scale (check shots)
		if a.begins_with("--scene=") and SCENE == "": SCENE = a.substr(8)
		if a == "--nostory": ARGS["nostory"] = true
		if a == "--frameclock": ARGS["frameclock"] = true
		if a.begins_with("--ltnext="): ARGS["ltnext"] = a.substr(9)
		if a.begins_with("--lite="): ARGS["lite"] = a.substr(7)
		if a == "--perf": ARGS["perf"] = true
		if a == "--old3": ONE = false                          # 試作97: the three scenes as they were (to compare)
		if a.begins_with("--play="): ARGS["play"] = a.substr(7)   # the whole house as a chapter has it: ch0 | ch1 | h21 | door | ch4 | ch11
		if a == "--noch0": ARGS["noch0"] = true   # ステップ E: the game begins at 第1章, not at 序章 (the dawn)
		if a == "--door": ARGS["door"] = true   # 第2章 23:00 the door scene without playing up to it
		if a.begins_with("--mfps="): ARGS["mfps"] = float(a.substr(7))   # a movie written at another rate than 24 (the check movie: 12, like the print)
		if a == "--genoff": ARGS["genoff"] = true
		if a == "--noocc": ARGS["noocc"] = true   # 試作92: without the occluders and the far cedars' shadows cut (to compare)
		if a == "--sugishadow": ARGS["sugishadow"] = true   # 試作97: 第1章 with the cedars' shadows left on (to compare)
		if a == "--ch2" and not Engine.has_meta("ch2_left"): ARGS["ch2"] = true   # 試作91: the house at 20:00 as 第2章 has it (the people; the story too unless checking)
		if a == "--nochars": ARGS["nochars"] = true   # the storyboard is drawn of the empty hall (ui/make_conte.py)
		if a.begins_with("--fov="): ARGS["fov"] = float(a.substr(6))   # the storyboard's frame is shot at the small camera's angle (ui/make_conte.py)
	# 証言と、まだ無い章の仮のカードを直に開く（--play=i1|i2|i3|ch8。開発と確認用。scripts/order.gd）
	# タイトル画面（2026-11-28「タイトル画面を詰める」のスレッド。ユーザー「方向性OK。打撃音は無しでいい」）：引数なしの起動と --titlescreen。
	# 夕方の家を外から見せる（家まるごとの夕方の光、話なし）。メニューは scripts/title.gd。前の机の上のテープの箱は使わない
	if SCENES_RUN == 1:
		Title._apply_vol(); load("res://scripts/proof.gd").apply(load("res://scripts/proof.gd").level(Title._prefs() if OS.has_feature("template") else {}))   # (check runs: the print as made)
		var tp := Title._prefs()
		if tp.has("q") and not SET.has("q"): SET["q"] = bool(tp.q)
		var ua := Array(OS.get_cmdline_user_args()).filter(func(x): return not String(x).begins_with("--basepack=") and not String(x).begins_with("--housepack="))
		if ua.is_empty() or ua.has("--titlescreen") or ua.any(func(x): return String(x).begins_with("--titleshot=")):
			title_on = true; SCENE = "house"; TIME = "dusk"; ARGS["nostory"] = true; CARD_TIME = 0.0
		# 2026-12-14（2-02）: the language chosen in the pause, else the computer's (Japanese, or English for every other)
		# (check runs, which are not the exported game, stay in Japanese unless --lang=en says otherwise)
		var lg := String(tp.get("lang", "ja" if OS.get_locale_language() == "ja" else "en")) if OS.has_feature("template") else "ja"
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--lang="): lg = a.substr(7)
		TranslationServer.set_locale(lg)
	if TO_TITLE:   # QUIT in the pause, or the end of the night (2-09, 2-10)
		TO_TITLE = false; title_on = true; SCENE = "house"; TIME = "dusk"; ARGS["nostory"] = true; CARD_TIME = 0.0; ARGS.erase("play")
	if NEXT_PLAY == "" and SCENES_RUN == 1 and Order.direct(String(ARGS.get("play", ""))):
		set_process(false); set_physics_process(false); set_process_input(false); set_process_unhandled_input(false)
		Order.start.call_deferred(self, String(ARGS.play)); return
	var start: bool = SCENE == "" and (SCENES_RUN == 1 or TITLE_GO)   # ステップ E: the game itself begins (not N, not a reload; or はじめる on the title)
	TITLE_GO = false
	if SCENE == "": SCENE = "dusk"   # 段階1: the game begins with 第1章 (N still switches)
	# 試作97 (ステップ C): one stage. 第1章 is played in the whole house at 17:30 and the door in the whole house at 23:00,
	# with the people and the few things only that chapter has brought in from the old scenes' files (_ch1_set, _door_set).
	# The check stills of the old scenes (--record, --shots, --poses) still get the old scenes, and --old3 plays them.
	var checking0: bool = record != "" or ARGS.has("shots") or ARGS.has("poses") or ARGS.has("pose") or ARGS.has("nostory") or ARGS.has("bake")   # 試作120: --bake-gi --scene=dusk が家の夕方へ回され、assets/dusk/gi.res ができなかった
	var one: bool = ONE and FileAccess.file_exists("res://assets/house/scene.json")
	if NEXT_PLAY != "": SCENE = "house"; play = NEXT_PLAY; NEXT_PLAY = ""; TIME = String(PLAY_TIME.get(play, "t0330"))   # ステップ D・E: a chapter reached by playing (to_chapter)
	elif SCENE == "house" and ARGS.has("play"): play = ARGS.play; TIME = String(PLAY_TIME.get(play, "t23"))
	elif start and one and not checking0 and not ARGS.has("noch0") and not ARGS.has("door"): SCENE = "house"; TIME = "t0430"; play = "ch0"   # ステップ E: 序章 at 5:00 first; it goes on to 第1章 (ch0.gd)
	elif one and not checking0 and SCENE == "dusk": SCENE = "house"; TIME = "dusk"; play = "ch1"
	elif one and not checking0 and SCENE == "night" and (FROM_STORY or ARGS.has("door")): SCENE = "house"; TIME = "t23"; play = "door"
	BASE = "res://assets/dusk/" if SCENE == "dusk" else ("res://assets/house/" if SCENE == "house" else "res://assets/")
	S = JSON.parse_string(FileAccess.get_file_as_string(BASE + "scene.json"))
	if SCENE == "house":
		if TIME == "" or not S.state.has(TIME): TIME = "dusk"
		ST = S.state[TIME]
		PRINT_EXP["house"] = float(ARGS.get("pexp", ST.exp))
		if CARD_TIME > 0.0: CARD_TIME = 1.5   # 2026-12-25: as the other time cards
	_environment()
	_lt("envset")
	_load_scene(BASE + "env.glb", "env")
	_lt("envglb")
	if SCENE == "house": _even_planks()
	for n in ([] if ARGS.has("nochars") else CHARS):
		if ResourceLoader.exists(BASE + "%s.glb" % n): _load_scene(BASE + "%s.glb" % n, n)
	_lt("chars")
	ch2_house = (CH2 or ARGS.has("ch2")) and SCENE == "house"; CH2 = false
	preload("res://scripts/faceink.gd").day = TIME == "dusk" and not ARGS.has("facebright")
	preload("res://scripts/faceink.gd").night = TIME not in ["", "dusk"] and play not in ["ch0", "ch11"] and not "--nightbright" in OS.get_cmdline_user_args()
	if ch2_house: _t20_people()
	if play == "ch1" and not ARGS.has("nochars"): _ch1_set()
	if play == "door" and not ARGS.has("nochars"): _door_set()
	if SCENE == "house" and play in ["ch0", "h21", "ch3", "door", "ch8"]: _tripod_clear.call_deferred()   # ch8: 試作315 #25「三脚が壁にめり込んでいる」(it was not cleared in 第8章)
	if SCENE == "house" and play in ["ch0", "ch5", "ch6"]:   # 2026-12-23: after half past three the slippers are at the step's edge by the shelf: they lay under Natsuki's calf (at the other end of the edge still: her foot went through them), and Makoto knelt into them
		for sl in S.env_node.find_children("scan_hall_slippers*", "MeshInstance3D", true, false): (sl as Node3D).global_position += Vector3(-0.77, 0.0, -0.14)
	if play in ["h21", "ch3", "ch5", "ch7", "ch7n", "ch1car"] and not ARGS.has("nochars"): _t20_people()   # ステップ E: 21時・22時, the people of 20:00 (ch2_21.gd places them); ステップ F: 第3章も（ch3.gd の _ready で呼ぶと、扉や当たりより後になって廊下で詰まった）。ch1car: 行きの車の夏希と真琴（car.gd が座らせる）
	if play == "h21":   # every board is up by then
		for mi in S.env_node.find_children("board_*", "MeshInstance3D", true, false): mi.visible = true
		preload("res://scripts/boarding.gd").apply(self)   # 2026-12-01: the windows Mio boarded by hand, as she left them
	if ch2_house and "--taigagen" in OS.get_cmdline_user_args() and S.has("taiga_node"):
		place_person("taiga", T20.taiga_gen.pos, T20.taiga_gen.yaw)
	if ARGS.has("nochars"):   # the people's things go too (the reflector Makoto holds, the box and the tape)
		for mi in S.env_node.find_children("*", "MeshInstance3D", true, false):
			if String(mi.name).begins_with("reflector") or String(mi.name).begins_with("carrybox") or String(mi.name).begins_with("taperoll"): mi.visible = false
	door_pivot = S.env_node.find_child("door_pivot", true, false) as Node3D
	if door_pivot: S["door_rest"] = door_pivot.position; S["door_rot"] = door_pivot.rotation.y
	for mi in S.env_node.find_children("*", "MeshInstance3D", true, false):
		for pre in ["fresnel", "fres_lens", "barndoor", "yoke", "cscol", "csleg", "recled", "rain", "nphone", "kphone", "slitglass", "lcd", "ext_sky", "lamp_", "winglass", "cbulb_", "lampshade_lamp_cellar", "lampshade_lantern_", "lampshade_lamp_porch", "lantern_body", "crew_lantern", "clantern_body"]:   # the cellar bulb and lantern: their own glass round the light shadowed the room in a 12-sided blot (試作50); ext_sky: the sky ring round the wood (it shaded the ground near it)
			if String(mi.name).begins_with(pre): mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# the whole house is single-sided walls: a low sun from outside sees their backs, which a one-sided shadow pass
		# culls, and the dawn came through every wall (段階2, 4:30 の廊下が真っ白)
		if SCENE == "house" and mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	if SCENE == "dusk" or play == "ch1": TALK = {"natsuki": [[2.0, 4.6], [9.0, 10.4], [14.5, 16.8]], "kiryu": [[11.2, 12.4]]}
	_lt("pre_faces")
	_faces()
	_camcorder_lcd()
	_lt("faces_lcd")
	if ARGS.has("minicam"): _minicam_dbg()
	if SCENE == "house":
		_house_state(); _lights_house()
		if ST.get("boards", false): preload("res://scripts/boarding.gd").apply(self)   # 2026-12-01: hers, from 20:00 (boarding.gd)
		_night_ground()
		if _stand_gone():
			for mi in S.env_node.find_children("*", "MeshInstance3D", true, false):
				for pre in ["fresnel", "fres_lens", "barndoor", "yoke", "csarm", "cscol", "csleg"]:
					if String(mi.name).begins_with(pre): mi.visible = false
		if play == "ch1": _lights_dusk(["reflector_bounce", "taiga_fill", "taiga_rim"])
		if play == "door": _phone_lights(); lights["blue"] = lights.get("blue_door"); if lights.blue == null: lights.erase("blue")
		_window_glass(); _wear(); _house_cheaper()
	elif SCENE == "dusk": _lights_dusk()
	else: _lights()
	_lt("house_state")
	_gi()
	_lt("gi")
	_colliders()
	_rain()
	_player()
	_lt("coll_player")
	if SCENE == "house":   # 試作90: E opens and shuts the doors (ユーザー「扉、開くと嬉しい」)
		var dn = preload("res://scripts/doors.gd").new(); dn.name = "Doors"; add_child(dn); dn.setup(self)
	_print_layer()
	if (SCENE == "dusk" or play == "ch1") and record == "" and not ARGS.has("shots") and not ARGS.has("poses") and not ARGS.has("pose") and not ARGS.has("nostory"):
		if CARD_TIME > 0.0: CARD_TIME = 2.5   # 章カードは半分に（ユーザー 2026-11-14）
		if FROM_CAR: FROM_CAR = false; CARD_TIME = minf(CARD_TIME, 0.8)   # 2026-12-23: the card has been up since the title (car.gd _card_now)
		#   # 試作277: 第1章のカードは着いた家の頭に戻した（2026-11-20 は行きの車の頭で出していた。car.gd）
		story = preload("res://scripts/story.gd").new(); story.main = self; add_child(story)
	var checking: bool = record != "" or ARGS.has("shots") or ARGS.has("poses") or ARGS.has("pose") or ARGS.has("nostory")
	if (play == "door" or (SCENE == "night" and (FROM_STORY or ARGS.has("door")))) and not checking:
		if CARD_TIME > 0.0: CARD_TIME = 1.5   # only the time card: the chapter's door was at 二十時
		story = preload("res://scripts/door.gd").new(); story.main = self; add_child(story)
		door_scene = true
	if play in ["ch4", "ch11"] and not checking:   # ステップ D: 3:30 の廊下 (scripts/fps.gd) and the same night on the tape (scripts/tape.gd); each has its own chapter card
		CARD_TIME = 0.0
		story = (load("res://scripts/fps.gd") if play == "ch4" else load("res://scripts/tape.gd")).new(); story.main = self; add_child(story)
	if play == "ch1car" and not checking:   # 2026-11-20 第1章の頭：行きの車の中（scripts/car.gd。章のカードも car.gd が出す）
		CARD_TIME = 0.0
		story = load("res://scripts/car.gd").new(); story.main = self; add_child(story)
	if play in ["ch0", "h21", "ch3", "ch5", "ch6", "ch7", "ch7n", "ch7b", "ch8"] and not checking:   # ステップ E: 序章（5時の玄関）and 第2章の残り（21時・22時）, each with its own card; ステップ F: 第3章・第5章・第6章
		CARD_TIME = 0.0
		story = (load("res://scripts/ch0.gd") if play == "ch0" else load("res://scripts/ch3.gd") if play == "ch3" else load("res://scripts/ch5.gd") if play == "ch5" else load("res://scripts/ch6.gd") if play == "ch6" else load("res://scripts/ch8.gd") if play == "ch8" else load("res://scripts/ch7.gd") if play.begins_with("ch7") else load("res://scripts/ch2_21.gd")).new(); story.main = self; add_child(story)
	if "--q0" in OS.get_cmdline_user_args():   # 試作125: checking as the player's machine runs it (perf.gd 最低)
		_quality(false); get_viewport().scaling_3d_scale = 0.5; shadow_n = 2; trees_far(40.0)
		if env: env.volumetric_fog_enabled = false
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--shn="): shadow_n = int(a.substr(6))
	if ARGS.has("genoff"): generator(false)   # 試作91: the stills of 第2章 before the generator
	if "--boards" in OS.get_cmdline_user_args() and SCENE == "house":   # 試作92: stills of the boards as 第2章 leaves them at 20:00
		for mi in S.env_node.find_children("board_*", "MeshInstance3D", true, false): mi.visible = true
	if ch2_house and not checking:   # 試作91: 第2章 at 20:00 in the whole house, reached by playing 第1章
		story = preload("res://scripts/story.gd").new(); story.main = self; story.house = true; add_child(story)
	FROM_STORY = false
	if not checking0 and not has_node("Sound"):   # ステップ E: the stand-in sounds (rain, generator, knock, radio, tape; scripts/sound.gd)
		var snd: Node = load("res://scripts/sound.gd").new(); snd.name = "Sound"; add_child(snd); snd.setup(self)
	_lt("story")
	_card()
	_restore_settings()
	_perf(checking0)
	if record == "": Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	t0 = Time.get_ticks_msec() / 1000.0
	_lt("ready_end")
	if title_on:   # the title screen over the house (scripts/title.gd): the house's own keys are off while it is up
		set_process_input(false); set_process_unhandled_input(false)
		var tn: Node = Title.new(); tn.main = self; tn.name = "Title"; add_child(tn)

# ------------------------------------------------------------------ world
func _environment():
	var we := WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.22, 0.26, 0.32)
	env.ambient_light_energy = 0.06
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.0
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.0
	env.volumetric_fog_albedo = Color(1, 1, 1)
	env.volumetric_fog_anisotropy = 0.0
	env.volumetric_fog_length = 14.0
	env.volumetric_fog_temporal_reprojection_enabled = true
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_bloom = 0.02
	env.glow_hdr_threshold = 1.4
	if SCENE == "dusk":
		env.ambient_light_color = Color(0.55, 0.42, 0.34)
		env.ambient_light_energy = 0.1
	if SCENE == "house":
		env.ambient_light_color = Color(ST.amb[0], ST.amb[1], ST.amb[2]); env.ambient_light_energy = ST.ambe
	if SCENE == "house" and S.has("walk"):   # 段階2 外: the woods fade into the sky with distance, outside only (_outside_fog)
		env.fog_enabled = true; env.fog_mode = Environment.FOG_MODE_EXPONENTIAL; env.fog_density = 0.0
		var a: Color = Color(ST.amb[0], ST.amb[1], ST.amb[2]); var mx: float = max(a.r, max(a.g, a.b))
		env.fog_light_color = Color(a.r / mx, a.g / mx, a.b / mx); env.fog_light_energy = ST.sky * float(ARGS.get("fogl", 0.35))
		env.fog_sun_scatter = 0.0; env.fog_sky_affect = 0.0
	if ARGS.has("bright"): env.ambient_light_energy = 3.0; env.volumetric_fog_enabled = false
	we.environment = env
	add_child(we)
	# the film-set haze fills the house only
	fog_vol = FogVolume.new()
	fog_vol.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX
	fog_vol.size = Vector3(3.2, 2.65, 5.7)
	fog_vol.position = b2g([0.0, 3.45, 1.12])
	if S.has("gi_box"):   # the v4 house: the hall only (the rooms beyond are shut)
		var g0: Array = S.gi_box[0]; var g1: Array = S.gi_box[1]
		fog_vol.size = Vector3(g1[0] - g0[0] - 0.3, 2.65, g1[1] - g0[1] - 0.3)
		fog_vol.position = b2g([(g0[0] + g1[0]) / 2.0, (g0[1] + g1[1]) / 2.0, 1.12])
	var fm := FogMaterial.new()
	fm.density = 0.05 if SCENE == "dusk" else 0.085
	if SCENE == "house":   # the whole house, every floor
		var h0: Array = S.gi_box[0]; var h1: Array = S.gi_box[1]
		fog_vol.size = Vector3(h1[0] - h0[0] - 0.6, h1[2] - h0[2] - 0.2, h1[1] - h0[1] - 0.6)
		fog_vol.position = b2g([(h0[0] + h1[0]) / 2.0, (h0[1] + h1[1]) / 2.0, (h0[2] + h1[2]) / 2.0])
		fm.density = ST.fog
		# 試作127 A5（ユーザー「さすがに白く飛びすぎ」「白く飛びすぎな箇所が多すぎ」20時・23時・3時半）: on the user's GPU the
		# lamps' haze laid a white veil over whole rooms (the check renderer here draws no volumetric fog, so it never showed
		# in our stills). The night's haze at a bit over half; the print's exposure came down too (times.py exp)
		fm.density = ST.fog * float(ARGS.get("fogk", {"t20": 0.6, "t23": 0.55, "t02": 0.55, "t0330": 0.55}.get(TIME, 1.0)))
	fm.albedo = Color(1, 1, 1)
	fm.edge_fade = 0.05
	fog_vol.material = fm
	add_child(fog_vol)

# 試作125 (ユーザー「章カードの表示時間短くなってないのは、そこで読み込みとかしてるから？」, 重さの記録: 場面ごとに 18〜30 秒
# 止まるコマ): every chapter is a reload of this scene, and the house and the people were read from the pck again each
# time (the old scene's resources are freed with it). Kept here across reloads, the next chapter finds them in memory
# (Not in a static var: held there, the scenes were let go so late at quitting that Godot hung on the way out; the
# --bake-gi run of 23:00 never ended. A node on the root is freed with the tree.)
static var KEEP_NODE: Node = null
func _ps_keep() -> Dictionary:
	if KEEP_NODE == null or not is_instance_valid(KEEP_NODE):
		KEEP_NODE = Node.new(); KEEP_NODE.name = "PSKeep"; KEEP_NODE.set_meta("d", {})
		get_tree().root.add_child.call_deferred(KEEP_NODE)
	return KEEP_NODE.get_meta("d")
# 2026-12-11（ユーザー、試作321 #21「章の切り替え、やたらと時間がかかるところがある」）: timed (--loadtime), a chapter's head
# read the people and props again (mio.glb and its textures alone were most of it), though the next chapter has the same
# people. Before a reload, every glb of the people and props this chapter put in the scene is held from then on (about
# 150 MB if every one is), so a later chapter's load() finds them in memory. (--nokeepused: as before)
func _keep_used():
	if "--nokeepused" in OS.get_cmdline_user_args() or not is_inside_tree(): return
	var keep := _ps_keep()
	var used: Dictionary = keep.get_or_add("used", {})
	for n in find_children("*", "", true, false):
		var sp: String = n.scene_file_path
		if sp == "" or used.has(sp) or keep.has(sp) or not (sp.begins_with("res://assets/dusk/") or sp.begins_with("res://props/")): continue
		if ResourceLoader.has_cached(sp): used[sp] = load(sp)
# 2026-12-29（ユーザー、版381 #14「桐生、首を下げるとき、一気に絵変わりするときがある」）: a moving clip that goes round does not end where
# it began: every 20 s his head sprang 37 degrees in one frame. The last `sec` seconds are led back to the first pose
static func loop_close(a: Animation, who := "", sec := 2.0):
	if a.has_meta("closed") or "--loopold" in OS.get_cmdline_user_args(): return
	a.set_meta("closed", true)
	var L := a.length; sec = minf(sec, L * 0.3); var worst := 0.0
	for i in a.get_track_count():
		var ty := a.track_get_type(i)
		if ty != Animation.TYPE_ROTATION_3D and ty != Animation.TYPE_POSITION_3D: continue
		if a.track_get_key_count(i) < 2: continue
		var rot := ty == Animation.TYPE_ROTATION_3D
		var v0 = a.rotation_track_interpolate(i, 0.0) if rot else a.position_track_interpolate(i, 0.0)
		var v1 = a.rotation_track_interpolate(i, L) if rot else a.position_track_interpolate(i, L)
		var off: float = rad_to_deg((v0 as Quaternion).angle_to(v1)) if rot else (v0 as Vector3).distance_to(v1) * 1000.0
		if off < 0.5: continue
		worst = maxf(worst, off)
		if a.track_is_compressed(i): continue
		var n := int(ceil(sec * 24.0)); var put := []
		for k in n + 1:
			var t := L - sec + sec * float(k) / n; var w := smoothstep(0.0, 1.0, float(k) / n)
			if rot:
				var q: Quaternion = a.rotation_track_interpolate(i, t)
				put.append([t, (Quaternion().slerp(((v0 as Quaternion) * (v1 as Quaternion).inverse()).normalized(), w) * q).normalized()])
			else: put.append([t, (a.position_track_interpolate(i, t) as Vector3) + ((v0 as Vector3) - (v1 as Vector3)) * w])
		for k in range(a.track_get_key_count(i) - 1, -1, -1): if a.track_get_key_time(i, k) >= L - sec - 0.0001: a.track_remove_key(i, k)
		for p in put:
			if rot: a.rotation_track_insert_key(i, p[0], p[1])
			else: a.position_track_insert_key(i, p[0], p[1])
	if worst > 0.5: print("LOOP %s closed: was %.0f off" % [who, worst])

func _load_scene(path: String, key: String):
	var keep := _ps_keep() if SCENE == "house" and not ARGS.has("bake") else {}
	var ps: PackedScene = keep.get(path)
	if ps == null:
		ps = load(path)
		if SCENE == "house" and not ARGS.has("bake"): keep[path] = ps
	var inst := ps.instantiate()
	inst.name = key
	add_child(inst)
	for ap in inst.find_children("*", "AnimationPlayer", true, false):
		var names = ap.get_animation_list()
		if names.size() > 0:
			# the glb may carry every rig's action (same bone names): play this character's own, never the first by name
			var pick: String = names[0]
			for nm in names:
				if String(nm).begins_with(key + "_rig"): pick = nm
			var a: Animation = ap.get_animation(pick)
			a.loop_mode = Animation.LOOP_LINEAR; loop_close(a, key)
			ap.play(pick)
			anims.append(ap)
	S[key + "_node"] = inst
	if key == "natsuki" and not ARGS.has("bake"): preload("res://scripts/slimarm.gd").put_on(inst)
	if (key in CHARS or key == "mio") and not ARGS.has("bake"):
		for ask in inst.find_children("*", "Skeleton3D", true, false): preload("res://scripts/armout.gd").put_on(ask)   # 試作361 #1：腕を自分の服の外へ
		preload("res://scripts/skull.gd").put_on(key, inst)   # the head turns about the middle of the neck
		preload("res://scripts/jaw.gd").put_on(inst)   # the chin goes with the skull
	if key in CHARS:
		# the generated clothes are single shells: seen through a collar or a cuff, culled back faces read as black holes
		for mi in inst.find_children("*", "MeshInstance3D", true, false):
			var m3 := mi as MeshInstance3D
			# 試作98 (ユーザー「カメラで覗いて見下ろすと、キャラの首がなくなる」): a skinned part is culled by its rest-pose
			# box, not where the pose has put it; looking down, the head's box left the view while the head was in it
			m3.extra_cull_margin = 1.0
			for i in range(m3.mesh.get_surface_count()):
				var mat := m3.get_active_material(i) as BaseMaterial3D
				if mat != null:
					var d := mat.duplicate() as BaseMaterial3D
					d.cull_mode = BaseMaterial3D.CULL_DISABLED
					if key == "makoto" and String(mi.name).ends_with("_body"):
						# 試作19b: when she turns her head, the inside of the sweater's collar shows behind the neck; lit only
						# from inside it is nearly black and prints as a hole. Thin cloth lets the light through from outside.
						d.backlight_enabled = true
						d.backlight = Color(0.7, 0.7, 0.7)
					if String(mi.name).ends_with("_head"): preload("res://scripts/faceink.gd").put_on(d)
					# 2026-12-26（人の体の仕上がりのむら）: at night everyone's hair keeps an edge before a dark wall, and no ear stands out of it alone (faceink.gd)
					if String(mi.name).ends_with("_head") and TIME not in ["", "dusk"] and d.next_pass is ShaderMaterial and not ARGS.has("hair0"):
						(d.next_pass as ShaderMaterial).set_shader_parameter("hair_edge", 0.04); (d.next_pass as ShaderMaterial).set_shader_parameter("ear", 0.85)
					if String(mi.name).ends_with("_body"): preload("res://scripts/faceink.gd").put_skin(d, inst)
					if key == "natsuki" and String(mi.name).ends_with("_body"): preload("res://scripts/knit.gd").put_on(d, "lamp" if TIME == "dusk" and play == "ch1" else "")   # 2026-12-28: her dry jersey, darker than her skin
					m3.set_surface_override_material(i, d)
			if key == "taiga" and not String(mi.name).begins_with("carrybox"): m3.layers = 1 | 2   # layer 2: the dusk fill and rim that only he gets (taiga_fill/_rim); the box he holds keeps its sunlit wood
		if key in ["taiga", "natsuki"] and not ARGS.has("oldhold"): _holds.call_deferred(key)
		# (試作339 で撮って確かめた：大河の neck_01 の骨は首の肉より前にあり、ふたが顎の前に板のように出た。--taiganeck の試しだけに残す)
		if key == "taiga" and ARGS.has("taiganeck"): _neck_plug(inst, Color(0.62, 0.45, 0.34), 0.052, 0.060)
		if key == "taiga" and SCENE == "house" and (TIME in ["t23", "t0", "t0030", "t01", "t02", "t0330", "t0430"] or play == "h21") and not ARGS.has("noplaster"): _plaster(inst)

# what they carry in the evening, held as things are held (hold.gd)
func _holds(key: String):
	var nm: String = {"taiga": "carrybox", "natsuki": "taperoll"}[key]
	var sk: Skeleton3D = S[key + "_node"].find_children("*", "Skeleton3D", true, false)[0]
	for mi in S[key + "_node"].find_children(nm + "*", "MeshInstance3D", true, false):
		var h: SkeletonModifier3D = load("res://scripts/hold.gd").new(); h.name = "hold"; h.kind = "box" if key == "taiga" else "roll"; h.thing = mi; sk.add_child(h)
		print("HOLD ", key, " ", mi.name); return

# 試作339（docs/仕上げに回す物.md 132「襟と首の黒いすき間」; 去年の夏 21時半・第3章 0時の画で、首と頭の合わせ目に後ろの光が
# 点々と抜け、下から見ると顎の下に白いくさびが出た）: the head and the body are two meshes and their seam opens as the head
# turns. A skin-coloured cylinder inside the neck (neck_01 to the head) closes it; it is under the skin, seen only through
# the seam. --notaiganeck: none (car.gd _neck_mio is the same for Mio's own body)
func _neck_plug(inst: Node, col: Color, r_top: float, r_bot: float):
	var sk: Skeleton3D = inst.find_children("*", "Skeleton3D", true, false)[0]
	var ni := sk.find_bone("neck_01"); var hi := sk.find_bone("head")
	if ni < 0 or hi < 0: return
	var L := (sk.get_bone_global_rest(hi).origin - sk.get_bone_global_rest(ni).origin).length()
	var ba := BoneAttachment3D.new(); ba.name = "neckplug"; ba.bone_name = "neck_01"; sk.add_child(ba)
	var mi := MeshInstance3D.new(); var cy := CylinderMesh.new()
	cy.top_radius = r_top; cy.bottom_radius = r_bot; cy.height = L + 0.04; cy.radial_segments = 16; cy.rings = 1; cy.cap_top = true; cy.cap_bottom = false
	mi.mesh = cy
	var m := StandardMaterial3D.new(); m.albedo_color = col; m.roughness = 0.75; mi.material_override = m
	ba.add_child(mi)
	# the bone's own Y is not along the neck in these rigs: the cylinder is laid along neck_01 -> head, in neck_01's frame
	var Bn := sk.get_bone_global_rest(ni)
	var d := (Bn.basis.inverse() * (sk.get_bone_global_rest(hi).origin - Bn.origin)).normalized()
	var x := d.cross(Vector3.FORWARD if absf(d.z) < 0.9 else Vector3.RIGHT).normalized()
	mi.transform = Transform3D(Basis(x, d, x.cross(d)), d * ((L + 0.04) * 0.5 - 0.02))

# 試作339（docs/仕上げに回す物.md 2026-11-14 115「地下の窓で大河の腕に貼った絆創膏を、そのあとの章にも見せる」; ch2_20.txt
# 「板を押さえていた大河くんの腕を、飛び出した釘が引っかきました」）: the arm that held the board (his left, the hammer in his
# right) carries her plaster from 21時 on. A pale patch on the top of the forearm, a little above the wrist. --noplaster: none
func _plaster(inst: Node):
	var sk: Skeleton3D = inst.find_children("*", "Skeleton3D", true, false)[0]
	var bi := sk.find_bone("lowerarm_l"); var hi := sk.find_bone("hand_l")
	if bi < 0 or hi < 0: return
	var r0 := sk.get_bone_global_rest(bi); var r1 := sk.get_bone_global_rest(hi)
	var L := r0.origin.distance_to(r1.origin)
	# the top of the forearm in the rest pose (arms out, palms down) is the world's up, in the bone's own axes
	var up_l := (r0.basis.inverse() * Vector3.UP).normalized()
	var along := Vector3(0, 1, 0)
	up_l = (up_l - along * up_l.dot(along)).normalized()
	var side := along.cross(up_l).normalized()
	var ba := BoneAttachment3D.new(); ba.name = "plaster"; ba.bone_name = "lowerarm_l"; sk.add_child(ba)
	var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.042, 0.064, 0.003); mi.mesh = bm
	var m := StandardMaterial3D.new(); m.albedo_color = Color(0.86, 0.72, 0.58); m.roughness = 0.75
	mi.material_override = m
	ba.add_child(mi)
	mi.transform = Transform3D(Basis(side, along, up_l), along * L * 0.62 + up_l * float(ARGS.get("plr", "0.036")))

const CHARS := ["kiryu", "taiga", "natsuki", "makoto"]
var faces := {}   # key -> {mat, tex:{open,closed,talk}, next_blink, blink_until}
func _faces():
	for k in CHARS:
		if not S.has(k + "_node"): continue
		var head := S[k + "_node"].find_child(k + "_head", true, false) as MeshInstance3D
		if head == null: continue
		# the face is the surface whose material is named <k>_face (the head mesh also carries the hair surface)
		var si := 0
		for i in range(head.get_surface_override_material_count()):
			var mm := head.get_active_material(i)
			if mm != null and String(mm.resource_name).ends_with("_face"): si = i
		var src := head.get_active_material(si) as StandardMaterial3D
		var m := src.duplicate() as StandardMaterial3D
		head.set_surface_override_material(si, m)
		var tex := {}
		for st in ["open", "closed", "talk", "stiff", "stiff_talk", "smile", "smile_talk", "care", "care_talk"]:   # (the moods: mood.gd, only where baked)
			var fk: String = "natsuki_s" if ((SCENE == "dusk" or ch2_house or play == "ch1" or play == "h21" or play == "ch1car") and k == "natsuki") else k   # her indoor head has its own UV layout
			var pj := "res://assets/faces/%s_%s.jpg" % [fk, st]
			if st.length() > 6 or st in ["stiff", "smile", "care"]:
				if ResourceLoader.exists(pj): tex[st] = load(pj) as Texture2D
				continue
			tex[st] = load(pj if ResourceLoader.exists(pj) else "res://assets/faces/%s_%s.png" % [k, st]) as Texture2D
		m.albedo_texture = tex.open
		faces[k] = {"mat": m, "tex": tex, "next": randf_range(1.0, 4.0), "until": 0.0, "state": "open"}

# who talks when (seconds into the 20 s loop)
var TALK := {"natsuki": [[5.7, 7.4], [11.0, 12.6]], "taiga": [[7.8, 8.6]]}

const Mood := preload("res://scripts/mood.gd")
var _mood_forced := false
var MOOD_FORCE := {}   # (check only) --moodforce=makoto:care,kiryu:stiff
func _mood_force_args():
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--moodforce="):
			for kv in a.substr(12).split(","):
				var p := kv.split(":")
				if p.size() == 2: MOOD_FORCE[p[0]] = p[1]
func _update_faces(t: float, lt: float):
	if not _mood_forced: _mood_forced = true; _mood_force_args()
	var line := ""; var line_who := ""   # the line on the screen, for the moods (mood.gd)
	if story != null and "cur" in story and story.cur is Dictionary:
		line = String(story.cur.get("text", "")); line_who = talk_now if talk_now != "" else String(story.cur.get("who_key", ""))
	for k in faces:
		var f = faces[k]
		if line != "" and line_who == k:
			if f.get("mood_line", "") != line: f.mood_line = line; f.mood = Mood.of(k, line)
			f.mood_until = t + Mood.LINGER if f.mood != "" else 0.0
		var mood: String = f.get("mood", "") if t < float(f.get("mood_until", 0.0)) or (line_who == k and line != "") else ""
		# 2026-12-31 のレビュー「苦しい場面で口元が笑って見える」: at four (第5章) she is ill from her first line to her last: the corners of her mouth are down whether she speaks or not
		if mood == "" and k == "makoto" and play == "ch5": mood = "stiff"
		if MOOD_FORCE.has(k): mood = MOOD_FORCE[k]   # (check only: --moodforce=makoto:care,kiryu:stiff)
		if not f.tex.has(mood): mood = ""
		var st := mood if mood != "" else "open"
		var talking := false
		if story_talking:
			talking = (k == talk_now)
		elif TALK.has(k):
			for span in TALK[k]:
				if lt > span[0] and lt < span[1]: talking = true
		if talking:
			# syllables: open/close at ~7 Hz with a little irregularity
			var ph := sin(t * 44.0) + 0.6 * sin(t * 27.0 + 1.3)
			if ph > 0.1: st = mood + "_talk" if mood != "" and f.tex.has(mood + "_talk") else "talk"
		if t > f.next:
			f.until = t + 0.11
			f.next = t + randf_range(2.2, 5.5)
		if t < f.until: st = "closed"
		if f.has("held") and f.tex.has(f.held) and not (f.held == "after" and st == "talk"): st = f.held   # (ch7.gd: 澪 startled at the door)
		if st != f.state:
			f.state = st
			f.mat.albedo_texture = f.tex[st]
		var ink: String = mood if mood != "" else "open"   # faceink.gd darkens by the picture under it: the mood's brows and mouth, not the open face's
		if f.get("ink", "open") != ink:
			print("MOOD %.1f %s %s" % [t, k, ink])   # (the playthrough log: which lines changed the face)
			f.ink = ink
			if f.mat.next_pass is ShaderMaterial: (f.mat.next_pass as ShaderMaterial).set_shader_parameter("tex", _mipped(f.tex[ink]))

# the pictures in assets/faces come without the smaller copies the ink (faceink.gd) reads a face from a few metres off by: with a mood
# on, the eyes, the nose and the mouth broke into black specks (4時の真琴). The head's own picture, which "open" starts with, has them.
var _mip := {}
func _mipped(t: Texture2D) -> Texture2D:
	if t == null or _mip.has(t): return _mip.get(t, t)
	var im := t.get_image()
	if im.is_compressed(): im.decompress()
	if not im.has_mipmaps(): im.generate_mipmaps()
	_mip[t] = ImageTexture.create_from_image(im)
	return _mip[t]

func _mk_spot(L: Dictionary, energy: float, angle: float, size: float, shadows := true) -> SpotLight3D:
	var l := SpotLight3D.new()
	l.light_color = Color(L.color[0], L.color[1], L.color[2]).linear_to_srgb()
	l.light_energy = energy
	l.spot_angle = clamp(angle, 1.0, 89.0)
	l.spot_angle_attenuation = 0.6
	l.spot_range = 12.0
	l.spot_attenuation = 1.6
	l.light_size = size
	l.shadow_enabled = shadows
	l.shadow_blur = 1.0
	l.light_volumetric_fog_energy = 1.0
	add_child(l)
	l.global_position = b2g(L.pos)
	var d = b2g(L.dir)
	l.look_at(l.global_position + d, Vector3.UP if abs(d.y) < 0.95 else Vector3.FORWARD)
	return l

# the bulb left on over the cellar door's lobby (house4.lobby_lamp): a dim warm pool so the door and its note read
func _lamp(L: Dictionary) -> OmniLight3D:
	var l := _mk_omni(L, 1.25 * float(ARGS.get("lamp", "1.0")), 3.5, 0.06)   # 1.25: the dark plank door reads in the print (0.5 lit only its casing)
	l.shadow_enabled = true; l.omni_attenuation = 1.4; l.light_volumetric_fog_energy = 0.3
	return l

func _mk_omni(L: Dictionary, energy: float, rng: float, size := 0.02) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = Color(L.color[0], L.color[1], L.color[2]).linear_to_srgb()
	l.light_energy = energy
	l.omni_range = rng
	l.omni_attenuation = 1.6
	l.light_size = size
	l.shadow_enabled = false
	add_child(l)
	l.global_position = b2g(L.pos)
	return l

# ------------------------------------------------------------------ bounce light
# VoxelGI: the house is voxelised once (assets/gi.res, baked offline with --bake-gi); the lights stay dynamic,
# so the fresnel's flicker and the lightning bounce off the floor and the logs in real time.
# G cycles VoxelGI -> SDFGI -> none, for comparing cost and look on the player's machine.
var voxel_gi: VoxelGI
var gi_mode := 0
func _gi():
	for mi in S.env_node.find_children("*", "MeshInstance3D", true, false):
		mi.gi_mode = GeometryInstance3D.GI_MODE_STATIC
		if String(mi.name).begins_with("rain") or String(mi.name).begins_with("slitglass"): mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	for k in CHARS:
		if not S.has(k + "_node"): continue
		# 試作131 (ユーザーの PC：第1章 --gi=none で 17→58コマ/秒、--nochars で 26): a moving thing in GI_MODE_DYNAMIC is
		# drawn into the VoxelGI again every frame. The people take the bounce; they no longer give it
		for mi in S[k + "_node"].find_children("*", "MeshInstance3D", true, false): mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	voxel_gi = VoxelGI.new()
	voxel_gi.size = Vector3(3.8, 3.1, 6.4)
	voxel_gi.subdiv = VoxelGI.SUBDIV_128
	add_child(voxel_gi)
	voxel_gi.global_position = b2g([0.0, 3.45, 1.1])
	if S.has("gi_box"):
		var g0: Array = S.gi_box[0]; var g1: Array = S.gi_box[1]
		voxel_gi.size = Vector3(g1[0] - g0[0], g1[2] - g0[2], g1[1] - g0[1])
		voxel_gi.global_position = b2g([(g0[0] + g1[0]) / 2.0, (g0[1] + g1[1]) / 2.0, (g0[2] + g1[2]) / 2.0])
	if ARGS.has("bake"):
		var t := Time.get_ticks_msec()
		# 試作97: the voxels keep what glows when they are baked. 20:00 is the blackout: baked with the generator's bulbs
		# lit, the cellar and the hall were lit before Mio started it (ユーザー「発電機を回すまで地下の電球が点いていた」).
		# Its bulbs are dynamic lights, so once on they still bounce.
		if SCENE == "house" and TIME == "t20": generator(false)
		voxel_gi.bake(S.env_node, false)
		var data := voxel_gi.data
		data.energy = 1.0; data.propagation = 0.75; data.bias = 1.5; data.normal_bias = 0.0; data.interior = true; data.use_two_bounces = true
		ResourceSaver.save(data, _gi_path())
		print("GI BAKED in ", Time.get_ticks_msec() - t, " ms")
		get_tree().quit()
		return
	if ResourceLoader.exists(_gi_path()):
		_lt("gi_pre"); voxel_gi.data = load(_gi_path()); _lt("gi_load")
		print("GI DATA ", voxel_gi.data != null)
	# art-directed bounce: the haze in the house scatters the key everywhere, so the bounce is pushed above physical
	if voxel_gi.data:
		voxel_gi.data.energy = float(ARGS.get("gie", "4.0"))
		voxel_gi.data.propagation = 0.85
	env.sdfgi_energy = float(ARGS.get("gie", "4.0"))
	for k in ["fres", "blue", "sky"]:
		if lights.has(k): lights[k].light_indirect_energy = 2.0
	_lightmap()
	# 2026-11-19（全体レビュー、ユーザーが試作175 で G を回して撮った4通り）: at night VoxelGI washed the house to one blue or white
	# and SDFGI to orange; the baked bounce keeps the lamps paper and orange and the rest sunk in blue, the shapes read. The night
	# house starts on 焼き込み at every quality (G still steps through them)
	var gi_def: String = "baked" if SCENE == "house" and NIGHT_PRINT.has(TIME) else "voxel"
	_set_gi({"baked": 0, "voxel": 1, "sdfgi": 2, "none": 3}.get(ARGS.get("gi", gi_def), 1))

# modes: 0 baked bounce (Blender lightmap)  1 VoxelGI  2 SDFGI  3 none
const GI_NAMES := ["焼き込み", "VoxelGI", "SDFGI", "なし"]
var lm_mats: Array = []
func _gi_path() -> String:
	return BASE + TIME + "/gi.res" if SCENE == "house" else BASE + "gi.res"

func _lightmap():
	var lp: String = BASE + TIME + "/lightmap.exr" if SCENE == "house" else BASE + "lightmap.exr"
	if not FileAccess.file_exists(lp) and not ResourceLoader.exists(lp): return
	_lt("lm_pre"); var lm: Texture2D = load(lp); _lt("lm_load")
	var sh: Shader = load("res://shaders/lightmapped.gdshader")
	# 試作93: the house comes in pieces (export_house.split_env: by floor and a 2.5 m grid), each piece env_static*;
	# pieces that share a material share one ShaderMaterial
	var pieces: Array = S.env_node.find_children("env_static*", "MeshInstance3D", true, false)
	if pieces.is_empty(): return
	var made := {}
	for mi in pieces:
		for i in mi.mesh.get_surface_count():
			var src := mi.get_active_material(i) as StandardMaterial3D
			if made.has(src): mi.set_surface_override_material(i, made[src]); continue
			var m := ShaderMaterial.new(); m.shader = sh; made[src] = m
			if src:
				m.set_shader_parameter("use_tex", src.albedo_texture != null)
				if src.albedo_texture: m.set_shader_parameter("albedo_tex", src.albedo_texture)
				m.set_shader_parameter("albedo_color", src.albedo_color)
				m.set_shader_parameter("roughness_v", src.roughness)
				m.set_shader_parameter("metallic_v", src.metallic)
				if src.emission_enabled:
					m.set_shader_parameter("emission_color", src.emission); m.set_shader_parameter("emission_energy", src.emission_energy_multiplier)
			m.set_shader_parameter("lightmap", lm)
			mi.set_surface_override_material(i, m)
			lm_mats.append(m)

func _set_gi(m: int):
	gi_mode = m
	voxel_gi.visible = (m == 1)
	env.sdfgi_enabled = (m == 2)
	if m == 2:
		env.sdfgi_cascades = 4; env.sdfgi_min_cell_size = 0.1; env.sdfgi_use_occlusion = true; env.sdfgi_read_sky_light = false
	for mm in lm_mats: mm.set_shader_parameter("bounce", float(ARGS.get("lme", str(S.get("lme", 1.5)))) if m == 0 else 0.0)
	if lights.has("fake_bounce"): lights.fake_bounce.visible = false
	env.ambient_light_energy = 0.06 if SCENE == "dusk" else 0.02
	if SCENE == "house": env.ambient_light_energy = ST.ambe

# 第1章 夕方: low sun through the open front door, the sky in the doorway, the fresnel being aimed at her mark,
# and a white board throwing the floor's sunlight back up into Natsuki's face
func _lights_dusk(only: Array = []):
	var arr = JSON.parse_string(FileAccess.get_file_as_string("res://assets/dusk/lights.json"))
	var k: float = float(ARGS.get("dk", "1.0"))
	for L in arr:
		if not only.is_empty() and not (L.name in only): continue   # the whole house has its own sun, sky and lamps (試作97)
		match L.name:
			"sun":
				var d := DirectionalLight3D.new()
				d.light_color = Color(L.color[0], L.color[1], L.color[2]).linear_to_srgb()
				d.light_energy = 2.4 * k * DUSK_K.sun; d.shadow_enabled = true; d.light_angular_distance = 0.8; d.light_specular = 0.3
				DUSK_BASE["sun"] = 2.4 * k
				d.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; d.directional_shadow_max_distance = 14.0
				d.light_volumetric_fog_energy = 1.6
				add_child(d)
				var dir = b2g(L.dir)
				d.look_at_from_position(Vector3.ZERO, dir, Vector3.UP if abs(dir.y) < 0.95 else Vector3.FORWARD)
				lights.sun = d
			"door_sky":
				# the sky in the doorway lights the hall, not the people: Taiga stands in it and would burn to paper white
				lights.doorsky = _mk_spot(L, 1.1 * k * DUSK_K.sky, L.spread / 2.0, 0.6, false)
				lights.doorsky.light_specular = 0.15; DUSK_BASE["sky"] = 1.1 * k
			"fresnel_key":
				lights.fres_d = _mk_spot(L, 2.6 * k * DUSK_K.key, L.angle, 0.06); DUSK_BASE["key"] = 2.6 * k
				lights.fres_d.light_volumetric_fog_energy = 2.0
			"reflector_bounce":
				# 試作125 (ユーザー「明るすぎて夏希が白飛び」、123 の第1章): in the whole house the reflector's bounce lands on her white
				# sweater on top of the house's own dusk; half of it there
				var r := _mk_spot(L, 0.9 * k * float(ARGS.get("refl", "0.5" if SCENE == "house" else "1.0")), 70.0, 0.4, false); r.light_specular = 0.1; r.light_volumetric_fog_energy = 0.0
				lights.refl = r
			"taiga_fill", "taiga_rim":
				# Taiga against the sky, as the eye adapts to him (ユーザー指摘): only his layer, no shadow, no fog
				var tl := _mk_spot(L, (0.7 if L.name == "taiga_fill" else 1.2) * float(ARGS.get("tf", "1.0")), 40.0, 0.5, false)
				tl.light_cull_mask = 2; tl.light_specular = 0.2; tl.light_volumetric_fog_energy = 0.0; tl.spot_range = 4.0
				lights[L.name] = tl
			"lamp_lobby":
				lights.lamp = _lamp(L)
			"lamp_kitchen", "lamp_living", "lamp_dining":
				# the rooms' lamps, on at dusk (the rooms beyond the hall, 試作33「部屋、もう少し回れるように」)
				var kl := _mk_omni(L, (3.5 if L.name == "lamp_living" else 1.4) * float(ARGS.get("klamp", "1.0")), 5.0, 0.08)   # the living room: only the floor lamp, and the dark sofa and table need it (試作42、klamp 2.5 で読めた)
				kl.shadow_enabled = true; kl.omni_attenuation = 1.3; kl.light_volumetric_fog_energy = 0.0
				lights[L.name] = kl

func _lights():
	var arr = JSON.parse_string(FileAccess.get_file_as_string("res://assets/lights.json"))
	for L in arr:
		match L.name:
			"fresnel_key":
				lights.fres = _mk_spot(L, 9.0, L.angle, 0.06)
				lights.fres.light_volumetric_fog_energy = 3.0
				# what the pool of light throws back up: a warm, shadowless fill (baked GI in the final build)
				var b := OmniLight3D.new(); b.light_color = Color(1.0, 0.62, 0.35); b.light_energy = 0.35; b.omni_range = 3.2
				b.omni_attenuation = 1.2; b.shadow_enabled = false; b.light_volumetric_fog_energy = 0.0; b.light_specular = 0.0
				add_child(b); b.global_position = b2g([S.mark[0], S.mark[1], 0.35]) if S.has("mark") else b2g([0.35, 3.75, 0.35])
				lights.fake_bounce = b
			"blue_door":
				lights.blue = _mk_spot(L, 1.4, L.spread / 2.0, 0.2)
			"rain_sky":
				lights.sky = _mk_spot(L, 1.6, 40.0, 0.6)
			"lightning":
				lights.bolt = _mk_spot(L, 0.0, 55.0, 1.0)
				lights.bolt.light_volumetric_fog_energy = 2.0
			"rec_light":
				lights.rec = _mk_omni(L, 0.25, 0.6, 0.005)
			"nphone_light":
				pass
			"lamp_lobby":
				lights.lamp = _lamp(L)
			"kiryu_phone_light":
				pass
	_phone_lights()

# lights that travel with the held phones (23:00)
func _phone_lights():
	if not S.has("kiryu_node") or not S.has("natsuki_node"): return
	var kp := S.kiryu_node.find_child("kphone", true, false) as Node3D
	# (試作339 で確かめた：上から撮ると、光る画面はもとから本人の顔を向いている。仕上げに回す物 134 の「後ろを向いて見える」は
	# 横からの画で縁の光を見違えた物。--kpflip で裏返す形は残す)
	var kflip := kp != null and ARGS.has("kpflip") and _flip_phone(S.kiryu_node, "kphone", "kphone_scr")
	if kp:
		var l := SpotLight3D.new()
		l.light_color = Color(0.82, 0.88, 1.0); l.light_energy = 0.32; l.spot_angle = 55; l.spot_range = 0.9
		l.spot_attenuation = 1.2; l.shadow_enabled = false; l.light_volumetric_fog_energy = 0.3
		kp.add_child(l)
		l.position = Vector3(0, 0, 0)
		l.rotation_degrees = Vector3(0, 0 if kflip else 180, 0)   # the screen is the phone's +Z face (Blender -Y); a spot points down its -Z (turned over: its -Z face)
		lights.kphone = l
	var np := S.natsuki_node.find_child("nphone", true, false) as Node3D
	if np:
		var o := OmniLight3D.new()
		o.light_color = Color(0.8, 0.88, 1.0); o.light_energy = 0.5; o.omni_range = 0.7; o.shadow_enabled = false
		np.add_child(o)
		lights.nphone = o

# The phone and its screen are two bones of the rig (kphone, kphone_scr), each with its mesh on a BoneAttachment3D. Turned
# over in the hand: the meshes under the phone's attachment turn half round about the phone bone's own long axis (Y),
# and the screen's are carried round that same axis (from its bone's frame into the phone's and back, rest poses)
func _flip_phone(node: Node, body: String, scr: String) -> bool:
	var sk: Skeleton3D = node.find_children("*", "Skeleton3D", true, false)[0]
	var bk := sk.find_bone(body); var bs := sk.find_bone(scr)
	if bk < 0 or bs < 0: return false
	if sk.has_meta("phone_flipped"): return true   # (_phone_lights can run twice at 23時)
	sk.set_meta("phone_flipped", true)
	var Bk := sk.get_bone_global_rest(bk); var Bs := sk.get_bone_global_rest(bs)
	var R := Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	var Rs := Bs.affine_inverse() * Bk * R * Bk.affine_inverse() * Bs
	for ba in sk.find_children("*", "BoneAttachment3D", false, false):
		var b := ba as BoneAttachment3D
		var T := R if b.bone_name == body else (Rs if b.bone_name == scr else Transform3D())
		if b.bone_name != body and b.bone_name != scr: continue
		for c in b.get_children():
			if c is Node3D and not c is Light3D: (c as Node3D).transform = T * (c as Node3D).transform
	return true

# 段階2: the whole house at one of the six times (blender/times.py). What the time changes besides the lights: the boards
# over the windows, the generator's cord, the front door, which lampshades glow, the sky ring round the wood.
func _house_state():
	for mi in S.env_node.find_children("*", "MeshInstance3D", true, false):
		var nm := String(mi.name)
		if nm.begins_with("board_"): mi.visible = ST.boards or play == "h21"   # 試作125 (ユーザー「窓、釘が打ち付けてある状態に」): 21時 is after the boards went up; the 20:00 state hid them again after the line above
		elif nm.begins_with("gencord"): mi.visible = ST.cord
		elif nm.begins_with("crew_"): mi.visible = ST.get("crew", true)   # the crew's lanterns and candles, out from 23:00 (times.py)
		elif nm.begins_with("ext_slipok_"): mi.visible = not ST.get("slip", false)   # the shoulder the storm takes (outside.py)
		elif nm.begins_with("ext_slipfall_"): mi.visible = ST.get("slip", false)
		# 試作231（ユーザー「このなつきのテープなくす」、序章・第6章の4時半）: the crew's floor mark with Natsuki's name is 第1章's
		elif nm.begins_with("tapeX"): mi.visible = TIME != "t0430"
		# 試作277（ユーザー「テープ、「なつき」の文字なくす」、23時）: the strip with her name is off at 23時 too; the X stays
		# 2026-12-11（ユーザー、試作321 #17「バミリの「なつき」という文字を取る」、3時半）: after the crew's evening it is not seen again
		elif nm.begins_with("tapeN"): mi.visible = TIME in ["dusk", "t20"]
		# 試作281（ユーザー「延長ケーブルはいつの間に床に？」、二度目）: the cord from the cellar to the hall's fresnel read as come from
		# nowhere at 3時半; it is not laid (the fresnel still burns: its cord is not the night's story)
		elif nm.begins_with("gencord"): mi.visible = false
	var arr = JSON.parse_string(FileAccess.get_file_as_string(BASE + TIME + "/lights.json"))
	var lit := {}
	for L in arr: lit[L.name] = true
	# 試作277: the fresnel's lens glows only while its light is on (with the barn doors open it is seen)
	for mi in S.env_node.find_children("fres_lens*", "MeshInstance3D", true, false):
		for i in range((mi as MeshInstance3D).mesh.get_surface_count()):
			var lm := (mi as MeshInstance3D).get_active_material(i) as StandardMaterial3D
			if lm == null: continue
			var ld := lm.duplicate() as StandardMaterial3D
			ld.emission_enabled = lit.has("fresnel_key")
			if not ld.emission_enabled: ld.albedo_color = ld.albedo_color * Color(0.35, 0.35, 0.35, 1.0)
			(mi as MeshInstance3D).set_surface_override_material(i, ld)
	for mi in S.env_node.find_children("lampshade_*", "MeshInstance3D", true, false):
		var key := String(mi.name).substr(10).get_slice(".", 0).get_slice("_0", 0)
		if key in S.get("crew_keys", []): mi.visible = ST.get("crew", true)
		for i in range(mi.mesh.get_surface_count()):
			var m := mi.get_active_material(i) as StandardMaterial3D
			if m == null: continue
			var d := m.duplicate() as StandardMaterial3D
			if lit.has(key):
				d.emission_enabled = true; d.emission_energy_multiplier = max(d.emission_energy_multiplier, 2.0)
				# 2026-12-29: the export brings some of them in with a black emission: on, and giving nothing. The flame's and the bulb's own colour
				if d.emission.get_luminance() < 0.01: d.emission = Color(1.0, 0.55, 0.2) if key.begins_with("candle_") else Color(1.0, 0.72, 0.45)
			else:
				d.emission_enabled = false
				# 試作176 A5（ユーザー「ライトもついているみたい」、20時）: at night a dead lamp's white glass in a phone's torch read as a
				# bulb that was on (as the cellar's did before the generator: generator()). Its glass is grey when it is out
				if TIME != "dusk" and TIME != "t0430" and key.begins_with("lamp_"): d.albedo_color = d.albedo_color * Color(0.3, 0.3, 0.3, 1.0)
			if key.begins_with("lantern_") and d.emission_enabled:
				# 2026-12-29: the lit glass stood a millimetre outside the scanned shade (opaque, printed dark) and the two fought:
				# a lantern that lit the room looked out itself. The glass a little wider, and bright as what it lights
				d.emission_energy_multiplier = max(d.emission_energy_multiplier, 2.0)
				if not mi.has_meta("wide"):
					mi.set_meta("wide", true)
					var gc: Vector3 = mi.transform * mi.get_aabb().get_center()
					mi.transform = Transform3D(Basis.from_scale(Vector3(1.05, 1.0, 1.05)), Vector3(-gc.x * 0.05, 0.0, -gc.z * 0.05)) * mi.transform
			mi.set_surface_override_material(i, d)
	for mi in S.env_node.find_children("ext_sky*", "MeshInstance3D", true, false):
		if String(mi.name).ends_with("_cap"): continue
		var m := mi.get_active_material(0) as StandardMaterial3D
		if m:
			var d := m.duplicate() as StandardMaterial3D
			d.emission_energy_multiplier = ST.sky; d.emission = Color(ST.skyc[0], ST.skyc[1], ST.skyc[2])
			mi.set_surface_override_material(0, d)
			# 2026-11-29（ユーザー、試作300 #36「この●、月ってことかな？もっとリアルに」、去年の夏 21時半、真上を見上げて）: the sky's
			# ring (house4_ext.Hx_site_sky) ends at a ring 1.4 m across at its top and was never closed: looking straight up, the
			# black behind it showed as a round dark "moon". A lid of the same sky, its colour the top ring's (v = 1)
			var cap := mi.get_node_or_null("ext_sky_cap") as MeshInstance3D
			if cap == null:
				var bb: AABB = mi.global_transform * mi.get_aabb()
				cap = MeshInstance3D.new(); cap.name = "ext_sky_cap"
				var cm := CylinderMesh.new(); cm.top_radius = 9.0; cm.bottom_radius = 9.0; cm.height = 0.02; cm.radial_segments = 32; cm.rings = 1
				cap.mesh = cm; cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; cap.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
				mi.add_child(cap); cap.global_position = Vector3(bb.get_center().x, bb.end.y - 0.3, bb.get_center().z)
			var dc := d.duplicate() as StandardMaterial3D; dc.uv1_scale = Vector3.ZERO; dc.uv1_offset = Vector3(0.5, 0.01, 0.0)
			dc.cull_mode = BaseMaterial3D.CULL_DISABLED
			cap.set_surface_override_material(0, dc)
	if door_pivot: door_pivot.rotation.y = S.get("door_rot", 0.0) + deg_to_rad(ST.front); S["door_rot"] = door_pivot.rotation.y

func _lights_house():
	var arr = JSON.parse_string(FileAccess.get_file_as_string(BASE + TIME + "/lights.json"))
	for L in arr:
		var g: Dictionary = L.g
		var l: Light3D
		match String(g.get("kind", "omni")):
			"omni":
				var o := _mk_omni(L, g.e, g.get("r", 4.0), g.get("size", 0.02))
				o.shadow_enabled = g.get("sh", 0) > 0; o.omni_attenuation = g.get("att", 1.6)
				l = o
			"spot":
				l = _mk_spot(L, g.e, g.get("ang", 30.0), g.get("size", 0.1), g.get("sh", 1) > 0)
				if g.has("satt"): (l as SpotLight3D).spot_angle_attenuation = g.satt   # a soft edge (blue_door: its hard rim was an oval on the front door, レビュー 試作65)
			"sun":
				var d := DirectionalLight3D.new()
				d.light_color = Color(L.color[0], L.color[1], L.color[2]).linear_to_srgb()
				d.light_energy = g.e; d.shadow_enabled = g.get("sh", 1) > 0; d.light_angular_distance = g.get("ang", 0.8)
				# 試作125 (重さの記録：第4章・第11章が最低でも毎秒3〜4コマ): the storm's sky at night (0.08〜0.12) throws no shadow
				# anyone can see, but its four splits drew the whole wood round the house again every frame
				if L.name == "storm_sky" and not ARGS.has("skyshadow"): d.shadow_enabled = false
				d.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS; d.directional_shadow_max_distance = 22.0
				add_child(d)
				var dir = b2g(L.dir)
				d.look_at_from_position(Vector3.ZERO, dir, Vector3.UP if abs(dir.y) < 0.95 else Vector3.FORWARD)
				l = d
				if L.name == "moon": _moon_disc((dir as Vector3).normalized())
			"bolt":
				l = _mk_spot(L, 0.0, 55.0, 1.0)
				lights.bolt = l
		if l == null: continue
		l.light_volumetric_fog_energy = g.get("fog", 1.0)
		# 試作127 A4（ユーザー「場所によって明るさが違う。後者に揃えたい」、第1章 夕方）: standing in the fresnel's beam at the
		# stair's foot, its haze filled the whole frame and the hall went to paper (a step toward the door, out of it, it did
		# not). At dusk the beam is in daylight: a third of the haze (3.0 → 1.0). The check renderer draws no volumetric fog, so
		# this is seen only on a GPU (the user's machine)
		# 2026-11-17 夜（試作166、ユーザー「ここ、色が違うのがおかしい。後者に揃えたい」、同じ所の2度目）: a third was still too much; the
		# beam makes no haze of its own at dusk now (the room's fog still lies in it)
		if L.name == "fresnel_key" and TIME == "dusk": l.light_volumetric_fog_energy = float(ARGS.get("fresfog", "0.0"))
		if g.has("spec"): l.light_specular = g.spec
		# 2026-12-30（採点 版382「居間の鹿の角のまわりが黒い塊になる」）: with the crew's lanterns halved this one, low on the floor, gets a place in the shadow
		# budget from inside the living room, and the antlers' shadow stood round them, one black shape in the print. Its shadows are thinner now
		if L.name == "lantern_living": l.shadow_opacity = float(ARGS.get("livsh", "0.3"))
		if L.name == "lantern_wash": l.light_specular = 0.06   # 2026-12-29: on the bath's black partition it stood as a ball of light of its own, beside the towels
		l.set_meta("e", float(g.get("e", 0.0))); l.set_meta("flick", String(g.get("flick", "")))
		lights[L.name] = l

func _house_flicker(t: float, lt: float, p: Callable):
	var dip: float = 1.0 - 0.55 * p.call(lt, LIGHTNING_T + 0.15, 0.12) - 0.25 * p.call(lt, LIGHTNING_T + 0.4, 0.08)
	for k in lights:
		var l = lights[k]
		if not (l is Light3D) or not l.has_meta("flick"): continue
		var e: float = l.get_meta("e")
		match String(l.get_meta("flick")):
			"fres": l.light_energy = e * (1.0 + 0.03 * sin(t * 6.1) + 0.02 * sin(t * 17.3)) * dip
			"gen":
				# a bulb on the generator: it breathes with the engine, and at 20:00 the engine has only just caught
				var w: float = 0.05 if TIME == "t20" else 0.018
				l.light_energy = e * (1.0 + w * sin(t * 7.3) + w * 0.8 * sin(t * 23.1 + 1.0)) * dip
			"candle": l.light_energy = e * (1.0 + 0.08 * sin(t * 9.1) + 0.06 * sin(t * 15.7 + 2.0) + 0.04 * sin(t * 31.0))
			"batt": l.light_energy = e * (1.0 + 0.01 * sin(t * 3.0))

func _rain():
	var r := S.env_node.find_child("rain", true, false) as MeshInstance3D
	if r == null: return
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_add;
uniform float toff = 0.0;
void vertex() { VERTEX.y -= mod((TIME + toff) * 7.5, 0.9); }
void fragment() { ALBEDO = vec3(0.32, 0.4, 0.55); ALPHA = 0.6; }
"""
	var m := ShaderMaterial.new(); m.shader = sh
	r.material_override = m; S["rain_mat"] = m

# ------------------------------------------------------------------ collision (Blender plan, metres)
func _box(center_b: Array, size_b: Array):
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(size_b[0], size_b[2], size_b[1])
	cs.shape = bx
	sb.add_child(cs)
	add_child(sb)
	sb.global_position = b2g(center_b)

func _colliders():
	if S.has("boxes"):   # the v4 house: boxes measured from the built meshes (house4.colliders), props from stage.py
		for b in S.boxes:
			if b.has("times") and not (TIME in b.times): continue   # the slip's edge: only once the shoulder has gone
			if b.has("door") and SCENE == "house": continue   # 試作90: in the whole house each leaf carries its own collision and turns with it (doors.gd)
			if b.has("ramp"):
				var sb := StaticBody3D.new(); var cs := CollisionShape3D.new(); var bx := BoxShape3D.new()
				bx.size = Vector3(b.s[0], b.s[2], b.s[1]); cs.shape = bx; sb.add_child(cs); add_child(sb)
				sb.global_position = b2g(b.c); sb.rotation.x = b.rx
			else:
				_box(b.c, b.s)
		if SCENE == "house":
			# 2026-11-20（試作127「一度勝手口から外に出て…家の中に戻れなくなった」）: the back porch stair's ramp meets the deck
			# about 5 cm under its top (house4_ext.back_porch_boxes), a lip the capsule cannot climb: walking up, she stopped
			# at the top step. A short wedge from the deck's top edge onto the ramp. (Plan x 10.4..11.3, the deck's edge at y 5.9.)
			var lip := StaticBody3D.new(); var lc := CollisionShape3D.new(); var lb := BoxShape3D.new()
			# A plank a little steeper than the ramp (38.5° to its 34°): its foot in the ramp's plane at y 6.13, it passes 1 cm over
			# the deck's corner (y 5.9, height 0) and ends at y 5.88, 2.6 cm over the deck. Each edge she meets is a floor to the
			# capsule (r 0.17, floor 52°); the corner alone was a wall (test_move: the deck, n 56°), and a lip on the slope adds the slope.
			lb.size = Vector3(0.9, 0.04, 0.32); lc.shape = lb; lip.add_child(lc); add_child(lip)
			lip.rotation.x = atan2(0.6221, 0.7829)
			lip.global_position = Vector3(10.85 - 4.8, -0.0892, 5.9926 - 6.3)
		for o in S.props:
			if SCENE == "house" and _stand_gone() and absf(float(o[0]) - FRESNEL_AT[0]) < 0.05 and absf(float(o[1]) - FRESNEL_AT[1]) < 0.05: continue
			var s2 := StaticBody3D.new(); var c2 := CollisionShape3D.new(); var cy := CylinderShape3D.new()
			cy.radius = o[2]; cy.height = 2.0; c2.shape = cy; s2.add_child(c2); add_child(s2)
			s2.global_position = b2g([o[0], o[1], 1.0])
		if S.has("walk"):   # 段階2 外: the ground, the roads and the slip walk on their own meshes (outside.py WALK_MESHES)
			for mi in S.env_node.find_children("ext_*", "MeshInstance3D", true, false):
				if not mi.visible: continue
				var nm := String(mi.name)
				for w in S.walk:
					if nm == w or nm.begins_with(w + "_") or nm.begins_with(w + "."):
						mi.create_trimesh_collision(); break
		return
	var XL = -1.6; var XR = 1.6; var YB = 0.6; var YF = 6.3; var ZG = S.ZG; var YG = 4.6
	_box([0, (YB + YG) / 2.0, -0.25], [3.4, YG - YB, 0.5])                 # hall floor
	_box([0.78, (YG + YF) / 2.0, ZG - 0.25], [1.7, YF - YG, 0.5])          # genkan floor
	_box([-0.4, (YG + YF) / 2.0, 0.45], [0.8, YF - YG, 0.9])               # shoe cabinet block
	_box([-1.2, (YG + YF) / 2.0, -0.25], [0.8, YF - YG, 0.5])              # floor behind it
	# ramp down into the genkan so you can walk back up (the 18 cm step)
	var sb := StaticBody3D.new(); var cs := CollisionShape3D.new(); var bx := BoxShape3D.new()
	bx.size = Vector3(1.6, 0.04, 0.45); cs.shape = bx; sb.add_child(cs); add_child(sb)
	sb.global_position = b2g([0.78, YG + 0.2, ZG / 2.0])
	sb.rotation.x = atan2(ZG, 0.4)
	for w in [[XL - 0.15, 3.45, 1.2, 0.3, 6.2, 2.8], [XR + 0.15, 3.45, 1.2, 0.3, 6.2, 2.8], [0, YF + 0.15, 1.2, 3.6, 0.3, 2.8], [0, YB - 0.15, 1.2, 3.6, 0.3, 2.8]]:
		_box([w[0], w[1], w[2]], [w[3], w[4], w[5]])
	_box([-1.19, 2.9, 1.2], [0.82, 3.4, 2.6])                              # staircase
	var props := [[-0.32, 4.02, 0.24], [1.05, 6.1, 0.3], [-0.45, 4.35, 0.26], [1.25, 2.55, 0.32], [1.25, 3.3, 0.22], [1.42, 6.05, 0.14]]
	if SCENE == "dusk":
		props = [[0.36, 3.84, 0.24], [-0.42, 4.5, 0.22], [-0.45, 4.12, 0.26], [1.25, 2.55, 0.32], [1.25, 3.3, 0.22], [0.95, 2.75, 0.2], [0.82, 6.3, 0.3]]
	for o in props:
		var s2 := StaticBody3D.new(); var c2 := CollisionShape3D.new(); var cy := CylinderShape3D.new()
		cy.radius = o[2]; cy.height = 2.0; c2.shape = cy; s2.add_child(c2); add_child(s2)
		s2.global_position = b2g([o[0], o[1], 1.0])

func _player():
	player = preload("res://scripts/player.gd").new()
	var cs := CollisionShape3D.new(); var cap := CapsuleShape3D.new(); cap.radius = 0.17; cap.height = 1.6
	cs.shape = cap; cs.position.y = 0.8
	player.wall_min_slide_angle = 0.0
	player.floor_max_angle = deg_to_rad(52.0)   # 段階2: the stairs are ramps (42° up, 39° down to the cellar)
	player.floor_snap_length = 0.35   # walking nearly head-on into a wall or a person slides along it instead of stopping (試作33「窮屈感」)
	player.add_child(cs)
	var head := Node3D.new(); head.name = "Head"; player.add_child(head)
	var cam := Camera3D.new(); cam.name = "Camera"; cam.fov = ARGS.get("fov", 62.0); cam.near = 0.05; head.add_child(cam)
	var attr := CameraAttributesPractical.new()
	cam.attributes = attr
	add_child(player)
	player.global_position = Vector3(-0.5, 0.0, -1.35)
	player.yaw = -0.25
	if S.has("spawn"):
		player.global_position = Vector3(S.spawn[0], 0.0, -S.spawn[1])
		player.yaw = -atan2(S.look[0] - S.spawn[0], S.look[1] - S.spawn[1])
	if SCENE == "house" and SET.has("house_pos"):   # T: the next time, standing where you stood
		player.global_position = SET.house_pos[0]; player.yaw = SET.house_pos[1]; player.pitch = SET.house_pos[2]
	if ARGS.has("noclip"): player.collision_layer = 0; player.collision_mask = 0; player.fly = true
	if ARGS.has("pose"):
		var q = ARGS["pose"]
		player.global_position = Vector3(q[0], 0.0, q[1]); player.yaw = deg_to_rad(q[2]); player.pitch = deg_to_rad(q[3])
		player.auto_path = [[0.0, q[0], q[1], q[2], q[3]], [99.0, q[0], q[1], q[2], q[3]]]
	if record == "walk":
		player.auto_path = [[0.0, -0.5, -1.35, -14.0, -6.0], [CARD_TIME + 1.0, -0.5, -1.35, -14.0, -6.0],
			[CARD_TIME + 6.5, -0.15, -3.0, -10.0, -10.0], [CARD_TIME + 8.0, -0.12, -3.2, 18.0, -4.0],
			[CARD_TIME + 11.0, 0.25, -3.5, 4.0, -3.0], [CARD_TIME + 14.0, 0.35, -3.9, 0.0, 2.0]]

# ------------------------------------------------------------------ print + card
const NIGHT_PRINT := {"t20": [0.2, 1.35], "t23": [0.45, 1.8], "t02": [0.45, 1.8], "t0330": [0.45, 1.8], "t0430": [0.45, 1.8], "y21": [0.45, 1.8], "y02": [0.45, 1.8]}
func _print_layer():
	var layer := CanvasLayer.new(); layer.layer = 10; add_child(layer)
	var r := ColorRect.new(); r.set_anchors_preset(Control.PRESET_FULL_RECT); r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	riso = ShaderMaterial.new(); riso.shader = load("res://shaders/riso2.gdshader" if PRINT_V == 2 else "res://shaders/riso.gdshader")
	riso.set_shader_parameter("exposure", PRINT_EXP[SCENE] if PRINT_V == 2 else 1.0)
	# 試作94 the night print (riso2 look=1): the whole house after dark. 夕方 and the two old scenes keep the print they had
	# (ユーザー OK 2026-11-10). [dodge, dodge_max]: 20時 is the blackout, so its darks are lifted less. --look=0 shoots the old print.
	if PRINT_V == 2 and SCENE == "house" and NIGHT_PRINT.has(TIME) and float(ARGS.get("look", 1.0)) > 0.5:
		riso.set_shader_parameter("look", 1.0)
		# 試作340: 21時 has 20:00's bake but not its blackout (the lamp is on the table): dodged like the rest of the night, or the
		# five of them were black shapes for the whole of the talk
		var np: Array = NIGHT_PRINT["t23" if play == "h21" else TIME]
		riso.set_shader_parameter("dodge", np[0]); riso.set_shader_parameter("dodge_max", np[1])
	if ARGS.has("print"): print_on = ARGS["print"] > 0.5; riso.set_shader_parameter("enabled", ARGS["print"])
	r.material = riso
	layer.add_child(r)

# ------------------------------------------------------------------ settings slip
# All current settings on one slip of paper in the bottom-left corner, like the label stuck on a test print.
# It appears for a few seconds whenever a setting changes (the one just changed in orange); H keeps it up.
var note: PanelContainer
var note_label: RichTextLabel
var note_until := 0.0
var shown_start := false
const INK := "#00336b"
const ORANGE := "#e8521c"

var ht_mode := 0
var print_on := true
func _set_ht(m: int):
	ht_mode = m; riso.set_shader_parameter("mode", m)
func _set_print(on: bool):
	print_on = on; riso.set_shader_parameter("enabled", 1.0 if on else 0.0)

func _save_settings():
	SET["cam"] = player.cam_mode
	SET["ht"] = ht_mode
	SET["print"] = print_on
	SET["q"] = quality_high
	var tp := Title._prefs()
	if tp.get("q", true) != quality_high: tp["q"] = quality_high; Title._save_prefs(tp)   # the title's 設定 follows Q too

func _restore_settings():
	trees_far(TREE_FAR_HIGH)
	if SET.has("cam"): player.cam_mode = SET.cam
	if SET.has("gi"): _set_gi(SET.gi)   # only when the player chose with G (each time of night starts on its own default)
	if SET.has("ht"): _set_ht(SET.ht)
	if SET.has("print"): _set_print(SET.print)
	if SET.has("q") and not SET.q: _quality(false)

func _status(changed: String):
	_save_settings()
	if note == null:
		var layer := CanvasLayer.new(); layer.layer = 12; add_child(layer)
		note = PanelContainer.new(); layer.add_child(note)
		var sb := StyleBoxFlat.new(); sb.bg_color = Color(0.93, 0.91, 0.85)
		sb.content_margin_left = 14; sb.content_margin_right = 14; sb.content_margin_top = 6; sb.content_margin_bottom = 6
		note.add_theme_stylebox_override("panel", sb)
		note_label = RichTextLabel.new(); note_label.bbcode_enabled = true; note_label.fit_content = true
		note_label.autowrap_mode = TextServer.AUTOWRAP_OFF; note_label.scroll_active = false
		var font: Font = Type.say()   # the imported resource (load_dynamic_font fell back to a system sans on Windows)
		var u: float = get_viewport().get_visible_rect().size.y / 1080.0
		note_label.add_theme_font_override("normal_font", font); note_label.add_theme_font_size_override("normal_font_size", int(24 * u))
		note_label.add_theme_color_override("default_color", Color(0.0, 0.2, 0.42))
		note.add_child(note_label)
		note.anchor_left = 0.0; note.anchor_top = 1.0; note.anchor_bottom = 1.0
		note.offset_left = 28 * u; note.offset_bottom = -24 * u; note.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var items := [
		["scene", ("家　" + String(TIME_LABEL.get(TIME, TIME))) if SCENE == "house" else ("第一章 夕方" if SCENE == "dusk" else "第二章 夜")],
		["cam", "カメラ " + player.CAM_MODES[player.cam_mode]],
		["gi", "照り返し " + GI_NAMES[gi_mode]],
		["ht", "網点 " + ("全体" if ht_mode == 0 else "中心だけ細かく")],
		["print", "刷り " + (("二版" if PRINT_V == 2 else "初版") if print_on else "なし")],
		["exp", "刷りの明るさ %.2f" % PRINT_EXP[SCENE] if PRINT_V == 2 else "刷りの明るさ －"],
		["q", "画質 " + ("高" if quality_high else "低")]]
	if SCENE == "dusk":
		items.append(["sun", "太陽 %.2f" % DUSK_K.sun]); items.append(["sky", "戸口の空 %.2f" % DUSK_K.sky]); items.append(["key", "フレネル %.2f" % DUSK_K.key])
	var parts := []
	for it in items:
		var c: String = ORANGE if it[0] == changed else INK
		parts.append("[color=%s]%s[/color]" % [c, it[1]])
	var pin := "　　（Ｈ 固定中）" if SET.get("pin", false) else ""
	note_label.text = "　｜　".join(parts) + pin
	var plain := note_label.get_parsed_text()
	var f: Font = note_label.get_theme_font("normal_font"); var fs: int = note_label.get_theme_font_size("normal_font_size")
	note_label.custom_minimum_size = Vector2(f.get_string_size(plain, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 4, 0)
	note.reset_size()
	note.visible = true
	note_until = Time.get_ticks_msec() / 1000.0 + 3.0

# Chapter cards (2026-11-02, after the user's "タランティーノっぽく"): a chapter door is the night print's darkest ink
# laid flat, the paper showing through in the letters, centred: the chapter's number small, its name large in brackets,
# the interviewer's question under it. It cuts in and cuts out, no fade. A time card ("二十三時") is the same ground
# with one small line. The card after a scene that the interviewer asks about (door.gd) is not a chapter door but
# an exchange, set as the transcript's rows: left-aligned, the question in brackets, Mio's line under it.
const CARD_BG := Color(0.071, 0.165, 0.133)
const CARD_INK := Color(0.925, 0.90, 0.84)
const CARD_GHOST := Color(0.16, 0.43, 0.67, 0.2)   # the blue plate, a little off register
const CARD_GRAIN := """shader_type canvas_item;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() { float n = h(floor(FRAGCOORD.xy)); COLOR = vec4(vec3(step(0.5, n)), 0.09 * abs(n - 0.5) * 2.0); }
"""

# rows: [text, size at 1080p, gap after] centred, or [text, size, gap, speaker] as an exchange (centred = false)
static func make_card(parent: Node, rows: Array, font: Font, centred := true) -> ColorRect:
	var layer := CanvasLayer.new(); layer.layer = 14; parent.add_child(layer)   # over the transcript (13) and the keys (12)
	var vs: Vector2 = parent.get_viewport().get_visible_rect().size
	var u: float = vs.y / 1080.0
	var c := ColorRect.new(); c.color = CARD_BG
	c.set_anchors_preset(Control.PRESET_FULL_RECT); c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(c)
	var total := 0.0
	var small := font
	for r in rows: total += font.get_height(int(r[1] * u)) + r[2] * u
	var y: float = (vs.y - total) / 2.0
	for r in rows:
		var fs := int(r[1] * u)
		var name: bool = centred and r[1] >= Type.TITLE_FROM   # a chapter's name: lighter, no brackets, 長体 (docs/フォント設計.md)
		font = Type.title(fs) if name else small
		var h: float = small.get_height(fs)
		var x := 0.0
		if not centred:
			x = 420.0 / 1920.0 * vs.x
			# the bracket hangs into the margin (試作339: looked for in the line as shown, so an English quote hangs too)
			var shown := String(TranslationServer.translate(String(r[0])))
			if shown.begins_with("「"): x -= fs * 0.45
			elif shown.begins_with("“") or shown.begins_with("\""): x -= fs * 0.28
			if r.size() > 3 and r[3] != "":
				var sp := _card_label(String(TranslationServer.translate(String(r[3]))).replace("\u200b", ""), int(34 * u), font, CARD_INK * Color(1, 1, 1, 0.85))
				sp.position = Vector2(300.0 / 1920.0 * vs.x, y + h - font.get_height(int(34 * u)) - 6 * u)
				c.add_child(sp)
		for k in 2:
			var lb := _card_label(String(TranslationServer.translate(String(r[0]))).replace("\u200b", ""), fs, font, CARD_GHOST if k == 0 else CARD_INK)
			if centred: lb.size.x = vs.x; lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lb.position = Vector2(x, y) + (Vector2(-3, 4) * u if k == 0 else Vector2.ZERO)
			if name:
				lb.position.x += Type.TITLE_TRACK * fs * 0.5          # the tracking after the last letter is not part of the word
				lb.pivot_offset = Vector2(vs.x / 2.0, 0); lb.scale.x = Type.TITLE_SQUEEZE
			c.add_child(lb)
		y += h + r[2] * u
	var grain := ColorRect.new(); grain.set_anchors_preset(Control.PRESET_FULL_RECT); grain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new(); sh.code = CARD_GRAIN
	var gm := ShaderMaterial.new(); gm.shader = sh; grain.material = gm
	c.add_child(grain)
	var hush := CardHush.new(); hush.card = c; layer.add_child(hush)
	return c

# 試作277（ユーザー「章カードが表示されている間は音を鳴らさない」）：カードが見えているあいだ、全部の音を下げる。
# 見えなくなる（消える・薄れる・外される）と戻る。While any card is up, the master bus is down; it comes back after.
# 2026-12-25（ユーザー、試作360「この場面に入る直前、ぷつっと音が止まった」「時刻カードの表示と音が合ってない」）: the bus was muted in one
# sample, and a change of scene freed every player at once. The picture cuts to the card, the sound falls away under it
# (HUSH_OUT s), the scene changes only then, and it rises again as the card goes (HUSH_IN s). One node in the root, kept across
# the scenes, on an amplifier of its own: the player's VOLUME (the bus) is not touched
const HUSH_OUT := 0.35
const HUSH_IN := 0.7
class Hush extends Node:
	static var cards_up := 0
	var k := 1.0
	var amp: AudioEffectAmplify
	var of: Script   # main.gd (an inner class does not see the outer static COVER)
	func _ready():
		process_mode = Node.PROCESS_MODE_ALWAYS
		amp = AudioEffectAmplify.new(); AudioServer.add_bus_effect(0, amp)
		_say.call_deferred()
	func _process(dt):
		# (2026-12-29: counted afresh from the cards that stand, not from a running tally: a tally one too high is silence for good)
		var n := 0
		for c in get_tree().get_nodes_in_group("card_hush"): if (c as CardHush).up: n += 1
		cards_up = n
		var down := cards_up > 0 or (of.COVER != null and is_instance_valid(of.COVER))
		_watch(dt)
		k = move_toward(k, 0.0 if down else 1.0, minf(dt, 0.1) / (HUSH_OUT if down else HUSH_IN))
		amp.volume_db = linear_to_db(maxf(k * k, 0.0001))
	# 2026-12-29（ユーザー、版381 #2「音が鳴らない？」）: what the sound goes out by, written down (godot.log), and if the mixer has stood
	# still (the device gone or changed under it) the device is opened again
	var still := 0.0
	var tries := 0
	func _say():
		print("AUDIO driver=%s out=%s of %s rate=%d master=%.1fdB mute=%s" % [AudioServer.get_driver_name(), AudioServer.output_device, AudioServer.get_output_device_list(), int(AudioServer.get_mix_rate()), AudioServer.get_bus_volume_db(0), AudioServer.is_bus_mute(0)])
	func _watch(dt: float):
		if tries >= 3 or AudioServer.get_driver_name() == "Dummy": return
		still = still + minf(dt, 0.1) if AudioServer.get_time_since_last_mix() > 1.0 else 0.0
		if still < 2.0: return
		still = 0.0; tries += 1
		print("AUDIO stood still: opened again (%d)" % tries); _say()
		AudioServer.output_device = "Default"
class CardHush extends Node:
	var card: ColorRect
	var up := false
	func _ready(): add_to_group("card_hush")
	func _process(_dt):
		var vis := is_instance_valid(card) and card.is_visible_in_tree() and card.modulate.a > 0.5 and card.color.a > 0.5
		if vis != up: _hush(vis)
	func _hush(v: bool):
		up = v
		if "--frameclock" in OS.get_cmdline_user_args():   # (the unattended run's log: which card, up for how many frames, and what was heard under it)
			var tx := ""
			if is_instance_valid(card): for lb in card.find_children("*", "Label", true, false): tx += (lb as Label).text.replace("\u200b", "").replace("\n", " ") + " "
			print("CARD %s %d %s" % ["UP" if v else "DOWN", Engine.get_process_frames(), tx])
	func _exit_tree():
		if up: _hush(false)

# 2026-12-25（同上「時刻の表示が出てない？」）: the cards were counted on the clock from the moment the scene began to load, so the
# seconds of loading (and the first frames, each a second long) ate them: 二十時, 二十一時 and 二十三時 went by unseen on a slow start.
# A card's time runs only once the scene is drawing
const CARD_SETTLE := 5
var card_frames := 0
var card_frame_last := -1
func card_dt(dt: float) -> float:
	if Engine.get_process_frames() != card_frame_last: card_frame_last = Engine.get_process_frames(); card_frames += 1
	return 0.0 if card_frames <= CARD_SETTLE else minf(dt, 0.25)

static func _card_label(text: String, fs: int, font: Font, col: Color) -> Label:
	var lb := Label.new(); lb.text = text
	lb.add_theme_font_override("font", font); lb.add_theme_font_size_override("font_size", fs)
	lb.add_theme_color_override("font_color", col)
	return lb

var foot: Label
func _card():
	var font: Font = Type.say()
	var u: float = get_viewport().get_visible_rect().size.y / 1080.0
	var rows := [["二十三時", 52, 0]]
	if SCENE == "house": rows = [[String(TIME_LABEL.get(TIME, TIME)), 52, 0]]
	if SCENE == "dusk" or play == "ch1": rows = [["第 一 章", 46, 40], ["ルール", 150, 90], ["あの別荘には、どうして行ったんですか？", 36, 0]]
	card = make_card(self, rows, Type.card())
	# 2026-11-22（全体レビュー 1）: with no card (CARD_TIME 0: 第1章 from the car) it must not show while the first frames load.
	# It was made visible and only hidden by the first _process, ~2 s later on the house: 第1章's card came twice
	card.visible = CARD_TIME > 0.0
	# the keys: not on the card (the card is the interviewer's), but along the top once the scene has begun
	var layer := CanvasLayer.new(); layer.layer = 12; add_child(layer)
	foot = Label.new()
	foot.text = "ＷＡＳＤ 移動　マウス 視点　Ｎ 場面（夕方／夜）　Ｃ カメラのコマ　Ｇ 照り返し　１／２ 網点　Ｑ 画質　Ｐ 刷り　Ｖ 刷りの版　－／＝ 刷りの明るさ　Ｈ 設定表示の固定　Ｅｓｃ マウス解放"
	if SCENE == "house" and play == "": foot.text = "ＷＡＳＤ 歩く　マウス 見る　Ｔ 時刻　Ｎ 場面　Ｇ 照り返し　Ｐ 刷り　－／＝ 刷りの明るさ　Ｆ１２ 画面の保存　Ｅｓｃ マウス解放"
	elif door_scene: foot.text = "ＷＡＳＤ 歩く　マウス 見る　　Ｎ 場面　Ｆ１２ 画面の保存　Ｅｓｃ マウス解放"
	elif story: foot.text = "ＷＡＳＤ 歩く　マウス 見る　Ｅ（左クリック） 調べる・話す・次へ　Ｗ／Ｓ 言葉を選ぶ　Tab 絵コンテ　右クリック（押したまま） カメラをのぞく　　Ｎ 場面　Ｆ１２ 画面の保存　Ｅｓｃ マウス解放"
	foot.add_theme_font_override("font", font); foot.add_theme_font_size_override("font_size", int(18 * u))
	foot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	foot.add_theme_color_override("font_color", CARD_INK)
	Type.soft(foot, u)
	foot.anchor_left = 0.05; foot.anchor_top = 0.025; foot.anchor_right = 0.95; foot.anchor_bottom = 0.1
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not DEV:   # (2-08) only the game's own keys are named
		var keep := []
		for item in foot.text.split("　", false):
			if not String(item).split(" ")[0] in ["Ｎ", "Ｔ", "Ｇ", "Ｐ", "Ｖ", "Ｃ", "Ｑ", "Ｈ", "１／２", "－／＝"]: keep.append(item)
		foot.text = "　".join(keep)
	foot.text = String(TranslationServer.translate(foot.text)).replace("\u200b", "")
	# break only between keys (at the full-width spaces), never inside "Ｅｓｃ マウス解放"
	var fw := (0.95 - 0.05) * get_viewport().get_visible_rect().size.x
	var fl := ""; var fout := ""
	for item in foot.text.split("　", false):
		var cand: String = item if fl == "" else fl + "　" + item
		if fl != "" and font.get_string_size(cand, HORIZONTAL_ALIGNMENT_LEFT, -1, int(18 * u)).x > fw:
			fout += fl + "\n"; fl = item
		else: fl = cand
	foot.text = fout + fl
	foot.autowrap_mode = TextServer.AUTOWRAP_OFF
	layer.add_child(foot)
	foot.visible = false

# ------------------------------------------------------------------ time
var cover_frames := 0
var leaving := false   # this scene has put the cover up and is about to go
# ---------------------------------------------------------------- the kitchen's wall clock (2026-11-17 夜、ユーザー「背景の時計、時刻を正確に」)
# Its hands were the model's own, stopped; now they are drawn here and go: the scene's hour, then on in real seconds.
# A chapter sets the hour when its story moves on (clock_at). blender/lived.py leaves the model's hands out.
const CLOCK_OF_PLAY := {"ch0": [5, 0], "ch1": [17, 30], "h21": [21, 0], "door": [23, 0], "ch3": [0, 0], "ch4": [3, 30], "ch5": [4, 0], "ch8": [2, 0], "ch11": [3, 30], "ch7": [17, 40], "ch7n": [21, 30], "ch7b": [1, 50]}
const CLOCK_OF_TIME := {"dusk": [17, 30], "t20": [20, 0], "t23": [23, 0], "t02": [2, 0], "t0330": [3, 30], "t0430": [4, 30], "y21": [21, 30], "y02": [2, 0]}
var clock_sec := -1.0
var clock_hands := []      # [hour, minute, second] pivots
func clock_at(h: int, m: int):
	clock_sec = float(h * 3600 + m * 60)

func _clock_tick(dt: float):
	if SCENE != "house" or not S.has("env_node"): return
	if clock_hands.is_empty():
		# 試作282（ユーザー「時計、針が時刻をさしているたほうがいい」）: the house is one joined object (no lived_clock node), so these
		# numbers are used, and the hands stood at the clock's back (6.08), behind its face. The model (assets/phm/wall_clock): set
		# at plan x 6.0 + W + .001 = 6.082, its face .025 m out, its own hands at .028-.031; ours from .027 out
		var c := Vector3(6.082 + 0.023 - 4.8, 1.95, 5.3 - 6.3); var r := 0.15
		var face := Vector3(1, 0, 0)
		for mi in S.env_node.find_children("lived_clock*", "MeshInstance3D", true, false):
			var bb: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
			c = Vector3(bb.end.x + 0.004, bb.get_center().y, bb.get_center().z); r = minf(bb.size.y, bb.size.z) * 0.5
			break
		var mat := StandardMaterial3D.new(); mat.albedo_color = Color(0.05, 0.05, 0.05); mat.roughness = 0.6
		var red := StandardMaterial3D.new(); red.albedo_color = Color(0.55, 0.06, 0.04); red.roughness = 0.6
		for spec in [[0.52, 0.018, mat, 0.004], [0.78, 0.012, mat, 0.008], [0.86, 0.005, red, 0.012]]:
			var piv := Node3D.new(); add_child(piv)
			piv.global_position = c + face * float(spec[3])
			var mi := MeshInstance3D.new(); var bm := BoxMesh.new()
			var L: float = r * float(spec[0])
			bm.size = Vector3(0.003, L * 1.18, float(spec[1])); mi.mesh = bm; mi.material_override = spec[2]
			mi.position = Vector3(0, L * 0.5 - L * 0.18 + L * 0.09, 0)   # a short tail past the middle
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			piv.add_child(mi); clock_hands.append(piv)
		if clock_sec < 0.0:
			var hm: Array = CLOCK_OF_PLAY.get(play, CLOCK_OF_TIME.get(TIME, [12, 0]))
			clock_at(int(hm[0]), int(hm[1]))
	clock_sec += dt
	var sec := fposmod(clock_sec, 43200.0)
	var ang := [sec / 43200.0 * TAU, fposmod(sec, 3600.0) / 3600.0 * TAU, floorf(fposmod(sec, 60.0)) / 60.0 * TAU]
	for i in 3:
		# on the west wall, facing east: seen from the room, clockwise is from +y (up) toward -z (plan south... the viewer's right)
		(clock_hands[i] as Node3D).rotation = Vector3(-ang[i], 0.0, 0.0)

# 2026-11-17 夜（ユーザー「変わらず、人が白飛びしすぎ」、20時・23時）: the night's lamps and lanterns are near the people and
# their light colours are warm whites; the white tops (Mio, Natsuki, Makoto) and the faces went to paper. At night the people's
# own colours are taken down (the house's are lightmapped and were not white). --ptone=<k> for check stills.
const PEOPLE_TONE := {"t20": 0.62, "t23": 0.62, "t02": 0.62, "t0330": 0.7, "t0430": 0.75, "y21": 0.8, "y02": 0.62}
var people_toned := {}
func _people_tone_tick():
	if SCENE != "house" or not PEOPLE_TONE.has(TIME): return
	var k := float(ARGS.get("ptone", PEOPLE_TONE[TIME]))
	for who in ["mio", "natsuki", "makoto", "taiga", "kiryu"]:
		if people_toned.has(who) or not S.has(who + "_node") or not is_instance_valid(S[who + "_node"]): continue
		people_toned[who] = true
		for mi in (S[who + "_node"] as Node).find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			if m.mesh == null: continue
			for si in m.mesh.get_surface_count():
				var src: Material = m.get_surface_override_material(si)
				if src == null: src = m.mesh.surface_get_material(si)
				if not (src is BaseMaterial3D): continue
				var dm: BaseMaterial3D = (src as BaseMaterial3D).duplicate()
				var c := dm.albedo_color
				dm.albedo_color = Color(c.r * k, c.g * k, c.b * k, c.a)
				m.set_surface_override_material(si, dm)

# 2026-11-29（ユーザー「去年の夏の空、リアルな月を見せたい」）: the moon itself, where its light comes from (times.moon: high in the
# south-west over the drive). The user's photograph of the full moon (public domain, props/moon.png: cut round, its maria a
# little darker so they survive the print), kept on the sky at a fixed distance from the eye so it does not swim as one walks.
# About 4° across (the real moon is 0.5°: in the frame that is a dot, a film's moon is this size). Without the photograph, no moon
var moon_disc: MeshInstance3D
var moon_dir := Vector3.ZERO
func _moon_disc(dir: Vector3):
	if not ResourceLoader.exists("res://props/moon.png") or is_instance_valid(moon_disc): return
	moon_dir = dir
	moon_disc = MeshInstance3D.new(); moon_disc.name = "moon_disc"
	var q := QuadMesh.new(); q.size = Vector2(1.6, 1.6); moon_disc.mesh = q   # 写真の月は 0.5°。画の中で月と読めるよう、映画の月の大きさ（約4°）
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = load("res://props/moon.png"); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA   # 加算だと刷りで白く飛び、海（暗い所）が消えた
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; m.disable_fog = true; m.no_depth_test = false
	m.albedo_color = Color(float(ARGS.get("moonk", "0.7")), float(ARGS.get("moonk", "0.7")), float(ARGS.get("moonk", "0.7")))
	moon_disc.material_override = m; moon_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	moon_disc.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(moon_disc)

func _moon_tick():
	if not is_instance_valid(moon_disc): return
	var cam := get_viewport().get_camera_3d()
	if cam: moon_disc.global_position = cam.global_position - moon_dir * 24.0

var pause_at := -2.0   # check runs: --pauseat=<s> stops the game that many seconds into the scene (pause.gd)
func _process(dt):
	if pause_at == -2.0:
		pause_at = -1.0
		for a in OS.get_cmdline_user_args(): if a.begins_with("--pauseat="): pause_at = float(a.substr(10))
	if pause_at > 0.0 and (Engine.get_process_frames() - f0) / 24.0 > pause_at: pause_at = -1.0; Pause.toggle(self)
	_clock_tick(dt)
	_moon_tick()
	_people_tone_tick()
	if Engine.get_process_frames() - f0 < 4: _lt("frame%d" % (Engine.get_process_frames() - f0))
	if ARGS.has("ltnext") and LT_DONE and Time.get_ticks_msec() / 1000.0 - t0 > 6.0: print("LT quit"); get_tree().quit(); return
	if ARGS.has("ltnext") and not LT_DONE and Time.get_ticks_msec() / 1000.0 - t0 > 14.0:   # (the check only: --ltnext=<chapter>, a switch 14 s in, timed with --loadtime)
		LT_DONE = true; print("LT switch to ", ARGS.ltnext); to_chapter(String(ARGS.ltnext)); return
	if COVER and not leaving:   # _cover(): off once this scene has drawn twice (its card is up by then)
		# (not while the scene that put it up is still here: 試作360, the car's scene had counted its own cover out already and
		# took 第一章's card down one frame after it was put over the title, which then stood there until the house had loaded)
		cover_frames += 1
		if cover_frames > 2:
			if is_instance_valid(COVER): COVER.queue_free()
			COVER = null
	var t: float = Time.get_ticks_msec() / 1000.0 - t0
	for a in OS.get_cmdline_user_args():   # check stills: --putme=x,z,yaw,pitch holds Mio there (the F12 name's numbers)
		if a.begins_with("--whereis=") and t > 1.0 and not ARGS.has("whereis_done"):   # 確認用：名前に含む mesh の位置（Godot の座標）
			ARGS["whereis_done"] = true
			for mi in find_children("*", "MeshInstance3D", true, false):
				for k in a.substr(10).split(","):
					if String(mi.name).contains(k):
						var bb: AABB = mi.global_transform * mi.get_aabb()
						print("WHEREIS %s %s c=%s" % [k, mi.name, bb.get_center()])
		if a.begins_with("--putme=") and player:
			var v := a.substr(8).split(",")
			player.global_position = Vector3(float(v[0]), float(v[4]) if v.size() > 4 else player.global_position.y, float(v[1])); player.velocity = Vector3.ZERO
			player.yaw = deg_to_rad(float(v[2])); player.pitch = deg_to_rad(float(v[3]))
		if a.begins_with("--putseq=") and player and t > 2.0:   # (check stills: several such places in one run, 3 s each, stood on the ground there)
			var ps := a.substr(9).split("/"); var v := ps[mini(int((t - 2.0) / 3.0), ps.size() - 1)].split(",")
			var rq := PhysicsRayQueryParameters3D.create(Vector3(float(v[0]), 8.0, float(v[1])), Vector3(float(v[0]), -60.0, float(v[1]))); rq.exclude = [player.get_rid()]
			var rh := get_world_3d().direct_space_state.intersect_ray(rq)
			player.global_position = Vector3(float(v[0]), float(rh.position.y) + 0.02 if not rh.is_empty() else 0.0, float(v[1])); player.velocity = Vector3.ZERO
			player.yaw = deg_to_rad(float(v[2])); player.pitch = deg_to_rad(float(v[3]))
	_shadow_budget(dt)
	card_dt(dt)
	if card_frames <= CARD_SETTLE and CARD_TIME > 0.0 and record == "": t0 = Time.get_ticks_msec() / 1000.0; t = 0.0   # (the time card's clock starts when the scene draws)
	# a movie, or an unattended run without a screen (--frameclock, godot --headless --fixed-fps 24): the clock is the frames,
	# counted from this scene's start (the playthrough goes from scene to scene)
	if Engine.get_write_movie_path() != "" or ARGS.has("frameclock"): t = float(Engine.get_process_frames() - f0) / float(ARGS.get("mfps", 24.0))
	if ARGS.has("shots"):
		t = _shot_tick()
		if t < 0.0: return
	if SCENE == "house" and S.has("walk"): _outside_fog(dt)
	if not walkers.is_empty(): _walk_tick(dt)
	if not torches.is_empty(): _aim_torches()
	if ARGS.has("at"): t += float(ARGS.at)   # check stills: start the clock at this loop time, so a moment can be shot in seconds
	_update_faces(t, fmod(max(t - CARD_TIME, 0.0), LOOP))
	card.visible = t < CARD_TIME
	if foot:
		# 2026-12-23（ユーザー「操作の帯が出てる」）: on the first two chapters only; later ones start with it off (Esc has the list)
		foot.visible = t >= CARD_TIME and t < CARD_TIME + 12.0 and record == "" and not title_on and (play in ["", "ch0", "ch1"] or foot.has_meta("say"))
		foot.modulate.a = clamp((CARD_TIME + 12.0 - t) / 2.0, 0.0, 1.0)
	player.input_enabled = t > CARD_TIME - 0.4
	var lt: float = fmod(max(t - CARD_TIME, 0.0), LOOP)
	if t < CARD_TIME:
		for ap in anims: ap.seek(0.0, true)
	if ARGS.has("chklight") and float(ARGS.chklight) > 0.0 and not S.has("chklight"):
		var cl := OmniLight3D.new(); cl.light_energy = float(ARGS.chklight); cl.omni_range = 2.5; cl.shadow_enabled = false
		player.get_node("Head").add_child(cl); S["chklight"] = true
	if ARGS.has("at") and not S.has("at_seeked"):
		S["at_seeked"] = true
		for ap in anims: ap.seek(lt, true)
	# lightning once per loop, and the fresnel's generator hiccups with it
	var p = func(x, c, w): return exp(-pow((x - c) / w, 2.0))
	var bolt: float = p.call(lt, LIGHTNING_T, 0.035) + 0.6 * p.call(lt, LIGHTNING_T + 0.12, 0.03) + 0.25 * p.call(lt, LIGHTNING_T + 0.3, 0.05)
	if lights.has("bolt"): lights.bolt.light_energy = 22.0 * bolt
	if note and note.visible and not SET.get("pin", false) and Time.get_ticks_msec() / 1000.0 > note_until: note.visible = false
	if not shown_start and t > CARD_TIME:
		shown_start = true
		# 2026-12-22（レビュー「去年の夏の二時、設定の帯が出る」）: the settings' line came up by itself for 3 s at the head of every scene of
		# the game (ch0.gd alone hid it). In play it comes only when a key changes something
		if (record == "" and play == "" and not story and not door_scene) or ARGS.has("status"): _status("scene" if SET.has("cam") else "")
	# each knock moves the whole door a few millimetres in its frame (there is no sound yet, so it has to be seen)
	# 試作334: not while a scene swings the front door by hand (story.gd _front_open_by): this held it at door_rot under the
	# tween every frame, and when the tween ended it snapped shut in one frame (22時, 夏希 going out)
	if door_pivot and S.has("knocks") and not has_meta("door_by_hand"):
		var j := 0.0
		for k in S.knocks:
			var dtk: float = lt - float(k)
			if dtk > 0.0 and dtk < 0.6: j += exp(-dtk / 0.07) * sin(dtk * 95.0)
		door_pivot.position = S.door_rest + Vector3(0.0, 0.0, 0.012 * j)
		door_pivot.rotation.y = S.door_rot + 0.006 * j
		# her palm on the slit glass cuts the light coming in with every blow
		if lights.has("blue"): lights.blue.light_energy = 1.4 * (1.0 - 0.45 * clamp(abs(j), 0.0, 1.0))
	if SCENE == "house": _house_flicker(t, lt, p)
	if lights.has("fres"):
		var dip: float = 1.0 - 0.55 * p.call(lt, LIGHTNING_T + 0.15, 0.12) - 0.25 * p.call(lt, LIGHTNING_T + 0.4, 0.08)
		lights.fres.light_energy = 9.0 * (1.0 + 0.03 * sin(t * 6.1) + 0.02 * sin(t * 17.3)) * dip
	if ARGS.has("shots"): pass
	elif ARGS.has("poses"):
		var hold: float = float(ARGS.get("hold", "1.5"))
		var idx := int((t - float(ARGS.get("at", "0"))) / hold)
		if idx >= ARGS["poses"].size(): get_tree().quit()
		elif idx != S.get("pose_idx", -1):
			S["pose_idx"] = idx
			var q = ARGS["poses"][idx]
			player.global_position = Vector3(q[0], 0.0, q[1]); player.yaw = deg_to_rad(q[2]); player.pitch = deg_to_rad(q[3])
			if q.size() > 4: player.eye_height = q[4]; (player.get_node("Head") as Node3D).position.y = q[4]
			player.auto_path = [[0.0, q[0], q[1], q[2], q[3]], [99.0, q[0], q[1], q[2], q[3]]]; player.auto_t = 0.0
	elif record != "" and t > CARD_TIME + 15.0: get_tree().quit()

# Several check stills from one start of the game (the start is most of the time of a still). Each shot gets the frames a
# fresh run would have had: the same clock (frames counted from its own start), the print's and the rain's shader time
# moved back by the frames before it, the anims seeked again, a new player body (made on the last, unused frame of the
# shot before, so the physics before the pose is a fresh run's) and the fog's temporal history dropped (fog off on that
# same unused frame). Returns the clock, or -1 when done.
func _minicam_dbg():
	# where story.gd sets the little camera down at the start (on the shoe cupboard); the old one (boxes) 13 cm to its right (both on the apple box)
	var at := b2g([-0.55, 3.92, 0.272])
	var ps: PackedScene = load("res://props/minicam.glb")
	if ps:
		var m3: Node3D = ps.instantiate(); add_child(m3); m3.global_position = at + Vector3(0, 0.025, 0); m3.rotation.y = 0.6
	var sil := StandardMaterial3D.new(); sil.albedo_color = Color(0.62, 0.62, 0.6); sil.roughness = 0.35; sil.metallic = 0.5
	var blk := StandardMaterial3D.new(); blk.albedo_color = Color(0.08, 0.08, 0.09); blk.roughness = 0.5
	var old := Node3D.new(); add_child(old); old.global_position = at + Vector3(0.13, 0, 0.0); old.rotation.y = 0.6
	for q in [[Vector3(0.055, 0.065, 0.115), Vector3.ZERO, sil], [Vector3(0.006, 0.05, 0.068), Vector3(-0.031, 0.002, -0.006), sil], [Vector3(0.03, 0.04, 0.03), Vector3(0, -0.052, 0), blk]]:
		var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = q[0]; mi.mesh = bm; mi.position = q[1]; mi.material_override = q[2]; old.add_child(mi)
	var cy := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.021; cm.bottom_radius = 0.023; cm.height = 0.035; cy.mesh = cm
	cy.material_override = blk; cy.position = Vector3(0, 0.004, -0.072); cy.rotation = Vector3(PI / 2, 0, 0); old.add_child(cy)

func _camcorder_lcd():
	# the crew's camcorder (blender/camcorder.py): its flip-out screen shows ● REC and the tape running. In the world,
	# small (7 cm), read only up close. The counter starts where the night has got to (LP, a 90-minute tape)
	var found := find_children("lcd*", "MeshInstance3D", true, false)
	if found.is_empty(): return
	var mi: MeshInstance3D = found[0]
	var arr = mi.mesh.surface_get_arrays(0)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var gt := mi.global_transform
	var a := gt * vs[0]; var b := gt * vs[1]; var c := gt * vs[2]
	var n := (b - a).cross(c - a).normalized()
	var ctr := Vector3.ZERO
	for v in vs: ctr += gt * v
	ctr /= vs.size()
	# the screen's own normal (it faces back, to the one filming: the side away from the body was wrong once it did)
	var nrm: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	if nrm.size() > 0 and n.dot(gt.basis * nrm[0]) < 0: n = -n
	var up := Vector3.UP - n * n.dot(Vector3.UP); up = up.normalized()
	# 2026-11-28（ユーザー試作298 #23時「カメラのモニター内の要素がはみ出る」）: the mean of the vertices is not the screen's middle
	# (more of them on one side), and the counter ran off its right edge onto the body. The middle of the screen's own box in its
	# plane, and the type sized to fit 80% of its width
	var rt := up.cross(n)
	var lo := Vector2(INF, INF); var hi := Vector2(-INF, -INF)
	for v in vs:
		var w: Vector3 = gt * v - ctr
		lo = Vector2(minf(lo.x, w.dot(rt)), minf(lo.y, w.dot(up))); hi = Vector2(maxf(hi.x, w.dot(rt)), maxf(hi.y, w.dot(up)))
	ctr += rt * (lo.x + hi.x) * 0.5 + up * (lo.y + hi.y) * 0.5
	var scr_w := hi.x - lo.x; var scr_h := hi.y - lo.y
	var lab := Label3D.new()
	lab.font = Type.cam(); lab.pixel_size = 0.000125; lab.font_size = 48; lab.outline_size = 0   # the camera's own type (DotGothic16 at three times its grid)
	lab.modulate = Color(0.92, 0.92, 0.88); lab.shaded = false; lab.double_sided = false
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	add_child(lab)
	var tw_px: float = Type.cam().get_string_size("● REC  0:00:00", HORIZONTAL_ALIGNMENT_LEFT, -1, 48).x
	if tw_px > 0.0 and scr_w > 0.01: lab.pixel_size = minf(0.000125, scr_w * 0.8 / tw_px)
	# 試作310 の感想 #21（ユーザー「カメラ画面のREC表記がモニターからはみ出してる」）: a left-aligned Label3D starts its line at
	# its origin (the screen's middle), so the counter ran off the right edge. Its line's middle on the screen's middle
	lab.offset = Vector2(-tw_px * 0.5, 0.0)
	lab.global_transform = Transform3D(Basis(rt, up, n), ctr + n * 0.0015 + up * minf(0.016, scr_h * 0.3))
	_lcd_picture(mi, ctr, rt, up, n, scr_w, scr_h)
	var base: float = {"night": 2465.0, "dusk": 252.0}.get(SCENE, 0.0)
	if SCENE == "house": base = {"dusk": 252.0, "t20": 1000.0, "t23": 2465.0, "t02": 3757.0, "t0330": 4438.0, "t0430": 4880.0}.get(TIME, 0.0)
	var t := [base]
	get_tree().process_frame.connect(func():
		t[0] += get_process_delta_time()
		var s := int(t[0])
		var dot: String = "●" if fmod(t[0], 1.0) < 0.6 else "  "
		lab.text = "%s REC  %d:%02d:%02d" % [dot, s / 3600, (s / 60) % 60, s % 60])

# 2026-12-11（ユーザー、試作321 #12「ここのカメラモニター、桐生が写ってないと変じゃないかな」）: the flip-out screen was black
# under its ● REC. It shows what the camera sees: a small camera at its lens (the screen faces back to the one filming, the
# lens the other way), drawn into a small picture only while she is within 3 m of it. Both ride the screen's mesh, so they go
# where the camera is carried (--nolcdpic: black, as it was)
func _lcd_picture(mi: MeshInstance3D, ctr: Vector3, rt: Vector3, up: Vector3, n: Vector3, scr_w: float, scr_h: float):
	if ARGS.has("nolcdpic") or scr_w < 0.01 or scr_h < 0.01: return
	var sv := SubViewport.new(); sv.size = Vector2i(200, int(200.0 * scr_h / scr_w)); sv.render_target_update_mode = SubViewport.UPDATE_DISABLED
	sv.msaa_3d = Viewport.MSAA_DISABLED; sv.positional_shadow_atlas_size = 0
	add_child(sv)
	var cam := Camera3D.new(); cam.fov = 42.0; cam.near = 0.05; cam.far = 40.0; sv.add_child(cam)
	var q := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(scr_w * 0.94, scr_h * 0.94); q.mesh = qm
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_texture = sv.get_texture()
	m.albedo_color = Color(0.85, 0.88, 0.92); q.material_override = m; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	q.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	mi.add_child(q); q.global_transform = Transform3D(Basis(rt, up, n), ctr + n * 0.0008)
	var lens := Node3D.new(); mi.add_child(lens)
	lens.global_transform = Transform3D(Basis(rt, up, n), ctr - n * 0.16 + up * 0.01)   # looking out of the front (-n), level with the screen
	get_tree().process_frame.connect(func():
		if not is_instance_valid(q) or not is_instance_valid(player): return
		var near: bool = q.is_visible_in_tree() and q.global_position.distance_to(player.global_position + Vector3(0, 1.4, 0)) < 3.0
		sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS if near else SubViewport.UPDATE_DISABLED
		if near: cam.global_transform = lens.global_transform)

func _wear():
	# 段階2 室内の質感（試作57）: years of use, as Decals placed from the plan (blender/wear.py): grime along the skirting,
	# hands on the door jambs, the floor worn through the doorways, damp streaks under the windows, old leaks on the
	# ceilings. Images from blender/wear_tex.py. Nothing re-baked: the lightmaps and the pack stay as they were
	if ARGS.has("nowear") or not S.has("wear"): return
	var tex := {}
	for d in S.wear:
		var k: String = d.k
		# 2026-11-28（試作298の感想10「床、変な汚れに見える」、二階）: the worn path through a doorway is wood worn pale on the
		# boards downstairs; on the upstairs carpet the same image read as a dark spill. Not on the upper floor
		if k == "floor" and float(d.c[2]) > 2.0 and not ARGS.has("wearup"): continue
		if k.begins_with("crew_") and (String(TIME).begins_with("y") or play.begins_with("ch7")): continue   # 2026-12-25 撮影隊の跡（ユーザー「OK」）: this year's crew put them up, not last summer's
		if not tex.has(k): tex[k] = load("res://assets/wear/%s.png" % k)
		var dc := Decal.new()
		dc.texture_albedo = tex[k]
		dc.size = Vector3(d.s[0], d.s[2], d.s[1])   # x along the image's width, y the projection's depth, z its height
		dc.normal_fade = 0.4                         # not smeared down the sides of casings and stools
		var n := b2g(d.n).normalized(); var u := b2g(d.u).normalized()
		var z: Vector3
		if absf(n.y) > 0.9: z = n.cross(u).normalized()   # floor or ceiling: the image's height across the opening
		else: z = Vector3(0, -1, 0)                       # a wall: the image's top up
		var x := n.cross(z).normalized()
		dc.transform = Transform3D(Basis(x, n, z), b2g(d.c))
		if ARGS.has("weardbg"): dc.modulate = Color(1, 0, 0); dc.texture_emission = tex[k]; dc.emission_energy = 40.0
		add_child(dc)
	print("WEAR ", S.wear.size())

func _window_glass():
	# 段階2 室内の質感: the panes were opaque grey (glTF's transmission comes in as a solid surface), so every window read
	# as a blank card (and printed as paper). Now old, faintly dirty clear glass: the sugi and the sky outside show through
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.08; m.metallic_specular = 0.6
	# 2026-11-27（ユーザー「窓の白い光なんだろう？光源がわからない」, 試作295 夕方の居間）: a lamp in the room made a hard white
	# spot on each pane (its highlight in the glass), away from the lamp and reading as a light outside. The glass keeps its
	# reflections of the room and the sky, but no hard highlight from the lamps
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	# years of dust and dried rain on the outside: streaks running down, thicker toward the sill (a noise stretched
	# tall, through a ramp from clear to grey film)
	var nz := FastNoiseLite.new(); nz.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH; nz.frequency = 0.03; nz.fractal_octaves = 4; nz.seed = 7
	var tex := NoiseTexture2D.new(); tex.width = 256; tex.height = 256; tex.seamless = true; tex.noise = nz
	var g := Gradient.new()
	g.set_color(0, Color(0.55, 0.58, 0.57, 0.04)); g.set_color(1, Color(0.62, 0.6, 0.55, float(ARGS.get("glassd", 0.38))))
	g.add_point(0.55, Color(0.56, 0.58, 0.56, 0.1))
	tex.color_ramp = g
	m.albedo_texture = tex; m.albedo_color = Color(1, 1, 1, 1)
	m.uv1_scale = Vector3(3.0, 0.6, 1.0)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	for mi in S.env_node.find_children("winglass*", "MeshInstance3D", true, false):
		mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _outside_fog(dt: float):
	# no haze in the house; out of it, distance fades the woods (eased over a few metres from the walls)
	var h0: Array = S.gi_box[0]; var h1: Array = S.gi_box[1]
	var p: Vector3 = player.global_position
	var bx: float = p.x; var by: float = -p.z
	var dx: float = max(max(h0[0] - bx, bx - h1[0]), 0.0); var dy: float = max(max(h0[1] - by, by - h1[1]), 0.0)
	var k: float = clamp(sqrt(dx * dx + dy * dy) / 4.0, 0.0, 1.0)
	env.fog_density = float(ARGS.get("fogd", 0.006)) * k

func _shot_tick() -> float:
	var per: int = ARGS.get("shotframes", 12)
	var F: int = Engine.get_process_frames()
	if not S.has("shot_f0"):
		S["shot_f0"] = F; print("SHOTS ", ARGS["shots"].size())   # close.py looks for this: an older pck ignores --shots
	var idx: int = (F - int(S.shot_f0)) / per
	if idx >= ARGS["shots"].size():
		get_tree().quit(); return -1.0
	var k: int = F - idx * per   # the frame count a fresh run of this shot would have (its start frames included)
	if idx != S.get("shot_idx", -1):
		S["shot_idx"] = idx
		var q = ARGS["shots"][idx]
		ARGS["at"] = str(q[5]); S.erase("at_seeked")
		player.global_position = Vector3(q[0], q[6] if q.size() > 6 else 0.0, q[1]); player.yaw = deg_to_rad(q[2]); player.pitch = deg_to_rad(q[3])   # q[6]: where the body stands (outside, on the slope)
		player.eye_height = q[4]; (player.get_node("Head") as Node3D).position.y = q[4]
		player.auto_path = [[0.0, q[0], q[1], q[2], q[3]], [99.0, q[0], q[1], q[2], q[3]]]; player.auto_t = 0.0
		var off: float = -float(idx * per) / 24.0
		if riso: riso.set_shader_parameter("time_offset", off)
		if S.has("rain_mat"): S.rain_mat.set_shader_parameter("toff", off)
		if S.has("shot_fog"): env.volumetric_fog_enabled = S.shot_fog
	if not S.has("shot_fog"): S["shot_fog"] = env.volumetric_fog_enabled
	if F - int(S.shot_f0) - idx * per == 9: S["shot_p9"] = player.global_position
	if F - int(S.shot_f0) - idx * per == 10:   # the frame close.py keeps: is the camera (the player) still moving?
		var p: Vector3 = player.global_position
		var m: float = (p - S.shot_p9).length()
		print("SHOTPOS ", idx, " ", p.x, " ", p.y, " ", p.z, " ", 1 if player.is_on_floor() else 0, " ", m)
	if F - int(S.shot_f0) - idx * per == per - 1 and idx + 1 < ARGS["shots"].size():
		# a new body at the spawn point, so the next shot's physics starts as a fresh run's does (the camera is the
		# player: where walls push it and how it falls back depends on the body's state)
		var cam_mode = player.cam_mode
		remove_child(player); player.free(); _player(); player.cam_mode = cam_mode; S.erase("chklight")
		if not ARGS.has("shotkeepfog"): env.volumetric_fog_enabled = false
	return float(k) / 24.0


# 試作127（ユーザー「開発段階では●●章から始める的な機能もつけたい」）: F5 opens a list of the chapters; a number key starts that
# one from its card (the same way playing reaches it). Esc or F5 again closes it. The list: CHAPTERS
static var DEV_STATE := ""   # story.gd _state() to jump to once the chapter is up (第2章 = 第1章's "card2")
const CHAPTERS := [["序章　夜明け（5時）", "ch0", ""], ["第1章　行きの車", "ch1car", ""], ["第1章　夕方", "ch1", ""], ["第2章　20時（停電から）", "ch1", "card2"],
	["第2章　21時・22時", "h21", ""], ["第2章　23時の扉", "door", ""], ["第3章　零時〜2時", "ch3", ""],
	["第4章　3時半", "ch4", ""], ["第5章　地下（4時）", "ch5", ""], ["第6章　片づけ（4時20分）", "ch6", ""], ["証言 一", "i1", ""], ["第7章　監督（2時）", "ch8", ""], ["証言 二", "i2", ""],
	["第8章　去年の夏", "ch7", ""], ["証言 三", "i3", ""], ["第9章　再生", "ch11", ""]]   # 後半の並び：scripts/order.gd
const CHAPTER_KEYS := "1234567890ABCDEF"
static var CH3_AT := ""        # ch3.gd: the part of 第3章 to begin at (the index's 2時半の扉)
var chap_menu: CanvasLayer = null
func _input(e):
	if not (e is InputEventKey and e.pressed and not e.echo): return
	if DATA_MISSING != "":
		if e.keycode == KEY_ESCAPE: get_tree().quit()
		return
	if e.keycode == KEY_F5 and DEV and not Chapters.build():   # (the judges' build: chapters.gd)
		get_viewport().set_input_as_handled()
		if chap_menu: chap_menu.queue_free(); chap_menu = null; return
		chap_menu = CanvasLayer.new(); chap_menu.layer = 120; add_child(chap_menu)
		var bg := ColorRect.new(); bg.color = Color(0.06, 0.07, 0.07, 0.86); bg.set_anchors_preset(Control.PRESET_FULL_RECT); chap_menu.add_child(bg)
		var lb := Label.new(); lb.add_theme_font_override("font", Type.say()); lb.add_theme_font_size_override("font_size", 26)
		var t := "章を選んで始める（開発用）　数字キーで選ぶ／F5・Esc で閉じる\n\n"
		for i in CHAPTERS.size(): t += "%s　%s\n" % [CHAPTER_KEYS[i], CHAPTERS[i][0]]
		lb.text = t; lb.position = Vector2(80, 70); chap_menu.add_child(lb)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return
	if chap_menu == null: return
	get_viewport().set_input_as_handled()
	if e.keycode == KEY_ESCAPE: chap_menu.queue_free(); chap_menu = null; return
	var n: int = CHAPTER_KEYS.find(OS.get_keycode_string(e.keycode))
	if n < 0 or n >= CHAPTERS.size(): return
	var c: Array = CHAPTERS[n]
	DEV_STATE = c[2]
	if c[1] == "door": to_night(true)
	elif c[1] in Order.LATE_ORDER and c[1] != "ch6": Order.start(self, c[1])   # 証言・まだ無い章は仮のカード（order.gd）
	else: to_chapter(c[1])

func _unhandled_input(e):
	if e is InputEventKey and e.pressed and not e.echo:
		if not DEV and not e.keycode in [KEY_ESCAPE, KEY_F11, KEY_F12]: return
		match e.keycode:
			KEY_ESCAPE:
				# 2026-12-14（やること一覧 2-09）: Esc stops the game (pause.gd); on the title screen it only frees the mouse
				if title_on or chap_menu: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
				else: Pause.toggle(self)
			KEY_1:
				_set_ht(0); _status("ht")
			KEY_2:
				_set_ht(1); _status("ht")
			KEY_C:
				player.cam_mode = (player.cam_mode + 1) % 4; _status("cam")
			KEY_P:
				_set_print(not print_on); _status("print")
			KEY_Q:
				_quality(not quality_high); _status("q")
				if perf and is_instance_valid(perf): perf.user_chose(quality_high)
			KEY_G:
				_set_gi((gi_mode + 1) % 4); SET["gi"] = gi_mode; _status("gi")
			KEY_MINUS, KEY_EQUAL:
				if PRINT_V == 2:
					PRINT_EXP[SCENE] = clamp(PRINT_EXP[SCENE] * (0.85 if e.keycode == KEY_MINUS else 1.0 / 0.85), 0.5, 8.0)
					riso.set_shader_parameter("exposure", PRINT_EXP[SCENE]); _status("exp")
			KEY_V:
				_save_settings(); PRINT_V = 1 if PRINT_V == 2 else 2
				get_tree().reload_current_scene()
			KEY_H:
				SET["pin"] = not SET.get("pin", false); _status("")
			KEY_N:
				_save_settings()
				SCENE = {"dusk": "night", "night": "house", "house": "dusk"}.get(SCENE, "dusk") if ResourceLoader.exists("res://assets/house/scene.json") else ("dusk" if SCENE == "night" else "night")
				get_tree().reload_current_scene()
			KEY_T:
				if SCENE == "house":   # 段階2: the next time of the night, in the same house, from where you stand
					_save_settings()
					var ts: Array = S.times
					TIME = ts[(ts.find(TIME) + 1) % ts.size()]
					SET["house_pos"] = [player.global_position, player.yaw, player.pitch]
					get_tree().reload_current_scene()
			KEY_7, KEY_8, KEY_9, KEY_0, KEY_BRACKETLEFT, KEY_BRACKETRIGHT:
				if SCENE == "dusk":
					var which := "sun" if e.keycode in [KEY_7, KEY_8] else ("sky" if e.keycode in [KEY_9, KEY_0] else "key")
					var down: bool = e.keycode in [KEY_7, KEY_9, KEY_BRACKETLEFT]
					DUSK_K[which] = clamp(DUSK_K[which] * (0.8 if down else 1.25), 0.05, 8.0)
					if which == "sun" and lights.has("sun"): lights.sun.light_energy = DUSK_BASE.sun * DUSK_K.sun
					if which == "sky" and lights.has("doorsky"): lights.doorsky.light_energy = DUSK_BASE.sky * DUSK_K.sky
					if which == "key" and lights.has("fres_d"): lights.fres_d.light_energy = DUSK_BASE.key * DUSK_K.key
					_status(which)
			KEY_F12:
				# a screenshot next to the exe, named with where the player stands, so the same view can be taken again
				var img := get_viewport().get_texture().get_image()
				var p: Vector3 = player.global_position; var t: float = Time.get_ticks_msec() / 1000.0
				var name := "shot_%s_x%.2f_z%.2f_yaw%.0f_pitch%.0f_t%.1f.png" % [SCENE if SCENE != "house" else "house-" + TIME, p.x, p.z, rad_to_deg(player.yaw), rad_to_deg(player.pitch), t]
				if SCENE == "house": name = name.replace(".png", "_y%.2f.png" % p.y)
				if SCENE == "dusk":   # the dusk light set with 7/8, 9/0, [ ] goes into the name, to become the defaults
					name = name.replace(".png", "_sun%.2f_sky%.2f_key%.2f.png" % [DUSK_K.sun, DUSK_K.sky, DUSK_K.key])
				var dir := OS.get_executable_path().get_base_dir() if OS.has_feature("template") else ProjectSettings.globalize_path("user://")
				img.save_png(dir.path_join(name)); _status("")
			KEY_F11:
				var w := get_window()
				w.mode = Window.MODE_WINDOWED if w.mode == Window.MODE_EXCLUSIVE_FULLSCREEN or w.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN

# 段階1: the first take starts and the power goes. The film light and the bulb die; the sunset in the door stays.
func power_cut(dark := true):
	for k in ["fres_d", "lamp", "refl"]:
		if lights.has(k): lights[k].visible = false
	if SCENE == "house":   # 試作97: 第1章 in the whole house: the key light and every lamp of the house
		for k in lights:
			if lights[k] is Light3D and (k == "fresnel_key" or String(k).begins_with("lamp_")): lights[k].visible = false
		# 試作176 A5（ユーザー「絵も、これだと停電になっていることがわからない（明るくて。ライトもついているみたいだし）」）: the
		# lamps' shades kept glowing after their lights went (their emission is the time's, _house_state): they go dark with them
		for mi in S.env_node.find_children("lampshade_*", "MeshInstance3D", true, false):
			if not String(mi.name).substr(10).begins_with("lamp_"): continue
			for i in range(mi.get_surface_override_material_count()):
				var m := mi.get_surface_override_material(i) as StandardMaterial3D
				if m: m.emission_enabled = false
	for mm in lm_mats: mm.set_shader_parameter("bounce", float(ARGS.get("lme", str(S.get("lme", 1.5)))) * 0.45 if gi_mode == 0 else 0.0)
	# 試作89 (ユーザー「そこで、電気が消えたんです。のところ、真っ暗になるのがよくない？」): the eye goes black with the lights,
	# through her testimony line and the chapter card; it opens again, slowly, as chapter 2 begins (power_eyes_open)
	if env and dark: create_tween().tween_property(env, "tonemap_exposure", 0.0, 0.12)

func power_eyes_open():
	if env: create_tween().tween_property(env, "tonemap_exposure", 1.0, 2.5).set_ease(Tween.EASE_OUT)

static var SCENES_RUN := 0        # how many scenes this run has started (the frame clock starts again with each)
var f0 := 0
static var CH2 := false            # 試作91: the house was reached from 第1章's power cut (第2章 runs in it, at 20:00)
var ch2_house := false
static var FROM_CAR := false       # 2026-11-20: 第1章の夕方は行きの車（car.gd）から来た：章のカードはもう出た
static var FROM_STORY := false     # 段階1: the night was reached by playing (the door scene runs), not by N

func to_house_ch2():
	_save_settings()
	SCENE = "house"; TIME = "t20"; CH2 = true
	_cut_away()

# 試作91: the people at 20:00 (blender/export_t20.py). Each 第1章 body plays the 20:00 movement (<k>_t20.glb: the same
# rig, a phone in the right hand); the phone gets a small torch, the body a column the player cannot walk through.
var T20 := {}
func _t20_people():
	T20 = JSON.parse_string(FileAccess.get_file_as_string("res://assets/dusk/t20.json"))
	for k in CHARS:
		if not ResourceLoader.exists("res://assets/dusk/%s_t20.glb" % k): continue
		_load_scene("res://assets/dusk/%s.glb" % k, k)
		var inst: Node3D = S[k + "_node"]
		for mi in inst.find_children("*", "MeshInstance3D", true, false):
			if String(mi.name).begins_with("carrybox") or String(mi.name).begins_with("taperoll"): mi.visible = false
		var mv: Node = (load("res://assets/dusk/%s_t20.glb" % k) as PackedScene).instantiate()
		var src: AnimationPlayer = mv.find_children("*", "AnimationPlayer", true, false)[0]
		var an: Animation = src.get_animation(src.get_animation_list()[0]).duplicate()
		an.loop_mode = Animation.LOOP_LINEAR; loop_close(an, k)
		var sk: Skeleton3D = inst.find_children("*", "Skeleton3D", true, false)[0]
		for ap in inst.find_children("*", "AnimationPlayer", true, false): ap.stop()
		_talk_anims(k, inst)
		if k == "makoto" and not sk.has_node("damp"):   # 試作313 #17・#21（ユーザー「真琴のモーション量1/5に」）: scripts/damp.gd
			var dm: SkeletonModifier3D = load("res://scripts/damp.gd").new(); dm.name = "damp"; dm.set("main", self); sk.add_child(dm)
		if not sk.has_node("life") and not "--nolife" in OS.get_cmdline_user_args():   # 2026-12-21: breath, weight, the head, nods with the words (scripts/life.gd; --nolife: before)
			var lf: SkeletonModifier3D = load("res://scripts/life.gd").new(); lf.name = "life"; lf.set("who", k); lf.set("main", self)
			if k == "makoto": lf.set("amount", 0.6)
			sk.add_child(lf)
		for ap in inst.find_children("*", "AnimationPlayer", true, false):
			ap.stop(); sk.reset_bone_poses()
			var lib := AnimationLibrary.new(); lib.add_animation("loop", an); lib_set(ap, "t20", lib); ap.play("t20/loop")
		for ba in mv.find_children("*", "BoneAttachment3D", true, false):
			# 試作97: the phone and its screen come in as bones of their own (k_t20phone, _scr: glTF made the hand's mesh
			# children into bones). Moved onto the body's skeleton their index pointed at lowerarm_twist_r and neck_01: the
			# screen stood out of the back of the neck (ユーザー「首の後ろに変な出っ張り」「スマホを持ってない」).
			# Hang it from the nearest bone the body has, by the rest offsets up to it.
			var msk := ba.get_parent() as Skeleton3D
			var off := Transform3D.IDENTITY; var bi: int = ba.bone_idx
			while msk and bi >= 0 and sk.find_bone(msk.get_bone_name(bi)) < 0:
				off = msk.get_bone_rest(bi) * off; bi = msk.get_bone_parent(bi)
			ba.get_parent().remove_child(ba); ba.owner = null
			for c in ba.find_children("*", "", true, false): c.owner = null
			if msk and bi >= 0:
				ba.bone_name = msk.get_bone_name(bi)
				for c in ba.get_children():
					if c is Node3D: (c as Node3D).transform = off * (c as Node3D).transform
			sk.add_child(ba)
			if msk and bi >= 0: ba.bone_idx = sk.find_bone(ba.bone_name)   # the index wins over the name when it binds
			# the torch on the phone's back, the screen's glow toward the face: which side the screen is on comes from where
			# its plane sits on the body's thin axis (export_t20 bakes the phone into the hand bone's frame)
			var body: MeshInstance3D = null; var scr: MeshInstance3D = null
			for mi2 in ba.find_children("*", "MeshInstance3D", true, false):
				if String(mi2.name).ends_with("_scr"): scr = mi2
				else: body = mi2
			if body == null: continue
			# 試作313 #10（ユーザー「スマホの画面に意図しない黒い影」）: the screen took the shadows of the fingers and of the boards
			# under the window's lights (the partner's torch, the lightning). It gives light, it does not take it: unshaded
			if scr:
				var sm := StandardMaterial3D.new(); sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				var om := scr.get_active_material(0) as StandardMaterial3D
				sm.albedo_color = Color(0.78, 0.84, 0.92) if om == null else (om.emission if om.emission_enabled else om.albedo_color).lerp(Color(0.78, 0.84, 0.92), 0.3)
				if om and om.albedo_texture: sm.albedo_texture = om.albedo_texture
				scr.material_override = sm; scr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var bb: AABB = body.get_aabb(); var c: Vector3 = bb.get_center()
			var ax := 1
			if bb.size.x < bb.size.y and bb.size.x < bb.size.z: ax = 0
			elif bb.size.z < bb.size.y: ax = 2
			var n := Vector3.ZERO; n[ax] = 1.0
			if scr and (scr.get_aabb().get_center() - c)[ax] > 0.0: n = -n   # n: out of the back
			var up := Vector3.UP if abs(n.y) < 0.9 else Vector3.RIGHT
			var sp := SpotLight3D.new(); sp.name = "torch"
			sp.light_color = Color(0.86, 0.92, 1.0); sp.light_energy = 3.0; sp.spot_range = 8.0; sp.spot_angle = 34.0   # 試作97: 2.0; with the bulbs dark until the generator, the torches are the light (ユーザー「地下への階段真っ暗すぎる」)
			sp.spot_attenuation = 1.0; sp.spot_angle_attenuation = 1.6; sp.shadow_enabled = true; sp.light_volumetric_fog_energy = 2.0   # 試作98 (ユーザー「スマホから発電機の間に光がない」): 0.25 left no beam in the haze
			sp.light_specular = 0.2
			sp.transform = body.transform * Transform3D(Basis.looking_at(n, up), c + n * 0.01)
			ba.add_child(sp)
			sp.add_child(_torch_beam(sp))
			torches.append([sp, sk])
			# the screen's own glow on the face that reads it (the night scene's phones: shot.py nphone_light)
			var gl := OmniLight3D.new(); gl.name = "screen"; gl.light_color = Color(0.8, 0.88, 1.0); gl.light_energy = 0.025   # 試作97: 0.5 / 1.0 m (and still 0.12 / 0.6 m) lit the whole of Natsuki and Makoto white (ユーザー「白く飛びすぎ」)
			gl.omni_range = 0.45; gl.omni_attenuation = 1.4; gl.shadow_enabled = false; gl.light_volumetric_fog_energy = 0.0; gl.light_specular = 0.05
			gl.position = body.transform * (c - n * 0.06)
			ba.add_child(gl)
			# 2026-12-26（見直し「20時、話している夏希の顔が真っ黒」）: that glow ends short of the face. On the head only (so the sweater
			# is not lit white again), as far as the face
			if not ARGS.has("nofaceglow"):
				var fg := OmniLight3D.new(); fg.name = "screen_face"; fg.light_color = gl.light_color; fg.light_energy = 0.10; fg.omni_range = 1.1; fg.omni_attenuation = 0.7
				fg.shadow_enabled = false; fg.light_volumetric_fog_energy = 0.0; fg.light_specular = 0.05; fg.light_cull_mask = 1 << 13; fg.position = gl.position; ba.add_child(fg)
				for hm: MeshInstance3D in inst.find_children("*_head", "MeshInstance3D", true, false): hm.layers |= 1 << 13
		mv.free()
		_walk_anims(k, inst)
		var col := StaticBody3D.new(); var cs := CollisionShape3D.new(); var cy := CylinderShape3D.new()
		cy.radius = 0.2; cy.height = 1.8; cs.shape = cy; cs.position.y = 0.9; col.add_child(cs); add_child(col)
		S[k + "_col"] = col
		place_person(k, T20[k].pos, T20[k].yaw)
	# 試作125 (ユーザー「廊下を見ているようにしよう（監督しているので）。スマホは持ってない状態で」、123): the director at
	# the front door turns from it to the hall, hands empty
	if S.has("kiryu_node") and T20.has("kiryu"):
		phones(false, ["kiryu"])
		place_person("kiryu", T20.kiryu.pos, 0.0)
		set_stand("kiryu", "talk/idle", 0.0)
	# 試作176 A7（ユーザー「普通に立たせよう」、20時）: Taiga's 20:00 pose stood him with his feet wide apart at the hall's end. He
	# stands as the others do (his talk stand; the torch in his hand stays)
	if S.has("taiga_node") and T20.has("taiga"):
		set_stand("taiga", "talk/idle", 0.0)

# 試作97: in the dark they hold the phone's torch down on the floor ahead of their feet, not out at the others: straight
# out from the chest it lit Natsuki and Makoto white from behind Taiga (ユーザー「白く飛びすぎ」)
var torches := []              # [SpotLight3D, Skeleton3D]
const TORCH_DOWN := 32.0
# 試作98 (ユーザー「スマホのライトで発電機を照らしているのに、スマホから発電機の間に光がない」): the beam in the air.
# The haze's own beam (light_volumetric_fog_energy) is too coarse for a phone's 5 mm lens, and gone at 低: a faint cone
# that adds light, fades along its length and where it meets a surface
func _torch_beam(sp: SpotLight3D) -> MeshInstance3D:
	var L := 2.6
	var cm := CylinderMesh.new(); cm.top_radius = 0.008; cm.bottom_radius = L * tan(deg_to_rad(sp.spot_angle * 0.55))
	cm.height = L; cm.radial_segments = 20; cm.rings = 1; cm.cap_top = false; cm.cap_bottom = false
	var mi := MeshInstance3D.new(); mi.name = "beam"; mi.mesh = cm
	mi.rotation.x = PI / 2; mi.position = Vector3(0, 0, -L / 2)   # its narrow end at the lens, along the spot's -Z
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	# 2026-12-01（ユーザー「大河のスマホの光が黒くなっている場面がある、他の人のスマホの光も」）: the cone was opaque and
	# near black (its gradient faded the colour, not the alpha): a black wedge on the floor. Made a pale haze (試作304), it
	# showed as a flat white wedge with hard edges in the print. The haze now thins toward the cone's edge as seen (the side
	# turned away from the eye: |N·V|) and along its length, so the beam has no outline
	var m := ShaderMaterial.new(); m.shader = _beam_shader()
	m.set_shader_parameter("tint", Color(0.80, 0.86, 0.95)); m.set_shader_parameter("strength", float(ARGS.get("beam", "0.04")))
	mi.material_override = m
	return mi

var _beam_sh: Shader = null
func _beam_shader() -> Shader:
	if _beam_sh: return _beam_sh
	_beam_sh = Shader.new()
	_beam_sh.code = """shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled;
uniform vec3 tint;
uniform float strength = 0.1;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
void fragment() {
	float along = clamp(UV.y, 0.0, 1.0);                 // 0 at the lens, 1 at the far end
	float fall = (1.0 - along) * (1.0 - along);
	float edge = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 3.0);
	float d = texture(depth_tex, SCREEN_UV).r;
	vec4 wp = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	float near = clamp((VERTEX.z - wp.z / wp.w) / 0.25, 0.0, 1.0);   // fades where it meets a wall or the floor
	ALBEDO = tint;
	ALPHA = strength * fall * edge * near;
}
"""
	return _beam_sh

# 2026-12-23（ユーザー「作業前からテープが貼られている」「右の窓に表示」）: the boards' photo is a wall of short planks, some nearly black:
# across one nailed board they made dark pieces with straight ends, which in the print are tape. The same photo with every
# plank brought to one brightness and the dark lines between them taken out (props/plank_even.jpg)
func _even_planks():
	if ARGS.has("oldplank") or not ResourceLoader.exists("res://props/plank_even.jpg"): return
	var tex: Texture2D = load("res://props/plank_even.jpg"); var done := {}
	for mi in S.env_node.find_children("*", "MeshInstance3D", true, false):
		var me: Mesh = (mi as MeshInstance3D).mesh
		if me == null: continue
		for i in me.get_surface_count():
			var m := me.surface_get_material(i) as BaseMaterial3D
			if m != null and m.resource_name == "board" and not done.has(m): m.albedo_texture = tex; done[m] = true
	print("PLANKS evened ", done.size())

# who -> where their light is pointed (a spot in the world), or gone: down before their feet as they walk
var torch_at := {}
var _torch_to := {}
func _aim_torches():
	for e in torches:
		var sp = e[0]
		if not is_instance_valid(sp) or not (sp as SpotLight3D).is_visible_in_tree(): continue
		var f: Vector3 = (e[1] as Skeleton3D).global_basis * Vector3(0, 0, 1); f.y = 0.0
		if f.length() < 0.01: continue
		var a := deg_to_rad(TORCH_DOWN)
		var at := Vector3.INF
		for k in torch_at: if S.has(k + "_node") and (S[k + "_node"] as Node).is_ancestor_of(e[1]): at = torch_at[k]
		var to: Vector3 = f.normalized() * cos(a) + Vector3.DOWN * sin(a)
		if at.is_finite(): to = ((at - (sp as SpotLight3D).global_position)).normalized()
		if not _torch_to.has(sp): _torch_to[sp] = {"d": to, "ang": (sp as SpotLight3D).spot_angle}
		var tt: Dictionary = _torch_to[sp]
		if at.is_finite() or tt.get("was", false):   # the wrist brings it over in half a second; close, the pool is tightened to a hand's breadth
			tt.d = (tt.d as Vector3).lerp(to, 1.0 - exp(-get_process_delta_time() * 5.0)).normalized()
			(sp as SpotLight3D).spot_angle = lerpf((sp as SpotLight3D).spot_angle, 15.0 if at.is_finite() else float(tt.ang), 1.0 - exp(-get_process_delta_time() * 5.0))
			tt.was = at.is_finite() or (tt.d as Vector3).angle_to(to) > 0.02
			(sp as SpotLight3D).global_basis = Basis.looking_at(tt.d, Vector3.UP); _clip_beam(sp); continue
		tt.d = to
		(sp as SpotLight3D).global_basis = Basis.looking_at(f.normalized() * cos(a) + Vector3.DOWN * sin(a), Vector3.UP)
		_clip_beam(sp)

# 2026-11-14（ユーザー「地下に向かう際の謎の板（ずっと指摘してるやつ）」）：光の筒（_torch_beam、2.6m）は床や壁を突き抜け、
# 階段の吹き抜けから下・上に、刷りで硬い板のように見えていた。筒は、光が最初に当たる所で終わる
var _beam_ex: Array = []
func _clip_beam(sp: SpotLight3D):
	var bm := sp.get_node_or_null("beam") as MeshInstance3D
	if bm == null: return
	if _beam_ex.is_empty():
		for k in ["kiryu", "natsuki", "makoto", "taiga"]:
			if S.has(k + "_col") and is_instance_valid(S[k + "_col"]): _beam_ex.append((S[k + "_col"] as CollisionObject3D).get_rid())
		if player: _beam_ex.append(player.get_rid())
	var o := sp.global_position; var d := -sp.global_basis.z
	var q := PhysicsRayQueryParameters3D.create(o + d * 0.05, o + d * 2.6); q.exclude = _beam_ex
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var L: float = 2.6 if hit.is_empty() else clampf(o.distance_to(hit.position), 0.1, 2.6)
	var k := L / 2.6
	bm.scale = Vector3(k, k, k); bm.position = Vector3(0, 0, -L / 2.0)

# 試作92: people walk (export_walk.py: Mixamo's legs on our rigs, the phone arm ours). walk.json: per person and clip,
# the ground speed (m/s, along the floor) the feet were made for
var WALKJ := {}
var walkers := {}              # k -> {"pts": [Vector3], "i": int, "mode": String, "done": Callable}
func _walk_anims(k: String, inst: Node):
	var p := "res://assets/dusk/%s_walk.glb" % k
	if not ResourceLoader.exists(p): return
	if WALKJ.is_empty(): WALKJ = JSON.parse_string(FileAccess.get_file_as_string("res://assets/dusk/walk.json"))
	var mv: Node = (load(p) as PackedScene).instantiate()
	var src: AnimationPlayer = mv.find_children("*", "AnimationPlayer", true, false)[0]
	var lib := AnimationLibrary.new()
	for nm in src.get_animation_list():
		var clip := String(nm).get_slice("_rig_", 1)
		if clip == "" or clip.ends_with("_rig"): continue   # (試作231: Mio's glb gave a "mio_rig" too: one more clip on her player for nothing)
		var an: Animation = src.get_animation(nm).duplicate()
		an.loop_mode = Animation.LOOP_LINEAR if clip in ["walk", "up", "down"] else Animation.LOOP_NONE
		lib.add_animation(clip, an)
	for ap in inst.find_children("*", "AnimationPlayer", true, false): lib_set(ap, "walk", lib)
	mv.free()

# 2026-11-14（ユーザー「居間、みんな内側を向いて会話している感じに」）: standing, sitting, talking, crouching (export_talk.py:
# the user's Mixamo clips on the whole body), every one a loop. Added before anything plays (added later, next to the
# house's loading, Godot 4.4.1 crashed now and then)
# Only the clips each one uses go on their player: with all ten (14 animations on one player) Godot 4.4.1 crashed while
# the house was set up, every time; with five or fewer, never (2026-11-14, tried one set at a time)
const TALK_CLIPS := {"kiryu": ["sit_b", "idle", "talk_d"], "taiga": ["sit_a", "idle", "talk_b", "crouch"],
	"natsuki": ["idle", "talk_a", "talk_b", "argue", "think"], "makoto": ["think", "talk_c", "idle", "kneel", "kneel_up"]}   # 第5章: her own stand and kneel (five: the most one player holds)
# 試作277（第7章が開いてすぐ落ちた。ユーザーのPCで5回中2〜3回、RULES.exe+0x1b28fe1）: Godot 4.4.1 の AnimationPlayer は、
# 再生中の動きを自分の表（animation_set）の中を指すポインタで持つ（playback.current.from と blend）。ライブラリを足す・外すと
# 表が作り直され、ポインタは解放された所を指したまま残り、次のフレームの AnimationPlayer::_blend_pre_process が読んで落ちる
# （4.4.1 の書き出しの雛形を逆アセンブルして確かめた）。「一つの player に動きが多いと落ちる」（TALK_CLIPS の注、NOTES）も同じ物：
# 多いほど表が大きく作り直される。足す・外すときは止めてから変え、同じ所から再生し直す。lib が null なら外す
static func lib_set(ap: AnimationPlayer, nm: String, lib: AnimationLibrary):
	var cur := String(ap.current_animation) if ap.is_playing() else ""
	var pos := ap.current_animation_position if cur != "" else 0.0
	var spd := ap.get_playing_speed() / ap.speed_scale if ap.speed_scale != 0.0 else 1.0
	ap.stop(true)   # (also a paused player: stop clears the pointer; it is left stopped, as nothing here pauses one)
	if ap.has_animation_library(nm): ap.remove_animation_library(nm)
	if lib != null: ap.add_animation_library(nm, lib)
	if cur != "" and ap.has_animation(cur):
		ap.play(cur, 0.0, spd); ap.seek(pos, true)

func _talk_anims(k: String, inst: Node):
	var tp := "res://assets/dusk/%s_talk.res" % k
	if not ResourceLoader.exists(tp): return
	var src: AnimationLibrary = load(tp)
	var tlib := AnimationLibrary.new()
	for c in TALK_CLIPS.get(k, []):
		if src.has_animation(c): tlib.add_animation(c, src.get_animation(c))
	for ap in inst.find_children("*", "AnimationPlayer", true, false): lib_set(ap, "talk", tlib)
	if k == "natsuki": load("res://scripts/longneck.gd").put_on(inst)
	# (made from export_talk.py's <k>_talk.glb by godot/check/talk_lib.gd: instancing the glb here, next to the house's
	# loading, crashed Godot 4.4.1 now and then)

# what each person goes back to when they stop walking or put the boards down: 20:00's stand (the phone out), or a clip
# of export_talk.py ("talk/idle" ...) once ch2_21.gd has put the phones away
var stand_anim := {}
func stand_of(k: String) -> String:
	return stand_anim.get(k, "t20/loop")

func set_stand(k: String, anim: String, blend := 0.5):
	if not S.has(k + "_node"): return
	var ap: AnimationPlayer = S[k + "_node"].find_children("*", "AnimationPlayer", true, false)[0]
	if not ap.has_animation(anim): return
	stand_anim[k] = anim
	if walkers.has(k) or (carried.has(k) and (carried[k] as Node3D).visible): return
	if ap.current_animation != anim:
		ap.play(anim, blend)   # (a seek here, to start each at another point, crashed Godot 4.4.1 mid-blend)
	if not anim.begins_with("talk/"):   # the 20:00 stand has no track for the hips' place
		var sk: Skeleton3D = S[k + "_node"].find_children("*", "Skeleton3D", true, false)[0]
		var bi := sk.find_bone("pelvis")
		get_tree().create_timer(blend + 0.05).timeout.connect(func(): sk.set_bone_pose_position(bi, sk.get_bone_rest(bi).origin))

# the phones in their hands (and the torch on each) shown or put away
func phones(on: bool, only := []):
	for k in CHARS:
		if not S.has(k + "_node") or (not only.is_empty() and not k in only): continue
		for ba in S[k + "_node"].find_children("*", "BoneAttachment3D", true, false):
			# 試作117: the screen came in as a bone of its own, apart from the phone's body (and its torch): it stayed in the
			# hand, a white card (ユーザー「スマホは持たない」)
			var ph: bool = ba.find_child("torch", true, false) != null
			for mi in ba.find_children("*", "MeshInstance3D", true, false):
				var nm := String(mi.name)
				if nm.ends_with("_scr") or nm.contains("phone"): ph = true
			if ph: (ba as Node3D).visible = on

func _rig_of(k: String) -> Node3D:
	return S[k + "_node"].find_children("*", "Skeleton3D", true, false)[0].get_parent() as Node3D

# walk k through plan points [x, y, z] (plan metres; z the floor's height); done() when there
# 試作97 (ユーザー「大河、立ち姿が変。木材を持ってない」): the boards up from the cellar, carried as he carried the box at
# dusk (his 第1章 movement: both hands under it), the box made a bundle of old shelf boards; the phone in his pocket
var carried := {}
func carry_boards(k: String, on: bool):
	if not S.has(k + "_node"): return
	var inst: Node3D = S[k + "_node"]
	var ap: AnimationPlayer = inst.find_children("*", "AnimationPlayer", true, false)[0]
	var sk: Skeleton3D = inst.find_children("*", "Skeleton3D", true, false)[0]
	if not carried.has(k):
		# where 第1章's box sat (export_dusk.py: 0.3 m before him, its middle 1.01 m up, 0.2 m tall): the planks lie on his palms
		var b := Node3D.new(); b.name = "boards_carried"
		sk.add_child(b)
		b.position = Vector3(0.0, 0.91, 0.3)
		var mat: Material = null
		for mi in S.env_node.find_children("board_*", "MeshInstance3D", true, false):
			mat = (mi as MeshInstance3D).get_active_material(0); if mat: break
		for i in 4:
			var pm := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.95 - i * 0.04, 0.022, 0.15)
			pm.mesh = bm; pm.material_override = mat
			pm.position = Vector3((i % 2) * 0.03 - 0.015, 0.011 + i * 0.023, (i % 2) * 0.01)
			pm.rotation.y = (i - 1.5) * 0.025
			b.add_child(pm)
		carried[k] = b
	(carried[k] as Node3D).visible = on
	for ba in sk.find_children("*", "BoneAttachment3D", true, false):
		if ba.find_child("torch", true, false): (ba as Node3D).visible = not on
	# 2026-11-14 (ユーザー「まだ持ち方が変」): the arms were 第1章's box hold (both hands out in front) while the bundle hung at the
	# right hand, so the left hand held air and the planks ran back through his hip; and walking, the clip swung the bundle.
	# Now one hold, the way a man carries a few planks: right arm hanging, hand gripping their top edge at his side, the
	# length along the way he goes; the clip (stand or walk) keeps the rest of him, the left arm swings free.
	var cm: CarryArm = null
	for c in sk.get_children(): if c is CarryArm: cm = c
	if cm == null: cm = CarryArm.new(); sk.add_child(cm)
	cm.bundle = carried[k]
	cm.active = on
	if not on: ap.play(stand_of(k), 0.5)

# 2026-12-01（ユーザー、試作303 #24「階段を降りるモーションがまたおかしくなってる」、3時半）: the ways up and down the stair
# (ch3, ch5, ch8) ran straight from the landing (plan y 5.7) to the hall floor (y 2.45-2.55), a line 13-17 cm under the
# treads (house4 stairs_up: 13 steps, plan y 2.6-5.6, 0-2.75 m): the feet sank into the steps and she went down crouched.
# A leg of a way that crosses the stair now goes by the treads' middles (the first and the last tread's centre)
const TREAD_LO := [2.6 + 3.0 / 26.0, 2.75 / 13.0]
const TREAD_HI := [5.6 - 3.0 / 26.0, 2.75]
func _on_treads(plan_pts: Array) -> Array:
	if ARGS.has("stairline"): return plan_pts
	var out := []
	for i in plan_pts.size():
		var b: Array = plan_pts[i]
		if i > 0:
			var a: Array = plan_pts[i - 1]
			var za := float(a[2]) if a.size() > 2 else 0.0
			var zb := float(b[2]) if b.size() > 2 else 0.0
			var on_x: bool = a[0] > 5.05 and a[0] < 6.0 and b[0] > 5.05 and b[0] < 6.0
			if on_x and absf(za - zb) > 2.5:
				var lo := [lerpf(a[0], b[0], 0.5), TREAD_LO[0], TREAD_LO[1]]
				var hi := [lerpf(a[0], b[0], 0.5), TREAD_HI[0], TREAD_HI[1]]
				if za < zb: out.append(lo); out.append(hi)
				else: out.append(hi); out.append(lo)
		out.append(b)
	return out

var pace := {}
func walk_to(k: String, plan_pts: Array, done := Callable(), end_yaw = null):
	if not S.has(k + "_node"): return
	var ap: AnimationPlayer = S[k + "_node"].find_children("*", "AnimationPlayer", true, false)[0]
	if not ap.has_animation("walk/walk"):   # no walk exported: the old way, there at once
		var q: Array = plan_pts[-1]; place_person(k, [q[0] - 4.8, 6.3 - q[1], q[2]], _rig_of(k).global_rotation.y)
		if done.is_valid(): done.call()
		return
	var pts := []
	for q in _on_treads(plan_pts): pts.append(b2g([q[0] - 4.8, 6.3 - q[1], q[2]]))
	if not ARGS.has("leafold"): pts = _round_leaves(_rig_of(k).global_position, pts)
	if not ARGS.has("cornerold"): pts = _round_corners(pts)
	walkers[k] = {"pts": pts, "i": 0, "mode": "", "done": done, "ap": ap, "yaw": end_yaw}

# 2026-12-23（ユーザー、試作349「真琴、扉をすり抜ける」、4時の台所から廊下へ）: the cellar door, standing open into the hall, lay across her
# way out of the kitchen, and she went through its leaf. A way that meets a door standing open goes round the leaf's free edge:
# points against the leaf are dropped (never the last), and one is put in past its edge. --leafold: as it was
func _round_leaves(from: Vector3, pts: Array) -> Array:
	var dn = null
	for c in get_children():
		if "npc_open" in c and "doors" in c: dn = c
	if dn == null: return pts
	const NEAR := 0.27
	var out: Array = pts.duplicate()
	for mi in dn.doors:
		var d: Dictionary = dn.doors[mi]
		if not d.is_open or not is_instance_valid(mi): continue
		var h: Vector3 = (d.pivot as Node3D).global_position; var c: Vector3 = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb().get_center()
		var H := Vector2(h.x, h.z); var tip := H + (Vector2(c.x, c.z) - H) * 2.0
		var past := tip + (tip - H).normalized() * 0.34
		var a: Vector3 = from; var i := 0; var put := false
		while i < out.size():
			var b: Vector3 = out[i]
			if absf(b.y - (c.y - 1.0)) > 0.9 or absf(a.y - (c.y - 1.0)) > 0.9: a = b; i += 1; continue
			var q := Geometry2D.get_closest_points_between_segments(Vector2(a.x, a.z), Vector2(b.x, b.z), H, tip)
			if q[0].distance_to(q[1]) >= NEAR or Vector2(a.x, a.z).distance_to(q[1]) < NEAR and i == 0 and Geometry2D.segment_intersects_segment(Vector2(a.x, a.z), Vector2(b.x, b.z), H, tip) == null: a = b; i += 1; continue
			var b2 := Geometry2D.get_closest_point_to_segment(Vector2(b.x, b.z), H, tip)
			if not put:
				put = true; out.insert(i, Vector3(past.x, b.y, past.y)); print("WALK round %s's leaf" % d.key); a = out[i]; i += 1; continue
			if b2.distance_to(Vector2(b.x, b.z)) < NEAR and i < out.size() - 1: out.remove_at(i); continue
			a = b; i += 1
	return out

# 試作339（ユーザー 2026-12-21「歩き方が不自然だったり、モーションが変だったり」; 洗い出し 第3章 0時半 真琴の片足立ち・脚の交差）:
# a corner of the way was a point: the body went straight on to it and then swung round over ~0.5 s (yaw eased at 5/s)
# while already going the new way, so the feet slid sideways and one frame of the stride read as a stork's step or
# crossed legs. A flat corner of more than ~25 degrees is now an arc (a quadratic curve through up to 35 cm either side
# of the point), so the body turns as it goes. Corners on the stairs are left as they are (the treads). --cornerold: the old points
func _round_corners(pts: Array) -> Array:
	if pts.size() < 2: return pts
	var out := [pts[0]]
	for i in range(1, pts.size() - 1):
		var a: Vector3 = out[-1]; var p: Vector3 = pts[i]; var b: Vector3 = pts[i + 1]
		var d1 := p - a; var d2 := b - p
		var h1 := Vector2(d1.x, d1.z).length(); var h2 := Vector2(d2.x, d2.z).length()
		var flat := h1 > 0.05 and h2 > 0.05 and absf(d1.y) / h1 < 0.1 and absf(d2.y) / h2 < 0.1
		var ang := 0.0
		if flat: ang = Vector2(d1.x, d1.z).angle_to(Vector2(d2.x, d2.z))
		if not flat or absf(ang) < deg_to_rad(25.0):
			out.append(p); continue
		var r := minf(0.35, minf(h1, h2) * 0.45)
		var s0 := p - d1 / h1 * r
		var s1 := p + d2 / h2 * r
		var n := 5
		for j in range(n + 1):
			var t := float(j) / n
			out.append(s0.lerp(p, t).lerp(p.lerp(s1, t), t))
	out.append(pts[-1])
	return out

# 2026-12-23: on the house's two stairs the feet go tread by tread (stairfeet.gd). Two treads a cycle of the clip, and the clip
# started where its left foot comes down as ours does
func _stair_feet(k: String, w: Dictionary, rig: Node3D, mode: String, seg: Vector3, p: Vector3, v: float, dur: float) -> float:
	var sf: Node = w.get("feet")
	var px := p.x + 4.8
	# 2026-12-29（ユーザー、版381 #32「夏希が一瞬消える」）: the porch steps have the same plan x: her feet were held to the house's stair, five metres
	# off, and her body went after them, 30 cm a frame, out of the picture and back. The house's stairs lie past y 1.8
	var on: bool = mode != "walk" and px > 5.05 and px < 6.0 and absf(seg.x) < 0.3 and (p.z + 6.3 > 1.8 or "--porchold" in OS.get_cmdline_user_args())
	if not on:
		if sf and is_instance_valid(sf): sf.want = 0.0
		return v
	if sf == null or not is_instance_valid(sf) or sf.down != (mode == "down"):
		if sf and is_instance_valid(sf): sf.queue_free()
		var sk: Skeleton3D = S[k + "_node"].find_children("*", "Skeleton3D", true, false)[0]
		for c in sk.get_children(): if c.has_meta("stairfeet"): c.queue_free()
		sf = load("res://scripts/stairfeet.gd").new(); sf.set_meta("stairfeet", true)
		sf.rig = rig; sf.down = mode == "down"; sf.stair = sf.DOWN if p.y + seg.y * 0.5 < 0.0 else sf.UP
		sk.add_child(sf); w.feet = sf
		# the clip's own left foot furthest ahead = ours coming down (q = ON, even treads)
		var ap: AnimationPlayer = w.ap
		var q: float = sf._c(p.z + 6.3) * (-1.0 if sf.down else 1.0)
		var ph := fposmod((q - sf.ON) / 2.0 + sf.ahead(ap, "walk/" + mode, sk), 1.0)
		ap.seek(ph * dur, true)
	return 2.0 * float(sf.stair.run) / dur

# on the porch and its steps each foot finds the height under it (porchfeet.gd)
func _porch_feet(k: String, rig: Node3D, on: bool):
	var pf: Node = S.get(k + "_pfeet")
	if not on:
		if pf and is_instance_valid(pf): pf.want = 0.0
		return
	if pf == null or not is_instance_valid(pf):
		var sk: Skeleton3D = S[k + "_node"].find_children("*", "Skeleton3D", true, false)[0]
		pf = load("res://scripts/porchfeet.gd").new(); pf.rig = rig; pf.w = 1.0
		var but: Array[RID] = []
		for c in find_children("*", "CollisionObject3D", true, false): if c is CharacterBody3D or c == S.get(k + "_col"): but.append((c as CollisionObject3D).get_rid())
		for c in get_children(): if "ramp_rids" in c: but.append_array(c.ramp_rids)
		pf.ground = func(x: float, z: float) -> float:
			var q := PhysicsRayQueryParameters3D.create(Vector3(x, 1.0, z), Vector3(x, -3.0, z)); q.exclude = but
			var wd := get_world_3d() if is_inside_tree() else null   # (the chapter is left while she walks: the house goes out of the tree under her)
			if wd == null: return -INF
			var hit: Dictionary = wd.direct_space_state.intersect_ray(q)
			return float(hit.position.y) if not hit.is_empty() else rig.global_position.y
		sk.add_child(pf); S[k + "_pfeet"] = pf
	pf.want = 1.0

func _walk_tick(dt: float):
	for k in walkers.keys():
		var w: Dictionary = walkers[k]
		var rig := _rig_of(k)
		if w.i >= w.pts.size():   # there: turn to face where the stand faces, then done
			if _turn_step(k, w, rig, dt): continue
			var y0 := rig.global_rotation.y
			var y1 := move_toward(y0, y0 + wrapf(float(w.yaw) - y0, -PI, PI), dt * 2.2)
			rig.global_transform = Transform3D(Basis(Vector3.UP, y1), rig.global_position)
			if absf(wrapf(float(w.yaw) - y1, -PI, PI)) < 0.01:
				walkers.erase(k)
				if w.done.is_valid(): w.done.call()
			continue
		var p: Vector3 = w.get("pos", rig.global_position)   # where on the way (the rig is drawn off it on the stairs, below)
		var seg: Vector3 = w.pts[w.i] - p
		var hz := Vector2(seg.x, seg.z).length()
		var mode := "walk"
		if hz > 0.01 and absf(seg.y) / hz > 0.4: mode = "up" if seg.y > 0.0 else "down"
		# 2026-12-29（ユーザー「32 夏希の歩き方がおかしい」）: outside, the porch's two steps: not the house stairs' clip (she sat down them)
		if mode != "walk" and p.z + 6.3 < 0.5 and not "--porchold" in OS.get_cmdline_user_args(): mode = "walk"
		_porch_feet(k, rig, p.z + 6.3 < -0.6 and p.z + 6.3 > -4.2 and not "--porchold" in OS.get_cmdline_user_args())
		if mode != w.mode:
			w.mode = mode; (w.ap as AnimationPlayer).play("walk/" + mode, 0.3)
		var J: Dictionary = WALKJ.get(k, {}).get(mode, {})
		var v: float = float(J.get("speed", 1.0))
		if mode != "walk": v = 0.5 / float(J.get("dur", 1.0)) * 0.95   # a cycle is two treads of the house's stairs (25 cm and 23 cm deep): the feet land on them
		# 試作176 A12（ユーザー「階段を昇る、下りるモーションが変になっている」）: the clip carries her 0.36-0.47 m a cycle, the way
		# carried her 0.475: a planted foot slid on up the tread by the difference (8 cm a cycle, a fifth of a stride). The way
		# goes at the clip's own pace, so the foot on a tread stays on it
		if mode != "walk" and float(J.get("fwd", 0.0)) > 0.1 and not ARGS.has("stairold"): v = float(J.fwd) / float(J.get("dur", 1.0))
		var pc: float = float(pace.get(k, 1.0)) if mode == "walk" else 1.0   # 2026-12-23: a sick one walks slower, the clip with her (ch5.gd)
		v *= pc; (w.ap as AnimationPlayer).speed_scale = pc
		if not ARGS.has("feetold"): v = _stair_feet(k, w, rig, mode, seg, p, v, float(J.get("dur", 1.0)))
		var step := v * dt
		if step >= hz:
			p = w.pts[w.i]; w.i += 1
		else:
			p += seg * (step / hz)
		var yaw := rig.global_rotation.y
		if hz > 0.05: yaw = lerp_angle(yaw, atan2(seg.x, seg.z), minf(1.0, dt * 5.0))
		w.pos = p
		# 2026-11-17 夜（ユーザー「降りてくるアニメーション、変」）: the stair clips carry their own travel (walk.json: a cycle goes
		# fwd 0.36 m on and rise -0.40 m down), and the way moved her on top of it: she sank and slid through each cycle and
		# popped back (the crouch on the way down). The clip's own travel is taken back off where the rig is drawn
		# 試作232（ユーザー「階段を昇るアニメーションが変。二歩分一気に移動しているみたい。下りるのも」）: the clips in the pck are
		# in place (their pelvis keeps within 3 cm of where it starts: --probe of the walk glbs; walk.json's fwd/rise come from
		# Blender's root, which the export leaves out). Taken off anyway, it held the body still for a cycle and then jumped it two
		# treads at the loop. The body is drawn where the way has it; the way's pace (fwd / dur) keeps the feet on the treads
		var draw := p
		if mode != "walk" and J.has("fwd") and w.i < w.pts.size() and ARGS.has("stairtravel"):
			var ph := fposmod((w.ap as AnimationPlayer).current_animation_position, float(J.get("dur", 1.0))) / float(J.get("dur", 1.0))
			var hd := Vector3(seg.x, 0.0, seg.z).normalized() if hz > 0.01 else Vector3.ZERO
			draw = p - hd * float(J.fwd) * ph - Vector3(0, float(J.get("rise", 0.0)) * ph, 0)
		rig.global_transform = Transform3D(Basis(Vector3.UP, yaw), draw)
		(S[k + "_col"] as Node3D).global_position = p
		if w.i >= w.pts.size():
			(w.ap as AnimationPlayer).speed_scale = 1.0
			if w.get("feet") and is_instance_valid(w.feet): w.feet.want = 0.0
			var ap: AnimationPlayer = w.ap
			ap.play(stand_of(k), 0.4)
			# the stand has no track for the hips' place: put them back where the stand has them
			var sk: Skeleton3D = S[k + "_node"].find_children("*", "Skeleton3D", true, false)[0]
			var bi := sk.find_bone("pelvis")
			if not stand_of(k).begins_with("talk/"): get_tree().create_timer(0.45).timeout.connect(func(): if not walkers.has(k) or walkers[k].i >= walkers[k].pts.size(): sk.set_bone_pose_position(bi, sk.get_bone_rest(bi).origin))
			if w.yaw == null:
				walkers.erase(k)
				if w.done.is_valid(): w.done.call()

# 2026-12-02（ユーザー「向き替えの動き」「向き替えと一緒に進めて」）: a turn of more than ~46 degrees where they stand was the
# body spun on the spot (2.2 rad/s, the feet still). Now it is stepped: Mixamo's Left_Turn / Right_Turn (walk.json turnl/turnr,
# export_walk.py takes the hips' turn out of the clip and hands it here as 'yaw', ~101 degrees over 1.08 s). The rig turns by
# that curve, scaled to the angle wanted, so a planted foot stays planted; past ~130 degrees the clip plays twice. Smaller turns (under ~46 degrees)
# keep the old spin (a shift of the weight, not a step). --turnold: the old spin everywhere
const TURN_MIN := 0.8
const TURN_180 := 2.45   # past ~140 degrees: the about-face
func _turn_step(k: String, w: Dictionary, rig: Node3D, dt: float) -> bool:
	if w.yaw == null or ARGS.has("turnold"): return false
	if not w.has("turn"):
		var rem := wrapf(float(w.yaw) - rig.global_rotation.y, -PI, PI)
		var nm := "turnl" if rem > 0.0 else "turnr"
		# 2026-12-02（ユーザーの Mixamo、Walking Turn 180）: an about-face is one turn to the right (a left one goes the long way, a little more)
		if absf(rem) > TURN_180 and WALKJ.get(k, {}).has("turn180") and (w.ap as AnimationPlayer).has_animation("walk/turn180"):
			nm = "turn180"
			if rem > 0.0: rem -= TAU
		var J: Dictionary = WALKJ.get(k, {}).get(nm, {})
		if absf(rem) < TURN_MIN or not J.has("yaw") or not (w.ap as AnimationPlayer).has_animation("walk/" + nm): return false
		var ys: Array = J.yaw
		var full := absf(float(ys[-1]))
		var reps := 1 if absf(rem) <= full * 1.3 else 2
		w.turn = {"y0": rig.global_rotation.y, "rem": rem, "nm": nm, "ys": ys, "full": full, "reps": reps, "rep": 0, "t": 0.0,
			"dur": float(J.get("dur", 1.08)), "scale": absf(rem) / (full * reps)}
		(w.ap as AnimationPlayer).play("walk/" + nm, 0.25)
		print("TURN %s %s %.0f deg x%d" % [k, nm, rad_to_deg(rem), reps])
	var T: Dictionary = w.turn
	T.t += dt
	if ARGS.has("turnprobe"): _turn_probe(k, T)
	if T.t >= T.dur:
		T.rep += 1
		if T.rep < T.reps:
			T.t -= T.dur
			var ap: AnimationPlayer = w.ap
			ap.play("walk/" + T.nm, 0.15); ap.seek(T.t, true)
		else:
			rig.global_transform = Transform3D(Basis(Vector3.UP, float(w.yaw)), rig.global_position)
			walkers.erase(k)
			_stand_after(k, w.ap)
			if w.done.is_valid(): w.done.call()
			return true
	var ys: Array = T.ys
	var x: float = clampf(T.t / T.dur, 0.0, 1.0) * float(ys.size() - 1)
	var i := mini(int(x), ys.size() - 2)
	var c: float = absf(lerpf(float(ys[i]), float(ys[i + 1]), x - i))
	var turned: float = (float(T.rep) * T.full + c) * T.scale
	rig.global_transform = Transform3D(Basis(Vector3.UP, T.y0 + signf(T.rem) * turned), rig.global_position)
	_foot_lock(k, T, rig)
	return true

# the planted foot (the lower one) is held where it landed: the rig shifts under it, up to 12 cm over the whole turn (the
# clip's own pivot is not the rig's origin, and the scaled turn would slide it 10-40 cm: --turnprobe)
func _foot_lock(k: String, T: Dictionary, rig: Node3D):
	if ARGS.has("nolock"): return
	var sk: Skeleton3D = S[k + "_node"].find_children("*", "Skeleton3D", true, false)[0]
	var f := []
	for b in ["foot_l", "foot_r"]: f.append(sk.global_transform * sk.get_bone_global_pose(sk.find_bone(b)).origin)
	var lo: int = 0 if f[0].y < f[1].y else 1
	if T.has("lk") and int(T.lkf) == lo:
		var d: Vector3 = T.lk - f[lo]; d.y = 0.0
		var drift: Vector3 = T.get("drift", Vector3.ZERO)
		var nd := (drift + d).limit_length(0.12)
		rig.global_position += nd - drift; T.drift = nd
		f[lo] += nd - drift
	T.lk = f[lo]; T.lkf = lo

# checks only (--turnprobe): how far the planted foot (the lower one) slides over the turn
func _turn_probe(k: String, T: Dictionary):
	var sk: Skeleton3D = S[k + "_node"].find_children("*", "Skeleton3D", true, false)[0]
	var f := []
	for b in ["foot_l", "foot_r"]: f.append(sk.global_transform * sk.get_bone_global_pose(sk.find_bone(b)).origin)
	var lo: int = 0 if f[0].y < f[1].y else 1
	if T.has("pf") and int(T.pl) == lo: T.slide = float(T.get("slide", 0.0)) + Vector2(f[lo].x - T.pf.x, f[lo].z - T.pf.z).length()
	T.pf = f[lo]; T.pl = lo
	if T.t + get_physics_process_delta_time() >= T.dur * T.reps: print("TURNPROBE %s %.0f deg slide %.3f m" % [k, rad_to_deg(T.rem), float(T.get("slide", 0.0))])

func _stand_after(k: String, ap: AnimationPlayer):
	ap.play(stand_of(k), 0.35)
	var sk: Skeleton3D = S[k + "_node"].find_children("*", "Skeleton3D", true, false)[0]
	var bi := sk.find_bone("pelvis")
	if not stand_of(k).begins_with("talk/"): get_tree().create_timer(0.45).timeout.connect(func(): if not walkers.has(k): sk.set_bone_pose_position(bi, sk.get_bone_rest(bi).origin))

## Turn where they stand, stepping (see _turn_step). For a turn of a person standing (not mid-talk gestures).
func turn_person(k: String, yaw: float, done := Callable()):
	if not S.has(k + "_node"): return
	var ap: AnimationPlayer = S[k + "_node"].find_children("*", "AnimationPlayer", true, false)[0]
	walkers[k] = {"pts": [], "i": 0, "mode": "", "done": done, "ap": ap, "yaw": yaw}

func walking(k: String) -> bool:
	return walkers.has(k)

func place_person(k: String, pos: Array, yaw: float):
	var sk: Skeleton3D = S[k + "_node"].find_children("*", "Skeleton3D", true, false)[0]
	var rig := sk.get_parent() as Node3D
	rig.global_transform = Transform3D(Basis(Vector3.UP, yaw), b2g(pos))
	(S[k + "_col"] as Node3D).global_position = b2g(pos)

# 試作91: the generator's circuit (the lobby bulb and the cellar's two): out until Mio starts it in 第2章
var gen_on := true
func generator(on: bool):
	gen_on = on
	for k in ["lamp_lobby", "lamp_cellar", "lamp_cellarw"]:
		if lights.has(k): lights[k].visible = on
	for mi in S.env_node.find_children("lampshade_*", "MeshInstance3D", true, false):
		var nm := String(mi.name)
		if not (nm.contains("lamp_lobby") or nm.contains("lamp_cellar")): continue
		for i in range(mi.get_surface_override_material_count()):
			var m := mi.get_surface_override_material(i) as StandardMaterial3D
			if m:
				m.emission_enabled = on
				# 試作97: unlit, the white glass in a phone's light still read as a bulb that was on (ユーザー「地下の電気、発電機が掛かる前からついてた？」)
				if not m.has_meta("alb"): m.set_meta("alb", m.albedo_color)
				m.albedo_color = m.get_meta("alb") if on else (m.get_meta("alb") as Color) * Color(0.3, 0.3, 0.3, 1.0)
	var base := float(ARGS.get("lme", str(S.get("lme", 1.5))))
	# 試作97: the 20:00 lightmap holds only the generator's bulbs and the storm's sky: off, almost nothing is left of it
	for mm in lm_mats: mm.set_shader_parameter("bounce", (base if on else base * 0.04) if gi_mode == 0 else 0.0)
	# 試作125 (ユーザー「階段が何かに照らされてるのが変。光源が説明できないなら暗くする。真っ暗にはしない」、123): in the
	# blackout the only lights are the phones, and the bounce pushed to 4x carried Taiga's torch from the generator round
	# the corner onto the foot of the cellar stair, a lit patch with nothing to light it. Half the push while it is out
	if voxel_gi and voxel_gi.data: voxel_gi.data.energy = float(ARGS.get("gie", "4.0")) * (1.0 if on else 0.5)

# ------------------------------------------------------------------ 試作97: one stage (ステップ C)
static var ONE := true
var play := ""                 # what the whole house carries besides its time: "ch1" (17:30) | "door" (23:00)

# what a chapter adds to the whole house comes out of the old scene's files: the people, where they stand (the
# columns), and the few things only that scene's env.glb has
func _bring(dir: String, things: Array):
	var J: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "scene.json"))
	for n in CHARS:
		if ResourceLoader.exists(dir + "%s.glb" % n): _load_scene(dir + "%s.glb" % n, n)
	# the columns: this scene's (people, tripod, lamp stand, box) instead of the house's own that stand near them
	var keep: Array = []
	for o in S.props:
		var near := false
		for q in J.props:
			if Vector2(o[0] - q[0], o[1] - q[1]).length() < 0.3: near = true
		if not near: keep.append(o)
	S.props = J.props + keep
	if J.has("knocks"): S["knocks"] = J.knocks
	if J.has("mark"): S["mark"] = J.mark
	if things.is_empty(): return
	# the things only the old scene's env.glb has (the reflector sways with Makoto: its movement is in that file's
	# AnimationPlayer, so the file is played as it is and everything else in it taken out)
	_load_scene(dir + "env.glb", "brought")
	var old: Node3D = S.brought_node
	for mi in old.find_children("*", "MeshInstance3D", true, false):
		var want := false
		for pre in things:
			if String(mi.name).begins_with(pre): want = true
		if not want: mi.free()
	for l in old.find_children("*", "Light3D", true, false): l.free()
	remove_child(old); S.env_node.add_child(old)   # story.gd and _rain look for these under the house

func _ch1_set():
	_bring("res://assets/dusk/", ["reflector"])
	# 2026-11-14（ユーザー「赤いランプ…光は1つでOK」）：桐生の大きいカメラの赤いランプ（recled と rec_light）は消す。
	# 赤いランプは、澪が置く小さいカメラの1つだけ（story.gd）
	if lights.has("rec") and lights.rec is Light3D: lights.rec.visible = false
	for mi in S.env_node.find_children("recled*", "MeshInstance3D", true, false): mi.visible = false
	# the low sun comes in through the front door onto Makoto and her reflector, as in the old scene, which had no woods:
	# the cedars throw no shadow in this chapter
	if not ARGS.has("sugishadow"):
		for mi in S.env_node.find_children("ext_sugi*", "MeshInstance3D", true, false): (mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# 試作98 (ユーザー「木、一気に黒くなりすぎ？」, behind the house): the cedars in the house's long shadow had only the
	# ambient and went black at its edge. The dusk sky still lights them from above: a fill that only they get (layer 4)
	var sky_fill := DirectionalLight3D.new(); sky_fill.name = "sugi_sky"
	sky_fill.light_color = Color(0.78, 0.82, 0.95); sky_fill.light_energy = 0.45; sky_fill.shadow_enabled = false
	sky_fill.light_specular = 0.0; sky_fill.light_volumetric_fog_energy = 0.0; sky_fill.light_cull_mask = 4
	# 試作98 の感想（「色がぜんぜん違う」）: the cull mask does not reach the bounce. As a dynamic light it lit the whole
	# VoxelGI (x4) from the side and washed the house white. It lights the cedars directly and nothing else
	sky_fill.light_bake_mode = Light3D.BAKE_DISABLED; sky_fill.light_indirect_energy = 0.0
	sky_fill.rotation = Vector3(deg_to_rad(-25), deg_to_rad(200), 0)
	add_child(sky_fill)
	for mi in S.env_node.find_children("ext_sugi*", "MeshInstance3D", true, false): (mi as MeshInstance3D).layers |= 4
	# the camcorder on its tripod stands 23 cm nearer the stair at dusk (stage.TRIPOD_D / TRIPOD_N): Kiryu is behind it
	var moved: Array = []
	for mi in S.env_node.find_children("*", "MeshInstance3D", true, false):
		var nm := String(mi.name)
		if nm.begins_with("tpd_") or nm.begins_with("vcam_") or nm.begins_with("lcd") or nm.begins_with("recled"): moved.append(mi)
	for mi in moved:
		var under := false
		var pa: Node = mi.get_parent()
		while pa != null and pa != S.env_node:
			if pa in moved: under = true
			pa = pa.get_parent()
		if not under: (mi as Node3D).global_position += b2g([0.0, 4.47 - 4.70, 0.0])
	# 試作125 (ユーザー「三脚の足がのめり込んでいる」、123 の第1章): there one leg went into the step down to the genkan. The
	# legs (not the camcorder) turn a sixth of a turn about the column, so that the step falls between two of them
	var axis: Vector3 = b2g([-0.45, 4.47, 0.0])
	for mi in moved:
		if not String(mi.name).begins_with("tpd_"): continue
		var under2 := false
		var pa2: Node = mi.get_parent()
		while pa2 != null and pa2 != S.env_node:
			if pa2 in moved: under2 = true
			pa2 = pa2.get_parent()
		if under2: continue
		var n3 := mi as Node3D
		var rel := n3.global_position - axis; rel.y = 0.0
		var rot := Basis(Vector3.UP, deg_to_rad(60.0))
		n3.global_transform = Transform3D(rot * n3.global_basis, axis + rot * rel + Vector3(0, n3.global_position.y - axis.y, 0))

# 試作127（ユーザー「直したはずの三脚のめり込みが復活している」、第3章）: the 試作125 turn of the legs was only made for 第1章
# (the tripod stands 23 cm nearer there). Elsewhere it stands where the plans put it (stage.TRIPOD_N), and a leg went into a
# step. The legs turn about the column to the first angle where no foot is inside the house's collision
func _tripod_clear():
	await get_tree().physics_frame; await get_tree().physics_frame
	var legs: Array = []
	var all: Array = []
	for mi in S.env_node.find_children("*", "MeshInstance3D", true, false):
		var nm := String(mi.name)
		if nm.begins_with("tpd_") or nm.begins_with("vcam_") or nm.begins_with("lcd") or nm.begins_with("recled"): all.append(mi)
	for mi in all:
		if not String(mi.name).begins_with("tpd_"): continue
		var under := false
		var pa: Node = mi.get_parent()
		while pa != null and pa != S.env_node:
			if pa in all: under = true
			pa = pa.get_parent()
		if not under: legs.append(mi)
	if legs.is_empty(): return
	var axis: Vector3 = b2g([-0.45, 4.70, 0.0])
	var keep := {}
	for mi in legs: keep[mi] = (mi as Node3D).global_transform
	var space := get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new(); var sp := SphereShape3D.new(); sp.radius = 0.015; q.shape = sp
	# 2026-12-20（ユーザー試作333 23時「三脚の足の位置がおかしい」）: no angle was clear (TRIPOD no clear angle) and the legs went
	# back as they were, one into the step. Every 15°; the one with the fewest feet in the house is kept
	var best_a := 0.0; var best_h := 99
	for ai in 24:
		var a := ai * 15.0
		var rot := Basis(Vector3.UP, deg_to_rad(a))
		var hits := 0
		for mi in legs:
			var t0: Transform3D = keep[mi]
			var rel := t0.origin - axis; rel.y = 0.0
			(mi as Node3D).global_transform = Transform3D(rot * t0.basis, axis + rot * rel + Vector3(0, t0.origin.y - axis.y, 0))
			# the foot: the lowest corner of the leg's box, farthest from the column
			var bb: AABB = (mi as Node3D).global_transform * (mi as MeshInstance3D).get_aabb()
			if bb.size.y < 0.3: continue   # the head and clamps, not a leg
			var best := Vector3.ZERO; var bd := -1.0
			for i in 8:
				var c := bb.get_endpoint(i)
				if c.y > bb.position.y + 0.01: continue
				var d := Vector2(c.x - axis.x, c.z - axis.z).length()
				if d > bd: bd = d; best = c
			q.transform = Transform3D(Basis(), best + Vector3(0, 0.03, 0))
			hits += space.intersect_shape(q, 1).size()
		if hits == 0:
			print("TRIPOD legs turned %d" % int(a)); return
		if hits < best_h: best_h = hits; best_a = a
	var rb := Basis(Vector3.UP, deg_to_rad(best_a))
	for mi in legs:
		var t1: Transform3D = keep[mi]
		var r1 := t1.origin - axis; r1.y = 0.0
		(mi as Node3D).global_transform = Transform3D(rb * t1.basis, axis + rb * r1 + Vector3(0, t1.origin.y - axis.y, 0))
	print("TRIPOD no clear angle: %d (%d feet in)" % [int(best_a), best_h])

func _door_set():
	_bring("res://assets/", ["rain", "cable"])

# ステップ D: on to a chapter that is played in the whole house at 3:30 ("ch4" | "ch11")
static var NEXT_PLAY := ""
static var TITLE_GO := false   # はじめる on the title screen: the reload begins the game as a bare start did
var title_on := false         # this scene is the title screen's house (scripts/title.gd)

# back to the title screen (pause.gd QUIT, tape.gd after the credits): the reload builds the title's house
static var TO_TITLE := false
func to_title():
	_save_settings(); TO_TITLE = true; NEXT_PLAY = ""; TITLE_GO = false; FROM_CAR = false; DEV_STATE = ""; CH3_AT = ""; Title.INDEX_RUN = false
	SCENE = "house"; TIME = "dusk"
	_cut_away()

# the title screen's choice (title.gd): "" = はじめる (序章), else the chapter last reached (user://progress.json)
# 2026-12-29（ユーザー、版381 #1「NEW GAME押したあと、画面がスムーズに遷移しない」）: the paper came at once and stood bare while the house
# loaded, then the words were suddenly there. Now the title goes over, in under a second, into 序章's own card, words and
# all; it stands over the loading and the scene's own card, the same picture, takes its place unseen
func title_card():
	var rows: Array = load("res://scripts/ch0.gd").call("card_rows")
	var c := make_card(get_tree().root, rows, Type.card())
	COVER = c.get_parent(); COVER.layer = 100; leaving = true
	c.modulate.a = 0.0
	return c
func title_go(cont: String):
	SCENE = ""; TIME = ""   # (the title's house set them)
	if cont == "":
		TITLE_GO = true; _cut_away(); return
	if cont == "door": to_night(true); return
	Order.start(self, cont)
const PLAY_TIME := {"ch0": "t0430", "ch1car": "dusk", "ch1": "dusk", "h21": "t20", "ch3": "t23", "ch4": "t0330", "ch5": "t0330", "ch6": "t0430", "ch8": "t02", "ch11": "t0330", "ch7": "dusk", "ch7n": "y21", "ch7b": "y02"}
# 後半の章の終わり：並び（scripts/order.gd の LATE_ORDER）の次へ。まだ無い章は仮のカード
func next_chapter(cur: String):
	_save_settings()
	Order.go(self, cur)

func to_chapter(p: String):
	if leaving: return
	_save_settings()
	Title.save_progress(p)
	SCENE = "house"; NEXT_PLAY = p
	_cut_away()

# the cover at once, the sound out under it, and then the next scene (2026-12-25, Hush)
func _cut_away():
	_cover(); leaving = true
	set_process_unhandled_input(false); set_process_input(false)
	if player: player.move_enabled = false; player.look_enabled = false
	if story and is_instance_valid(story): (story as Node).set_process(false); (story as Node).set_process_unhandled_input(false); (story as Node).set_process_input(false)
	if DisplayServer.get_name() != "headless": await get_tree().create_timer(HUSH_OUT + 0.08).timeout
	get_tree().reload_current_scene()

# 試作125 (ユーザー「21時のカードの前、一瞬何かが写る」): between one chapter and the next the screen held the last frame
# of the old one, or showed the new one before its card. The card's paper over everything until the next scene draws its own
func _cover():
	_keep_used()
	if COVER != null and is_instance_valid(COVER): return   # (title_card)
	var layer := CanvasLayer.new(); layer.layer = 100; get_tree().root.add_child(layer)
	var c := ColorRect.new(); c.color = CARD_BG; c.set_anchors_preset(Control.PRESET_FULL_RECT); c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(c)
	COVER = layer
static var COVER: CanvasLayer = null

func to_night(from_story := false):
	_save_settings()
	if from_story: Title.save_progress("door")
	SCENE = "night"
	FROM_STORY = from_story
	_cut_away()

# 試作92: the whole house was heavy. 3586 cedar meshes (14M of the 16M triangles) were drawn from every room, and
# again for each shadowed lamp. Inside, the house's own walls and floors now hide what is behind them (occlusion
# culling: one box per wall piece of scene.json, its window and door holes left open, so the woods still show through a
# window); far cedars cast no shadow. NOOCC=1 / --noocc for the old way.
func _later_seen(n: Node):
	_seen_all.call_deferred(weakref(n))
func _seen_all(r: WeakRef):
	var n: Node = r.get_ref()
	if n == null: return
	for g in [n] + n.find_children("*", "GeometryInstance3D", true, false):
		if g is GeometryInstance3D: (g as GeometryInstance3D).ignore_occlusion_culling = true
func _house_cheaper():
	# --lite=…: the check movie on a machine without a GPU (a software renderer draws the 14 million triangles of the
	# cedars every frame). Letters: t no trees, f no volumetric fog, s only the sun and the nearest lamps throw shadows
	var lite := String(ARGS.get("lite", ""))
	if lite.contains("t"):
		for mi in S.env_node.find_children("ext_sugi*", "MeshInstance3D", true, false): mi.visible = false
	if lite.contains("f") and env: env.volumetric_fog_enabled = false
	if lite.contains("s"):
		for k in lights:
			if lights[k] is OmniLight3D: lights[k].shadow_enabled = false
	if ARGS.has("noocc"): return
	get_viewport().use_occlusion_culling = true
	var n := 0
	# 試作98 (ユーザー「外、このへん描画が崩れる」, by the back porch): the outside's unseen walls (the back stair's open
	# sides, the porch rail, the walls round where one may go) became occluders too, and hid the house and the woods
	# behind them: the sky showed where the foundation was. Only the house's own walls and floors hide things
	var g0: Array = S.gi_box[0] if S.has("gi_box") else [-1e9, -1e9]; var g1: Array = S.gi_box[1] if S.has("gi_box") else [1e9, 1e9]
	for b in S.boxes:
		if b.has("door") or b.has("ramp") or b.has("times"): continue
		if b.c[0] < g0[0] or b.c[0] > g1[0] or b.c[1] < g0[1] or b.c[1] > g1[1]: continue
		var sz: Array = b.s
		var thin: float = minf(minf(sz[0], sz[1]), sz[2])
		var area: float = sz[0] * sz[1] * sz[2] / maxf(thin, 0.001)
		if thin > 0.2 or area < 0.25: continue   # walls and floors only, not furniture
		var oc := OccluderInstance3D.new(); var bo := BoxOccluder3D.new()
		bo.size = Vector3(sz[0], sz[2], sz[1]) * 0.98   # a hair inside the wall: never hides the wall's own face
		oc.occluder = bo; oc.position = b2g(b.c); add_child(oc); n += 1
	# 試作310 の感想 #25（ユーザー「三脚の描画が遅れて出てきて（立つ場所によって脚一本だったりする）」）: the occlusion buffer is
	# coarse, and a thin leg standing on the floor was taken as behind it from the stair (each leg is its own mesh). The crew's
	# gear is small and few: never culled by the occluders
	var gear := 0
	for mi in S.env_node.find_children("*", "GeometryInstance3D", true, false):
		var nm := String(mi.name)
		for pre in ["tpd_", "vcam_", "lcd", "recled", "ledface", "fresnel", "fres_", "barndoor", "yoke", "cs", "tapebox", "cable"]:
			if nm.begins_with(pre): (mi as GeometryInstance3D).ignore_occlusion_culling = true; gear += 1; break
	print("house gear never occluded %d" % gear)
	# 2026-12-23（ユーザー「視点を変えると、階段のテープが消える」）: the roll of tape on the stair, 10 cm wide behind a baluster, went the
	# same way as the tripod's legs. So nothing small in the house is hidden by the walls' boxes, nor what a scene adds later
	var small := 0
	for o in S.env_node.find_children("*", "GeometryInstance3D", true, false):
		var gi := o as GeometryInstance3D
		if gi.ignore_occlusion_culling or String(gi.name).begins_with("ext_") or String(gi.name).begins_with("env_static"): continue
		var bb: AABB = gi.global_transform * gi.get_aabb()
		if bb.get_longest_axis_size() < 1.3: gi.ignore_occlusion_culling = true; small += 1
	print("house small things never occluded %d" % small)
	child_entered_tree.connect(_later_seen)
	var far := 0
	for mi in S.env_node.find_children("ext_sugi*", "MeshInstance3D", true, false):
		if Vector2(mi.global_position.x, mi.global_position.z).length() > 28.0:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; far += 1
	# the lamps' shadows are drawn every frame over the whole joined house (env: 1.1M triangles, one object, never
	# culled by room), six times for each shadowed lamp: only lamps within 9 m of the eye cast shadows now
	var fl := 0
	for k in lights:
		var l = lights[k]
		if l is OmniLight3D or l is SpotLight3D:
			if not l.shadow_enabled: continue
			if (l is OmniLight3D and l.omni_range < 1.5): l.shadow_enabled = false; continue   # a glow of a metre throws no shadow worth six passes
			l.distance_fade_enabled = true; l.distance_fade_begin = 40.0; l.distance_fade_length = 5.0; l.distance_fade_shadow = 9.0; fl += 1
	print("house occluders %d, cedars without shadow %d, lamps with near shadows only %d" % [n, far, fl])

# 2026-11-13 重さ（scripts/perf.gd）：書き出した版で遊ぶときだけ（--perf で試せる）。確認の画・通しでは動かない
var perf: Node
func _perf(checking0: bool):
	var on := (OS.has_feature("template") or ARGS.has("perf")) and not checking0 and not "--demo" in OS.get_cmdline_user_args()
	if not on: return
	perf = get_tree().root.get_node_or_null("Perf")
	if perf == null:
		perf = load("res://scripts/perf.gd").new(); perf.name = "Perf"; get_tree().root.add_child.call_deferred(perf)
		await get_tree().process_frame
	var w: String = {"ch0": "序章 5時", "ch1": "第1章 夕方", "h21": "第2章 21時・22時", "door": "第2章 23時の扉", "ch4": "第4章 3時半", "ch11": "第11章 テープ"}.get(play, "")
	if w == "": w = ("第2章 20時" if ch2_house else "家 " + String(TIME_LABEL.get(TIME, TIME))) if SCENE == "house" else SCENE
	perf.set_main(self, w)

# 2026-11-14 重さ（試作120 の重さの記録：第4章 338ms・第11章 301ms）：家は 1.1M 三角形の一つの物で、影を落とす明かり1つごとに
# 家じゅうを描き直す（点の光は6面）。第4章は影の明かりが20、描く量の8倍を影に使っていた。第11章はテレビの中の映像の
# ために家じゅうの影を計算していた。影は、目（shadow_eye の印があればそのカメラ）に近い明かり shadow_n 個だけに落とす。
# 太陽・月（DirectionalLight3D）は別。--allshadows で前のまま。
var shadow_n := 4
var _sb_t := 0.0
# 2026-12-01（ユーザー、試作303「部屋の明るさが立つ場所によって変わる」「立ち位置で部屋の明るさが変わる。これ系のバグ、全体で
# 洗いたい」、夕方の廊下と1時の2階の廊下。127・166・175・232・298 に続いて）: the budget below chose its lamps (which keep
# their shadow, which go out unseen) from the eye's own place, so a step in the same hall changed the room's light. It
# chooses from the room the eye is in: every place in a room sees the house lit the same; the light changes only through
# a door. Rooms by the plan (blender/house4.py F1_WALLS, F2_WALLS, B1): living and dining are one (the wide opening)
const ROOMS_1F := [[0.0, 0.0, 4.0, 8.0], [4.0, 0.0, 6.0, 8.0], [6.0, 0.0, 10.0, 3.6], [6.0, 3.6, 10.0, 8.0]]
const ROOMS_2F := [[0.0, 0.0, 4.0, 4.2], [0.0, 4.2, 4.0, 8.0], [4.0, 0.0, 6.0, 8.0], [6.0, 0.0, 10.0, 4.2], [6.0, 4.2, 10.0, 8.0]]
const ROOMS_B1 := [[4.0, 1.0, 10.0, 7.0]]
func _room_anchor(e: Vector3) -> Vector3:
	if SCENE != "house" or ARGS.has("eyebudget"): return e
	var px := e.x + 4.8; var py := e.z + 6.3
	var rooms: Array = ROOMS_B1 if e.y < -0.6 else (ROOMS_2F if e.y > 1.9 else ROOMS_1F)
	var fy := -2.45 if e.y < -0.6 else (2.75 if e.y > 1.9 else 0.0)
	for r in rooms:
		if px >= r[0] and px <= r[2] and py >= r[1] and py <= r[3]:
			var ax: float = 4.5 if r[0] == 4.0 and r[2] == 6.0 else (r[0] + r[2]) * 0.5   # the hall: west of the stair, not in it
			return Vector3(ax - 4.8, fy + 1.5, (r[1] + r[3]) * 0.5 - 6.3)
	return e

# 2026-12-25（ユーザー、試作360 #16「一気に明るくなるのはおかしい（こういうのないか全体点検）」、23時の台所）: a lamp put out or lit by the budget
# went in one frame. It comes and goes over a second (the engine's distance fade, set by hand, so the scenes' own light_energy is
# left alone); at a cut (the eye jumps) at once
const LAMP_FADE := 0.9
var _lf := {}          # light -> 0..1, on its way
var _lf_eye := Vector3.INF
func _lamp_fade_set(l: Light3D, k: float):
	var cam := get_viewport().get_camera_3d()
	if not l.has_meta("df"): l.set_meta("df", [l.distance_fade_enabled, l.distance_fade_begin, l.distance_fade_length, l.distance_fade_shadow])
	if k >= 1.0 or cam == null: _lamp_fade_off(l); return
	l.distance_fade_enabled = true; l.distance_fade_length = 1.0; l.distance_fade_shadow = 100.0
	l.distance_fade_begin = cam.global_position.distance_to(l.global_position) - (1.0 - k)
func _lamp_fade_off(l: Light3D):   # its own distance fade back, where it has one
	var f: Array = l.get_meta("df", [])
	if f.is_empty(): return
	l.distance_fade_enabled = f[0]; l.distance_fade_begin = f[1]; l.distance_fade_length = f[2]; l.distance_fade_shadow = f[3]; l.remove_meta("df")
func _lamp_fades(dt: float):
	for l in _lf.keys():
		if not is_instance_valid(l): _lf.erase(l); continue
		var want: float = l.get_meta("lit", 1.0); var k: float = move_toward(float(_lf[l]), want, dt / LAMP_FADE)
		_lf[l] = k
		if k == want:
			_lf.erase(l); _lamp_fade_off(l)
			l.light_cull_mask = int(l.get_meta("mask")) if want > 0.0 else 0
		else: l.light_cull_mask = int(l.get_meta("mask")); _lamp_fade_set(l, k)

func _shadow_budget(dt: float):
	if not _lf.is_empty(): _lamp_fades(dt)
	_sb_t -= dt
	if _sb_t > 0.0 or ARGS.has("allshadows"): return
	_sb_t = 0.25
	var eye: Node3D = get_meta("shadow_eye") if has_meta("shadow_eye") and is_instance_valid(get_meta("shadow_eye")) else get_viewport().get_camera_3d()
	if eye == null: return
	var e := _room_anchor(eye.global_position)
	var cut: bool = _lf_eye == Vector3.INF or _lf_eye.distance_to(eye.global_position) > 1.5 or ARGS.has("nolampfade")
	_lf_eye = eye.global_position
	var cand: Array = []
	# 2026-12-02（ユーザー、試作310「立つ位置で光が変わる」、4時半の二階の寝室の戸口と居間、#4・#7・#37）: the dawn through the east and
	# south windows (times.py dawn_*: spots outside, the boards' bars their shadows) took places in the budget like lamps, and
	# from the next room they went past it and out: the bedroom's floor lit or not by which side of its door she stood. The
	# dawn is the daylight of 4:30: every one of them keeps its light and its shadow (static, so their shadow maps are drawn
	# once and kept); the budget is for the lamps
	if TIME == "t0430" and not has_meta("dawn_own"):
		set_meta("dawn_own", true)
		for k in lights:
			if String(k).begins_with("dawn_") and is_instance_valid(lights[k]): (lights[k] as Light3D).set_meta("own_shadow", true); (lights[k] as Light3D).shadow_enabled = true
	for l in find_children("*", "Light3D", true, false):
		if l is DirectionalLight3D or l.has_meta("own_shadow"): continue
		if not l.has_meta("want_shadow"): l.set_meta("want_shadow", l.shadow_enabled)
		if not l.get_meta("want_shadow"): continue
		if not l.is_visible_in_tree() or l.light_energy <= 0.0: l.shadow_enabled = false; continue
		var r: float = l.omni_range if l is OmniLight3D else l.spot_range
		var rank: float = l.global_position.distance_to(e) - 0.5 * r
		# 試作277（ユーザー「立つ位置によってりんご箱に当たる光が違う」、夕方）: the crew's key light (the fresnel on the mark and
		# the apple box) is the set's light: it is never the one cut for the budget
		if l == lights.get("fresnel_key"): rank -= 1000.0
		# 2026-11-29（ユーザー、試作300「真琴の懐中電灯、切れている瞬間がある」、3時半の台所）: a torch in someone's hand went past
		# the budget as she walked (最低: two shadows) and, out of the rays' sight, out. The torches people carry come first
		for te in torches:
			if te[0] == l: rank -= 500.0; break
		cand.append([rank, l])
	cand.sort_custom(func(a, b): return a[0] < b[0])
	# 試作175 A3（ユーザー「場所によって、明るさが変わってしまっている」、第1章 夕方、127・166 に続いて3度目）: at (4.45, 5.2) the
	# living room's lamp was past the budget but in sight through the door, so it kept its light without its shadow and lit
	# the hall through the walls (brightness 95); a step on (5.5) it went out of sight and out (45). At dusk the daylight
	# is the light: a lamp past the budget is out whether seen or not, and the lamps in sight take the shadows first
	# 2026-11-27（ユーザー赤字 #34「ここライトが点いたり消えたりするのやめる」、行きの車から家を見る所）: from the car the house's lamps
	# went in and out of the budget and of sight (the rays through the windows) every few metres. Seen from outside, every lamp
	# stays lit (its light through a wall falls only in rooms nobody is in)
	var outside: bool = play == "ch1car"
	var dusk_cut: bool = TIME == "dusk" and not ARGS.has("duskleak") and not outside
	var space0 := get_world_3d().direct_space_state
	if dusk_cut and space0:
		for c in cand:
			var lc: Light3D = c[1]
			var to0 := lc.global_position + (e - lc.global_position).normalized() * minf(0.4, e.distance_to(lc.global_position) * 0.5)
			var q0 := PhysicsRayQueryParameters3D.create(e, to0); q0.collide_with_areas = false
			var seen0 := space0.intersect_ray(q0).is_empty()
			# 2026-11-28（感想8）: one ray to the lamp itself caught the door's head from the living room, and the dining room went
			# dark. As at night: the lamp, or the light it throws (four points round it at half its reach, on its side of the walls)
			if not seen0 and not ARGS.has("duskcut4"):
				var r0: float = (lc.omni_range if lc is OmniLight3D else lc.spot_range) * 0.5
				for off in [Vector3(r0, 0, 0), Vector3(-r0, 0, 0), Vector3(0, 0, r0), Vector3(0, 0, -r0)]:
					var ql0 := PhysicsRayQueryParameters3D.create(lc.global_position, to0 + off); ql0.collide_with_areas = false
					if not space0.intersect_ray(ql0).is_empty(): continue
					var qe := PhysicsRayQueryParameters3D.create(e, to0 + off); qe.collide_with_areas = false
					if space0.intersect_ray(qe).is_empty(): seen0 = true; break
			if not seen0 and c[1] != lights.get("fresnel_key"): c[0] += 1000.0
		cand.sort_custom(func(a, b): return a[0] < b[0])
	# 試作125 (ユーザー「壁を通って明るくなってるやつ、他にもないか点検して」): a lamp left without its shadow lights
	# through walls and floors (the lowest quality, with one shadow, lit every room about half again). Past the budget,
	# a lamp the eye cannot see (the house's walls between, by a ray) is put out (its cull mask) until it is near again;
	# one in sight keeps its light, without the shadow
	var space := get_world_3d().direct_space_state if not ARGS.has("leak") and not outside else null
	# 試作232（ユーザー「場所によって光が変わる」、23時の台所、4度目）: one ray to the lamp was stopped by a person (Makoto
	# before the candle) or a door's edge, and the kitchen went from candlelight to blue with a step. The rays pass people,
	# go to the lamp and to four points round it at half its reach (the light it throws, not the flame alone), and a lamp
	# once seen stays lit a second (no blinking at an edge)
	var ex: Array = []
	for k in CHARS:
		if S.has(k + "_col") and S[k + "_col"] is CollisionObject3D: ex.append((S[k + "_col"] as CollisionObject3D).get_rid())
	if player is CollisionObject3D: ex.append((player as CollisionObject3D).get_rid())
	var now_s := Time.get_ticks_msec() / 1000.0
	# (a carried torch takes its place first, and one more place is made for it: the lamps keep theirs, and the rooms do not
	# brighten through the walls when it comes near. 3時半 the torch and the room's light changed together: 試作300 #5)
	var sn := shadow_n
	for te in torches:
		if is_instance_valid(te[0]) and (te[0] as Light3D).is_visible_in_tree() and cand.any(func(c): return c[1] == te[0]): sn += 1; break
	for i in cand.size():
		var l: Light3D = cand[i][1]
		l.shadow_enabled = i < sn
		if not l.has_meta("mask"): l.set_meta("mask", l.light_cull_mask)
		var on := true
		# 2026-11-28（試作298の感想8「ここだと暗いけど、ここだと明るい。後者に合わせて」、夕方の食堂）: from the living room the
		# dining room's lamp, in sight through the door, was the fifth and went out: the room was dark from there and lit inside
		# it. At dusk the lamps in sight (the ray found them) all keep their light and their shadow; only the unseen ones go out
		# 2026-11-29（試作300 の重さの記録「家 十七時半 最低 23fps」、298 は 54fps）: every lamp in sight with its own shadow
		# was the cost. The ones past the budget keep their light (感想8 holds) but cast no shadow, as before
		if i >= sn and dusk_cut: on = float(cand[i][0]) < 500.0 and not ARGS.has("duskcut4"); l.shadow_enabled = false
		elif i >= sn and space:
			var to := l.global_position + (e - l.global_position).normalized() * minf(0.4, e.distance_to(l.global_position) * 0.5)   # short of the lamp: not its own shade's or table's column
			var r2: float = (l.omni_range if l is OmniLight3D else l.spot_range) * 0.5
			on = false
			for off in [Vector3.ZERO, Vector3(r2, 0, 0), Vector3(-r2, 0, 0), Vector3(0, 0, r2), Vector3(0, 0, -r2)]:
				if off != Vector3.ZERO:   # a point the lamp itself lights (not one through its own room's wall)
					var ql := PhysicsRayQueryParameters3D.create(l.global_position, to + off); ql.collide_with_areas = false; ql.exclude = ex
					if not space.intersect_ray(ql).is_empty(): continue
				var q := PhysicsRayQueryParameters3D.create(e, to + off)
				q.collide_with_areas = false; q.exclude = ex
				if space.intersect_ray(q).is_empty(): on = true; break
				# and from where she really stands: a room seen through its open door is lit before she is in it (試作360 #16)
				if e != eye.global_position:
					q.from = eye.global_position
					if space.intersect_ray(q).is_empty(): on = true; break
			if on: l.set_meta("seen_t", now_s)
			elif now_s - float(l.get_meta("seen_t", -10.0)) < 1.0: on = true
		var lit := 1.0 if on else 0.0
		if cut or not l.has_meta("lit"):
			_lf.erase(l); _lamp_fade_off(l); l.light_cull_mask = int(l.get_meta("mask")) if on else 0
		elif lit != float(l.get_meta("lit")) and not _lf.has(l): _lf[l] = 1.0 - lit
		l.set_meta("lit", lit)
	if ARGS.has("sbdbg"):
		var nm := {}
		for k in lights: nm[lights[k]] = k
		var row := []
		for c in cand: row.append("%s%s%s" % [nm.get(c[1], "?"), "*" if c[1].shadow_enabled else "", "" if c[1].light_cull_mask != 0 else "-"])
		var txt := " ".join(row)
		if txt != String(get_meta("sbdbg_last", "")): set_meta("sbdbg_last", txt); print("SB ", e, " ", txt)

# 2026-11-14（ユーザー「4章以降が重い」、重さの記録：第1章も最低で重い）: the cedar wood round the clearing is 1793 trees, about
# 15 million triangles, every one drawn in every frame (Godot does not know the near ones hide the far). Beyond this many
# metres a tree is not drawn: from the clearing the trunks and the haze close the wood up well before it
# (outside.py sugi_stand r1 130 m). 低 and 最低 draw less of it
const TREE_FAR_HIGH := 70.0
const TREE_FAR_LOW := 50.0
var tree_far := -1.0
func trees_far(d: float):
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--treefar="): d = float(a.substr(10))
	if d == tree_far: return
	tree_far = d
	for g in get_tree().root.find_children("ext_sugi*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).visibility_range_end = d

# 2026-11-27（ユーザー赤字 #451・#472・#528「地面、雪が積もっているように見える」、2時の監督・去年の21時半と2時）: under the car's
# lamps and the camera's light the wet ground and its leaves printed as bare paper. In the night times outside they are a
# darker earth and dull (no wet shine)
const GROUND_DARK_TIMES := ["t02", "y21", "y02"]
func _night_ground():
	if not TIME in GROUND_DARK_TIMES and not ARGS.has("darkground"): return
	var done := {}; var n := 0
	for mi in S.env_node.find_children("ext_*", "MeshInstance3D", true, false):
		var nm := String(mi.name)
		if not (nm.contains("ground") or nm.contains("litter") or nm.contains("gravel") or nm.contains("drive")): continue   # (レビュー8) ext_drive: the gravel drive under Kiryu's light printed as paper
		var m3 := mi as MeshInstance3D
		for i in m3.get_surface_override_material_count():
			var m: Material = m3.get_active_material(i)
			if m is StandardMaterial3D:
				if not done.has(m):
					var d := (m as StandardMaterial3D).duplicate() as StandardMaterial3D
					# 2026-12-05（決定事項、レビュー8「夜の外の土を、夏の土に」）: not a darker grey but wet summer earth: dark, and warm
					# (the warm plate takes it where a lamp reaches: fine orange dots in the blue), dull. White is left to the puddles
					# 2026-12-11（ユーザー、試作321 #25「2時の外、ちょっと真っ暗すぎる」）: at 2時 (Kiryu's finder, its gain up) a step lighter
					var gk := Color(2.9, 2.2, 1.55) if TIME == "t02" and not ARGS.has("oldground") else Color(0.56, 0.4, 0.27)
					d.albedo_color = d.albedo_color * gk; d.roughness = 0.9; d.metallic_specular = 0.12
					done[m] = d
					if not ARGS.has("flatground"): done[m] = _ground_mat(d, nm)
				m3.set_surface_override_material(i, done[m]); n += 1
			elif m is ShaderMaterial and not done.has(m):
				print("night ground: ", nm, " is a ShaderMaterial (", (m as ShaderMaterial).shader.resource_path, ")"); done[m] = m
	print("night ground: %d surfaces darker" % n)
	# 2026-12-11（ユーザー、試作321 #28「この白いやつなんだろう。直す」、去年の夏の二時）: the puddles printed as white flat cards
	# on last summer's dry ground. That summer had no rain: no puddles (件 8 already kept its ground dry)
	# 2026-12-23（ユーザー、試作349「この白い塊はなんだろう」、2時のポーチの外）: the same cards again, on the storm's night: the camera's
	# gain and the print lift their held sky to paper. At 2時 the wet ground itself has its wet patches and ruts (GROUND_SH): no cards
	if not TIME.begins_with("y") and (TIME != "t02" or ARGS.has("puddles")): _puddles()

# 2026-12-10（レビューで採った件 8「夜の外の地面」）: one even mud read as a flat sheet (and in the print as snow). The
# surface is broken up: along the drive and the road two ruts where the wheels go (darker, and on the storm's night water
# lies in them), and on the storm's night (二時) wet patches of the open ground that take the lamps as long vertical
# streaks running toward the eye, as wet ground at night does. Last summer's nights (y21, y02) the earth is dry: no
# streaks, the ruts only darker. --flatground for the even mud as it was
const GROUND_SH := """shader_type spatial;
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform bool has_tex = false;
uniform sampler2D ntex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform bool has_n = false;
uniform float nscale = 1.0;
uniform vec4 col : source_color = vec4(1.0);
uniform vec3 uvs = vec3(1.0); uniform vec3 uvo = vec3(0.0);
uniform float storm = 0.0;
uniform float strip_uv = 0.0;     // the drive's and the road's UV: x is the offset across in m / strip_uv
varying vec3 wp;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { UV = UV * uvs.xy + uvo.xy; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 a = col.rgb * (has_tex ? texture(tex, UV).rgb : vec3(1.0));
	float rut = 0.0;
	if (strip_uv > 0.0) {
		float lat = abs((UV.x - uvo.x) / max(uvs.x, 1e-4) * strip_uv);
		float wob = 0.06 * (n(wp.xz * 0.7) - 0.5);
		rut = 1.0 - smoothstep(0.10, 0.19, abs(lat - 0.74 + wob));
	}
	float patch = smoothstep(0.52, 0.66, n(wp.xz * 0.45) * 0.7 + n(wp.xz * 1.9) * 0.3);
	float wet = storm * max(patch, rut);
	a *= mix(1.0, 0.72, rut);            // the ruts: pressed, darker
	a *= mix(1.0, 0.62, wet);            // wet earth darkens
	ALBEDO = a;
	ROUGHNESS = mix(0.9, 0.13, wet);
	SPECULAR = mix(0.12, 0.55, wet);
	if (has_n) { NORMAL_MAP = texture(ntex, UV).rgb; NORMAL_MAP_DEPTH = nscale * (1.0 - 0.8 * wet); }
}
"""
var ground_sh: Shader
func _ground_mat(d: StandardMaterial3D, nm: String) -> Material:
	if ground_sh == null: ground_sh = Shader.new(); ground_sh.code = GROUND_SH
	var g := ShaderMaterial.new(); g.shader = ground_sh
	g.set_shader_parameter("col", d.albedo_color)
	if d.albedo_texture: g.set_shader_parameter("tex", d.albedo_texture); g.set_shader_parameter("has_tex", true)
	if d.normal_enabled and d.normal_texture:
		g.set_shader_parameter("ntex", d.normal_texture); g.set_shader_parameter("has_n", true); g.set_shader_parameter("nscale", d.normal_scale)
	g.set_shader_parameter("uvs", d.uv1_scale); g.set_shader_parameter("uvo", d.uv1_offset)
	g.set_shader_parameter("storm", 1.0 if TIME == "t02" or ARGS.has("stormground") else 0.0)
	g.set_shader_parameter("strip_uv", 2.0 if nm.contains("drive") else (4.0 if nm.contains("road") else 0.0))
	return g

# (レビュー8) puddles in the mud: only they print white, the sky and the lamps in them. Flat soft-edged discs laid on the
# ground where it is level (a ray down onto it), within 45 m of the house, seeded (the same every time)
const PUDDLE_SH := """shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
uniform float seed = 0.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233)) + seed) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q) + 0.35 * (n(UV * 4.0) - 0.5) + 0.15 * (n(UV * 11.0) - 0.5);
	if (r > 1.0) discard;
	if (r > 0.82) {   // 2026-12-10（件 8）: the edge, mud soaked dark and glossy round the water (it breaks the even ground)
		float e = smoothstep(1.0, 0.86, r);
		if (h(FRAGCOORD.xy * 0.731) > e) discard;   // its outer edge thinned in a dither (it stays in the opaque pass)
		ALBEDO = vec3(0.035, 0.026, 0.018); ROUGHNESS = 0.3; SPECULAR = 0.4;
	} else {
	ALBEDO = vec3(0.02, 0.025, 0.03);
	ROUGHNESS = 0.04; METALLIC = 0.0; SPECULAR = 1.0;
	EMISSION = vec3(0.075, 0.085, 0.105) * (0.6 + 0.4 * smoothstep(0.82, 0.4, r));   // the sky's light held in the water: a little lighter than the mud, not paper (a lamp's glint on it is)
	}
}
"""
func _puddles():
	for _i in 3: await get_tree().physics_frame
	var space := get_world_3d().direct_space_state
	var rng := RandomNumberGenerator.new(); rng.seed = 8113
	var sh := Shader.new(); sh.code = PUDDLE_SH
	var put := 0
	for i in 400:
		if put >= 90: break
		var a := rng.randf() * TAU; var r := lerpf(3.0, 34.0, pow(rng.randf(), 1.6))   # most of them near the house, where the lamps and the camera are
		var at := Vector3(cos(a) * r, 40.0, sin(a) * r - 2.0)
		var q := PhysicsRayQueryParameters3D.create(at, at - Vector3(0, 80, 0))
		var hit := space.intersect_ray(q)
		if hit.is_empty() or (hit.normal as Vector3).y < 0.97: continue
		var col := hit.collider as Node
		if col == null or not (String(col.name).contains("ground") or String(col.get_parent().name).contains("ground") or String(col.get_parent().name).contains("gravel")): continue
		var mi := MeshInstance3D.new(); var pm := PlaneMesh.new()
		var w := rng.randf_range(0.45, 1.5) * 1.22; pm.size = Vector2(w, w * rng.randf_range(0.45, 0.85)); mi.mesh = pm   # (件 8) 22% more for the soaked rim
		var m := ShaderMaterial.new(); m.shader = sh; m.set_shader_parameter("seed", float(i) * 1.7); mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		add_child(mi); mi.global_position = (hit.position as Vector3) + Vector3(0, 0.012, 0); mi.rotation.y = rng.randf() * TAU
		put += 1
	print("night ground: %d puddles" % put)

func _quality(high: bool):
	quality_high = high
	trees_far(TREE_FAR_HIGH if high else TREE_FAR_LOW)
	shadow_n = 4 if high else 2
	var vp := get_viewport()
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR if high else Viewport.SCALING_3D_MODE_FSR
	vp.scaling_3d_scale = 1.0 if high else 0.6
	RenderingServer.environment_set_volumetric_fog_volume_size(96 if high else 48, 96 if high else 48)
	for k in lights: if lights[k] is Light3D and lights[k].shadow_enabled: lights[k].shadow_blur = 1.0 if high else 0.5
	# 試作92: 低 also draws each lamp's shadow in two passes instead of six, and the moon's in two splits
	for k in lights:
		var l = lights[k]
		if l is OmniLight3D: l.omni_shadow_mode = OmniLight3D.SHADOW_CUBE if high else OmniLight3D.SHADOW_DUAL_PARABOLOID
		elif l is DirectionalLight3D: l.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if high else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS

# The right arm while he carries the planks: hanging at his side, elbow a little bent and back, the hand just before the
# hip (two-bone reach, as fps.gd's Hold). Target in the pelvis's rest frame: x his left, y up, z forward.
# It also lays the bundle in the hand: the skeleton gives the posed hand only here (after the modifiers it is set back).
class CarryArm extends SkeletonModifier3D:
	var bundle: Node3D
	const WRIST := Vector3(-0.255, 0.80, 0.06)
	const POLE := Vector3(-0.35, 0.0, -0.75)
	func _process_modification():
		var sk := get_skeleton()
		if sk == null: return
		var ua := sk.find_bone("upperarm_r"); var la := sk.find_bone("lowerarm_r"); var ha := sk.find_bone("hand_r"); var pv := sk.find_bone("pelvis")
		if ua < 0 or la < 0 or ha < 0 or pv < 0: return
		var t: Vector3 = (sk.get_bone_global_pose(pv) * sk.get_bone_global_rest(pv).affine_inverse()) * WRIST
		var sp := sk.get_bone_global_pose(ua).origin
		var l1 := sp.distance_to(sk.get_bone_global_pose(la).origin); var l2 := sk.get_bone_global_pose(la).origin.distance_to(sk.get_bone_global_pose(ha).origin)
		var n := t - sp; var d := minf(n.length(), l1 + l2 - 0.005); n = n.normalized()
		var a := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
		var pole := (POLE - n * POLE.dot(n)).normalized()
		var elbow := sp + n * a + pole * sqrt(maxf(l1 * l1 - a * a, 0.0))
		var g1 := sk.get_bone_global_pose(ua)
		sk.set_bone_global_pose(ua, Transform3D(Basis(Quaternion((sk.get_bone_global_pose(la).origin - sp).normalized(), (elbow - sp).normalized())) * g1.basis, g1.origin))
		var g2 := sk.get_bone_global_pose(la)
		sk.set_bone_global_pose(la, Transform3D(Basis(Quaternion((sk.get_bone_global_pose(ha).origin - g2.origin).normalized(), (sp + n * d - g2.origin).normalized())) * g2.basis, g2.origin))
		# the hand in line with the forearm, palm in toward his leg (as at rest)
		var g3 := sk.get_bone_global_pose(ha); var r3 := sk.get_bone_global_rest(ha); var rl := sk.get_bone_global_rest(la)
		var fore := sk.get_bone_global_pose(la).basis * rl.basis.inverse()
		sk.set_bone_global_pose(ha, Transform3D(fore * r3.basis, g3.origin))
		# the fingers closed round the planks' top edge (the clip has them open): each joint bent in toward the palm
		var palm := (fore * Vector3(1, 0, 0)).normalized()
		for fn in ["index", "middle", "ring", "pinky", "thumb"]:
			for j in [1, 2, 3]:
				var bi := sk.find_bone("%s_0%d_r" % [fn, j])
				if bi < 0: continue
				var ch := sk.find_bone("%s_0%d_r" % [fn, j + 1]) if j < 3 else -1
				var g := sk.get_bone_global_pose(bi)
				var tip: Vector3 = sk.get_bone_global_pose(ch).origin if ch >= 0 else g.origin + (g.origin - sk.get_bone_global_pose(sk.get_bone_parent(bi)).origin)
				var fd := (tip - g.origin).normalized()
				var ax := fd.cross(palm)
				if ax.length() < 0.01: continue
				var ang := deg_to_rad(-35.0 if fn == "thumb" else [0.0, 45.0, 55.0, 40.0][j])
				sk.set_bone_global_pose(bi, Transform3D(Basis(ax.normalized(), ang) * g.basis, g.origin))
		if bundle == null or not bundle.visible: return
		var hr: Vector3 = sk.global_transform * sk.get_bone_global_pose(ha).origin
		var f := sk.global_basis * Vector3(0, 0, 1); f.y = 0.0
		if f.length() < 0.01: return
		f = f.normalized()
		var x := (f * cos(deg_to_rad(-4.0)) + Vector3.UP * sin(deg_to_rad(-4.0))).normalized()
		var side := x.cross(Vector3.UP).normalized()
		# the planks on edge side by side at his flank, gripped near their middle, the top edge in the palm
		bundle.global_basis = Basis(x, side, x.cross(side))
		bundle.global_position = hr + Vector3.DOWN * 0.095 - bundle.global_basis * Vector3(0.0, 0.045, 0.0)
