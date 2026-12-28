## ステップ F：第7章「去年の夏」（docs/資料/第7章の設計_2026-11-19.md）。台詞は story/ch7.txt。
## 一年前の合宿を、陽太の目で。誰の証言でもない章：澪＊の行（ページの上の証言）は一つも無く、章のカードに問いも無い。
## main.gd が三つに分けて作る（光が三つあるので、場面を読み直す）：
##   play="ch7"  夕方（dusk の光）       車の窓の自分の顔 → 居間の窓を叩く → 玄関を叩く（澪が開ける）
##   play="ch7n" 21時半（y21 の光）      飲み会。4人と話す。大河と言い合い、外へ。私道を下りて、滑る
##   play="ch7b" 2時（y02 の光）         斜面の下で気がつく → 足を引きずって戻る → 玄関を叩く（開かない）→ 裏へ
## 押すキーはいつも Ｅ。夕方は押せば返ってくる。2時は、押しても音が鳴るだけ。
## 今夜（本編）の物は去年には無い：窓の板、撮影の機材、発電機のコード、ランタン、真琴。_last_year() で隠す。
extends "res://scripts/story.gd"
const Sound = preload("res://scripts/sound.gd")

# ---------------------------------------------------------------- where things are (plan metres: x east, y north from the front wall)
const DOOR := [5.0, 0.0]
const PORCH_Z := -0.02                          # the porch's boards against the hall's floor
const CAR_STAND := [4.84, -8.14]                # beside the car, at its window
const CAR_FACE := [2.95, -0.55]                 # beside the car he faces the living room's window (WIN_AT)
const WIN_X0 := 0.5                             # the living room's two south windows (from outside)
const WIN_X1 := 3.6
const WIN_AT := [2.95, -0.55]                    # where the unattended run stands to slap it
const WIN_Z := 1.25                             # where the palm lands (above the hall's floor)
const TABLE := [1.9, 1.85]                      # the living room's low table
# 試作339（洗い出し 去年の夏 21時半「大河は浅く腰かけ、ソファの縁に腰がのっているだけ」）: his sitting clip (c7/sit_*) puts the
# hips further forward of the rig than Kiryu's: he is set 12 cm further back into the sofa (east)
const SEATS := {"kiryu": [3.1, 2.25], "taiga": [3.22, 1.3]}          # the sofa, facing west (ch2_21.gd)
const SIT := {"kiryu": "talk/sit_b", "taiga": "talk/sit_a"}
const STAND7 := {"natsuki": [1.95, 2.85], "mio": [0.95, 1.25]}
const CHAIRS7 := {"natsuki": [1.15, 2.6], "mio": [0.8, 1.45]}       # 21時半: two of the dining chairs carried in, at the low table's west
const HALL_NAT := [4.55, 2.35]                  # 夕方の扉: Natsuki in the hall behind Mio, the camera up
const HALL_MIO := [5.0, 0.85]                   # Mio, who opens it
const KITCHEN_MIO := [7.3, 6.95]                # 2026-11-29（ユーザー、試作300「窓を叩いたところで澪は陽太の特殊メイクにも気づいている」）: at the window she is not in the room; she is in the kitchen, at the sink
const PARTY_ME := [2.2, 3.15]                   # Yota at the party, just inside the living room
const SIDE_AT := [5.8, -0.78]                  # beside the door on its latch side (seen from outside, the leaf swings out to the west: at 4.2 he stood behind it)
const OUT_AT := [5.0, -0.95]                    # on the porch, the door behind him
const DRIVE := [[5.0, -2.2], [6.4, -5.5], [8.6, -11.0], [10.6, -16.5], [12.4, -21.5]]   # down the drive (the unattended run)
const SLIP_Y := -19.5                           # past this on the drive, the edge gives
const WAKE_AT := [14.2, -20.4]                  # under the drive's shoulder
const BACK_ROUTE := [[12.6, -20.6], [10.6, -16.5], [8.6, -11.0], [6.4, -5.5], [5.0, -2.2], [5.0, -0.75]]
const EAST_ROUTE := [[6.9, -1.9], [10.9, -1.6], [11.6, 1.6]]
const CUT_AT := [11.4, 1.2]                     # round the east corner: the lit window at the back, the slope under his foot
const EYE := 1.6                                # Yota is taller than Mio (1.52)
const KNOCKS_TO_END := 6

var part := ""                 # ch7 | ch7n | ch7b
var stage := ""
var t_stage := 0.0
var card: Control
var card_t := 0.0
var black: ColorRect
var black_a := 0.0
var black_to := 0.0
var black_rate := 1.0
var demo7 := false
var start7 := ""
var dn                         # doors.gd
var door_closed := 0.0
var door_tw: Tween
var rig7: Node3D
var hand_l: Node3D
var hand_r: Node3D
var fill7: OmniLight3D
var door_sky7: Light3D
var mio_sky: OmniLight3D
var door_sky_e := 0.0
var door_sky_looked := false
var look_all := false
var talked7 := {}
var tgt7 := ""
var knocks := 0
var knock_idle := 0.0
var laugh_due := -1.0
var drunk := 0.0               # 0..1
var limp := 0.0                # 0..1
var watch: Node3D
var watch_up := false
var watch_band := []           # the band's materials (_watch_night)
var watch_k := 0.0
var watch_lit := false
var watch_said := false
var seg_mat: StandardMaterial3D
var seg_digits: Array = []
var conte_layer: CanvasLayer
var conte_rows: Array = []
var conte_done := [false, false, false]
var conte_up := false
var loops7 := {}
var said_light := false
var said_moon := false
var hour := 17
var minute := 40
var sec7 := 0.0
var page_clear_t := -1.0

func _ready():
	player = main.player
	mission_top = false   # 試作281: the top left is Mio's (story.gd _update_looks)
	font = Type.say()
	u = get_viewport().get_visible_rect().size.y / 1080.0
	offscreen = []
	_load_story("ch7")
	_page()
	part = String(main.play)
	demo7 = "--demo" in OS.get_cmdline_user_args() or DEMO_HOUSE
	demo_on = demo7
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ch7at="): start7 = a.substr(8)
		if a == "--ch7probe": call_deferred("_probe")
	main.TALK = {}
	main.phones(false)
	_natsuki_cam()
	_c7_libs()
	for e in main.torches:
		if is_instance_valid(e[0]): (e[0] as Node3D).visible = false
	_last_year()
	# the porch lamp's globe is closed round its light (like the cellar bulb, main.gd's list): with its shadow the lamp lit
	# nothing but the fog, and the door right under it was ink (2026-11-19, door2)
	for mi in main.S.env_node.find_children("lampshade_lamp_porch*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_load_mio()
	_lookers()
	if _has("mio"):
		var msk: Skeleton3D = main.S.mio_node.find_children("*", "Skeleton3D", true, false)[0]
		var lm := Look.new(); msk.add_child(lm)
		var fwd := msk.global_basis * Vector3(0, 0, 1); fwd.y = 0.0
		lm.setup(fwd.normalized()); looks["mio"] = lm
	_front_door()
	_black()
	_hands()
	_watch()
	_conte()
	player.eye_height = EYE; player.get_node("Head").position.y = EYE
	match part:
		"ch7": _ready_dusk()
		"ch7n": _ready_night()
		_: _ready_two()
	print("STORY ch7 part=%s start=%s" % [part, start7])

static func _load_story(file: String):
	D.load_all()
	if file in D.FILES or D.blocks.has("@" + file): return
	D.blocks["@" + file] = []
	var p := "res://story/%s.txt" % file
	if not FileAccess.file_exists(p): print("SCRIPT ERROR 台本: no file ", p); return
	var key := ""
	for raw in FileAccess.get_file_as_string(p).split("\n"):
		var ln := String(raw).strip_edges()
		if ln == "" or ln.begins_with("//"): continue
		if ln.begins_with("【") and ln.ends_with("】"): key = ln.substr(1, ln.length() - 2); D.blocks[key] = []
		elif key != "": D.blocks[key].append(String(raw).rstrip(" \t\r"))

# ---------------------------------------------------------------- last year's house
# what is tonight's and not last year's. The boards, the cord and the crew's lanterns are also off in the y times' own
# state (times.py); at dusk (tonight's light, borrowed) they are hidden here
const NOT_YET := ["board_", "gencord", "crew_", "lampshade_lantern_", "tpd_", "vcam_", "lcd", "recled", "fresnel", "fres_lens",
	"barndoor", "yoke", "cscol", "csleg", "tapebox", "cable", "furn_proj", "scan_tape_pack", "scan_stair_snacks", "scan_stair_mugs",
	"ext_slipok_cone", "ext_slipok_crack", "ext_slipok_mark", "reflector"]
func _last_year():
	for mi in main.S.env_node.find_children("*", "MeshInstance3D", true, false):
		var nm := String(mi.name)
		for pre in NOT_YET:
			if nm.begins_with(pre): (mi as Node3D).visible = false; break
	for k in ["makoto"]:
		if main.S.has(k + "_node"):
			(main.S[k + "_node"] as Node3D).visible = false
			if main.S.has(k + "_col"): (main.S[k + "_col"] as Node3D).global_position = Vector3(0, -50, 0)

# 澪の体（export_ch7.py）。4人（main.gd _t20_people）と同じ持ち方：体の glb、歩く、話す、当たり、顔の3枚
func _load_mio():
	if not ResourceLoader.exists("res://assets/dusk/mio.glb") or OS.get_cmdline_user_args().has("--nomio"): return
	main._load_scene("res://assets/dusk/mio.glb", "mio")
	printerr("M f")
	var inst: Node3D = main.S.mio_node
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		var m3 := mi as MeshInstance3D
		m3.extra_cull_margin = 1.0
		m3.layers = 8   # (see door_sky7)
		for i in range(m3.mesh.get_surface_count()):
			var mat := m3.get_active_material(i) as BaseMaterial3D
			if mat != null:
				var d := mat.duplicate() as BaseMaterial3D
				d.cull_mode = BaseMaterial3D.CULL_DISABLED
				m3.set_surface_override_material(i, d)
	var sk: Skeleton3D = inst.find_children("*", "Skeleton3D", true, false)[0]
	for ap in inst.find_children("*", "AnimationPlayer", true, false):
		# (試作231: no "t20/loop" for her: she stands in "talk/idle" from the start, and every clip on one player counts. See NO_WALK7)
		if ResourceLoader.exists("res://assets/dusk/mio_talk.res"): main.lib_set(ap, "talk", _few(load("res://assets/dusk/mio_talk.res"), MIO_USE))
	main._walk_anims("mio", inst)
	if FileAccess.file_exists("res://assets/dusk/ch7.json"):
		var j = JSON.parse_string(FileAccess.get_file_as_string("res://assets/dusk/ch7.json"))
		if j is Dictionary and j.has("walk"): main.WALKJ["mio"] = j.walk
	var col := StaticBody3D.new(); var cs := CollisionShape3D.new(); var cy := CylinderShape3D.new()
	cy.radius = 0.2; cy.height = 1.8; cs.shape = cy; cs.position.y = 0.9; col.add_child(cs); main.add_child(col)
	main.S["mio_col"] = col
	main.set_stand("mio", "talk/idle", 0.0)
	# her face: the surface named mio_face on the head, three pictures
	var head := inst.find_child("mio_head", true, false) as MeshInstance3D
	if head:
		var si := 0
		for i in range(head.get_surface_override_material_count()):
			var mm := head.get_active_material(i)
			if mm != null and String(mm.resource_name).ends_with("_face"): si = i
		var m := (head.get_active_material(si) as StandardMaterial3D).duplicate() as StandardMaterial3D
		head.set_surface_override_material(si, m)
		var tex := {}
		for st in ["open", "closed", "talk"]:
			for ext in ["jpg", "png"]:
				var pj := "res://assets/faces/mio_%s.%s" % [st, ext]
				if ResourceLoader.exists(pj): tex[st] = load(pj) as Texture2D
		if tex.size() != 3 and m.albedo_texture: tex = {"open": m.albedo_texture, "closed": m.albedo_texture}   # (the three pictures are not in the pck: her mouth never moved. What it needs is drawn from the one she wears)
		if tex.has("open"):
			m.albedo_texture = tex.open
			if not "--noshock" in OS.get_cmdline_user_args():
				if not tex.has("talk"): tex["talk"] = _mouth(tex.open, 15.0, 0.0)
				tex["shock"] = _mouth(tex.open, 46.0, 12.0); tex["after"] = _mouth(tex.open, 9.0, 11.0)   # (after: her breath not back yet, the eyes still wide, while she says 「もう」)
			for q in ["talk", "shock", "after"]: if tex.get(q) == null: tex[q] = tex.open
			main.faces["mio"] = {"mat": m, "tex": tex, "next": randf_range(1.0, 4.0), "until": 0.0, "state": "open"}

# 2026-12-26（採点「驚いた直後の澪が無表情」）: the one time her face is seen from the front, as Yota springs out at her, it was the face
# she stands with. The picture of her face is drawn out here (no new file in the pck): the upper lip stays, the lower lip and the
# chin's shade drop, dark between them, the corners come in; the lower lids drop, so the white shows under the iris.
func _mouth(from: Texture2D, drop: float, eyes: float) -> Texture2D:
	var a := from.get_image()
	if a == null or a.get_width() != a.get_height(): print("CH7 mouth: no picture"); return null
	a = a.duplicate() as Image
	if a.is_compressed() and a.decompress() != OK: return null
	a.clear_mipmaps(); a.convert(Image.FORMAT_RGB8)
	var k := a.get_width() / 2048.0; var o := a.duplicate() as Image; var t0 := Time.get_ticks_msec()
	var cx := 980.0; var cy := 1566.0; var hw := 84.0
	for y in range(int(1450 * k), int(1725 * k)):
		for x in range(int(800 * k), int(1160 * k)):
			var px := x / k; var py := y / k; var u := clampf(absf(px - cx) / hw, 0.0, 1.0); var d := drop * sqrt(maxf(1.0 - pow(u, 2.4), 0.0)); var sy := py
			if py > cy: sy = cy if py < cy + d else py - d * clampf(1.0 - (py - cy - d) / 110.0, 0.0, 1.0)
			var sx := px + signf(px - cx) * drop * 0.4 * clampf(1.0 - absf(py - cy) / 90.0, 0.0, 1.0) * clampf(1.0 - absf(absf(px - cx) - hw) / 70.0, 0.0, 1.0)
			var c := _px(a, sx * k, sy * k)
			o.set_pixel(x, y, c.lerp(Color8(38, 14, 14), smoothstep(-3.0, 3.0, py - cy) * smoothstep(-2.0, 2.0, cy + d - py) * smoothstep(0.0, 6.0, d)))
	for e: Vector2 in ([] if eyes <= 0.0 else [Vector2(783, 1292), Vector2(1167, 1290)]):
		for y in range(int((e.y - 14.0) * k), int((e.y + 92.0) * k)):
			for x in range(int((e.x - 92.0) * k), int((e.x + 92.0) * k)):
				var q := eyes * maxf(1.0 - pow((x / k - e.x) / 92.0, 2.0), 0.0); var t := y / k - (e.y - 14.0)
				o.set_pixel(x, y, _px(a, x, y - k * q * (clampf(t / 40.0, 0.0, 1.0) if t < 46.0 + q else clampf(1.0 - (t - 46.0 - q) / 46.0, 0.0, 1.0))))
	o.generate_mipmaps(); print("CH7 mouth %.0f of %d px: %d ms" % [drop, a.get_width(), Time.get_ticks_msec() - t0])
	return ImageTexture.create_from_image(o)
func _px(a: Image, x: float, y: float) -> Color:
	var i := int(x); var j := int(y)
	return a.get_pixel(i, j).lerp(a.get_pixel(i + 1, j), x - i).lerp(a.get_pixel(i, j + 1).lerp(a.get_pixel(i + 1, j + 1), x - i), y - j)
# 2026-12-26（採点「夏希の顔が暗い」、去年の夏の玄関）: behind Mio, the camera up, her face lay in her own fringe's shadow while her jersey
# stood white. What the porch lamp gives back off the hall's wall, on her head alone, from the door's side
func _nat_hall():
	if not _has("natsuki") or "--nathall0" in OS.get_cmdline_user_args(): return
	var l := OmniLight3D.new(); l.name = "nat_hall"; l.light_color = Color(1.0, 0.92, 0.82); l.light_energy = 0.30; l.omni_range = 1.5; l.omni_attenuation = 0.8
	l.shadow_enabled = false; l.light_specular = 0.0; l.light_volumetric_fog_energy = 0.0; l.light_cull_mask = 1 << 15; l.light_bake_mode = Light3D.BAKE_DISABLED
	for q: MeshInstance3D in (main.S.natsuki_node as Node).find_children("*_head", "MeshInstance3D", true, false): q.layers |= 1 << 15
	main._rig_of("natsuki").add_child(l); l.position = Vector3(0.12, 1.30, 0.75)
	_after(30.0, func(): if is_instance_valid(l): l.queue_free())
func _shock(to: String):
	if not main.faces.has("mio") or not main.faces.mio.tex.has("shock"): return
	var f: Dictionary = main.faces.mio
	if to != "": f["held"] = to
	else: f.erase("held")
	if f.mat.next_pass is ShaderMaterial: f.mat.next_pass.set_shader_parameter("tex", f.tex[to] if to != "" else f.tex.open)   # (the drawn lines are the picture's own)

func _has(k: String) -> bool:
	return main.S.has(k + "_node")

func _face(from: Array, to: Array) -> float:
	return atan2(to[0] - from[0], to[1] - from[1])

func _put(k: String, at: Array, yaw: float, z := 0.0):
	if _has(k): main.place_person(k, [at[0] - 4.8, 6.3 - at[1], z], yaw)

func _plan() -> Array:
	return [player.global_position.x + 4.8, player.global_position.z + 6.3]

func _cam() -> Camera3D:
	return player.get_node("Head/Camera")

func _after(sec: float, c: Callable):
	get_tree().create_timer(sec).timeout.connect(c)

# the ground under a plan point (Godot y), by a ray from above; the hall's floor where nothing is hit
func _ground(x: float, y: float) -> float:
	var from := gp(x, y, 6.0); var to := gp(x, y, -40.0)
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.exclude = [player.get_rid()]
	var hit: Dictionary = player.get_world_3d().direct_space_state.intersect_ray(q)
	return float(hit.position.y) if not hit.is_empty() else 0.0

func _stand_at(at: Array, look: Array, pitch_deg := -4.0):
	var gy := _ground(at[0], at[1])
	player.global_position = Vector3(at[0] - 4.8, gy + 0.02, at[1] - 6.3); player.velocity = Vector3.ZERO
	var to := Vector3(look[0] - at[0], 0.0, look[1] - at[1])
	player.yaw = atan2(-to.x, -to.z); player.pitch = deg_to_rad(pitch_deg)

func _probe():
	await get_tree().physics_frame
	await get_tree().physics_frame
	print("C7ME ", _plan(), " y=", player.global_position.y, " eye=", player.eye_height)
	for mi in main.S.env_node.find_children("*", "MeshInstance3D", true, false):
		var nm := String(mi.name).to_lower()
		var gpn: Vector3 = (mi as Node3D).global_position
		if nm.contains("chair") or nm.contains("sofa") or nm.contains("stool") or nm.contains("zabuton") or nm.contains("cushion") or (gpn.x + 4.8 < 4.0 and gpn.z + 6.3 < 4.2 and gpn.z + 6.3 > 0.2 and gpn.y < 1.0 and gpn.x + 4.8 > 0.0 and not nm.begins_with("ext_") and not nm.begins_with("wall")):
			var ab: AABB = (mi as MeshInstance3D).get_aabb()
			print("C7FURN ", mi.name, " plan=(%.2f, %.2f, %.2f) size=(%.2f, %.2f, %.2f) vis=%s" % [gpn.x + 4.8, gpn.z + 6.3, gpn.y, ab.size.x, ab.size.y, ab.size.z, (mi as Node3D).is_visible_in_tree()])
	for l in main.find_children("*", "Light3D", true, false):
		var L := l as Light3D
		if L.visible and L.light_energy > 0.0: print("C7LIGHT ", L.name, " ", L.get_class(), " plan=(%.2f, %.2f, %.2f) e=%.2f" % [L.global_position.x + 4.8, L.global_position.z + 6.3, L.global_position.y, L.light_energy])
	for mi in main.find_children("*", "MeshInstance3D", true, false):
		var M := mi as MeshInstance3D
		if M.is_visible_in_tree() and absf(M.global_position.x + 4.8 - 5.0) < 0.8 and absf(M.global_position.z + 6.3) < 0.8: print("C7MESH ", M.name, " ", M.get_path(), " ", M.global_position)
	for yi in range(0, 17):
		var rowc := "C7CAR y=%.2f:" % (-6.0 - yi * 0.25)
		for xi in range(0, 21): rowc += " %5.2f" % _ground(3.5 + xi * 0.25, -6.0 - yi * 0.25)
		print(rowc)
	for y in range(2, -30, -2):
		var row := "C7GROUND y=%d:" % y
		for x in range(-2, 24, 2): row += " %5.2f" % _ground(float(x), float(y))
		print(row)

# ---------------------------------------------------------------- the front door (this chapter's, not doors.gd's)
func _front_door():
	dn = main.get_node_or_null("Doors")
	if dn:
		for k in dn.doors.keys():
			if dn.doors[k].pivot == main.door_pivot: dn.doors.erase(k)
	main.S.erase("knocks")   # main.gd shakes the door with the 23:00 knocks and holds it at the scene's angle: this chapter moves it itself
	if main.door_pivot:
		door_closed = float(main.S.get("door_rot", 0.0)) - deg_to_rad(float(main.ST.get("front", 0)))
		main.S["door_rot"] = door_closed
		main.door_pivot.rotation.y = door_closed
		main.door_pivot.position = main.S.get("door_rest", main.door_pivot.position)

# the porch's two steps are 11 cm each and square: coming up them from the drive the body stopped at the first (going down
# it only dropped). A ramp over them, unseen
func _porch_ramp():
	# (its plane clears each step's nose: flush with them, the body's round foot met the nose before the ramp lifted it)
	var y0 := -3.0; var y1 := -1.9; var z0 := _ground(5.0, -3.1); var z1 := -0.165
	if z0 > -0.3 or z0 < -0.9: z0 = -0.56
	var run := y1 - y0; var rise := z1 - z0
	var sb := StaticBody3D.new(); var cs := CollisionShape3D.new(); var bx := BoxShape3D.new()
	bx.size = Vector3(1.5, 0.06, Vector2(run, rise).length()); cs.shape = bx; sb.add_child(cs); main.add_child(sb)
	var ang := atan2(rise, run)
	sb.global_position = gp(5.0, (y0 + y1) / 2.0, (z0 + z1) / 2.0) + Vector3(0, -0.03 * cos(ang), 0)
	sb.rotation.x = -ang
	var fl := StaticBody3D.new(); var cf := CollisionShape3D.new(); var bf := BoxShape3D.new()
	bf.size = Vector3(1.5, 0.06, 0.5); cf.shape = bf; fl.add_child(cf); main.add_child(fl)
	fl.global_position = gp(5.0, -1.67, z1 - 0.03)

func _door_to(deg: float, dur: float):
	if main.door_pivot == null: return
	if door_tw and door_tw.is_valid(): door_tw.kill()
	door_tw = create_tween()
	door_tw.tween_property(main.door_pivot, "rotation:y", door_closed + deg_to_rad(deg) * float(main.S.get("door_sign", 1.0)), dur).set_trans(Tween.TRANS_SINE)

func _near_door(r := 1.7) -> bool:
	var p := _plan()
	return p[1] < 0.2 and Vector2(p[0] - DOOR[0], p[1] - DOOR[1]).length() < r

# ---------------------------------------------------------------- black (the cuts between the hours)
func _black():
	var bl := CanvasLayer.new(); bl.layer = 22; add_child(bl)
	black = ColorRect.new(); black.color = Color(0, 0, 0, 0); black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE; bl.add_child(black)

func _fade(to: float, sec: float):
	black_to = to
	if sec <= 0.0: black_a = to; black.color.a = to
	else: black_rate = 1.0 / sec

func _black_tick(dt: float):
	if black_a != black_to:
		black_a = move_toward(black_a, black_to, dt * black_rate); black.color.a = black_a

func _next_part(p: String):
	main.to_chapter(p)
	if main.COVER and is_instance_valid(main.COVER): (main.COVER.get_child(0) as ColorRect).color = Color(0, 0, 0)   # black to black: not the card's paper between

# ---------------------------------------------------------------- sound
func _loop7(name: String, db: float, at = null):
	if "--nosound" in OS.get_cmdline_user_args() or loops7.has(name): return
	var s := Sound.stream(name, true)
	if s == null: return
	var p: Node
	if at is Vector3:
		var p3 := AudioStreamPlayer3D.new(); p3.stream = s; p3.unit_size = 4.0; p3.max_db = 0.0; add_child(p3); p3.global_position = at; p = p3
	else:
		var p2 := AudioStreamPlayer.new(); p2.stream = s; add_child(p2); p = p2
	p.set("volume_db", db); p.call("play")
	loops7[name] = p

func _loop_db(name: String, db: float, sec := 1.0):
	if not loops7.has(name): return
	create_tween().tween_property(loops7[name], "volume_db", db, sec)

func _one(name: String, db := 0.0, at = null):
	if "--nosound" in OS.get_cmdline_user_args(): return
	Sound.one(self, name, db, at)

# 2026-11-19 ユーザーの Mixamo 4：この章だけの動き（export_ch7.py PEOPLE=1 → <名前>_c7.res）。"c7/sit_idle" "c7/sit_laugh" "c7/drink"
# "c7/point" ほか。無い人・無い動きは、前からある動き（talk/sit_a・sit_b）のまま
func _c7_libs():
	for k in ["kiryu", "taiga", "natsuki"]:
		var p := "res://assets/dusk/%s_c7.res" % k
		if not _has(k) or not ResourceLoader.exists(p): continue
		for ap in (main.S[k + "_node"] as Node).find_children("*", "AnimationPlayer", true, false):
			# 試作230（取り込んだ版）：大河の player が14本になり、21時半の始まりで毎回落ちた（画面なしでも）。この章で歩かない2人は歩きの5本を外す
			if k in NO_WALK7 and (ap as AnimationPlayer).has_animation_library("walk"): main.lib_set(ap, "walk", null)
			if not (ap as AnimationPlayer).has_animation_library("c7"):
				var lib: AnimationLibrary = load(p)
				var few := _few(lib, C7_USE[k])
				var mix := _sit_mix(lib, "drink")
				if mix != null and k in NO_WALK7: few.add_animation("sit_drink", mix)   # only the two on the sofa drink (_party_tick)
				main.lib_set(ap, "c7", few)

# Godot 4.4.1 crashes (signal 11, with a window; never headless) when one AnimationPlayer holds many animations: main.gd's
# TALK_CLIPS note (14 crashed every time, five or fewer never). With all ten of Mio's and all nine of the party's it crashed
# at the start of this chapter. So: only the ones this chapter plays, in a new library
const MIO_USE := ["idle", "sit_idle", "sit_laugh", "startle", "react"]
const NO_WALK7 := ["kiryu", "taiga"]   # (_c7_libs) they sit or stand where they are put all chapter: no walk_to
const C7_USE := {"kiryu": ["sit_idle", "sit_laugh"], "taiga": ["sit_idle", "sit_laugh", "point"], "natsuki": ["sit_idle", "sit_laugh"]}
func _few(src: AnimationLibrary, names: Array) -> AnimationLibrary:
	var lib := AnimationLibrary.new()
	for nm in names:
		if src.has_animation(nm): lib.add_animation(nm, src.get_animation(nm))
	return lib

# Mixamo's Drinking stands. For a man on the sofa: its arms, back and head on the sitting clip's hips and legs ("sit_drink")
func _sit_mix(lib: AnimationLibrary, clip: String) -> Animation:
	if not lib.has_animation(clip) or not lib.has_animation("sit_idle"): return null
	# (a new Animation, sampled: taking keys out of the imported one crashed Godot 4.4.1)
	var up: Animation = lib.get_animation(clip); var sit: Animation = lib.get_animation("sit_idle")
	var mix := Animation.new(); mix.length = up.length; mix.loop_mode = Animation.LOOP_NONE
	var n := int(ceil(up.length * 24.0))
	for i in up.get_track_count():
		var ty := up.track_get_type(i)
		if ty != Animation.TYPE_ROTATION_3D and ty != Animation.TYPE_POSITION_3D: continue
		var path := String(up.track_get_path(i)); var low := false
		for w in ["pelvis", "thigh", "calf", "foot", "ball"]:
			if path.contains(w): low = true
		var src := up; var si := i
		if low:
			si = sit.find_track(up.track_get_path(i), ty); src = sit
			if si < 0: continue
		var t := mix.add_track(ty); mix.track_set_path(t, up.track_get_path(i))
		for f in (1 if low else n + 1):
			var tm := minf(float(f) / 24.0, src.length)
			if ty == Animation.TYPE_ROTATION_3D: mix.rotation_track_insert_key(t, tm, src.rotation_track_interpolate(si, tm))
			else: mix.position_track_insert_key(t, tm, src.position_track_interpolate(si, tm))
	return mix

func _ap(k: String) -> AnimationPlayer:
	if not _has(k): return null
	return (main.S[k + "_node"] as Node).find_children("*", "AnimationPlayer", true, false)[0]

func _anim7(k: String, names: Array) -> String:
	var ap := _ap(k)
	if ap == null: return ""
	for n in names:
		if ap.has_animation(n): return n
	return ""

# one movement, then back to how he sat or stood
var busy7 := {}
# 試作360 #33: startled, she goes back on her own feet: the walk played backwards, her chest thrown back over it
func _mio_back(by: Vector3, sec: float):
	main.walkers.erase("mio")
	var rig: Node3D = main._rig_of("mio"); var ap := _ap("mio"); var sk: Skeleton3D = (main.S.mio_node as Node).find_children("*", "Skeleton3D", true, false)[0]
	var bend: Node = load("res://scripts/bend.gd").new(); sk.add_child(bend)
	if ap.has_animation("walk/walk"): ap.play("walk/walk", 0.08, -1.7, true)
	var p0 := rig.global_position; var tw := create_tween()
	tw.tween_property(rig, "global_position", p0 + by, sec).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(bend, "pitch", -0.26, sec * 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(bend, "pitch", 0.0, 0.7).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(bend.queue_free)

func _once7(k: String, names: Array, back: String, hold := 0.0):
	var a := _anim7(k, names)
	if a == "" or busy7.has(k): return
	var ap := _ap(k)
	var dur: float = ap.get_animation(a).length if hold <= 0.0 else hold
	busy7[k] = true
	main.set_stand(k, a, 0.3)
	_after(maxf(0.4, dur - 0.3), func():
		busy7.erase(k)
		if _has(k) and back != "": main.set_stand(k, back, 0.45))

# the party goes on round him: now and then somebody laughs, Kiryu drinks
var amb_t := 5.0
var sit7 := {}
var drink_at := -1.0   # (check only) --drinkat=<s>: no chuckles or sips but one sip of Kiryu's at that time of the party
var party_t := 0.0
func _party_tick(dt: float):
	if stage != "party": return
	party_t += dt
	if drink_at < 0.0:
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--drinkat="): drink_at = float(a.substr(10))
		if drink_at < 0.0: drink_at = 0.0
	if drink_at > 0.0:
		if party_t >= drink_at and party_t - dt < drink_at and sitposes.has("kiryu"): sitposes.kiryu.drink()
		return
	amb_t -= dt
	if amb_t > 0.0: return
	amb_t = randf_range(5.0, 9.0)
	var who: Array = []
	for k in sit7:
		if k != talk_with and not busy7.has(k): who.append(k)
	if who.is_empty(): return
	var k: String = who[randi() % who.size()]
	if k == "kiryu" and sitposes.has(k) and randf() < 0.5: sitposes[k].drink()   # 2026-12-28 (sitpose.gd): the can he holds, to his mouth
	elif k in ["kiryu", "taiga"] and not sitposes.has(k) and randf() < 0.5 and _anim7(k, ["c7/sit_drink"]) != "": _once7(k, ["c7/sit_drink"], sit7[k])
	else:
		if sitposes.has(k): sitposes[k].laugh()
		else: _once7(k, ["c7/sit_laugh", "talk/sit_laugh"], sit7[k], 3.6)
		_one("c7_chuckle", -16.0, main._rig_of(k).global_position + Vector3(0, 1.0, 0))

# 2026-12-28（「人物の作りを背景の画に追いつかせる」、380 のレビュー「膝に手を置いて座っていて、飲んでいるように見えない」）: the two
# on the sofa sit as the user's photos do (sitpose.gd): Kiryu back in it with a can on his lap, Taiga forward over his knees
var sitposes := {}
func _party_pose():
	if not _has("kiryu") or not _has("taiga"): return
	var mats := {"kiryu": Color(0.12, 0.3, 0.5), "taiga": Color(0.8, 0.36, 0.2)}
	for k in ["kiryu", "taiga"]:
		var sk: Skeleton3D = (main.S[k + "_node"] as Node).find_children("*", "Skeleton3D", true, false)[0]
		var m := StandardMaterial3D.new(); m.albedo_color = mats[k]; m.roughness = 0.35; m.metallic = 0.3
		var sp: Node = load("res://scripts/sitpose.gd").put_on(sk, "lean" if k == "kiryu" else "fore", main._rig_of("taiga" if k == "kiryu" else "kiryu"), m, main)
		if sp != null: sitposes[k] = sp

# Natsuki shoots hand-held (七.夏希「手持ちで撮れてた」): the small camcorder (props/minicam.glb, story.gd _fixed_cam's model) where
# her phone is in 2026, in the hand that the 20:00 stand holds up. At the party it lies on the low table
var nat_cam: Node3D
var nat_do: Node = null
func _natsuki_cam():
	if not _has("natsuki") or not ResourceLoader.exists("res://props/minicam.glb"): return
	# 2026-12-22: it was hung from a node named nphone, which the 20:00 rig does not have (its phone is natsuki_t20phone): there
	# was no camera at all, and she stood with an empty hand before her face. It goes in the hand that held the phone, and
	# natcam.gd does what she does with it
	var ba: BoneAttachment3D = null
	for b in (main.S.natsuki_node as Node3D).find_children("*", "BoneAttachment3D", true, false):
		if b.find_child("torch", true, false): ba = b
	if ba == null: print("STORY ch7 natsuki: no phone hand"); return
	nat_cam = (load("res://props/minicam.glb") as PackedScene).instantiate()
	for mi in nat_cam.find_children("*", "MeshInstance3D", true, false): (mi as MeshInstance3D).gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	nat_cam.visible = false; main.add_child(nat_cam)
	var sk := ba.get_parent() as Skeleton3D
	nat_do = load("res://scripts/natcam.gd").new(); nat_do.name = "natcam"
	nat_do.side = "l" if ba.bone_name.ends_with("_l") else "r"
	var rc: Node = load("res://scripts/reach.gd").new(); rc.name = "natcam_arm"; rc.side = nat_do.side; rc.w = 0.0
	nat_do.arm = rc; nat_do.cam = nat_cam; sk.add_child(nat_do); sk.add_child(rc)
	nat_do.friend = gp(SEATS.kiryu[0], SEATS.kiryu[1], 1.15)
	print("STORY ch7 natsuki camera in hand_", nat_do.side)

func _nat_cam_up(on: bool):
	if nat_cam: nat_cam.visible = on
	if _has("natsuki"): main.set_stand("natsuki", "t20/loop" if on else "talk/idle", 0.4)

# Natsuki and Mio sit on two of the dining room's chairs (the user's Tripo chair, props/ch7_chair.glb: its base at 0, its front
# toward +Z, .9 of its size as in furnish.py). Whoever has no sitting clip yet stands where the chair would be
var party_seated := {}
func _party_chairs():
	if not ResourceLoader.exists("res://props/ch7_chair.glb"): return
	for k in CHAIRS7:
		if not _has(k): continue
		if _anim7(k, ["c7/sit_idle", "talk/sit_idle", "talk/sit_a"]) == "": continue
		var at: Array = CHAIRS7[k]
		var ch: Node3D = (load("res://props/ch7_chair.glb") as PackedScene).instantiate(); main.add_child(ch)
		ch.scale = Vector3.ONE * 0.9
		ch.global_position = gp(at[0], at[1], 0.0)
		var to := gp(TABLE[0], TABLE[1], 0.0) - ch.global_position
		ch.rotation.y = atan2(to.x, to.z)
		for mi in ch.find_children("*", "MeshInstance3D", true, false): (mi as MeshInstance3D).gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		party_seated[k] = true

# the party's table: cans, paper cups, a bag of snacks, a plate, the big bottle. Plain shapes in the print's three inks
func _party_props():
	var q := PhysicsRayQueryParameters3D.create(gp(TABLE[0], TABLE[1], 1.2), gp(TABLE[0], TABLE[1], -0.5))
	q.exclude = [player.get_rid()]
	var hit: Dictionary = player.get_world_3d().direct_space_state.intersect_ray(q)
	var top: float = float(hit.position.y) if not hit.is_empty() else 0.38
	if top < 0.2 or top > 0.6: top = 0.38
	var root := Node3D.new(); root.name = "party7"; main.add_child(root); root.global_position = Vector3(TABLE[0] - 4.8, top, TABLE[1] - 6.3)
	var mat := func(c: Color, rough := 0.5, metal := 0.0) -> StandardMaterial3D:
		var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = rough; m.metallic = metal; return m
	var put := func(mesh: Mesh, m: Material, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
		var mi := MeshInstance3D.new(); mi.mesh = mesh; mi.material_override = m; root.add_child(mi)
		mi.position = pos; mi.rotation_degrees = rot; mi.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC; return mi
	var can := CylinderMesh.new(); can.top_radius = 0.031; can.bottom_radius = 0.033; can.height = 0.122; can.radial_segments = 20
	var lid := CylinderMesh.new(); lid.top_radius = 0.026; lid.bottom_radius = 0.031; lid.height = 0.006; lid.radial_segments = 20
	var silver := mat.call(Color(0.78, 0.78, 0.76), 0.3, 0.7) as StandardMaterial3D
	var inks := [Color(0.82, 0.8, 0.74), Color(0.12, 0.3, 0.5), Color(0.8, 0.36, 0.2), Color(0.82, 0.8, 0.74), Color(0.1, 0.22, 0.2), Color(0.8, 0.36, 0.2), Color(0.12, 0.3, 0.5)]
	# (x east, z south) on the table's top, metres from its middle; the last two have fallen
	var cans := [[-0.16, -0.22, 0], [0.12, -0.3, 0], [0.17, 0.05, 0], [-0.05, 0.27, 0], [0.2, 0.34, 0], [-0.2, 0.1, 1], [0.02, -0.08, 1]]
	for i in cans.size():
		var c: Array = cans[i]; var m := mat.call(inks[i], 0.35, 0.3) as StandardMaterial3D
		if int(c[2]) == 0:
			put.call(can, m, Vector3(c[0], 0.061, c[1])); put.call(lid, silver, Vector3(c[0], 0.125, c[1]))
		else:
			put.call(can, m, Vector3(c[0], 0.033, c[1]), Vector3(90, 35.0 + 70.0 * i, 0))
	var cup := CylinderMesh.new(); cup.top_radius = 0.037; cup.bottom_radius = 0.026; cup.height = 0.088; cup.radial_segments = 18
	var paper := mat.call(Color(0.93, 0.91, 0.85), 0.8) as StandardMaterial3D
	for c in [[-0.08, -0.38], [0.24, -0.14], [-0.22, 0.36]]: put.call(cup, paper, Vector3(c[0], 0.044, c[1]))
	# the plate, what is left on it
	var plate := CylinderMesh.new(); plate.top_radius = 0.115; plate.bottom_radius = 0.09; plate.height = 0.014; plate.radial_segments = 28
	put.call(plate, paper, Vector3(0.0, 0.007, 0.12))
	var bean := CapsuleMesh.new(); bean.radius = 0.008; bean.height = 0.05
	var green := mat.call(Color(0.35, 0.5, 0.3), 0.7) as StandardMaterial3D
	for i in 7: put.call(bean, green, Vector3(0.05 * cos(i * 2.4) * (0.4 + 0.1 * i), 0.022, 0.12 + 0.05 * sin(i * 2.4) * (0.4 + 0.1 * i)), Vector3(90, i * 53.0, 0))
	# the snack bag, torn open and lying
	var bag := BoxMesh.new(); bag.size = Vector3(0.17, 0.035, 0.24)
	put.call(bag, mat.call(Color(0.8, 0.36, 0.2), 0.45), Vector3(-0.24, 0.02, -0.12), Vector3(0, 24, 4))
	var bag2 := BoxMesh.new(); bag2.size = Vector3(0.11, 0.004, 0.1)
	put.call(bag2, mat.call(Color(0.93, 0.91, 0.85), 0.6), Vector3(-0.24, 0.04, -0.12), Vector3(0, 24, 4))
	# the big bottle (a 4-litre plastic one, the kind a film crew buys), and its cap beside it
	var bot := CylinderMesh.new(); bot.top_radius = 0.07; bot.bottom_radius = 0.075; bot.height = 0.26; bot.radial_segments = 24
	var neck := CylinderMesh.new(); neck.top_radius = 0.02; neck.bottom_radius = 0.065; neck.height = 0.07; neck.radial_segments = 24
	var glass := mat.call(Color(0.5, 0.62, 0.66), 0.15) as StandardMaterial3D
	put.call(bot, glass, Vector3(0.22, 0.13, -0.42)); put.call(neck, glass, Vector3(0.22, 0.295, -0.42))
	var lab := CylinderMesh.new(); lab.top_radius = 0.0755; lab.bottom_radius = 0.0755; lab.height = 0.11; lab.radial_segments = 24
	put.call(lab, paper, Vector3(0.22, 0.14, -0.42))
	# Natsuki's camcorder, put down for the night
	if ResourceLoader.exists("res://props/minicam.glb"):
		var cam: Node3D = (load("res://props/minicam.glb") as PackedScene).instantiate(); root.add_child(cam)
		cam.position = Vector3(-0.02, 0.1, 0.42); cam.rotation_degrees = Vector3(0, 200, 0)

# ================================================================ 夕方
func _ready_dusk():
	_car7()
	hour = 17; minute = 40
	var c: Array = D.lines("七.カード")
	card = main.make_card(self, [[c[0], 46, 40], [c[1], 150, 90], ["", 36, 0]], Type.card())   # the third row (the question) is left empty
	card_t = 2.75
	stage = "card"
	if start7 != "": card_t = 0.3
	for k in SEATS:
		_put(k, SEATS[k], _face(SEATS[k], [1.0, SEATS[k][1]])); main.set_stand(k, SIT[k], 0.0)
	_put("natsuki", STAND7.natsuki, _face(STAND7.natsuki, TABLE)); _nat_cam_up(true)
	_put("mio", KITCHEN_MIO, _face(KITCHEN_MIO, [7.3, 7.8]))
	_loop7("c7_higurashi", -14.0)
	call_deferred("_place_dusk")

func _place_dusk():
	await get_tree().physics_frame
	await get_tree().physics_frame
	_porch_ramp()
	_stand_at(CAR_STAND, CAR_FACE, 0.0)
	player.eye_height = EYE; player.get_node("Head").position.y = EYE
	player.pitch = deg_to_rad(-12.0)
	if "--ch7trace" in OS.get_cmdline_user_args(): print("C7ME ", _plan(), " y=", player.global_position.y, " eye=", player.eye_height, " cam=", _cam().global_position)

# 2026-11-19（ユーザー「ここ陽太を映す必要はある？」）: no face in the car's window (a flat picture read as a sticker on
# the glass). The make-up is in his hands: blood and latex wounds on them (export_mio_arms.py WHO=yota, makeup()), and the
# chapter opens on them held up, backs to him, in the low sun
const LOOK_HANDS := [Vector3(-0.11, -0.04, -0.29), Vector3(80, -10, 12), Vector3(0.10, -0.06, -0.31), Vector3(76, 12, -16)]
func _look_hands(on: bool):
	if on:
		_hand_to(hand_l, LOOK_HANDS[0], LOOK_HANDS[1], 0.9); _hand_to(hand_r, LOOK_HANDS[2], LOOK_HANDS[3], 1.1)
		_curl_to(hand_l, 0.35, 0.9); _curl_to(hand_r, 0.2, 1.1)
		# he turns the right one over once, slowly, as if checking the work
		_after(2.6, func():
			if stage == "hands": _hand_to(hand_r, LOOK_HANDS[2] + Vector3(0.02, 0.02, 0), LOOK_HANDS[3] + Vector3(0, 0, -55), 1.2))
	else:
		_hand_away(hand_l, 0.6); _hand_away(hand_r, 0.7)
		create_tween().tween_property(player, "pitch", deg_to_rad(-4.0), 0.8).set_trans(Tween.TRANS_SINE)

func _begin(st: String):
	stage = st; t_stage = 0.0
	print("STORY ch7 %s t=%.1f" % [st, t_now])
	if "--ch7trace" in OS.get_cmdline_user_args():
		for l in main.find_children("*", "Light3D", true, false):
			var L := l as Light3D
			if L.visible and L.light_energy > 0.0 and absf(L.global_position.x + 4.8 - 5.0) < 1.5 and absf(L.global_position.z + 6.3) < 2.5: print("C7LIGHT ", L.name, " ", L.get_class(), " plan=(%.2f, %.2f, %.2f) e=%.2f mask=%d" % [L.global_position.x + 4.8, L.global_position.z + 6.3, L.global_position.y, L.light_energy, L.light_cull_mask], " doorsky=", main.lights.get("doorsky") == L)
		if main.door_pivot: print("C7DOOR rot=%.3f closed=%.3f" % [main.door_pivot.rotation.y, door_closed])
	match st:
		"hands":
			_start(B("七.夕方"))
		"to_window":
			_look_hands(false)
			_set_mission(String(D.lines("七.夕方")[-1]).substr(1))
		"to_door":
			if nat_do: nat_do.low = false
			if _has("natsuki"): main.walk_to("natsuki", [[2.9, 3.2, 0.0], [3.55, 3.75, 0.0], [HALL_NAT[0], HALL_NAT[1], 0.0]], Callable(), _face(HALL_NAT, DOOR))
			# (the one who was told goes for her: she comes from the kitchen, round by the hall, knowing nothing)
			if _has("mio"): main.walk_to("mio", [[6.5, 6.45, 0.0], [5.0, 6.35, 0.0], [4.6, 5.4, 0.0], [4.6, 2.6, 0.0], [HALL_MIO[0], HALL_MIO[1], -0.18]], Callable(), _face(HALL_MIO, DOOR))
		"party":
			_start(B("七.夜"))
		"outside":
			_start(B("七.外"))
		"wake":
			_start(B("七.下"))
		"door2":
			pass
		"to_back":
			_back_porch()

# ================================================================ 21時半
func _ready_night():
	_car7()
	hour = 21; minute = 30
	for k in SEATS:
		sit7[k] = _anim7(k, ["c7/sit_idle", SIT[k]])
		_put(k, SEATS[k], _face(SEATS[k], [1.0, SEATS[k][1]])); main.set_stand(k, sit7[k], 0.0)
	_party_chairs()
	for k in CHAIRS7:
		var at: Array = CHAIRS7[k] if party_seated.has(k) else STAND7[k]
		if party_seated.has(k): sit7[k] = _anim7(k, ["c7/sit_idle", "talk/sit_idle", "talk/sit_a"])
		_put(k, at, _face(at, TABLE)); main.set_stand(k, sit7[k] if party_seated.has(k) else "talk/idle", 0.0)
	_party_light()
	player.global_position = gp(PARTY_ME[0], PARTY_ME[1], 0.0)
	var to := Vector3(TABLE[0] - PARTY_ME[0], 0.0, TABLE[1] - PARTY_ME[1])
	player.yaw = atan2(-to.x, -to.z); player.pitch = deg_to_rad(-8.0)
	_fade(1.0, 0.0); _fade(0.0, 1.8)
	_loop7("c7_crickets", -18.0)
	call_deferred("_party_props")
	call_deferred("_party_pose")
	drunk = 0.35
	if start7 == "out": call_deferred("_go_out_now")
	else: _begin("party")

# The room is lit (the mains), but the night print leaves the four as flat ink: the walls carry the baked light, people only
# what a lamp throws on them straight, and the stand lamp is behind the sofa. The lit ceiling's share for people alone
# (their meshes also on layer 32; Mio's are on 8, see door_sky7): faces read round the table, the room's print stays
var party7: OmniLight3D; var party7b: OmniLight3D
func _party_light():
	for k in ["kiryu", "taiga", "natsuki"]:
		if not _has(k): continue
		for mi in (main.S[k + "_node"] as Node).find_children("*", "MeshInstance3D", true, false): (mi as MeshInstance3D).layers |= 32
	party7 = OmniLight3D.new(); party7.light_color = Color(1.0, 0.86, 0.68); party7.light_energy = 0.9
	party7.omni_range = 4.2; party7.omni_attenuation = 0.8; party7.shadow_enabled = false; party7.light_specular = 0.05
	party7.light_cull_mask = 32 | 8; party7.light_bake_mode = Light3D.BAKE_DISABLED
	main.add_child(party7); party7.global_position = gp(TABLE[0] + 0.3, TABLE[1] + 0.1, 2.05)
	# 見直し2回目（別の担当「桐生の顔に目も鼻も口もない」）: who looks down at the table had only that light on his crown: the table top's share, from below
	party7b = party7.duplicate(); party7b.light_energy = 0.55; party7b.omni_range = 2.6; main.add_child(party7b); party7b.global_position = gp(TABLE[0] + 0.1, TABLE[1] + 0.1, 0.72)

func _talk_target() -> String:
	if stage != "party" or mode != FREE: return ""
	var eye: Vector3 = _cam().global_position; var fwd: Vector3 = -_cam().global_basis.z
	var best := ""; var bd := 0.8
	for k in ["kiryu", "natsuki", "mio", "taiga"]:
		var at: Array = SEATS.get(k, STAND7.get(k, [0, 0]))
		var hh := 1.2 if (STAND7.has(k) and not party_seated.has(k)) else 0.95
		var pos := gp(at[0], at[1], hh)
		if _has(k): pos = main._rig_of(k).global_position + Vector3(0, hh, 0)
		var to := pos - eye
		if to.length() > 2.6: continue
		var c := fwd.dot(to.normalized())
		if c > bd: bd = c; best = k
	return best

const NAME7 := {"kiryu": "桐生", "natsuki": "夏希", "mio": "澪", "taiga": "大河"}
func _talk_to(k: String):
	if k == "": return
	if talked7.has(k) and k != "taiga": return
	talked7[k] = true
	if "--ch7trace" in OS.get_cmdline_user_args():
		for kk in ["kiryu", "natsuki", "mio", "taiga"]:
			if _has(kk): print("C7WHO ", kk, " rig=", main._rig_of(kk).global_position, " node=", (main.S[kk + "_node"] as Node3D).global_position)
		print("C7ME ", _plan(), " y=", player.global_position.y, " pitch=", rad_to_deg(player.pitch), " cam=", _cam().global_position, " camrot=", _cam().global_rotation_degrees)
	talk_with = k
	_start(B("七." + NAME7[k]))

func _go_out_now():
	stage = "going"; script_q.clear(); mode = FREE
	_fade(1.0, 0.9)
	_after(1.2, func():
		hour = 23; minute = 10
		look_all = false
		_stand_at(OUT_AT, [5.0, -8.0], -3.0)
		main.door_pivot.rotation.y = door_closed
		_one("door_close", -6.0)
		_loop_db("c7_crickets", -9.0, 0.5)
		_loop7("c7_party", -15.0, gp(2.0, 0.2, 1.2))
		drunk = 1.0
		_fade(0.0, 1.4)
		_begin("outside"))

func _slip_now():
	if stage != "outside": return
	stage = "slip"; t_stage = 0.0
	_start(B("七.滑る"))

# ================================================================ 2時
func _ready_two():
	_car7()
	hour = 1; minute = 50
	for k in ["kiryu", "taiga", "natsuki", "mio"]:
		if _has(k):
			main._rig_of(k).visible = false
			if main.S.has(k + "_col"): (main.S[k + "_col"] as Node3D).global_position = Vector3(0, -50, 0)
	_fade(1.0, 0.0)
	_loop7("c7_crickets", -9.0)
	limp = 1.0
	call_deferred("_place_two")

func _place_two():
	await get_tree().physics_frame
	await get_tree().physics_frame
	_porch_ramp()
	match start7:
		"door2":
			_stand_at([5.0, -2.4], DOOR, 0.0); _fade(0.0, 0.5); hour = 2; minute = 4; _begin("door2"); _set_mission("戻る")
		"back":
			_stand_at([5.0, -0.9], DOOR, 0.0); _fade(0.0, 0.5); hour = 2; minute = 7; knocks = KNOCKS_TO_END; _door_end()
		"ravine": _ravine()   # (check stills)
		_:
			_stand_at(WAKE_AT, [WAKE_AT[0] - 3.0, WAKE_AT[1] + 2.0], 38.0)
			player.eye_height = 0.4; player.get_node("Head").position.y = 0.4
			_begin("wake")

func _eye_to(h: float, dur: float):
	create_tween().tween_method(func(v: float): player.eye_height = v; player.get_node("Head").position.y = v, player.eye_height, h, dur).set_trans(Tween.TRANS_SINE)

func _knock2():
	if mode != FREE or stage != "door2": return
	knocks += 1; knock_idle = 0.0
	if knocks <= 3:
		_start(B("七.扉二." + ["一", "二", "三"][knocks - 1]))
	else:
		_do("knock_real")
		if knocks >= KNOCKS_TO_END: _after(2.2, _door_end)

func _door_end():
	if stage == "door_end" or (stage != "door2" and start7 != "back"): return
	stage = "door_end"
	_start(B("七.扉二.終わり"))

# ================================================================ what the lines set off
func _do(what: String):
	if _flag_do(what): return   # 2026-11-20 the night's record (story.gd FLAG_DOS)
	print("STORY ch7 do %s t=%.1f" % [what, t_now])
	match what:
		"hands":
			_look_hands(true)
		"window_slap":
			_slap()
			_once7("mio", ["talk/react", "talk/startle"], "talk/idle")
			look_all = true
			if _has("taiga"):
				var rig: Node3D = main._rig_of("taiga"); var p0 := rig.global_position
				var tw := create_tween()
				tw.tween_property(rig, "global_position", p0 + Vector3(0.22, 0, 0), 0.18)
				tw.parallel().tween_property(rig, "rotation:x", deg_to_rad(-9.0), 0.18)
				tw.tween_interval(0.9)
				tw.tween_property(rig, "global_position", p0, 0.8).set_trans(Tween.TRANS_SINE)
				tw.parallel().tween_property(rig, "rotation:x", 0.0, 0.8)
			if nat_do: nat_do.low = true   # 「撮ってない！」: the camera is down at her chest as she turns to the window
			if _has("natsuki"):
				var nr: Node3D = main._rig_of("natsuki")
				var me := _plan(); var at := [nr.global_position.x + 4.8, nr.global_position.z + 6.3]
				create_tween().tween_property(nr, "rotation:y", nr.rotation.y + wrapf(_face(at, me) - nr.rotation.y, -PI, PI), 0.5)
			conte_done[0] = true; _conte_fill()
		"knock_play":
			_knock_hand(true); _one("knock", -2.0, gp(DOOR[0], DOOR[1], 1.2))
		"door_open":
			# the door swings out: he steps to its latch side, out of the doorway's sight, and
			# waits. She opens it and leans out to look for him
			var side := gp(SIDE_AT[0], SIDE_AT[1], 0.0); side.y = player.global_position.y
			# 試作232（全体レビュー2・8「廊下の正面」「字幕2行が顎に重なる」）: he looked through the door down the hall, and her face
			# came to the foot of the picture under the lines. He looks to where she will lean out, a little under her face: the
			# face above the middle, the hall at a slant behind her
			var to := gp(DOOR[0] - 0.05, 0.18, 1.18) - Vector3(side.x, side.y + EYE, side.z)
			var tw := create_tween().set_parallel(true)
			tw.tween_property(player, "global_position", side, 0.7).set_trans(Tween.TRANS_SINE)
			tw.tween_property(player, "yaw", player.yaw + wrapf(atan2(-to.x, -to.z) - player.yaw, -PI, PI), 0.8).set_trans(Tween.TRANS_SINE)
			tw.tween_property(player, "pitch", asin(clampf(to.normalized().y, -1.0, 1.0)), 0.8)
			player.velocity = Vector3.ZERO
			_after(0.9, func():
				_one("door_open", -4.0, gp(DOOR[0], DOOR[1], 1.0))
				_door_to(82.0, 0.7)
				if _has("mio"):
					# 2026-12-25（ユーザー、試作360 #33「この直前、澪がスライドして移動する。変」）: her body was moved to the step standing still. She walks it
					# (0.67 m: two short steps), and turns to him from the waist as she looks for him (試作333: never the long way round)
					_after(0.35, func(): main.walk_to("mio", [[DOOR[0] - 0.03, 0.24, -0.18]], Callable(), _face([DOOR[0], 0.24], SIDE_AT))))
			talk_with = "mio"
		"lunge":
			_lunge(); _nat_hall(); _shock("shock"); _after(2.4, func(): _shock("after")); _after(8.0, func(): _shock(""))
			# 2026-11-29（ユーザー、試作300「澪、驚く瞬間ターンしてる。変」）: the startle clip turns her on the spot. Only the small
			# step back of react, facing him as she stands
			_after(0.45, func(): _once7("mio", ["talk/react"], "talk/idle"))   # (after her two steps back: _mio_back)
			conte_done[1] = true; _conte_fill()
		"fade_out":
			stage = "fade"; script_q.clear(); mode = FREE
			_set_mission("")
			_fade(1.0, 1.6)
			_after(3.4, func():
				if demo7 and "--ch7only" in OS.get_cmdline_user_args(): print("DEMO DONE ch7 dusk"); get_tree().quit(); return
				DEMO_HOUSE = demo7
				_next_part("ch7n"))
		"night":
			pass
		"point":
			# Taiga is up off the sofa and jabs a finger at him; when Kiryu stops them he sinks back. (The clip stands at the
			# rig's own place, which for a sitting man is the seat: he comes forward of it as he rises)
			if _anim7("taiga", ["c7/point"]) != "" and not busy7.has("taiga"):
				var rig: Node3D = main._rig_of("taiga"); var p0 := rig.global_position
				if sitposes.has("taiga"):   # (sitpose.gd) up off the sofa: as the clip stands him; sat again, as the photo
					sitposes.taiga.off(0.25)
					_after(4.2, func(): sitposes.taiga.back_on())
				_once7("taiga", ["c7/point"], sit7.get("taiga", SIT.taiga), 3.4)
				# 試作281（ユーザー「これ、大河は陽太に向かって怒る」）: he turns on Yota (the player) as he rises, and points at him
				var to: Vector3 = player.global_position - p0; to.y = 0.0
				var y0 := rig.rotation.y
				var y1 := y0 + wrapf(atan2(to.x, to.z) - y0, -PI, PI)
				# 試作333 の感想（ユーザー「大河の足がソファにめり込んでる」）: 0.42 m toward Yota left his shins in the seat's front. He
				# comes off the sofa the way it faces (west), clear of its front (0.65 m), and turns on Yota there
				var step := Vector3(-0.65, 0, 0)
				var tw := create_tween()
				tw.tween_property(rig, "global_position", p0 + step, 0.45).set_trans(Tween.TRANS_SINE)
				tw.parallel().tween_property(rig, "rotation:y", y1, 0.45).set_trans(Tween.TRANS_SINE)
				tw.tween_interval(2.5)
				tw.tween_property(rig, "global_position", p0, 0.6).set_trans(Tween.TRANS_SINE)
				tw.parallel().tween_property(rig, "rotation:y", y0, 0.6).set_trans(Tween.TRANS_SINE)
		"go_out":
			_go_out_now()
		"outside":
			pass
		"slip":
			_one("c7_slip", -3.0)
			var cam := _cam()
			var tw := create_tween().set_parallel(true)
			tw.tween_property(cam, "rotation:z", deg_to_rad(-38.0), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_property(cam, "position:y", -0.75, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_property(player, "pitch", deg_to_rad(28.0), 0.45)
			_after(0.5, func():
				_fade(1.0, 0.0)   # a cut, not a fade
				_loop_db("c7_party", -60.0, 0.1)
				_one("body_fall", -4.0))
			_after(4.2, func():
				DEMO_HOUSE = demo7
				_next_part("ch7b"))
		"wake":
			_fade(0.0, 4.0)
			# 2026-12-25（ユーザー、試作360 #35「アイレベルが低く感じる」）: he stood up to 1.48 m, under Mio's own eye. His own height now, the dip on the bad foot less
			_after(5.0, func(): _eye_to(EYE, 2.6); create_tween().tween_property(player, "pitch", deg_to_rad(-6.0), 2.6).set_trans(Tween.TRANS_SINE))
		"watch":
			watch_said = true
			_watch_show(true); _after(3.2, func(): if not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT): _watch_show(false))
		"knock_real":
			_knock_hand(false); _one("knock_weak" if knocks > 3 else "knock", -3.0, gp(DOOR[0], DOOR[1], 1.2))
		"inside_voices":
			_one("c7_voices", -13.0, gp(2.6, 0.9, 1.2))
		"inside_laugh":
			_one("c7_laugh", -12.0, gp(2.6, 0.9, 1.2))
		"conte_add":
			conte_done[2] = true
			_conte_fill(true)
			_conte_show(true)
			_after(0.6, func(): if stage == "door_end": _begin("to_back"))
			hour = 2; minute = 7
		"cut":
			script_q.clear(); mode = END
			_fade(1.0, 0.0)
			_set_mission(""); _clear_page()
			_after(1.0, func(): _start_end())
		# 2026-11-20（12時54分②、12時56分）: the slip on the slope, and the ravine's floor
		"back_slip":
			_one("c7_slip", -2.0)
			_loop_db("c7_party", -60.0, 0.6)
			var cam2 := _cam()
			var tw2 := create_tween().set_parallel(true)
			tw2.tween_property(cam2, "rotation:z", deg_to_rad(52.0), 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw2.tween_property(cam2, "position:y", -0.9, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw2.tween_property(player, "pitch", deg_to_rad(-55.0), 0.7)
			var fw := Vector3(-sin(player.yaw), 0, -cos(player.yaw))
			tw2.tween_property(player, "global_position", player.global_position + fw * 0.9 + Vector3(0, -0.5, 0), 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		"fall_cut":
			script_q.clear(); mode = END
			_set_mission(""); _clear_page()
			_after(0.75, func():
				_fade(1.0, 0.0)   # a cut: the branches, the water, and black
				_one("body_fall", -2.0); _one("ch3_thud", -8.0))
			_after(1.3, func(): _one("body_fall", -12.0))
			_after(4.0, _ravine)
		"lie_still":
			pass
		"upstairs_off":
			# 20 s after she came to (whether or not he is looking at it)
			script_q.clear(); mode = END
			# 2026-12-11（試作321 #29・#30「倒れてからフェードアウトまで、ちょっと時間が長い」「待ちぼうけの時間が続く」）: 20 s → 9 s,
			# and the crickets' going out below in half the time
			_after(maxf(0.5, 9.0 - (t_now - ravine_t0)), func():
				if is_instance_valid(rv_win): rv_win.visible = false
				if is_instance_valid(rv_win_l): rv_win_l.light_energy = 0.0
				print("STORY ch7 upstairs_off t=%.1f" % t_now)
				_after(2.0, _insects_fade))
		"insects_fade":
			pass
		"end":
			pass
		_: super._do(what)

# ---------------------------------------------------------------- the ravine's floor (2026-11-20)
# On his back down the slope east of the house; the porch light below, the upstairs window above it, small, through
# the trees. He cannot move; his head turns a little. The crickets, the water, his breath.
const RV_AT := [17.0, 3.0]          # plan: down the east slope, below the back porch
const RV_WIN := [10.06, 1.9, 4.1]   # the upstairs east window (house4 F2_WALLS: y 1.2..2.6, sill F2 + 0.8)
const RV_PORCH := [10.15, 4.86, 2.2]   # over the back door
const RV_FILL := [[9.5, -3.2, 3.6, 0.5], [13.2, -0.6, 3.8, 0.6], [13.0, 3.6, 3.8, 0.5]]   # plan x y z, energy
var ravine_on := false
var ravine_t0 := 0.0
var rv_base := Vector2.ZERO
var rv_win: MeshInstance3D
var rv_win_l: OmniLight3D

func _ravine():
	stage = "ravine"
	var hit: Dictionary = main.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(gp(RV_AT[0], RV_AT[1], 6.0), gp(RV_AT[0], RV_AT[1], -12.0)))
	var gy: float = (hit.position as Vector3).y if not hit.is_empty() else -2.9
	player.fly = true; player.velocity = Vector3.ZERO; player.auto_path = []
	player.global_position = Vector3(gp(RV_AT[0], RV_AT[1], 0.0).x, gy, gp(RV_AT[0], RV_AT[1], 0.0).z)
	player.eye_height = 0.22; player.get_node("Head").position.y = 0.22
	var cam := _cam(); cam.rotation.z = 0.0; cam.position.y = 0.0
	var mid: Vector3 = (gp(RV_WIN[0], RV_WIN[1], RV_WIN[2]) + gp(RV_PORCH[0], RV_PORCH[1], RV_PORCH[2])) * 0.5
	var to: Vector3 = mid - (player.global_position + Vector3(0, 0.22, 0))
	player.yaw = atan2(-to.x, -to.z) + 0.12
	player.pitch = asin(clampf(to.normalized().y, -1.0, 1.0)) + 0.1
	rv_base = Vector2(player.yaw, player.pitch)
	# the two lights (the house's own are this night's bake; these are what reaches the ravine)
	rv_win = MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(1.3, 1.0); rv_win.mesh = qm
	var wm := StandardMaterial3D.new(); wm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; wm.albedo_color = Color(1.0, 0.82, 0.55)
	rv_win.material_override = wm; main.add_child(rv_win)
	rv_win.global_position = gp(RV_WIN[0], RV_WIN[1], RV_WIN[2]); rv_win.rotation.y = PI / 2
	rv_win_l = OmniLight3D.new(); rv_win_l.light_color = Color(1.0, 0.8, 0.55); rv_win_l.light_energy = 0.6; rv_win_l.omni_range = 4.0
	main.add_child(rv_win_l); rv_win_l.global_position = gp(RV_WIN[0] + 0.5, RV_WIN[1], RV_WIN[2])
	_back_porch()
	rv_fill.visible = false   # (down on the slope only the two lights)
	_loop_db("c7_crickets", -7.0, 0.1)
	_loop7("c7_stream", -16.0, gp(RV_AT[0] + 1.2, RV_AT[1] + 0.6, (player.global_position.y + 0.1)))
	_loop7("c7_breath", -14.0)
	ravine_on = true; ravine_t0 = t_now
	_fade(0.0, 3.0)
	_after(1.0, func(): _start(B("七.沢")))
	print("STORY ch7 ravine at y=%.2f t=%.1f" % [gy, t_now])

# the lamp over the back door. On from the moment he sets off round the house (user, 試作360 #36「陽太の章、暗くて何も
# わからない」): the east side lies in the house's own moon shadow, so nothing told him where to walk. The lamp shows
# past the corner, and the ground and the wall on the way read by a cool sky fill.
var rv_porch: OmniLight3D
var rv_fill: Node3D
func _back_porch():
	if rv_porch: return
	var pb := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.07; sm.height = 0.14; pb.mesh = sm
	var pm := StandardMaterial3D.new(); pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; pm.albedo_color = Color(1.0, 0.9, 0.7)
	pb.material_override = pm; main.add_child(pb); pb.global_position = gp(RV_PORCH[0], RV_PORCH[1], RV_PORCH[2])
	rv_porch = OmniLight3D.new(); rv_porch.light_color = Color(1.0, 0.85, 0.6); rv_porch.light_energy = 0.9; rv_porch.omni_range = 5.0
	main.add_child(rv_porch); rv_porch.global_position = pb.global_position + Vector3(0.25, -0.1, 0)
	rv_fill = Node3D.new(); main.add_child(rv_fill)
	# the earth of this night is darkened for the car's lamps in front (main.gd _night_ground); behind there are none, and it was
	# one black sheet: here it is as light as the storm's (t02)
	var seen := {}
	for mi in main.S.env_node.find_children("ext_*", "MeshInstance3D", true, false):
		for i in (mi as MeshInstance3D).get_surface_override_material_count():
			var gm := (mi as MeshInstance3D).get_surface_override_material(i) as ShaderMaterial
			if gm == null or seen.has(gm) or not gm.get_shader_parameter("col") is Color: continue
			seen[gm] = true; var c: Color = gm.get_shader_parameter("col"); gm.set_shader_parameter("col", Color(c.r * 5.2, c.g * 5.5, c.b * 5.7, c.a))
	for q in RV_FILL:
		var l := OmniLight3D.new(); l.light_color = Color(0.72, 0.84, 1.0); l.light_energy = q[3]; l.omni_range = 6.5; l.omni_attenuation = 0.8
		l.shadow_enabled = false; l.light_specular = 0.0; rv_fill.add_child(l); l.global_position = gp(q[0], q[1], q[2])
		# the earth is dark (main.gd _night_ground) and was black under these: a pool of its own on the ground, straight down, that
		# only grazes the wall
		var dn := SpotLight3D.new(); dn.light_color = Color(1.0, 0.88, 0.68) if q == RV_FILL[1] else Color(0.74, 0.85, 1.0); dn.light_energy = 4.0
		dn.spot_range = 8.0; dn.spot_angle = 60.0; dn.spot_angle_attenuation = 0.6; dn.spot_attenuation = 0.7; dn.shadow_enabled = false; dn.light_specular = 0.1
		rv_fill.add_child(dn); dn.global_position = gp(q[0], q[1], q[2] + 0.6); dn.global_basis = Basis(Vector3.RIGHT, -PI * 0.5)

func _ravine_tick(_dt: float):
	if not ravine_on: return
	player.move_enabled = false
	player.yaw = rv_base.x + clampf(wrapf(player.yaw - rv_base.x, -PI, PI), -0.5, 0.5)
	player.pitch = clampf(player.pitch, rv_base.y - 0.3, rv_base.y + 0.3)

func _insects_fade():
	# one by one: the crickets go down in steps, and stop; the breath has stopped before them
	_loop_db("c7_breath", -60.0, 3.5)
	for i in 4: _after(0.8 + i * 1.1, func(): _loop_db("c7_crickets", -10.0 - 9.0 * (i + 1), 0.7))
	_after(5.2, func(): _loop_db("c7_crickets", -80.0, 0.5); _loop_db("c7_stream", -60.0, 2.0))
	_after(5.8, func(): _fade(1.0, 2.0))
	_after(8.0, func(): _start_end())

func _start_end():
	# black. The crickets go on, and stop
	_after(3.0, func(): _loop_db("c7_crickets", -70.0, 0.05))
	_after(5.0, func():
		if demo7: print("DEMO ch7 t=%.1f fails=%d" % [t_now, DEMO_FAILS])
		if demo7 and "--ch7only" in OS.get_cmdline_user_args(): print("DEMO DONE ch7"); get_tree().quit(); return
		DEMO_HOUSE = demo7
		if main.has_method("next_chapter"): main.call("next_chapter", "ch7")
		else: _next_part("ch11"))

# ================================================================ his hands
# 澪の腕と同じ作り（ch6.gd _mk_arm）。陽太の腕（props/yota_arm_l|r.glb）ができるまでは澪の腕で形だけ
func _hands():
	rig7 = Node3D.new(); rig7.name = "rig7"; _cam().add_child(rig7)
	hand_l = _mk_arm(true); hand_r = _mk_arm(false)
	if hand_l == null: return
	rig7.add_child(hand_l); rig7.add_child(hand_r)
	hand_l.visible = false; hand_r.visible = false
	hand_l.position = Vector3(-0.2, -0.6, -0.3); hand_r.position = Vector3(0.2, -0.6, -0.3)
	fill7 = OmniLight3D.new(); fill7.light_color = Color(0.85, 0.9, 1.0); fill7.light_energy = 0.0; fill7.omni_range = 1.0; fill7.omni_attenuation = 1.4
	fill7.shadow_enabled = false; fill7.light_specular = 0.05; fill7.light_cull_mask = 2; fill7.position = Vector3(0.0, 0.1, 0.05); rig7.add_child(fill7)

func _arm_path(left: bool) -> String:
	var s := "l" if left else "r"
	for who in ["yota", "mio"]:
		if ResourceLoader.exists("res://props/%s_arm_%s.glb" % [who, s]): return "res://props/%s_arm_%s.glb" % [who, s]
	return ""

func _mk_arm(left: bool) -> Node3D:
	var path := _arm_path(left)
	if path == "": return null
	var h := Node3D.new(); h.name = "hand_l" if left else "hand_r"
	var inst: Node3D = (load(path) as PackedScene).instantiate()
	h.add_child(inst)
	var sk: Skeleton3D = inst.find_children("*", "Skeleton3D", true, false)[0]
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; m.extra_cull_margin = 0.6; m.layers = 2 | 16   # (not layer 1: door_sky7 burnt the arms to paper in the doorway)
		if path.contains("yota"):
			var tm := Transform3D(); var nd: Node3D = m
			while nd != h: tm = nd.transform * tm; nd = nd.get_parent()
			for si in m.mesh.get_surface_count():
				var bm := m.get_active_material(si) as BaseMaterial3D
				if bm: m.set_surface_override_material(si, _blood_mat(left, tm, bm))
	var fb := []
	var to_h := Transform3D(); var nd2: Node3D = sk
	while nd2 != h: to_h = nd2.transform * to_h; nd2 = nd2.get_parent()
	for f in ["index", "middle", "ring", "pinky", "thumb"]:
		for j in 3:
			var bi := sk.find_bone("%s_0%d_%s" % [f, j + 1, "l" if left else "r"])
			if bi < 0: continue
			var gb: Basis = (to_h * sk.get_bone_global_rest(bi)).basis.orthonormalized()
			var ax: Vector3 = (gb.y.cross(Vector3.DOWN)).normalized()
			if f == "thumb":
				var o: Vector3 = (to_h * sk.get_bone_global_rest(bi)).origin
				ax = gb.y.cross((Vector3(0.0, -0.035, -0.075) - o).normalized()).normalized()
			fb.append({"i": bi, "ax": (gb.inverse() * ax).normalized(), "thumb": f == "thumb", "j": j})
	h.set_meta("sk", sk); h.set_meta("fb", fb); h.set_meta("curl", 0.0)
	_curl(h, 0.25)
	return h

# 2026-11-19（ユーザー「いまは汚れにしか見えないね、血に見せたい」）: the make-up's blood, laid on the hand's shape and not
# on its texture (it replaces the arm's material: an overlay material did not draw on the skinned arm) (Tripo's atlas cuts the hand into dozens of crumbs: blood painted there came out as mottled grime).
# In the arm's own frame (wrist at the origin, the fingers to -Z, the back of the hand to +Y): the fingers coated nearly
# whole, thinning toward the wrist; runs down the hand toward the wrist (he held them up); a wet shine. The red is
# saturated and mid-bright so the print takes it on the orange plate alone (a dark red goes blue and teal: dirt)
const BLOOD_SH := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform float seed = 0.0;
uniform mat4 to_hand;
uniform float dbg = 0.0;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform vec4 albedo_col : source_color = vec4(1.0);
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap;
uniform float night = 0.0;                                          // 2026-12-26 the watch, by its own light (_watch_show): see below
uniform float use_normal = 0.0;                                     // the mesh's space to the arm's (the wrist's) frame
varying vec3 p;
float h1(vec3 q) { return fract(sin(dot(q, vec3(12.9898, 78.233, 37.719)) + seed) * 43758.5453); }
float n3(vec3 q) {
	vec3 i = floor(q); vec3 f = fract(q); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h1(i), h1(i + vec3(1,0,0)), f.x), mix(h1(i + vec3(0,1,0)), h1(i + vec3(1,1,0)), f.x), f.y),
	           mix(mix(h1(i + vec3(0,0,1)), h1(i + vec3(1,0,1)), f.x), mix(h1(i + vec3(0,1,1)), h1(i + vec3(1,1,1)), f.x), f.y), f.z);
}
float fbm(vec3 q) { return 0.55 * n3(q) + 0.3 * n3(q * 2.1) + 0.15 * n3(q * 4.3); }
void vertex() { p = (to_hand * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float along = clamp(-p.z / 0.15, -1.0, 1.2);          // 0 at the wrist, 1 at the fingertips
	float hand = smoothstep(-0.05, 0.08, along);          // the sleeve and the forearm stay clean, but for runs
	// the coat: thick on the fingers and the knuckles, broken patches on the back, little at the wrist
	float f = fbm(p * 38.0);
	// 試作232（全体レビュー7「陽太の手が白い手袋のように見え、血糊とラテックスの傷に読めない」）: more of the hand coated, a
	// latex gash across the back of the hand (a raised pale-pink lip round a dark split), and the skin itself a shade down
	// 2026-12-26（レビュー「陽太の手がちぎれて見える」）: in the dark a coat this dark printed as the black of the road, and only
	// the clean back of the hand was left. There the skin shows between the patches out to the nails, and the blood is lit
	float cth = 0.52 - 0.30 * along + night * (0.10 + 0.16 * clamp(along, 0.0, 1.0));
	float coat = smoothstep(cth, cth + 0.05, f) * hand;
	float gx = p.x * 1.0 + (p.z + 0.07) * 0.55;
	float gash = step(0.0, p.y) * smoothstep(0.012, 0.004, abs(gx)) * smoothstep(0.02, 0.05, along) * smoothstep(0.75, 0.55, along);
	float lip = step(0.0, p.y) * smoothstep(0.022, 0.012, abs(gx)) * (1.0 - gash) * smoothstep(0.02, 0.05, along) * smoothstep(0.75, 0.55, along);
	// runs toward the wrist (+Z): thin lines in the cross-section, each starting somewhere on the hand and of its own length
	float cx = p.x * 110.0 + (p.y > 0.0 ? 0.0 : 37.0) + 1.1 * (n3(p * 55.0) - 0.5) + 0.5 * (n3(p * 140.0) - 0.5);   // 2026-12-26（レビュー「腕を横切る黒い線」）: they wander over the skin, and stop at the cuff: a straight one across the white sleeve read as a pin
	float id = floor(cx); float fx = fract(cx);
	float r = h1(vec3(id, 3.1, 7.7));
	float start = mix(0.25, 0.85, h1(vec3(id, 5.3, 1.1))); float len = mix(0.15, 0.6, h1(vec3(id, 9.2, 4.4)));
	float t = (start - along) / len;                      // 0 at its top, 1 at its end
	float wid = mix(0.34, 0.12, clamp(t, 0.0, 1.0));
	float run = step(0.55, r) * step(0.0, t) * step(t, 1.0) * smoothstep(wid, wid * 0.4, abs(fx - 0.5));
	float bead = step(0.55, r) * smoothstep(0.09, 0.03, length(vec2((fx - 0.5) / 110.0, (along - (start - len)) * 0.15)) * 110.0 / 5.0);
	float cuff = smoothstep(-0.02, 0.05, along); run *= cuff; bead *= cuff;
	float a = clamp(max(max(coat, run), bead), 0.0, 1.0);
	vec3 base = texture(albedo_tex, UV).rgb * albedo_col.rgb;
	if (use_normal > 0.5) NORMAL_MAP = texture(normal_tex, UV).rgb;
	float wet = smoothstep(0.7, 0.85, fbm(p * 70.0 + 3.0));
	vec3 blood = mix(vec3(0.15, 0.003, 0.002), vec3(0.26, 0.005, 0.003), wet);   // linear (sRGB about 0.42 and 0.55 red)
	blood = mix(blood, vec3(0.80, 0.075, 0.035), 0.85 * night);   // 見直し2回目（別の担当「手のひらの濃い影が穴のように見え、指の本数が読めない」）: by the watch's light it prints orange, not as a hole
	a *= 0.97;
	vec3 skin = base * 0.8;
	skin = mix(skin, vec3(0.55, 0.3, 0.28), lip * 0.8);
	ALBEDO = mix(skin, blood, a);
	ALBEDO = mix(ALBEDO, mix(vec3(0.05, 0.002, 0.002), vec3(0.30, 0.03, 0.025), night), gash);
	ALBEDO *= mix(1.0, smoothstep(0.02, 0.62, abs(dot(normalize(NORMAL), normalize(VIEW)))) * 0.85 + 0.15, night);   // each finger has its edge
	if (dbg > 0.5) ALBEDO = vec3(fract(p.x * 20.0), fract(-p.z * 6.67), step(0.0, p.y));
	ROUGHNESS = mix(0.8, mix(0.35, 0.12, wet), a);
	SPECULAR = mix(0.5, 0.6, a);
}
"""
var blood_sh: Shader
func _blood_mat(left: bool, to_hand: Transform3D, base: BaseMaterial3D) -> ShaderMaterial:
	if blood_sh == null: blood_sh = Shader.new(); blood_sh.code = BLOOD_SH
	var m := ShaderMaterial.new(); m.shader = blood_sh; m.set_shader_parameter("seed", 1.7 if left else 4.3); m.set_shader_parameter("to_hand", to_hand)
	m.set_shader_parameter("albedo_tex", base.albedo_texture); m.set_shader_parameter("albedo_col", base.albedo_color)
	m.set_shader_parameter("normal_tex", base.normal_texture); m.set_shader_parameter("use_normal", 1.0 if base.normal_enabled and base.normal_texture else 0.0)
	if "--c7blooddbg" in OS.get_cmdline_user_args(): m.set_shader_parameter("dbg", 1.0)   # the arm's frame in colours (with --print=0)
	return m

# the fingers' curl: 0 flat, 1.3 a fist
func _curl(h: Node3D, a: float):
	if h == null: return
	var sk: Skeleton3D = h.get_meta("sk")
	h.set_meta("curl", a)
	for b in h.get_meta("fb"):
		var ang: float = (a * 0.6 * [0.30, 0.55, 0.40][b.j]) if b.thumb else (a * [0.80, 1.05, 0.70][b.j])
		sk.set_bone_pose_rotation(b.i, sk.get_bone_rest(b.i).basis.get_rotation_quaternion() * Quaternion(b.ax, ang))

func _curl_to(h: Node3D, a: float, dur := 0.3):
	if h == null: return
	create_tween().tween_method(func(v: float): _curl(h, v), float(h.get_meta("curl")), a, dur)

func _hq(deg: Vector3) -> Quaternion:
	return Quaternion(Basis.from_euler(Vector3(deg_to_rad(deg.x), deg_to_rad(deg.y), deg_to_rad(deg.z)), EULER_ORDER_YXZ))

func _hand_to(h: Node3D, pos: Vector3, deg: Vector3, dur := 0.4) -> Tween:
	if h == null: return create_tween()
	if h.has_meta("tw") and (h.get_meta("tw") as Tween).is_valid(): (h.get_meta("tw") as Tween).kill()
	h.visible = true
	var tw := create_tween()
	tw.tween_property(h, "position", pos, dur).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(h, "quaternion", _hq(deg), dur).set_trans(Tween.TRANS_SINE)
	h.set_meta("tw", tw)
	return tw

func _hand_away(h: Node3D, dur := 0.5):
	if h == null: return
	var side := -1.0 if h == hand_l else 1.0
	var tw := _hand_to(h, Vector3(0.24 * side, -0.66, -0.25), Vector3(30, 0, 0), dur)
	tw.tween_callback(func(): h.visible = false)

# the fist on the door: three raps (play: quick and loud; real: slower, the third weaker)
const KNOCK_POS := Vector3(0.13, -0.14, -0.36)
const KNOCK_DEG := Vector3(70, 5, -40)   # 2026-12-27: (62, 8, -78) showed the open ring of the forefinger and thumb, not the knuckles
func _kn(k: String, d: float) -> float:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--kn%s=" % k): return float(a.split("=")[1])
	return d
func _knock_hand(play: bool):
	if hand_r == null: return
	_curl(hand_r, float(_kn("c", 1.6)))
	var tw := _hand_to(hand_r, KNOCK_POS, Vector3(_kn("x", KNOCK_DEG.x), _kn("y", KNOCK_DEG.y), _kn("z", KNOCK_DEG.z)), 0.22)
	for m in hand_r.find_children("*", "MeshInstance3D", true, false):   # 2026-12-27（採点「拳に見えない」）: against the dark door the dark blood lost the fingers; lit as by the watch, each finger has its edge
		for si in (m as MeshInstance3D).mesh.get_surface_count():
			var sm := (m as MeshInstance3D).get_active_material(si) as ShaderMaterial
			if sm: sm.set_shader_parameter("night", _kn("n", 0.8))
	var gap := 0.16 if play else 0.24
	for i in 3:
		tw.tween_property(hand_r, "position", KNOCK_POS + Vector3(0, 0.01, -0.09), gap * 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(hand_r, "position", KNOCK_POS, gap * 0.55)
	tw.tween_interval(0.5 if play else 1.1)
	tw.tween_callback(func(): _hand_away(hand_r))

# both palms on the living room's window
const SLAP_DEG := Vector3(82, 0, 0)
func _slap():
	_one("c7_slap", 0.0)
	# square to the pane and an arm's length from it, wherever along the windows he stood: the palms land on the glass
	var tw9 := create_tween().set_parallel(true)
	tw9.tween_property(player, "yaw", player.yaw + wrapf(PI - player.yaw, -PI, PI) * 0.8, 0.12)
	tw9.tween_property(player, "pitch", deg_to_rad(-3.0), 0.12)
	tw9.tween_property(player, "global_position:z", -0.54 - 6.3, 0.12)
	var cx := 1.2 if _plan()[0] < 2.1 else 2.95   # (the two windows' middles; between them is wall)
	tw9.tween_property(player, "global_position:x", clampf(_plan()[0], cx - 0.22, cx + 0.22) - 4.8, 0.12)
	if hand_r == null: return
	_curl(hand_l, 0.05); _curl(hand_r, 0.05)
	for h in [hand_l, hand_r]:
		var side := -1.0 if h == hand_l else 1.0
		var at := Vector3(0.17 * side, -0.05, -0.40)
		(h as Node3D).position = at + Vector3(0.05 * side, -0.25, 0.22); (h as Node3D).quaternion = _hq(Vector3(40, 0, 0))
		var tw := _hand_to(h, at, SLAP_DEG + Vector3(0, 0, -12.0 * side), 0.13)
		tw.tween_interval(1.5)
		tw.tween_property(h, "position", at + Vector3(0, -0.07, 0.0), 1.2).set_trans(Tween.TRANS_SINE)   # the palms drag down the glass
		tw.tween_callback(func(): _hand_away(h))

# at Mio in the doorway: the hands up, a lurch in
func _lunge():
	# 試作315 #29（ユーザー「ここ、叫び声トル」）: no scream (c7_scream); the lurch and Mio's own start carry it
	# out from beside the door into the doorway, onto her
	var dst := gp(DOOR[0] + 0.22, -0.5, 0.0); dst.y = player.global_position.y
	var to := gp(DOOR[0] - 0.05, 0.5, 1.4) - Vector3(dst.x, dst.y + EYE, dst.z)
	var twp := create_tween().set_parallel(true)
	twp.tween_property(player, "global_position", dst, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	twp.tween_property(player, "yaw", player.yaw + wrapf(atan2(-to.x, -to.z) - player.yaw, -PI, PI), 0.2)
	twp.tween_property(player, "pitch", asin(clampf(to.normalized().y, -1.0, 1.0)), 0.2)
	var tw0 := create_tween()
	tw0.tween_property(player, "lean", 0.42, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw0.tween_interval(0.5)
	tw0.tween_property(player, "lean", 0.0, 0.7).set_trans(Tween.TRANS_SINE)
	if _has("mio"):
		_mio_back(Vector3(0.08, 0.0, 0.40), 0.52)
	if hand_r == null: return
	_curl(hand_l, 0.55); _curl(hand_r, 0.55)
	for h in [hand_l, hand_r]:
		var side := -1.0 if h == hand_l else 1.0
		var at := Vector3(0.2 * side, -0.02, -0.42)
		var tw := _hand_to(h, at, Vector3(55, 0, -20.0 * side), 0.15)
		tw.tween_interval(0.9)
		tw.tween_callback(func(): _hand_away(h, 0.8))

# ================================================================ his watch (the chapter's clock: 右クリック, held)
# a cheap watch on the left wrist (analog since 2026-11-27); at 2:00 the light's button turns its face green
const SEG := {"0": "abcdef", "1": "bc", "2": "abged", "3": "abgcd", "4": "fgbc", "5": "afgcd", "6": "afgedc", "7": "abc", "8": "abcdefg", "9": "abcdfg"}
func _watch():
	if hand_l == null: return
	watch = Node3D.new(); watch.name = "watch"; hand_l.add_child(watch)
	# 試作232（ユーザー「時計が見えないのと、時計が服に埋もれてる」）: 3 cm up the arm it sat in the cuff. On the wrist's end of the
	# hand now, a hair proud of the skin
	watch.position = Vector3(0.0, 0.034, WATCH_Z)
	var blackm := StandardMaterial3D.new(); blackm.albedo_color = Color(0.05, 0.05, 0.055); blackm.roughness = 0.6
	# 2026-11-29（ユーザー、試作300 #37「時計、手首からズレてる。四角はいらない。実際の腕時計を参考に直して」）: the strap was a flat
	# bar 7 cm across standing off the wrist, under a square block. A real watch: a band round the wrist (its section measured
	# from yota_arm_l at the watch: x -0.029..0.034, y -0.032..0.035 about the hand's origin), the round case on top of it
	var wc := Vector3(0.0025, -0.0325, 0.0)   # the wrist's middle, from the watch's point on top of it
	var dial_y := 0.0106                       # the face's height over the watch's point
	var tw_glb := ResourceLoader.exists("res://props/wristwatch.glb")
	if tw_glb:
		# the user's Tripo (2026-11-29, minimalist wristwatch): its band an upright oval 1.0 by 0.7 in its own frame (glTF y up), the
		# dial facing its -z at its middle height, the band across its x. Fitted round this wrist: across 7.2 cm, deep 8 cm
		# (the case on top), the case about 3.6 cm across. Its own dial's printed hands are covered by the face below (the time moves)
		var ww: Node3D = (load("res://props/wristwatch.glb") as PackedScene).instantiate(); watch.add_child(ww)
		var sx := 0.065; var sy := 0.072; var sz := 0.114
		var bw := Basis(Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, -1, 0)) * Basis.from_scale(Vector3(sx, sy, sz))
		ww.transform = Transform3D(bw, wc - bw * Vector3(0, 0.5, 0))
		for bm in ww.find_children("*", "MeshInstance3D", true, false):
			for si in (bm as MeshInstance3D).mesh.get_surface_count():
				var bo := (bm as MeshInstance3D).get_active_material(si) as BaseMaterial3D
				if bo == null: continue
				var bd := bo.duplicate() as BaseMaterial3D
				bd.set_meta("own", bd.albedo_color); bd.set_meta("tex", bd.albedo_texture); watch_band.append(bd)
				(bm as MeshInstance3D).set_surface_override_material(si, bd)
		dial_y = wc.y + 0.35 * sz + 0.0008
	else:
		var strap := MeshInstance3D.new(); var sm := TorusMesh.new(); sm.inner_radius = 0.0335; sm.outer_radius = 0.0375; sm.rings = 48; sm.ring_segments = 8
		strap.mesh = sm; strap.material_override = blackm; watch.add_child(strap)
		strap.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(0.95, 4.5, 1.0)), wc)   # 1.8 cm wide, 4 mm thick
		for sd in [-1.0, 1.0]:   # the lugs: 12 and 6 lie along the band, across the wrist (3 toward the hand)
			var lug := MeshInstance3D.new(); var lb := BoxMesh.new(); lb.size = Vector3(0.008, 0.004, 0.016); lug.mesh = lb; lug.material_override = blackm
			lug.position = Vector3(sd * 0.019, 0.002, 0.0); watch.add_child(lug)
		# 2026-11-27（ユーザー赤字 #542「時計、アナログに」）: a round case
		var ring := MeshInstance3D.new(); var rm := CylinderMesh.new(); rm.top_radius = 0.019; rm.bottom_radius = 0.0185; rm.height = 0.011
		ring.mesh = rm; ring.material_override = blackm; ring.position.y = 0.0045; watch.add_child(ring)
	# the face is the pale stuff that glows green when he presses the light at night (seg_mat, as the digits' face was)
	var fr := 0.0142 if tw_glb else 0.0158
	var face := MeshInstance3D.new(); var fm := CylinderMesh.new(); fm.top_radius = fr; fm.bottom_radius = fr; fm.height = 0.001; face.mesh = fm
	seg_mat = StandardMaterial3D.new(); seg_mat.albedo_color = Color(0.86, 0.85, 0.78); seg_mat.roughness = 0.4
	face.material_override = seg_mat; face.position.y = dial_y; watch.add_child(face)
	var dark := StandardMaterial3D.new(); dark.albedo_color = Color(0.06, 0.07, 0.06); dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var holder := Node3D.new(); holder.position.y = dial_y + 0.0007; holder.rotation.y = PI / 2.0; watch.add_child(holder)   # 3 toward the hand
	holder.set_meta("mat", dark)
	var mr := fr - 0.0016
	for k in 12:   # the hour marks (the quarters longer)
		var a := TAU * k / 12.0; var ln := 0.0034 if k % 3 == 0 else 0.0018
		var mk := MeshInstance3D.new(); var mq := BoxMesh.new(); mq.size = Vector3(0.0011 if k % 3 == 0 else 0.0007, 0.0002, ln); mk.mesh = mq
		mk.material_override = dark; mk.position = Vector3(sin(a), 0, -cos(a)) * (mr - ln / 2.0); mk.rotation.y = -a; holder.add_child(mk)
	var hands := Node3D.new(); hands.name = "hands"; holder.add_child(hands)
	watch.set_meta("digits", hands)
	for mi in watch.find_children("*", "MeshInstance3D", true, false): (mi as MeshInstance3D).layers = 2 | 16; (mi as MeshInstance3D).gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_watch_set()
	# 2026-11-19（ユーザー「ここの黒いのはとって」）: on the wrist the whole time it was a black block in every shot of the hands.
	# It is there only when he looks at it (右クリック)
	watch.visible = false

func _watch_set():
	if watch == null: return
	var hands: Node3D = watch.get_meta("digits")
	for c in hands.get_children(): hands.remove_child(c); c.queue_free()
	var mat: Material = (hands.get_parent() as Node3D).get_meta("mat")
	for h in [[(hour % 12 + minute / 60.0) / 12.0, 0.0085, 0.0016], [minute / 60.0, 0.0128, 0.0011]]:
		var a: float = TAU * float(h[0])
		var pv := Node3D.new(); pv.rotation.y = -a; hands.add_child(pv)
		var m := MeshInstance3D.new(); var q := BoxMesh.new(); q.size = Vector3(h[2], 0.0003, h[1]); m.mesh = q
		m.material_override = mat; m.position = Vector3(0, 0.0002, -float(h[1]) / 2.0 + 0.0015); m.layers = 2 | 16; pv.add_child(m)
	var pin := MeshInstance3D.new(); var pq := CylinderMesh.new(); pq.top_radius = 0.0012; pq.bottom_radius = 0.0012; pq.height = 0.0008
	pin.mesh = pq; pin.material_override = mat; pin.layers = 2 | 16; hands.add_child(pin)

const WATCH_Z := 0.014   # 2026-11-27（赤字 #542「手の方に寄ってるからすこし左にずらしもしたい」）: a little up the wrist, off the hand
# 試作232: at -0.17 the hand stood at the picture's foot, the face cut off by the frame's edge (y02). Up into the lower third
const WATCH_POS := Vector3(-0.035, -0.075, -0.25)   # 試作281: nearer the eye, the face bigger in the frame
const WATCH_DEG := Vector3(0, -82, -58)
# the hand and the band as they read in the dark: the black band went into the black behind it and cut the wrist through
func _watch_night(k: float):
	for mi in hand_l.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if watch.is_ancestor_of(m): continue
		for si in m.mesh.get_surface_count():
			var sm := m.get_active_material(si) as ShaderMaterial
			if sm: sm.set_shader_parameter("night", k)
	for m2 in watch_band:
		(m2 as BaseMaterial3D).albedo_color = (m2.get_meta("own") as Color).lerp(Color(0.36, 0.34, 0.32), k)
		(m2 as BaseMaterial3D).albedo_texture = m2.get_meta("tex") if k < 0.5 else null

func _watch_show(on: bool):
	if watch == null or watch_up == on: return
	watch_up = on
	if on:
		_watch_set(); watch.visible = true
		_curl(hand_l, 0.9)
		_hand_to(hand_l, WATCH_POS, WATCH_DEG, 0.45)
		# in the dark he presses the light: the face goes green
		var night := part != "ch7"
		_watch_night(1.0 if night and not "--c7watch0" in OS.get_cmdline_user_args() else 0.0)
		seg_mat.emission_enabled = night; seg_mat.emission = Color(0.35, 0.95, 0.55); seg_mat.emission_energy_multiplier = 0.0
		if night: create_tween().tween_property(seg_mat, "emission_energy_multiplier", 0.75, 0.15).set_delay(0.5)
	else:
		seg_mat.emission_energy_multiplier = 0.0
		_hand_away(hand_l)
		_after(0.5, func(): if not watch_up: watch.visible = false)

func _clock_tick(dt: float):
	sec7 += dt
	if sec7 >= 60.0:
		sec7 -= 60.0; minute += 1
		if minute >= 60: minute = 0; hour = (hour + 1) % 24
		if watch_up: _watch_set()

# ================================================================ his storyboard (Tab)
# 陽太の手描き。コマ1・2は夕方に丸が付き、コマ3は2時に自分で描き足す。（手描きの画は画像生成で作る。それまでは字だけ）
func _conte():
	# his own sheet (ui/make_conte7.py): the print's paper, drawn on in its blue ink like the 12 panels' board (story.gd _board).
	# The done marks and the third panel are sheets of the same size laid over it
	conte_layer = CanvasLayer.new(); conte_layer.layer = 12; add_child(conte_layer)
	var vs := get_viewport().get_visible_rect().size
	var h := vs.y * 0.88; var w := h * 2000.0 / 1414.0
	var hold := Control.new(); hold.position = Vector2((vs.x - w) / 2.0, (vs.y - h) / 2.0); hold.size = Vector2(w, h)
	hold.pivot_offset = Vector2(w, h) / 2.0; hold.rotation = deg_to_rad(-1.6); conte_layer.add_child(hold)
	var sh := ColorRect.new(); sh.color = Color(0.0, 0.33, 0.6, 0.85); sh.position = Vector2(7, 9) * u; sh.size = Vector2(w, h); hold.add_child(sh)
	for n in ["base", "ok1", "ok2", "add"]:
		var r := TextureRect.new(); var p := "res://ui/conte7_%s.png" % n
		if TranslationServer.get_locale().begins_with("en") and ResourceLoader.exists("res://ui/conte7_%s_en.png" % n): p = "res://ui/conte7_%s_en.png" % n
		if ResourceLoader.exists(p): r.texture = load(p)
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; r.stretch_mode = TextureRect.STRETCH_SCALE
		r.size = Vector2(w, h); hold.add_child(r)
		conte_rows.append(r)
	conte_layer.visible = false
	_conte_fill()

func _conte_fill(_added := false):
	if part != "ch7": conte_done[0] = true; conte_done[1] = true
	if part == "ch7b" and stage in ["cut", "end"]: conte_done[2] = true
	for i in 3: (conte_rows[i + 1] as Control).visible = conte_done[i]

# 2026-11-29（ユーザー、試作300「陽太の視点のシーン、酔っぱらい演出で画面が少しだけぐにゃぐにゃし続ける」）: at 2時 (ch7b) the
# picture never quite settles: a slow roll, a drift of the eye and the field of view breathing, all small and out of step
var drunk_t := 0.0
var drunk_fov := 0.0
func _drunk_tick(dt: float):
	if part != "ch7b": return
	var c := _cam()
	if c == null: return
	drunk_t += dt
	if drunk_fov == 0.0: drunk_fov = c.fov
	var w := drunk_t
	c.rotation.z = sin(w * 0.43) * 0.014 + sin(w * 0.77 + 2.0) * 0.006
	c.h_offset = sin(w * 0.53 + 1.0) * 0.012
	c.v_offset = sin(w * 0.37) * 0.008
	c.fov = drunk_fov * (1.0 + sin(w * 0.29 + 0.5) * 0.018)

func _conte_show(on: bool):
	# 2026-12-11（ユーザー、試作321 #27「陽太の絵コンテ、いらない」）: his sheet is not shown (Tab and the 2時 drawing-in); --conte7 to see it
	if on and not "--conte7" in OS.get_cmdline_user_args(): on = false
	conte_up = on; conte_layer.visible = on

# ================================================================ every frame
func _process(dt):
	t_now += dt; t_stage += dt
	_drunk_tick(dt)
	_black_tick(dt)
	_clock_tick(dt)
	if card_t > 0.0:
		card_t -= main.card_dt(dt)
		card.visible = true; player.move_enabled = false; player.look_enabled = false
		if card_t <= 0.0:
			card.visible = false; player.look_enabled = true
			match start7:
				"win":
					_stand_at(WIN_AT, [2.6, 2.0], 0.0); player.eye_height = EYE; player.get_node("Head").position.y = EYE; _begin("to_window"); _set_mission("窓を叩く")
				"door":
					_stand_at([5.0, -0.8], DOOR, 0.0); player.eye_height = EYE; player.get_node("Head").position.y = EYE
					conte_done[0] = true; _begin("to_door"); _set_mission("扉を叩く")
					_put("natsuki", HALL_NAT, _face(HALL_NAT, DOOR)); _put("mio", HALL_MIO, _face(HALL_MIO, DOOR), -0.18)
					main.walkers.erase("natsuki"); main.walkers.erase("mio")
				_: _begin("hands")
		return
	if mode == TALK: _talk_tick(dt)
	_update_looks()
	if look_all:
		for k in looks: (looks[k] as Look).want = 1.0
	var wk: String = "mio" if cur.get("who", "") == "澪" else String(cur.get("who_key", ""))
	main.talk_now = wk if mode == TALK and cur.has("who") and typed < float(String(cur.get("text", "")).length()) else ""
	main.story_talking = (mode == TALK)
	player.move_enabled = mode == FREE and stage in ["to_window", "to_door", "party", "outside", "climb", "door2", "to_back"]
	if nat_do: nat_do.doing = nat_cam.visible and (nat_do.low or stage in ["hands", "to_window"]) and not main.walkers.has("natsuki")
	_ravine_tick(dt)
	_gait_tick(dt)
	_party_tick(dt)
	# main.gd's stand-in for the sky in the open doorway (lights.doorsky) is a spot just outside the door, aimed in: with the
	# door shut it burnt a white disc on the door's outside. It comes with the door's opening
	if door_sky7 == null and main.door_pivot and not door_sky_looked:
		door_sky_looked = true
		for k in main.lights:
			var l = main.lights[k]
			if l is SpotLight3D and (l as Node3D).global_position.distance_to(gp(DOOR[0], -0.25, 1.1)) < 0.6: door_sky7 = l; door_sky_e = (l as Light3D).light_energy
	if door_sky7:
		var open := clampf(absf(main.door_pivot.rotation.y - door_closed) / deg_to_rad(82.0), 0.0, 1.0)
		door_sky7.light_energy = door_sky_e * open
		if mio_sky == null:
			# her own share of the porch's sky, soft and from the front: without any she was a black shape in the doorway
			mio_sky = OmniLight3D.new(); mio_sky.light_color = Color(0.95, 0.93, 0.9); mio_sky.omni_range = 4.5; mio_sky.omni_attenuation = 0.6
			mio_sky.shadow_enabled = false; mio_sky.light_specular = 0.0; mio_sky.light_cull_mask = 8; mio_sky.light_bake_mode = Light3D.BAKE_DISABLED
			main.add_child(mio_sky); mio_sky.global_position = gp(DOOR[0] + 0.5, -1.9, 1.7)
		mio_sky.light_energy = 0.9 * open
		door_sky7.light_cull_mask = 0xFFFFF & ~(2 | 8 | 16)  # (not Mio, whose meshes are on layer 4 alone: in the doorway she burnt to paper white in it)
	if dn and dn.is_processing() != (stage == "party"):
		dn.set_process(stage == "party"); dn.set_process_unhandled_input(stage == "party")
		if stage != "party": dn.label.text = ""
	if page_clear_t >= 0.0:
		page_clear_t -= dt
		if page_clear_t < 0.0 and mode == FREE: _clear_box(lines_box)
	# what E would do here
	var note := ""
	tgt7 = ""
	if mode == FREE:
		match stage:
			"hands":
				if t_stage > 0.5: _begin("to_window")
			"to_window":
				if _at_window(): note = String(D.lines("七.窓")[0])
			"slapped":
				_begin("to_door"); _set_mission("扉を叩く")
			"to_door":
				if _near_door(): note = String(D.lines("七.扉")[0])
			"party":
				tgt7 = _talk_target()
				if tgt7 != "" and (not talked7.has(tgt7) or tgt7 == "taiga"): note = "［Ｅ　%s］" % NAME7[tgt7]
			"outside":
				var p := _plan()
				if not said_moon and t_stage > 7.0: said_moon = true
				if p[1] < SLIP_Y or t_stage > 90.0: _slip_now()
			"wake":
				_begin("climb")
			"climb":
				var p2 := _plan()
				if not said_light and p2[1] > -13.0: said_light = true; hour = 2; minute = 2; _start(B("七.灯り"))
				elif _near_door(2.2): hour = 2; minute = 4; _begin("door2")
			"door2":
				if _near_door(): note = String(D.lines("七.扉二")[0])
				knock_idle += dt
				pass   # 2026-12-20（ユーザー試作333「このあとの笑い声なくす」）: no laugh inside between her knocks any more
			"to_back":
				var p3 := _plan()
				if Vector2(p3[0] - CUT_AT[0], p3[1] - CUT_AT[1]).length() < 1.3 or p3[1] > 2.0 and p3[0] > 10.0: stage = "cut"; _start(B("七.裏"))
	if note_lb: note_lb.text = T(note) if note != "" else ""
	if demo7: _demo7_tick(dt)

func _at_window() -> bool:
	var p := _plan()
	return p[1] < -0.2 and p[1] > -1.3 and p[0] > WIN_X0 and p[0] < WIN_X1

# drunk: a slow roll and a drift he does not steer. hurt: slow, and the view sinks on the left foot
func _gait_tick(dt: float):
	var cam := _cam()
	if stage in ["slip", "cut"]: return
	var moving: float = clampf(player.step_amp, 0.0, 1.0)
	var rz := 0.0; var px := 0.0; var py := 0.0
	var d := drunk if stage in ["party", "outside", "going"] else 0.0
	if d > 0.0:
		rz += sin(t_now * 0.62) * 0.035 * d + sin(t_now * 1.31) * 0.012 * d
		px += sin(t_now * 0.47) * 0.035 * d
		if stage == "outside" and moving > 0.2: player.yaw += sin(t_now * 0.53) * 0.16 * d * dt
	if limp > 0.0 and stage in ["climb", "door2", "to_back", "door_end"]:
		var ph: float = fmod(player.step_phase, 1.0)
		var hurt: bool = player.foot < 0.0          # the left foot is down
		var s := sin(ph * PI) * moving
		if hurt: py -= 0.05 * s; rz += 0.045 * s
		player.walk_speed = lerpf(0.62, 0.3, 1.0 if hurt else 0.0)
		player.step_length = 0.46
	elif stage in ["party"]:
		player.walk_speed = 0.9
	elif stage == "outside":
		player.walk_speed = 0.85
	cam.rotation.z = lerp_angle(cam.rotation.z, rz, minf(1.0, dt * 6.0))
	cam.position.x = lerpf(cam.position.x, px, minf(1.0, dt * 6.0))
	cam.position.y = lerpf(cam.position.y, py, minf(1.0, dt * 9.0))
	if fill7: fill7.light_energy = 0.14 if part == "ch7" else 0.12

# ================================================================ keys
func _unhandled_input(e):
	if card_t > 0.0 or mode == END: return
	if e is InputEventKey and e.pressed and not e.echo:
		if mode == TALK and cur.has("choose") and e.keycode in [KEY_W, KEY_UP, KEY_A, KEY_LEFT]: _move_choice(-1); return
		if mode == TALK and cur.has("choose") and e.keycode in [KEY_S, KEY_DOWN, KEY_D, KEY_RIGHT]: _move_choice(1); return
		if e.keycode == KEY_TAB: _conte_fill(); _conte_show(not conte_up); return
	if e is InputEventMouseButton and e.pressed and mode == TALK and cur.has("choose"):
		if e.button_index == MOUSE_BUTTON_WHEEL_UP: _move_choice(-1); return
		if e.button_index == MOUSE_BUTTON_WHEEL_DOWN: _move_choice(1); return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_RIGHT and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if e.pressed and mode == FREE and stage in ["climb", "door2", "to_back", "to_window", "to_door", "party", "outside"]:
			if stage == "climb" and not watch_said: _start(B("七.時計"))
			else: _watch_show(true)
		elif not e.pressed: _watch_show(false)
		return
	var press: bool = (e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_E) or (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED)
	if press: get_viewport().set_input_as_handled(); _press7()

func _press7():
	if conte_up: _conte_show(false); return
	if mode == TALK: _advance(); return
	match stage:
		"to_window":
			if _at_window(): stage = "slapped"; t_stage = 0.0; _set_mission(""); _start(B("七.窓.叩いた"))
		"to_door":
			if _near_door(): stage = "door"; t_stage = 0.0; _set_mission(""); _start(B("七.扉.叩いた"))
		"party":
			_talk_to(tgt7)
		"door2":
			if _near_door(): _knock2()

func _talk_tick(dt):
	if demo7 and cur.has("choose") and not cur.get("chosen", false):
		read_t += dt
		if read_t > 1.5: read_t = 0.0; choice_idx = 0; _show_choice(); _choose()
		return
	super._talk_tick(dt)

# ================================================================ the unattended run (--demo)
var demo_goal: Array = []
var demo_wait := 0.0
# player.gd's timed path is a point that runs ahead at a set speed, and the body goes straight for it: when he falls behind
# (the limp, a line said on the way) the point is legs ahead and he cuts the corners, into the bank beside the drive. So the
# route is given one leg at a time: the next leg starts when he is at the end of this one
var demo_route: Array = []
var demo_leg_to: Array = []
var demo_speed := 1.0
func _demo_go(route_all: Array, speed := 1.0, resume := false):
	if player.auto_path.size() > 0: return
	var p: Vector3 = player.global_position
	var route := route_all.duplicate(); var bi := 0; var bd := 1e9
	for i in route_all.size():
		var dd := Vector2(route_all[i][0] - 4.8 - p.x, route_all[i][1] - 6.3 - p.z).length()
		if dd < bd: bd = dd; bi = i
	if resume and bi > 0 and bi < route_all.size() - 1: route = route_all.slice(bi + 1)
	elif resume and bi == route_all.size() - 1: route = [route_all[-1]]
	if limp > 0.0 and part == "ch7b": speed = 0.36
	demo_route = route; demo_speed = speed
	demo_goal = route[-1]
	_demo_leg()

func _demo_leg():
	if demo_route.is_empty(): return
	var p: Vector3 = player.global_position
	var q: Array = demo_route.pop_front()
	var to := Vector2(q[0] - 4.8, q[1] - 6.3); var dvec := to - Vector2(p.x, p.z)
	var y0 := rad_to_deg(player.yaw); var y1 := y0 + wrapf(rad_to_deg(atan2(-dvec.x, -dvec.y)) - y0, -180.0, 180.0)
	var turn := clampf(absf(y1 - y0) / 140.0, 0.15, 1.2)
	var v: float = 0.38 if (limp > 0.0 and part == "ch7b") else player.walk_speed * demo_speed   # (the limp's speed changes with each foot)
	var t := turn + dvec.length() / maxf(v, 0.05)
	player.auto_path = [[0.0, p.x, p.z, y0, rad_to_deg(player.pitch)], [turn, p.x, p.z, y1, -4.0], [t, to.x, to.y, y1, -4.0]]
	player.auto_t = 0.0
	demo_leg_to = q

func _demo_there(r := 0.5) -> bool:
	if demo_goal.is_empty(): return false
	var p := _plan()
	if Vector2(p[0] - demo_goal[0], p[1] - demo_goal[1]).length() < r:
		player.auto_path = []; demo_goal = []; demo_route = []; return true
	if not demo_route.is_empty() and not demo_leg_to.is_empty() and Vector2(p[0] - demo_leg_to[0], p[1] - demo_leg_to[1]).length() < 0.7:
		player.auto_path = []; _demo_leg(); return false
	if player.auto_path.is_empty() and mode != TALK and not demo_leg_to.is_empty():   # (story.gd's turn to a speaker took the path and dropped it)
		demo_route.push_front(demo_leg_to); _demo_leg(); return false
	if mode == TALK: player.auto_t = minf(player.auto_t, float(player.auto_path[-1][0])) if player.auto_path.size() > 0 else 0.0   # (a line on the way is not being stuck)
	if player.auto_path.size() > 0 and player.auto_t > float(player.auto_path[-1][0]) + 3.0:
		print("DEMO ch7 stuck at (%.2f, %.2f) for %s" % [p[0], p[1], stage]); DEMO_FAILS += 1
		var q := PhysicsRayQueryParameters3D.create(player.global_position + Vector3(0, 0.3, 0), player.global_position + Vector3(0, -0.6, 0.0)); q.exclude = [player.get_rid()]
		var hit: Dictionary = player.get_world_3d().direct_space_state.intersect_ray(q)
		print("C7STUCK y=%.2f hit=%s %s" % [player.global_position.y, hit.get("position", ""), (hit.collider as Node).get_path() if hit.has("collider") else ""])
		for i in player.get_slide_collision_count(): print("C7SLIDE ", (player.get_slide_collision(i).get_collider() as Node).get_path(), " n=", player.get_slide_collision(i).get_normal(), " at ", player.get_slide_collision(i).get_position())
		player.auto_path = []; demo_goal = []; demo_route = []
		return true
	return false

func _demo_look(at: Vector3):
	var to: Vector3 = at - (player.global_position + Vector3(0, player.eye_height, 0))   # (not the camera's place: on a part's first frame the head is still at the feet)
	player.yaw = atan2(-to.x, -to.z); player.pitch = asin(clampf(to.normalized().y, -1.0, 1.0))

func _demo7_tick(dt: float):
	if "--ch7trace" in OS.get_cmdline_user_args() and Engine.get_process_frames() % 12 == 0:
		var a: Array = player._sample_path(player.auto_t) if player.auto_path.size() > 0 else []
		print("C7TRACE %s plan(%.2f, %.2f) y=%.2f v=%s floor=%s target=%s head=%s cam=%s eye=%.2f pitch=%.1f" % [stage, _plan()[0], _plan()[1], player.global_position.y, player.velocity, player.is_on_floor(), a, player.get_node("Head").position, _cam().position, player.eye_height, rad_to_deg(player.pitch)])
	if mode != FREE: return
	demo_wait -= dt
	if demo_wait > 0.0: return
	match stage:
		"to_window":
			if demo_goal.is_empty() and not _at_window(): _demo_go([[4.6, -4.2], [3.4, -1.6], WIN_AT])
			elif _demo_there(0.35) or _at_window():
				player.auto_path = []; demo_goal = []; _demo_look(gp(TABLE[0], TABLE[1], 0.8)); demo_wait = 1.2; _press7()
		"to_door":
			if demo_goal.is_empty() and not _near_door(1.0): _demo_go([[3.3, -3.3], [5.0, -3.5], [5.0, -0.8]])
			elif _demo_there(0.35) or _near_door(1.0):
				player.auto_path = []; demo_goal = []; _demo_look(gp(DOOR[0], DOOR[1], 1.2)); demo_wait = 1.0; _press7()
		"party":
			var order := ["kiryu", "natsuki", "mio", "taiga"]
			for k in order:
				if talked7.has(k): continue
				var at: Array = SEATS.get(k, CHAIRS7.get(k) if party_seated.has(k) else STAND7.get(k))
				var pos := gp(at[0], at[1], 1.1)
				if _has(k): pos = main._rig_of(k).global_position + Vector3(0, 1.1, 0)
				_demo_look(pos)
				var p := _plan()
				if Vector2(p[0] - at[0], p[1] - at[1]).length() > 2.3:
					if demo_goal.is_empty(): _demo_go([[lerpf(p[0], at[0], 0.5), lerpf(p[1], at[1], 0.5)]])
					else: _demo_there(0.3)
					return
				player.auto_path = []; demo_goal = []
				tgt7 = k; demo_wait = 1.0; _talk_to(k)
				return
		"outside":
			if demo_goal.is_empty(): _demo_go(DRIVE, 1.0, true)
			else: _demo_there(0.5)
		"climb":
			if not watch_said and t_stage > 2.0: _start(B("七.時計")); return
			if demo_goal.is_empty(): _demo_go(BACK_ROUTE, 1.0, true)
			else: _demo_there(0.5)
		"door2":
			if not _near_door(1.2):
				if demo_goal.is_empty(): _demo_go([[5.0, -0.8]])
				else: _demo_there(0.3)
				return
			player.auto_path = []; demo_goal = []
			_demo_look(gp(DOOR[0], DOOR[1], 1.2)); demo_wait = 2.6; _knock2()
		"to_back":
			if demo_goal.is_empty(): _demo_go(EAST_ROUTE, 1.0, true)
			else: _demo_there(0.6)

# 試作232（ユーザー「自動車のタイヤがまだ埋もれてる」、去年の夏 21時半）: the car on its four wheels as 第8章 sets it (story.gd
# _car_level: each wheel's foot to the ground under it, and the dark under the car)
func _car7():
	var cars: Array = main.S.env_node.find_children("ext_car*", "MeshInstance3D", true, false)
	if cars.is_empty(): return
	var bb := AABB()
	for i in cars.size():
		var mi := cars[i] as MeshInstance3D
		var b: AABB = mi.global_transform * mi.get_aabb()
		bb = b if i == 0 else bb.merge(b)
	car_at = bb.get_center(); car_r = maxf(bb.size.x, bb.size.z) * 0.5
	_car_level(cars)
