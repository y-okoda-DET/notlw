## ステップ E：第0章（序章）「夜明け」 5:00、玄関の廊下（docs/企画書.md の第0章・第9章）。台詞は story/ch0.txt。
## 家まるごとの 4:30 の光で動く（5:00 の光は焼いていない。--scene=house --time=t0430 に、このノードを main の子として足す）。
##
## The same hall as 第4章, an hour and a half on. Mio sits on the floor where she stood at half past three, her back to
## the stair's boarding. What she struck is still where it fell, between her and the front door, and the trail it left
## comes in from the door to it. Nothing says who it is. The generator in the cellar runs out and its warm light goes;
## what is left is the cold of the dawn coming through the boards. A car's lights come up the drive. Someone knocks.
## The transcript counts her silence, as it did at the door at eleven.
##
## Then she gets up (W), and walks to the door through what is on the floor, and opens it (E). It is the one door she
## opens with her own hand in the whole game: not to Natsuki at eleven, not to Yota a year ago; to the police, at five,
## when there is nobody left to keep out. Her hand leaves its print on the inside of the door as it swings. The light
## comes in white, the question under the chapter's name is answered with one line, and the evening begins (第一章).
##
## It rides on fps.gd's stage (her, the trail, the blood, the small camera on the handrail, the lantern), as tape.gd does.
extends "res://scripts/fps.gd"

const SIT_AT := [4.22, 2.15]          # plan x, y: on the floor by the west boarding, a step back toward the door from where she stood at 3:30 (2026-11-17 夜: Natsuki lies where 第4章 played puts her, between Mio and the kitchen)
const SIT_EYE := 0.86
const STAND_EYE := 1.52
const FRONT_DOOR := [5.0, 0.02, 1.05] # plan x, y, z: the middle of the front door's leaf (what she looks at to open it)
const OPEN_REACH := 1.7
const OPEN_DEG := 74.0
const SIDE_GLASS := [4.14, 0.005, 1.08]   # plan: the sidelight's glass west of the door (x 4.03..4.24), the hall's face
const LANTERN_E := 0.2

var gen_far_db := -11.0   # 2026-11-27: the generator heard clearly from the first frame until it stops (sound.gd)
var L0 := []
var l0 := 0
var can_stand := false
var stand_t := -1.0
var silence0 := {}
var silent_total0 := 0.0
var opened_t := -1.0
var after0 := 0
var car_t := -1.0
var car: Array = []             # the two headlamps
var police: Node3D               # who stands at the door when she opens it: a shape against the headlamps
var dawn_fog: FogVolume          # the air in the hall, so the lamps come through the gaps as beams
var car_body: Node3D
var knocks0: Array = []         # the clock's seconds of each knock
var door_rest0 := 0.0
var door_pos0 := Vector3.ZERO
var front_leaf: MeshInstance3D
var hand: MeshInstance3D
var prints := 0
var last_foot := 1.0
var slip0 := Vector2.ZERO
var demo0 := false
var dstep := 0
var dwait := 0.0

func _ready():
	player = main.player
	font = Type.say()
	offscreen = ["警察官"]        # behind the door: the name on every line
	u = get_viewport().get_visible_rect().size.y / 1080.0
	load_story("ch0")
	_page()
	_stage()
	_hud(); hud.visible = false
	weapon.visible = false        # the tripod went back into its bag at four (第6章)
	if is_instance_valid(tripod_col): tripod_col.queue_free()
	if lantern: lantern.light_energy = LANTERN_E   # its battery nearly gone
	_lay_her_down()
	L0 = _flow("序.流れ")
	var c: Array = D.lines("序.カード")
	card4 = main.make_card(self, [[c[0], 46, 40], [c[1], 150, 90], [c[2], 36, 0]], Type.card())
	black = ColorRect.new(); black.color = Color(0, 0, 0, 0); black.set_anchors_preset(Control.PRESET_FULL_RECT); black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bl := CanvasLayer.new(); bl.layer = 12; add_child(bl); bl.add_child(black)   # under the transcript (13)
	player.global_position = gp(SIT_AT[0], SIT_AT[1], 0.0)
	player.eye_height = SIT_EYE; player.get_node("Head").position.y = SIT_EYE
	player.yaw = deg_to_rad(172.0); player.pitch = deg_to_rad(-22.0)   # up the hall, at what is on the floor before her; the door (and the car's lamps) behind her
	# 2026-11-28（試作298の感想1「夏希が写っていない」）: 172/-22 showed only her foot at the frame's edge. She looks at Natsuki
	# herself: between her hips and her head, where she lies (the same few degrees of the hall; the door still behind her)
	var ARGS0 := {}
	for a in OS.get_cmdline_user_args(): if a.begins_with("--c0her="): ARGS0["c0her"] = float(a.substr(8))
	if not ("--c0oldlook" in OS.get_cmdline_user_args()):
		if nsk.has_method("force_update_all_bone_transforms"): nsk.force_update_all_bone_transforms()
		var pb := nsk.find_bone("pelvis")
		if pb >= 0:
			var aim: Vector3 = ((nsk.global_transform * nsk.get_bone_global_pose(pb).origin) * 0.6 + _nhead() * 0.4)
			# 2026-12-10（件 4）: what the picture shows of her is the blanket over her: the look and the light go to it
			if blanket_at != Vector3.ZERO and not "--c0oldaim" in OS.get_cmdline_user_args(): aim = blanket_at
			var to: Vector3 = aim - (player.global_position + Vector3(0, SIT_EYE, 0))
			player.yaw = atan2(-to.x, -to.z); player.pitch = clampf(asin(clampf(to.normalized().y, -1.0, 1.0)), deg_to_rad(-40.0), deg_to_rad(-12.0))
			print("C0LOOK yaw=%.0f pitch=%.0f" % [rad_to_deg(player.yaw), rad_to_deg(player.pitch)])
			if "--c0dbg" in OS.get_cmdline_user_args():
				var eye: Vector3 = (player as Node3D).global_position + Vector3(0, SIT_EYE, 0)
				for nm in ["head", "spine_03", "pelvis", "calf_l", "foot_r"]:
					var bp: Vector3 = nsk.global_transform * nsk.get_bone_global_pose(nsk.find_bone(nm)).origin
					var q := PhysicsRayQueryParameters3D.create(eye, bp); q.exclude = [(player as CollisionObject3D).get_rid()]
					var hit: Dictionary = (player as Node3D).get_world_3d().direct_space_state.intersect_ray(q)
					print("C0RAY %s at %s hit %s" % [nm, str(bp), (str(hit.collider.name) + " " + str(hit.collider.get_parent().name) + " " + str(hit.position)) if hit else "none"])
			# and she is seen: in the print her dark clothes on the dark boards were one black shape (a beam, not a person).
			# The first grey of the dawn through the door's glass falls on her, softly, no shadow of its own
			# 2026-12-10（レビューで採った件 4、アートディレクター AD13）: under the cold grey the rust blanket printed the same blue
			# as the boards and nobody saw a person. The lantern's colour instead (fps.gd, the night's one warm light, its battery
			# going): in the blue hall the blanket alone takes the orange plate. --c0cold for the grey as it was
			var gl := OmniLight3D.new(); gl.name = "c0_on_her"
			gl.light_color = Color(0.78, 0.84, 0.95) if "--c0cold" in OS.get_cmdline_user_args() else Color(1.0, 0.74, 0.50)
			gl.light_energy = float(ARGS0.get("c0her", 0.5)); gl.omni_range = 1.5; gl.omni_attenuation = 1.2; gl.shadow_enabled = false; gl.light_specular = 0.15
			for a in OS.get_cmdline_user_args(): if a.begins_with("--c0herh="): ARGS0["c0herh"] = float(a.substr(9))
			# (試作321 #1) over the blanket and her head between, so the head under it is lit too (omni_range 1.5 → 1.9)
			var lat: Vector3 = aim.lerp(_nhead(), 0.45) if not "--c0oldaim" in OS.get_cmdline_user_args() else aim
			if lat != aim: gl.omni_range = 1.9
			main.add_child(gl); gl.global_position = lat + Vector3(0.0, float(ARGS0.get("c0herh", 0.55)), 0.0)
	mio_shadow.scale = Vector3(1.0, SIT_EYE / STAND_EYE, 1.0)          # her shadow from the lantern is a sitting one
	_foot.call_deferred("マウス 見る　　Ｆ１２ 画面の保存　Ｅｓｃ マウス解放")
	_car()
	call_deferred("_front_door_mine")
	for a in OS.get_cmdline_user_args():
		if a == "--demo": demo0 = true
		if a == "--nocard0": card_t = 0.0
		if a.begins_with("--c0at="): call_deferred("_jump0", float(a.substr(7)))   # check stills: the scene at this second
		if a.begins_with("--c0yp="):   # check stills: where she looks (degrees)
			var yp := a.substr(7).split(","); player.yaw = deg_to_rad(float(yp[0])); player.pitch = deg_to_rad(float(yp[1]))
		if a.begins_with("--c0mio="):  # check stills: stand her here (plan x,y)
			var xy := a.substr(8).split(","); player.global_position = gp(float(xy[0]), float(xy[1]), 0.0)
			player.eye_height = STAND_EYE; player.get_node("Head").position.y = STAND_EYE
		if a == "--c0open": call_deferred("_open")

# the front door is this scene's, not doors.gd's (which would say 開かない。 of a boarded house)
func _front_door_mine():
	await get_tree().physics_frame; await get_tree().physics_frame
	var dn = main.get_node_or_null("Doors")
	if dn:
		for k in dn.doors.keys():
			if dn.doors[k].pivot == main.door_pivot: front_leaf = k; dn.doors.erase(k)
	if main.door_pivot:
		door_rest0 = float(main.S.get("door_rot", 0.0)); door_pos0 = main.S.get("door_rest", main.door_pivot.position)
		main.door_pivot.rotation.y = door_rest0; main.door_pivot.position = door_pos0
	if front_leaf == null and main.door_pivot:
		for mi in main.door_pivot.find_children("door_front*", "MeshInstance3D", true, false):
			if not String(mi.name).contains("knob") and not String(mi.name).contains("glass"): front_leaf = mi; break
	# 2026-11-27（ユーザー赤字 #5「ここの縦の白い線トル」）: between the leaf's edges and the frame a hair of the dawn outside showed
	# as a white line down the jamb. A dark stop strip on each side of the shut leaf, on the frame (it does not turn with it)
	if front_leaf is MeshInstance3D and main.door_pivot:
		var lb: AABB = front_leaf.global_transform * front_leaf.get_aabb()
		var dm := StandardMaterial3D.new(); dm.albedo_color = Color(0.07, 0.06, 0.05); dm.roughness = 0.9
		var wide_x := lb.size.x > lb.size.z
		for side in [-1.0, 1.0]:
			var st := MeshInstance3D.new(); var bm := BoxMesh.new(); st.mesh = bm; st.material_override = dm; st.name = "door_stop"
			var c := lb.get_center()
			if wide_x:
				bm.size = Vector3(0.022, lb.size.y, lb.size.z + 0.03); c.x += side * (lb.size.x * 0.5 + 0.011)
			else:
				bm.size = Vector3(lb.size.x + 0.03, lb.size.y, 0.022); c.z += side * (lb.size.z * 0.5 + 0.011)
			main.add_child(st); st.global_position = c
	# 試作127（ユーザー「手形がここにある。」、B1 手形は消す：3時半に夏希は勝手口から入った。玄関の窓の手形はそれと合わない）
	# _hand()
	if "--c0dbg" in OS.get_cmdline_user_args():
		var bb: AABB = front_leaf.global_transform * front_leaf.get_aabb() if front_leaf else AABB()
		for mi in main.S.env_node.find_children("*", "MeshInstance3D", true, false):
			var ab: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
			if ab.size.length() < 4.0 and absf(ab.get_center().z + 6.3) < 0.4 and ab.get_center().x > -1.6 and ab.get_center().x < 1.8: print("C0DBG near %s %s" % [mi.name, ab])
		print("C0DBG pivot=%s leaf=%s %s nrig=%s nhead=%s player=%s hand=%s" % [main.door_pivot.global_position if main.door_pivot else null, front_leaf.name if front_leaf else null, bb, nrig.global_position, _nhead(), player.global_position, hand.global_position if hand else null])

# She is where the second blow put her (fps.gd's own fall, run to its end and held), the trail from the door to her.
var blanket_at := Vector3.ZERO
const FALL_RIG := Vector3(-0.06, 0.0, -2.63)    # and her hips (CH5 natsuki rig)
const FALL_HEAD := Vector3(-0.32, 0.0, -3.75)   # Godot: 第5章 after 第4章 played (CH5 natsuki head, demo run 2026-12-10); plan (4.48, 2.55)
func _lay_her_down():
	nat.visible = true
	# 2026-11-17 夜（ユーザー「倒れた場所…テープに写ってる位置もそろえたい」）: where 第4章 as played puts her (NPATH_GAME, Mio at MIO_AT);
	# the tape walks the same path now (fps.gd NPATH)
	var mio := gp(MIO_AT[0], MIO_AT[1], 0.0)
	var at := gp(_np()[-1][0], _np()[-1][1], _np()[-1][2])
	var m := mio - at
	nrig.global_transform = Transform3D(Basis(Vector3.UP, atan2(m.x, m.z)), at)
	nap.play("walk/walk"); nap.seek(0.3, true); nap.pause()
	_drops_upto(NPATH.size() - 1)
	nstate = "stand"
	_blow(true)
	for i in 24: _night(0.05)
	_blow(true)
	for i in 44: _night(0.05)
	if not "--c0fall" in OS.get_cmdline_user_args(): _settle()   # --c0fall: as 試作99 had her (to compare)
	_clear_page(); cur = {}
	set_meta("freeze", true)
	_pool()
	# 2026-12-02（ユーザー、試作310「この時点では、夏希の体には毛布がかかっているはず」）: 第6章 ends with Mio laying her own
	# blanket back over her; at five it is still there (scripts/blanket.gd: ch5's sheet)
	var bl = preload("res://scripts/blanket.gd").new(); main.add_child(bl)
	if nsk.has_method("force_update_all_bone_transforms"): nsk.force_update_all_bone_transforms()
	var chest: Vector3 = nsk.global_transform * nsk.get_bone_global_pose(nsk.find_bone("spine_03")).origin
	bl.setup(nat, nsk, chest, _nhead(), [player.get_rid()])
	bl.show_now()
	blanket_at = bl.global_transform * bl.get_aabb().get_center()
	if "--c0dbg" in OS.get_cmdline_user_args():
		for mi in main.S.env_node.find_children("*", "MeshInstance3D", true, false):
			var bb: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
			if bb.grow(0.05).intersects(AABB(blanket_at - Vector3(0.5, 0.2, 0.5), Vector3(1.0, 0.6, 1.0))) and bb.size.length() < 8.0 and (mi as MeshInstance3D).is_visible_in_tree():
				print("C0NEAR %s %s" % [mi.name, str(bb)])
	if "--c0dbg" in OS.get_cmdline_user_args(): print("C0BLANKET at=%s aabb=%s" % [str(blanket_at), str(bl.global_transform * bl.get_aabb())])

# 2026-11-13 (ユーザー「倒れている夏希、自然な倒れ方にしたい」): ch4's fall ends on her knees and forward, the legs still folded
# under her and the feet in the air. An hour and a half later her weight has taken her down flat: face down, a little onto
# her right side, the legs out and loose, the head turned. Where her head was stays (the pool, the trail end there).
func _settle():
	if nsk.has_method("force_update_all_bone_transforms"): nsk.force_update_all_bone_transforms()
	var h0 := _nhead()
	# the legs from her rest pose, not from the walk's stride the blow caught her in (that stride is what left one leg up)
	for nm in ["thigh_l", "calf_l", "foot_l", "thigh_r", "calf_r", "foot_r"]:
		var bi := nsk.find_bone(nm)
		if bi >= 0 and pose0.has(nm): pose0[nm][0] = nsk.get_bone_rest(bi).basis.get_rotation_quaternion()
	var hy := 1.0; var hp := -0.15   # 2026-12-11（ユーザー、試作321 #1「頭がなくなっている？」）: face down, only the dark hair showed. Turned the other way: her cheek to Mio
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--c0head="): var hv := a.substr(9).split(","); hp = float(hv[0]); hy = float(hv[1])
	_pose({"head": [hp, hy, 0.0], "neck_01": [0.0, hy * 0.35, 0.0],
		"spine_03": [-0.04, 0.0, 0.0], "spine_02": [0.0, 0.0, 0.0], "spine_01": [0.0, 0.0, 0.0],
		"thigh_l": [0.05, 0.0, 0.0], "calf_l": [0.20, 0.0, 0.0], "foot_l": [0.75, 0.0, 0.0],
		"thigh_r": [-0.10, 0.0, 0.0], "calf_r": [0.15, 0.0, 0.0], "foot_r": [0.85, 0.0, 0.0],
		"upperarm_l": [-0.75, 0.0, 0.35], "lowerarm_l": [-0.30, 0.0, 0.0],
		"upperarm_r": [0.25, 0.0, -0.35], "lowerarm_r": [-0.35, 0.0, 0.0]})
	var b0 := nbase.basis
	var rb := b0 * Basis(Vector3.BACK, 0.30) * Basis(Vector3.RIGHT, PI / 2.0)
	nrig.global_transform = Transform3D(rb, nrig.global_position)
	if nsk.has_method("force_update_all_bone_transforms"): nsk.force_update_all_bone_transforms()
	var h1 := _nhead()
	var o := nrig.global_position + Vector3(h0.x - h1.x, 0.0, h0.z - h1.z); o.y = 0.16
	nrig.global_transform = Transform3D(rb, o)
	head_to_floor(nsk, 0.0)   # 2026-11-29（試作300「夏希の頭が浮いている」）: fps.gd
	# 試作313 #1（ユーザー「夏希が壁にめり込んでいる」）: 試作310 #28 slid her out of the house's walls in 第5章・第6章 only
	# (ch5.gd); at five she lay where the fall left her, half in the hall's wall. The same here
	clear_of_house(nsk, nrig)
	if "--c0lift" in OS.get_cmdline_user_args(): _clear_of_stair()
	# 2026-12-10（件 4）: where the fall left her, the stair stands over her: she lay in the space under its steps, behind the
	# stair's side panel, and the first picture showed the stair. She is moved out into the open hall (west, 1.2 m), in front of Mio
	# 2026-12-10（ユーザー、試作320 04「これ、実際に倒れる場面と場所合わせてね」）: not a fixed 1.2 m but onto the place 第4章
	# leaves her and 第5章 shows her (measured from the demo: 第5章's head after the fall, FALL_HEAD). Her head is put there; the
	# body lies as this chapter's settle has it (an hour later, flatter)
	if nsk.has_method("force_update_all_bone_transforms"): nsk.force_update_all_bone_transforms()
	var hn := _nhead()
	var sh := Vector3(FALL_HEAD.x - hn.x, 0.0, FALL_HEAD.z - hn.z)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--c0shift="): var v := a.substr(10).split(","); sh = Vector3(float(v[0]), 0.0, float(v[1]))
	nrig.global_position += sh
	if not "--c0shift" in " ".join(OS.get_cmdline_user_args()):
		# and turned about her head so the body lies along the same line as 第5章's (head to hips)
		var hh := _nhead(); var r0 := nrig.global_position - hh; var r1 := FALL_RIG - FALL_HEAD
		var da := atan2(r1.x, r1.z) - atan2(r0.x, r0.z)
		var xf := nrig.global_transform
		nrig.global_transform = Transform3D(Basis(Vector3.UP, da) * xf.basis, hh + (xf.origin - hh).rotated(Vector3.UP, da))
	if "--c0dbg" in OS.get_cmdline_user_args(): print("C0LIE head=%s rig=%s shift=%s" % [_nhead(), nrig.global_position, sh])
	if "--c0white" in OS.get_cmdline_user_args():
		var wm := StandardMaterial3D.new(); wm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; wm.albedo_color = Color(1, 0.2, 0.2); wm.no_depth_test = true
		for gi in (nat as Node).find_children("*", "GeometryInstance3D", true, false): (gi as GeometryInstance3D).material_overlay = wm
	# 2026-12-10（件 4）: she was not drawn at all. The rig is turned onto its face (90° about x), and the skinned meshes'
	# bounds stayed where the rest pose put them (5.9 m up, over the hall): the camera's culling threw her away. Bounds
	# wide enough to hold her wherever the bones take her
	for gi in (nat as Node).find_children("*", "GeometryInstance3D", true, false): (gi as GeometryInstance3D).extra_cull_margin = 8.0
	if "--c0dbg" in OS.get_cmdline_user_args():
		if nsk.has_method("force_update_all_bone_transforms"): nsk.force_update_all_bone_transforms()
		for nm in ["pelvis", "spine_03", "head", "thigh_l", "calf_l", "foot_l", "thigh_r", "calf_r", "foot_r", "hand_l", "hand_r"]:
			var bi := nsk.find_bone(nm)
			if bi >= 0: print("C0BONE %s %s" % [nm, nsk.global_transform * nsk.get_bone_global_pose(bi).origin])

# what ran from her in an hour and a half: a dark, flat, wet pool under her head, its edge gone tacky
func _pool():
	var h := _nhead(); h.y = 0.0
	# 試作297（赤字 #2「血溜まりが影に見える」）: it was near black (.13), and the print read it as a shadow. Red enough that the
	# print lays its orange in it, wet (a clearcoat: the lamps and the dawn catch on it)
	# 2026-12-01（ユーザー、試作303「血が白色に」）: lit that strongly, with a mirror-wet top, it went past the print's orange to
	# its paper: a pale pool. Darker and less glossy: the deep orange of a red that is lit, the wet only a sheen
	var mat := StandardMaterial3D.new(); mat.albedo_color = Color(0.30, 0.02, 0.012); mat.roughness = 0.08; mat.metallic_specular = 0.5
	mat.emission_enabled = true; mat.emission = Color(0.46, 0.035, 0.008)   # (0.34 was too dark to be "lit": it printed blue, lost in the floor) the night print gives orange only to what is warm and lit: the red is made to stand in its own light
	mat.clearcoat_enabled = true; mat.clearcoat = 0.4; mat.clearcoat_roughness = 0.1; mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	# 2026-12-02（ユーザー、試作310「夏希の血だまり、もう少し液体っぽさを」）: seven flat discs overlapping read as cut-outs. One
	# pool with a liquid's outline (a lobed edge, a run along the board's grain) and a liquid's section: a low dome, 4 mm
	# at its middle, its rim rounded down to the boards (surface tension), so the light runs round its edge as a bright line
	_blob(h, 0.24, 0.17, 5, mat, 0.0045)
	_blob(h + Vector3(0.30, 0.0, 0.06), 0.07, 0.035, 11, mat, 0.003)    # a run along the grain
	_blob(h + Vector3(-0.21, 0.0, 0.17), 0.035, 0.028, 23, mat, 0.0025) # a drop apart

func _blob(c: Vector3, rx: float, rz: float, seed: int, mat: Material, hmax: float):
	var rng := RandomNumberGenerator.new(); rng.seed = seed
	var NA := 48; var NR := 6
	var ph := [rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU]
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rad := func(a: float) -> float:
		return 1.0 + 0.16 * sin(3.0 * a + ph[0]) + 0.09 * sin(5.0 * a + ph[1]) + 0.05 * sin(9.0 * a + ph[2])
	var pts := []
	for ir in NR + 1:
		var t := float(ir) / NR   # 0 middle .. 1 rim
		var ring := []
		for ia in NA:
			var a := TAU * ia / NA
			var r: float = rad.call(a) * t
			var y := hmax * sqrt(maxf(0.0, 1.0 - pow(t, 6.0)))   # flat top, the rim rounding down
			ring.append(Vector3(cos(a) * rx * r, y, sin(a) * rz * r))
		pts.append(ring)
	for ir in NR + 1:
		for ia in NA:
			var p: Vector3 = pts[ir][ia]
			var t := float(ir) / NR
			var slope := 6.0 * pow(t, 5.0) * hmax / maxf(rx * 0.15, 0.01)   # the rim's fall, outward
			var out := Vector3(p.x, 0.0, p.z).normalized() if t > 0.0 else Vector3.ZERO
			st.set_normal((Vector3.UP + out * minf(slope, 2.5)).normalized())
			st.add_vertex(p)
	var n := NA
	for ir in NR:
		for ia in NA:
			var a0 := ir * n + ia; var a1 := ir * n + (ia + 1) % NA
			var b0 := (ir + 1) * n + ia; var b1 := (ir + 1) * n + (ia + 1) % NA
			st.add_index(a0); st.add_index(a1); st.add_index(b0)
			st.add_index(a1); st.add_index(b1); st.add_index(b0)
	var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	main.add_child(mi); mi.global_position = Vector3(c.x, 0.002, c.z); mi.rotation.y = rng.randf_range(0.0, PI)

# ---------------------------------------------------------------- the car: two lamps that come up the drive and stop
const CAR_FROM := [13.0, -16.0, 0.75]   # plan: down the forest road, out of sight
const CAR_TO := [7.4, -11.0, 0.72]       # on the drive below Natsuki's car, its lamps on the front door
const LAMP_E := 2.6                      # was 9.0: the hall went white under the print
const LAMP_FOG := 3.0
func _car():
	for side in [-0.75, 0.75]:
		var l := SpotLight3D.new(); l.light_color = Color(1.0, 0.95, 0.84); l.light_energy = 0.0
		l.spot_range = 22.0; l.spot_angle = 22.0; l.spot_angle_attenuation = 1.6; l.spot_attenuation = 0.4
		# 2026-11-14 (ユーザー「まぶしすぎる。隙間から光が差し込むようにしたい」): less on the walls, more in the air (beams through
		# the gaps the boards leave; the shadows make the gaps)
		l.shadow_enabled = true; l.light_volumetric_fog_energy = LAMP_FOG; l.light_specular = 0.3
		l.set_meta("side", side)
		l.set_meta("own_shadow", true)   # its shadow is the gaps' shape: kept at every quality (at 最低 without it the hall went white)
		main.add_child(l); car.append(l)
		var lens := MeshInstance3D.new(); var sp := SphereMesh.new(); sp.radius = 0.09; sp.height = 0.12; lens.mesh = sp
		var lm := StandardMaterial3D.new(); lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; lm.albedo_color = Color(1, 0.97, 0.9)
		lens.material_override = lm; lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; l.add_child(lens); lens.position = Vector3(0, 0, -0.05)
	# 試作127（ユーザー「扉のところ、警察官が立っていない。パトカーも居ない」）: the user's Tripo patrol car (tripo/prep_props.py,
	# its front toward the model's -Z), 4.6 m long, behind its lamps. (It was a dark box: a shape against the dawn)
	if ResourceLoader.exists("res://props/police_car.glb"):
		car_body = Node3D.new(); main.add_child(car_body)
		var pc: Node3D = (load("res://props/police_car.glb") as PackedScene).instantiate(); car_body.add_child(pc)
		pc.scale = Vector3.ONE * 4.7
	else:
		var box := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(1.75, 1.0, 4.4); box.mesh = bm
		var cm := StandardMaterial3D.new(); cm.albedo_color = Color(0.05, 0.05, 0.06); cm.roughness = 0.4; box.material_override = cm
		car_body = Node3D.new(); car_body.add_child(box); box.position.y = 0.6; main.add_child(car_body)
	# 試作231（ユーザー「車が家の中にある」）: until it comes up the drive it stood at the world's origin, in the house's hall
	car_body.visible = false
	dawn_fog = FogVolume.new(); dawn_fog.size = Vector3(3.2, 2.6, 4.0)
	var fm := FogMaterial.new(); fm.density = 0.012; fm.albedo = Color(1, 1, 1); fm.edge_fade = 0.4; dawn_fog.material = fm
	main.add_child(dawn_fog); dawn_fog.global_position = gp(FRONT_DOOR[0], FRONT_DOOR[1] + 1.6, 1.3)
	_police()

# 2026-11-14 (ユーザー「扉を開けたら不気味な警察官が立っている」): a man's shape on the step, the lamps behind him; no face,
# only the outline and a cap. One of the cast's bodies, drawn flat black, so nothing of him is lit
func _police():
	# 試作127（ユーザー「扉のところ、警察官が立っていない」）: the user's Tripo officer (blue uniform, boots: tripo/prep_props.py,
	# facing the model's -Z), 1.72 m, his cap drawn here (the body came bare-headed). On the step, facing in, the lamps behind him.
	# (The black figure below, one of the cast's bodies, was not there in the house: taiga.glb is not in its pack)
	# 試作313 #2（ユーザー「警察官の帽子が浮いている」、310 #8・303 に続いて3回目）: the cap drawn here from cylinders never sat on
	# the Tripo body's head. 第6章 has had the user's own head and cap on the body cut at the chin since 2026-11-17 (ch6.gd
	# _police): the same officer here, put together the same way
	if ResourceLoader.exists("res://props/police_body.glb"):
		police = Node3D.new(); main.add_child(police)
		var with_head := ResourceLoader.exists("res://props/police_head.glb") and ResourceLoader.exists("res://props/police_body_nohead.glb")
		var pb: Node3D = (load("res://props/police_body_nohead.glb" if with_head else "res://props/police_body.glb") as PackedScene).instantiate(); police.add_child(pb)
		pb.scale = Vector3.ONE * 1.72
		if with_head:
			const CH6 := preload("res://scripts/ch6.gd")
			var ph: Node3D = (load("res://props/police_head.glb") as PackedScene).instantiate(); police.add_child(ph)
			ph.scale = Vector3.ONE * CH6.POLICE_HEAD_K
			ph.position = Vector3(0, 0.978 * 1.72 + 0.04 - 0.667 * CH6.POLICE_HEAD_K, CH6.POLICE_HEAD_Z)
		# 試作315 #2（ユーザー「まだ警察官の帽子が浮いている」、310 #8・313 #2 に続いて4回目）: the Tripo officer faces the model's
		# +Z (toes, nose), not -Z: turned by PI he stood with his back to the hall, and from inside one saw the back of his head with
		# the cap's tall crown over it, a lid off the skull. Turned by -0.2 he faces in
		police.global_transform = Transform3D(Basis(Vector3.UP, -0.2), gp(5.3, -0.95, 0.0))   # facing in, just past the leaf's swing (1.1 m round the hinge at x 4.45)
		police.visible = false
		return
	var path: String = main.BASE + "taiga.glb"
	if not ResourceLoader.exists(path): return
	police = (load(path) as PackedScene).instantiate()
	main.add_child(police)
	police.global_transform = Transform3D(Basis(), gp(FRONT_DOOR[0] - 0.1, FRONT_DOOR[1] - 0.75, 0.0))   # facing in, down the hall
	var ink := StandardMaterial3D.new(); ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; ink.albedo_color = Color(0.01, 0.01, 0.015)
	for mi in police.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = ink; (mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var sks := police.find_children("*", "Skeleton3D", true, false)
	if sks.size() > 0:
		var sk := sks[0] as Skeleton3D
		var ba := BoneAttachment3D.new(); ba.bone_name = "head"; sk.add_child(ba)
		var cap := MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = 0.105; cy.bottom_radius = 0.115; cy.height = 0.09; cap.mesh = cy
		cap.material_override = ink; ba.add_child(cap); cap.position = Vector3(0, 0.15, 0.0)
		var brim := MeshInstance3D.new(); var bm2 := CylinderMesh.new(); bm2.top_radius = 0.13; bm2.bottom_radius = 0.13; bm2.height = 0.012; brim.mesh = bm2
		brim.material_override = ink; ba.add_child(brim); brim.position = Vector3(0, 0.11, 0.05)
	for ap in police.find_children("*", "AnimationPlayer", true, false):
		var a := ap as AnimationPlayer
		var names := a.get_animation_list()
		if names.size() > 0: a.play(names[0]); a.seek(0.0, true); a.pause()
	police.visible = false

func _car_tick(dt: float):
	if car_t < 0.0: return
	car_t += dt
	var k := clampf(car_t / 7.0, 0.0, 1.0); k = 1.0 - pow(1.0 - k, 2.2)       # up the drive, slowing to a stop
	var p := gp(CAR_FROM[0], CAR_FROM[1], CAR_FROM[2]).lerp(gp(CAR_TO[0], CAR_TO[1], CAR_TO[2]), k)
	# it turns up the drive: the lamps swing across the front of the house before they settle on the door
	var aim := gp(lerpf(-1.5, 5.0, k), lerpf(-1.0, 0.4, k), lerpf(0.4, 1.0, k))
	var fw := (aim - p); fw.y = 0.0; fw = fw.normalized()
	var right := fw.cross(Vector3.UP)
	for l in car:
		var lp: Vector3 = p + right * float(l.get_meta("side"))
		l.look_at_from_position(lp, aim + right * float(l.get_meta("side")) * 0.6, Vector3.UP)
		l.light_energy = LAMP_E * smoothstep(0.0, 1.5, car_t)
	car_body.global_transform = Transform3D(Basis.looking_at(fw, Vector3.UP), p + Vector3(0, -0.72, 0) - fw * 2.2)   # its foot on the drive (the lamps 0.72 up)
	car_body.visible = true

# ---------------------------------------------------------------- her print on the door, her feet on the floor
const HAND_SHADER := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;
uniform float fade = 1.0;
varying vec2 q;
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 x) { vec2 i = floor(x); vec2 f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
float cap(vec2 p, vec2 a, vec2 b, float r) { vec2 pa = p - a; vec2 ba = b - a; float t = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0); return 1.0 - length(pa - ba * t) / r; }
void vertex() { q = vec2(UV.x, 1.0 - UV.y) * vec2(0.22, 0.26); }
void fragment() {
	vec2 p = q - vec2(0.11, 0.10);                 // the palm's middle (metres on the leaf)
	float m = 1.0 - length(p / vec2(0.044, 0.05));
	m = max(m, cap(p, vec2(-0.030, 0.035), vec2(-0.040, 0.105), 0.010));   // the fingers, a little spread, the hand flat and pushing
	m = max(m, cap(p, vec2(-0.010, 0.045), vec2(-0.012, 0.128), 0.0105));
	m = max(m, cap(p, vec2(0.012, 0.045), vec2(0.016, 0.122), 0.0105));
	m = max(m, cap(p, vec2(0.031, 0.035), vec2(0.044, 0.094), 0.009));
	m = max(m, cap(p, vec2(0.040, -0.012), vec2(0.078, 0.022), 0.012));     // the thumb
	m = max(m, cap(p, vec2(0.0, -0.02), vec2(0.004, -0.105), 0.016) * 0.8); // where it slid down as the door went
	float n = vn(q * 160.0) * 0.6 + vn(q * 420.0) * 0.4;
	float al = smoothstep(0.0, 0.25, m + (n - 0.5) * 0.55);
	ALBEDO = vec3(0.07, 0.004, 0.004);
	ALPHA = al * fade;
}
"""
func _hand():
	if front_leaf == null: return
	var qm := QuadMesh.new(); qm.size = Vector2(0.22, 0.26)
	var sm := ShaderMaterial.new(); var sh := Shader.new(); sh.code = HAND_SHADER; sm.shader = sh
	hand = MeshInstance3D.new(); hand.mesh = qm; hand.material_override = sm
	hand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; hand.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	# on the hall's side of the narrow window beside the door (its lit glass: the print is a dark hand against the dawn).
	# At eleven Natsuki's palm was on the other side of this glass with every knock (main.gd knocks, door.gd).
	main.add_child(hand)
	hand.global_transform = Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.BACK, -0.12), gp(SIDE_GLASS[0], SIDE_GLASS[1], SIDE_GLASS[2]))
	hand.visible = opened_t >= 0.0

const FOOT_SHADER := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled;
uniform float fade = 1.0;
varying vec2 q;
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 x) { vec2 i = floor(x); vec2 f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
void vertex() { q = (UV - 0.5) * vec2(0.12, 0.28); }
void fragment() {
	float ball = 1.0 - length((q - vec2(0.0, -0.06)) / vec2(0.042, 0.058));   // a sock's print: the ball and the toes
	float heel = 1.0 - length((q - vec2(0.004, 0.085)) / vec2(0.033, 0.04));
	float toes = 1.0 - length((q - vec2(-0.004, -0.112)) / vec2(0.036, 0.022));
	float m = max(max(ball, heel), toes * 0.8);
	float n = vn(q * 150.0) * 0.6 + vn(q * 380.0) * 0.4;
	ALBEDO = vec3(0.15, 0.01, 0.01); ROUGHNESS = 0.4; SPECULAR = 0.5;
	ALPHA = smoothstep(0.0, 0.3, m + (n - 0.5) * 0.7) * fade * 0.9;
}
"""
func _footprint():
	if prints >= 7: return
	var qm := QuadMesh.new(); qm.size = Vector2(0.12, 0.28); qm.orientation = PlaneMesh.FACE_Y
	var sm := ShaderMaterial.new(); var sh := Shader.new(); sh.code = FOOT_SHADER; sm.shader = sh
	sm.set_shader_parameter("fade", 1.0 - prints * 0.13)
	var mi := MeshInstance3D.new(); mi.mesh = qm; mi.material_override = sm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	main.add_child(mi)
	var b := Basis(Vector3.UP, player.yaw)
	mi.global_transform = Transform3D(b, Vector3(player.global_position.x, 0.004, player.global_position.z) + b * Vector3(0.09 * player.foot, 0, 0))
	prints += 1

# ---------------------------------------------------------------- the clock
func _process(dt):
	if not _clock(dt): return
	if not can_stand or stand_t < 0.0: player.move_enabled = false
	while l0 < L0.size() and clock >= float(L0[l0][0]):
		_event0(L0[l0]); l0 += 1
	_blood_tick()
	mio_shadow.global_position = player.global_position; mio_shadow.rotation.y = player.yaw
	_typing(dt)
	_car_tick(dt)
	_knock_tick()
	_silence_tick(dt)
	_call_tick()
	_stand_tick(dt)
	_open_tick(dt)
	if demo0: _demo0(dt)
	if main.note: main.note.visible = false   # the house's settings line is not this chapter's

func _event0(e: Array):
	match e[1]:
		"do": _do0(e[2])
		"note":
			_close_silence0()
			if String(e[2]).contains("車のドア"): Sound.one(self, "car_door", -10.0)
			if demo0: print("SAY %.1f %s" % [clock, e[2]])
			_line_row("", T(e[2]), 26, "note"); cur = {}
		"say":
			_close_silence0()
			_say(e[2], e[3], e[4])

func _do0(what: String):
	if demo0: print("SAY %.1f ＞%s" % [clock, what])
	match what:
		"genoff": _gen_off()
		"car": car_t = 0.0; Sound.one(self, "car_arrive", -6.0)
		"knock":
			for i in 3: knocks0.append(clock + 0.42 * i + (0.06 if i == 2 else 0.0))
			Sound.one(self, "knock", -2.0, gp(FRONT_DOOR[0], FRONT_DOOR[1], FRONT_DOOR[2]))   # sound.gd's own knock follows the door's jump, which a slow movie misses
			main.set_meta("knock_by_scene", true)
		"silence":
			_close_silence0()
			var r = _line_row("澪", "（沈黙）")
			silence0 = {"lb": r[1], "t0": clock}
			cur = {}
		"stand":
			can_stand = true
			note_lb.text = T(String(D.lines("序.立つ")[0]))

# the generator's bulbs go (main.generator(false) would also take the dawn out of the lightmap: at 4:30 it holds both)
func _gen_off():
	main.gen_on = false
	for k in ["lamp_lobby", "lamp_cellar", "lamp_cellarw"]:
		if main.lights.has(k): main.lights[k].visible = false
	for mi in main.S.env_node.find_children("lampshade_*", "MeshInstance3D", true, false):
		var nm := String(mi.name)
		if not (nm.contains("lamp_lobby") or nm.contains("lamp_cellar")): continue
		for i in range(mi.get_surface_override_material_count()):
			var m := mi.get_surface_override_material(i) as StandardMaterial3D
			if m: m.emission_enabled = false; m.albedo_color = m.albedo_color * Color(0.3, 0.3, 0.3, 1.0)
	print("STORY ch0 generator off t=%.1f lights=%s" % [clock, main.lights.keys().filter(func(k): return String(k).begins_with("lamp"))])

# 2026-12-02（ユーザー、試作310「沈黙60秒ごとに、警察官は別の言葉で声をかけてくるように」）: while she says nothing at the
# door, every minute of it he knocks again and says something else (序.呼びかけ, in order; when they are used up, the
# knock alone). Each closes the silence that was running and a new one starts under it
var call_i := 0
func _call_tick():
	if not can_stand or opened_t >= 0.0 or not silence0.has("t0"): return
	if clock - float(silence0.t0) < 60.0: return
	_do0("knock")
	var ls: Array = D.lines("序.呼びかけ")
	if call_i < ls.size():
		var ln := String(ls[call_i]); call_i += 1
		var at := ln.find("：")
		_close_silence0()
		_say(ln.substr(0, at) if at > 0 else "警察官", ln.substr(at + 1) if at > 0 else ln)
	# 2026-12-10（UI の検証「呼びかけが名前だけで字が出ない」）: ＞silence clears cur, which stopped his line before its first letter
	# was typed. The silence under it starts without taking his line away
	var keep := cur; var keep_lb = cur_lb
	_do0("silence")
	if not keep.is_empty(): cur = keep; cur_lb = keep_lb

func _close_silence0():
	if silence0.has("lb"):
		var secs := clock - float(silence0.t0)
		silent_total0 += secs
		if is_instance_valid(silence0.lb): (silence0.lb as Label).text = T("（沈黙・%s秒）") % num(int(secs))
	silence0 = {}

func _silence_tick(dt: float):
	var want := Vector2.ZERO
	if silence0.has("lb") and is_instance_valid(silence0.lb):
		var secs := clock - float(silence0.t0)
		(silence0.lb as Label).text = T("（沈黙・%s秒）") % num(int(secs))
		want = Vector2(-0.85, 0.53) * min(secs * 0.55, 9.0)
	slip0 = want if want.length() > slip0.length() else slip0.move_toward(want, dt * 40.0)
	if main.PRINT_V == 2 and main.riso: main.riso.set_shader_parameter("slip", slip0)

# each knock moves the door a few millimetres in its frame (door.gd's door at eleven does the same)
func _knock_tick():
	if main.door_pivot == null or opened_t >= 0.0 or knocks0.is_empty(): return
	var j := 0.0
	for k in knocks0:
		var dtk: float = clock - float(k)
		if dtk > 0.0 and dtk < 0.6: j += exp(-dtk / 0.07) * sin(dtk * 95.0)
	main.door_pivot.position = door_pos0 + Vector3(0.0, 0.0, 0.010 * j)
	main.door_pivot.rotation.y = door_rest0 + 0.005 * j

func _stand_tick(dt: float):
	if stand_t < 0.0: return
	if stand_t < 1.8:
		stand_t += dt
		var k := smoothstep(0.0, 1.8, stand_t)
		player.eye_height = lerpf(SIT_EYE, STAND_EYE, k)
		mio_shadow.scale = Vector3(1.0, player.eye_height / STAND_EYE, 1.0)
		if stand_t >= 1.8:
			player.move_enabled = true
			_foot("ＷＡＳＤ 歩く　マウス 見る　Ｅ 開ける　　Ｆ１２ 画面の保存　Ｅｓｃ マウス解放")
	if player.foot != last_foot:   # a step: what she walked through goes with her a little way
		last_foot = player.foot
		if player.move_enabled: _footprint()
	if opened_t < 0.0:
		var cam: Camera3D = player.get_node("Head/Camera")
		var to := gp(FRONT_DOOR[0], FRONT_DOOR[1], FRONT_DOOR[2]) - cam.global_position
		var near := Vector2(to.x, to.z).length() < OPEN_REACH and (-cam.global_basis.z).angle_to(to) < deg_to_rad(28.0)
		note_lb.text = T(String(D.lines("序.扉")[0])) if near else ""

func _unhandled_input(e):
	if card4 and card4.visible: return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_W, KEY_UP] and can_stand and stand_t < 0.0:
		_get_up(); return
	var key_e: bool = e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_E
	var click: bool = e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if (key_e or click) and opened_t < 0.0 and stand_t >= 1.8 and note_lb.text != "": _open()

func _get_up():
	stand_t = 0.0; note_lb.text = ""
	print("STORY ch0 stand t=%.1f" % clock)

# ---------------------------------------------------------------- she opens it
func _open():
	if opened_t >= 0.0: return
	_close_silence0()
	opened_t = 0.0; note_lb.text = ""
	Sound.one(self, "door_open", -3.0, gp(FRONT_DOOR[0], FRONT_DOOR[1], FRONT_DOOR[2]))
	player.move_enabled = false
	if hand: hand.visible = true
	door_light.light_color = Color(0.92, 0.94, 1.0)
	print("STORY ch0 open t=%.1f silence=%.0f" % [clock, silent_total0])

func _open_tick(dt: float):
	if opened_t < 0.0: return
	opened_t += dt
	if main.door_pivot:
		# 2026-11-17 夜（ユーザー「扉を開くアニメーションと音が微妙に合ってない」）: door_open.wav is 1.2 s, its latch at 0.6-0.8 s;
		# the door moved from 0.8 s for 3.2 s, after the sound was over. It now gives at the latch and swings within the creak
		var k := clampf((opened_t - 0.62) / 1.9, 0.0, 1.0); k = k * k * (3.0 - 2.0 * k)   # her hand on the glass first, then the door
		main.door_pivot.position = door_pos0
		main.door_pivot.rotation.y = door_rest0 + deg_to_rad(OPEN_DEG) * k * float(main.S.get("door_sign", 1.0))
		door_light.light_energy = 3.0 * k
		for l in car: l.light_energy = LAMP_E + 2.0 * k
		if police: police.visible = opened_t > 0.6
	var A: Array = B("序.あと")
	# the light comes in white; then black, and on the black only her answer (it could not be read over the dawn)
	if opened_t > 5.0: black.color.a = clampf((opened_t - 5.0) / 0.8, 0.0, 1.0)
	if after0 == 0 and opened_t > 1.8:
		after0 = 1; _say(A[0].who, A[0].text, false)
	elif after0 == 1 and opened_t > 6.6:
		after0 = 2; _clear_page(); _say(A[1].who, A[1].text, true)
	elif after0 == 2 and opened_t > 14.5:
		if opened_t > 15.5:
			after0 = 3
			if demo0: print("DEMO ch0 t=%.1f fails=%d" % [clock, DEMO_FAILS])
			if demo0 and "--demoquit" in OS.get_cmdline_user_args() and "--ch0only" in OS.get_cmdline_user_args(): print("DEMO DONE ch0 t=%.1f" % clock); get_tree().quit(); return
			# 第一章: the drive up (scripts/car.gd, 2026-11-20), then the evening. Without it, the evening (main.gd plays 第1章 when the scene asked for is the dusk)
			if ResourceLoader.exists("res://scripts/car.gd"): main.to_chapter("ch1car"); return
			main._save_settings(); main._keep_used(); main.SCENE = "dusk"; get_tree().reload_current_scene()

# check stills: the scene at t seconds, the lines before it on the page
func _jump0(t: float):
	card_t = 0.0
	if card4: card4.visible = false
	while l0 < L0.size() and float(L0[l0][0]) <= t:
		clock = float(L0[l0][0]); _event0(L0[l0]); l0 += 1
		if cur.has("text"): typed = String(cur.text).length(); _type(cur_lb, String(cur.text), int(typed))
	if car_t >= 0.0: car_t = 30.0
	clock = t

# the unattended run: sit through it, get up, round her by the west wall, open the door
const DEMO_PATH := [[4.75, 2.05], [4.85, 1.25], [4.80, 0.75]]   # 2026-11-17 夜: she sits on the door side of Natsuki now. 試作167: round the tripod (x 4.0..4.6, y 1.3..1.9) on its east
func _demo0(dt: float):
	var cam: Camera3D = player.get_node("Head/Camera")
	match dstep:
		0:
			if can_stand and clock > 52.0: _get_up(); dstep = 1
		1:
			if stand_t >= 1.8:
				var path := [[0.0, player.global_position.x, player.global_position.z, rad_to_deg(player.yaw), -10.0]]
				var tt := 0.6
				var prev: Vector3 = player.global_position
				for q in DEMO_PATH:
					var p := gp(q[0], q[1], 0.0)
					tt += prev.distance_to(p) / 0.9 + 0.3
					var d := p - prev
					path.append([tt, p.x, p.z, rad_to_deg(atan2(-d.x, -d.z)), -10.0]); prev = p
				player.auto_path = path; player.auto_t = 0.0
				dwait = tt + 1.0; dstep = 2
		2:
			dwait -= dt
			if dwait <= 0.0:
				player.auto_path = []
				dstep = 3; dwait = 6.0
		3:
			var to := gp(FRONT_DOOR[0], FRONT_DOOR[1], FRONT_DOOR[2]) - cam.global_position
			var k := 1.0 - exp(-dt * 4.0)
			player.yaw = lerp_angle(player.yaw, atan2(-to.x, -to.z), k)
			player.pitch = lerp(player.pitch, asin(clampf(to.normalized().y, -1.0, 1.0)), k)
			dwait -= dt
			if note_lb.text != "": _open(); dstep = 4
			elif dwait <= 0.0:
				print("DEMO FAIL ch0: cannot open the front door t=%.1f at=%s" % [clock, player.global_position]); DEMO_FAILS += 1; dstep = 4; _open()

# 2026-12-10（レビューで採った件 4「序章の最初の画で夏希が見えない」）: the reason was not only the colour. head_to_floor
# put her on y 0, but the hall's floor where she fell is 25 cm higher (a ray down from above lands at 0.25 under every
# bone): she lay under the boards, and the first picture showed bare floor. She is lifted onto the floor found there
# (the blanket is laid after this, on her).
func _clear_of_stair():
	if nsk.has_method("force_update_all_bone_transforms"): nsk.force_update_all_bone_transforms()
	var space := (player as Node3D).get_world_3d().direct_space_state
	var ys: Array = []
	for nm in ["head", "spine_03", "pelvis", "calf_l", "calf_r"]:
		var bi := nsk.find_bone(nm)
		if bi < 0: continue
		var p: Vector3 = nsk.global_transform * nsk.get_bone_global_pose(bi).origin
		var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, 1.3, p.z), Vector3(p.x, -0.5, p.z))
		q.exclude = [(player as CollisionObject3D).get_rid()]
		var hit: Dictionary = space.intersect_ray(q)
		if not hit.is_empty(): ys.append((hit.position as Vector3).y)
	if "--c0map" in OS.get_cmdline_user_args():
		var hp: Vector3 = _nhead()
		for iz in range(-8, 13):
			var row := ""
			for ix in range(-12, 13):
				var x := hp.x + ix * 0.1; var z := hp.z + iz * 0.1
				var q2 := PhysicsRayQueryParameters3D.create(Vector3(x, 1.3, z), Vector3(x, -0.5, z)); q2.exclude = [(player as CollisionObject3D).get_rid()]
				var h2: Dictionary = space.intersect_ray(q2)
				var y: float = (h2.position as Vector3).y if h2 else -9.0
				row += ("." if y < 0.06 else ("#" if y > 1.0 else str(clampi(int(y * 10.0), 0, 9))))
			print("C0MAP z=%+.1f %s" % [iz * 0.1, row])
		for nm in ["head", "spine_03", "pelvis", "calf_l", "foot_r", "hand_l"]:
			var bp: Vector3 = nsk.global_transform * nsk.get_bone_global_pose(nsk.find_bone(nm)).origin
			print("C0MAPB %s dx=%.1f dz=%.1f" % [nm, bp.x - hp.x, bp.z - hp.z])
	if "--c0dbg" in OS.get_cmdline_user_args():
		for gi in (nat as Node).find_children("*", "GeometryInstance3D", true, false):
			var g3 := gi as GeometryInstance3D
			if g3 is MeshInstance3D: print("C0SKEL %s skel=%s node=%s nsk=%s same=%s skin=%s" % [g3.name, str((g3 as MeshInstance3D).skeleton), str((g3 as MeshInstance3D).get_node_or_null((g3 as MeshInstance3D).skeleton)), str(nsk.get_path()), str((g3 as MeshInstance3D).get_node_or_null((g3 as MeshInstance3D).skeleton) == nsk), str((g3 as MeshInstance3D).skin != null)])
			print("C0GEO %s vis=%s tree=%s aabb=%s layers=%d tr=%.2f" % [g3.name, g3.visible, g3.is_visible_in_tree(), str(g3.global_transform * g3.get_aabb()), g3.layers, g3.transparency])
	if ys.is_empty(): return
	ys.sort()
	var fl: float = ys[ys.size() / 2]
	if fl > 0.04 and fl < 0.5:
		nrig.global_position.y += fl
		print("C0 onto the floor: +%.2f" % fl)
