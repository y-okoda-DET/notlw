## ステップ D：第4章「戻ってきたもの」 3:30、廊下。FPS の場面（docs/企画書.md「FPS（第4章・3:30）」）。
## 家まるごとの 3:30 で動く（--scene=house --time=t0330 に、このノードを main の子として足す）。台詞は story/ch4.txt。
##
## Mio stands at the foot of the stairs, under the small camera she set on the handrail at dusk (it is still recording:
## 第11章's tape is this night from there, scripts/tape.gd, which plays this same file with tape = true). The front
## door, unlocked since Kiryu left at two, opens. Someone comes in, bleeding, slowly. In her memory what they say is
## （うめき声）, without a name. Kiryu's tripod stands by the newel with the camcorder still on it; when she takes it
## up (E) the game's own marks come on without a sound: a crosshair that turns red on the head, 頭を狙え, a hit marker.
##
## The HUD is the one thing in the whole game that is not printed: it is drawn over the print layer, in a white and a
## red that neither plate has, sharp to the pixel. Everything Mio remembers is paper and two inks; this comes from
## outside the paper, from every zombie game the player has played. It goes as it came when the figure is down.
extends "res://scripts/story.gd"

# ---------------------------------------------------------------- the night (plan metres: x east, y north from the front door; z up)
const Sound = preload("res://scripts/sound.gd")
const MIO_AT := [4.4, 3.1]                        # her feet: by the stair's foot, left of the handrail camera's frame (.54 m off the tripod: its collider .3 + hers .17)
# 2026-11-18（レビュー2「第4章は主観の低い・斜めの向きで始め、夏希が入ってきて近づくのが最初の向きのまま見える形に」）:
# she starts low (crouched by the newel), turned up the hall toward the kitchen door at a slant, not down it to the
# front door; she rises to her full height once she moves or something takes her (before: [4.55, 3.0], yaw 0, eye 1.52)
# 試作278（ユーザー点検2、2026-11-23）: -166 looked almost along the hall's axis (it runs 8° east of north from her): a
# one-point hall with Natsuki coming down its middle. Turned 21° toward the stair (yaw grows to the left), the hall's far
# end sits in the right third and the stair's underside and handrail cut across the left; she still comes into view
# from the first look (2026-11-18). (164 turned the other way, into the dark of the living room's wall: snap 試作278)
const START_YAW := -138.0   # 試作279（独立レビュー「3時半はまだ奥の戸口へ線が集まる」）: -145 → -138
const START_PITCH := 2.0
const LOW_EYE := 1.36
# 2026-12-22（ユーザー「澪が後ずさって三脚にぶつかるなら、澪も写るんじゃない？」）: measured, she would: from MIO_AT (wholly outside the small
# camera's frame) a step away from the kitchen brings her shoulder, arm and hip in at the frame's lower left, against the tripod.
# She stays there, unable to move, until Natsuki is on her. (Before: [4.35, 3.15], all of her outside)
const TAPE_MIO := [4.47, 2.93]
# 2026-12-29（ユーザー「冒頭桐生が三脚置いてる場所からずれてないかな。箱の玄関側だったと思うんだけど、それで木箱に刺さらない位置に置かれてたはず」）: it was. Kiryu
# stood it on the genkan's side of the box (blender/stage.py TRIPOD_D, plan 4.35, 1.83, all that evening); for this night alone it had been put
# at the box's other side ([4.16, 2.62], [4.12, 2.81]). It stands where he left it, one foot up against the box
const WEAPON_AT := [4.35, 1.83]
const DOOR_OPEN := 88.0                           # as Kiryu left it open at two (scene.json state.t02.front)
const HEAD_R := 0.14
const REACH := 1.75                               # eye to her head: the tripod's length and an arm
# 試作297（赤字 #15「もういっそのことがっつりゾンビみたいに歩かせるってのはどう？…歩き方がぎこちない」）: her walk is the user's
# Mixamo zombie walk (blender/export_zwalk.py: the whole body, the arms too), in place of the 20:00 people's walk with the
# phone's arm. --zwalk=1 (the arms hanging forward, the feet dragged) | 2 (the arms up before her) | 0 (default: as before)
var nwalk_speed := 1.14 / 1.25   # the clip's own metres a second, for the feet to keep to the ground
func _zombie_walk():
	# 2026-11-28 ユーザーと決めた：前の歩き（夏希は実は生きている。あとで真相に気づいたとき、普通に歩いていたと思い出せる方）。
	# 2026-12-11（ユーザー、試作321 #16「（ゾンビではないんだけど）ゾンビっぽく見せたい」）: the dragged walk, the arms hanging
	# forward (zwalk 1: a hurt, dazed body reads as one in this light; the arms not up before her as in the films). --zwalk=0: as before
	var which := "zwalk"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--zwalk="): which = {"0": "", "1": "zwalk", "2": "zwalk2"}.get(a.substr(8), "")
	var p := "res://assets/dusk/natsuki_zwalk.glb"
	if which == "" or not ResourceLoader.exists(p) or not nap.has_animation_library("walk"): return
	var j = JSON.parse_string(FileAccess.get_file_as_string("res://assets/dusk/zwalk.json"))
	if not j is Dictionary or not j.has(which): return
	var mv: Node = (load(p) as PackedScene).instantiate()
	var src: AnimationPlayer = mv.find_children("*", "AnimationPlayer", true, false)[0]
	for nm in src.get_animation_list():
		if String(nm).get_slice("_rig_", 1) != which: continue
		var an: Animation = src.get_animation(nm).duplicate(); an.loop_mode = Animation.LOOP_LINEAR
		var lib: AnimationLibrary = nap.get_animation_library("walk")
		if lib.has_animation("walk"): lib.remove_animation("walk")
		lib.add_animation("walk", an)
		nwalk_speed = float(j[which].speed)
		print("FPS natsuki zombie walk ", which, " speed ", nwalk_speed)
	mv.free()

const NSPEED := 0.36                              # m/s: she drags herself in
# where she comes: [plan x, y, z, the second she goes on from there]. The last is where she stops in the canonical
# night (the tape); played, the last is a metre short of wherever Mio stands when she sets off for it.
# 2026-11-17（ユーザー「勝手口にするでオッケーです」、docs/資料/第5章の設計_2026-11-17.md）: she comes in by the back door,
# through the kitchen and out of its door into the hall behind Mio; down the hall past her, dazed, toward the front door
# she was shut out of at 23:00; there she turns. The tape's frame (the handrail camera, toward the genkan) and everything
# from the turn on are as before. (Before: in at the front door, [5.0, -0.75] → [4.75, 2.0])
# 2026-12-22（ユーザーが採った改善点 1「テープに夏希を写し、定点の赤い点を見上げさせる」）: from 2026-11-17 夜 the tape's walk ended
# where the game's does, almost under the small camera: she was never once in the tape's picture. That morning she was sent on to
# the front door and turned there; the user, at 13:29:「夏希は正面玄関から入ってくることになったの？おかしくない？」. So: she comes in at
# the foot of the picture, from the camera's own side (the kitchen's), her back to it; one step past Mio, still in the hall, the
# shut front door well beyond her, she stops and turns round to Mio, looks up at the red dot on the rail (RAIL_LOOK,
# 「もう、……いおう。いっしょに」), and falls against her. Where she lies (LIE_AT) is under the camera, as in every chapter after
# 2026-12-28（採点 版380「テープの夏希が三脚と重なる」）: what stands across her there is no tripod, it is the stair's own newel, under the rail the
# camera sits on. Where she turns is 12 cm farther from it (4.84 -> 4.72)
const NPATH := [[6.6, 6.45, 0.0, 10.0], [5.75, 6.4, 0.0, 12.0], [4.95, 5.7, 0.0, 14.0], [4.88, 3.3, 0.0, 14.0], [4.72, 2.24, 0.0, 42.0], [4.80, 2.40, 0.0, 1e9]]
const TURN_AT := 26.5                             # the tape: from here she comes round to Mio
const RAIL_LOOK := [37.4, 41.8]                   # the night's clock: she lifts her face to the small camera's red dot (第4章 and the tape, the same seconds)
# played, she comes at Mio from behind, wherever Mio stands (the last point is "a metre short of her", _npoint): she does
# not go on past her as she did on the night itself (the tape). The memory and the tape part here
# 2026-12-23（ユーザー、試作349「カメラに映っている映像と3時30分の章とで夏希の動きが違う」）: they part no more. The same way in the same
# seconds: in from the kitchen, dazed, past Mio, a step on toward the front door; she turns; the red dot; and she comes to
# Mio. Only the last point is Mio's (a metre short of her, _npoint). --pathold: the way of 349 in 第4章
const NPATH_OLD := [[6.6, 6.45, 0.0, 10.0], [5.75, 6.4, 0.0, 15.0], [4.9, 5.9, 0.0, 19.0], [4.8, 4.5, 0.0, 25.0], [4.75, 3.9, 0.0, 1e9]]
var path_old := "--pathold" in OS.get_cmdline_user_args()
func _np() -> Array: return NPATH_OLD if path_old and not tape else NPATH
# 2026-12-28（採点 版380「テープの三時半の夏希が暗い塊になる」）: on the tape a little light from the stair's side, on her alone, so that her
# shoulder, her arm and her face part from the hall behind (--tapeside=0: as it was)
var side_l: OmniLight3D
func _tape_side():
	if side_l == null:
		side_l = OmniLight3D.new(); side_l.name = "tape_side"; side_l.light_color = Color(1.0, 0.86, 0.68); side_l.omni_range = 4.0; side_l.omni_attenuation = 0.4
		side_l.shadow_enabled = false; side_l.light_specular = 0.05; side_l.light_volumetric_fog_energy = 0.0; side_l.light_cull_mask = 1 << 14; main.add_child(side_l)
		for gi in nrig.find_children("*", "GeometryInstance3D", true, false):
			if not String(gi.name).contains("hand"): (gi as GeometryInstance3D).layers |= 1 << 14   # (not her hands: the one on the wound was a white plate on her head)
	var c := _rail_cam().origin; var b := nrig.global_position + Vector3.UP * 1.0; var to := b - c; to.y = 0.0; to = to.normalized()
	side_l.global_position = b - to * 1.4 + to.cross(Vector3.UP) * _arg_f("--tapesidex=", 0.9) + Vector3.UP * 0.45
	side_l.light_energy = _arg_f("--tapeside=", 0.36) if nstate in ["walk", "stand", "grab", "reel"] else 0.0

# Mio shrinks back out of her way as she goes by (the hall is a body and a half wide there)
func _give_way(dt: float):
	if tape or path_old or ni < 2 or ni > 4 or nstate != "walk": return
	var a: Vector3 = player.global_position; var b: Vector3 = nrig.global_position
	var d := Vector2(a.x - b.x, a.z - b.z)
	if d.length() > 0.62: return
	var side := -1.0 if a.x <= b.x + 0.05 else 1.0
	player.global_position.x = clampf(a.x + side * dt * 0.8, gp(4.28, 0, 0).x, gp(5.55, 0, 0).x)
const TAPE_TAKE := 45.6                          # on the tape, the tripod leaves its place (Mio takes it up) after the grab
const GRAB_AT := 44.0                             # she falls against Mio and catches her sleeve (ch4.txt ＞grab; the tape: 40.0, 「ひとりじゃ、……むりだった」)
const STRIKES := [50.0, 51.2]                     # the canonical blows (the tape: 46.0 and 47.2)
const QUIET_AT := 70.0                            # nothing has struck her by now: a short black, and Mio says it anyway (ch4.txt 【四.殴らなかった】)

var tape := false              # 第11章: the same night, nobody at the controls (tape.gd)
var LINES := []                # [t, kind, ...] from 【四.流れ】 / 【テープ.流れ】
var li := 0
var clock := 0.0               # the night's clock (seconds after the card)
var card4: Control
var left := false
var hit_base := Transform3D()
var aim_n := 0
var still_n := 0
var card_t := 2.5   # ユーザー 2026-11-14「章カードの表示時間、いまの半分くらいに」
var nat: Node3D
var nrig: Node3D
var nap: AnimationPlayer
var nsk: Skeleton3D
var nhead := -1
var ni := 0                    # the point she is walking to
var nstate := "out"            # out | walk | stand | reel | down
var nwalk := false
var reel_t := 0.0
var fall_t := -1.0
var nbase := Transform3D()     # the rig where it stood when she was hit
var weapon: Node3D
var weapon_h := 1.4
var holding := false
var swing_t := -1.0
var swing_hit := false
var rec_swings := []   # swing_0330: every blow she swung once the tripod was in her hands, [clock, "head"|"body"|"miss"]; 第11章's tape plays them back
var head_hits := 0
var hud: Hud
var hud_on := false
var after_t := -1.0            # seconds since she went down
static var LAST_FALL := {}     # where and how she lies at the end (第5章 starts from it)
var after_said := 0
var rec_t := -1.0
var quiet_t := -1.0            # seconds since the night went black without a blow
var black_layer: CanvasLayer
var black: ColorRect
var door_t := -1.0
var door_light: SpotLight3D
var told_tripod := false
var demo4 := false
var demo_step := 0

static func load_story(file: String):
	D.load_all()
	if file in D.FILES or D.blocks.has("@" + file): return
	D.blocks["@" + file] = []
	var p := "res://story/%s.txt" % file
	if not FileAccess.file_exists(p): print("SCRIPT ERROR 台本: no file ", p); return
	var key := ""
	for raw in FileAccess.get_file_as_string(p).split("\n"):
		var ln := String(raw).strip_edges()
		if ln == "" or ln.begins_with("//"): continue
		if ln.begins_with("【") and ln.ends_with("】"):
			key = ln.substr(1, ln.length() - 2); D.blocks[key] = []
		elif key != "": D.blocks[key].append(String(raw).rstrip(" \t\r"))

# the keys along the top (main.gd makes the line after the chapter's script is in)
func _foot(text: String):
	if main.foot: main.foot.text = T(text)

func _flow(key: String) -> Array:
	var out := []
	for e in B(key):
		if not e.has("t"): continue
		if e.has("do"): out.append([e.t, "do", e.do])
		elif e.has("note"): out.append([e.t, "note", e.note])
		else: out.append([e.t, "say", e.get("who", ""), e.text, e.get("testimony", false)])
	return out

func _ready():
	player = main.player
	font = Type.say()
	u = get_viewport().get_visible_rect().size.y / 1080.0
	load_story("ch4")
	if not tape: set_flag("swing_0330", null)   # this night's 3:30 is played again: the old record goes
	_page()
	_stage()
	if tape: return
	LINES = _flow("四.流れ")
	# 2026-12-14（ユーザー、やること一覧 2-28）: the man's moan (ch3_moan) is not played at 3:30 any more; her five（うめき声）are put
	# on the page as words, and stay so when Natsuki's actor's voice is in
	shown_notes = ["（うめき声）"]
	_finder()
	_hud()
	var c: Array = D.lines("四.カード")
	card4 = main.make_card(self, [[c[0], 46, 40], [c[1], 150, 90], [c[2], 36, 0]], Type.card())
	black = ColorRect.new(); black.color = Color(0, 0, 0, 0); black.set_anchors_preset(Control.PRESET_FULL_RECT); black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bl := CanvasLayer.new(); bl.layer = 22; add_child(bl); bl.add_child(black); black_layer = bl
	player.global_position = gp(MIO_AT[0], MIO_AT[1], 0.0)
	player.yaw = deg_to_rad(START_YAW); player.pitch = deg_to_rad(START_PITCH)   # up the hall at a slant: the kitchen door, the stair at the right
	player.eye_height = LOW_EYE; low_at = player.global_position
	_foot.call_deferred("ＷＡＳＤ 歩く　マウス 見る　Ｅ 手に取る　左クリック 振る　　Ｆ１２ 画面の保存　Ｅｓｃ マウス解放")
	for a in OS.get_cmdline_user_args():
		if a == "--demo": demo4 = true
		if a == "--d4quiet": set_meta("quiet", true)   # the unattended run never takes the tripod up (the no-blow ending)
		if a.begins_with("--d4mio="): var xy := a.substr(8).split(","); player.global_position = gp(float(xy[0]), float(xy[1]), 0.0); low_at = player.global_position   # check stills: where she stands
		if a.begins_with("--d4at="): call_deferred("_jump", float(a.substr(7)))   # stills: start the night at this second
		if a == "--d4hold": holding = true; call_deferred("_take")                  # stills: the tripod already in her hands
		if a == "--nocard4": card_t = 0.0
		if a.begins_with("--d4swing="): set_meta("swingk", float(a.substr(10)))   # stills: the tripod at this point of the blow (0..1)

# ================================================================ the stage: the same for the game and for the tape
func _stage():
	# Natsuki as she was outside the door at eleven (wet, her shoes on), with the walk the 20:00 people have
	main._load_scene("res://assets/natsuki.glb", "natsuki")
	nat = main.S.natsuki_node
	main._faces()
	main._walk_anims("natsuki", nat)
	nsk = nat.find_children("*", "Skeleton3D", true, false)[0]
	nrig = nsk.get_parent() as Node3D
	if not "--c4dry" in OS.get_cmdline_user_args(): preload("res://scripts/wet.gd").put_on(nat, _arg_f("--c4wet=", 0.10 if tape else 0.22))   # (2026-12-27: with the light on her, the dry pale jersey was one tone with her hands and her face)
	nap = nat.find_children("*", "AnimationPlayer", true, false)[0]
	nhead = nsk.find_bone("head")
	_drawn("head"); _drawn("neck_01")
	nap.stop(); nsk.reset_bone_poses()
	_zombie_walk()
	preload("res://scripts/natarm.gd").put_on(nat, nap)   # 2027-01-01: her arms, a person's
	if not "--noupright" in OS.get_cmdline_user_args():
		var up: Node = load("res://scripts/upright.gd").new(); up.name = "upright"; up.set("host", self); nsk.add_child(up)
	if not "--nodrag" in OS.get_cmdline_user_args():
		var dg: Node = load("res://scripts/drag.gd").new(); dg.name = "drag"; dg.set("host", self); nsk.add_child(dg)
		nwalk_speed *= 0.62   # the step is shorter (drag.gd STEP): the clip runs quicker for the same ground
	# (#16「手がでかすぎる」) the Tripo body's hands are a size too big for her, and near Mio's eye they filled the picture (--bighands: as they were)
	if not "--bighands" in OS.get_cmdline_user_args():
		var hs := HandSize.new(); hs.name = "hand_size"; nsk.add_child(hs)
	if "--d4bones" in OS.get_cmdline_user_args():
		for i in nsk.get_bone_count(): print("BONE %d %s parent=%d rest=%s" % [i, nsk.get_bone_name(i), nsk.get_bone_parent(i), nsk.get_bone_global_rest(i).origin])
		for mi in nat.find_children("*", "MeshInstance3D", true, false): print("MESH %s xf=%s surf=%d aabb=%s" % [mi.name, (mi as MeshInstance3D).global_transform, (mi as MeshInstance3D).mesh.get_surface_count(), (mi as MeshInstance3D).get_aabb()])
		print("SK ", nsk.global_transform, " rig ", nrig.name)
	for ba in nsk.find_children("nphone*", "BoneAttachment3D", true, false): (ba as Node3D).visible = false   # no phone: its battery went hours ago
	if not "--d4noblood" in OS.get_cmdline_user_args(): _blood()
	_lookers()
	lift = Lift.new(); nsk.add_child(lift)   # (before Hold: her hand stays on the wound as the head comes up)
	hold = Hold.new(); nsk.add_child(hold)
	unbow = Unbow.new(); nsk.add_child(unbow)
	reach = Reach.new(); nsk.add_child(reach)      # (from the start: made at the grab it ran after the sleeve's own, and her reaching arm stayed twisted)
	if nsk.has_node("sleeve"): nsk.move_child(nsk.get_node("sleeve"), -1)   # (natarm.gd: after all that moves her arms)
	nrig.global_transform = Transform3D(Basis(Vector3.UP, 0.0), gp(_np()[0][0], _np()[0][1], _np()[0][2]))
	nat.visible = false
	# the tripod and the camcorder on it: lifted out of the house (their vertices are in the house's own frame) onto a
	# node at their feet, and stood by the newel
	var parts: Array = []
	for mi in main.S.env_node.find_children("*", "MeshInstance3D", true, false):
		var nm := String(mi.name)
		if nm.begins_with("vcam_") or nm == "lcd" or nm.begins_with("lcd_") or nm.begins_with("recled"): (mi as Node3D).visible = false; continue   # 2026-11-13 夜: Kiryu took the big camera out at 2:00; the tripod stands bare
		if nm.begins_with("tpd_"): parts.append(mi)
	var bb := AABB(); var first := true
	for mi in parts:
		var a: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
		bb = a if first else bb.merge(a); first = false
	weapon = Node3D.new(); weapon.name = "weapon"; main.add_child(weapon)
	weapon.global_position = Vector3(bb.get_center().x, bb.position.y, bb.get_center().z)
	weapon_h = bb.size.y
	for mi in parts:
		var gt: Transform3D = (mi as Node3D).global_transform
		mi.get_parent().remove_child(mi); weapon.add_child(mi); (mi as Node3D).global_transform = gt
		# 試作125 (重さの記録：第4章・第11章だけ毎秒3〜4コマ、--gi=none で 53コマ): a moving thing that lights the bounce
		# (GI_MODE_DYNAMIC) is drawn into the VoxelGI again every frame over its whole box, and the 2 m cull margin made
		# that box the hall. The tripod still takes the bounce; it no longer gives any
		(mi as MeshInstance3D).gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		(mi as MeshInstance3D).extra_cull_margin = 2.0
	if main.lights.has("rec_light"): (main.lights.rec_light as Light3D).visible = false   # the camcorder is not here (2026-11-13 夜)
	legs_in(weapon, _arg_f("--tpdin=", 0.25))
	_weapon_rest()
	# 2026-11-13 (ユーザー「三脚の通り抜け、直したい」): standing, it is a thing she bumps into, until she takes it
	tripod_col = StaticBody3D.new(); tripod_col.name = "tripod_col"
	var cs := CollisionShape3D.new(); var cy := CylinderShape3D.new(); cy.radius = 0.11; cy.height = maxf(weapon_h, 1.2)   # (its legs are drawn in, legs_in)
	cs.shape = cy; cs.position = Vector3(0.0, cy.height * 0.5, 0.0); tripod_col.add_child(cs)
	main.add_child(tripod_col); tripod_col.global_position = weapon.global_position
	# the storm's light in the doorway when the door is open: she is a shape against it before she is anyone
	door_light = SpotLight3D.new(); door_light.light_color = Color(0.62, 0.74, 1.0); door_light.light_energy = 0.0
	door_light.spot_range = 9.0; door_light.spot_angle = 26.0; door_light.spot_angle_attenuation = 1.4; door_light.spot_attenuation = 0.7
	door_light.shadow_enabled = false; door_light.light_volumetric_fog_energy = 0.6; door_light.light_specular = 0.15
	main.add_child(door_light)
	# the storm in the back door, seen through the kitchen and its door (open since 0:00, ch3.gd)
	door_light.look_at_from_position(gp(11.2, 4.9, 1.9), gp(5.2, 6.3, 0.2), Vector3.UP)
	var dn = main.get_node_or_null("Doors")
	if dn: dn.open_force("door_kitchen", 0.0)
	_night_cam4()
	_lantern()
	_mio_shadow()

# A second camp lantern, the crew's, hung under the handrail camera: Mio's, for her watch over the door. It is the one warm light
# at this end of the hall, and a weak one. Whoever comes in is a shape against the storm in the door, and walks into
# this light only in the last two metres; the small camera, its gain up, has a face from the genkan on (第11章).
# (On the newel's cap it stood in the middle of the small camera's picture. On the stairs' treads it lit nothing: the stairs are boarded in on the hall's side. On the floor behind her, Mio's
# own shadow covered whoever stood before her.)
# 試作277（ユーザー「ランタンが変な位置にある」、3時半）: at x 4.97 it hung 13 cm out in the hall from the rail, on nothing
# (the boarding under the stair stops under the treads). Its bail is over the handrail now (x 5.1, the rail's underside
# 1.615 at y 3.5), between two balusters (y 3.41 and 3.64)
const LANTERN_AT := [5.10, 3.50, 1.31]     # plan x, y; z its foot: hung by its bail on the handrail under the handrail camera
var lantern: OmniLight3D
func _lantern():
	var src: Light3D = main.lights.get("lantern_stair")
	# 試作176 A20（ユーザー「ランタンが浮いている」、第6章の二階）: the house of 4:30 has no lantern_stair light; from was the origin,
	# and the copy went up by the whole of "to", into the room over the genkan. Where the plans put it (times.py CREW, the light's place)
	var from := gp(5.75, 4.56, 2.05)
	if src: from = src.global_position
	var to := gp(LANTERN_AT[0], LANTERN_AT[1], LANTERN_AT[2] + 0.154)
	for mi in main.S.env_node.find_children("*", "MeshInstance3D", true, false):
		var nm := String(mi.name)
		if not (nm.begins_with("crew_lantern_stair") or nm.begins_with("lampshade_lantern_stair")): continue
		var c := mi.duplicate() as MeshInstance3D
		c.name = "d_" + nm; mi.get_parent().add_child(c)
		c.global_transform = (mi as MeshInstance3D).global_transform.translated(to - from)
		(mi as MeshInstance3D).visible = false   # one lantern: she moved it
		c.gi_mode = GeometryInstance3D.GI_MODE_DISABLED   # 試作125: see the tripod above
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lantern = OmniLight3D.new(); lantern.light_color = Color(1.0, 0.74, 0.50); lantern.light_energy = 0.30
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--d4lantern="): lantern.light_energy = float(a.substr(12))
		if a == "--d4lnoshadow": set_meta("lnosh", true)
	lamp_e = lantern.light_energy
	lantern.omni_range = 5.0; lantern.omni_attenuation = 1.3; lantern.shadow_enabled = true
	lantern.light_volumetric_fog_energy = 0.2; lantern.light_specular = 0.2
	# 2026-11-13 (ユーザー「四章、すごいカクつく」): its shadow (Mio's, down the hall) was a soft cube shadow, six renders of the
	# house each frame with a soft-shadow search. Two halves (dual paraboloid) and a plain blur instead.
	lantern.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID; lantern.light_size = 0.0; lantern.shadow_blur = 2.0
	main.add_child(lantern); lantern.global_position = to
	if has_meta("lnosh"): lantern.shadow_enabled = false

# Mio has no body in this game (she is the eye). She has a shadow: the lantern behind her throws it down the hall, at
# whoever comes in. A column and a head that only cast.
var mio_shadow: Node3D
func _mio_shadow():
	mio_shadow = Node3D.new(); main.add_child(mio_shadow)
	var mat := StandardMaterial3D.new()
	for spec in [[CapsuleMesh.new(), Vector3(0, 0.70, 0), Vector3(0.36, 1.40, 0.24)], [SphereMesh.new(), Vector3(0, 1.50, 0), Vector3(0.21, 0.24, 0.22)], [CapsuleMesh.new(), Vector3(0, 1.26, 0), Vector3(0.44, 0.30, 0.22)]]:
		var mi := MeshInstance3D.new(); mi.mesh = spec[0]; mi.material_override = mat
		if mi.mesh is CapsuleMesh: (mi.mesh as CapsuleMesh).radius = 0.5; (mi.mesh as CapsuleMesh).height = 1.0 if spec[2].y < 0.5 else 2.0
		mi.position = spec[1]; mi.scale = spec[2] if not (mi.mesh is CapsuleMesh) else Vector3(spec[2].x, spec[2].y / (1.0 if spec[2].y < 0.5 else 2.0), spec[2].z)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		mio_shadow.add_child(mi)
	mio_shadow.global_position = gp(MIO_AT[0], MIO_AT[1], 0.0)

# 2026-12-29（ユーザー、版381 #23「三脚がめり込んでいる」）: with its legs spread as in the genkan it is 80 cm across, in a hall a metre wide: a leg
# went into the wall's post and one through the box. In the hall it stands with its legs drawn half in. Each leg's parts turn
# about the hinge under the head (ch6.gd _tri_rig finds them the same way), and the whole is let down onto its feet again
static func legs_in(weapon: Node3D, k: float):
	if "--tpdwide" in OS.get_cmdline_user_args(): return
	# (the export joins the three legs into one mesh a part, and in the genkan two of them stand up on the hall's floor, 18 cm
	# above the third: set down on one floor, two feet hung in the air. So it is done vertex by vertex: each leg turned in about its
	# hinge and drawn out to the floor)
	var parts := weapon.get_children().filter(func(n): return n is MeshInstance3D)
	var foot: Array = []; var ax := Vector3.ZERO; var na := 0
	var legs: Array = parts.filter(func(n): var nm := String(n.name); return nm.begins_with("tpd_leg") or nm.begins_with("tpd_collar") or nm.begins_with("tpd_lock") or nm.begins_with("tpd_foot"))
	var arrs := {}
	for mi in legs + parts.filter(func(n): return String(n.name).begins_with("tpd_spider")):
		for si in (mi as MeshInstance3D).mesh.get_surface_count():
			var ar: Array = (mi as MeshInstance3D).mesh.surface_get_arrays(si); arrs[[mi, si]] = ar
			for v in ar[Mesh.ARRAY_VERTEX]:
				var q: Vector3 = (mi as Node3D).transform * (v as Vector3)
				if String(mi.name).begins_with("tpd_spider"): ax += q; na += 1
				elif String(mi.name).begins_with("tpd_foot"): foot.append(q)
	if foot.is_empty() or na == 0: print("FPS tripod: no feet or spider in ", parts.map(func(n): return String(n.name))); return
	ax /= na
	var ang := func(q: Vector3) -> float: return atan2(q.z - ax.z, q.x - ax.x)
	var a0: float = ang.call(foot[0])
	var grp := func(q: Vector3) -> int: return posmod(int(round(wrapf(float(ang.call(q)) - a0, 0.0, TAU) / (TAU / 3.0))), 3)
	var F := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]; var nf := [0, 0, 0]; var H := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]; var nh := [0, 0, 0]
	for q in foot: var g0: int = grp.call(q); F[g0] += q; nf[g0] += 1
	var top := -9.0
	for key in arrs: if String(key[0].name).begins_with("tpd_leg"):
		for v in arrs[key][Mesh.ARRAY_VERTEX]: top = maxf(top, ((key[0] as Node3D).transform * (v as Vector3)).y)
	for key in arrs: if String(key[0].name).begins_with("tpd_leg"):
		for v in arrs[key][Mesh.ARRAY_VERTEX]:
			var q: Vector3 = (key[0] as Node3D).transform * (v as Vector3)
			if q.y > top - 0.03: var g1: int = grp.call(q); H[g1] += q; nh[g1] += 1
	for i in 3:
		if nf[i] == 0 or nh[i] == 0: print("FPS tripod: leg %d not found" % i); return
		F[i] /= nf[i]; H[i] /= nh[i]
	var fl := minf(F[0].y, minf(F[1].y, F[2].y)); var T := []
	for i in 3: T.append(Vector3(H[i].x + (F[i].x - H[i].x) * (1.0 - k), fl, H[i].z + (F[i].z - H[i].z) * (1.0 - k)))
	for mi in legs:
		var am := ArrayMesh.new(); var inv: Transform3D = (mi as Node3D).transform.affine_inverse(); var om: Mesh = (mi as MeshInstance3D).mesh
		for si in om.get_surface_count():
			var ar: Array = arrs[[mi, si]]; var vs: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
			for n in vs.size():
				var q: Vector3 = (mi as Node3D).transform * vs[n]; var i: int = grp.call(q)
				var d: Vector3 = (F[i] - H[i]).normalized(); var d2: Vector3 = (T[i] - H[i]).normalized()
				var u: float = (q - H[i]).dot(d); var off: Vector3 = q - H[i] - d * u
				vs[n] = inv * (H[i] + Quaternion(d, d2) * off + d2 * (u * (T[i] - H[i]).length() / (F[i] - H[i]).length()))
			ar[Mesh.ARRAY_VERTEX] = vs; am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar); am.surface_set_material(si, om.surface_get_material(si))
		(mi as MeshInstance3D).mesh = am
	for mi in parts:
		if String(mi.name).begins_with("tpd_spread"): (mi as Node3D).visible = false   # folded up between the legs
		(mi as Node3D).position -= Vector3(ax.x, 0.0, ax.z)   # about its own middle
	print("FPS tripod legs in: feet %s -> %s" % [F, T])

func _weapon_rest():
	weapon.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(_arg_f("--tpdyaw=", -90.0))), gp(WEAPON_AT[0], WEAPON_AT[1], 0.0))
	# 試作339（docs/仕上げに回す物.md 2026-11-14 120「三脚の脚が壁にめり込む（第四章）」）: 11 cm off the hall's west wall
	# (plan x 4.05), its spread feet went into the wall. It is moved east just as far as its feet need. --tpdwall: as it was
	# (試作339 で撮って確かめた：東へずらすと前の脚が箱を突き抜けた。いまの置き場所では脚は床にあり、壁に入って見えない。
	# ずらす形は --tpdshift で残す)
	if not "--tpdshift" in OS.get_cmdline_user_args(): return
	var bb := AABB(); var first := true
	for mi in weapon.get_children():
		if not mi is MeshInstance3D: continue
		var a: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
		bb = a if first else bb.merge(a); first = false
	var wall_x: float = gp(4.05, 0, 0).x + 0.02
	if not first and bb.position.x < wall_x: weapon.global_position.x += wall_x - bb.position.x

# the small camera on the handrail, still recording (door.gd _night_cam: the frame Kiryu drew, or where she set it)
func _night_cam4():
	_fixed_cam()
	fixed_cam.global_transform = _rail_cam()
	(fixed_cam.get_node("rec") as OmniLight3D).light_energy = 0.6
	var dm := (fixed_cam.get_node("recdot") as MeshInstance3D).material_override as StandardMaterial3D
	dm.emission_energy_multiplier = 6.0
	(fixed_cam.get_node("recdot2") as MeshInstance3D).material_override = dm

func _rail_cam() -> Transform3D:
	if PLACED.has("pos"): return Transform3D(PLACED.basis, PLACED.pos)
	var ta := _target_angles()
	return Transform3D(Basis.from_euler(Vector3(ta[1], ta[0], 0.0), EULER_ORDER_YXZ), g([TARGET_POS[0], TARGET_POS[1], _rail_z(TARGET_POS[1]) + 0.065]))

# Blood, from a wound at the left of her hairline: down the temple and the cheek, into the collar, soaked through the
# sweater's left shoulder and run down its front. It left her an hour ago on the road; it is dark and half dry, and what
# the lantern finds of it is its wet shine. (A Decal does not draw on her here; this is an overlay on her own meshes,
# painted in her rest pose's coordinates, carried by the head bone and the chest bone.)
const BLOOD_SHADER := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;
uniform mat4 inv;            // world -> her rest pose (x her left, y up, z forward; metres), by this part's bone
uniform int part = 0;        // 0 the head, 1 the body
uniform float dbg = 0.0;
varying vec3 rp;
float h3(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float vn(vec3 x) {
	vec3 i = floor(x); vec3 f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1,0,0)), f.x), mix(h3(i + vec3(0,1,0)), h3(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(h3(i + vec3(0,0,1)), h3(i + vec3(1,0,1)), f.x), mix(h3(i + vec3(0,1,1)), h3(i + vec3(1,1,1)), f.x), f.y), f.z);
}
float cap(vec3 p, vec3 a, vec3 b, float r) { vec3 pa = p - a; vec3 ba = b - a; float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0); return 1.0 - length(pa - ba * h) / r; }
float ell(vec3 p, vec3 c, vec3 r) { return 1.0 - length((p - c) / r); }
void vertex() { rp = (inv * MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float n = vn(rp * 55.0) * 0.6 + vn(rp * 140.0) * 0.4;
	float m = -1.0;
	if (part == 0) {
		m = max(m, ell(rp, vec3(0.062, 1.435, 0.075), vec3(0.055, 0.045, 0.06)));                       // the wound, in the hair
		m = max(m, cap(rp + vec3(0.006 * sin(rp.y * 60.0), 0.0, 0.0), vec3(0.068, 1.42, 0.09), vec3(0.058, 1.27, 0.07), 0.024));   // the run down the temple and the cheek
		m = max(m, cap(rp, vec3(0.04, 1.40, 0.10), vec3(0.032, 1.33, 0.11), 0.012));                       // a second, by the eye
		m = max(m, ell(rp, vec3(0.05, 1.24, 0.05), vec3(0.05, 0.05, 0.06)));                              // under the jaw
	} else {
		m = max(m, ell(rp, vec3(0.085, 1.14, 0.04), vec3(0.12, 0.085, 0.13)));                            // the collar and the shoulder, soaked
		m = max(m, cap(rp + vec3(0.008 * sin(rp.y * 45.0), 0.0, 0.0), vec3(0.075, 1.12, 0.09), vec3(0.06, 0.90, 0.10), 0.034));   // down the front
		m = max(m, cap(rp, vec3(0.13, 1.10, 0.05), vec3(0.17, 0.95, 0.04), 0.03));                         // down the sleeve
	}
	float a = smoothstep(0.0, 0.22, m + (n - 0.5) * 0.5);
	if (dbg > 0.5) { ALBEDO = vec3(0.0, 1.0, 0.0); EMISSION = vec3(0.0, 1.0, 0.0); ALPHA = a; }
	else {
		float wet = smoothstep(0.25, 0.6, m + (n - 0.5) * 0.3);
		ALBEDO = mix(vec3(0.10, 0.012, 0.008), vec3(0.17, 0.008, 0.008), wet);
		ROUGHNESS = mix(0.6, 0.16, wet); SPECULAR = 0.75; METALLIC = 0.0;
		ALPHA = a * 0.94;
	}
}
"""
var blood_mats: Array = []      # [material, bone]
func _blood():
	var sh := Shader.new(); sh.code = BLOOD_SHADER
	for mi in nat.find_children("natsuki_*", "MeshInstance3D", true, false):
		var m := ShaderMaterial.new(); m.shader = sh
		var is_head := String(mi.name).contains("head")
		m.set_shader_parameter("part", 0 if is_head else 1)
		m.set_shader_parameter("dbg", 1.0 if "--d4bloodgreen" in OS.get_cmdline_user_args() else 0.0)
		(mi as MeshInstance3D).material_overlay = m
		(mi as MeshInstance3D).extra_cull_margin = 3.0      # she is still drawn when she lies where her standing box is not
		blood_mats.append([m, nsk.find_bone("head" if is_head else "spine_03")])
	_blood_tick()

# What she leaves on the floor: it is still coming, slowly. In the dark of the hall this is what says so.
var drop_mat: StandardMaterial3D
var drop_rng := RandomNumberGenerator.new()
var drop_d := 0.0
var drop_last := Vector3.INF
func _drop(at: Vector3, yaw: float):
	if drop_mat == null:
		drop_mat = StandardMaterial3D.new(); drop_mat.albedo_color = Color(0.20, 0.008, 0.008); drop_mat.roughness = 0.12; drop_mat.metallic_specular = 0.8
		drop_rng.seed = 331
	var left := Basis(Vector3.UP, yaw) * Vector3(1, 0, 0)
	for i in (1 if drop_rng.randf() < 0.6 else 3):
		var mi := MeshInstance3D.new(); var cm := CylinderMesh.new()
		var r := drop_rng.randf_range(0.009, 0.026) * (1.0 if i == 0 else 0.45)
		cm.top_radius = r; cm.bottom_radius = r; cm.height = 0.003; cm.radial_segments = 10; cm.rings = 1
		mi.mesh = cm; mi.material_override = drop_mat; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		main.add_child(mi)
		mi.global_position = at + left * (0.07 + drop_rng.randf_range(-0.05, 0.07)) + Basis(Vector3.UP, yaw) * Vector3(0, 0.003, drop_rng.randf_range(-0.07, 0.07))
		mi.scale = Vector3(1.0, 1.0, drop_rng.randf_range(1.0, 1.5)); mi.rotation.y = yaw

func _drops_walk(p: Vector3, yaw: float):
	if drop_last == Vector3.INF: drop_last = p; return
	drop_d += Vector2(p.x - drop_last.x, p.z - drop_last.z).length(); drop_last = p
	if drop_d > 0.30: drop_d = -drop_rng.randf_range(0.0, 0.22); _drop(p, yaw)

# check stills: the trail she would have left by the path's point j
func _drops_upto(j: int):
	var P := _np()
	for i in range(mini(j, P.size() - 1)):
		var a := gp(P[i][0], P[i][1], P[i][2]); var b := gp(P[i + 1][0], P[i + 1][1], P[i + 1][2])
		var n := int(a.distance_to(b) / 0.06)
		for k in n:
			var p := a.lerp(b, float(k) / float(n)); if k > n / 2: p.y = b.y
			_drops_walk(p, atan2(b.x - a.x, b.z - a.z))

# the same trail for a later chapter (ch5.gd, ch6.gd): one seed, so the same drops
static func trail(m: Node):
	var f = load("res://scripts/fps.gd").new(); f.main = m
	f._drops_upto(NPATH.size() - 1); f.free()

func _blood_tick():
	for bm in blood_mats:
		var bi: int = bm[1]
		var carry: Transform3D = nsk.global_transform * nsk.get_bone_global_pose(bi) * nsk.get_bone_global_rest(bi).affine_inverse()
		(bm[0] as ShaderMaterial).set_shader_parameter("inv", Projection(carry.affine_inverse()))

# ================================================================ the HUD (not printed: over the print layer)
class Hud extends Control:
	var on_head := false
	var hit := 0.0             # seconds left of the hit marker
	var hit_head := false
	var guide := ""
	var key := ""
	var fnt: Font
	var u := 1.0
	var a := 0.0               # 0 gone .. 1 there
	const WHITE := Color(1, 1, 1)
	const RED := Color(1.0, 0.13, 0.09)
	func _draw():
		if a <= 0.0: return
		var c := (size / 2.0).round()
		var col := RED if on_head else WHITE
		col.a = a
		var w: float = maxf(2.0, round(2.0 * u)); var g0: float = round(7.0 * u); var g1: float = round(19.0 * u)
		var bk := Color(0, 0, 0, a * 0.85); var e := maxf(1.0, round(1.0 * u))
		for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			draw_line(c + d * (g0 - e), c + d * (g1 + e), bk, w + 2.0 * e)
		draw_rect(Rect2(c - Vector2(w, w) / 2.0 - Vector2(e, e), Vector2(w, w) + Vector2(e, e) * 2.0), bk)
		for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			draw_line(c + d * g0, c + d * g1, col, w)
		draw_rect(Rect2(c - Vector2(w, w) / 2.0, Vector2(w, w)), col)
		if hit > 0.0:
			var hc := RED if hit_head else WHITE
			hc.a = a * clampf(hit / 0.12, 0.0, 1.0)
			var h0: float = round(11.0 * u); var h1: float = round(25.0 * u)
			for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
				draw_line(c + d * (h0 - e), c + d * (h1 + e), Color(0, 0, 0, hc.a * 0.85), maxf(2.0, round(3.0 * u)) + 2.0 * e)
			for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
				draw_line(c + d * h0, c + d * h1, hc, maxf(2.0, round(3.0 * u)))
		var fs := int(32 * u)
		var gw := fnt.get_string_size(guide, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string_outline(fnt, Vector2(c.x - gw / 2.0, c.y + 96 * u), guide, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, int(maxf(2.0, 4.0 * u)), Color(0, 0, 0, a * 0.85))
		draw_string(fnt, Vector2(c.x - gw / 2.0, c.y + 96 * u), guide, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, a))
		var ks := int(24 * u)
		var kw := fnt.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, ks).x
		draw_string_outline(fnt, Vector2(size.x - kw - 60 * u, size.y - 56 * u), key, HORIZONTAL_ALIGNMENT_LEFT, -1, ks, int(maxf(2.0, 4.0 * u)), Color(0, 0, 0, a * 0.85))
		draw_string(fnt, Vector2(size.x - kw - 60 * u, size.y - 56 * u), key, HORIZONTAL_ALIGNMENT_LEFT, -1, ks, Color(1, 1, 1, a))

func _hud():
	var layer := CanvasLayer.new(); layer.layer = 20; add_child(layer)
	hud = Hud.new(); hud.fnt = Type.cam(); hud.u = u
	hud.guide = T("頭を狙え"); hud.key = T("左クリック　振る")
	hud.set_anchors_preset(Control.PRESET_FULL_RECT); hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(hud)

# ================================================================ time
func _clock(dt: float) -> bool:
	# the chapter's card first; the night's clock starts when it has gone
	if card4 and card_t > 0.0:
		card_t -= main.card_dt(dt)
		_tape_rehearse()
		player.move_enabled = false; player.look_enabled = false
		if card_t <= 0.0:
			card4.visible = false; player.move_enabled = true; player.look_enabled = true
		return false
	if card4: card4.visible = false
	clock += dt; t_now = clock
	return true

func _process(dt):
	if not _clock(dt): return
	while li < LINES.size() and clock >= float(LINES[li][0]):
		_event(LINES[li]); li += 1
	_night(dt)
	_nv_tick(dt)
	_typing(dt)
	if tape: return
	mio_shadow.global_position = Vector3(player.global_position.x, player.global_position.y, player.global_position.z)
	mio_shadow.rotation.y = player.yaw
	_feet(dt)
	_rise(dt)
	_shrink(dt)
	_look_at_things()
	_grab_mio(dt)
	_aim_pull(dt)
	_swing(dt)
	_hud_tick(dt)
	_after(dt)
	_quiet(dt)
	if demo4: _demo4(dt)
	if still_n > 0:
		still_n -= 1
		if still_n == 0:
			_blow(true)
			if has_meta("reel_at"): reel_t = float(get_meta("reel_at"))
			else: reel_t = 1.2; _night(0.0); _blow(true); fall_t = float(get_meta("fall_at"))
			set_meta("freeze", true); _night(0.0)
	if aim_n > 0 and nstate != "out":            # check stills: the middle of the view on her head
		aim_n -= 1
		var d: Vector3 = _nhead() - _mio_eye()
		player.yaw = atan2(-d.x, -d.z); player.pitch = asin(clampf(d.normalized().y, -1.0, 1.0))

func _typing(dt: float):
	if cur.has("text") and typed < String(cur.text).length():
		typed = min(float(String(cur.text).length()), typed + dt * (_tes_rate() if cur.get("testimony", false) else 15.0))
		_type(cur_lb, String(cur.text), int(typed))

# her testimony on the clock: the same words are about twice as many letters in English, and the clock is the same
func _tes_rate() -> float:
	return 40.0 if TranslationServer.get_locale().begins_with("en") and not "--cutline" in OS.get_cmdline_user_args() else 20.0

func _say(who: String, text: String, testimony := false):
	_finish_line()
	if demo4 or "--demo" in OS.get_cmdline_user_args(): print("SAY %.1f %s%s：%s" % [clock, who, "＊" if testimony else "", text])
	cur = {"who": who, "text": _wrap_row(Tw(text)), "testimony": testimony}
	typed = 0.0
	var r = _line_row(who, "", SAY_SIZE, "testimony" if testimony else "say")
	cur_lb = r[1]

# ---------------------------------------------------------------- Natsuki's voice (2026-12-25, 安達優菜さん)
# The five moans here (ch4_natsuki1..5) and the five lines of the tape (tape_natsuki1..5) are the same person on the same seconds;
# here they are under the storm, at her mouth, and come nearer with her. A blow cuts what she is saying. After she is down the
# memory has no sound of her (nothing more is heard); the tape has one weak breath (tape.gd)
const NV_DB := 0.0
var nv: Node = null
var nv_n := 0
var nv_off := false          # the stills' jump runs through the lines before it: none of them is heard
func _nv(name: String, db: float):
	_nv_stop()
	if nv_off or "--novoice" in OS.get_cmdline_user_args(): return
	nv = Sound.one(self, name, db, null if tape else _nhead())

func _nv_stop():
	if is_instance_valid(nv): nv.queue_free()
	nv = null

func _nv_tick(_dt: float):
	if is_instance_valid(nv) and nv is AudioStreamPlayer3D: (nv as AudioStreamPlayer3D).global_position = _nhead()

func _nv_blow(head: bool):
	_nv_stop()
	if not head and head_hits > 0: return   # (called after the count)
	var nm := "%s_natsuki_hit_%s" % ["tape" if tape else "ch4", ("head" if head_hits == 1 else "head2") if head else "body"]
	if nv_off: return
	get_tree().create_timer(0.05, false).timeout.connect(func(): _nv(nm, -6.0 if head else -8.0))

func _event(e: Array):
	match e[1]:
		"do": _do4(e[2])
		"note":
			if nstate == "down": return          # nothing more is heard
			if demo4: print("SAY %.1f %s" % [clock, e[2]])
			_finish_line(); _line_row("", T(e[2]), 26, "note"); cur = {}
			if String(e[2]).contains("うめき") and head_hits == 0: nv_n += 1; _nv("ch4_natsuki%d" % nv_n, NV_DB)
		"say": _say(e[2], e[3], e[4])

func _do4(what: String):
	match what:
		"door":
			door_t = 0.0
			# 試作125 (ユーザー「扉が開いてから急に夏希があらわれる」): she is already standing out on the porch as the door
			# opens, still, in the first step of her walk; at ＞enter she comes in
			if nstate == "out":
				nat.visible = true
				nap.play("walk/walk"); nap.seek(0.0, true); nap.pause()
		"enter":
			nat.visible = true; nstate = "stand"; ni = 1
			print("STORY ch4 enter t=%.1f" % clock)
		"grab":
			if nstate in ["stand", "walk"]: _grab_start()

# the night itself: the door, the one who comes in
# 2026-12-10（ユーザーが採った「記録の道具が画の主役になる画を全章に一枚」、第4章）: as the back door opens, a cut to it, close:
# the tape she put down its seam at half past twelve, torn from the jamb, lifting in the wind through the gap. Then her eye again
# 2026-12-28（ユーザー「ちょっと安っぽく見える…ごくリッチにしたい」）: the sheet itself, scripts/tapecut.gd. Not in the tape: the rail's camera cannot cut
const TAPE_CUT := 3.7
# 2026-12-29（ユーザー、版381「このシーンの直前、画面が固まる」）: the cut's own materials, lamps and sounds were made in the frame that
# showed it. All of it is drawn once under the chapter's card, whole and then torn, and put away again
var reh := -1
var reh_keep := []
func _tape_rehearse():
	if tape or reh >= 9 or main.card_frames <= main.CARD_SETTLE or (get_script() as Script).resource_path.get_file().trim_prefix("ov_") != "fps.gd": return
	if "--notapecut" in OS.get_cmdline_user_args(): return
	reh += 1
	if reh == 0:
		for n in ["ch3_rattle", "ch4_rip", "ch4_backdoor_open", "ch3_thud", "swing"]: reh_keep.append(Sound.stream(n))
		_tape_cut(); _grab_ready()
		var pc: Node3D = player.get_node("Head/Camera"); (hw_pre.arms.l.root as Node3D).global_position = pc.global_position - pc.global_basis.z * 0.7
	elif reh < 8 and tcut: tcut.tick(0.0 if reh < 4 else 0.35)
	elif reh == 8 and tcut:
		var piv: Node3D = tcut.pivot; var p0: float = tcut.piv0
		tcut.queue_free(); tcut = null
		if hw_pre: (hw_pre.arms.l.root as Node3D).visible = false
		player.get_node("Head/Camera").make_current()
		if piv: piv.rotation.y = p0
const RIPS := [[0.14, "ch3_rattle", -9.0], [0.60, "ch3_rattle", -4.0], [0.68, "ch4_rip", -3.0]]   # the two pulls and the tape (the sounds have a slow start: they are loudest at 0.45, 0.95 and 1.0; tapecut.gd GAP)
var tcut: Node3D
var rip_i := 0
func _tape_cut():
	if tape or "--notapecut" in OS.get_cmdline_user_args(): return
	var dn = main.get_node_or_null("Doors"); var piv: Node3D; var op := 1.6
	if dn:
		for d in dn.doors:
			var ds: Dictionary = dn.doors[d]
			if ds.key == "door_back": piv = ds.pivot; op = float(ds.open)
	tcut = load("res://scripts/tapecut.gd").new(); main.add_child(tcut); tcut.setup(self, piv, op)
	print("STORY ch4 tape cut")
func _tape_cut_end():
	if tcut == null: return
	var piv: Node3D = tcut.pivot; var op: float = tcut.piv1; var p0: float = tcut.piv0
	tcut.queue_free(); tcut = null
	player.get_node("Head/Camera").make_current()
	if piv:   # where the door would have been by now, and on from there (doors.gd open_force, 4.5 s)
		var k := clampf(TAPE_CUT / 4.5, 0.0, 1.0); piv.rotation.y = lerpf(p0, op, 0.5 - 0.5 * cos(PI * k))
		create_tween().tween_property(piv, "rotation:y", op, 4.5 - TAPE_CUT).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	print("STORY ch4 tape cut end")

var up_k := 0.0
var look_l: SpotLight3D
var lamp_e := 0.30
var drag_t := 0.0
var drag_i := 0
func _night(dt: float):
	_grab_done_hands()
	if door_t >= 0.0:
		if door_t == 0.0:
			var dn = main.get_node_or_null("Doors")
			var cutting := not tape and not "--notapecut" in OS.get_cmdline_user_args()
			if dn and cutting:   # the cut has the leaf in its hand until it ends
				for d in dn.doors:
					if dn.doors[d].key == "door_back": dn.doors[d].locked = ""; dn.doors[d].is_open = true
			elif dn: dn.open_force("door_back", 4.5)   # the back door, its tape torn (ch4.txt): out of sight, in the kitchen
			_tape_cut()
			# 2026-12-14（やること一覧 2-29。素材は「音の出どころと素材」のスレッド）: what her testimony says she heard (ch4.txt 1.5
			# 「扉がゆっくり開く音がしたんです」): the tape on its edge tears, the door opens slowly
			if not tape:
				var at := door_light.global_position
				if not cutting: Sound.one(self, "ch4_rip", -8.0, at)
				get_tree().create_timer(1.15 if cutting else 0.3).timeout.connect(func(): Sound.one(self, "ch4_backdoor_open", -6.0, at))
			# 試作339（ユーザー 2026-12-16「02後 03後」, 使い方.md 2回目に入れる物 2-30・3-21）: in the tape the same two sounds
			# as the camcorder's small mic heard them, from the set (no place). --tapesndold: the tape silent here as before
			elif not "--tapesndold" in OS.get_cmdline_user_args():
				# 2026-12-28: at the seconds of the cut in 第4章 (the tape goes at 0.9, the door comes from 1.15)
				get_tree().create_timer(0.68).timeout.connect(func(): Sound.one(self, "tapein_rip", -8.0))
				get_tree().create_timer(1.15).timeout.connect(func(): Sound.one(self, "tape_backdoor_open", -6.0))
		door_t += dt
		if tcut:
			tcut.tick(dt)
			if rip_i < RIPS.size() and door_t >= float(RIPS[rip_i][0]):
				Sound.one(self, String(RIPS[rip_i][1]), float(RIPS[rip_i][2]), tcut.cam.global_position + tcut.cam.global_basis * Vector3(0, 0, -0.5)); rip_i += 1
			if door_t > TAPE_CUT: _tape_cut_end()
		var k := clampf(door_t / 4.5, 0.0, 1.0); k = k * k * (3.0 - 2.0 * k)
		door_light.light_energy = 2.2 * k
		door_light.shadow_enabled = k > 0.01   # its shadow costs a render of the house: only once the door opens
	if nstate == "out":
		_wobble(dt)   # the tripod, bumped while she is still in the kitchen
		return
	if has_meta("freeze"): dt = 0.0
	_blood_tick()
	if looks.has("natsuki"):
		var lm: Look = looks.natsuki
		lm.target = _mio_eye(); lm.want = 1.0 if nstate in ["walk", "stand", "grab"] else 0.0
		# in 第4章 the thing in the hall lifts its head, all at once, and not to Mio; the tape has why
		var up_now: bool = clock >= RAIL_LOOK[0] and clock < RAIL_LOOK[1] and nstate in ["walk", "stand"] and not "--norail" in OS.get_cmdline_user_args()
		if (tape or not path_old) and clock < TURN_AT + 1.5: lm.want = 0.0   # on the night itself she is a step past Mio before she turns to her
		up_k = move_toward(up_k, 1.0 if up_now else 0.0, dt * 1.8)
		var uk := up_k * up_k * (3.0 - 2.0 * up_k)
		if up_k > 0.0: lm.target = _rail_cam().origin; lm.want = 1.0
		# the lantern under the small camera is before her face now: its flame stands up for as long as she looks (the tape has her face)
		if lantern: lantern.light_energy = lamp_e * (1.0 + (0.9 if tape else 0.6) * uk)
		# (the rail and the hand on her wound kept the lantern off her face: on the tape it was a dark hole. A little of the lantern
		# from beside the lens, on her alone, for the look)
		if tape and (up_k > 0.0 or look_l):
			if look_l == null:
				look_l = SpotLight3D.new(); look_l.light_color = Color(1.0, 0.80, 0.56); look_l.spot_range = 3.0; look_l.spot_angle = 16.0
				look_l.spot_angle_attenuation = 1.6; look_l.spot_attenuation = 0.6; look_l.shadow_enabled = false; look_l.light_specular = 0.1; look_l.light_volumetric_fog_energy = 0.0
				look_l.light_cull_mask = 1 << 13; main.add_child(look_l)
				for gi in nrig.find_children("*", "GeometryInstance3D", true, false): (gi as GeometryInstance3D).layers |= 1 << 13
			look_l.look_at_from_position(_rail_cam().origin + Vector3(0.0, -0.05, 0.0), _nhead() + Vector3(0, -0.02, 0), Vector3.UP)
			look_l.light_energy = 1.3 * uk
		if tape: _tape_side()
		lm.max_yaw = 0.9 if up_now else 0.56; lm.max_pitch = 0.75 * uk; lm.lift = 0.12 * uk
		# 2026-12-25（ユーザー、試作360 #19「体が歪んで、化物みたいになってる」）: the face went up to the rail from a back still bowed 30 degrees,
		# all of it in the neck: the head lay back in the collar. Her back comes up with it, and the neck does only the rest
		var upm := nsk.get_node_or_null("upright")
		if upm: upm.target_deg = lerpf(24.0, 8.0, uk)
		if hold and nstate in ["walk", "stand"]: hold.w = 1.0 - uk   # her hand comes down from the wound as she looks up, and goes back
	_wobble(dt)
	if nsk.has_node("sleeve"):
		var sv := nsk.get_node("sleeve"); var up_ := 1.0 if fall_t < 0.0 else 1.0 - smoothstep(0.0, 0.7, fall_t)
		sv.loose["r"] = up_ * (1.0 - maxf(reach.w if reach else 0.0, float(rh4.w) if rh4 else 0.0))
		sv.loose["l"] = (1.0 - hold.w) if nstate in ["walk", "stand", "grab"] else 0.0
	if unbow and nstate in ["grab", "stand", "walk"]:
		unbow.w = move_toward(unbow.w, 1.0 if caught else 0.0, dt * 1.1)
	match nstate:
		"grab": _grab_nat(dt)
		"stand":
			# 試作339（洗い出し 第4章 3時半「脚を大きく開いた一コマ」「10秒同じ形」）: the clip was paused wherever the step was,
			# so she stood the whole wait in a wide stride. It now plays on (up to 0.8 s, the body still) to where the feet
			# are closest together, then stops. --nosettle: the old pause at once
			if nwalk:
				settle_t += dt
				if "--nosettle" in OS.get_cmdline_user_args() or settle_t > 0.8 or _feet_apart() < 0.14:
					nwalk = false; nap.pause(); settle_t = 0.0
			if ni < _np().size() and clock >= float(_np()[ni - 1][3]): nstate = "walk"
			elif ni >= _np().size() and not tape and (_mio_eye() - nrig.global_position).length() > 2.1: ni = _np().size() - 1; nstate = "walk"   # Mio backs away: she comes on
			if (tape or not path_old) and ni == 5 and clock > TURN_AT:   # all the way round, to Mio and the stair
				var tm := (_rail_cam().origin if tape else _mio_eye()) - nrig.global_position
				nrig.global_rotation.y = lerp_angle(nrig.global_rotation.y, atan2(tm.x, tm.z), minf(1.0, dt * 1.6))
			_sway(dt)
		"walk":
			if not nwalk:
				nwalk = true; nap.play("walk/walk", 0.4); nap.speed_scale = NSPEED / nwalk_speed   # the feet a little quicker than the ground: she does not stride
			# 2026-12-14（2-29）: her wet feet drag, a step every 1.3-1.6 s, 1 → 2 → 3
			if not tape or not "--tapesndold" in OS.get_cmdline_user_args():
				drag_t -= dt
				if drag_t <= 0.0:
					drag_t = randf_range(1.3, 1.6); drag_i = drag_i % 3 + 1
					if tape: Sound.one(self, "tape_drag%d" % drag_i, -9.0)   # 試作339（02後）: through the camcorder's mic
					else: Sound.one(self, "ch4_drag%d" % drag_i, -9.0, nrig.global_position + Vector3(0, 0.1, 0))
			var to := _npoint(ni)
			var p := nrig.global_position
			var seg := to - p
			var hz := Vector2(seg.x, seg.z).length()
			var step := NSPEED * dt
			if step >= hz:
				p = to; ni += 1; nstate = "stand"
			else: p += seg * (step / hz)
			var yaw := nrig.global_rotation.y
			if hz > 0.05: yaw = lerp_angle(yaw, atan2(seg.x, seg.z), minf(1.0, dt * (3.0 if path_old and not tape else 1.6)))
			nrig.global_transform = Transform3D(Basis(Vector3.UP, yaw), p)
			_drops_walk(p, yaw)
			_give_way(dt)
		"reel":
			# the first blow, on the left of her head: the head goes over and down, her knees give a little, she goes
			# back and to her right a step and a half, her left hand comes up to where it landed; she stays on her feet
			reel_t += dt
			var snap := 1.0 - pow(1.0 - clampf(reel_t / 0.14, 0.0, 1.0), 2.0)          # the head, at once
			var k2 := clampf(reel_t / 0.55, 0.0, 1.0); k2 = 1.0 - pow(1.0 - k2, 3.0)   # the body after it
			var rec := 1.0 - 0.45 * smoothstep(0.5, 1.3, reel_t)                      # and she half straightens
			var kn := 0.38 * k2 * rec
			_pose({"head": [0.30 * snap * rec, 0.0, 0.42 * snap * rec], "neck_01": [0.20 * snap * rec, 0.0, 0.26 * snap * rec],
				"spine_03": [0.20 * k2 * rec, 0.0, 0.12 * k2], "spine_02": [0.14 * k2 * rec, 0.0, 0.08 * k2], "spine_01": [0.08 * k2, 0.0, 0.0],
				"thigh_l": [-kn, 0.0, 0.0], "calf_l": [2.0 * kn, 0.0, 0.0], "foot_l": [-kn, 0.0, 0.0],
				"thigh_r": [-kn * 0.8, 0.0, 0.0], "calf_r": [1.6 * kn, 0.0, 0.0], "foot_r": [-kn * 0.8, 0.0, 0.0],
				"upperarm_l": [0.0, 0.0, 0.0], "lowerarm_l": [0.0, 0.0, 0.0],        # the hand stays on the wound
				"upperarm_r": [0.0, 0.0, -0.22 * k2]})
			var back := nbase.basis * Vector3(0, 0, -1); var right := nbase.basis * Vector3(-1, 0, 0)
			var drop := 0.33 * (1.0 - cos(kn)) + 0.33 * (1.0 - cos(kn))
			nrig.global_transform = Transform3D(nbase.basis * Basis(Vector3.BACK, 0.05 * k2 + 0.02 * sin(reel_t * 2.3)), nbase.origin + back * 0.24 * k2 + right * 0.10 * k2 - Vector3(0, drop, 0))
		"down":
			# the second. 2026-12-20（ユーザー、試作333「ここの夏希の動き、もう少し自然に、でも不気味にしたい。倒れかかってくる
			# ところ、倒れたあとまで含めて」「倒れたかたち、不自然」）: before, she dropped to her knees and pitched forward in a
			# second, and stayed folded over them, her hips in the air. Now: the blow, and for most of a second nothing — she
			# stands, switched off, her hand sliding from the wound. Then she tips toward Mio in one piece, slowly, like something
			# stood on end; her knees go, and her weight comes down against Mio and onto her right side at Mio's feet, the
			# head last. What is left of the movement comes after: the upper arm and knee slide to the boards, the head rolls
			# to its cheek. Where and how she ends is lie(): the same body, the same place, in every chapter after
			fall_t += dt
			if lie_rot.is_empty(): _fall_begin()
			_fall_pose(fall_t)

# ---------------------------------------------------------------- the fall, and how she lies
const FALL_KNEES := 1.9     # s after the second blow: her knees on the boards
const FALL_HIT := 2.45      # her shoulder and hip
const FALL_END := 4.3       # nothing of her moves after this
var lie_rot := {}           # bone index -> [position, rotation] as she will lie
var lie_xf := Transform3D()
var lie_pel := Vector3.ZERO
var fall_lie := {}          # {at, yaw}: what lie() was given
var fall_b := Basis()       # her rig as the second blow found it
var fall_pel := Vector3.ZERO
var fall_f := Vector3.ZERO  # her feet
var push := Vector3.INF     # Mio, a short step back as the weight comes against her
var push_k := 0.0

func _fall_begin():
	var b0 := nbase.basis
	fall_f = nbase.origin + b0 * Vector3(0, 0, -1) * 0.24 + b0 * Vector3(-1, 0, 0) * 0.10
	var at := fall_f + b0 * Vector3(0, 0, 0.12); at.y = nbase.origin.y
	var yaw := atan2(b0.z.x, b0.z.z)
	# the night as it is written (Mio by the stair's foot, she a step up the hall): the one place every chapter shows.
	# Only if the player has taken the two of them somewhere else does she lie where that leaves her
	var can := gp(LIE_AT[0], LIE_AT[1], 0.0)
	var canon := Vector2(at.x - can.x, at.z - can.z).length() < 1.75 and absf(angle_difference(yaw, LIE_YAW)) < 1.6 and absf(at.y) < 0.05
	if canon: at = can; yaw = LIE_YAW
	# on the tape she comes down past the small camera, out of the foot of its picture, along the hall
	if tape: at = can; yaw = LIE_YAW
	var keep_xf := nrig.global_transform; var keep := {}
	if nsk.has_method("force_update_all_bone_transforms"): nsk.force_update_all_bone_transforms()
	var pb := nsk.find_bone("pelvis")
	fall_pel = nsk.global_transform * nsk.get_bone_global_pose(pb).origin
	for i in nsk.get_bone_count(): keep[i] = [nsk.get_bone_pose_position(i), nsk.get_bone_pose_rotation(i)]
	lie(nsk, nrig, at, yaw)
	if not canon and not tape:
		var mv := clear_of_house(nsk, nrig); at += mv
	lie_xf = nrig.global_transform
	lie_pel = nsk.global_transform * nsk.get_bone_global_pose(pb).origin
	lie_rot = {}
	for i in nsk.get_bone_count(): lie_rot[i] = [nsk.get_bone_pose_position(i), nsk.get_bone_pose_rotation(i)]
	var hb := nsk.find_bone("head")
	var lie_head: Vector3 = nsk.global_transform * nsk.get_bone_global_pose(hb).origin
	nrig.global_transform = keep_xf
	for i in keep: nsk.set_bone_pose_position(i, keep[i][0]); nsk.set_bone_pose_rotation(i, keep[i][1])
	fall_b = keep_xf.basis.orthonormalized()
	fall_lie = {"at": at, "yaw": yaw, "head": lie_head}
	print("FALL lie at plan(%.2f, %.2f) yaw %.2f canon=%s head plan(%.2f, %.2f) feet plan(%.2f, %.2f)" % [at.x + 4.8, at.z + 6.3, yaw, canon, lie_head.x + 4.8, lie_head.z + 6.3, fall_f.x + 4.8, fall_f.z + 6.3])

static func _ease_in(a: float, b: float, t: float) -> float:
	var k := clampf((t - a) / (b - a), 0.0, 1.0)
	return k * k

var fresh := []
func _fresh(t: float):      # the blood that comes out from under her head once it is on the boards (pool.gd fresh)
	if t < FALL_HIT + 0.35 or "--nofresh" in OS.get_cmdline_user_args(): return
	if fresh.is_empty():
		var h: Vector3 = fall_lie.head
		fresh = preload("res://scripts/pool.gd").fresh(main, h, (fall_lie.at as Vector3) - h)
	var k := clampf((t - FALL_HIT - 0.35) / 3.2, 0.0, 1.0)
	preload("res://scripts/pool.gd").spread(fresh, 1.0 - pow(1.0 - k, 2.2))

func _fall_pose(t: float):
	_fresh(t)
	if t >= FALL_END:
		for i in lie_rot: nsk.set_bone_pose_position(i, lie_rot[i][0]); nsk.set_bone_pose_rotation(i, lie_rot[i][1])
		nrig.global_transform = lie_xf
		return
	# what the blow does, and the second of nothing after it
	var snap2 := 1.0 - pow(1.0 - clampf(t / 0.12, 0.0, 1.0), 2.0)
	var limp := smoothstep(0.25, 1.1, t)
	var lag := smoothstep(1.85, 2.3, t)          # the head stays behind as the body goes
	for nm in arm_held: pose0[nm][0] = (arm_held[nm] as Quaternion).slerp(arm_anim[nm], 0.8 * limp)     # the hand comes off the wound
	# ... and then she comes up: the bow the first blow left her in goes out of her back and knees, slowly, the head still hung
	var rise := smoothstep(0.25, 1.15, t)
	_pose({"head": [0.34 * snap2 + 0.10 * rise - 0.45 * lag, 0.0, 0.30 * snap2], "neck_01": [0.20 * snap2 - 0.25 * lag, 0.0, 0.10 * snap2],
		"spine_03": [-0.07 * rise, 0.0, 0.05 * limp], "spine_02": [-0.05 * rise, 0.0, 0.03 * limp], "spine_01": [-0.03 * rise, 0.0, 0.0],
		"upperarm_l": [0.0, 0.0, 0.20 * limp], "lowerarm_l": [-0.2 * limp, 0.0, 0.0],
		"upperarm_r": [-0.15 * limp, 0.0, -0.22 * limp], "lowerarm_r": [-0.25 * limp, 0.0, 0.0]}, reel_pose, 1.0 - 0.85 * rise)
	# from there into the way she will lie, each part in its own time
	var w_leg := _ease_in(1.45, FALL_KNEES + 0.05, t)                 # the knees give: falling, not lowering herself
	var w_top := _ease_in(1.80, FALL_HIT, t)                          # over, and down: it stops at once
	var w_sp := smoothstep(1.55, FALL_HIT, t)
	var w_ar := smoothstep(1.85, FALL_HIT + 0.1, t)                   # the arm under her
	var w_al := 0.85 * smoothstep(2.15, 2.9, t) + 0.15 * smoothstep(3.1, 3.7, t)   # the upper arm drops after her, and slides
	var w_hd := 0.88 * _ease_in(FALL_HIT - 0.07, FALL_HIT + 0.22, t) + 0.12 * smoothstep(3.5, 4.1, t)   # the head last; later it rolls to its cheek
	var w_kl := 0.82 * w_leg + 0.18 * smoothstep(3.0, 3.9, t)         # her upper knee slips down to the boards
	for i in lie_rot:
		var nm := nsk.get_bone_name(i)
		var w := w_sp
		if nm.begins_with("thigh") or nm.begins_with("calf") or nm.begins_with("foot") or nm.begins_with("ball"): w = w_kl if nm.ends_with("_l") else w_leg
		elif nm == "head" or nm == "neck_01": w = w_hd
		elif nm.ends_with("_l") and not nm.begins_with("clavicle"): w = w_al
		elif nm.ends_with("_r") and not nm.begins_with("clavicle"): w = w_ar
		if w <= 0.0: continue
		nsk.set_bone_pose_rotation(i, nsk.get_bone_pose_rotation(i).slerp(lie_rot[i][1], w))
		nsk.set_bone_pose_position(i, nsk.get_bone_pose_position(i).lerp(lie_rot[i][0], w))
	# the body: tipped about her feet, slowly and then not slowly; then over onto the boards
	var tip := 0.20 * _ease_in(0.75, 1.6, t) + 0.40 * _ease_in(1.5, 2.1, t)
	var still := 0.012 * sin(t * 2.1) * (1.0 - smoothstep(0.7, 1.0, t))   # she is not quite still
	var ax := fall_b.x.normalized()
	var rot := Basis(ax, tip + still)
	var b := (rot * fall_b).orthonormalized().slerp(lie_xf.basis.orthonormalized(), w_top)
	var p_tip := fall_f + rot * (fall_pel - fall_f)
	var w_pos := 0.3 * w_leg + 0.7 * w_top
	var pel := p_tip.lerp(lie_pel, w_pos)
	nrig.global_transform = Transform3D(b, Vector3.ZERO)
	if nsk.has_method("force_update_all_bone_transforms"): nsk.force_update_all_bone_transforms()
	var pb := nsk.find_bone("pelvis")
	var now: Vector3 = nsk.global_transform * nsk.get_bone_global_pose(pb).origin
	nrig.global_position = pel - now
	# her weight is on whatever of her is lowest (her feet, her knees, her side): nothing of her under the boards, nothing hung in the air
	var con := floor_rest(nsk, nbase.origin.y)
	nrig.global_position.y += lerpf(maxf(con, 0.0), con, smoothstep(1.45, 1.6, t))
	# 倒れかかってくる: her head comes down where Mio stands. Mio gives a short step back as the weight reaches her
	if tape or player == null: return
	if push == Vector3.INF and t >= 1.75:
		var d: Vector3 = player.global_position - fall_lie.head; d.y = 0.0
		var away := Vector3(sin(fall_lie.yaw), 0.0, cos(fall_lie.yaw))
		push = Vector3.ZERO
		if d.length() < 0.5: push = (d.normalized() if d.length() > 0.05 else away) * (0.5 - d.length())
		print("FALL mio %.2f m from where her head comes down: back %.2f" % [d.length(), push.length()])
	if push != Vector3.INF and push.length() > 0.001:
		var k := smoothstep(1.8, FALL_HIT, t)
		if k > push_k: player.move_and_collide(push * (k - push_k)); push_k = k

# One body, one place (2026-12-20、ユーザー「その後のシーンでも夏希のかたちや置かれる場所が狂いまくっている」): 第4章's fall
# ended folded over her knees, 第5章 took that or a hand-set pose of its own, the prologue settled her a third way and moved
# her by a measured offset. Now all of them call this. She lies along the hall on her right side, a little forward onto her
# chest, her back to the stair: the lower arm out before her, the upper arm fallen across to the boards, the knees drawn
# up a little, the upper one forward on the floor. Built from her rest pose (not from the stride the blow caught), so it is
# the same every time. at: her hips, on the boards; yaw: from her hips toward her head.
const LIE_AT := [4.62, 3.10]      # plan: her hips. On the stair's side of the hall (1 m wide here, x 4.05..5.05): the tripod Mio drops lies along the other side (ch5.gd TRIPOD_AT)
const LIE_YAW := 0.08             # forward, past Mio, up the hall (2026-12-29: 第4章, the tape, 第5・6章 and the prologue: one place. Before: [4.58, 3.84], -3.03, which 第4章 no longer reached)
# where her head lies on the boards, from the bones themselves (the pool under it)
static func head_top(sk: Skeleton3D) -> Vector3:
	var h: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("head")).origin
	var n: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("neck_01")).origin
	return h + (h - n).normalized() * 0.09
# 2026-12-21（ユーザー、試作338「序章の夏希は…かたちとかが変」「人間がその場に倒れているように見せたい」）: on her side with
# the knees drawn up, from Mio's place at the head end she was the hump of a shoulder with nothing beyond it. The user's
# photographs (docs/参考写真/うつ伏せに倒れた人_毛布あり_なし_6枚_2026-12-21.png): flat on her face, the arms out to both
# sides and bent at the elbow, the hands on the boards by her head, the legs out straight and a little apart, the soles up.
# The hall is 1 m wide here: the arms are drawn in to fit (the hands not past the hall's sides), and she lies in its middle
const LIE_ROLL := 0.0             # from face down (0) toward her right side (π/2)
const LIE_SPINE := {"spine_01": [0.0, 0.0, 0.0], "spine_02": [0.0, 0.0, 0.0], "spine_03": [0.0, 0.0, 0.0], "neck_01": [0.12, 0.35, 0.0], "head": [0.25, 0.45, 0.0]}   # (her face down on the boards and a little to one side: it looked up the hall)
# [bone, the bone at its far end, where that end lies from it] in her own frame as if she stood: x her left (lying: up),
# y toward her head, z before her (lying: down)
const LIE_LIMBS := [
	# 2027-01-02（最新の本体のレビュー「倒れた夏希の腕：ひじが角ばって折れ、首の脇から出た棒に見える」）: the upper arms went out past her ears, which the short arms she had hid;
	# at a person's length (natarm.gd) they were two bars from her neck with a square corner. As in the photographs: the elbows out and down beside her ribs, the hands by her shoulders, no two alike
	["upperarm_r", "lowerarm_r", Vector3(-0.60, -0.60, 0.20)], ["lowerarm_r", "hand_r", Vector3(-0.08, 1.0, 0.20)],
	["upperarm_l", "lowerarm_l", Vector3(0.68, -0.40, 0.20)], ["lowerarm_l", "hand_l", Vector3(0.15, 0.98, 0.20)],
	["thigh_r", "calf_r", Vector3(-0.07, -1.0, 0.0)], ["calf_r", "foot_r", Vector3(-0.02, -1.0, -0.06)],             # out straight, a little apart
	["thigh_l", "calf_l", Vector3(0.07, -1.0, 0.0)], ["calf_l", "foot_l", Vector3(0.02, -1.0, -0.06)],
	["foot_r", "ball_r", Vector3(-0.05, -0.85, 0.52)], ["foot_l", "ball_l", Vector3(0.05, -0.85, 0.52)]]                 # the soles up, the toes to the boards
const LIE_TRUNK := {"pelvis": 0.11, "spine_01": 0.10, "spine_02": 0.10, "spine_03": 0.11, "thigh_r": 0.10, "upperarm_r": 0.06}   # what her trunk rests on, lying so: the joint's depth in the flesh
# what of her is brought down to rest on the boards once she is laid: [the joint that turns, what comes down]
const LIE_REST := [["thigh_r", "calf_r"], ["thigh_l", "calf_l"], ["calf_l", "foot_l"], ["calf_r", "foot_r"], ["upperarm_r", "lowerarm_r"], ["lowerarm_r", "hand_r"],
	["upperarm_l", "lowerarm_l"], ["lowerarm_l", "hand_l"]]
static func lie(sk: Skeleton3D, rig: Node3D, at: Vector3, yaw: float):
	lie_as(sk, rig, at, yaw, LIE_ROLL, LIE_SPINE, LIE_LIMBS, LIE_TRUNK, LIE_REST)

# the same laying-down for another body and pose (ch3.gd: Makoto asleep in her bed, on her side, on the mattress)
static func lie_as(sk: Skeleton3D, rig: Node3D, at: Vector3, yaw: float, roll: float, spine: Dictionary, limbs_to: Array, trunk: Dictionary, rest: Array):
	for i in sk.get_bone_count():
		var r := sk.get_bone_rest(i)
		sk.set_bone_pose_position(i, r.origin); sk.set_bone_pose_rotation(i, r.basis.get_rotation_quaternion())
	for nm in spine:
		var bi := sk.find_bone(nm)
		if bi < 0: continue
		var e: Array = spine[nm]
		var par := sk.get_bone_parent(bi)
		var pg: Basis = sk.get_bone_global_rest(par).basis.orthonormalized() if par >= 0 else Basis()
		var r := Basis(Vector3.UP, e[1]) * Basis(Vector3.BACK, e[2]) * Basis(Vector3.RIGHT, e[0])
		sk.set_bone_pose_rotation(bi, (pg.inverse() * r * pg).get_rotation_quaternion() * sk.get_bone_rest(bi).basis.get_rotation_quaternion())
	for l in limbs_to:
		var bi := sk.find_bone(l[0]); var ci := sk.find_bone(l[1])
		if bi < 0 or ci < 0: continue
		if sk.has_method("force_update_all_bone_transforms"): sk.force_update_all_bone_transforms()
		var g := sk.get_bone_global_pose(bi)
		var cur := (sk.get_bone_global_pose(ci).origin - g.origin).normalized()
		sk.set_bone_global_pose(bi, Transform3D(Basis(Quaternion(cur, (l[2] as Vector3).normalized())) * g.basis, g.origin))
	var rb := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, roll) * Basis(Vector3.RIGHT, PI / 2.0)
	rig.global_transform = Transform3D(rb, Vector3.ZERO)
	if sk.has_method("force_update_all_bone_transforms"): sk.force_update_all_bone_transforms()
	var pel: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("pelvis")).origin
	rig.global_position = Vector3(at.x - pel.x, at.y, at.z - pel.z)
	# her trunk on the boards first (hip and shoulder), then each limb let down, or lifted, to rest on them
	rig.global_position.y += floor_rest(sk, at.y, trunk)
	# hip and shoulder both down: the trunk tips, about whichever touches, until the other does
	var hi := sk.find_bone("thigh_r"); var si := sk.find_bone("upperarm_r")
	for it in 3:
		if sk.has_method("force_update_all_bone_transforms"): sk.force_update_all_bone_transforms()
		var h_w: Vector3 = sk.global_transform * sk.get_bone_global_pose(hi).origin
		var s_w: Vector3 = sk.global_transform * sk.get_bone_global_pose(si).origin
		var eh: float = h_w.y - at.y - float(trunk["thigh_r"]); var es: float = s_w.y - at.y - float(trunk["upperarm_r"])
		if absf(eh - es) < 0.004: break
		var piv := s_w if es < eh else h_w; var far := h_w if es < eh else s_w
		var arm := far - piv
		var ang := clampf(asin(clampf(absf(eh - es) / maxf(arm.length(), 0.1), 0.0, 1.0)), 0.0, 0.3)
		var axis := arm.cross(Vector3.DOWN).normalized()
		var tr := Transform3D(Basis(axis, ang), piv - Basis(axis, ang) * piv)
		rig.global_transform = tr * rig.global_transform
		if sk.has_method("force_update_all_bone_transforms"): sk.force_update_all_bone_transforms()
		rig.global_position.y += floor_rest(sk, at.y, trunk)
	for l in rest: end_to_floor(sk, l[0], l[1], at.y)
	head_to_floor(sk, at.y)
	if sk.has_method("force_update_all_bone_transforms"): sk.force_update_all_bone_transforms()
	var limbs := {}
	for nm in FLESH: if not trunk.has(nm) and not nm in ["thigh_l", "upperarm_l"]: limbs[nm] = FLESH[nm]
	rig.global_position.y += maxf(floor_rest(sk, at.y, limbs), 0.0)
	if sk.has_method("force_update_all_bone_transforms"): sk.force_update_all_bone_transforms()
	if "--lieprobe" in OS.get_cmdline_user_args():   # where she lies, part by part (plan metres), to route others around her
		for bn in ["head", "pelvis", "hand_l", "hand_r", "lowerarm_l", "lowerarm_r", "foot_l", "foot_r"]:
			var bp: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone(bn)).origin
			print("LIEPROBE %s plan(%.2f, %.2f)" % [bn, bp.x + 4.8, bp.z + 6.3])

# a limb's end brought to rest on the boards: its joint turns, in the upright plane the limb lies in, until the end is
# its flesh's depth above them
static func end_to_floor(sk: Skeleton3D, joint: String, end: String, fy: float, most := 0.9):
	var jb := sk.find_bone(joint); var eb := sk.find_bone(end)
	if jb < 0 or eb < 0: return
	var want := fy + float(FLESH.get(end, 0.04)) + 0.004
	var total := 0.0
	for it in 12:
		if sk.has_method("force_update_all_bone_transforms"): sk.force_update_all_bone_transforms()
		var j_w: Vector3 = sk.global_transform * sk.get_bone_global_pose(jb).origin
		var e_w: Vector3 = sk.global_transform * sk.get_bone_global_pose(eb).origin
		var err := e_w.y - want
		if absf(err) < 0.006: break
		var arm := e_w - j_w
		var ax_w := arm.cross(Vector3.DOWN if err > 0.0 else Vector3.UP)
		if ax_w.length() < 0.001: break
		var ang := clampf(asin(clampf(absf(err) / maxf(arm.length(), 0.05), 0.0, 1.0)) * 0.8, 0.0, 0.3)
		if total + ang > most: ang = most - total
		if ang <= 0.0: break
		total += ang
		var ax_s := (sk.global_basis.inverse() * ax_w).normalized()
		var p: Transform3D = sk.get_bone_global_pose(jb)
		sk.set_bone_global_pose(jb, Transform3D(Basis(ax_s, ang) * p.basis, p.origin))

# how far the body must go up (+) or come down (−) for the lowest of it to rest on the boards at fy
static func floor_rest(sk: Skeleton3D, fy: float, flesh: Dictionary = FLESH) -> float:
	var low := 1e9
	for nm in flesh:
		var bi := sk.find_bone(nm)
		if bi < 0: continue
		var y: float = (sk.global_transform * sk.get_bone_global_pose(bi).origin).y
		low = minf(low, y - fy - float(flesh[nm]))
	return -low if low < 1e8 else 0.0

# Her left hand, held to the wound all the way in: in the dark of the hall it is the first thing that says she is hurt.
# Over the walk's clip, as a modifier (the clip's own arm comes back when w is 0).
class Hold extends SkeletonModifier3D:
	var w := 1.0
	var last := {}           # bone -> the rotation it was given this frame
	# 2027-01-01（夏希の腕）: the wrist was held at the top of her head, the palm on nothing: a salute. Measured from the head's own joint: the palm
	# lies on her temple, over the wound, and the wrist is where the hand's length leaves it
	const PALM := Vector3(0.089, 0.018, -0.035)
	const LONG := 0.062          # wrist to the middle of the palm
	const POLE := Vector3(0.45, -1.0, 0.30)        # where the elbow hangs: low, and out before her side. Straight before her ribs the shoulder stood over it as a puffed sleeve (2027-01-02); out at her shoulder's height the sleeve took half her face (360 #19)
	const FINGERS := Vector3(-0.22, 0.85, -0.42)    # (2026-12-22) the hand lies along the side of her head, not on up past it as the forearm points (in the tape, from behind, she waved)
	func _process_modification():
		var sk := get_skeleton()
		if sk == null or w <= 0.001: return
		var ua := sk.find_bone("upperarm_l"); var la := sk.find_bone("lowerarm_l"); var ha := sk.find_bone("hand_l"); var hd := sk.find_bone("head")
		if ua < 0 or la < 0 or ha < 0 or hd < 0: return
		# 2027-01-02（人物の体の一覧 12・30「首が 62〜67°傾いている」）: the walk's clip lets her head hang over her shoulder further than a neck goes. Past 20
		# degrees from her chest only a third of the rest of it is kept, before the hand is laid on it
		var cb := sk.find_bone("spine_03"); var nk := sk.find_bone("neck_01")
		var tc: Vector3 = (sk.get_bone_global_pose(cb).basis.orthonormalized() * sk.get_bone_global_rest(cb).basis.orthonormalized().inverse()) * Vector3.UP
		var th: Vector3 = (sk.get_bone_global_pose(hd).basis.orthonormalized() * sk.get_bone_global_rest(hd).basis.orthonormalized().inverse()) * Vector3.UP
		var hang := rad_to_deg(tc.angle_to(th))
		if hang > 20.0:
			var less := (1.0 - (20.0 + (hang - 20.0) * 0.35) / hang) * w
			for b in [nk, hd]: sk.set_bone_pose_rotation(b, sk.get_bone_pose_rotation(b).slerp(sk.get_bone_rest(b).basis.get_rotation_quaternion(), less))
		var hr := sk.get_bone_global_rest(hd); var t: Vector3 = (sk.get_bone_global_pose(hd) * hr.affine_inverse()) * (hr.origin + PALM - FINGERS.normalized() * LONG)
		var sp := sk.get_bone_global_pose(ua).origin
		var l1 := sp.distance_to(sk.get_bone_global_pose(la).origin); var l2 := sk.get_bone_global_pose(la).origin.distance_to(sk.get_bone_global_pose(ha).origin)
		var n := t - sp; var d := minf(n.length(), l1 + l2 - 0.005); n = n.normalized()
		var a := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
		var pole := (POLE - n * POLE.dot(n)).normalized()
		var elbow := sp + n * a + pole * sqrt(maxf(l1 * l1 - a * a, 0.0))
		var g1 := sk.get_bone_global_pose(ua)
		var q1 := Quaternion((sk.get_bone_global_pose(la).origin - sp).normalized(), (elbow - sp).normalized())
		sk.set_bone_global_pose(ua, Transform3D(Basis(Quaternion().slerp(q1, w)) * g1.basis, g1.origin))
		var g2 := sk.get_bone_global_pose(la)
		var q2 := Quaternion((sk.get_bone_global_pose(ha).origin - g2.origin).normalized(), (sp + n * d - g2.origin).normalized())
		sk.set_bone_global_pose(la, Transform3D(Basis(Quaternion().slerp(q2, w)) * g2.basis, g2.origin))
		var mf := sk.find_bone("middle_01_l"); var ix := sk.find_bone("index_01_l"); var pk := sk.find_bone("pinky_01_l")
		if mf >= 0 and ix >= 0 and pk >= 0:
			var hb: Basis = sk.get_bone_global_pose(hd).basis.orthonormalized() * sk.get_bone_global_rest(hd).basis.orthonormalized().inverse()
			var g3 := sk.get_bone_global_pose(ha)
			var fd := (sk.get_bone_global_pose(mf).origin - g3.origin).normalized()
			var want := (hb * FINGERS).normalized()
			var q3 := Quaternion(fd, want)
			# then the palm (fingers × (index − pinky), on the left hand) in against her head; half of that turn is the forearm's
			var pn := q3 * fd.cross(sk.get_bone_global_pose(ix).origin - sk.get_bone_global_pose(pk).origin)
			var mid: Vector3 = (sk.get_bone_global_pose(hd) * hr.affine_inverse()) * (hr.origin + Vector3(0.0, 0.02, -0.05))
			var inw := mid - g3.origin
			pn = (pn - want * pn.dot(want)).normalized(); inw = (inw - want * inw.dot(want)).normalized()
			var tw := pn.signed_angle_to(inw, want)
			var q4 := Quaternion(want, tw)
			var fax := (g3.origin - sk.get_bone_global_pose(la).origin).normalized()
			var gl := sk.get_bone_global_pose(la)
			sk.set_bone_global_pose(la, Transform3D(Basis(fax, tw * 0.5 * w * signf(fax.dot(want))) * gl.basis, gl.origin))
			sk.set_bone_global_pose(ha, Transform3D(Basis(Quaternion().slerp(q4 * q3, w)) * g3.basis, g3.origin))
			if "--holddbg" in OS.get_cmdline_user_args() and Engine.get_process_frames() % 120 == 0:
				print("HOLD bend %.0f twist %.0f wrist %s mid %s" % [rad_to_deg(q3.get_angle()), rad_to_deg(pn.signed_angle_to(inw, want)), g3.origin, mid])
		last = {"upperarm_l": sk.get_bone_pose_rotation(ua), "lowerarm_l": sk.get_bone_pose_rotation(la)}
var hold: Hold

# 2026-12-20（ユーザー、試作333「ここの夏希の動き、もう少し自然に、でも不気味にしたい」）: once she has fallen against Mio and
# has her sleeve, she stood as the walk's clip had stopped her: bowed over from the hips, her head below her shoulders,
# for as long as the player waited. From the catch on, her back comes up out of the bow, slowly, and her face with it:
# she stands close and nearly upright, and what the blows find is a person standing.
class Unbow extends SkeletonModifier3D:
	var w := 0.0
	var last := {}
	const PARTS := [["spine_01", 0.13], ["spine_02", 0.15], ["spine_03", 0.17], ["neck_01", 0.07]]
	func _process_modification():
		var sk := get_skeleton()
		if sk == null or w <= 0.001: return
		for p in PARTS:
			var b := sk.find_bone(p[0])
			if b < 0: continue
			var g := sk.get_bone_global_pose(b)
			sk.set_bone_global_pose(b, Transform3D(Basis(Vector3.RIGHT, -float(p[1]) * w) * g.basis, g.origin))
			last[p[0]] = sk.get_bone_pose_rotation(b)
var unbow: Unbow
var caught := false      # she has had Mio's sleeve

# The blows are not in her walk's clips. From the pose she had when the blow landed, each bone is turned about her own
# axes (x her left: + bows forward; y up: + turns to her left; z forward: + leans to her right), carried by its parent.
var arm_anim := {}; var arm_held := {}
var pose0 := {}          # bone -> [its rotation, its parent's rotation in the skeleton's frame], as the blow found her
var reel_pose := {}      # what the first blow had made of her when the second landed
var last_pose := {}
func _capture():
	pose0 = {}
	for i in nsk.get_bone_count():
		var par := nsk.get_bone_parent(i)
		pose0[nsk.get_bone_name(i)] = [nsk.get_bone_pose_rotation(i), nsk.get_bone_global_pose(par).basis.orthonormalized() if par >= 0 else Basis()]
	if looks.has("natsuki"): (looks.natsuki as Look).w = 0.0; (looks.natsuki as Look).want = 0.0
	arm_anim = {}
	for nm in hold.last:   # her hand stays where it was, on the wound: from here the arm is carried by the blow's pose
		arm_anim[nm] = pose0[nm][0]; pose0[nm][0] = hold.last[nm]
	arm_held = hold.last.duplicate()
	hold.w = 0.0
	for nm in unbow.last: pose0[nm][0] = unbow.last[nm]   # her back as she stood, not as the walk's clip bows it
	unbow.w = 0.0; unbow.last = {}

func _pose(d: Dictionary, under := {}, uw := 1.0):
	last_pose = d
	for nm in pose0:
		var e: Array = [0.0, 0.0, 0.0]
		if d.has(nm): e = d[nm]
		if under.has(nm): e = [e[0] + under[nm][0] * uw, e[1] + under[nm][1] * uw, e[2] + under[nm][2] * uw]
		elif not d.has(nm): continue
		var bi := nsk.find_bone(nm)
		var pg: Basis = pose0[nm][1]
		var r := Basis(Vector3.UP, e[1]) * Basis(Vector3.BACK, e[2]) * Basis(Vector3.RIGHT, e[0])
		nsk.set_bone_pose_rotation(bi, (pg.inverse() * r * pg).get_rotation_quaternion() * (pose0[nm][0] as Quaternion))

var sway_t := 0.0
var settle_t := 0.0
func _feet_apart() -> float:
	if nsk == null: return 0.0
	var a := nsk.global_transform * nsk.get_bone_global_pose(nsk.find_bone("foot_l")).origin
	var b := nsk.global_transform * nsk.get_bone_global_pose(nsk.find_bone("foot_r")).origin
	var f := nrig.global_transform.basis.z; f.y = 0.0
	return absf((a - b).dot(f.normalized()))   # along the way only (a zombie's feet are wide apart sideways)

func _sway(dt: float):
	sway_t += dt
	var p := nrig.global_position; var y := nrig.global_rotation.y
	nrig.global_transform = Transform3D(Basis(Vector3.UP, y) * Basis(Vector3.FORWARD, 0.022 * sin(sway_t * 0.9)) * Basis(Vector3.RIGHT, 0.03 + 0.015 * sin(sway_t * 0.63 + 1.0)), p)

func _npoint(i: int) -> Vector3:
	var q: Array = _np()[mini(i, _np().size() - 1)]
	if i >= _np().size() - 1 and not tape:
		# a metre short of Mio, wherever she stands
		var m: Vector3 = player.global_position
		var p: Vector3 = nrig.global_position
		var d: Vector3 = m - p; d.y = 0.0
		var L: float = d.length()
		var to: Vector3 = p + d * (1.0 - 1.05 / L) if L > 1.05 else p
		to.y = 0.0 if to.z > gp(0, 1.45, 0).z else p.y
		return to
	return gp(q[0], q[1], q[2])

var low_at := Vector3.ZERO
var rising := false
func _rise(dt: float):
	if player.eye_height >= 1.52: return
	if not rising and ((player.global_position - low_at).length() > 0.2 or holding or grab_t >= 0.0): rising = true
	if rising: player.eye_height = minf(1.52, player.eye_height + dt * 0.4)   # about half a second to stand

func _mio_eye() -> Vector3:
	if tape: return gp(TAPE_MIO[0], TAPE_MIO[1], 1.5)
	return (player.get_node("Head/Camera") as Camera3D).global_position

# 2026-12-25（ユーザー、試作360 #20「叩いても反応しない」）: the skeleton's own pose, read here, is the clip's, before the modifiers
# (upright.gd, Unbow) bring her trunk up: the head the blow was tried against hung at her waist while Mio aimed at the one
# on the screen. The joints as they are drawn come from attachments, which follow the last modifier
var drawn := {}          # bone -> BoneAttachment3D
func _drawn(bone: String) -> Vector3:
	if not drawn.has(bone):
		var ba := BoneAttachment3D.new(); ba.name = "drawn_" + bone; nsk.add_child(ba); ba.bone_name = bone; drawn[bone] = ba
		return nsk.global_transform * nsk.get_bone_global_pose(nsk.find_bone(bone)).origin
	return (drawn[bone] as Node3D).global_position

func _nhead() -> Vector3:
	var h0 := _drawn("head"); var n0 := _drawn("neck_01")
	return h0 + (h0 - n0).normalized() * 0.09   # her head's middle lies on along the neck

# ================================================================ the tripod in her hands
func _look_at_things():
	if holding or after_t >= 0.0 or quiet_t >= 0.0: return
	var cam: Camera3D = player.get_node("Head/Camera")
	var at := weapon.global_position + Vector3(0, 1.0, 0)
	var tt := at - cam.global_position   # 試作281: the height counts for less, a low thing takes a wider look (story.gd _aim_ok)
	var near: bool = Vector3(tt.x, tt.y * 0.45, tt.z).length() < 1.9 and (-cam.global_basis.z).angle_to(tt) < deg_to_rad(22.0 + (8.0 if tt.y < -0.8 else 0.0))
	note_lb.text = T("［Ｅ　三脚］") if near else ""
	# she stands before her and Mio has taken nothing up: where the tripod is, once
	if not told_tripod and nstate == "stand" and ni >= _np().size() and clock > 46.0:
		told_tripod = true
		var e: Dictionary = B("四.まだ")[0]; _say(e.who, e.text, true)

var tripod_col: StaticBody3D
const TAKE_DUR := 0.38
var legs_shut := false
# taken up, its legs fall in: as 第5章 and 第6章 have it on the floor (ch5.gd, 0.65; spread as it stands, 0.25, a leg would lie on Natsuki's hand)
func _legs_shut():
	if legs_shut: return
	legs_shut = true; var t0 := Time.get_ticks_usec()
	legs_in(weapon, 1.0 - 0.35 / (1.0 - _arg_f("--tpdin=", 0.25))); print("FPS legs shut in %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
var take_from := Transform3D()
var take_t := -1.0
func _take():
	holding = true
	if is_instance_valid(tripod_col): tripod_col.queue_free()
	note_lb.text = ""
	if weapon.get_parent() != player.get_node("Head/Camera"):
		weapon.get_parent().remove_child(weapon); player.get_node("Head/Camera").add_child(weapon)
	# 2026-12-29: it stands over the box from her now, an arm and a half away: it comes to her hands from there, not in one frame
	take_from = weapon.global_transform; take_t = 0.0
	_legs_shut()
	if "--d4hold" in OS.get_cmdline_user_args(): take_t = -1.0
	_held(0.0)
	for c in weapon.get_children():
		if c is MeshInstance3D: (c as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	print("STORY ch4 take t=%.1f" % clock)

# the tripod in the view: gripped low on its legs, the head and the camcorder up at the right; k 0 at rest .. 1 the blow
func _held(k: float):
	var grip := 0.42                                   # metres up from the feet, where her hands are
	var rest := Basis.from_euler(Vector3(deg_to_rad(-12.0), deg_to_rad(8.0), deg_to_rad(-16.0)))
	var up := Basis.from_euler(Vector3(deg_to_rad(28.0), deg_to_rad(4.0), deg_to_rad(-10.0)))     # drawn back over the shoulder
	var down := Basis.from_euler(Vector3(deg_to_rad(-78.0), deg_to_rad(14.0), deg_to_rad(6.0)))   # through to the floor
	var b := rest; var hand := Vector3(0.30, -0.52, -0.42)
	if k > 0.0 and k < 0.3:
		var q := k / 0.3; q = q * q * (3.0 - 2.0 * q)
		b = rest.slerp(up, q); hand = hand.lerp(Vector3(0.30, -0.36, -0.36), q)
	elif k >= 0.3 and k < 0.5:
		var q2 := (k - 0.3) / 0.2; q2 = q2 * q2
		b = up.slerp(down, q2); hand = Vector3(0.30, -0.36, -0.36).lerp(Vector3(0.12, -0.50, -0.50), q2)
	elif k >= 0.5:
		var q3 := (k - 0.5) / 0.5; q3 = q3 * q3 * (3.0 - 2.0 * q3)
		b = down.slerp(rest, q3); hand = Vector3(0.12, -0.50, -0.50).lerp(hand, q3)
	weapon.transform = Transform3D(b, hand) * Transform3D(Basis(), Vector3(0, -grip, 0))
	if take_t >= 0.0: weapon.global_transform = take_from.interpolate_with(weapon.global_transform, smoothstep(0.0, 1.0, take_t / TAKE_DUR))

func _aim() -> Dictionary:
	# what the middle of the view is on: {head: bool, body: bool, dist: float}
	var cam: Camera3D = player.get_node("Head/Camera")
	var o := cam.global_position; var d := -cam.global_basis.z
	var out := {"head": false, "body": false, "dist": 99.0}
	if nstate in ["out", "down"]: return out
	var h := _nhead()
	out.dist = (h - o).length()
	var tproj := (h - o).dot(d)
	if tproj > 0.0 and (o + d * tproj - h).length() < (HEAD_R2 if nstate == "reel" and not tape else HEAD_R): out.head = true
	# the body: a column from her feet to her neck
	var f := nrig.global_position
	for i in 8:
		var c := f + Vector3(0, 0.25 + i * 0.16, 0) + (h - Vector3(f.x, h.y, f.z)) * (float(i) / 7.0)
		var tp := (c - o).dot(d)
		if tp > 0.0 and (o + d * tp - c).length() < 0.19: out.body = true
	return out

# 2026-12-05（決定事項、レビュー7「照準に重さ」）: near her head the aim leans onto it a little, as if the hands knew the way
# (within 4.5°, in reach, while she holds the tripod and is not swinging; the closer, the stronger, never a snap)
const PULL_DEG := 4.5
# 2026-12-23（ユーザー「頭を打っても倒れない」）: the first blow puts her back a step (0.24 m) and her head over; from where Mio stands
# the second was then 10 cm short of her, and it never landed. After the first Mio goes in after her with the swing, and
# what comes down anywhere on her head or its near side is the second blow
const REACH2 := 2.9
const HEAD_R2 := 0.27
func _blow_reach() -> float: return REACH2 if nstate == "reel" else REACH
func _step_in(dt: float):
	if tape or nstate != "reel" or swing_t < 0.0 or swing_hit: return
	var d: Vector3 = _nhead() - player.global_position; d.y = 0.0
	var over := d.length() - 0.95
	if over > 0.0: player.global_position += d.normalized() * minf(over, dt * 1.9)
func _aim_pull(dt: float):
	if not holding or swing_t >= 0.0 or after_t >= 0.0 or nstate in ["out", "down"] or not player.look_enabled: return
	var cam: Camera3D = player.get_node("Head/Camera")
	var to := _nhead() - cam.global_position
	if to.length() > REACH + 0.8: return
	var ang := (-cam.global_basis.z).angle_to(to)
	if ang > deg_to_rad(PULL_DEG) or ang < 0.004: return
	var k := minf(1.0, dt * 3.2 * (1.0 - ang / deg_to_rad(PULL_DEG)))
	player.yaw = lerp_angle(player.yaw, atan2(-to.x, -to.z), k)
	player.pitch = lerpf(player.pitch, asin(clampf(to.normalized().y, -1.0, 1.0)), k)

# (レビュー7) the tripod is heavier than it looks: half a beat to heave it up before it comes down. The pose's first 0.14 is
# that heave, slow (0.24 s, easing in); the blow from there is as before. The whoosh goes with the coming down
const HEAVE := 0.24
func _swing_k(t: float) -> float:
	if t < HEAVE: return 0.14 * pow(t / HEAVE, 2.0)
	return 0.14 + (t - HEAVE) / 0.78 * 0.86

func _swing(dt: float):
	if take_t >= 0.0:
		take_t += dt
		if take_t >= TAKE_DUR or swing_t >= 0.0: take_t = -1.0
		_held(0.0)
	if has_meta("swingk") and holding: _held(float(get_meta("swingk"))); return
	if swing_t < 0.0: return
	var t0 := swing_t
	swing_t += dt
	if t0 < HEAVE and swing_t >= HEAVE: Sound.one(self, "swing", -6.0)   # 試作127: the tripod through the air (metal-pipe-swing)
	var k := _swing_k(swing_t)
	_step_in(dt)
	_held(clampf(k, 0.0, 1.0))
	if not swing_hit and k >= 0.44:
		swing_hit = true
		var a := _aim()
		var what := "miss"
		if a.dist <= _blow_reach() and (a.head or a.body): what = "head" if a.head else "body"
		if rec_swings.size() < 12 or what == "head":   # (her blows to the head are always kept: the second is the one that drops Natsuki)
			rec_swings.append([snappedf(clock, 0.05), what])
			set_flag("swing_0330", rec_swings.duplicate(true))
		if what != "miss": _blow(a.head)
	if k >= 1.0: swing_t = -1.0; _held(0.0)

func _blow(head: bool):
	hud.hit = 0.22; hud.hit_head = head
	Sound.one(self, "hit", -3.0 if head else -7.0, _nhead())   # 試作127: 照準の命中（候補 2026-11-13）
	print("STORY ch4 hit %s t=%.1f" % ["head" if head else "body", clock])
	if not head:
		if nstate in ["walk", "stand"]: _nv_blow(false)
		if nstate in ["walk", "stand"]:   # a blow to the body: she rocks, and comes on
			var p := nrig.global_position + (nrig.global_basis * Vector3(0, 0, -1)) * 0.08
			nrig.global_position = p
		return
	head_hits += 1
	_nv_blow(true)
	nap.pause(); nwalk = false
	if head_hits == 1: hit_base = Transform3D(Basis(Vector3.UP, nrig.global_rotation.y), nrig.global_position)
	nbase = hit_base
	if head_hits == 1:
		_capture()
		nstate = "reel"; reel_t = 0.0
	else:
		reel_pose = last_pose.duplicate(true)
		nbase = hit_base
		nstate = "down"; fall_t = 0.0; after_t = 0.0
		if not has_meta("silent_fall") and tape and not "--tapesndold" in OS.get_cmdline_user_args():
			# 試作339（02後）: in the tape, her fall as the small mic heard it (knees and boards in one sound), from the set
			get_tree().create_timer(FALL_KNEES).timeout.connect(func(): Sound.one(self, "tape_fall", -4.0))
		elif not has_meta("silent_fall"):
			get_tree().create_timer(FALL_KNEES).timeout.connect(func(): Sound.one(self, "body_fall", -13.0, nrig.global_position + Vector3(0, 0.1, 0)))   # her knees
			get_tree().create_timer(FALL_HIT).timeout.connect(func(): Sound.one(self, "body_fall", -2.0, lie_xf.origin + Vector3(0, 0.2, 0)))   # 試作127: onto the boards
		_clear_page(); cur = {}

func _hud_tick(dt: float):
	var want: bool = holding and nstate in ["walk", "stand", "reel"]
	if want != hud_on:
		hud_on = want
		print("STORY ch4 hud %s t=%.1f" % ["on" if want else "off", clock])
	hud.a = 1.0 if hud_on else 0.0         # no fade: it is there, then it is not
	hud.hit = maxf(0.0, hud.hit - dt)
	var a := _aim()
	hud.on_head = hud_on and a.head and a.dist <= _blow_reach()
	hud.queue_redraw()

# ================================================================ after
func _after(dt: float):
	if after_t < 0.0: return
	after_t += dt
	# 2026-11-13 夜（カメラは2台）: she says nothing and films nothing. The HUD is gone; silence, then black, then the tape (第11章)
	# 試作127（ユーザー「何をしたらいいのかわからなかった。何もしなくてよかったのね。カードの表示まで時間がかかりすぎ」）:
	# 6 s of nothing to do, then 4 s to black. Now 2.5 s (she has come to rest), then 2 s to black
	# 2026-12-20: the fall is longer now and what comes after it is part of it (FALL_END 4.3 s): the black half a second on
	if after_t > FALL_END + 0.5 and rec_t < 0.0:
		rec_t = 0.0
		# 試作127（ユーザー「倒れ込む場所、倒れた場所と揃える」）: 第5章 lays her where she came to rest here, as she lies
		var rot := {}
		for i in nsk.get_bone_count(): rot[nsk.get_bone_name(i)] = nsk.get_bone_pose_rotation(i)
		LAST_FALL = {"xf": nrig.global_transform, "rot": rot, "mio": player.global_position, "at": fall_lie.at, "yaw": fall_lie.yaw}
		# and on the night's record, so that a game taken up again at 第5章・第6章 finds her where she fell (title.gd keeps the flags)
		if not tape: set_flag("fall_0330", [fall_lie.at.x, fall_lie.at.z, fall_lie.yaw, player.global_position.x, player.global_position.z])
		print("FALLEND head=%s rig=%s mio=%s" % [_nhead(), nrig.global_position, player.global_position])
	if rec_t >= 0.0:
		rec_t += dt
		black.color.a = clampf(rec_t / 1.6, 0.0, 1.0)
		if rec_t > 2.2 and not left:      # the recording has gone to black: months later, the tape (第11章)
			left = true
			if demo4: print("DEMO ch4 t=%.1f fails=%d" % [clock, DEMO_FAILS])
			if main.play == "ch4": main.to_chapter("ch5" if ResourceLoader.exists("res://scripts/ch5.gd") else "ch11")   # ステップ F: 第4章の終わり → 第5章 → 第11章
			elif demo4 and "--demoquit" in OS.get_cmdline_user_args(): print("DEMO DONE ch4 t=%.1f" % clock); get_tree().quit()

# ブラッシュアップ案 2026-11-13: she was never struck. The night goes black for a moment, and the testimony goes on flat,
# as if she had been: whatever the player did, Mio says this. Then the tape (第11章), which shows what happened.
func _quiet(dt: float):
	if after_t >= 0.0: return
	if quiet_t < 0.0:
		if clock < QUIET_AT or swing_t >= 0.0 or nstate in ["reel", "down"]: return
		quiet_t = 0.0
		player.move_enabled = false; player.look_enabled = false
		note_lb.text = ""; hud.visible = false
		_clear_page(); cur = {}
		black_layer.layer = 12              # under her words (story.gd: layer 13)
		print("STORY ch4 quiet t=%.1f" % clock)
		return
	quiet_t += dt
	black.color.a = clampf(quiet_t / 0.5, 0.0, 1.0)
	if quiet_t >= 1.5 and not cur.has("text"):
		var e: Dictionary = B("四.殴らなかった")[0]; _say(e.who, e.text, true)
	var said: float = 1.5 + float(String(cur.get("text", "")).length()) / 20.0
	if quiet_t > said + 3.0 and not left:
		left = true
		if demo4: print("DEMO ch4 quiet t=%.1f fails=%d" % [clock, DEMO_FAILS])
		if main.play == "ch4": main.to_chapter("ch5" if ResourceLoader.exists("res://scripts/ch5.gd") else "ch11")
		elif demo4 and "--demoquit" in OS.get_cmdline_user_args(): print("DEMO DONE ch4 t=%.1f" % clock); get_tree().quit()

func _unhandled_input(e):
	if tape or (card4 and card4.visible) or quiet_t >= 0.0: return
	var key_e: bool = e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_E
	var click: bool = e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if not holding and after_t < 0.0:
		if (key_e or click) and note_lb.text != "": _take()
		return
	if after_t >= 0.0:
		return
	if click and swing_t < 0.0:
		swing_t = 0.0; swing_hit = false

# check stills: the night at t seconds, the lines before it on the page
func _jump(t: float):
	card_t = 0.0
	if card4: card4.visible = false
	nv_off = true
	while li < LINES.size() and float(LINES[li][0]) <= t:
		clock = float(LINES[li][0]); _event(LINES[li]); li += 1
		if cur.has("text"): typed = String(cur.text).length(); _type(cur_lb, String(cur.text), int(typed))
	nv_off = false
	if door_t >= 0.0: door_t = 10.0
	# she is where the hour has her
	if nstate != "out":
		var j := 0
		for i in range(_np().size() - 1):
			if t > float(_np()[i][3]) + 3.0: j = i + 1
		ni = j + 1
		var at := gp(_np()[j][0], _np()[j][1], _np()[j][2])
		var m := _mio_eye() - at
		nrig.global_transform = Transform3D(Basis(Vector3.UP, atan2(m.x, m.z) if j >= 2 else 0.0), at)
		_drops_upto(j)
		nap.play("walk/walk"); nap.seek(0.3, true); nap.pause()
		nstate = "stand"
		print("JUMP j=%d at=%s rig=%s player=%s" % [j, at, nrig.global_position, player.global_position])
	clock = t
	if "--d4aim" in OS.get_cmdline_user_args(): aim_n = 4
	for a in OS.get_cmdline_user_args():       # check stills: her, this long after the first blow / the second (two frames on, when her hand is up)
		if a.begins_with("--d4reel="): set_meta("reel_at", float(a.substr(9))); still_n = 3
		if a.begins_with("--d4fall="): set_meta("fall_at", float(a.substr(9))); still_n = 3

# the unattended run: take the tripod up when she is in, wait as the canonical night does, two blows to the head
func _demo4(dt: float):
	var cam: Camera3D = player.get_node("Head/Camera")
	var turn = func(to: Vector3, rate: float):
		var d: Vector3 = to - cam.global_position
		var k := 1.0 - exp(-dt * rate)
		player.yaw = lerp_angle(player.yaw, atan2(-d.x, -d.z), k)
		player.pitch = lerp(player.pitch, asin(clampf(d.normalized().y, -1.0, 1.0)), k)
	match demo_step:
		0:
			if clock > GRAB_AT + 1.4 and not has_meta("quiet"): demo_step = 1   # after she has caught Mio's sleeve and Mio's hand has hit the tripod
		1:
			turn.call(weapon.global_position + Vector3(0, 1.0, 0), 3.0)
			if note_lb.text != "": _take(); demo_step = 2
			elif clock > GRAB_AT + 5.0: print("DEMO FAIL ch4: cannot take the tripod t=%.1f" % clock); DEMO_FAILS += 1; demo_step = 9
		2:
			if nstate != "out": turn.call(_nhead(), 2.5)
			if clock >= STRIKES[0] and swing_t < 0.0: swing_t = 0.0; swing_hit = false; demo_step = 3
		3:
			turn.call(_nhead(), 6.0)
			if clock >= STRIKES[1] and swing_t < 0.0: swing_t = 0.0; swing_hit = false; demo_step = 4
		4:
			if nstate != "down" and swing_t < 0.0:
				turn.call(_nhead(), 6.0)
				if clock > STRIKES[1] + 6.0: print("DEMO FAIL ch4: she is not down t=%.1f" % clock); DEMO_FAILS += 1; demo_step = 9
				elif (-cam.global_basis.z).angle_to(_nhead() - cam.global_position) < 0.03: swing_t = 0.0; swing_hit = false
			if nstate == "down": turn.call(_nhead().lerp(nrig.global_position, 0.4), 1.6)      # and she looks at what is at her feet
			if rec_t >= 0.0: demo_step = 5

# ================================================================ the motive (決定事項 2026-11-14 朝、ユーザー「自然に殴る動機を与えたい」)
# Her foot gives; she falls against Mio and her right hand catches Mio's left sleeve. Mio is pulled, staggers, and her
# free hand, thrown out to stop herself, comes down on the tripod by the newel: it rocks. That is where the tripod comes
# into her head. The same seconds in 第4章 and on the tape (第11章); taking it and swinging it stay the player's.
var grab_t := -1.0
var grab_p0 := Vector3.ZERO
var grab_to := Vector3.ZERO
var grab_yaw := 0.0
var reach: Reach
var mio_g := {}                 # 第4章: Mio's side of it {t, pull, to, hit, yaw0, pitch0}
var wob_t := -1.0
var wob_side := false                            # rocked across the small camera's picture (off the wall and back), not along it
var heard_door := false                          # the tape: Mio has started at the back door's sound
const HEARD_AT := 1.9                            # seconds after it begins to open

func _mio_feet() -> Vector3:
	return gp(TAPE_MIO[0], TAPE_MIO[1], 0.0) if tape else player.global_position

func _grab_start():
	grab_t = 0.0; nstate = "grab"; caught = true
	if nwalk: nwalk = false
	nap.pause()
	var p := nrig.global_position; var m := _mio_feet()
	var d := m - p; d.y = 0.0
	var L := maxf(d.length(), 0.01); d /= L
	# a lurch, not a walk: a third of a metre at most (on the tape she stays in the frame; only her arm goes out of it, to Mio)
	grab_p0 = p; grab_to = p + d * clampf(L - (_arg_f("--h4far=", 0.84) if not tape and not ("--r4old" in OS.get_cmdline_user_args()) else 0.62), -0.12 if not tape else 0.0, 0.22 if tape else 0.35); grab_to.y = p.y
	grab_yaw = atan2(d.x, d.z)
	if reach == null: reach = Reach.new(); nsk.add_child(reach)
	reach.w = 0.0
	print("STORY ch4 grab t=%.1f dist=%.2f" % [clock, L])
	if tape: return
	# Mio: where the stumble takes her. Toward the tripod if it is near enough to be what her hand finds, else a step back
	var tp: Vector3 = weapon.global_position; tp.y = player.global_position.y
	var mp: Vector3 = player.global_position
	mio_g = {"t": 0.0, "pull": d * -1.0, "hit": false, "yaw0": player.yaw, "pitch0": player.pitch}
	if not holding and weapon.get_parent() == main and (tp - mp).length() < 1.7:
		var v: Vector3 = tp - mp; var vl: float = v.length()
		mio_g["to"] = v / maxf(vl, 0.01) * clampf(vl - 0.55, 0.0, 0.24)   # up against the box; her hand goes over it, to the tripod
		mio_g["tripod"] = true
	else:
		mio_g["to"] = d * 0.22; mio_g["tripod"] = false

# 2026-12-27（採点 90点2回目「つかみかかる夏希の頭が、黒い塊に見える」）: she took the sleeve with her head hung, and Mio looks
# down on her: only the crown of black hair was in the picture. As she has hold of it her face comes up toward Mio, and the
# light of the living room, from her side, catches one half of it and the shoulder under it (--grabold: as it was)
class Lift extends SkeletonModifier3D:
	var w := 0.0
	const PARTS := [["neck_01", 0.42], ["head", 0.78]]
	func _process_modification():
		var sk := get_skeleton()
		if sk == null or w <= 0.001: return
		for p in PARTS:
			var b := sk.find_bone(p[0])
			if b < 0: continue
			var g := sk.get_bone_global_pose(b)
			sk.set_bone_global_pose(b, Transform3D(Basis(Vector3.RIGHT, -float(p[1]) * w) * g.basis, g.origin))
var lift: Lift
var grab_lamp: OmniLight3D
const GRAB_LAYER := 1 << 15
func _grab_face(g: float):
	if "--grabold" in OS.get_cmdline_user_args(): return
	if not ("--r4old" in OS.get_cmdline_user_args()): _grab_hand(g); return
	var up := smoothstep(0.35, 0.75, g) * (1.0 - smoothstep(1.7, 2.3, g))
	lift.w = up
	if grab_lamp == null:
		for gi in nat.find_children("*", "GeometryInstance3D", true, false): (gi as GeometryInstance3D).layers |= GRAB_LAYER
		grab_lamp = OmniLight3D.new(); grab_lamp.light_color = Color(1.0, 0.82, 0.62); grab_lamp.omni_range = 1.5; grab_lamp.omni_attenuation = 1.0
		grab_lamp.light_specular = 0.0; grab_lamp.light_volumetric_fog_energy = 0.0; grab_lamp.shadow_enabled = false
		grab_lamp.light_cull_mask = GRAB_LAYER; grab_lamp.set_meta("own_shadow", true); main.add_child(grab_lamp)
	grab_lamp.light_energy = _arg_f("--grablit=", 0.45) * up; grab_lamp.visible = up > 0.001
	var rt := Basis(Vector3.UP, grab_yaw) * Vector3(1, 0, 0)   # her left (the living room's side is Mio's: set on a still)
	grab_lamp.global_position = _nhead() + rt * _arg_f("--grabside=", -0.62) + Vector3(0, 0.12, 0) + Basis(Vector3.UP, grab_yaw) * Vector3(0, 0, 0.42)

# 4回目の手1「体を手で見せる」: she does not see who it is. Light behind her, her edge only; what is lit is one hand on Mio's own sleeve,
# and what lies on the floor under it, the shadow of the two of them
var tape_arm: Node = null
var hw4; var hand4: SpotLight3D; var rim4: Array = []; var rh4
var dark4: ShaderMaterial
# against the light behind her she is black but for her edge, and for what is round the hand
const DARK4 := """shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, depth_draw_never;
uniform vec3 hand; uniform float k = 0.0; uniform float rim = 0.12; uniform vec3 elbow; varying vec3 wp;
float seg(vec3 p) { vec3 a = elbow - hand; return distance(p, hand + a * clamp(dot(p - hand, a) / max(dot(a, a), 0.0001), -0.4, 1.0)); }   // her hand and her forearm
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() { float r = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0); ALBEDO = mix(vec3(0.004), vec3(0.62, 0.50, 0.38) * rim, smoothstep(0.35, 0.8, r)); ALPHA = k * smoothstep(0.075, 0.15, seg(wp)); }
"""
func _grip4() -> Dictionary:   # Mio's left forearm, half raised before her, across; and the place on it that is taken hold of
	var e := _mio_eye(); var f: Vector3 = nrig.global_position - e; f.y = 0.0; f = f.normalized(); var l := Vector3.UP.cross(f).normalized()
	# 2026-12-28（採点 版380「上げた腕が太い筒に見える」）: Mio's arm was up at the height of Natsuki's face, and Natsuki's went straight up to it.
	# It is held low before her, and the hand comes to it across, from below her chin
	# 2026-12-27（採点 90点4回目「誰の腕か読めない」。3人とも）: held out along the way she looks, taken hold of from in front, the hand hid its own arm:
	# a hand on a black lump. Now Mio's forearm goes up and away to the right, and Natsuki's comes to it across the picture from the left
	var w := e + Vector3.DOWN * _arg_f("--h4wd=", 0.56) - l * _arg_f("--h4wr=", 0.02) + f * _arg_f("--h4wf=", 0.44); var el := e + Vector3.DOWN * _arg_f("--h4ed=", 0.66) + l * 0.04 + f * 0.21
	return {"f": f, "l": l, "w": w, "e": el, "g": w.lerp(el, 0.40)}
# her own arm for the grab, made under the chapter's card: made in the frame Natsuki took hold of her, it held the picture for half a second (12-29)
var hw_pre: Node
func _grab_ready():
	hw_pre = load("res://scripts/handwork.gd").new(); add_child(hw_pre); hw_pre.setup(self); hw_pre.arms["l"] = hw_pre._mk_arm("l")
func _grab_hand(g: float):
	var up := smoothstep(0.30, 0.6, g) * (1.0 - smoothstep(1.9, 2.3, g))
	lift.w = 0.0; reach.w = 0.0
	var f := Basis(Vector3.UP, grab_yaw) * Vector3(0, 0, 1)       # the way she faces, to Mio
	var rt := Basis(Vector3.UP, grab_yaw) * Vector3(1, 0, 0)
	if hw4 == null:
		dark4 = ShaderMaterial.new(); var ds := Shader.new(); ds.code = DARK4; dark4.shader = ds
		for gi in nat.find_children("*", "GeometryInstance3D", true, false): (gi as GeometryInstance3D).material_overlay = dark4
		for gi in nat.find_children("*", "GeometryInstance3D", true, false): (gi as GeometryInstance3D).layers |= GRAB_LAYER
		if hw_pre == null: _grab_ready()
		hw4 = hw_pre; hw4.cc = player.get_node("Head/Camera"); hw4.nn = -f
		(hw4.arms.l.sm as ShaderMaterial).set_shader_parameter("skin", _arg_f("--h4mio=", 0.24))   # Mio's own hand down, below Natsuki's（採点「照らすのは夏希の手と澪の袖だけに」. An overlay over this hand came out in stripes: its shader moves the points）
		hand4 = SpotLight3D.new(); hand4.light_color = Color(1.0, 0.86, 0.68); hand4.spot_range = 2.6; hand4.spot_angle = _arg_f("--h4ang=", 17.0); hand4.spot_angle_attenuation = 0.5; hand4.spot_attenuation = 0.6
		hand4.shadow_enabled = false; hand4.light_cull_mask = GRAB_LAYER; hand4.light_volumetric_fog_energy = 0.0; hand4.set_meta("own_shadow", true); main.add_child(hand4)
		for i in 2:
			var l := OmniLight3D.new(); l.light_color = Color(1.0, 0.82, 0.62); l.omni_range = 1.3; l.light_specular = 0.2; l.shadow_enabled = false; l.light_cull_mask = GRAB_LAYER; l.light_volumetric_fog_energy = 0.0
			l.set_meta("own_shadow", true); main.add_child(l); rim4.append(l)
		rh4 = load("res://scripts/reach.gd").new(); rh4.side = "r"; rh4.palm_up = true; rh4.palm_dir = Vector3.DOWN; nsk.add_child(rh4)
		if nsk.has_node("sleeve"): nsk.move_child(nsk.get_node("sleeve"), -1)
	var q := _grip4(); var vf: Vector3 = q.f; var left: Vector3 = q.l; var wrist: Vector3 = q.w; var elbow: Vector3 = q.e
	# 2026-12-29（ユーザー、版381 #35「左下、伸びている手がずっと表示される」）: this arm, made for her own eyes, was left standing in the air when Natsuki had
	# let go (on the tape beside Mio's whole body, to its end). It goes down out of the picture as the sleeve is let go; on the
	# tape it is not there at all: her body's own arm is taken hold of
	wrist += (Vector3.DOWN * 0.55 - vf * 0.25) * smoothstep(1.85, 2.3, g)
	(hw4.arms.l.root as Node3D).visible = not tape and g < 2.28
	if tape and main.S.has("mio_node"):
		if tape_arm == null: tape_arm = _reach("mio", null, wrist); tape_arm.side = "l"; tape_arm.soft = 0.08
		tape_arm.target = wrist; tape_arm.w = smoothstep(0.1, 0.4, g) * (1.0 - smoothstep(0.6, 1.2, g))
	hw4._arm("l", get_process_delta_time(), wrist, (wrist - elbow).normalized() + Vector3.UP * 0.1, (Vector3.UP + vf * 0.15).normalized(), _arg_f("--h4fist=", 0.12))   # 2026-12-28: a fist from behind has no fingers: its row of knuckles read as something cut off (「もう1本の手」)
	var ar: Dictionary = hw4.arms.l; var gp4: Vector3 = (ar.p as Vector3) + (ar.root as Node3D).global_basis.z.normalized() * 0.10   # (on the sleeve as it lies, over the wrist)
	var h4: Vector3 = rh4.hand_at if rh4.hand_at != Vector3.INF else gp4
	dark4.set_shader_parameter("hand", h4); dark4.set_shader_parameter("elbow", h4 - (rh4.arm_dir as Vector3) * 0.26); dark4.set_shader_parameter("k", _arg_f("--h4dark=", 0.12) * smoothstep(0.0, 0.25, g) * (1.0 - smoothstep(1.9, 2.3, g)))
	# her forearm across the picture, her fingers over the sleeve and round it, the wrist straight
	var sd := (left * _arg_f("--h4sd=", 0.55) + vf * 0.75).normalized()     # the way from the sleeve back along her arm
	rh4.target = gp4 + Vector3.UP * _arg_f("--h4up=", 0.045) + sd * _arg_f("--h4back=", 0.085); rh4.flat_dir = -sd + Vector3.DOWN * 0.10; rh4.pole = Vector3.DOWN * 0.3 + left * 0.8; rh4.curl = _arg_f("--h4curl=", 1.35) * smoothstep(0.3, 0.55, g); rh4.w = smoothstep(0.1, 0.4, g) * (1.0 - smoothstep(1.5, 2.1, g))
	hand4.light_energy = _arg_f("--h4lit=", 0.20) * up
	var from := gp4 + left * 0.35 - vf * 0.30 + Vector3.UP * 0.85
	hand4.look_at_from_position(from, h4 - sd * 0.06, Vector3.UP)
	if "--h4dbg" in OS.get_cmdline_user_args() and g > 0.85 and g < 0.95: print("H4 target ", rh4.target, " hand ", h4, " gp ", gp4, " shoulder ", nsk.global_transform * nsk.get_bone_global_pose(nsk.find_bone("upperarm_r")).origin, " head ", _nhead(), " eye ", _mio_eye(), " f ", vf)
	for i in 2:
		rim4[i].light_energy = _arg_f("--h4rim=", 0.0) * (smoothstep(0.0, 0.3, g)) * (1.0 - smoothstep(1.9, 2.3, g))
		rim4[i].global_position = _nhead() - f * 0.50 + rt * (0.38 if i == 0 else -0.38) + Vector3.UP * 0.10

func _sleeve() -> Vector3:
	# Mio's left forearm: below her eye, to her left, a little toward Natsuki
	var e := _mio_eye()
	var f: Vector3
	if tape: f = (nrig.global_position - gp(TAPE_MIO[0], TAPE_MIO[1], 0.0)); f.y = 0.0; f = f.normalized()
	else: f = Basis(Vector3.UP, player.yaw) * Vector3(0, 0, -1)
	var left := Vector3.UP.cross(f).normalized()
	return e + Vector3.DOWN * 0.55 + left * 0.22 + f * 0.18

func _grab_done_hands():   # (a blow, or her letting go: Mio's own arm is not left standing in the air)
	if nstate == "grab": return
	if hw4 and (hw4.arms.l.root as Node3D).visible: (hw4.arms.l.root as Node3D).visible = false
	if tape_arm: tape_arm.w = 0.0

func _grab_nat(dt: float):
	grab_t += dt
	var g := grab_t
	var go := smoothstep(0.0, 0.45, g)                    # the fall forward, all at once
	var lean := 0.34 * go - 0.22 * smoothstep(1.4, 2.2, g)
	var sink := 0.07 * smoothstep(0.3, 0.8, g) * (1.0 - smoothstep(1.4, 2.2, g))
	var p := grab_p0.lerp(grab_to, go * go) - Vector3(0, sink, 0)
	var yaw := lerp_angle(nrig.global_rotation.y, grab_yaw, minf(1.0, dt * 8.0))
	nrig.global_transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, lean), p)
	reach.target = _sleeve()
	reach.w = smoothstep(0.1, 0.4, g) * (1.0 - smoothstep(1.4, 2.0, g))
	# 2026-12-28（採点 版380「上げた腕が太い筒に見える」）: the tube beside her head was her other arm, the hand still on the wound, its elbow
	# out in front as she bowed. Falling, she lets go of the wound; once she stands again the hand goes back to it (--grabhold: as it was)
	if hold and not "--grabhold" in OS.get_cmdline_user_args(): hold.w = 1.0 - smoothstep(0.0, 0.3, g) * (1.0 - smoothstep(1.7, 2.3, g))
	_grab_face(g)
	if g >= 2.3:
		reach.w = 0.0; nstate = "stand"; ni = _np().size(); grab_t = -1.0
		if hw4: (hw4.arms.l.root as Node3D).visible = false
		if tape_arm: tape_arm.w = 0.0
		nrig.global_transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, 0.12), p)

# 試作176 A16（ユーザー「歩いて勝手口の方へ向かうと、夏希がすり抜けていく。足がすくんで動けなかった、とかにする？」）:
# until she has caught Mio's sleeve, Mio's feet do not move (she can look round, and take the tripod up). The first
# time the player tries to walk, she says so, once. A blow before the grab (she reels) frees them too
var feet_free := false
var feet_told := 0               # 0 not yet, 1 wanted (a line is still being typed), 2 said
func _feet(_dt: float):
	if feet_free: return
	if mio_g.is_empty() and (grab_done or nstate in ["reel", "down"] or clock >= QUIET_AT):
		feet_free = true; player.move_enabled = true; return
	player.move_enabled = false
	var tried := Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_D) \
		or Input.is_action_pressed("ui_up") or Input.is_action_pressed("ui_down") or Input.is_action_pressed("ui_left") or Input.is_action_pressed("ui_right")
	if feet_told == 0 and (tried or "--tryfeet" in OS.get_cmdline_user_args() and clock > 3.0): feet_told = 1
	var typing: bool = cur.has("text") and typed < String(cur.text).length()
	if feet_told == 1 and not typing and mio_g.is_empty():
		feet_told = 2; var e: Dictionary = B("四.足")[0]; _say(e.who, e.text, true)
var grab_done := false

func _grab_mio(dt: float):
	if mio_g.is_empty(): return
	mio_g.t += dt
	var g: float = mio_g.t
	if g < 0.4: return                                     # she has not reached her yet
	player.move_enabled = false; player.look_enabled = false
	var prev: float = mio_g.get("k", 0.0)
	# pulled toward her (0.4-0.6), then the stumble (0.6-1.25)
	var pull: Vector3 = -mio_g.pull * 0.16 * smoothstep(0.4, 0.6, g)
	var st: Vector3 = mio_g.to * smoothstep(0.6, 1.25, g)
	var now := pull + st
	var was: Vector3 = mio_g.get("at", Vector3.ZERO)
	player.move_and_collide(now - was)
	mio_g["at"] = now
	# the view: down to her hand on the sleeve (and her face over it), then, as she staggers, to what her hand hit
	var cam: Camera3D = player.get_node("Head/Camera")
	var ang = func(at: Vector3) -> Vector2:
		var d: Vector3 = at - cam.global_position
		return Vector2(atan2(-d.x, -d.z), asin(clampf(d.normalized().y, -1.0, 1.0)))
	var s1: Vector2 = ang.call((_grip4().g as Vector3) + (_grip4().f as Vector3) * 0.30 + (_grip4().l as Vector3) * 0.05 + Vector3.UP * _arg_f("--h4look=", 0.16) if not ("--r4old" in OS.get_cmdline_user_args()) else _sleeve().lerp(_nhead(), 0.45 if "--grabold" in OS.get_cmdline_user_args() else 0.88))
	var wa := smoothstep(0.4, 0.62, g) * (1.0 - (smoothstep(1.15, 1.6, g) if mio_g.tripod else smoothstep(1.2, 1.8, g)))
	var yaw: float = lerp_angle(float(mio_g.yaw0), s1.x, wa)
	var pit: float = lerpf(float(mio_g.pitch0), s1.y, wa)
	if mio_g.tripod:
		var s2: Vector2 = ang.call(weapon.global_position + Vector3(0, 0.75, 0))
		var wb := 0.85 * smoothstep(1.15, 1.6, g)
		yaw = lerp_angle(yaw, s2.x, wb); pit = lerpf(pit, s2.y, wb)
		if not mio_g.hit and g >= 1.2:
			mio_g.hit = true; wob_t = 0.0; wob_side = false
			Sound.one(self, "tripod_bump", -6.0, weapon.global_position + Vector3(0, 0.9, 0))   # 試作127: her hand on the tripod
			print("STORY ch4 tripod hit t=%.1f" % clock)
	if g > 0.5 and not mio_g.has("step"): mio_g["step"] = 1; Sound.one(self, "step3", -4.0)
	player.yaw = yaw; player.pitch = pit
	if g >= 1.9:
		player.move_enabled = true; player.look_enabled = true
		mio_g = {}; grab_done = true

# the tripod, hit and rocking on its feet (only while it stands)
func _wobble(dt: float):
	# 2026-12-22（ユーザー「澪はなぜ夏希が近づいてくることに気づかない？」）: she does, at the back door's sound. She was out of the tape's
	# frame, so the tape had nothing to say so. A step back (tape.gd _tape_mio_edge: into the frame's lower left), against the tripod at the frame's edge: it rocks, before Natsuki
	# comes into the picture; then nothing of her moves (第4章「足が、動きませんでした。」). --tapenobump: as before
	# 第4章 has it too, at the same second: heard behind the cut to the back door, and the last of its rocking after it
	if not heard_door and door_t >= HEARD_AT:
		heard_door = true
		if weapon.get_parent() == main and not "--tapenobump" in OS.get_cmdline_user_args():
			wob_t = 0.0; wob_side = true
			if tape: Sound.one(self, "tapein_tripod", -8.0)
			else: Sound.one(self, "tripod_bump", -10.0, weapon.global_position + Vector3(0, 0.6, 0))
			print("STORY %s tripod bumped t=%.1f" % ["ch11" if tape else "ch4", clock])
	if tape and clock >= GRAB_AT + 1.0 and clock < GRAB_AT + 1.1 and wob_t < 0.0: wob_t = 0.0; wob_side = false   # on the tape: her hand, out of the frame
	if wob_t < 0.0 or weapon.get_parent() != main or (tape and clock >= TAPE_TAKE): return
	wob_t += dt
	var a := 0.09 * exp(-wob_t * 3.2) * sin(wob_t * 17.0)
	_weapon_rest()
	if wob_side:   # her heel hits the box, the box the foot that stands against it: tipped toward the genkan, and down again, twice or three times less
		a = 0.10 * exp(-wob_t * 1.9) * absf(sin(wob_t * 6.0))
		weapon.global_basis = Basis(Vector3(1, 0, 0), -a) * weapon.global_basis
	else:
		weapon.global_transform = weapon.global_transform * Transform3D(Basis(Vector3(1, 0, 0.4).normalized(), a), Vector3.ZERO)
	if wob_t > 2.0: wob_t = -1.0; _weapon_rest()

class HandSize extends SkeletonModifier3D:
	const K := 0.9      # 2027-01-01: 0.8 was for the thin arms she had (natarm.gd)
	func _process_modification():
		var sk := get_skeleton()
		if sk == null: return
		for bn in ["hand_l", "hand_r"]:
			var b := sk.find_bone(bn)
			if b >= 0: sk.set_bone_pose_scale(b, Vector3(K, K, K))

# 2026-12-25（ユーザー、試作360 #22）: as she goes by, half a metre off, Mio draws back from her: her head goes back and down a few
# centimetres
var shrink := 0.0; var shrunk := Vector3.ZERO
func _shrink(dt: float):
	var cam: Camera3D = player.get_node("Head/Camera")
	var d: Vector3 = nrig.global_position - player.global_position; d.y = 0.0
	var by: bool = nstate == "walk" and ni in [2, 3, 4] and clock < TURN_AT and d.length() < 1.15
	shrink = move_toward(shrink, 1.0 if by else 0.0, dt * (1.6 if by else 0.5))
	var e := shrink * shrink * (3.0 - 2.0 * shrink)
	cam.position -= shrunk
	shrunk = Vector3.ZERO
	if e > 0.0 and d.length() > 0.05: shrunk = (cam.get_parent() as Node3D).global_basis.inverse() * (-d.normalized() * 0.085 - Vector3.UP * 0.03) * e
	cam.position += shrunk

# Natsuki's right hand to Mio's sleeve (two-bone reach, as Hold; w 0 leaves the clip's arm)
class Reach extends SkeletonModifier3D:
	var w := 0.0
	var target := Vector3.ZERO      # world
	const POLE := Vector3(-0.6, -0.5, -0.3)   # the elbow out and down (rest frame: x her left)
	func _process_modification():
		var sk := get_skeleton()
		if sk == null or w <= 0.001: return
		var ua := sk.find_bone("upperarm_r"); var la := sk.find_bone("lowerarm_r"); var ha := sk.find_bone("hand_r")
		if ua < 0 or la < 0 or ha < 0: return
		var t: Vector3 = sk.global_transform.affine_inverse() * target
		var sp := sk.get_bone_global_pose(ua).origin
		var l1 := sp.distance_to(sk.get_bone_global_pose(la).origin); var l2 := sk.get_bone_global_pose(la).origin.distance_to(sk.get_bone_global_pose(ha).origin)
		var n := t - sp; var d := minf(n.length(), l1 + l2 - 0.005); n = n.normalized()
		var a := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
		var pole := (POLE - n * POLE.dot(n)).normalized()
		var elbow := sp + n * a + pole * sqrt(maxf(l1 * l1 - a * a, 0.0))
		var g1 := sk.get_bone_global_pose(ua)
		var q1 := Quaternion((sk.get_bone_global_pose(la).origin - sp).normalized(), (elbow - sp).normalized())
		sk.set_bone_global_pose(ua, Transform3D(Basis(Quaternion().slerp(q1, w)) * g1.basis, g1.origin))
		var g2 := sk.get_bone_global_pose(la)
		var q2 := Quaternion((sk.get_bone_global_pose(ha).origin - g2.origin).normalized(), (sp + n * d - g2.origin).normalized())
		sk.set_bone_global_pose(la, Transform3D(Basis(Quaternion().slerp(q2, w)) * g2.basis, g2.origin))

# how far to lift a body lying on the floor at height fy so that no part of it is under the boards: each bone's joint
# kept at least its flesh's depth above them (head, chest and hips are thick; hands and feet thin)
const FLESH := {"head": 0.10, "neck_01": 0.08, "spine_03": 0.12, "spine_02": 0.11, "spine_01": 0.10, "pelvis": 0.10,
	"upperarm_l": 0.05, "upperarm_r": 0.05, "lowerarm_l": 0.04, "lowerarm_r": 0.04, "hand_l": 0.025, "hand_r": 0.025,
	"thigh_l": 0.07, "thigh_r": 0.07, "calf_l": 0.05, "calf_r": 0.05, "foot_l": 0.04, "foot_r": 0.04}
# 2026-11-29（ユーザー、試作300「夏希の頭が浮いている。他の場面もあわせて自然に倒れているように見せたい」「頭がめり込んでしまっている」）:
# the fallen pose held her head up off the boards like a pillow (序章、第6章) or put it under them (第5章 4時の終わり). The neck
# and head turn, about the axis across the neck, until the head rests on the floor (its flesh, FLESH.head, on the boards)
static func head_to_floor(sk: Skeleton3D, fy: float):
	var nb := sk.find_bone("neck_01"); var hb := sk.find_bone("head")
	if nb < 0 or hb < 0: return
	var want := fy + float(FLESH["head"]) + 0.01
	var total := 0.0
	for it in 14:
		if sk.has_method("force_update_all_bone_transforms"): sk.force_update_all_bone_transforms()
		var n_w: Vector3 = sk.global_transform * sk.get_bone_global_pose(nb).origin
		var h_w: Vector3 = sk.global_transform * sk.get_bone_global_pose(hb).origin
		var err := h_w.y - want
		if absf(err) < 0.008: break
		var arm := h_w - n_w
		var ax_w := arm.cross(Vector3.DOWN if err > 0.0 else Vector3.UP)
		if ax_w.length() < 0.001: break
		var ang := clampf(asin(clampf(absf(err) / maxf(arm.length(), 0.05), 0.0, 1.0)) * 0.7, 0.0, 0.25)
		if total + ang > 1.0: ang = 1.0 - total
		if ang <= 0.0: break
		total += ang
		var ax_s := (sk.global_basis.inverse() * ax_w).normalized()
		for pair in [[nb, 0.55], [hb, 0.45]]:
			var p: Transform3D = sk.get_bone_global_pose(pair[0])
			sk.set_bone_global_pose(pair[0], Transform3D(Basis(ax_s, ang * float(pair[1]) * 1.6) * p.basis, p.origin))
	print("HEADFLOOR turned %.2f rad" % total)

# 試作310 の感想 #28（ユーザー「夏希の体が階段にめり込んでいる」）: where she came to rest her head and arms went in under the
# stair's side. The rig slides sideways, a few centimetres at a time, until no part of her is inside the house's colliders
static func clear_of_house(sk: Skeleton3D, rig: Node3D) -> Vector3:
	var space: PhysicsDirectSpaceState3D = sk.get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new(); var sh := SphereShape3D.new(); sh.radius = 0.07; q.shape = sh
	var bones := ["head", "neck_01", "spine_03", "spine_01", "pelvis", "hand_l", "hand_r", "lowerarm_l", "lowerarm_r", "calf_l", "calf_r", "foot_l", "foot_r"]
	var moved := Vector3.ZERO
	for it in 16:
		var push := Vector3.ZERO; var n := 0
		for nm in bones:
			var bi := sk.find_bone(nm)
			if bi < 0: continue
			var p: Vector3 = sk.global_transform * sk.get_bone_global_pose(bi).origin
			q.transform = Transform3D(Basis(), p + Vector3.UP * 0.02)
			for r in space.intersect_shape(q, 4):
				var col = r.get("collider")
				if col is CharacterBody3D or (col is Node and String((col as Node).name).to_lower().contains("natsuki")): continue
				var c: Vector3 = p
				if col is CollisionObject3D:
					var co := col as CollisionObject3D
					var ow = co.shape_owner_get_owner(co.shape_find_owner(int(r.get("shape", 0))))
					c = (ow as Node3D).global_position if ow is Node3D else co.global_position
				var d := Vector3(p.x - c.x, 0.0, p.z - c.z)
				push += d.normalized() if d.length() > 0.001 else Vector3(1, 0, 0)
				n += 1
				break
		if n == 0: break
		var step := Vector3(push.x, 0.0, push.z).normalized() * 0.04
		rig.global_position += step; moved += step
		if sk.has_method("force_update_all_bone_transforms"): sk.force_update_all_bone_transforms()
	if moved.length() > 0.0: print("CLEAR body moved %.2f m" % moved.length())
	return moved

static func floor_lift(sk: Skeleton3D, fy: float) -> float:
	var lift := 0.0
	for nm in FLESH:
		var bi := sk.find_bone(nm)
		if bi < 0: continue
		var y: float = (sk.global_transform * sk.get_bone_global_pose(bi).origin).y
		lift = maxf(lift, fy + float(FLESH[nm]) - y)
	return lift
