## 2026-12-22（ユーザーが採った改善点 2「第1章の『本番』を実際に一度撮らせる」）: between 「よーい……スタート。」 and the cut to 第2章 there was
## no filming at all. Now one take goes wrong (Taiga comes in at the front door as the film's zombie, Natsuki laughs), and
## Kiryu has Mio stand in on Natsuki's mark with the camera's tripod: twice she swings it at Taiga's head and stops short.
## It is the hall, the tripod and the swing of 3:30 (fps.gd), learnt while everyone laughs. The words: story/ch1.txt 【本番.＊】.
## story.gd makes this node at the first ＞zom_in and hands it the script's own signals (does()).
extends Node
const Drag := preload("res://scripts/drag.gd")
const ReachT := preload("res://scripts/reach.gd")
const Sound := preload("res://scripts/sound.gd")
const START := [0.24, 6.70]          # (Blender x, y) on the porch, the front door open
const NG_AT := [0.12, 5.34]          # how far he gets before she laughs
const HIT_AT := [0.22, 5.40]         # where he stops before Mio (2026-12-23: both 0.2-0.3 m short of the raised floor's edge, y 5.03: his leading foot went through it)
const MARK := [0.28, 4.00]           # Natsuki's tape: Mio stands in on it
const SWING_AT := [0.26, 4.42]       # 2026-12-25（ユーザー、試作360「距離が遠い」）: a step past the tape: his feet cannot come over the floor's edge
const TRIPOD := [-0.45, 4.47]
const SPEED := 0.42                  # m/s: slow, not so slow that the joke dies
const REACH := 1.75
const HEAVE := 0.24
var st: Node                         # story.gd
var main: Node
var trig: Node3D; var tsk: Skeleton3D; var tap: AnimationPlayer
var nstate := "none"                 # drag.gd reads it
var goal := Vector3.ZERO
var arrived := Callable()
var weapon: Node3D
var holding := false
var want_take := false               # ［Ｅ　三脚］ is offered
var can_swing := false
var swing_t := -1.0
var stopped := false                 # the blow held short of him
var swings := 0
var t_wait := 0.0
var clip_speed := 0.27

func _ready():
	st = get_parent(); main = st.main
	trig = main._rig_of("taiga"); tsk = trig.find_children("*", "Skeleton3D", true, false)[0]
	tap = main.S.taiga_node.find_children("*", "AnimationPlayer", true, false)[0]
	_zombie_clip()
	if not main.S.has("taiga_col"):   # (the evening's people have no walking body: main.walk_to moves one)
		var c := Node3D.new(); main.add_child(c); main.S["taiga_col"] = c
	for mi in main.S.taiga_node.find_children("carrybox*", "MeshInstance3D", true, false): (mi as Node3D).visible = false
	for mi in main.S.env_node.find_children("carrybox*", "MeshInstance3D", true, false): (mi as Node3D).visible = false

func _floor(y: float) -> float: return float(main.S.get("ZG", -0.15)) if y > 4.72 else 0.0
func _at(p: Array) -> Vector3: return st.g([p[0], p[1], _floor(p[1])])

# Natsuki's zombie walk (natsuki_zwalk.glb, the arms up before her: zwalk2) on Taiga's bones: each turn is taken from her rest to
# his, so his own proportions stay
func _zombie_clip():
	var p := "res://assets/dusk/natsuki_zwalk.glb"
	if not ResourceLoader.exists(p) or not main.S.has("natsuki_node"): return
	var j = JSON.parse_string(FileAccess.get_file_as_string("res://assets/dusk/zwalk.json"))
	clip_speed = float(j.zwalk2.speed)
	var nsk: Skeleton3D = main.S.natsuki_node.find_children("*", "Skeleton3D", true, false)[0]
	var mv: Node = (load(p) as PackedScene).instantiate()
	var src: AnimationPlayer = mv.find_children("*", "AnimationPlayer", true, false)[0]
	var base := NodePath()
	var root := tap.get_node(tap.root_node)
	for nm in src.get_animation_list():
		if String(nm).get_slice("_rig_", 1) != "zwalk2": continue
		var a: Animation = src.get_animation(nm); var out := Animation.new(); out.length = a.length; out.loop_mode = Animation.LOOP_LINEAR
		base = root.get_path_to(tsk)
		for i in a.get_track_count():
			if a.track_get_type(i) != Animation.TYPE_ROTATION_3D: continue
			var bn := String(a.track_get_path(i).get_concatenated_subnames())
			var bt := tsk.find_bone(bn); var bs := nsk.find_bone(bn)
			if bt < 0 or bs < 0: continue
			var fix: Quaternion = tsk.get_bone_rest(bt).basis.get_rotation_quaternion() * nsk.get_bone_rest(bs).basis.get_rotation_quaternion().inverse()
			var ti := out.add_track(Animation.TYPE_ROTATION_3D); out.track_set_path(ti, NodePath(String(base) + ":" + bn))
			for k in a.track_get_key_count(i): out.rotation_track_insert_key(ti, a.track_get_key_time(i, k), fix * (a.track_get_key_value(i, k) as Quaternion))
		var lib := AnimationLibrary.new(); lib.add_animation("z", out); main.lib_set(tap, "take", lib)
	mv.free()
	main._talk_anims("taiga", main.S.taiga_node); main._walk_anims("taiga", main.S.taiga_node)
	if not tsk.has_node("life"):   # 2026-12-22: his arm hangs as he walks back to his place (life.gd _hang_right), and he breathes there
		var lf: SkeletonModifier3D = load("res://scripts/life.gd").new(); lf.name = "life"; lf.set("who", "taiga"); lf.set("main", main); tsk.add_child(lf)
	var up := preload("res://scripts/upright.gd").new(); up.name = "take_up"; up.set("host", self); up.set("target_deg", 14.0); tsk.add_child(up)   # (bent double he is out of the picture behind them)
	var dg := Drag.new(); dg.name = "take_drag"; dg.host = self; tsk.add_child(dg)

func _head() -> Vector3: return tsk.global_transform * tsk.get_bone_global_pose(tsk.find_bone("head")).origin + Vector3.UP * 0.08

func does(what: String) -> bool:
	match what:
		"zom_ready":      # as she presses the button (her eyes on the little camera) he has put the box down and stands at the door
			trig.global_transform = Transform3D(Basis(Vector3.UP, _yaw(START, MARK)), _at(START)); main.stand_anim["taiga"] = "talk/idle"; _stand()
			return true
		"zom_in":         # the take: he comes in, and the next line waits till he is nearly on her
			_lamp(); _bounce(true)
			_come(START, NG_AT); st.nod_hold = true
			_natsuki_to_him()
			arrived = func(): st.nod_hold = false; st._next()
			return true
		"nat_laugh":      # it gets out of her: a hand to her mouth, her shoulders going
			_laugh(7.5); return true
		"zom_off":        # cut: he drops it, stands like himself
			_stand(); st.look_over.erase("natsuki"); return true
		"cam_off":        # Kiryu takes the camera off its legs; Natsuki gives up her mark
			_camera_to_kiryu(); _back(); return true
		"tripod_give":    # hers to take (E)
			st.script_q.clear(); st.mode = st.FREE
			_natsuki_aside()
			# 2026-12-25（ユーザー、試作360「三脚まで寄ってからEが表示されるようにしたい」）: E was up while she still stood by the living
			# room's door with the tripod behind Kiryu. She lets Natsuki by, goes up to it, and only then is it hers to take
			# 2026-12-29（ユーザー、版381「すぐに三脚を手にするんじゃなくて、澪が玄関の手前まで移動、三脚を取るという流れにしたい」）: she had been
			# stopped by a collider on the way. The walk is led all the way now, to the floor's edge, and only there is it offered
			_walk_mio([[0.12, 3.30, 8.0, -5.0], [0.12, 3.62, 14.0, -8.0], [0.10, 4.02, 30.0, -24.0]], 4.0)
			get_tree().create_timer(4.3).timeout.connect(func(): want_take = true); return true
		"zom_again":      # to her on the mark
			st.script_q.clear(); st.mode = st.FREE; stopped = false; can_swing = true; t_wait = 0.0
			waiting = true; _lamp(); return true
		"tripod_down":
			can_swing = false; holding = false
			if weapon: weapon.visible = false
			_stand(); st._line_face_off(); _face_off(); _bounce(false); return true
	return false

class Laugh extends SkeletonModifier3D:
	var w := 0.0; var on := true; var t := 0.0
	func _process_modification():
		var sk := get_skeleton(); var dt := get_process_delta_time(); t += dt
		w = move_toward(w, 1.0 if on else 0.0, dt * 2.5)
		if w <= 0.0: return
		var left := (sk.global_basis.inverse() * (sk.get_parent() as Node3D).global_basis.x).normalized()
		var sh := sin(t * 24.0) * (0.45 + 0.55 * maxf(0.0, sin(t * 2.3)))
		for p in [["spine_01", 7.0, 0.8], ["spine_03", 6.0, 1.8], ["neck_01", 1.0, 0.6], ["head", -5.0, 0.9]]:
			var i := sk.find_bone(p[0])
			if i < 0: continue
			var g := sk.get_bone_global_pose(i)
			sk.set_bone_global_pose(i, Transform3D(Basis(left, deg_to_rad((float(p[1]) + float(p[2]) * sh) * w)) * g.basis, g.origin))
func _laugh(sec: float):
	if not main.S.has("natsuki_node"): return
	var sk: Skeleton3D = main.S.natsuki_node.find_children("*", "Skeleton3D", true, false)[0]
	var l := Laugh.new(); sk.add_child(l)
	var hd := BoneAttachment3D.new(); hd.bone_name = "head"; sk.add_child(hd)
	var h := ReachT.new(); h.side = "l"; h.target_node = hd   # (the left: the roll of tape is in her right, and it hid her face)
	var r: Node3D = main._rig_of("natsuki")
	h.offset = r.global_basis * Vector3(0.045, -0.055, 0.12); h.pole = r.global_basis * Vector3(0.5, -1.0, 0.1)
	h.palm_up = true; h.palm_dir = r.global_basis * Vector3(0.0, 0.0, -1.0); h.flat_dir = r.global_basis * Vector3(-1.0, 0.3, 0.0)   # (laid over her mouth, the fingers across)
	sk.add_child(h)
	create_tween().tween_property(h, "w", 1.0, 0.45).set_trans(Tween.TRANS_SINE)
	# the hand only a moment (held there it hid the laugh, and in print her back it looked like): then her face again, still at it
	get_tree().create_timer(1.9).timeout.connect(func(): create_tween().tween_property(h, "w", 0.0, 0.6).set_trans(Tween.TRANS_SINE))
	get_tree().create_timer(sec).timeout.connect(func(): l.on = false)

# for the takes the board gives back the evening sky in the doorway, not the lamp: under the lamp's orange the white
# sweater printed as skin (light the same strength, less of it: 0.35, only sank her in the dark)
var bounce0 := -1.0; var bounce_c := Color.WHITE
func _bounce(take: bool):
	var l: Variant = main.lights.get("refl")
	if not l is Light3D: return
	if bounce0 < 0.0: bounce0 = l.light_energy; bounce_c = l.light_color
	var tw := create_tween().set_parallel()
	tw.tween_property(l, "light_energy", bounce0 * (0.8 if take else 1.0), 1.2)
	tw.tween_property(l, "light_color", Color(0.7, 0.85, 1.0) if take else bounce_c, 1.2)

# the film's lamp (the fresnel in the hall, plan 4.7, 3.4) is on him as he comes: against the open door he was a shape with no face
var lamp_at: Node3D = null
func _lamp():
	if lamp_at == null: lamp_at = Node3D.new(); add_child(lamp_at); lamp_at.global_position = main.b2g([-0.1, 2.9, 1.95])
	st._line_face("taiga", lamp_at, Color(1.0, 0.72, 0.42), 2.6, 4.5)
	# on him alone: Natsuki on the mark stands in its way, and it burnt her sweater's knit out
	for gi in (main.S.taiga_node as Node).find_children("*", "GeometryInstance3D", true, false): (gi as GeometryInstance3D).layers |= 1 << 11
	if st.line_light: st.line_light.light_cull_mask = 1 << 11
	# 2026-12-30（採点 版382「本番で、戸口の大河の顔が暗い」）: his head hangs in this walk, and the lamp, from above, found his cap of hair. What comes
	# back off the hall's floor, on his face alone; it goes with the take (zom_off)
	if not trig.has_node("facelamp"):
		preload("res://scripts/facelamp.gd").put_on(trig, trig, Vector3(0.10, 1.05, 0.80), st._arg_f("--takeface=", 1.5))
		var fl := trig.get_node_or_null("facelamp") as OmniLight3D
		if fl: fl.light_color = Color(1.0, 0.76, 0.5)

func _face_off():
	var fl := trig.get_node_or_null("facelamp")
	if fl: var tw := create_tween(); tw.tween_property(fl, "light_energy", 0.0, 0.9); tw.tween_callback(fl.queue_free)

func _come(from: Array, to: Array):
	trig.global_transform = Transform3D(Basis(Vector3.UP, _yaw(from, to)), _at(from))
	goal = _at(to); nstate = "walk"
	if tap.has_animation("take/z"): tap.play("take/z", 0.0, SPEED / clip_speed)
	Sound.one(self, "ch3_moan2", -9.0, _head())

# back to the door on his own feet; when he is there and it is time, he comes again (waiting)
var waiting := false
func _back():
	main.walk_to("taiga", [[START[0] + 4.8, 6.3 - START[1], _floor(START[1])]], Callable(), _yaw(START, MARK))

func _yaw(a: Array, b: Array) -> float:
	var d := _at(b) - _at(a); return atan2(d.x, d.z)

func _stand():
	nstate = "none"; arrived = Callable()
	if tap.has_animation("talk/idle"): tap.play("talk/idle", 0.45)

func _camera_to_kiryu():
	var k: Node3D = main._rig_of("kiryu")
	var cam := Node3D.new(); cam.name = "handheld"; main.add_child(cam)
	var parts := []; var bb := AABB()
	for mi in main.S.env_node.find_children("*", "MeshInstance3D", true, false):
		var nm := String(mi.name)
		if nm.begins_with("vcam_") or nm.begins_with("lcd") or nm.begins_with("recled"):
			var a: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
			bb = a if parts.is_empty() else bb.merge(a); parts.append(mi)
	if parts.is_empty(): return
	cam.global_position = bb.get_center()
	for mi in parts:
		if mi.get_parent() in parts: continue
		var gt: Transform3D = (mi as Node3D).global_transform
		mi.get_parent().remove_child(mi); cam.add_child(mi); (mi as Node3D).global_transform = gt
	var f := k.global_basis.z; f.y = 0.0; f = f.normalized()
	var to: Vector3 = k.global_position + Vector3.UP * 1.36 + f * 0.34
	create_tween().tween_property(cam, "global_position", to, 0.7).set_trans(Tween.TRANS_SINE)
	var ksk: Skeleton3D = k.find_children("*", "Skeleton3D", true, false)[0]
	# 2027-01-02（ユーザー「1…をなおして」、人物の体の一覧 1）: both hands stood open beside it, holding nothing. The right is round its side, the left under the lens
	var h: Node = load("res://scripts/handfix.gd").new(); h.name = "camhold"; h.kind = "cam"; h.cam = cam; h.fw = f; h.amount = 0.0; ksk.add_child(h)
	create_tween().tween_property(h, "amount", 1.0, 0.7).set_trans(Tween.TRANS_SINE)

# her feet and eyes led for a moment: [x, y, yaw deg, pitch deg], one after the other over sec
func _walk_mio(to: Array, sec: float):
	var pl: Node = st.player; var p: Vector3 = pl.global_position
	var y0 := rad_to_deg(pl.yaw); var path := [[0.0, p.x, p.z, y0, rad_to_deg(pl.pitch)]]
	for i in to.size():
		var y1: float = y0 + wrapf(float(to[i][2]) - y0, -180.0, 180.0); y0 = y1
		path.append([sec * float(i + 1) / to.size(), float(to[i][0]), -float(to[i][1]), y1, float(to[i][3])])
	pl.auto_path = path; pl.auto_t = 0.0; pl.auto_ghost = true
	# 2026-12-23（ユーザー、試作349「三脚振り下ろすの、玄関まで寄ってからにする？」）: she was meant to be on Natsuki's mark by then.
	# E pressed within 1.6 s of the offer: the first walk's own timer then cleared the second one's path, and she swung from
	# back by the stair. Each walk clears only itself
	walk_n += 1; var me := walk_n
	get_tree().create_timer(sec + 0.15).timeout.connect(func(): if me == walk_n: pl.auto_path = []; pl.auto_ghost = false)
var walk_n := 0

func _take():
	want_take = false; holding = true; st.note_lb.text = ""
	var parts := []; var bb := AABB()
	for mi in main.S.env_node.find_children("tpd_*", "MeshInstance3D", true, false):
		var a: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
		bb = a if parts.is_empty() else bb.merge(a); parts.append(mi)
	weapon = Node3D.new(); weapon.name = "take_tripod"; main.add_child(weapon)
	weapon.global_position = Vector3(bb.get_center().x, bb.position.y, bb.get_center().z)
	for mi in parts:
		if mi.get_parent() in parts: continue
		var gt: Transform3D = (mi as Node3D).global_transform
		mi.get_parent().remove_child(mi); weapon.add_child(mi); (mi as Node3D).global_transform = gt
	for mi in parts:
		(mi as MeshInstance3D).gi_mode = GeometryInstance3D.GI_MODE_DISABLED; (mi as MeshInstance3D).extra_cull_margin = 2.0
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	main.remove_child(weapon); st.player.get_node("Head/Camera").add_child(weapon)
	_held(0.0)
	Sound.one(self, "tripod_bump", -10.0, st.player.global_position + Vector3.UP)
	print("STORY take tripod t=%.1f at=%s mio=%s" % [st.t_now, str(bb.get_center()), str(st.player.global_position)])
	_walk_mio([[MARK[0], MARK[1], 6.0, -4.0], [SWING_AT[0], SWING_AT[1], 0.0, -2.0]], 2.2)
	st._start(st.B("本番.寸止め"))

# 2026-12-23（ユーザー、試作349「一瞬で夏希が移動するのが変。直す」）: she was put by the wall in one frame. She walks there, as Mio is
# offered the tripod
func _natsuki_walks() -> bool:
	if not main.S.has("natsuki_node"): return false
	if not main.S.has("natsuki_col"): var c := Node3D.new(); main.add_child(c); main.S["natsuki_col"] = c
	if not nat_ready:
		nat_ready = true; main._talk_anims("natsuki", main.S.natsuki_node); main._walk_anims("natsuki", main.S.natsuki_node)
		main.stand_anim["natsuki"] = "talk/idle"
	return true
var nat_ready := false
func _natsuki_aside():
	if not _natsuki_walks(): return
	# the walkway is a metre wide and Mio stood in it: she went through Mio's eye, a face and hair as big as the picture. Mio
	# steps to the stair's side first, and she goes by along the other wall, half a metre off
	get_tree().create_timer(0.55).timeout.connect(func():
		main.walk_to("natsuki", [[4.62, 2.35, 0.0], [4.44, 2.70, 0.0], [4.32, 3.0, 0.0]], Callable(), atan2(0.6, -1.0)))

# 2026-12-23（ユーザー、試作349「大河が酔っ払いみたいというけど、夏希は大河の方をみていないのは不自然」）: she hears him behind her and
# turns to him (side on to the hall, so her face still reads from Mio's place), and it is him she laughs at
func _natsuki_to_him():
	get_tree().create_timer(1.3).timeout.connect(func():
		st.look_over["natsuki"] = _head
		if not _natsuki_walks(): return
		var to := _at(NG_AT) - (main._rig_of("natsuki") as Node3D).global_position
		var y := atan2(to.x, to.z)
		main.turn_person("natsuki", y - 0.6 if wrapf(y - (main._rig_of("natsuki") as Node3D).global_rotation.y, -PI, PI) > 0.0 else y + 0.6))

# fps.gd _held: the same hands, the same heave and blow; here it is stopped before it lands (STOP)
const STOP := 0.41
func _held(k: float):
	var rest := Basis.from_euler(Vector3(deg_to_rad(-12.0), deg_to_rad(8.0), deg_to_rad(-16.0)))
	var up := Basis.from_euler(Vector3(deg_to_rad(28.0), deg_to_rad(4.0), deg_to_rad(-10.0)))
	var down := Basis.from_euler(Vector3(deg_to_rad(-78.0), deg_to_rad(14.0), deg_to_rad(6.0)))
	var b := rest; var hand := Vector3(0.30, -0.52, -0.42)
	if k > 0.0 and k < 0.3:
		var q := smoothstep(0.0, 0.3, k); b = rest.slerp(up, q); hand = hand.lerp(Vector3(0.30, -0.36, -0.36), q)
	elif k >= 0.3:
		var q2 := (k - 0.3) / 0.2; q2 = q2 * q2; b = up.slerp(down, q2); hand = Vector3(0.30, -0.36, -0.36).lerp(Vector3(0.12, -0.50, -0.50), q2)
	weapon.transform = Transform3D(b, hand) * Transform3D(Basis(), Vector3(0, -0.42, 0))

# offered (and answered) only when he is within the tripod's length: it said 「振る」 from the moment he came in at the door
func _within() -> bool: return nstate != "none" and _reach_d() <= REACH - 0.25
func _reach_d() -> float: return (_head() - (st.player.get_node("Head/Camera") as Node3D).global_position).length()
func swing():
	if not can_swing or swing_t >= 0.0 or not _within(): return
	swing_t = 0.0; swings += 1

func _swing_tick(dt: float):
	if swing_t < 0.0: return
	var t0 := swing_t; swing_t += dt
	if t0 < HEAVE and swing_t >= HEAVE: Sound.one(self, "swing", -8.0)
	var stop_t := HEAVE + (STOP - 0.14) / 0.86 * 0.78
	if swing_t <= stop_t:
		_held(0.14 * pow(swing_t / HEAVE, 2.0) if swing_t < HEAVE else 0.14 + (swing_t - HEAVE) / 0.78 * 0.86)
		return
	if t0 <= stop_t: _judge()
	# held there a moment, shaking a little, then lowered
	var h := swing_t - stop_t
	if h < 0.7: _held(STOP + 0.006 * sin(h * 46.0) * exp(-h * 5.0))
	else:
		var a := weapon.transform; _held(0.0); var r := weapon.transform
		weapon.transform = a.interpolate_with(r, 1.0 - exp(-dt * 6.0))
		if h > 1.6: swing_t = -1.0; _held(0.0)

var _last_near := false
func _judge():
	var cam: Camera3D = st.player.get_node("Head/Camera")
	var to := _head() - cam.global_position
	var near: bool = to.length() <= REACH - 0.25 and (-cam.global_basis.z).angle_to(to) < deg_to_rad(16.0)
	_last_near = near
	print("STORY take swing %d near=%s d=%.2f t=%.1f" % [swings, near, to.length(), st.t_now])
	if swings == 1:   # whatever she did, it is not what he wants: too far off, or she held back
		_stop_him(); st._start(st.B("本番.遠い" if not near else "本番.ためらう"))
	elif not near and swings < 4:   # 2027-01-01（遊んだ記録 7）: past him, the second and third times no one said a word. He stops it and has it again
		_stop_him(); st._start(st.B("本番.遠い" if to.length() > REACH - 0.25 else "本番.ためらう"))
	elif near or swings >= 4:
		can_swing = false; _stop_him(); st._start(st.B("本番.それ"))

func _stop_him():
	var can_swing_again: bool = not (swings >= 4 or swings > 1 and _last_near)
	can_swing = false
	if tap.current_animation == "take/z": tap.speed_scale = 0.0
	nstate = "none"
	get_tree().create_timer(0.7).timeout.connect(func(): tap.speed_scale = 1.0; _stand())
	if can_swing_again: get_tree().create_timer(1.6).timeout.connect(_back)

func input(e) -> bool:
	var key_e: bool = e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_E
	var click: bool = e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if want_take and (key_e or click): _take(); return true
	if can_swing and (key_e or click): swing(); return true
	return false

func _process(dt):
	if st.mode == st.END: can_swing = false; want_take = false; return
	st.player.move_enabled = false
	if want_take: st.note_lb.text = st.T("［Ｅ　三脚］")
	elif can_swing and swing_t < 0.0 and _within(): st.note_lb.text = st.T("［左クリック　振る］")
	elif holding: st.note_lb.text = ""
	_swing_tick(dt)
	if waiting and not main.walkers.has("taiga") and swing_t < 0.0 and st.player.auto_path.is_empty(): waiting = false; _come(START, HIT_AT)
	if nstate == "walk":
		var d := goal - trig.global_position; var flat := Vector3(d.x, 0, d.z)
		if flat.length() < 0.03:
			nstate = "stand"
			if tap.current_animation == "take/z": tap.speed_scale = 0.35   # he sways where he is, groping
			if arrived.is_valid(): var c := arrived; arrived = Callable(); c.call()
		else:
			var y := trig.global_position.y
			trig.global_position += flat.normalized() * minf(SPEED * dt, flat.length())
			trig.global_position.y = move_toward(y, _floor(-trig.global_position.z), dt * 0.5)
	if main.S.has("taiga_col"): (main.S.taiga_col as Node3D).global_position = trig.global_position
	# the unattended run: E for the tripod, one swing far off, the rest with him before her
	if st.demo_on:
		if want_take:
			t_wait += dt
			if t_wait > 2.2: t_wait = 0.0; _take()
		elif can_swing and swing_t < 0.0 and _within():
			var cam: Camera3D = st.player.get_node("Head/Camera"); var to := _head() - cam.global_position
			st.player.yaw = lerp_angle(st.player.yaw, atan2(-to.x, -to.z), 1.0 - exp(-dt * 5.0))
			st.player.pitch = lerpf(st.player.pitch, asin(clampf(to.normalized().y, -1.0, 1.0)), 1.0 - exp(-dt * 5.0))
			if (to.length() < (1.45 if swings == 0 else 1.3) or nstate == "stand") and not "--noswing" in OS.get_cmdline_user_args(): swing()
