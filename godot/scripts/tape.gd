## ステップ D：第11章「再生」。数か月後、澪が手すりのカメラのテープを初めて再生する（docs/企画書.md「テープ再生（第11章）」）。
## fps.gd（第4章）と同じ夜を、同じ秒で、誰も操作しないまま走らせ、手すりの上の小さいカメラから撮った画をテレビに映す。
## 台詞は story/ch11.txt。
##
## A dark room, a television on the floor, the deck under it. E on the deck plays the tape; nothing else happens until
## she does. The picture is the wide frame Kiryu drew at dusk: the whole hall, the front door, and one hurt person
## walking in. Mio herself stands just under the camera, out of the frame; what comes into it from her side is the
## tripod. The tracking is off: the picture tears and the words drop out, as the radio's did at eight (第2章). Right
## mouse puts her hand on the tracking knob and the mouse turns it, the radio's own handling; this time the words come.
## What Natsuki says is written with her name. In 第4章 the same seconds were （うめき声）.
## When the tape runs out the view goes down to the deck's two keys, 録画 and 取り出し, and cuts to black.
extends "res://scripts/fps.gd"

const ROOM := Vector3(0.0, -40.0, 0.0)     # far under the house: nothing of the night reaches it
const TV_C := Vector3(0.0, 0.62, 0.0)      # the middle of the screen (room metres)
const SCR := Vector2(0.44, 0.33)           # a 21-inch tube, 4:3
const EYE := Vector3(0.0, 0.66, 0.74)      # she sits on the floor before it
const NIGHT_AT := 4.0                      # the tape's 0 s is the night's 4 s (ch4.txt)
const HIT_LAG := 0.4                       # a blow lands this long after it starts (fps.gd _swing)
enum {ROOM_WAIT, PLAYING, ENDED, BLACK}
var st := ROOM_WAIT
var vp: SubViewport
var tcam: Camera3D
var scr_mat: ShaderMaterial
var osd: Label
var osd_trk: Label
var stamp: Label
var glow: OmniLight3D
var knob: MeshInstance3D
var trk := 0.18                # the knob, 0..1
var on_knob := false
var tape_t := 0.0
var room_t := 0.0
var end_t2 := -1.0
var black_t := 0.0     # in the last black (2-10: ten seconds, then the title)
var went_title := false
const Title = preload("res://scripts/title.gd")
var card11: Control
var card11_t := 0.0   # 2026-11-20: no card (its question went to 証言 三)
var tline := {}                # the line being written: {lb, text, written, segs, n_all, n_clear}
var heard_clear := 0
var heard_all := 0
var tswing := -1.0
var tswings := 0
var tqueue := []       # swing_0330 (第4章で振った通り): [tape clock, "head"|"body"|"miss"], the first blow to her head at the script's strike
var tswing_what := "head"
var held_since := -1.0
var black2: ColorRect
var demo11 := false
# 2026-11-19 試作220（「第11章のラストショットを試す」）：the last shot. Before E the screen is never dark glass: she is
# looking down at the deck, and the set, if she looks up, is on the deck's blue. After the tape her eyes go down to the
# two keys; the set goes off; her eyes come back up to the dead glass, and in it, faint, is she.
#   --d11refl=a  the door behind her: in the glass she is a shape against the light, no face
#             b  the door at her left: half her face, as it is (真顔)
#             c  as b, and she sits a little to the right: her face at the glass's edge, cut by the mask
#             d  ユーザーの元の案：the set off, the picture cuts to her face from the set's side
var refl := "e"   # 2026-11-19 ユーザーの流れ（e）
var mio_n: Node3D
var rvp: SubViewport
var rcam: Camera3D
var look_cam: Camera3D
var off_t := -1.0
var seat_x := 0.0
var tv_glass := Vector2(1.0, 1.0)
# 2026-11-19（ユーザー「いずれにしてもカメラ横に振ったバージョンが見たい」）: --d11pan. After the set goes off the picture
# leaves her eyes: a camera on a tripod at her right, on the dead glass, pans across to her
var pan := false
# 2026-11-20 試作260（「第11章の最後のカットをB案で試す」、ユーザーの修正指示）: --d11b. The same cut, with: her eyes only rise
# to the lens about four seconds into the face (a blink before it, none after), the mouth closes as they rise, a small light in
# each eye; the deck's display lights her weakly from below and in front, the door at her left (screen right) is weaker; the
# dead glass is the teal solid and only her reflection, in blue; the set's going off is heard and seen; her finger stops over
# 録画 and 取り出し; no key help at the top of the picture. The face has no rig: its picture is drawn in steps
# (blender/face/mio_face_states.py, props/mio_face_states/) and the steps are put on its material.
var b11 := false
# 2026-11-20 17時23分 試作261 C（ユーザー）：--d11c. The light of A (the side light, the paper of her cheek, the shading as they
# were). From B only the eyes' rise and the closed mouth; the lid lower than B (between A and B, not wide); one small point of
# light in one eye; the reflection the dark glass of B, but her face back in it enough to read the eyes' and the nose's shadow;
# the hand where it hides neither key.
var c11 := false
# 2026-11-20 19時24分 試作262（ユーザー「修正指示 その2」）：--d11face=a|b|d. What is common to every face: the hand as near as B,
# its fingertip just over the gap between 録画 and 取り出し, neither word hidden, the fingers each readable; the glass as dark as C;
# the reflection between A and C (head and shoulders, the eyes' and nose's shadow faint, no half of the face lit); no key help.
# The face: a = A as it is, b = B as it is (its own light), d = A's light and shading with B's eyes and mouth, the lid between.
var face11 := ""
var d2def := false      # the D2 of 2026-11-21 is the cut by default (straight in front, a little closer)
var face_mat: StandardMaterial3D
var face_tex := {}
var face_now := ""
var deck_light: SpotLight3D
var finger: Node3D
var off_snd := false
# 2026-12-06 9時40分〜9時47分（決定事項、「最後のシーンを壁打ちする」）: after the tape, while she is faint in the dead glass, the
# player may press 巻き戻し (Ｒ, shown from the start with Ｆ; it works only once the tape has ended). Pressed: her eyes go down to the
# deck, the counter runs back and stops near 3:29, her finger stops over 再生 and 録画, black. Not pressed within eight seconds:
# the face from the set's side (D2) and its freeze, as before. Only the 巻き戻し key has the room's light on it meanwhile
const RW_RISE := 11.5          # end_t2: her eyes stay down on the deck after the set goes off (8.0), the 巻き戻し key alone lit; then up
const RW_OPEN := 13.5          # end_t2: her eyes are back up on the glass, she is in it (the eight seconds count from here)
const RW_WAIT := 8.0
var rw_t := -1.0               # end_t2 when 巻き戻し was pressed
var rw_stop_snd := false
var face_off := RW_OPEN + RW_WAIT - 16.5   # the face's old times, after the wait
var cred_at := CREDITS_AT
var counter: Label3D
var rw_light: SpotLight3D
var rw_spill: MeshInstance3D   # the light as it falls on the key's face (the key's own box sits inside the deck's model face)
const RW_KEY := Vector3(0.090, 0.178, 0.112)
const REC_X := 0.158   # 録画
# 2026-11-19（ユーザー案「デッキから上にゆっくりパン→テレビに映り込む澪→ディゾルブでテレビ側からのカメラで澪を捉える→数秒写して
# 一気に黒味」）: --d11refl=e. The light of b; her eyes rise slowly to the dead glass, she is in it; the picture from the set's
# side dissolves in over it; a few seconds; black at once
var face_vp: SubViewport
const CREDITS_AT := 25.5      # the face for six seconds, then black at once
const CREDITS_LEN := 60.0     # 仮のエンドロール、1分
var credits: Label
var credits_y0 := 0.0
# the end roll: no picture, the names going up over black, and the one music from outside the story (決定事項 2026-11-13:
# 「音楽の冗談」をエンドロールで加工なしで流す。sound/credits_joke.ogg = the user's Menuetto, its first minute)
# 2026-11-27（ユーザー赤字 #599「タイトルは『NIGHT OF THE LIVING WITNESS』で。あと、入れられるクレジット入れておいて」）: the credits
# docs/素材とアドオン.md asks for or allows (the staff names are left out until the user gives them)
const CREDITS_TEXT := "NIGHT OF THE LIVING WITNESS\n\n\n\n中田中\nATARU NAKATA\n\n\n\n澪\n\n夏希\n安達優菜\n\n桐生\n\n真琴\n\n大河\n\n陽太\n\n\n\n\nMUSIC\nW. A. Mozart\nEin musikalischer Spass K.522\nII. Menuetto\n\n\n\nSOUND EFFECTS\nOtoLogic\nPixabay\nKrotos\nParallel Minds\nOpenTracks\n\n\n\nTEXTURES & MODELS\nPoly Haven\nambientCG\n\nMOTION\nMixamo\n\n\n\nFONTS\nShippori Mincho B1\nBIZ UDMincho\nDotGothic16\nYomogi\nNoto CJK\nAnton\nSIL Open Font License 1.1\n\n\n\nMADE WITH\nGodot Engine\nBlender"
# 2026-12-10（ユーザーが採った「押さなかった人にも結果を残す」）: one line before the title, in the transcript's voice, no strike:
# not rewound, the tape went back to the families; rewound, it was never found. The two ends say different things the same way
const LINE_HOLD := 5.0
var end_lb: Label
func _end_line():
	var cl := CanvasLayer.new(); cl.layer = 23; add_child(cl)
	end_lb = Label.new(); end_lb.text = T("（定点のテープは、見つからなかった。）") if rw_t >= 0.0 else T("（定点のテープは、遺族に返却された。）")
	end_lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; end_lb.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	end_lb.add_theme_font_override("font", Type.card()); end_lb.add_theme_font_size_override("font_size", 30)
	end_lb.add_theme_color_override("font_color", Color(0.86, 0.85, 0.80))
	var vs := get_viewport().get_visible_rect().size
	end_lb.position = Vector2.ZERO; end_lb.size = vs; end_lb.modulate.a = 0.0; cl.add_child(end_lb)
	print("STORY ch11 end line: ", end_lb.text)
func _credits():
	var cl := CanvasLayer.new(); cl.layer = 23; add_child(cl)
	# 2026-12-25: the importer keeps the table's keys as written ("\\n" in two letters), so a text with line breaks never found
	# its English and the credits stayed Japanese. Asked for by the key as it is written there
	var key := CREDITS_TEXT.c_escape(); var en := String(TranslationServer.translate(key))
	credits = Label.new(); credits.text = en.c_unescape() if TranslationServer.get_locale().begins_with("en") else CREDITS_TEXT; credits.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED; credits.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	credits.add_theme_font_override("font", Type.card()); credits.add_theme_font_size_override("font_size", 30)
	credits.add_theme_color_override("font_color", Color(0.86, 0.85, 0.80))
	var vs := get_viewport().get_visible_rect().size
	credits.size = Vector2(vs.x, 0); credits.position = Vector2(0, vs.y); cl.add_child(credits)
	credits.reset_size(); credits.size.x = vs.x; credits_y0 = vs.y
	Sound.one(self, "credits_joke", -3.0)
var face_tr: TextureRect
var mface_light: OmniLight3D   # (the dead glass) her face lit a little from the glass's side, for the mirror only
var pan_cam: Camera3D
const PAN_AT := Vector3(0.95, 0.70, 0.30)
const MIO_LAYER := 128         # her body: the mirror and the last cut see it, her own eyes do not
const SCR_LAYER := 4           # the glass itself: the mirror does not see it

# ---------------------------------------------------------------- 2026-11-20: the tape from 0:20 (時刻は 0:20:00 からの秒)
const N0 := 1200                      # 0:20:00, the head of the second cassette
const N230 := 7798.0                  # 2:29:58 (【テープ.二時半】 0 s)
const N330 := 11394.0                 # 3:29:54 (【テープ.流れ】 0 s = 第4章 4 s)
const N300 := 11120.0                 # 3:25:20 (【テープ.三時】: 第3章, she goes up once; 3:00:00 before 2026-12-25)
const N400 := 13200.0                 # 4:00:00 (【テープ.四時】)
const N_END := 14400.0                # 4:20:00: the tape runs out
const FF_RATE := 400.0   # 試作281（ユーザー「もっと早く早送りにする（めちゃくちゃ時間がかかるので）」）: 120 → 400, the night's three hours in half a minute
const T230_POS := {"sit": [5.0, 1.62], "near": [5.0, 0.86], "ear": [5.0, 0.6]}   # ch3.gd T230_AT
const SIT_AT := [4.9, 1.62]           # the 框 (ch8.gd MIO_SIT)
var night_n := 0.0
var play_room_t := 0.0
var post := false
var ff_on := false
var ff_real := 0.0
var rew_on := false
var used_ff := false                  # she has held it once: the note need not stay
var deck_keys := {}                   # kind -> [the key, its mark, their z at rest]
var pre_all := []                     # (rewinding: the lines come again)

# a key held is a key down, its mark lit
func _deck_keys(dt: float):
	for k in deck_keys:
		var e: Array = deck_keys[k]
		var dn: bool = (k == "ff" and ff_on) or (k == "rew" and (rew_on or (rw_t >= 0.0 and end_t2 - rw_t < 5.0))) or (k == "play" and st == PLAYING and not ff_on and not rew_on)
		var kb: Node3D = e[0]; var km: Node3D = e[1]
		kb.global_position.z = move_toward(kb.global_position.z, float(e[2]) - (0.0035 if dn else 0.0), dt * 0.05)
		km.global_position.z = float(e[3]) + kb.global_position.z - float(e[2])
		var m := (km as MeshInstance3D).material_override as StandardMaterial3D
		if k != "rec": m.albedo_color = m.albedo_color.lerp(Color(1.0, 0.62, 0.30) if dn else Color(0.80, 0.80, 0.76), 1.0 - exp(-dt * 14.0))
var demo_ff := false
var demo_rew := false
var rew_seen := 0.0
var ff_hold_to := -1.0                # 3:00: the fast run waits here till she is back (提案1)
var jumped := false
var pre_q := []                       # [n, kind, ...] in night seconds, as _event takes them
var pre_pos := []                     # [n, "sit"|"near"|"ear"|"gone"]
var pre_pi := 0
var mio_h                             # a ch8.gd, not in the tree: its _load_mio/_blanket make her, sitting in the blanket
var mio_pose := ""

func _pre_build():
	pre_q = []; pre_pos = []
	if "--ch11rec" in OS.get_cmdline_user_args() and not (get_flag("door_0230") is Dictionary):   # (this part alone: a night as 第3章's playthrough leaves it; ch8.gd --ch8rec)
		set_flag("door_0230", {"pos": [[0.0, "sit"], [9.0, "near"], [10.0, "ear"], [25.0, "near"], [44.0, "sit"]], "asks": [[13.0, 0], [30.5, 1]], "silences": [[13.0, 17.5], [30.5, 32.5]], "said_rule": true})
		set_flag("said_rule")
	var rec = get_flag("door_0230")
	if not (rec is Dictionary): rec = {"pos": [[0, "sit"]], "asks": [], "said_rule": has_flag("said_rule")}
	# where she was: from 1:00 at the door in the blanket; 2:00-2:07 at the cellar door (out of the frame); 2:30 as recorded
	pre_pos.append([0.0, "gone"]); pre_pos.append([2400.0, "sit"]); pre_pos.append([6000.0, "gone"]); pre_pos.append([6420.0, "sit"])
	for pp in (rec.get("pos", []) as Array): pre_pos.append([N230 + float(pp[0]), String(pp[1])])
	pre_pos.append([N230 + 70.0, "sit"])
	pre_pos.append([N300 + 46.0, "gone"]); pre_pos.append([N300 + 164.0, "sit"])   # 3時: up to Makoto and back (第3章 三時)
	pre_pos.append([N330 - 90.0, "gone"])   # 2026-12-22: at 3:30 she is by the stair's foot (第4章); she left the blanket while the tape still ran fast, not in the second after it
	pre_pos.sort_custom(func(a, b): return float(a[0]) < float(b[0]))
	for e in B("テープ.二時半"):
		if not e.has("t"): continue
		if e.has("if") and not has_flag(String(e["if"])): continue
		var n := N230 + float(e.t)
		if e.has("do"): continue
		if e.has("note"): pre_q.append([n, "note", e.note])
		else: pre_q.append([n, "say", e.get("who", ""), e.text])
	var ch: Array = D.entries("テープ.問い")
	for a in (rec.get("asks", []) as Array):
		if str(a[1]) == "rule" or ch.is_empty(): continue
		var i := int(a[1])
		if i >= (ch[0].then as Array).size(): continue
		var k := 0
		for e in _only_if((ch[0].then as Array)[i] as Array):
			var n2 := N230 + float(a[0]) + 2.6 * k; k += 1
			if e.has("note"): pre_q.append([n2, "note", e.note])
			elif e.has("text"): pre_q.append([n2, "say", e.get("who", ""), e.text])
	# 3時（2026-12-05、2階の案）: she goes up once to see Makoto; the frame keeps only the genkan. The back door's slam, far
	for e in B("テープ.三時"):
		if e.has("t") and e.has("note"): pre_q.append([N300 + float(e.t), "note", e.note])
	var k4 := 0
	for e in B("テープ.四時"):
		var n4 := N400 + 3.0 * k4; k4 += 1
		if e.has("note"): pre_q.append([n4, "note", e.note])
		elif e.has("text"): pre_q.append([n4, "say", e.get("who", ""), e.text])
	pre_q.sort_custom(func(a, b): return float(a[0]) < float(b[0]))
	pre_all = pre_q.duplicate()
	_hall_mio()
	print("STORY ch11 pre: %d lines, %d places (record %s)" % [pre_q.size(), pre_pos.size(), "yes" if get_flag("door_0230") is Dictionary else "no"])

func _pre_tick(_dt: float):
	while not pre_q.is_empty() and night_n >= float(pre_q[0][0]):
		var e: Array = pre_q.pop_front()
		if ff_on and night_n - float(e[0]) > 2.0: continue   # run past fast: a blur, not words
		_event(e)
	var want := "gone"
	for pp in pre_pos:
		if night_n >= float(pp[0]): want = String(pp[1])
	if post: want = "gone"
	_hall_mio_pose(want)

func _hall_mio():
	if mio_h != null: return
	mio_h = load("res://scripts/ch8.gd").new()
	mio_h.main = main; mio_h.player = player
	mio_h._load_mio()
	if not main.S.has("mio_node"): mio_h = null; return
	# 2026-11-29（ユーザー、試作300 #39「頭部が小さすぎる」、第11章 テープの早送りの中、扉の前に毛布で座る澪）: the dusk Mio
	# (export_ch7.py) was made for a chapter where only her mouth and below are in the picture; whole, in the blanket, her head
	# (14 cm across, the others' 20) read as a child's on a grown body. Her head and hair are made larger about the neck here
	var msk: Skeleton3D = (main.S.mio_node as Node).find_children("*", "Skeleton3D", true, false)[0]
	var hs := HeadScale.new(); hs.k = float(_arg("d11miohead", "1.22")); msk.add_child(hs)
	_hall_mio_pose("gone")
	if _arg("d11mio", "") != "": _hall_mio_pose(_arg("d11mio", ""))

class HeadScale extends SkeletonModifier3D:
	var k := 1.2
	func _process_modification() -> void:
		var sk := get_skeleton()
		if sk == null: return
		var bi := sk.find_bone("head")
		if bi >= 0: sk.set_bone_pose_scale(bi, Vector3.ONE * k)

var mio_tw: Tween
func _hall_mio_pose(p: String):
	if mio_h == null or p == mio_pose: return
	var was := mio_pose
	mio_pose = p
	var rig: Node3D = main._rig_of("mio")
	if mio_tw and mio_tw.is_valid(): mio_tw.kill()
	rig.rotation.x = 0.0
	rig.visible = p != "gone"
	if mio_h.blanket: mio_h.blanket.visible = p == "sit"
	if p == "gone": return
	var at: Array = SIT_AT if p == "sit" else T230_POS.get(p, SIT_AT)
	var yaw := atan2(5.0 - float(at[0]), 0.0 - float(at[1]))   # to the door (plan 5.0, 0.0)
	var from: Vector3 = rig.global_position
	main.place_person("mio", [float(at[0]) - 4.8, 6.3 - float(at[1]), -0.36 if p == "sit" else 0.0], yaw)
	main.set_stand("mio", "talk/sit_idle" if p == "sit" else "talk/idle", 0.3)
	if p == "ear": rig.rotate_object_local(Vector3.RIGHT, 0.22); rig.global_position += Vector3(0, -0.12, 0)
	# 試作333 の感想（ユーザー「人の動きが残されていない（その場に突然現れたり消えたりする）のが違和感」）: at the tape's own speed she
	# goes from one place to the next as a body does (up out of the blanket, a step or two, down to the door's gap), not at once.
	# Running fast (400 times) the jumps are the fast run's own
	if ff_on or was in ["", "gone", "edge"]: return
	var to: Vector3 = rig.global_position
	var ap: AnimationPlayer = (main.S.mio_node as Node).find_children("*", "AnimationPlayer", true, false)[0]
	rig.global_position = from
	var dur := clampf(from.distance_to(to) / 0.7, 0.8, 2.2) + (0.6 if was == "sit" or p == "sit" else 0.0)
	if p != "sit" and ap.has_animation("walk/walk"): ap.play("walk/walk", 0.3)
	mio_tw = create_tween()
	if was == "sit":   # up out of the blanket first
		mio_tw.tween_property(rig, "global_position", Vector3(from.x, to.y if p != "ear" else to.y + 0.12, from.z), 0.6).set_trans(Tween.TRANS_SINE)
	mio_tw.tween_property(rig, "global_position", to, dur - (0.6 if was == "sit" else 0.0)).set_trans(Tween.TRANS_SINE)
	mio_tw.tween_callback(func(): main.set_stand("mio", "talk/sit_idle" if p == "sit" else "talk/idle", 0.3))

func _init():
	tape = true

func _ready():
	super._ready()
	for a in OS.get_cmdline_user_args():   # checks: --swings=50.0:miss,50.6:head,… stands in for the night's record
		if a.begins_with("--swings="):
			var r := []
			for w in a.substr(9).split(","): r.append([float(w.split(":")[0]), w.split(":")[1]])
			set_flag("swing_0330", r)
	load_story("ch11")
	if "--d11deckcam" in OS.get_cmdline_user_args():   # check stills: the deck's face, close
		get_tree().create_timer(1.0).timeout.connect(func():
			var dc := Camera3D.new(); dc.fov = 40.0; main.add_child(dc)
			dc.global_transform = Transform3D(Basis(), ROOM + Vector3(0.03, 0.27, 0.42)).looking_at(ROOM + Vector3(0.03, 0.19, 0.11), Vector3.UP)
			dc.current = true)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--d11refl="): refl = a.substr(10)
		if a == "--d11pan": pan = true
		if a == "--d11b": b11 = true
		if a == "--d11c": b11 = true; c11 = true
		if a.begins_with("--d11face="): b11 = true; face11 = a.substr(10)
	# 2026-11-21 9時7分（ユーザー「寄りのD2で一旦本体に渡しましょう。プレイした感触見ながら調整します」）: the last cut is D2 by default —
	# her eyes come up to the lens, the picture stops, then black; the set's-side camera straight in front at her eyes, framed a little
	# closer (fov 24). --d11a keeps the cut as it was before (A); --d11b / --d11c / --d11face=… still pick the trials 260〜264.
	if not b11 and not "--d11a" in OS.get_cmdline_user_args() and refl == "e":
		b11 = true; face11 = "d2"; d2def = true
	if refl == "c": seat_x = 0.17
	for e in _flow("テープ.流れ"): e[0] = float(e[0]) + NIGHT_AT; LINES.append(e)
	_room()
	_screen()
	_mio_body()
	_back_light()
	card11 = Control.new(); card11.visible = false; add_child(card11)   # 2026-11-20: no card any more
	black2 = ColorRect.new(); black2.color = Color(0, 0, 0, 0); black2.set_anchors_preset(Control.PRESET_FULL_RECT); black2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bl := CanvasLayer.new(); bl.layer = 22; add_child(bl); bl.add_child(black2)
	# she sits; she does not walk in this chapter
	player.fly = true; player.collision_layer = 0; player.collision_mask = 0; player.move_enabled = false
	player.eye_height = EYE.y
	player.global_position = ROOM + Vector3(EYE.x + seat_x, 0.0, EYE.z)
	player.yaw = 0.0; player.pitch = deg_to_rad(-38.0)   # 試作220：she starts looking down at the deck; the screen is above the frame
	(player.get_node("Head/Camera") as Camera3D).fov = 34.0
	(player.get_node("Head/Camera") as Camera3D).cull_mask &= ~MIO_LAYER
	_foot.call_deferred("マウス 見る　Ｅ 再生　右クリック（押したまま） つまみに手を置く　　Ｆ１２ 画面の保存　Ｅｓｃ マウス解放")
	# the hall waits as it was at the tape's first frame
	clock = NIGHT_AT
	for a in OS.get_cmdline_user_args():
		if a == "--demo": demo11 = true
		if a == "--nocard4": card11_t = 0.0
		if a.begins_with("--d11at="):    # stills: the tape at this second, the tracking as --d11trk= has it (default: right)
			card11_t = 0.0; call_deferred("_tape_jump", float(a.substr(8)))
		if a.begins_with("--d11trk="): set_meta("trk", float(a.substr(9)))
		if a == "--d11full":   # stills: the tape's own picture over the whole view (what the small camera took), under the print
			var fl := CanvasLayer.new(); fl.layer = 9; add_child(fl)
			var tr := TextureRect.new(); tr.texture = vp.get_texture(); tr.set_anchors_preset(Control.PRESET_FULL_RECT)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; fl.add_child(tr)
			var bg := ColorRect.new(); bg.color = Color.BLACK; bg.set_anchors_preset(Control.PRESET_FULL_RECT); bg.show_behind_parent = true; tr.add_child(bg)
		if a.begins_with("--d11gain="): (tcam.attributes as CameraAttributesPractical).exposure_multiplier = float(a.substr(10))
		if a == "--d11end": card11_t = 0.0; player.pitch = deg_to_rad(-7.0); call_deferred("_end_tape"); set_meta("endstill", true)
		if a.begins_with("--d11endat="): card11_t = 0.0; set_meta("endat", float(a.substr(11))); call_deferred("_end_tape"); set_meta("endstill", true)   # stills: this many seconds after the tape

# ================================================================ the room
# a key's printed mark, flat on its face (the cam type has no play, rewind or eject marks): play, rew, ff, rec (red), eject
func _key_mark(kind: String, c: Vector3) -> MeshInstance3D:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := 0.0035; var w := 0.0055
	var tri := func(x0: float, dir: float):
		st.add_vertex(Vector3(x0, h, 0)); st.add_vertex(Vector3(x0, -h, 0)); st.add_vertex(Vector3(x0 + dir * w, 0, 0))
	match kind:
		"play": tri.call(-w * 0.45, 1.0)
		"ff": tri.call(-w, 1.0); tri.call(0.0, 1.0)
		"rew": tri.call(w, -1.0); tri.call(0.0, -1.0)
		"rec":
			for i in 16:
				var a0 := TAU * i / 16.0; var a1 := TAU * (i + 1) / 16.0; var r := 0.0034
				st.add_vertex(Vector3.ZERO); st.add_vertex(Vector3(cos(a1), sin(a1), 0) * r); st.add_vertex(Vector3(cos(a0), sin(a0), 0) * r)
		"eject":
			st.add_vertex(Vector3(-w * 0.8, 0.0, 0)); st.add_vertex(Vector3(w * 0.8, 0.0, 0)); st.add_vertex(Vector3(0, h * 1.1, 0))
			for v in [Vector3(-w * 0.8, -0.0012, 0), Vector3(w * 0.8, -0.0012, 0), Vector3(w * 0.8, -0.0030, 0), Vector3(-w * 0.8, -0.0012, 0), Vector3(w * 0.8, -0.0030, 0), Vector3(-w * 0.8, -0.0030, 0)]: st.add_vertex(v)
	var mi := MeshInstance3D.new(); mi.mesh = st.commit()
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(0.62, 0.10, 0.07) if kind == "rec" else Color(0.80, 0.80, 0.76)
	mi.material_override = m; mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; main.add_child(mi); mi.global_position = c
	return mi

func _box(at: Vector3, size: Vector3, col: Color, rough := 0.8) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = size; mi.mesh = bm
	var m := StandardMaterial3D.new(); m.albedo_color = col; m.roughness = rough
	mi.material_override = m; mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	main.add_child(mi); mi.global_position = ROOM + at
	return mi

# 2026-11-20（決定事項 13時7分「第11章の部屋は客間に替える」）: the interview's room (assets/interview/room.glb, 澪の実家の客間), at
# night. The deck and the set stand where the interview's did, on the low cabinet beside the tokonoma (interview.gd TV_AT, facing
# east): the room is turned so that east is toward her (+z) and lowered so that the cabinet's top is our board's (0.145).
# Its textures carry the day they were baked in; at night they are the night's: dark, a little blue, the set's light on them.
const GUEST_TV_AT := [-1.50, -0.95, 0.42]
func _guest_room() -> bool:
	if "--oldroom" in OS.get_cmdline_user_args() or not ResourceLoader.exists("res://assets/interview/room.glb"): return false
	var r: Node3D = (load("res://assets/interview/room.glb") as PackedScene).instantiate(); main.add_child(r)
	var rb := Basis(Vector3.UP, -PI / 2.0)
	var tv_g: Vector3 = rb * (Vector3(GUEST_TV_AT[0], GUEST_TV_AT[2], -GUEST_TV_AT[1]) + Vector3(0.06, 0, 0))
	# measured (2026-11-21, ユーザー「物が浮いているように見える」): set so, the cabinet's top was 3 cm over our board and its
	# front 0.37 m behind the deck. Moved so that the deck and the set stand on it, their backs to the tokonoma's wall
	r.global_transform = Transform3D(rb, ROOM + Vector3(0.0, 0.145, -0.06) - tv_g + Vector3(0.0, -0.03, 0.52))
	var night := Color(float(_arg("d11night", "0.4")), float(_arg("d11night", "0.4")) * 1.04, float(_arg("d11night", "0.4")) * 1.25)
	var hide_names := ["tape", "tape_label", "notebook", "notebook_pages", "recorder_tripo", "recorder_display", "rec_time", "cup_i", "cup_i_tea", "cup_m", "cup_m_tea"]
	for g in r.find_children("*", "MeshInstance3D", true, false):
		var m := g as MeshInstance3D
		if String(m.name) in hide_names: m.visible = false; continue
		m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		for i in m.get_surface_override_material_count():
			var mat = m.get_active_material(i)
			if mat is BaseMaterial3D:
				var nm: BaseMaterial3D = mat.duplicate()
				nm.albedo_color = nm.albedo_color * night
				if nm.emission_enabled: nm.emission_energy_multiplier *= 0.1
				m.set_surface_override_material(i, nm)
	# the moon through the shoji: a low blue light over the whole room (the set does the rest)
	var moon := OmniLight3D.new(); moon.light_color = Color(0.55, 0.65, 0.95); moon.light_energy = float(_arg("d11moon", "0.35"))
	moon.omni_range = 4.0; moon.omni_attenuation = 0.8; moon.shadow_enabled = false; moon.light_specular = 0.0; moon.light_cull_mask = 1
	main.add_child(moon); moon.global_position = r.global_position + Vector3(0, 2.0, 0)
	print("TAPE guest room at ", r.global_position)
	for g in r.find_children("*", "MeshInstance3D", true, false):
		var nm := String(g.name)
		if nm.begins_with("waki") or nm.begins_with("toko_floor") or nm.begins_with("tatami0"):
			var bb: AABB = (g as MeshInstance3D).global_transform * (g as MeshInstance3D).get_aabb()
			print("TAPE part %s rel %s size %s" % [nm, bb.position - ROOM, bb.size])
	return true

func _tvbox(at: Vector3, size: Vector3, col: Color, rough := 0.5) -> MeshInstance3D:
	var mi := _box(at, size, col, rough); mi.layers = 2      # the set does not light its own face
	return mi

func _room():
	var n0: int = main.get_child_count()
	_box(Vector3(0, -0.05, 0.6), Vector3(4.0, 0.1, 4.0), Color(0.42, 0.36, 0.27))             # the floor
	_box(Vector3(0, 1.2, -0.42), Vector3(4.0, 2.6, 0.1), Color(0.62, 0.60, 0.55))             # the wall behind the set
	_box(Vector3(-2.0, 1.2, 0.6), Vector3(0.1, 2.6, 4.0), Color(0.62, 0.60, 0.55))
	_box(Vector3(2.0, 1.2, 0.6), Vector3(0.1, 2.6, 4.0), Color(0.62, 0.60, 0.55))
	_box(Vector3(0, 2.5, 0.6), Vector3(4.0, 0.1, 4.0), Color(0.5, 0.5, 0.48))
	_box(Vector3(0, 1.2, 2.6), Vector3(4.0, 2.6, 0.1), Color(0.5, 0.5, 0.48))
	# a low board on two bricks' worth of books; the deck on it, the television on the deck
	_box(Vector3(0, 0.13, -0.08), Vector3(0.95, 0.03, 0.46), Color(0.30, 0.22, 0.15))
	_box(Vector3(-0.36, 0.06, -0.08), Vector3(0.16, 0.12, 0.24), Color(0.55, 0.5, 0.42))
	_box(Vector3(0.36, 0.06, -0.08), Vector3(0.16, 0.12, 0.24), Color(0.45, 0.5, 0.52))
	var plain: Array = main.get_children().slice(n0)
	if _guest_room():
		for b in plain: (b as Node3D).visible = false
	var deck := _box(Vector3(0, 0.20, -0.06), Vector3(0.43, 0.10, 0.34), Color(0.10, 0.10, 0.11), 0.45)
	var slot := _box(Vector3(-0.035, 0.215, 0.111), Vector3(0.17, 0.028, 0.004), Color(0.03, 0.03, 0.03), 0.3)   # the slot（2026-11-14：前は「トラッキング」の字の右を隠していた）
	# 2026-11-14（ユーザー「VHSデッキはモデリングしたい」）: the user's Tripo deck (godot/props/vcr.glb, from tripo/prep_props.py),
	# drawn to the old box's size (its front toward +z); its own slot and face, our two keys and the knob on it
	if ResourceLoader.exists("res://props/vcr.glb"):
		var v: Node3D = (load("res://props/vcr.glb") as PackedScene).instantiate()
		main.add_child(v); v.scale = Vector3(0.44, 0.68, 0.44); v.global_position = ROOM + Vector3(0, 0.15, -0.06)
		for g in v.find_children("*", "GeometryInstance3D", true, false): (g as GeometryInstance3D).gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		deck.visible = false; slot.visible = false
		# 2026-11-17（決定事項「テープは8ミリビデオ」）: the deck takes the small cassette (95 mm wide). Its own mouth is a full-size one
		# (x -0.194..-0.022 here); two dark plates close it in from both sides to an 11 cm mouth, the flap left as it is in the middle.
		for e in [[-0.1785, 0.031], [-0.0375, 0.031]]:
			_box(Vector3(e[0], 0.212, 0.102), Vector3(e[1], 0.046, 0.004), Color(0.13, 0.13, 0.14), 0.55)
	# its keys: 録画 and 取り出し at the right, each a key with its name printed over it
	# 2026-12-06: and 巻き戻し, 再生 before them (the last cut: the counter back near 3:29, the finger over 再生 and 録画)
	# 2026-12-06 16時（ユーザー「デッキの表示を変更。再生、巻き戻し、早送り、録画、取り出し。記号もそれに合わせて配置」）: five keys,
	# each with its mark on its face and its name over it; the deck model's own row of marks over them painted out
	_box(Vector3(0.124, 0.211, 0.1095), Vector3(0.172, 0.011, 0.003), Color(0.10, 0.10, 0.11), 0.5)
	_box(Vector3(0.124, 0.1975, 0.1095), Vector3(0.172, 0.016, 0.003), Color(0.10, 0.10, 0.11), 0.5)   # (試作333 の感想) the rest of the model's printed marks
	var keys := [[0.056, "再生", "play"], [RW_KEY.x, "巻戻し", "rew"], [0.124, "早送り", "ff"], [REC_X, "録画", "rec"], [0.192, "取出し", "eject"]]
	for k in keys:
		var kb := _box(Vector3(k[0], 0.178, 0.112), Vector3(0.030, 0.016, 0.006), Color(0.30, 0.30, 0.31), 0.5)
		var km2 := _key_mark(k[2], ROOM + Vector3(k[0], 0.178, 0.1153))
		deck_keys[k[2]] = [kb, km2, kb.global_position.z, km2.global_position.z]
		# 2026-12-23（ユーザー、試作349「早送りと巻き戻しは操作方法を見せたい」）: which key of ours works which of the deck's: a letter in
		# felt pen on a bit of white tape over it, as someone does for a parent who cannot find the button
		var let: String = {"play": "Ｅ", "rew": "Ｒ", "ff": "Ｆ"}.get(k[2], "")
		if let != "":
			_box(Vector3(k[0], 0.1975, 0.1117), Vector3(0.017, 0.0145, 0.0006), Color(0.80, 0.79, 0.73), 0.9).rotation.z = {"play": 0.05, "rew": -0.04, "ff": 0.02}[k[2]]
			var ll := Label3D.new(); ll.text = let; ll.font = Type.say(); ll.font_size = 48; ll.pixel_size = 0.00024
			ll.modulate = Color(0.05, 0.05, 0.09); ll.outline_size = 6; ll.outline_modulate = Color(0.05, 0.05, 0.09); ll.shaded = true
			main.add_child(ll); ll.global_position = ROOM + Vector3(k[0], 0.1975, 0.1123); ll.rotation.z = {"play": 0.05, "rew": -0.04, "ff": 0.02}[k[2]]
		# 試作333 の感想（ユーザー「ここ、表示をきれいにしたい（情報の配置）」）: the names were over the keys, on the counter's row and
		# touching each other; now small, under each key, on the plain strip below the row (the counter alone sits above)
		var lb := Label3D.new(); lb.text = k[1]; lb.font = Type.cam(); lb.font_size = 32; lb.pixel_size = 0.00022
		lb.modulate = Color(0.78, 0.78, 0.74); lb.outline_size = 0; lb.shaded = false
		main.add_child(lb); lb.global_position = ROOM + Vector3(k[0], 0.1625, 0.1155)
	# the tracking knob, at the left
	knob = MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = 0.016; cy.bottom_radius = 0.016; cy.height = 0.012
	knob.mesh = cy; var km := StandardMaterial3D.new(); km.albedo_color = Color(0.32, 0.32, 0.33); km.roughness = 0.4; knob.material_override = km
	main.add_child(knob); knob.global_position = ROOM + Vector3(-0.175, 0.185, 0.114); knob.rotation.x = PI / 2.0
	var mark := MeshInstance3D.new(); var mb := BoxMesh.new(); mb.size = Vector3(0.003, 0.002, 0.014); mark.mesh = mb
	var mm := StandardMaterial3D.new(); mm.albedo_color = Color(0.9, 0.9, 0.85); mark.material_override = mm
	knob.add_child(mark); mark.position = Vector3(0, 0.0065, -0.008)
	var kl := Label3D.new(); kl.text = "トラッキング"; kl.font = Type.cam(); kl.font_size = 32; kl.pixel_size = 0.00036
	kl.modulate = Color(0.82, 0.82, 0.78); kl.outline_size = 0; kl.shaded = false
	main.add_child(kl); kl.global_position = ROOM + Vector3(-0.175, 0.216, 0.1115)
	# the television: a grey tube set, the glass a little back in its face
	var tv := Vector3(TV_C.x, TV_C.y, -0.10)
	_tvbox(tv + Vector3(0, -0.02, -0.02), Vector3(0.60, 0.50, 0.44), Color(0.20, 0.20, 0.21), 0.6)
	var mask := _tvbox(tv + Vector3(0, 0.0, 0.196), Vector3(0.50, 0.385, 0.012), Color(0.05, 0.05, 0.055), 0.4)    # the mask round the glass
	# 2026-11-19（ユーザー「テレビの箱がカクカクしてるのがチープ」）: the user's Tripo set (godot/props/crt_tv.glb, tripo/prep_props.py
	# crt_tv; 画像生成とTripo_7回目). Turned to her, sized so its own glass is our screen (SCR), its glass just behind ours
	if ResourceLoader.exists("res://props/crt_tv.glb") and not "--boxtv" in OS.get_cmdline_user_args():
		var body := get_meta("tvbody") as MeshInstance3D if has_meta("tvbody") else null
		for n in main.get_children():
			if n is MeshInstance3D and (n as MeshInstance3D).layers == 2: (n as MeshInstance3D).visible = false
		var t: Node3D = (load("res://props/crt_tv.glb") as PackedScene).instantiate(); main.add_child(t)
		t.rotation.y = deg_to_rad(float(_arg("d11tvyaw", "-82")))
		var bb := AABB(); var first := true
		for g in t.find_children("*", "MeshInstance3D", true, false):
			var m := g as MeshInstance3D; m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; m.layers = 2
			# 試作281（ユーザー「テレビのひび割れ、直す」）: the Tripo texture had cracks and blots baked into the case; a plain plastic
			# of its own colour instead (the shape, its grille and knobs, stays the model's)
			# (the cracks were also in the model's own surface: lit, its dents drew the same lines. Unlit, one even plastic)
			var pl := StandardMaterial3D.new(); pl.albedo_color = Color(0.34, 0.33, 0.31); pl.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			pl.cull_mode = BaseMaterial3D.CULL_DISABLED   # its shell has thin gaps (Tripo): from the front they showed the dark behind as lines; its inside fills them
			m.material_override = pl
			var b2: AABB = m.global_transform * m.get_aabb(); bb = b2 if first else bb.merge(b2); first = false
		var k := float(_arg("d11tvw", "0.597")) / bb.size.x
		t.scale = Vector3(k, k, k)
		var c := bb.get_center() * k
		t.global_position = ROOM + Vector3(-c.x + float(_arg("d11tvx", "-0.02")), 0.355 - bb.position.y * k, 0.103 + float(_arg("d11tvrec", "0.07")) - (bb.end.z * k))
		print("M220 tv aabb ", bb, " k ", k)
		tv_glass = Vector2(0.96, 0.93)
		if "--d11dbg" in OS.get_cmdline_user_args():   # a look at the set from above her right shoulder, lit
			var dc := Camera3D.new(); dc.fov = 50.0; main.add_child(dc)
			dc.global_transform = Transform3D(Basis(), ROOM + Vector3(0.9, 1.0, 1.1)).looking_at(ROOM + Vector3(0, 0.6, 0), Vector3.UP); dc.call_deferred("make_current")
			if "--d11dbgf" in OS.get_cmdline_user_args():   # straight on, orthographic: to measure the glass against the body
				dc.projection = Camera3D.PROJECTION_ORTHOGONAL; dc.size = 0.8; dc.global_transform = Transform3D(Basis(), ROOM + Vector3(0, 0.6, 1.5))
			var dl := OmniLight3D.new(); dl.light_energy = 3.0; dl.omni_range = 5.0; main.add_child(dl); dl.global_position = ROOM + Vector3(0.6, 1.4, 1.2)
	# 2026-11-21（ユーザー「客間のテレビが直ってないな」）: the set's foot is at 0.355, the deck's top near 0.25: it hung 10 cm over the
	# deck. A low wooden AV rack: the set on its top board, the deck in the opening under it, on the cabinet (nothing in the last cut moves)
	# (2026-11-21 8時「テレビが棚板に乗っているように見えない」: the board stopped 4 cm behind the set's face, so its foot hung over
	# nothing. Now the board runs 3 cm out in front of the set, a lighter wood with a lit edge, so the set is seen standing on it)
	var wood := Color(0.30, 0.22, 0.15)
	_box(Vector3(0, 0.34, -0.045), Vector3(0.72, 0.03, 0.49), wood, 0.6)                # the top board, under the set, out past its face
	_box(Vector3(0, 0.34, 0.199), Vector3(0.72, 0.03, 0.004), Color(0.42, 0.33, 0.23), 0.5)   # its front edge, a shade lighter
	for sx in [-0.345, 0.345]: _box(Vector3(sx, 0.245, -0.045), Vector3(0.03, 0.19, 0.49), wood, 0.6)   # its two sides, down to the cabinet
	_box(Vector3(0, 0.245, -0.285), Vector3(0.72, 0.19, 0.01), wood, 0.8)               # its back
	# the set's foot on the board: a darker band just round it (the board's own contact shadow; the rack casts none)
	var foot := _box(Vector3(0, 0.3555, -0.07), Vector3(0.62, 0.002, 0.50), Color(0.10, 0.075, 0.055), 0.9)
	foot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for n in main.get_children().slice(main.get_child_count() - 6):   # the rack throws no shadow: the deck under it stays as lit as before (the last cut: the keys, the hand)
		if n is GeometryInstance3D: (n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# the tape's case on the floor, its label to her
	_box(Vector3(0.52, 0.010, 0.42), Vector3(0.070, 0.020, 0.106), Color(0.12, 0.12, 0.13), 0.5).rotation.y = 0.5   # the small cassette's box (106 × 70 × 20 mm), no label
	# the only light: the screen
	glow = OmniLight3D.new(); glow.light_color = Color(0.72, 0.82, 1.0); glow.light_energy = 0.05
	glow.omni_range = 3.2; glow.omni_attenuation = 1.3; glow.shadow_enabled = true; glow.light_volumetric_fog_energy = 0.0; glow.light_specular = 0.2; glow.light_cull_mask = 1 | MIO_LAYER
	glow.set_meta("own_shadow", true); main.add_child(glow); glow.global_position = ROOM + tv + Vector3(0, 0.0, 0.50)

const SCREEN_SHADER := """shader_type spatial;
render_mode unshaded;
uniform sampler2D tex : source_color, filter_linear, repeat_disable;
uniform float err = 0.0;      // the tracking: 0 right .. 1 lost
uniform float tm = 0.0;
uniform float on = 0.0;       // 0 dark glass, 1 the tape, 2 the deck's blank blue (before E and after the tape), 3 the set off
uniform sampler2D refl_tex : source_color, filter_linear, repeat_disable;   // the room in the glass (rcam, mirrored)
uniform float rk = 0.0;       // how much of it the glass gives back
uniform float off_t = 0.0;    // seconds since the set went off
uniform float bulge = 0.0;   // the tube's face is a dome (the Tripo set's own glass)
uniform float bmode = 0.0;   // 試作260 B: the dead glass is black (the print's teal solid) and only she is in it, in blue
uniform vec3 bcol = vec3(0.010, 0.022, 0.065);
uniform vec3 bhi = vec3(0.035, 0.075, 0.22);
uniform sampler2D face_tex : source_color, filter_linear, repeat_disable;
uniform float fk = 0.7;
uniform float fdbg = 0.0;
uniform float fk3 = 0.75;
uniform vec3 gbase = vec3(0.030, 0.034, 0.040);   // (bmode 3) the dead glass's own grey
uniform float gmix = 1.0;      // (bmode 3) how much of her the glass gives back
uniform float mface = 1.0;
uniform float mk = 0.5;   // (bmode 3, mface) the mirror's picture of her and the room behind her
uniform float gk = 0.18;      // (bmode 3) her picture over the glass
uniform float goff = 0.08;    // (bmode 3) what in her picture is darker than this is darker than the glass
uniform float fsh = 9.0;
uniform float ffl = 0.0;
uniform vec2 fsc = vec2(1.65, 2.2);   // glass to picture: the head about a third of the glass
uniform vec2 fc = vec2(0.5, 0.40);    // her head in the glass
uniform vec2 fp = vec2(0.5, 0.45);    // her head in the picture
void vertex() { vec2 n = UV * 2.0 - 1.0; VERTEX.z += bulge * (1.0 - 0.8 * n.x * n.x) * (1.0 - 0.8 * n.y * n.y); }
uniform float hold = 0.0;
uniform vec2 glass = vec2(1.0, 1.0);   // the set's own glass, as a part of the quad (the Tripo set's opening is a little lower than 4:3)
float h(float x) { return fract(sin(x * 91.17) * 43758.5453); }
void fragment() {
	{	// the glass's rounded corners: outside it, the set's own bezel shows
		vec2 q = abs(UV - 0.5) * 2.0 - (glass - vec2(0.09, 0.12));
		if (length(max(q, 0.0)) > 0.09 && glass.y < 0.999) discard;
		if (abs(UV.y - 0.5) * 2.0 > glass.y) discard;
	}
	vec2 uv = UV;
	float ln = floor(uv.y * 240.0);
	// off its track the heads read between two fields: bands of lines sheared sideways roll up the picture, the bands
	// wider and more of them the further off; whole picture slides and its top hooks over
	float roll = fract(uv.y * 1.6 + tm * 0.23);
	float band = smoothstep(0.0, 0.04, roll) * (1.0 - smoothstep(0.10 + 0.55 * err, 0.16 + 0.6 * err, roll));
	band *= mix(1.0, 1.0 - smoothstep(0.06, 0.15, uv.y), hold);   // 2026-12-27（採点 90点4回目「殴る瞬間が、塊に見える」）: for the second of a blow the heads fall on the track by themselves
	float tear = (h(ln * 0.37 + floor(tm * 24.0)) - 0.5) * 0.34 * err * band;
	tear += 0.05 * err * (1.0 - 0.88 * hold) * sin(uv.y * 31.0 + tm * 5.0);
	tear += 0.08 * smoothstep(0.92, 1.0, uv.y) * (0.25 + err) * (h(ln + floor(tm * 12.0)) - 0.2);   // the head switch, at the foot, always
	uv.x += tear;
	uv.y = mix(uv.y, fract(uv.y + 0.18 * sin(tm * 0.7)), step(0.75, err) * (1.0 - step(0.5, hold)));
	vec3 c = texture(tex, uv).rgb;
	float out_x = step(uv.x, 0.0) + step(1.0, uv.x);
	c = mix(c, vec3(0.02), clamp(out_x, 0.0, 1.0));
	c = mix(c, vec3(dot(c, vec3(0.3, 0.6, 0.1))) * 1.15 + 0.06, band * err);      // in the band the colour goes and the black lifts
	if (on < 0.5) c = vec3(0.012, 0.014, 0.018);
	if (on > 1.5) c = vec3(0.10, 0.16, 0.42);
	if (on > 2.5) {
		// the dead glass: dark grey, and the room in it; a tube's face bulges, so it holds a wider room, smaller at the edges
		vec2 d = UV - 0.5;
		vec2 ru = 0.5 + d / 1.35 * (0.8 + 0.9 * dot(d, d));
		vec3 r = texture(refl_tex, vec2(1.0 - ru.x, ru.y)).rgb;
		float edge = 1.0 - smoothstep(0.30, 0.62, length(d * vec2(1.0, 1.25)));
		c = vec3(0.018, 0.020, 0.022) + rk * r * (0.55 + 0.45 * edge);
		if (bmode > 0.5) {
			vec4 r4 = texture(refl_tex, vec2(1.0 - ru.x, ru.y));
			float L = dot(r4.rgb, vec3(0.3, 0.6, 0.1));
			c = r4.a * mix(bcol, bhi, clamp(L * rk * 30.0, 0.0, 1.0)) * (0.7 + 0.3 * edge);
			if (bmode > 2.5) {   // 試作262: between A and C. Her shape faint, the face's lights held down (no lit half), the eyes' and nose's shadow
				// 18時53分（ユーザー: is the face out of shape because the glass is a dome?）: her picture is laid on the glass
				// flat (a dome gives back a face a little smaller and rounder, not pulled out of shape); only her shape keeps the dome
				vec2 rf = 0.5 + d / 1.35 * 0.84;
				vec2 fu = (vec2(1.0 - rf.x, rf.y) - fc) * fsc + fp;
				// 試作297（赤字 #29「この映り込み不自然すぎる」）: it read as a lit photo pasted in the glass, cut straight across
				// the chest. Now: softer (a few taps: the thick glass blurs what it gives back), a faint second image a little
				// above (the tube's two surfaces), fading out downward and at the sides instead of a cut, dimmer, and the
				// glass's own sheen (a broad pale streak from the door) over it
				vec3 f = vec3(0.0);
				for (int i = 0; i < 5; i++) {
					vec2 o = vec2(float(i % 3) - 1.0, float(i / 3) - 0.5) * 0.004;
					f += texture(face_tex, vec2(1.0 - fu.x, fu.y) + o).rgb;
				}
				f /= 5.0;
				f += 0.28 * texture(face_tex, vec2(1.0 - fu.x, fu.y - 0.012)).rgb;
				float inside = smoothstep(0.0, 0.12, fu.x) * smoothstep(1.0, 0.88, fu.x) * smoothstep(0.0, 0.05, fu.y) * smoothstep(0.98, 0.62, fu.y);
				vec3 g = f * fk3 * 0.7; g = g / (1.0 + g * fsh);              // the shoulder: a lit cheek does not go bright
				float sheen = exp(-pow((UV.x - 0.80 + 0.30 * (UV.y - 0.5)) / 0.12, 2.0)) * (1.0 - smoothstep(0.0, 0.8, UV.y));
				// 2026-11-29（ユーザー、試作300 #41「この画面、映り込みが変」）: still a flat blue cut-out of her, hard-edged, the face not in
				// it. The thick glass gives back a soft edge (her shape taken over a wider ring of taps), the fill under the face
				// half as light, so what is read in the glass is the face and the head's round, not a sticker of her outline
				float a = 0.0;
				for (int i = 0; i < 8; i++) {
					float an = float(i) * 0.785398; a += texture(refl_tex, vec2(1.0 - ru.x, ru.y) + vec2(cos(an), sin(an)) * 0.012).a;
				}
				a = (a / 8.0) * 0.6 + r4.a * 0.4;
				r4.a = smoothstep(0.05, 0.95, a);
				// 2026-11-29 18時（ユーザー「うつりこみはコレ」、11月19日の画が手本、11月19日の画：再生前の暗いガラスに映る澪）: there the glass
				// itself was a lifted grey (the room behind her in it), and she was in it as the glass gives her back: her dark
				// hair darker than the glass, her lit cheek and brow a little lighter, the body only a faint darker shape. Not a
				// light figure cut out of black. So: the glass's own grey, and over it her picture mixed in, low in contrast
				vec3 gl = gbase * (0.7 + 0.3 * edge) + vec3(0.010, 0.011, 0.013) * sheen;
				float fa = r4.a * gmix * (0.35 + 0.65 * inside);
				// 18時41分（ユーザー「映り込み、顔が澪の顔になってないように見える」）: the cut at a threshold and the shoulder curve
				// flattened her picture into a mask. Her picture as it is, only low in contrast over the glass's grey
				vec3 fpic = f / 1.28;
				// (her hair is mid-grey in her picture, and came out lighter than the glass: the head a pale dome. What is darker
				// than her lit skin gives back less than the glass)
				fpic = max(fpic - vec3(goff), vec3(0.0)) / (1.0 - goff);
				// her hair is not in the mirror's shape (fa there was 0, the glass's grey: a bald pale head). Over her head's
				// place in her picture the glass gives her picture back too
				fa = max(fa, gmix * (1.0 - smoothstep(0.75, 1.0, length((fu - vec2(0.5, 0.36)) / vec2(0.2, 0.36)))));
				c = mix(gl, gl * 0.35 + fpic * gk * (0.4 + 0.6 * inside), fa);
				if (mface > 0.5) {   // her as the mirror itself sees her (her size and the room's light as they are), lifted
					vec3 mr = r4.rgb * mk;
					c = mix(gl, gl * 0.35 + mr, r4.a * gmix);
				}
			} else if (bmode > 1.5) {
				vec2 fu = (vec2(1.0 - ru.x, ru.y) - fc) * fsc + fp;
				vec3 f = texture(face_tex, vec2(1.0 - fu.x, fu.y)).rgb;
				float inside = step(0.0, fu.x) * step(fu.x, 1.0) * step(0.0, fu.y) * step(fu.y, 1.0);
				c = max(f * fk - vec3(ffl), vec3(0.0)) * inside * r4.a * (0.6 + 0.4 * edge);
				if (fdbg > 0.5) c = mix(c, vec3(0.0, 0.3, 0.0), r4.a * 0.5 * step(0.5, fract(UV.y * 40.0)));
			}
		}
		// going off: the picture falls to a line, the line to a point, the point fades
		float ln = exp(-pow((UV.y - 0.5) / max(0.004, 0.5 * (1.0 - off_t / 0.12)), 2.0)) * step(off_t, 0.12);
		float pt = exp(-dot(d, d) / 0.0009) * (1.0 - smoothstep(0.12, 1.4, off_t)) * step(0.12, off_t);
		c += vec3(0.8, 0.85, 0.9) * (ln + pt);
	}
	ALBEDO = c;
}"""

func _screen():
	vp = SubViewport.new(); vp.size = Vector2i(768, 576); vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.msaa_3d = Viewport.MSAA_2X
	add_child(vp)
	tcam = Camera3D.new(); tcam.fov = FINDER_FOV; tcam.near = 0.03; tcam.far = 60.0
	main.set_meta("shadow_eye", tcam)   # 2026-11-14 重さ：家の影は、テレビの中のカメラの近くの明かりだけ（main._shadow_budget）
	var at := CameraAttributesPractical.new(); tcam.attributes = at
	at.exposure_multiplier = 3.0       # the camcorder's gain is up in the dark: it has what her eyes did not
	vp.add_child(tcam); tcam.global_transform = _rail_cam(); tcam.current = true
	fixed_cam.visible = false          # the camera does not see itself
	# what the camcorder burned into its own picture, and what the deck writes over it
	var ui := Control.new(); ui.set_anchors_preset(Control.PRESET_FULL_RECT); vp.add_child(ui)
	var mk = func(txt: String, pos: Vector2, fs: int) -> Label:
		var lb := Label.new(); lb.text = txt; lb.add_theme_font_override("font", Type.cam()); lb.add_theme_font_size_override("font_size", fs)
		lb.add_theme_color_override("font_color", Color(0.95, 0.95, 0.9)); lb.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
		lb.add_theme_constant_override("shadow_offset_x", 2); lb.add_theme_constant_override("shadow_offset_y", 2)
		lb.add_theme_constant_override("outline_size", 12); lb.add_theme_color_override("font_outline_color", Color(0.01, 0.02, 0.02))   # 2026-12-23: the hour lay over the lit post and could not be read; a camcorder prints its figures with a black edge
		lb.position = pos; ui.add_child(lb); return lb
	stamp = mk.call("AM 3:29:54", Vector2(566, 34), 32)
	osd = mk.call("再生", Vector2(44, 34), 32)
	osd_trk = mk.call("", Vector2(44, 78), 32)
	var q := MeshInstance3D.new(); var qm := PlaneMesh.new(); qm.size = SCR; qm.orientation = PlaneMesh.FACE_Z; qm.subdivide_width = 16; qm.subdivide_depth = 12; q.mesh = qm
	var sh := Shader.new(); sh.code = SCREEN_SHADER
	scr_mat = ShaderMaterial.new(); scr_mat.shader = sh
	scr_mat.set_shader_parameter("tex", vp.get_texture())
	scr_mat.set_shader_parameter("glass", tv_glass)
	if tv_glass.y < 0.999: scr_mat.set_shader_parameter("bulge", float(_arg("d11bulge", "0.05")))
	q.material_override = scr_mat; q.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; q.layers = SCR_LAYER
	if "--d11dbgf" in OS.get_cmdline_user_args(): q.visible = false
	main.add_child(q); q.global_position = ROOM + Vector3(TV_C.x, TV_C.y, 0.103)
	tcam.cull_mask &= ~MIO_LAYER
	# 試作220：the glass as a mirror. A camera at her eye reflected through the glass, looking back out through it
	rvp = SubViewport.new(); rvp.size = Vector2i(640, 480); rvp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	rvp.msaa_3d = Viewport.MSAA_2X; add_child(rvp)
	rcam = Camera3D.new(); rcam.projection = Camera3D.PROJECTION_FRUSTUM; rcam.cull_mask = 0xFFFFF & ~(2 | SCR_LAYER)
	rcam.far = 8.0; rvp.add_child(rcam)
	scr_mat.set_shader_parameter("refl_tex", rvp.get_texture())
	if b11:
		# C: the glass of A (the room in it as it is), only darker, so that it stays the dark glass and her face is what is read in it
		# (her alone, drawn on a clear background, came out unlit: her shape only)
		if not c11 and face11 == "": rvp.transparent_bg = true; rcam.cull_mask = MIO_LAYER; scr_mat.set_shader_parameter("bmode", 1.0)
		elif face11 != "":
			rvp.transparent_bg = true; rcam.cull_mask = MIO_LAYER; scr_mat.set_shader_parameter("bmode", 3.0)
			# 2026-11-29 21時半（ユーザー「映り込み直して」、11月19日の画）: the mirror sees the whole room again, not her alone on a clear
			# ground. With the room in it she comes back lit by the deck's display (alone on a clear ground she came back unlit),
			# her size, hair and bowed head as they are, and the glass gives back the room behind her (--d11gfull=0: as before)
			if _arg("d11gfull", "1") == "1": rvp.transparent_bg = false; rcam.cull_mask = 0xFFFFF & ~(2 | SCR_LAYER)
			else: scr_mat.set_shader_parameter("mface", 0.0)
		# C: in the mirror camera she came out unlit (the door is behind her left; from the glass she is in her own shadow, and the
		# print lifted the room instead). Her face in the glass is the set's-side picture (face_vp, the same place as the glass),
		# turned as a mirror turns it, small, dark: the dark glass with her eyes' and nose's shadow faintly in it
		else: rvp.transparent_bg = true; rcam.cull_mask = MIO_LAYER; scr_mat.set_shader_parameter("bmode", 2.0)   # her shape from the mirror, her face from the set's side
		for k in ["bcol", "bhi"]:
			var v := _arg("d11" + k, "")
			if v != "": var f := v.split(","); scr_mat.set_shader_parameter(k, Vector3(float(f[0]), float(f[1]), float(f[2])))

# where the mirror camera stands for an eye at e (the glass is the plane z = 0.103 in the room, facing +z)
func _mirror_cam(e: Vector3):
	var gz := ROOM.z + 0.103
	var m := Vector3(e.x, e.y, 2.0 * gz - e.z)
	rcam.global_transform = Transform3D(Basis(Vector3.UP, PI), m)     # it looks along +z, out of the glass
	var dist := gz - m.z
	var c := ROOM + Vector3(TV_C.x, TV_C.y, 0.103)
	rcam.keep_aspect = Camera3D.KEEP_HEIGHT
	rcam.near = dist; rcam.size = SCR.y * 1.35
	rcam.frustum_offset = Vector2(-(c.x - m.x), c.y - m.y) * 1.0

# her body for the glass: the seated Mio of the interview (tripo/interview/mio_seiza.glb), turned to the set, her eyes at the
# camera's place (the model's eyes: x 0, y 1.465, z 0.17 in its own room, facing +z)
func _mio_body():
	var path := "res://props/mio_seiza.glb"
	if not ResourceLoader.exists(path): print("M220 no mio body"); return
	mio_n = (load(path) as PackedScene).instantiate(); main.add_child(mio_n)
	# the glb's own nodes carry turns and offsets: measure her where she lands, turn her to the set, then put her eyes at the camera
	mio_n.global_transform = Transform3D(Basis(), ROOM)
	var hb := _mio_box("mio_head"); var nb := _mio_box("mio_hands")
	if nb.get_center().z > hb.get_center().z:     # she faces +z: turn her about her own head
		var hc := hb.get_center()
		mio_n.global_transform = Transform3D(Basis(Vector3.UP, PI), hc + Basis(Vector3.UP, PI) * (ROOM - hc))
		hb = _mio_box("mio_head")
	var eye := Vector3(hb.get_center().x, hb.position.y + hb.size.y * float(_arg("d11eyeh", "0.55")), hb.position.z + 0.03)
	mio_n.global_position += ROOM + Vector3(EYE.x + seat_x, EYE.y, EYE.z) - eye
	for mi in mio_n.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).layers = MIO_LAYER; (mi as MeshInstance3D).gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	if b11 and face11 != "a": _b_face()
	if face11 in ["d2", "b2"]: _b_head_up()
	print("M220 mio head ", _mio_box("mio_head"), " hands ", _mio_box("mio_hands"), " body ", _mio_box("mio_body"))

# 試作263 D2・B2: the chin up a little, the face upright to the lens (the head and hair turn together about the top of the neck)
func _b_head_up():
	var hb := _mio_box("mio_head")
	var piv := Vector3(hb.get_center().x, hb.position.y + hb.size.y * float(_arg("d11hpy", "0.0")), hb.get_center().z + float(_arg("d11hpz", "0.0")))
	var b := Basis(Vector3.RIGHT, deg_to_rad(float(_arg("d11hp", "4.0")))) * Basis(Vector3.BACK, deg_to_rad(float(_arg("d11hr", "0.0")))) * Basis(Vector3.UP, deg_to_rad(float(_arg("d11hy", "0.0"))))
	for n in ["mio_head", "mio_hair"]:
		var mi := mio_n.find_child(n, true, false) as Node3D
		if mi == null: print("B11 no ", n); continue
		var g := mi.global_transform
		mi.global_transform = Transform3D(b * g.basis, piv + b * (g.origin - piv))
	print("B11 head up ", _arg("d11hp", "4.0"), " pivot ", piv)   # 試作281: 10° stretched the neck under the chin (輪郭)

func _mio_box(n: String) -> AABB:
	var mi := mio_n.find_child(n, true, false) as MeshInstance3D
	return mi.global_transform * mi.get_aabb() if mi else AABB(mio_n.global_position, Vector3.ZERO)

# the one other light in the room: a door left ajar on a lit passage (behind her in a, at her left in b–d)
var pass_light: OmniLight3D
func _back_light():
	var at := Vector3(-0.45, 0.0, 2.54) if refl == "a" else Vector3(-1.94, 0.0, 1.05)
	var sz := Vector3(0.07, 1.95, 0.02) if refl == "a" else Vector3(0.02, 1.95, 0.07)
	var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = sz; mi.mesh = bm
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(1.0, 0.86, 0.66)
	mi.material_override = m; mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; main.add_child(mi)
	mi.global_position = ROOM + at + Vector3(0, sz.y * 0.5, 0)
	pass_light = OmniLight3D.new(); pass_light.light_color = Color(1.0, 0.84, 0.62)
	pass_light.light_energy = float(_arg("d11door", "0.8" if refl == "a" else ("0.10" if b11 and not c11 and face11 in ["", "b"] else "0.35"))); pass_light.omni_range = 4.5; pass_light.omni_attenuation = 1.2
	pass_light.shadow_enabled = true; pass_light.light_cull_mask = 1 | MIO_LAYER; pass_light.light_specular = 0.3
	pass_light.set_meta("own_shadow", true); main.add_child(pass_light)
	pass_light.global_position = ROOM + at + Vector3(0.0 if refl == "a" else 0.25, 1.15, -0.25 if refl == "a" else 0.0)
	# 2026-11-29 21時（ユーザー「うつりこみはコレが基準」、11月19日の画）: in the dead glass she is given back by the mirror itself
	# (her size, her hair, her bowed head as they are), not her face picture laid in. She was unlit from the glass's side (a dark
	# shape with two white eyes): a faint light from the set's left lights half her face for the mirror. Its light is gone by the
	# time the last cut dissolves in (_room_tick), so that picture is as it was. (A trial, --d11mface=1: the mirror still gave her
	# back unlit, only the whites of her eyes. Not on by default; her face picture is laid in instead)
	if b11 and face11 != "" and float(_arg("d11mfl", "0")) > 0.0:
		mface_light = OmniLight3D.new(); mface_light.light_color = Color(0.92, 0.95, 1.0)
		mface_light.light_energy = float(_arg("d11mfl", "0.5")); mface_light.omni_range = 1.4; mface_light.omni_attenuation = 1.6
		mface_light.light_cull_mask = MIO_LAYER; mface_light.shadow_enabled = false; mface_light.light_specular = 0.1
		main.add_child(mface_light); mface_light.global_position = ROOM + Vector3(seat_x - 0.32, EYE.y + 0.22, EYE.z - 0.42)
		mface_light.set_meta("e", mface_light.light_energy)
	if b11 and not c11 and face11 in ["", "b", "b2", "d2"]: _b_deck_light()   # 試作281（ユーザー「暗い所に青い胸像の影だけ」）: d2 (the default) had none: in the dead glass she was a blue shape
	if b11: _b_finger()
	# the last cut of d: from the set's side, at her face
	look_cam = Camera3D.new(); look_cam.fov = 30.0; main.add_child(look_cam)
	look_cam.global_transform = Transform3D(Basis(), ROOM + Vector3(seat_x + 0.05, 0.60, 0.16)).looking_at(ROOM + Vector3(seat_x, EYE.y - 0.02, EYE.z), Vector3.UP)
	look_cam.cull_mask = 0xFFFFF & ~(2 | SCR_LAYER)
	if refl == "e":   # the set's-side picture, drawn apart and laid over the view as it dissolves in (under the print)
		face_vp = SubViewport.new(); face_vp.size = get_viewport().get_visible_rect().size; face_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(face_vp); main.remove_child(look_cam); face_vp.add_child(look_cam); look_cam.current = true
		look_cam.global_transform = Transform3D(Basis(), ROOM + Vector3(seat_x + 0.05, 0.60, 0.16)).looking_at(ROOM + Vector3(seat_x, EYE.y - 0.02, EYE.z), Vector3.UP)
		# 試作265（ユーザー 2026-11-21 8時「いま角度がついてる。それをどうしようか」）: --d11lcx / --d11lcy move the set's-side camera
		# (now 5 cm to the side and 6 cm under her eyes); --d11front = straight in front, at the height of her eyes
		if d2def or _arg("d11lcx", "") != "" or _arg("d11lcy", "") != "" or "--d11front" in OS.get_cmdline_user_args():
			var fr := d2def or "--d11front" in OS.get_cmdline_user_args()
			# 試作281（ユーザー「最後の顔、輪郭と顔の歪みが気になる」）: 58 cm off at fov 24 the lens drew her long in the jaw and wide
			# in the cheek. From 22 cm further back (inside the set, which this camera does not see) at fov 17.5: the same framing, the face flatter and true
			var cp := ROOM + Vector3(seat_x + float(_arg("d11lcx", "0.0" if fr else "0.05")), float(_arg("d11lcy", str(EYE.y - 0.02) if fr else "0.60")), 0.16 - (float(_arg("d11lback", "0.22")) if d2def else 0.0))
			look_cam.global_transform = Transform3D(Basis(), cp).looking_at(ROOM + Vector3(seat_x, EYE.y - 0.02, EYE.z), Vector3.UP)
		# 試作266（ユーザー 2026-11-21 9時「顔にちょいクローズアップは？」）: the same still camera, framed a little closer from the start
		if d2def or _arg("d11lfov", "") != "": look_cam.fov = float(_arg("d11lfov", "17.5"))
		var fl := CanvasLayer.new(); fl.layer = 9; add_child(fl)
		face_tr = TextureRect.new(); face_tr.texture = face_vp.get_texture(); face_tr.set_anchors_preset(Control.PRESET_FULL_RECT)
		face_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; face_tr.modulate.a = 0.0; face_tr.mouse_filter = Control.MOUSE_FILTER_IGNORE; fl.add_child(face_tr)
		if c11 or face11 != "":
			scr_mat.set_shader_parameter("face_tex", face_vp.get_texture())
			for k in ["fk", "ffl", "fdbg", "fk3", "fsh", "gmix", "gk", "goff", "mface", "mk"]:
				if _arg("d11" + k, "") != "": scr_mat.set_shader_parameter(k, float(_arg("d11" + k, "")))
			if _arg("d11gbase", "") != "": var gb := _arg("d11gbase", "").split(","); scr_mat.set_shader_parameter("gbase", Vector3(float(gb[0]), float(gb[1]), float(gb[2])))
	pan_cam = Camera3D.new(); pan_cam.fov = float(_arg("d11panfov", "38")); main.add_child(pan_cam)
	pan_cam.cull_mask = 0xFFFFF   # it sees the set from outside, and her
	pan_cam.global_transform = Transform3D(Basis(), ROOM + PAN_AT)

func _pan_yaw(k: float) -> float:
	# from the dead glass to her face
	var a := ROOM + Vector3(TV_C.x - 0.02, TV_C.y, 0.10) - pan_cam.global_position
	var b := ROOM + Vector3(seat_x, EYE.y - 0.03, EYE.z) - pan_cam.global_position
	var ya := atan2(-a.x, -a.z); var yb := atan2(-b.x, -b.z)
	return lerp_angle(ya, yb, k)

func _arg(k: String, dflt: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % k): return a.substr(k.length() + 3)
	return dflt

# ================================================================ time
func _target_trk(t: float) -> float:
	# where the knob has to be: the tape was stretched in two places, so it wanders twice
	return 0.62 + 0.11 * smoothstep(20.0, 25.0, t) - 0.16 * smoothstep(29.5, 33.0, t)

func _err() -> float:
	return clampf(absf(trk - _target_trk(tape_t)) / 0.30, 0.0, 1.0)

var RW330 := not "--norw330" in OS.get_cmdline_user_args()
const RW_FROM := 25.6
const RW_TO := 37.8          # (at 38 she comes on, at 40 she has Mio's sleeve)
var said_gone := false
var lost330 := false         # a line of these seconds went by unread
func _rew330_begin():
	if tline.has("lb"): tline = {}      # (not counted: it is said again)
	_nv_stop(); nv_n = 2; lost330 = false
	_clear_page(); named.clear(); last_who = ""

func _clock(dt: float) -> bool:
	if card11_t > 0.0:
		card11_t -= dt; player.look_enabled = false
		if card11_t <= 0.0: card11.visible = false; player.look_enabled = true
		return false
	card11.visible = false
	room_t += dt
	_room_tick(dt)
	if st != PLAYING: return false
	# 2026-11-20: the tape from 0:20 (the second cassette's head). Before 3:29:54 and after the night's 61 s the hall is
	# still (the 第4章 night does not run): the 2:30 part from the record, Makoto's voice at 4:00. Ｆ held runs it fast.
	var ff := Input.is_key_pressed(KEY_F) or demo_ff
	# 2026-12-05（決定事項、点検の提案1）: at 3:00 the fast run stops by itself and the two minutes she is gone (up to Makoto)
	# run at the tape's own speed, the empty 土間 and the far door. Running fast they went by in 0.3 s
	# (試作333 の感想「3:00から早送りできない」: the stop at 3:00 is gone; --ch11hold300 for it as it was)
	if ff and not post and night_n < N300 - 2.0 and night_n + dt * FF_RATE >= N300 - 2.0 and "--ch11hold300" in OS.get_cmdline_user_args():
		night_n = N300 - 2.0; ff_hold_to = N300 + 126.0; print("STORY ch11 ff stops at 3:00")
	if night_n < ff_hold_to: ff = false
	ff_on = ff and not (night_n >= N330 - 1.0 and not post)
	var was_rew := rew_on
	rew_on = not ff_on and night_n < N330 and not post and (Input.is_key_pressed(KEY_R) or demo_rew) and night_n > N230 - 8.0
	if ff_on: used_ff = true
	ff_real = ff_real + dt if ff_on else 0.0
	if ff_real > 0.3 and lines_box and lines_box.get_child_count() > 0: _clear_box(lines_box)   # 2026-12-27（採点「2時半の台詞が 3:29:59 まで残る」）: what was said there is behind her once the tape runs
	var rate := FF_RATE if ff_on else (-FF_RATE if rew_on else 1.0)
	if rew_on and not was_rew: Sound.one(self, "tape_clunk", -8.0); _tape_close(); _clear_page(); named.clear(); last_who = ""
	if rew_on:   # the lines passed on the way back are ahead of her again
		night_n = maxf(N230 - 8.0, night_n - dt * FF_RATE)
		pre_q = pre_all.filter(func(e): return float(e[0]) > night_n)
		_pre_tick(dt); return false
	if night_n < N330 or post:
		night_n += dt * rate
		if not post and night_n >= N330: night_n = N330; tape_t = 0.0; clock = NIGHT_AT; _hall_mio_pose("gone"); return true
		_pre_tick(dt)
		_typing(dt)
		if post and night_n >= N_END: _end_tape()
		return false
	# 2027-01-01（ユーザー「すべて直しましょう」、遊んだ記録 1）: the tracking wanders again just as she says 「……ようたと、おなじ。」, and with
	# the knob not found in time the line was gone for good. While Natsuki stands there (nothing on the tape moves on but her words) Ｒ
	# runs these seconds back and they are said again. (--norw330: as it was)
	rew_on = RW330 and tape_t > RW_FROM + 0.4 and tape_t < RW_TO and (Input.is_key_pressed(KEY_R) or demo_rew)
	if rew_on and not was_rew: Sound.one(self, "tape_clunk", -8.0); _rew330_begin()
	if was_rew and not rew_on and tape_t < RW_TO: Sound.one(self, "tape_clunk", -10.0)
	if rew_on:
		tape_t = maxf(RW_FROM, tape_t - dt * 7.0); night_n = N330 + tape_t
		clock = tape_t + NIGHT_AT; t_now = clock
		li = 0
		while li < LINES.size() and float(LINES[li][0]) < clock: li += 1
		return false
	tape_t += dt
	if tape_t > 55.0 and not said_gone:   # （「……夏希？」 stood under the empty hall for the rest of the tape）
		said_gone = true; _tape_close()
		if lines_box and lines_box.get_child_count() > 0 and not "--saidstay" in OS.get_cmdline_user_args():
			var tw := create_tween(); tw.tween_property(lines_box, "modulate:a", 0.0, 0.8); tw.tween_callback(func(): _clear_box(lines_box); lines_box.modulate.a = 1.0)
	night_n = N330 + tape_t
	clock = tape_t + NIGHT_AT; t_now = clock
	return true

# 試作333 の感想（ユーザー「この一連、よりドラマチックに、ハイクオリティに見せれるかな？？？」）: one way, chosen: from when Natsuki
# comes to the camera until she is down, Mio's eyes close in on the glass, slowly, toward where Natsuki's face is in the picture
# (the room's lens 34° → 23°), and the tracking slips further as it does; after she is down they ease back. Her own look still
# moves within it (the push is a pull on the view, not a lock). --d11nopush: as it was
var pin_k := 0.0
func _push_in(dt: float):
	if "--d11nopush" in OS.get_cmdline_user_args() or post: return
	var want := 0.0
	if tape_t >= 0.0:
		want = smoothstep(TAPE_TAKE - 9.0, TAPE_TAKE + 4.0, clock) * (1.0 - smoothstep(0.0, 4.0, drop_t))
	var was_k := pin_k
	pin_k = move_toward(pin_k, want, dt * 0.12)
	if pin_k <= 0.001:
		if was_k > 0.001: (player.get_node("Head/Camera") as Camera3D).fov = 34.0
		return
	if want < pin_k:   # easing back: the eyes return to the middle of the glass with the lens
		var kb := 1.0 - exp(-dt * 1.5)
		player.yaw = lerp_angle(player.yaw, 0.0, kb); player.pitch = lerp(player.pitch, deg_to_rad(-7.0), kb)
	var cam: Camera3D = player.get_node("Head/Camera")
	cam.fov = lerpf(34.0, 23.0, pin_k * pin_k * (3.0 - 2.0 * pin_k))
	# where her face is in the tape's picture, on the glass
	if want >= pin_k and nrig and is_instance_valid(nrig) and tcam and not tcam.is_position_behind(_nhead()):
		var uv: Vector2 = tcam.unproject_position(_nhead()) / Vector2(vp.size)
		uv = Vector2(0.5, 0.5).lerp(uv.clamp(Vector2(0.2, 0.2), Vector2(0.8, 0.8)), 0.6)   # toward her, the glass kept in the picture
		# (the tape's right is the room's -x: 334's first run. Its top is up: 2026-12-22, the eyes rose to the lintel while she fell out of the foot)
		var on_glass := ROOM + TV_C + Vector3((0.5 - uv.x) * SCR.x, (0.5 - uv.y) * SCR.y, 0.0)
		var to := on_glass - cam.global_position
		var yw := atan2(-to.x, -to.z); var pt := asin(clampf(to.normalized().y, -1.0, 1.0))
		var kk := 1.0 - exp(-dt * 1.2 * pin_k)
		player.yaw = lerp_angle(player.yaw, yw, kk); player.pitch = lerp(player.pitch, pt, kk)
	# the picture comes apart a little more the closer she gets
	scr_mat.set_shader_parameter("err", maxf(_err(), 0.35 * pin_k))

func _room_tick(dt: float):
	var cam: Camera3D = player.get_node("Head/Camera")
	var deck_at := ROOM + Vector3(0, 0.20, 0.11)
	var at_deck: bool = (-cam.global_basis.z).angle_to(deck_at - cam.global_position) < deg_to_rad(22.0)   # 試作281: 14° was narrow
	var e := _err()
	# 試作281（ユーザー「早送り中は映像の乱れをなくす」）: the picture no longer tears while it runs fast
	scr_mat.set_shader_parameter("tm", room_t)
	var hw_ := tswing >= 0.0 and tswing < 0.9 and not post and not "--noblowhold" in OS.get_cmdline_user_args()
	hold_in = 0.9 if hw_ else hold_in - dt
	hold_k = move_toward(hold_k, 1.0 if hold_in > 0.0 else 0.0, dt / (0.10 if hold_in > 0.0 else 0.5)); scr_mat.set_shader_parameter("hold", hold_k)
	scr_mat.set_shader_parameter("err", 0.0 if ff_on or rew_on else e)   # the tracking's tearing too: running fast, the picture holds still
	# 試作220：before E the set is on the deck's blue (never the dead glass); off only at the end
	scr_mat.set_shader_parameter("on", 1.0 if st == PLAYING else (3.0 if off_t >= 0.0 else 2.0))
	glow.light_energy = 0.55 if st == PLAYING else (0.0 if off_t > 0.12 else 0.8)
	if b11 and off_t >= 0.0 and off_t <= 0.12: glow.light_energy = 1.8     # the set going off: the room flares once, then the dark
	if off_t >= 0.0:
		off_t += dt
		scr_mat.set_shader_parameter("off_t", off_t)
		scr_mat.set_shader_parameter("rk", float(_arg("d11rk", "1.4" if refl == "a" else ("1.5" if refl == "c" else "1.1"))))
		_mirror_cam(get_viewport().get_camera_3d().global_position if not pan else cam.global_position)
		rvp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	knob.rotation.z = (trk - 0.5) * 4.4
	_deck_keys(dt)
	player.look_enabled = not on_knob and st != ENDED
	match st:
		ROOM_WAIT:
			note_lb.text = T(String(B("十一.部屋")[0].note)) if at_deck else ""
			if demo11 and room_t > 3.0:
				player.pitch = lerp(player.pitch, deg_to_rad(-38.0), 1.0 - exp(-dt * 3.0))
				if at_deck and room_t > 5.0: _play()
		PLAYING:
			var G: Array = B("テープ.案内")
			# 2026-11-21 (review): the fast-forward was never told; before 3:30 a clear picture shows it
			# 2026-12-23: how the tape is run comes first, and stays until she has run it once (it only showed on a clear picture, and the
			# picture is not clear until the knob is found: it was never seen)
			var can_run: bool = night_n < N330 - 2.0 and not post and G.size() > 2
			if can_run and not used_ff and room_t - play_room_t > 1.2 and not on_knob and (room_t - play_room_t < 9.0 or e <= 0.2): note_lb.text = T(String(G[2].note))
			elif RW330 and lost330 and tape_t < RW_TO and not rew_on and G.size() > 3: note_lb.text = T(String(G[3].note))
			elif on_knob: note_lb.text = T(String(G[1].note))
			elif e > 0.2: note_lb.text = T(String(G[0].note))
			elif can_run and not ff_on and not rew_on: note_lb.text = T(String(G[2].note))
			else: note_lb.text = ""
			if tape_t < 1.6:                     # the key pressed, her eyes go back up to the picture
				var ku := 1.0 - exp(-dt * 4.0)
				player.yaw = lerp_angle(player.yaw, 0.0, ku); player.pitch = lerp(player.pitch, deg_to_rad(-7.0), ku)
			_push_in(dt)
			osd_trk.text = ("トラッキング " + "-".repeat(int(trk * 16.0)) + "|" + "-".repeat(16 - int(trk * 16.0))) if on_knob else ""
			var ns := N0 + int(night_n)
			stamp.text = "AM %d:%02d:%02d" % [ns / 3600, (ns / 60) % 60, ns % 60]
			# 2026-12-23（ユーザー、試作349「時間の表示が二重になっているように感じられる」）: the camcorder's clock is in the picture, and the
			# same clock ran on the deck under it. While the set is on the deck shows what it is doing; the clock is the picture's
			if counter: counter.text = "早送り" if ff_on else ("巻戻し" if rew_on else "再生")
			osd.text = "早送り" if ff_on else ("巻戻し" if rew_on else "再生")
			osd.visible = ff_on or rew_on or room_t - play_room_t < 4.0 or (tape_t >= 0.0 and tape_t < 4.0 and not post)
			_tape_swing(dt)
			if demo11: _demo11(dt)
		ENDED:
			end_t2 += dt
			note_lb.text = ""
			if counter and off_t < 0.0: counter.text = "停止"
			elif counter and rw_t < 0.0: counter.text = _clock_txt(N_END)
			_rewind_tick(dt)
			if b11: _b_tick()
			# her eyes go down to the deck's two keys; the set goes off; her eyes come back up to the glass (試作220)
			if end_t2 > 2.0 and end_t2 < (RW_RISE if refl == "e" else 9.5):
				var k := 1.0 - exp(-dt * 1.6)
				player.yaw = lerp_angle(player.yaw, deg_to_rad(-8.5), k); player.pitch = lerp(player.pitch, deg_to_rad(-36.5), k)
				cam.fov = lerp(cam.fov, 17.0, k * 0.7)
			if end_t2 > 8.0 and off_t < 0.0: off_t = 0.0; print("STORY ch11 set off")
			if end_t2 > (RW_RISE if refl == "e" else 9.5) and rw_t < 0.0:
				var k := 1.0 - exp(-dt * (0.55 if refl == "e" else 1.1))   # e: slowly
				# 2026-12-06: a little lower than before, so the deck's keys (the lit 巻き戻し) are at the foot of the picture under the glass
				player.yaw = lerp_angle(player.yaw, 0.0, k); player.pitch = lerp(player.pitch, deg_to_rad(float(_arg("d11rwpitch", "-7.0"))), k)
				cam.fov = lerp(cam.fov, 34.0, k)
			if pan and end_t2 > 9.5:
				if not pan_cam.current: pan_cam.current = true; print("STORY ch11 pan cam")
				var pk := smoothstep(11.5, 16.0, end_t2)
				pan_cam.global_transform = Transform3D(Basis(Vector3.UP, _pan_yaw(pk)) * Basis(Vector3.RIGHT, deg_to_rad(-4.0)), ROOM + PAN_AT)
			for a in OS.get_cmdline_user_args():   # check stills: --d11shot=<seconds after the tape>:<png>
				if a.begins_with("--d11shot=") and not has_meta("shot_done"):
					var q := a.substr(10).split(":")
					if end_t2 >= float(q[0]): set_meta("shot_done", true); _save_shot(q[1])
			if refl == "e" and rw_t < 0.0:
				# 2026-11-19 21時（ユーザー「映りこませる画面、いまより+1秒、ディゾルブも+1秒、テレビ側から澪を捉えたショットは+2秒。
				# そこからエンドロール。仮の文字を1分流して。音（音楽の冗談）を入れて」）
				var frz := float(_arg("d11freeze", "23.0" if face11 in ["d2", "b2"] else "999")) + face_off
				if end_t2 <= frz and (end_t2 > 16.0 + face_off or ((c11 or face11 != "") and off_t >= 0.0)): face_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
				if mface_light and face_tr: mface_light.light_energy = float(mface_light.get_meta("e")) * (1.0 - clampf(face_tr.modulate.a * 3.0, 0.0, 1.0))
				# 試作264（ユーザー 2026-11-21 6時「もっとしっかり見せたい、大人は判ってくれない、みたいな」）: her eyes on the lens, then the
				# picture stops dead, held into the black (the camera does not move)
				if end_t2 > frz and face_vp.render_target_update_mode != SubViewport.UPDATE_DISABLED:
					face_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
					if main.riso: main.riso.set_shader_parameter("print_fps", 0.0)   # the print's grain stops too: a dead still
					print("B11 freeze t=%.2f" % end_t2)
				face_tr.modulate.a = smoothstep(16.5 + face_off, 19.5 + face_off, end_t2)
				cred_at = CREDITS_AT + face_off
			if refl == "e" and end_t2 > cred_at and black2.color.a < 1.0:
				black2.color.a = 1.0; print("STORY ch11 black (e) rewound=%s" % (rw_t >= 0.0)); _end_line()
			if refl == "e" and end_t2 > cred_at + LINE_HOLD and credits == null:
				if end_lb: end_lb.queue_free(); end_lb = null
				_credits()
			if end_lb: end_lb.modulate.a = smoothstep(cred_at + 0.6, cred_at + 1.6, end_t2) * (1.0 - smoothstep(cred_at + LINE_HOLD - 1.0, cred_at + LINE_HOLD, end_t2))
			if credits: credits.position.y = lerp(credits_y0, -credits.size.y, clampf((end_t2 - cred_at - LINE_HOLD) / CREDITS_LEN, 0.0, 1.0))
			if refl == "d" and end_t2 > 10.0 and not look_cam.current:
				look_cam.current = true; print("STORY ch11 her face")
			if end_t2 > (cred_at + LINE_HOLD + CREDITS_LEN if refl == "e" else 22.0) and (refl == "e" or not has_meta("endstill")):
				st = BLACK; black2.color.a = 1.0
				print("STORY ch11 black room_t=%.1f heard %d/%d" % [room_t, heard_clear, heard_all])
		BLACK:
			end_t2 += dt; black_t += dt
			if demo11 and end_t2 > 12.0:
				print("DEMO DONE t=%.1f fails=%d (ch11, heard %d/%d)" % [room_t, DEMO_FAILS, heard_clear, heard_all]); demo11 = false
				if "--demoquit" in OS.get_cmdline_user_args(): get_tree().quit()
			# 2026-12-14（やること一覧 2-10）: ten seconds of the black, then the title screen. The night is marked as played through,
			# and CONTINUE is no more (a new night begins with NEW GAME)
			if black_t > 10.0 and not went_title:
				went_title = true
				var tp := Title._prefs(); tp["play"] = ""; tp["done"] = int(tp.get("done", 0)) + 1; Title._save_prefs(tp)
				print("STORY ch11 to the title (played through %d)" % int(tp.done))
				main.to_title()

func _play():
	st = PLAYING; tape_t = 0.0; play_room_t = room_t
	# 試作333 の感想（ユーザー「3:00から早送りできない」「いっそのこと、早く3:30にたどり着く設計にしたほうがいいんじゃないかな？」）:
	# the cassette is in at 2:29:50 (where it was stopped), a breath before the door's half hour; from there to 3:30 is Ｆ
	if not jumped: night_n = N230 - 8.0 if not "--ch11from0" in OS.get_cmdline_user_args() else 0.0; tape_t = -1.0; _pre_build()
	for a in OS.get_cmdline_user_args():   # check stills: the tape from this count on (N230 = 2:30)
		if a.begins_with("--ch11n="): night_n = float(a.substr(8))
	note_lb.text = ""
	print("STORY ch11 play room_t=%.1f" % room_t)

func _end_tape():
	_tape_close()
	_nv_stop()
	st = ENDED; end_t2 = float(get_meta("endat", 0.0))
	_clear_page(); cur = {}
	print("STORY ch11 tape end t=%.1f" % tape_t)

# ================================================================ what the night does on the tape
func _do4(what: String):
	match what:
		"strike", "strike2":
			if not _swing_rec().is_empty(): return   # the record's own blows are on their way (_tape_queue)
			tswing = 0.0; tswings += 1; tswing_what = "head"
		"end": _end_tape()
		"after": post = true; print("STORY ch11 after t=%.1f" % tape_t); _tcam_nod()
		_: super._do4(what)

# 2026-12-27（採点 90点2回目「4時のテープで、倒れた夏希とわかる物が映らない」）: she lies straight under the camera, and what stood in the
# frame below it was the newel post, seen down its length (a black wedge), with her shins beside it. The clamp on the rail gives after the
# blows: the camera swings off the post's side and hangs, and it has her, from her feet to her head and the blood. (--nonod: as it was)
# 2026-12-27（採点 90点3回目「カメラが急に真上から見る理由がわからない」、2人）: the clamp gives a little with each blow, on the tape, before their eyes; at the
# last it lets go
var give_n := 0
var hold_k := 0.0; var hold_in := 0.0
func _tcam_give():
	if tcam == null or give_n >= 3 or "--nonod" in OS.get_cmdline_user_args(): return
	give_n += 1
	var a := tcam.global_transform; var b := Transform3D(a.basis * Basis(Vector3.BACK, 0.075) * Basis(Vector3.RIGHT, -0.045), a.origin + Vector3(0.0, -0.008, 0.0))
	create_tween().tween_method(func(k: float): tcam.global_transform = Transform3D(a.basis.orthonormalized().slerp(b.basis.orthonormalized(), k), a.origin.lerp(b.origin, k)), 0.0, 1.0, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

func _tcam_nod():
	if tcam == null or nsk == null or "--nonod" in OS.get_cmdline_user_args(): return
	var B := func(n: String) -> Vector3: return nsk.global_transform * nsk.get_bone_global_pose(nsk.find_bone(n)).origin
	var head: Vector3 = B.call("head"); var hip: Vector3 = B.call("pelvis"); var from := tcam.global_transform
	if Vector2(head.x - from.origin.x, head.z - from.origin.z).length() > 2.4: _tcam_give(); return   # (she did not fall under it: nothing there for it to hang over)
	var side := hip - from.origin; side.y = 0.0; side -= (head - hip).normalized() * side.dot((head - hip).normalized())   # off the post, toward her
	var at := from.origin + side.limit_length(_arg_f("--nodside=", 0.20)) + Vector3(0.0, -0.06, 0.0)
	var aim := head.lerp(hip, _arg_f("--nodaim=", 0.45)); var up := hip - head; up.y = 0.0
	var to := Transform3D(Basis.looking_at(aim - at, up.normalized()) * Basis(Vector3.BACK, 0.10), at)
	print("NOD from %s to %s head %s" % [from.origin, at, head])
	create_tween().tween_method(func(k: float): tcam.global_transform = Transform3D(from.basis.orthonormalized().slerp(to.basis.orthonormalized(), k), from.origin.lerp(to.origin, clampf(k, 0.0, 1.0))), 0.0, 1.0, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

# Mio is under the camera, out of its frame. The tripod is in her hands from the second she took it up in 第4章;
# what the tape has of her is the tripod coming into the frame, twice.
# the night as she played it: her swings at 3:30 (fps.gd rec_swings), placed so her first blow to the head comes when
# the script's first strike does. Nothing kept (a chapter reached from the menu): the two strikes of the script.
func _swing_rec() -> Array:
	var r = get_flag("swing_0330", null)
	if not (r is Array) or r.is_empty(): return []
	var first := -1
	for i in r.size():
		if String(r[i][1]) == "head": first = i; break
	return r if first >= 0 else []

var tqueue_made := false
var drop_t := 0.0
func _tape_queue():
	if tqueue_made: return
	tqueue_made = true
	var r := _swing_rec()
	if r.is_empty(): return
	var t0 := 0.0
	for e in r:
		if String(e[1]) == "head": t0 = float(e[0]); break
	var strike_at := 46.0 + NIGHT_AT
	for e in LINES:
		if e.size() > 2 and e[1] == "do" and e[2] == "strike": strike_at = float(e[0]); break
	# 2026-11-21 (review): the night's gaps squeezed into the tape's minute: at most three swings before her first blow
	# to the head, within 2.4 s of it, the rest within 4 s after it, never before she has the tripod (TAPE_TAKE);
	# fewer than two blows to the head (a record cut short): the script's second strike stands in
	var before := []; var after := []
	for e in r: (before if float(e[0]) < t0 else after).append(e)
	before = before.slice(maxi(0, before.size() - 3))
	var span_a := 0.0
	for e in after: span_a = maxf(span_a, float(e[0]) - t0)
	var ka := 1.0 if span_a <= 4.0 else 4.0 / span_a
	var span_b := 0.0
	for e in before: span_b = maxf(span_b, t0 - float(e[0]))
	var kb := 1.0 if span_b <= 2.4 else 2.4 / span_b
	for e in before: tqueue.append([maxf(TAPE_TAKE + 0.3, strike_at - (t0 - float(e[0])) * kb), String(e[1])])
	var heads := 0
	for e in after:
		tqueue.append([strike_at + (float(e[0]) - t0) * ka, String(e[1])])
		if String(e[1]) == "head": heads += 1
	if heads < 2: tqueue.append([strike_at + 1.2, "head"]); tqueue.sort_custom(func(x, y): return float(x[0]) < float(y[0]))
	print("STORY ch11 swings from the night: ", tqueue.size())

func _tape_swing(dt: float):
	_tape_queue()
	if not tqueue.is_empty() and tswing < 0.0 and clock >= float(tqueue[0][0]):
		tswing = 0.0; tswings += 1; tswing_what = String(tqueue[0][1]); tqueue.pop_front()
	if clock < TAPE_TAKE:
		_tape_mio_edge(gp(4.90, 5.70, 1.5) if nstate == "out" else _nhead())   # to the kitchen's door, then to her as she comes
		return   # 2026-11-14: she takes it up only after Natsuki has caught her sleeve and her hand has hit it
	_legs_shut()
	if weapon.get_parent() != main:
		weapon.get_parent().remove_child(weapon); main.add_child(weapon)
	var hands := gp(TAPE_MIO[0] + 0.12, TAPE_MIO[1] - 0.25, 1.18)
	var tgt := gp(NPATH[-1][0], NPATH[-1][1], 1.5) if nstate == "out" else _nhead()
	# 試作333 の感想（ユーザー「澪が三脚を持っているように見せる（今は澪の頭の上に三脚が浮いてるだけ）」）: the tripod was held at
	# a fixed point a step off where her body stood. She is placed first, and the grip is at her right shoulder, before her;
	# both her hands go to it (reach.gd), the left lower down the legs
	_tape_mio_edge(tgt)
	if mio_edge_on:
		var mr: Node3D = main._rig_of("mio")
		hands = mr.global_transform * Vector3(-0.10, 1.12, 0.30)
	var dir := tgt - hands; dir.y = 0.0; dir = dir.normalized()
	var ang := -0.22                       # held upright against her shoulder
	if tswing >= 0.0:
		tswing += dt
		var k := tswing / 0.9
		if k < 0.3: ang = lerp(-0.22, -0.75, smoothstep(0.0, 0.3, k))
		elif k < 0.5: ang = lerp(-0.75, 1.55, pow((k - 0.3) / 0.2, 2.0))
		else: ang = lerp(1.55, -0.22, smoothstep(0.5, 1.0, k))
		if k >= 0.44 and not swing_hit:
			swing_hit = true
			if tswing_what != "miss": _blow(tswing_what == "head"); _tcam_give()
		if k >= 1.0: tswing = -1.0; swing_hit = false
	# 2026-11-29（ユーザー、試作300 #40「三脚が映り続けているのはおかしいか」）: after the second blow to the head she stood on
	# with it upright at her shoulder, in the picture to the tape's end. A little after she is down, it comes down out of the
	# frame (to the boards beside her, under the camera, as 第4章 leaves it)
	if head_hits >= 2 and tswing < 0.0:
		drop_t += dt
		var dk := smoothstep(2.5, 4.0, drop_t)
		# 2026-12-29（ユーザー「倒れている位置、それで合ってる？　最後のテープの記録との整合性確認して」）: she lay in the same place in every chapter, but the
		# tripod that 第5章 and 第6章 have beside her was not on the tape. It goes down to that very place and stays (--tapenotri: as before)
		if dk > 0.0 and not "--tapenotri" in OS.get_cmdline_user_args():
			if lay_from == null: lay_from = weapon.global_transform
			var T5 = load("res://scripts/ch5.gd"); var e2 := smoothstep(2.7, 3.35, drop_t); var to5: Transform3D = T5.tripod_down()
			var lf: Transform3D = lay_from
			weapon.global_transform = Transform3D(lf.basis.get_rotation_quaternion().slerp(to5.basis.get_rotation_quaternion(), e2), Vector3(lerpf(lf.origin.x, to5.origin.x, e2), lerpf(lf.origin.y, to5.origin.y, e2 * e2), lerpf(lf.origin.z, to5.origin.z, e2)))
			weapon.visible = true
			if e2 > 0.05:   # out of her hands
				for h in [hand_r, hand_l]: if h != null and is_instance_valid(h): h.w = 0.0
			return
		hands.y -= 1.2 * dk; ang = lerpf(ang, 1.2, dk)
		weapon.visible = dk < 0.999
	var axis := Vector3.UP.cross(dir).normalized()
	var wt := Transform3D(Basis(axis, ang) * Basis(Vector3.UP, atan2(dir.x, dir.z)), hands) * Transform3D(Basis(), Vector3(0, -0.42, 0))
	if clock < TAPE_TAKE + 0.5:   # drawn from where it stands to her hands, not there at once
		_weapon_rest(); wt = weapon.global_transform.interpolate_with(wt, smoothstep(0.0, 0.5, clock - TAPE_TAKE))
	weapon.global_transform = wt
	_tape_hands(hands, Basis(axis, ang) * Basis(Vector3.UP, atan2(dir.x, dir.z)))

var lay_from = null
var hand_r: Node
var hand_l: Node
func _tape_hands(grip: Vector3, b: Basis):
	if not mio_edge_on or not weapon.visible:
		for h in [hand_r, hand_l]:
			if h != null and is_instance_valid(h): h.w = 0.0
		return
	if hand_r == null or not is_instance_valid(hand_r):
		hand_r = _reach("mio", null, grip); hand_l = _reach("mio", null, grip); hand_l.side = "l"
	hand_r.target = grip; hand_l.target = grip + b * Vector3(0, -0.24, 0)
	hand_r.w = 1.0; hand_l.w = 1.0

# 2026-12-05（ユーザー、試作315 #31「澪の姿も写っているのがカメラの構図的には自然。ただ…振り下ろしている姿を見せると…安っぽく
# 見えるかな？」）: her back and her shoulder come into the bottom edge of the frame, under the camera, from when she takes the
# tripod up until it comes down; not all of her, not her face. The tape runs on (to 4:20, 第6章)
var mio_edge_on := false
const BACK_AT := [4.29, 3.27]
var edge_yaw := 99.0
func _tape_mio_edge(tgt: Vector3):
	if mio_h == null or "--d11noedge" in OS.get_cmdline_user_args(): return
	# 2026-12-22: from 3:30 on she is there (fps.gd TAPE_MIO), not only from when she takes the tripod up. --tapenobump: as before
	var early: bool = tape_t >= 0.0 and not post and not "--tapenobump" in OS.get_cmdline_user_args()
	var want: bool = (clock >= TAPE_TAKE or early) and not (head_hits >= 2 and drop_t > 3.5)
	var rig: Node3D = main._rig_of("mio")
	if want and not mio_edge_on:
		mio_edge_on = true; mio_pose = "edge"
		rig.visible = true
		if mio_h.blanket: mio_h.blanket.visible = false
		main.set_stand("mio", "talk/idle", 0.2)
	elif not want and mio_edge_on:
		mio_edge_on = false; rig.visible = false; mio_pose = "gone"
	if not mio_edge_on: return
	var at := [float(_arg("d11mx", str(TAPE_MIO[0]))), float(_arg("d11my", str(TAPE_MIO[1])))]
	# the step back at the back door's sound: half a second, the tripod at the end of it (HEARD_AT)
	var sk := smoothstep(HEARD_AT - 0.45, HEARD_AT + 0.05, door_t) if clock < TAPE_TAKE else 1.0
	var p := gp(MIO_AT[0], MIO_AT[1], 0.0).lerp(gp(at[0], at[1], 0.0), sk)
	# caught by the sleeve she staggers back, away from Natsuki and out of the frame: the tripod is swung from there, and what the
	# tape has of the blows is the tripod (2026-12-05: not all of her, not her face)
	p = p.lerp(gp(BACK_AT[0], BACK_AT[1], 0.0), smoothstep(GRAB_AT + 0.6, GRAB_AT + 1.5, clock))
	# 2026-12-29: the tripod stands on the genkan's side of the box: she comes to the box and reaches over it for it, and back
	var fetch := smoothstep(TAPE_TAKE - 0.7, TAPE_TAKE - 0.1, clock) * (1.0 - smoothstep(TAPE_TAKE + 0.35, TAPE_TAKE + 1.1, clock))
	p = p.lerp(gp(4.42, 2.86, 0.0), fetch)
	var to := tgt - p; to.y = 0.0
	var yaw := atan2(to.x, to.z)
	if edge_yaw > 90.0: edge_yaw = yaw
	edge_yaw = lerp_angle(edge_yaw, yaw, minf(1.0, get_process_delta_time() * 2.5)); yaw = edge_yaw   # she turns with Natsuki; only that
	# the swing goes through her: she leans into it a little as the tripod comes down
	var lean := 0.0
	if clock < TAPE_TAKE: lean = -0.10 * sin(PI * clampf((door_t - HEARD_AT + 0.45) / 0.9, 0.0, 1.0))   # rocked back off it
	lean += 0.30 * fetch
	if tswing >= 0.0: lean = 0.18 * sin(clampf(tswing / 0.9, 0.0, 1.0) * PI)
	rig.global_transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, lean), p)

func _blow(head: bool):
	if not head or head_hits >= 2:   # to the body she rocks; once she is down, the tripod comes down on the boards beside her
		Sound.one(self, "hit", -9.0, _nhead())
		if not head and head_hits == 0: _nv_blow(false)
		print("STORY ch11 blow %s tape_t=%.1f" % ["body" if not head else "again", tape_t])
		return
	head_hits += 1
	_nv_blow(true)
	nap.pause(); nwalk = false
	if head_hits == 1: hit_base = Transform3D(Basis(Vector3.UP, nrig.global_rotation.y), nrig.global_position)
	nbase = hit_base
	if head_hits == 1: _capture(); nstate = "reel"; reel_t = 0.0
	else:
		reel_pose = last_pose.duplicate(true); nstate = "down"; fall_t = 0.0
		if not nv_off: get_tree().create_timer(FALL_END + 1.2, false).timeout.connect(func(): if st == PLAYING and not post: _nv("tape_natsuki_down", -10.0))   # one weak breath after the boards
	print("STORY ch11 blow %d tape_t=%.1f" % [head_hits, tape_t])

# ================================================================ the words, as far as the tracking lets them through
func _event(e: Array):
	match e[1]:
		"do": _do4(e[2])
		"note":
			_tape_close()
			if demo11: print("SAY %.1f %s" % [tape_t, e[2]])
			_line_row("", T(e[2]) if _err() < 0.45 else T("（雑音）"), 26, "note")
			# 試作339（ユーザー 2026-12-16「03後」）: the knocks at 2:30 as the camcorder's mic heard them (the user's own knock)
			if String(e[2]).contains("ノック") and not "--tapesndold" in OS.get_cmdline_user_args(): Sound.one(self, "tape_knock0230", -6.0)
		"say":
			_tape_close()
			named.erase(e[2]); last_who = ""          # every line of a tape's transcript carries who says it
			var r = _line_row(e[2], "")
			tline = {"lb": r[1], "who": e[2], "text": Tw(e[3]), "written": 0.0, "n": 0, "n_all": 0, "n_clear": 0, "sure": e[2] == "澪" and String(e[3]).contains("夏希？")}
			rrow = {"segs": []}
			if e[2] == "夏希": nv_n += 1; _nv("tape_natsuki%d" % nv_n, TV_DB)

# her voice goes as the words do: where the tracking loses a word on the page, it is gone from the sound, into the hiss
const TV_DB := -2.0
var tv_node: Node = null
var tv_top := TV_DB
var tv_cut := 0.0
func _nv_tick(dt: float):
	if not is_instance_valid(nv) or not nv is AudioStreamPlayer: return
	if nv != tv_node: tv_node = nv; tv_top = (nv as AudioStreamPlayer).volume_db; tv_cut = 0.0 if _heard_now() else -34.0
	tv_cut = move_toward(tv_cut, 0.0 if _heard_now() else -34.0, dt * 260.0)
	(nv as AudioStreamPlayer).volume_db = tv_top + tv_cut

# the tracking, moment by moment: the dropouts come in clumps, as the radio's did
func _heard_now() -> bool:
	var wob := 0.5 + 0.5 * sin(tape_t * 4.7 + 2.0 * sin(tape_t * 1.9)) * sin(tape_t * 0.83 + 1.0)
	return (1.0 - _err()) + 0.25 * (wob - 0.5) > 0.72

func _typing(dt: float):
	if not tline.has("lb") or not is_instance_valid(tline.lb): return
	var text: String = tline.text
	if tline.n >= text.length(): return
	tline.written += dt * 9.0             # as it is said, not as a transcript is typed
	var e := _err()
	while tline.n < int(tline.written) and tline.n < text.length():
		var ch := text[tline.n]; tline.n += 1
		if ch == ZW: _seg("ok", ch); continue
		var clear: bool = _heard_now()
		# 試作282（レビュアーの指摘にユーザー賛成「第11章の「……夏希？」は、トラッキングがずれていても必ず聞こえるようにする」）:
		# Mio's own word at the door comes through whole, whatever the tracking does
		if tline.get("sure", false): clear = true
		if ch in "、。……？！　『』": _seg("ok" if clear or e < 0.6 else "gap", ch if clear or e < 0.6 else ""); continue
		tline.n_all += 1
		if clear: tline.n_clear += 1; _seg("ok", ch)
		elif e > 0.75: _seg("noise", "")
		else: _seg("gap", "")
	(tline.lb as Label).text = _wrap_row(_segs_text(rrow.segs))
	if tline.n >= text.length() and tline.n_clear < tline.n_all * 0.75 and tape_t > RW_FROM and tape_t < RW_TO and not post: lost330 = true

func _tape_close():
	if tline.has("lb"):
		heard_all += tline.n_all; heard_clear += tline.n_clear
		print("SAY %.1f %s：%s  (clear %d/%d)" % [tape_t, tline.who, String(tline.text).replace(ZW, ""), tline.n_clear, tline.n_all])
	tline = {}

# ================================================================ her hands
func _unhandled_input(e):
	if card11.visible or st in [ENDED, BLACK]: return
	if st == ROOM_WAIT:
		var press: bool = (e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_E) or (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED)
		if press and note_lb.text != "": _play()
		return
	if st == PLAYING and e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_E and post:
		_end_tape(); return   # 2026-11-20: she may stop it once the 3:30 minute has played (2026-11-21: not before it, or the chapter ended without it)
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_RIGHT: on_knob = e.pressed
	elif e is InputEventMouseMotion and on_knob and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		trk = clampf(trk + e.relative.x * 0.0006, 0.0, 1.0)
	elif on_knob and e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		trk = clampf(trk + (0.004 if e.button_index == MOUSE_BUTTON_WHEEL_UP else -0.004), 0.0, 1.0)

# stills: the tape at t seconds
func _tape_jump(t: float):
	jumped = true; night_n = N330 + t
	_play()
	_hall_mio()   # (the stills had been taken without her)
	player.pitch = deg_to_rad(-7.0)   # 試作220：the chapter starts looking down at the deck; a still of the tape is of the picture
	trk = float(get_meta("trk", _target_trk(t)))
	var placed_n := false
	var place = func():
		var j := 0
		for i in range(NPATH.size() - 1):
			if t + NIGHT_AT > float(NPATH[i][3]) + 3.0: j = i + 1
		ni = j + 1
		var at := gp(NPATH[j][0], NPATH[j][1], NPATH[j][2])
		var m := _mio_eye() - at
		nrig.global_transform = Transform3D(Basis(Vector3.UP, atan2(m.x, m.z) if j >= 2 else 0.0), at)
		_drops_upto(j)
		nap.play("walk/walk"); nap.seek(0.3, true); nap.pause(); nstate = "stand"
	nv_off = true
	while li < LINES.size() and float(LINES[li][0]) <= t + NIGHT_AT:
		clock = float(LINES[li][0]); tape_t = clock - NIGHT_AT
		var e: Array = LINES[li]; li += 1
		if e[1] == "do" and e[2] in ["strike", "strike2"]:
			if not placed_n: place.call(); placed_n = true
			if t >= tape_t + HIT_LAG: _blow(true); reel_t = 9.0; fall_t = 9.0 if head_hits > 1 else -1.0
			else: tswing = t - tape_t
			continue
		_event(e)
		if tline.has("lb"): tline.written = 999.0; _typing(0.0)
	nv_off = false
	if door_t >= 0.0: door_t = 10.0
	if nstate in ["stand", "walk"] and not placed_n: place.call()
	tape_t = t; clock = t + NIGHT_AT

# the unattended run: her hand goes to the knob when the picture tears, and finds the place
func _demo11(dt: float):
	if "--demorw330" in OS.get_cmdline_user_args():   # check only: the knob let be until the line is lost, back, and then found
		if tape_t > 20.0 and tape_t < 33.0 and not has_meta("rw3"):
			trk = 0.35
			if tape_t > 32.0: set_meta("rw3", true)
		if has_meta("rw3") and not has_meta("rw4"):
			demo_rew = tape_t > RW_FROM + 0.5
			if not demo_rew: set_meta("rw4", true)
			trk = _target_trk(27.0); return
	demo_ff = (night_n < N230 - 30.0) or (night_n > N230 + 72.0 and night_n < N330 - 4.0) or (post and night_n < N400 - 3.0) or (post and night_n > N400 + 12.0)
	if "--demorew" in OS.get_cmdline_user_args():   # check only: forward, back, on
		if rew_seen < 2.5 and (rew_seen > 0.0 or night_n > N230 + 1500.0): demo_rew = true; demo_ff = false; rew_seen += dt
		else: demo_rew = false
	var want := _target_trk(tape_t)
	var off := absf(trk - want)
	if off > 0.05 and held_since < 0.0 and room_t - play_room_t > 3.0: held_since = room_t
	on_knob = held_since >= 0.0 and room_t - held_since > 1.2
	if on_knob:
		trk = move_toward(trk, want, dt * 0.09)
		if absf(trk - want) < 0.004: held_since = -1.0; on_knob = false

# ================================================================ 試作260 B
const FACE_SHADER := """shader_type spatial;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D glow_tex : hint_default_black, filter_linear_mipmap;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap;
uniform bool has_nrm = false;
uniform float rough = 0.7;
uniform float spec = 0.5;
uniform vec3 glow_col = vec3(0.85, 0.97, 1.0);
uniform float glow_k = 2.2;
uniform float white_k = 0.0;   // 試作262 D: the whites of the eyes keep a little light in A's shade, so where she looks is read
void fragment() {
	vec4 c = texture(tex, UV);
	ALBEDO = c.rgb; ROUGHNESS = rough; SPECULAR = spec;
	if (has_nrm) NORMAL_MAP = texture(nrm, UV).rgb;
	vec3 gt = texture(glow_tex, UV).rgb;
	EMISSION = glow_col * (gt.r * glow_k + gt.g * white_k);
}"""
var face_sm: ShaderMaterial
func _b_face():
	for mi in mio_n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		for i in m.mesh.get_surface_count():
			var src := m.mesh.surface_get_material(i) as StandardMaterial3D
			if src == null or not src.resource_name.contains("face"): continue
			face_mat = src
			face_sm = ShaderMaterial.new(); var sh := Shader.new(); sh.code = FACE_SHADER; face_sm.shader = sh
			face_sm.set_shader_parameter("rough", src.roughness); face_sm.set_shader_parameter("spec", src.metallic_specular)
			if src.normal_enabled and src.normal_texture: face_sm.set_shader_parameter("nrm", src.normal_texture); face_sm.set_shader_parameter("has_nrm", true)
			face_sm.set_shader_parameter("glow_k", float(_arg("d11catch", "3.0" if c11 or face11 in ["d", "d2", "b2"] else "6.0")))
			face_sm.set_shader_parameter("white_k", float(_arg("d11white", ("0.09" if face11 == "d2" else "0.06") if face11 in ["d", "d2", "b2"] else "0.0")))
			m.set_surface_override_material(i, face_sm)
	if face_sm == null: print("B11 no face material"); return
	for k in ["e0", "e1", "e2", "e3", "b1", "b2"]:
		var pre: String = "c" if c11 else ({"d": "d", "d2": "f", "b2": "g"}.get(face11, ""))
		var p := "res://props/mio_face_states/%s.png" % ((pre + k.substr(1) if k[0] == "e" else pre + k) if pre != "" else k)
		if not ResourceLoader.exists(p): print("B11 no ", p); return
		face_tex[k] = load(p); face_tex[k + "g"] = load(p.replace(".png", "_glow.png"))
	_b_set_face("e0")
	print("B11 face states on ", face_mat.resource_name, " rough ", face_mat.roughness, " nrm ", face_mat.normal_enabled)

# 2026-12-23（ユーザー、試作349「ラストショット、もっといい見せ方あるかな？」）: one way, chosen. Before, whoever wound the tape back saw only the
# deck and the finger, and whoever did not saw only the face: each had half of it. Now both are in one picture. The finger stops
# on 録画; the key's red lamp comes on, and goes, and comes on; the look rises, slowly, until the dead glass is over the hand, and
# each time the lamp comes on her face is in the glass, red, as Natsuki had looked up at the small camera's red dot. Black, on the
# lamp. Then, in the black, one key going down. Which, is not told. --lastold: as it was
const LAST_AT := 17.05
var last_old := "--lastold" in OS.get_cmdline_user_args()
var rec_lamp: OmniLight3D
var lamp_dot: MeshInstance3D
var rec_face: OmniLight3D            # the same lamp as her own body takes it (she is far back in the glass)
var last_click := false
func _last_tick(rt: float, dt: float):
	if last_old: return
	if rec_lamp == null:
		rec_lamp = OmniLight3D.new(); rec_lamp.light_color = Color(1.0, 0.16, 0.06); rec_lamp.light_energy = 0.0; rec_lamp.omni_range = 1.7; rec_lamp.omni_attenuation = 0.7
		rec_lamp.shadow_enabled = false; rec_lamp.light_specular = 0.5; rec_lamp.light_volumetric_fog_energy = 0.0; rec_lamp.light_cull_mask = 1 | 2 | MIO_LAYER
		main.add_child(rec_lamp); rec_lamp.global_position = ROOM + Vector3(REC_X, 0.215, 0.20)
		lamp_dot = MeshInstance3D.new(); var sp := SphereMesh.new(); sp.radius = 0.0034; sp.height = 0.0068; lamp_dot.mesh = sp
		var dm := StandardMaterial3D.new(); dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; dm.albedo_color = Color(0.2, 0.03, 0.02); lamp_dot.material_override = dm
		lamp_dot.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; main.add_child(lamp_dot); lamp_dot.global_position = ROOM + Vector3(REC_X, 0.1985, 0.1135)
		rec_face = OmniLight3D.new(); rec_face.light_color = Color(1.0, 0.13, 0.05); rec_face.light_energy = 0.0; rec_face.omni_range = 5.0; rec_face.omni_attenuation = 0.5
		rec_face.shadow_enabled = false; rec_face.light_specular = 0.3; rec_face.light_cull_mask = MIO_LAYER; rec_face.light_volumetric_fog_energy = 0.0
		main.add_child(rec_face); rec_face.global_position = ROOM + Vector3(REC_X, 0.25, 0.30)
	var on := 0.0
	if rt > 8.2: on = 1.0 if fmod(rt - 8.2, 1.4) < 0.8 else 0.0     # LAST_AT falls 0 s into a lit one
	rec_lamp.light_energy = lerpf(rec_lamp.light_energy, on * float(_arg("d11reclamp", "0.55")), 1.0 - exp(-dt * 22.0))
	rec_face.light_energy = lerpf(rec_face.light_energy, on * float(_arg("d11redface", "2.2")), 1.0 - exp(-dt * 22.0))
	(lamp_dot.material_override as StandardMaterial3D).albedo_color = Color(0.2, 0.03, 0.02).lerp(Color(1.0, 0.30, 0.16), on)
	var k := smoothstep(8.6, 13.4, rt)
	if k > 0.0:
		player.yaw = lerp_angle(deg_to_rad(-8.5), deg_to_rad(float(_arg("d11lastyaw", "-4.0"))), k); player.pitch = deg_to_rad(lerpf(-36.5, float(_arg("d11lastpitch", "-16.8")), k))
		(player.get_node("Head/Camera") as Camera3D).fov = lerpf(17.0, float(_arg("d11lastfov", "46.0")), k)

func _rewind_tick(dt: float):
	# from the set going off (her eyes still on the deck, the key lit) until eight seconds after she is in the glass
	var open := off_t > 0.3 and end_t2 < RW_OPEN + RW_WAIT and rw_t < 0.0
	# 2026-12-10（ユーザーが採った「巻き戻したあとは、光が録画のキーに移る」）: once the counter has stopped, the same thin light
	# slides from 巻戻し to 録画 and stays there into the black
	var on_rec := rw_t >= 0.0 and end_t2 - rw_t > 5.2
	if rw_light and on_rec and not rw_light.has_meta("rec"):
		rw_light.set_meta("rec", true)
		var dx := Vector3(REC_X - RW_KEY.x, 0, 0)
		create_tween().tween_property(rw_light, "global_position", rw_light.global_position + dx, 1.4).set_trans(Tween.TRANS_SINE)
		create_tween().tween_property(rw_spill, "global_position", rw_spill.global_position + dx, 1.4).set_trans(Tween.TRANS_SINE)
		print("STORY ch11 light to rec")
	if rw_light: rw_light.light_energy = move_toward(rw_light.light_energy, float(_arg("d11rwe", "0.32")) if (open or on_rec) else 0.0, dt * 1.5)
	if rw_spill: (rw_spill.material_override as ShaderMaterial).set_shader_parameter("a", rw_light.light_energy / 2.2 * float(_arg("d11rwspill", "0.08")))
	var press := Input.is_key_pressed(KEY_R) or (demo11 and end_t2 > RW_OPEN + float(_arg("d11rwat", "3.0")) and not "--d11norw" in OS.get_cmdline_user_args())
	if open and press:
		rw_t = end_t2; cred_at = rw_t + (11.0 if last_old else LAST_AT)
		if face_tr: face_tr.modulate.a = 0.0
		Sound.one(self, "tape_clunk", -6.0); Sound.one(self, "tape_hiss", -12.0)
		print("STORY ch11 rewind t=%.2f" % end_t2)
	if rw_t < 0.0: return
	var rt := end_t2 - rw_t
	if not last_old and rt > LAST_AT + 0.9 and not last_click: last_click = true; Sound.one(self, "tape_clunk", -3.0); print("STORY ch11 a key goes down in the black")
	if not last_old and rt > 8.6: _last_tick(rt, dt); return
	# her eyes down to the deck, the counter running back, a stop; the finger comes over 再生 and 録画 and stays
	var k := 1.0 - exp(-dt * 1.8)
	player.yaw = lerp_angle(player.yaw, deg_to_rad(-8.5), k); player.pitch = lerp(player.pitch, deg_to_rad(-36.5), k)
	var c3: Camera3D = player.get_node("Head/Camera"); c3.fov = lerp(c3.fov, 17.0, k * 0.7)
	var back := N330 + 1.0
	var rk := smoothstep(0.4, 5.0, rt)
	if counter: counter.text = _clock_txt(lerpf(N_END, back, rk))
	_last_tick(rt, dt)
	if rt > 5.0 and not rw_stop_snd: rw_stop_snd = true; Sound.one(self, "tape_clunk", -8.0); print("STORY ch11 rewound to %s" % _clock_txt(back))

func _b_set_face(k: String):
	if face_sm == null or k == face_now or not face_tex.has(k): return
	face_now = k; face_sm.set_shader_parameter("tex", face_tex[k]); face_sm.set_shader_parameter("glow_tex", face_tex[k + "g"])
	print("B11 face %s t=%.2f" % [k, end_t2])

# the deck's display: the one light left when the set goes off, low and in front of her
func _b_deck_light():
	deck_light = SpotLight3D.new(); deck_light.light_color = Color(0.62, 0.95, 0.88)
	deck_light.light_energy = float(_arg("d11deck", "0.07" if face11 == "b2" else "1.2")); deck_light.spot_range = 1.6; deck_light.spot_attenuation = 0.9
	# 試作281（ユーザー「変。」：暗い所に青い胸像の影だけ）: at .35 her face in the last cut was unlit, a flat cut-out with two glints.
	# The deck's display now reaches her face and shoulders (1.2, 24° → 40°)
	deck_light.spot_angle = 24.0 if face11 == "b2" else 40.0; deck_light.spot_angle_attenuation = 1.5
	deck_light.shadow_enabled = false; deck_light.light_specular = 0.6; deck_light.light_cull_mask = 1 | MIO_LAYER
	main.add_child(deck_light)
	# 試作263 B2: a little off the front, toward the door's side, so the nose and one cheek keep a shadow
	var dx := float(_arg("d11deckx", "-0.30" if face11 == "b2" else "0.0")); var dy := float(_arg("d11decky", "0.10" if face11 == "b2" else "0.0"))
	deck_light.global_transform = Transform3D(Basis(), ROOM + Vector3(0.005 + dx, 0.205 + dy, 0.13)).looking_at(ROOM + Vector3(seat_x, EYE.y - 0.04, EYE.z), Vector3.UP)
	# the display's own glow, so the light has a place in the picture
	var q := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(0.066, 0.020); q.mesh = qm
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(0.55, 0.95, 0.85, 0.08)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	q.material_override = m; q.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; main.add_child(q)
	# (試作333 の感想「表示をきれいに」) the counter in a window of its own, a dark glass over the deck model's printed display,
	# left of the keys and above their row; nothing else on its line
	_box(Vector3(0.0125, 0.2065, 0.1126), Vector3(0.056, 0.024, 0.002), Color(0.015, 0.03, 0.028), 0.15)
	qm.size = Vector2(0.050, 0.018)
	q.global_position = ROOM + Vector3(float(_arg("d11dispx", "0.0125")), float(_arg("d11dispy", "0.2065")), 0.1139)
	# 2026-12-06: the counter in it (the tape's own clock: 4:20:00 when it has run out; back near 3:29 when rewound)
	counter = Label3D.new(); counter.font = Type.cam(); counter.font_size = 32; counter.pixel_size = 0.00026; counter.shaded = false
	counter.modulate = Color(0.80, 1.0, 0.94); counter.render_priority = 20; counter.no_depth_test = true; counter.font_size = 40
	counter.outline_size = 8; counter.outline_modulate = Color(0.0, 0.05, 0.04)   # bright figures with a dark edge: read over the panel's glow
	counter.text = _clock_txt(N_END)
	main.add_child(counter); counter.global_position = q.global_position + Vector3(0, 0, 0.0008)
	# the room's light on the 巻き戻し key alone, while she is in the glass (the door's gap behind her: a thin warm shaft)
	rw_light = SpotLight3D.new(); rw_light.light_color = Color(1.0, 0.86, 0.70); rw_light.light_energy = 0.0
	rw_light.spot_range = 1.2; rw_light.spot_angle = float(_arg("d11rwang", "2.6")); rw_light.spot_angle_attenuation = 0.4
	rw_light.shadow_enabled = true; rw_light.light_specular = 0.2; main.add_child(rw_light)   # (its shaft stops at the key: what is under the deck stays dark)
	var kp := ROOM + RW_KEY + Vector3(0, 0.004, 0.003)
	rw_spill = MeshInstance3D.new(); var sq := QuadMesh.new(); sq.size = Vector2(0.040, 0.034); rw_spill.mesh = sq
	var spm := ShaderMaterial.new(); var sps := Shader.new()
	sps.code = "shader_type spatial;\nrender_mode unshaded, blend_add, cull_disabled, depth_draw_never;\nuniform float a = 0.0;\nvoid fragment() { vec2 d = (UV - 0.5) * vec2(1.0, 1.2); float r = 1.0 - smoothstep(0.18, 0.5, length(d)); ALBEDO = vec3(1.0, 0.82, 0.62) * r * a; }"
	spm.shader = sps; rw_spill.material_override = spm; rw_spill.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; main.add_child(rw_spill)
	rw_spill.global_position = ROOM + Vector3(RW_KEY.x, 0.188, 0.1150)
	rw_light.global_transform = Transform3D(Basis(), kp + Vector3(float(_arg("d11rwlx", "0.06")), float(_arg("d11rwly", "0.14")), float(_arg("d11rwlz", "0.50")))).looking_at(kp, Vector3.UP)   # low, from behind her (the deck's lip shadowed a light from above)

func _clock_txt(n: float) -> String:
	var ns := N0 + int(n)
	return "%d:%02d:%02d" % [ns / 3600, (ns / 60) % 60, ns % 60]

# her right hand (the arm of 第6章, props/mio_arm_r.glb): the forefinger out, the others in; it comes over the two keys and stops
var fin_tip := Vector3.ZERO
var hand_light: OmniLight3D
func _b_finger():
	if not ResourceLoader.exists("res://props/mio_arm_r.glb"): print("B11 no arm"); return
	finger = Node3D.new(); main.add_child(finger)
	var inst: Node3D = (load("res://props/mio_arm_r.glb") as PackedScene).instantiate(); finger.add_child(inst)
	var sk: Skeleton3D = inst.find_children("*", "Skeleton3D", true, false)[0]
	var to_h := Transform3D(); var nd: Node3D = sk
	while nd != finger: to_h = nd.transform * to_h; nd = nd.get_parent()
	for f in ["index", "middle", "ring", "pinky", "thumb"]:
		for j in 3:
			var bi := sk.find_bone("%s_0%d_r" % [f, j + 1])
			if bi < 0: continue
			var gb: Basis = (to_h * sk.get_bone_global_rest(bi)).basis.orthonormalized()
			var ax: Vector3 = gb.y.cross(Vector3.DOWN).normalized()
			var a: float
			var relaxed := face11 != "" or "--d11face=" in " ".join(OS.get_cmdline_user_args())   # 2026-12-06 16時: the last cut, the fingers loose, not a fist
			if f == "index": a = [0.0, 0.05, 0.05][j]
			elif relaxed and f != "thumb": a = {"middle": [0.55, 0.65, 0.40], "ring": [0.70, 0.75, 0.45], "pinky": [0.85, 0.85, 0.50]}[f][j]   # 試作262: the fingers each seen, not a fist
			elif f == "thumb":
				var o: Vector3 = (to_h * sk.get_bone_global_rest(bi)).origin
				ax = gb.y.cross((Vector3(0.0, -0.035, -0.075) - o).normalized()).normalized(); a = [0.25, 0.45, 0.35][j]
			else: a = [1.35, 1.45, 0.95][j]
			var q: Quaternion = sk.get_bone_rest(bi).basis.get_rotation_quaternion()
			sk.set_bone_pose_rotation(bi, q * Quaternion((gb.inverse() * ax).normalized(), a))
	var tipb := sk.find_bone("index_03_r")
	var tb: Transform3D = to_h * sk.get_bone_global_rest(tipb)
	# the tip: past the last joint by about its length (the pose bends it a little, measured after the pose next frame)
	fin_tip = tb.origin + tb.basis.y.normalized() * 0.022
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).gi_mode = GeometryInstance3D.GI_MODE_DISABLED; (mi as MeshInstance3D).extra_cull_margin = 0.6
		(mi as MeshInstance3D).layers = 2    # its own share of the screen's light: under the full glow the hand burnt to paper
	hand_light = OmniLight3D.new(); hand_light.light_color = glow.light_color; hand_light.omni_range = 3.2; hand_light.omni_attenuation = 1.3
	hand_light.light_cull_mask = 2; hand_light.shadow_enabled = false; main.add_child(hand_light); hand_light.global_position = glow.global_position
	finger.visible = false
	print("B11 finger tip (hand frame) ", fin_tip)
	if "--d11hcam" in OS.get_cmdline_user_args():   # a lit look at the hand from her right, to see its shape
		var dc := Camera3D.new(); dc.fov = 40.0; main.add_child(dc)
		var o := ROOM + Vector3(0.11, 0.19, 0.12)
		dc.global_transform = Transform3D(Basis(), o + Vector3(0.30, 0.12, 0.22)).looking_at(o, Vector3.UP); dc.call_deferred("make_current")
		var dl := OmniLight3D.new(); dl.light_energy = 2.0; dl.omni_range = 3.0; dl.light_cull_mask = 0xFFFFF; main.add_child(dl); dl.global_position = o + Vector3(0.2, 0.4, 0.4)

# 2026-12-29（ユーザー、版381 #36「手を伸ばしてるのに、画面に映る澪の手は伸びてない」）: her body for the glass is one still shape, both arms down.
# Its right sleeve now goes out toward the set with her hand: the body's own mesh, turned about the shoulder (all of it at the
# elbow, none at the collar), the forearm kept as it points; one blend shape, so k runs it. (A sleeve of cylinders first: a joint on a doll)
const ARM_SH := Vector2(0.735, 0.675)   # y, z in the model (facing -z)
const ARM_EL := Vector2(0.42, 0.63)
var glass_arm: MeshInstance3D
func _glass_arm(k: float):
	if mio_n == null or "--d11noglassarm" in OS.get_cmdline_user_args(): return
	if glass_arm == null:
		if k <= 0.0: return
		var bm := mio_n.find_child("mio_body", true, false) as MeshInstance3D
		if bm == null: return
		var T: Transform3D = mio_n.global_transform.affine_inverse() * bm.global_transform; var Ti := T.affine_inverse()
		var am := ArrayMesh.new(); am.add_blend_shape("out"); am.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
		# from her shoulder, which comes forward with the reach, to the elbow of the arm she sees on the deck
		var sh := Vector3(0.18, ARM_SH.x, ARM_SH.y); var el := Vector3(0.19, ARM_EL.x, ARM_EL.y)
		var inv := mio_n.global_transform.affine_inverse()
		var e3 := _arg("d11gel", "0.235,0.35,0.52").split_floats(",")   # her elbow in the room, hanging under the line from her shoulder to the keys
		var el2: Vector3 = inv * (ROOM + Vector3(e3[0], e3[1], e3[2]))
		var tip2: Vector3 = inv * (finger.global_transform * fin_tip)
		var hb := _mio_box("mio_hands"); var wr: Vector3 = inv * hb.get_center(); wr.x = 0.06
		var R2 := Quaternion((wr - el).normalized(), (tip2 - el2).normalized())
		var push := el2 - sh; push = push.normalized() * clampf(push.length() - 0.33, 0.0, 0.19); var sh2 := sh + push
		var R := Quaternion((el - sh).normalized(), (el2 - sh2).normalized()); var str := (el2 - sh2).length() / (el - sh).length()
		var ax := (el - sh).normalized()
		print("B11 mirror arm: shoulder +", push, " elbow ", el2, " stretch ", str)
		for si in bm.mesh.get_surface_count():
			var ar: Array = bm.mesh.surface_get_arrays(si); var vs: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]; var ns: PackedVector3Array = ar[Mesh.ARRAY_NORMAL]
			var v2 := vs.duplicate(); var n2 := ns.duplicate()
			for n in vs.size():
				var p := T * vs[n]
				if p.x < 0.0: continue
				var w := smoothstep(0.10, 0.145, p.x + maxf(p.y - 0.70, 0.0) * 0.3) * (1.0 - smoothstep(0.76, 0.84, p.y))
				var ws := smoothstep(0.02, 0.13, p.x) * smoothstep(0.30, 0.62, p.y) * (1.0 - smoothstep(0.80, 0.86, p.y))   # the shoulder and that side of her chest go with it
				var q := p - sh; q += ax * q.dot(ax) * (str - 1.0)
				var fo := 1.0 - smoothstep(0.36, 0.48, p.y)   # the forearm: on from the elbow to the keys (under the glass, out of the picture)
				var rw := Quaternion().slerp(R, w)
				var up := sh2 + rw * q
				var o := (p + push * ws).lerp(up.lerp(el2 + R2 * (p - el), fo), w)
				v2[n] = Ti * o
				n2[n] = (Ti.basis * (Quaternion().slerp(R, w) .slerp(Quaternion().slerp(R2, w), fo) * (T.basis * ns[n]))).normalized()
			var bl: Array = []; bl.resize(3); bl[0] = v2; bl[1] = n2
			if ar[Mesh.ARRAY_TANGENT] != null: bl[2] = ar[Mesh.ARRAY_TANGENT]
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar, [bl]); am.surface_set_material(si, bm.mesh.surface_get_material(si))
		bm.mesh = am; glass_arm = bm
	glass_arm.set_blend_shape_value(0, k)

# 2026-12-29（ユーザー「正面に鏡があると仮定してそういう風な絵になるか」）: worked out as a mirror. The glass is 0.455..0.785 m up; the keys are at 0.175,
# 28 cm under its lower edge. From her eye (0.66 up, 64 cm off) a thing at height y and distance d from the glass is seen in it at
# 0.66 - (0.66 - y) * 0.64 / (0.64 + d): the hand on the keys falls at 0.18, far under the glass, and her elbow at its lower edge. What the
# glass gives back of the reach is the shoulder come forward and the upper arm going down out of the picture; no hand (the ones laid in for the
# picture's sake, 381 and 382's first tries, could not be there)
func _b_finger_at(k: float):
	# k 0 = out of the picture (low, at her right), 1 = stopped over the keys
	if finger == null: return
	finger.visible = k > 0.001
	var r2 := face11 != ""   # 試作262: the hand over the gap from above, so neither word under it is hidden
	var bas := Basis(Vector3.UP, float(_arg("d11fyaw", "0.35"))) * Basis(Vector3.RIGHT, float(_arg("d11fpitch", "-0.6" if r2 else "-0.10"))) * Basis(Vector3.BACK, float(_arg("d11froll", "0.3" if r2 else "0.5")))   # 2026-12-06 16時: from her right and a little below, the forefinger going to 録画 (from straight above it was a fist hung over the keys)
	var over := ROOM + Vector3(float(_arg("d11fx", "0.115")), 0.178 + float(_arg("d11fh", "0.014")), 0.118)
	if c11: over = ROOM + Vector3(float(_arg("d11fx", "0.118")), float(_arg("d11cfy", "0.165")), float(_arg("d11cfz", "0.150")))
	if face11 != "": over = ROOM + Vector3(float(_arg("d11fx", str(REC_X))), 0.178 + float(_arg("d11fh", "-0.003")), float(_arg("d11fz", "0.124")))   # 2026-12-06 16時（ユーザー「録画ボタンを押そうとする手、自然にして」）: just over 録画
	var away := over + Vector3(0.32, -0.06, 0.16)
	var tip := away.lerp(over, k)
	finger.global_transform = Transform3D(bas, tip - bas * fin_tip)
	if k >= 1.0 or glass_arm != null: _glass_arm(k)
	if k >= 1.0 and not has_meta("gh") and mio_n != null:
		set_meta("gh", 1); var inv := mio_n.global_transform.affine_inverse()
		print("B11 mirror: fingertip ", tip - ROOM, " elbow ", finger.global_transform * Vector3(0.033, -0.045, 0.297) - ROOM, " in her ", inv * (finger.global_transform * Vector3(0.033, -0.045, 0.297)), " shoulder ", mio_n.global_transform * Vector3(0.18, ARM_SH.x, ARM_SH.y) - ROOM, " her elbow ", ARM_EL)

func _b_tick():
	main.foot.visible = false
	# the finger comes in while her eyes go down, stops over the keys; it stays there as the set goes off, and goes as her eyes rise
	# 2026-12-06: the finger only at the very end, after 巻き戻し (over 再生 and 録画); before the set goes off her eyes go down alone
	var fk := 0.0
	if rw_t >= 0.0: fk = smoothstep(5.6, 7.6, end_t2 - rw_t)
	elif "--d11oldfinger" in OS.get_cmdline_user_args(): fk = smoothstep(3.2, 5.6, end_t2) * (1.0 - smoothstep(10.2, 12.2, end_t2))
	_b_finger_at(fk)
	if hand_light: hand_light.light_energy = glow.light_energy * float(_arg("d11handk", "0.15" if face11 != "" else "0.05"))
	if hand_light and rw_t >= 0.0: hand_light.light_energy = float(_arg("d11rwhand", "0.12"))   # 2026-12-06: the set is off; the hand still seen
	if off_t >= 0.0 and not off_snd: off_snd = true; Sound.one(self, "tv_off", float(_arg("d11offdb", "-4"))); print("B11 tv off sound")
	# the face: down; one blink before her eyes rise; the eyes (only) to the lens about four seconds into the face, the mouth closing
	# with them; after that no blink until the black
	var bl := float(_arg("d11blink", "19.2")) + face_off; var up := float(_arg("d11up", "20.5")) + face_off
	var k := "e0"
	var tb := end_t2 - bl
	if tb >= 0.0 and tb < 0.34: k = "b1" if (tb < 0.09 or tb >= 0.25) else "b2"
	var tu := end_t2 - up
	if tu >= 0.0: k = "e1" if tu < 0.17 else ("e2" if tu < 0.34 else "e3")
	_b_set_face(k)
