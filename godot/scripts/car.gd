## 第1章の頭：行きの車の中（2026-11-20 練り直し。台本は story/ch1.txt【一.車】【一.車.停める】【一.車.*】）。
## 序章のあと、第1章のカード「あの別荘には、どうして行ったんですか？」から始まり、家が見えて題名が一度出て、夕方の撮影（main の
## dusk、story.gd）へ続く。main.gd が play="ch1car" で作る（家まるごとの夕方の光：TIME "dusk"）。
##
## 澪は助手席（左）に座ったまま見回せる。歩けない。Ｅで調べる（テープ、夏希のスマホ、後ろの真琴、窓の外）。
## カメラは澪の目のまま切らない。夏希の台詞は時間で流れ、調べている間も止まらない（door.gd と同じ仕組み）。
## 車は林道（blender/outside_geo.py ROAD）を南から上り、崩れる前の路肩の曲がり角を通り、私道（DRIVE）の入り口で停まる。
## 夏希が話し終えると私道を上る。林の切れ目で、プレイヤーが前（家）を見るまで車はゆっくり進み、見たら題名を一度だけ出す。
##
## The car is this script's own: Natsuki's white car (the Tripo mesh the house has parked on the drive, ext_car, a copy of it
## cut at the belt line so that its hood shows through the windshield) round an inside built here (dash, wheel, seats,
## pillars, roof, the mirror). Natsuki drives (sitting, her hands held on the wheel by a two-bone reach), Makoto sleeps
## behind Mio.
extends "res://scripts/story.gd"
const Sound = preload("res://scripts/sound.gd")

# the way, in Blender's world metres (x, y, z of the road's surface): the forest road from its south end up round the bend
# above the ravine (the shoulder that goes at two, its cone and its board) west to the drive, then the drive up to the house.
# Made by outside_geo.py ROAD / DRIVE (on the left half of the road, round the cone on the right): the generator is in
# NOTES.md (2026-11-20 行きの車).
const PATH := [[42.78, 106.47, -10.715], [44.07, 104.95, -10.708], [45.37, 103.43, -10.702], [46.68, 101.92, -10.698], [47.98, 100.4, -10.695], [49.28, 98.87, -10.696], [50.58, 97.34, -10.7], [51.86, 95.81, -10.708], [53.14, 94.26, -10.721], [54.4, 92.71, -10.738], [55.68, 91.18, -10.761], [56.97, 89.66, -10.788], [58.26, 88.12, -10.821], [59.54, 86.56, -10.857], [60.78, 84.96, -10.897], [61.98, 83.32, -10.94], [63.1, 81.6, -10.984], [64.12, 79.82, -11.029], [65.05, 78.01, -11.073], [65.91, 76.17, -11.114], [66.7, 74.29, -11.149], [67.4, 72.37, -11.176], [68.01, 70.42, -11.191], [68.51, 68.42, -11.189], [68.86, 66.38, -11.168], [69.03, 64.3, -11.122], [69.01, 62.22, -11.048], [68.8, 60.15, -10.944], [68.4, 58.11, -10.809], [67.82, 56.11, -10.642], [67.07, 54.17, -10.447], [66.12, 52.3, -10.23], [64.97, 50.55, -10.01], [63.66, 48.93, -9.79], [62.24, 47.43, -9.57], [60.72, 46.05, -9.35], [59.15, 44.75, -9.13], [57.52, 43.52, -8.91], [55.84, 42.37, -8.69], [54.12, 41.28, -8.47], [52.36, 40.26, -8.25], [50.55, 39.32, -8.03], [48.7, 38.46, -7.81], [46.8, 37.69, -7.59], [44.87, 37.01, -7.37], [42.9, 36.45, -7.15], [40.91, 35.99, -6.93], [38.91, 35.62, -6.71], [36.92, 35.29, -6.49], [34.93, 35.01, -6.27], [32.94, 34.75, -6.05], [30.95, 34.49, -5.83], [28.98, 34.23, -5.61], [27.0, 33.95, -5.39], [25.0, 33.69, -5.17], [23.01, 33.45, -4.95], [21.02, 33.23, -4.73], [19.02, 33.02, -4.51], [17.03, 32.81, -4.29], [15.04, 32.61, -4.07], [13.05, 32.41, -3.85], [8.3, 30.53, -3.294], [7.82, 29.11, -3.08], [7.28, 27.71, -2.839], [6.69, 26.33, -2.58], [6.07, 24.96, -2.317], [5.47, 23.59, -2.06], [4.88, 22.21, -1.822], [4.31, 20.82, -1.61], [3.74, 19.43, -1.427], [3.19, 18.04, -1.271], [2.65, 16.64, -1.138], [2.13, 15.23, -1.023], [1.63, 13.81, -0.92], [1.17, 12.39, -0.824], [0.75, 10.95, -0.731]]
const DRIVE_I := 61                  # PATH's first point on the drive
const SLIP_AT := [67.87, 60.03]      # the shoulder that goes (outside_geo SLIP_IDX)
const HOUSE_AT := [0.2, 4.0, 1.5]    # the front of the house (what she should see at the gap)
const HOUSE_MID := [0.2, 3.0, 3.0]   # 試作313 #5: the middle of the whole front (the car stops with it in the middle of her view)
const STOP_BACK := 24.0              # she stops on the forest road this far short of the drive (the house is not seen from there:
                                     # from the drive's foot it is, 試し撮り 2026-11-20)
# 2026-11-21（ユーザー「夏希の顔が直ってない」）: her face was sheared when she turned to Mio. The head bone's weights run down into
# the cheeks and jaw mixed with the neck's (as Makoto's did, NOTES), so a head turned against its neck drags the lower face behind.
# The whole turn goes to the neck: the head stays rigid on it
const NAT_NECK_SHARE := 0.5    # of what is left after the chest. 試作304（#6「夏希の頭が伸び縮みしている」）: the neck took all of it (1.0) and its skin drew long as she turned; the head takes the other half
const NAT_CHEST_SHARE := [0.3, 0.45]   # spine_02, spine_03: shares of what is left (the neck alone at 3/4 of the turn looked thin, ユーザー 11-21 16時半)
const REVEAL_IN := 3.0               # metres up the drive: the house in the gap of the cedars, ahead
const END_BACK := 6.5                # it stops here, short of the porch (the cut is before). 試作313 #5: 5 → 6.5 m, the whole house in the windscreen

# the car's frame: x to the right, y up from the ground, -z forward (front). Right-hand drive: Natsuki at +x, Mio at -x
const LEN := 4.0
const SEAT_MIO := Vector3(-0.37, 0.40, 0.10)     # the cushion under her (the player's body stands here)
const EYE_UP := 0.70                             # her eye over it
const SEAT_NAT := Vector3(0.37, 0.40, 0.10)
const SEAT_MK := Vector3(-0.30, 0.42, 0.96)
const NAT_LIFT := Vector3(0.0, 0.06, -0.03)   # 試作282
const NAT_FWD := 0.08    # 2026-11-27: her seat and she, this much nearer the wheel (the arms were straight out to it)
const WHEEL := Vector3(0.37, 0.90, -0.34)        # the wheel's middle
const WHEEL_TILT := 0.42                          # its face turned up from upright (rad)
const WHEEL_R := 0.185
const MIRROR := Vector3(0.0, 1.245, -0.28)
const TAPE_AT := Vector3(-0.28, 0.934, -0.74)    # on the dash, Mio's side, against the windshield
const PHONE_AT := Vector3(0.13, 0.86, -0.505)    # clipped to the vent at the wheel's left (the middle of the dash: Mio sees it)
const BELT := 0.98                               # the Tripo body is cut above this (the inside is ours)

var LINES := []; var LIF := []; var li := 0
var STOP_LINES := []; var SIF := []; var si := 0
var car: Node3D
var curve: Curve3D
var d := 0.0                # metres along the way
var v := 4.6                # m/s
var d_slip := 0.0
var d_stop := 0.0
var d_drive := 0.0
var d_reveal := 0.0
var d_end := 0.0
var stage := "card"         # card | drive | stop | parked | drive_on | gap | title | out
var t_stage := 0.0
var card: Control
var card_t := 0.0
var wheel: Node3D
var steer := 0.0
var nat_ik: ReachIK
var mirror_vp: SubViewport
var mirror_cam: Camera3D
var mirror_mesh: MeshInstance3D
var title_layer: CanvasLayer
var title_rect: TextureRect
var title_t := -1.0
const TITLE_LOOK := 4.5   # s of the house before the full-screen name ("full")
# 試作297（赤字 #7「他の案も見たい。（1）全画面にドーン、（2）タランティーノならどうするか」）: --titlemode=full | qt to see
# them; "" is the title as it was (low over the dashboard, fading in on the house)
# 2026-11-28（ユーザー「前の題名映像候補も残しておいて、新しく作ったものに差し替え。車が止まって、建物を映してちょっと待って
# タイトルバック→章カード、って流れで」）: "stop" is the title now: the car stops at the gap, the house held TITLE_LOOK s, the hit
# and the name on the print's teal, and from there straight to the chapter's card (no return to the car).
# --titlemode=full (the house, the name, the house again: the 11-28 movie) | qt | old (low over the dashboard, as before)
var title_mode := "stop"
const CAR_STOP_SHORT := 1.0     # "stop": metres short of d_end where she stops (--gapstop: at the gap, as 11-28 案2)
var ARGS_GAPSTOP := "--gapstop" in OS.get_cmdline_user_args()
var title_cover: ColorRect
var title_freeze: TextureRect
var title_music: Node
var title_vol := {}
var black: ColorRect
var focus_k := ""
var looked_at := {}
var dlook := {}
var demo_car := false
var demo_looks := [[8.0, "tape"], [15.0, "window"], [26.0, "phone"], [36.0, "makoto"]]
var demo_aims := [[44.0, 52.0, "natsuki"], [53.0, 60.0, "mirror"], [61.0, 70.0, "natsuki"]]   # (t_now) the run turns to these too: the stills
var blink_t := 0.0
var loops := {}
var car_radio_on := false
var radio_p: AudioStreamPlayer
var bump := 0.0
var bump_v := 0.0
var sway := Vector3.ZERO
var prev_fwd := Vector3.FORWARD

func _ready():
	player = main.player
	Engine.remove_meta("night_flags") if Engine.has_meta("night_flags") else null   # 2026-11-21 (review): a new night: the last run's record goes (the chapter menu, F5)
	font = Type.say()
	u = get_viewport().get_visible_rect().size.y / 1080.0
	offscreen = []
	demo_car = "--demo" in OS.get_cmdline_user_args()
	for e in B("一.車"): _line_of(e, LINES, LIF)
	for e in B("一.車.停める"): _line_of(e, STOP_LINES, SIF)
	_page()
	_curve()
	_build_car()
	_people()
	_mirror()
	_title()
	_seat_player()
	_black()
	# the chapter's card, as the old 第1章 had it (main.gd _card), here at the car's start
	card = main.make_card(self, CARD1, Type.card())
	# 試作277（ユーザー「序章が終わって車内シーンにいく瞬間に1章の章カードが表示される。本来の位置に戻す」）: the card is back where
	# it was before 2026-11-20, on the house after the drive (main.gd FROM_CAR). The car opens on the road itself
	card_t = 0.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--cart="): call_deferred("_jump", float(a.substr(7)))   # check stills: the drive from this second
		if a == "--carstop": call_deferred("_jump_stop")
		if a.begins_with("--caraim="): var c2 := a.substr(9).split(","); caraim = Vector3(float(c2[0]), float(c2[1]), float(c2[2]))
		if a.begins_with("--carcam="): var c := a.substr(9).split(","); carcam = Vector3(float(c[0]), float(c[1]), float(c[2]))
		if a == "--cargap": call_deferred("_jump_gap")
		if a.begins_with("--carlook="): var c3 := a.substr(10).split(","); carlook = Vector2(float(c3[0]), float(c3[1]))
	_loop("car_drive", -14.0)
	print("CAR ready d_slip=%.1f d_stop=%.1f d_reveal=%.1f d_end=%.1f len=%.1f" % [d_slip, d_stop, d_reveal, d_end, curve.get_baked_length()])

func _line_of(e: Dictionary, arr: Array, ifs: Array):
	ifs.append(String(e.get("if", "")))
	# 試作276 の感想（ユーザー「4はこちらで返答も選べるようにしたいな。より参加してる感、その場にいる感を出したい」）: her
	# answers to Natsuki are choices (？ in ch1.txt, no time of their own: 4 s after the line before)
	# 2026-12-20（ユーザー試作333「言い終わりからこちらの返答までの間を詰める」）: the answers come as her line is read, not 4 s on
	if e.has("choose"):
		var after := 4.0
		if not arr.is_empty() and arr.back().size() > 2: after = String(arr.back()[2]).length() / 15.0 + 0.9
		arr.append([(float(arr.back()[0]) + after) if not arr.is_empty() else 0.0, "choose", e.choose, e.then]); return
	if e.has("do"): arr.append([e.t, e.do])
	elif e.has("note"): arr.append([e.t, "note", e.note])
	else: arr.append([e.t, e.who, e.text, "testimony" if e.get("testimony", false) else ""])

# ---------------------------------------------------------------- the way
func _curve():
	curve = Curve3D.new(); curve.bake_interval = 0.25
	var pts0 := []
	for p in PATH: pts0.append(main.b2g(p))
	# 試作277（ユーザー「道の三角コーンを突き抜ける。…車は避けるような動きを入れる」）：道の点を細かくして、コーンの横を
	# ハンドルで避けて通る（前後 7m かけて寄り、コーンから 1.8m あける）。The way goes round the cone, eased in and out.
	var pts := []
	for i in pts0.size():
		pts.append(pts0[i])
		if i + 1 < pts0.size() and i + 1 != DRIVE_I:
			for k in [1, 2, 3]: pts.append((pts0[i] as Vector3).lerp(pts0[i + 1], k / 4.0))
	var drive_pt: Vector3 = pts0[DRIVE_I]
	# 試作281（ユーザー「車、ぐにゃぐにゃ走りすぎ！」）: the plan's points joined by straight pieces kinked at every point, and the
	# car turned its nose at each kink. Smoothed (each point toward its neighbours' middle, six times) before the cone's bend
	for it in 6:
		var sm := pts.duplicate()
		for i in range(1, pts.size() - 1): sm[i] = (pts[i - 1] as Vector3) * 0.25 + (pts[i] as Vector3) * 0.5 + (pts[i + 1] as Vector3) * 0.25
		pts = sm
	var cone: Node3D = null
	if main.S.has("env_node"):
		var cs: Array = (main.S.env_node as Node).find_children("ext_slipok_cone*", "MeshInstance3D", true, false)
		if cs.size() > 0: cone = cs[0]
	if cone:
		var c: Vector3 = (cone as MeshInstance3D).global_transform * (cone as MeshInstance3D).get_aabb().get_center()
		# 試作282（ユーザー「コーンを避けるシーン、ぐにゃぐにゃ動く。コーンにぶつからないように軽く右に避けて、元の車線に戻す」）:
		# one lane change, not a wiggle: toward the right until the cone is 1.6 m on the left, held 3 m either side of it, eased
		# in and out over 12 m; then the path is smoothed again so the wheel turns once each way
		var shifts := []; var nrms := []
		for i in pts.size(): shifts.append(0.0); nrms.append(Vector3.ZERO)
		for i in range(1, pts.size() - 1):
			var p: Vector3 = pts[i]
			var tg: Vector3 = (pts[i + 1] - pts[i - 1]); tg.y = 0.0; tg = tg.normalized()
			var nrm := Vector3(-tg.z, 0.0, tg.x)   # the driver's right
			var rel := c - p; rel.y = 0.0
			var along := rel.dot(tg); var side := rel.dot(nrm)
			if absf(along) > 15.0: continue
			var w := 1.0 - smoothstep(3.0, 15.0, absf(along))
			shifts[i] = maxf(0.0, side + 1.6) * w; nrms[i] = nrm
			if absf(along) < 4.0 and "--conedbg" in OS.get_cmdline_user_args(): print("CONE i=%d along %.2f side %.2f shift %.2f" % [i, along, side, shifts[i]])
		for i in range(1, pts.size() - 1):
			if shifts[i] <= 0.0: continue
			pts[i] = (pts[i] as Vector3) + (nrms[i] as Vector3) * float(shifts[i])   # (the normals of the path before the move)
		for it in 3:
			var sm2 := pts.duplicate()
			for i in range(1, pts.size() - 1): sm2[i] = (pts[i - 1] as Vector3) * 0.25 + (pts[i] as Vector3) * 0.5 + (pts[i + 1] as Vector3) * 0.25
			pts = sm2
		var mind := 99.0
		var mini_i := -1
		for qi in pts.size():
			var dq := Vector2((pts[qi] as Vector3).x - c.x, (pts[qi] as Vector3).z - c.z).length()
			if dq < mind: mind = dq; mini_i = qi
		if "--conedbg" in OS.get_cmdline_user_args(): print("CONE nearest i=%d" % mini_i)
		print("CAR cone at ", c, " nearest path point %.2f m" % mind)
	for i in pts.size():
		var a: Vector3 = pts[maxi(i - 1, 0)]; var b: Vector3 = pts[mini(i + 1, pts.size() - 1)]
		var t: Vector3 = (b - a) * 0.22
		curve.add_point(pts[i], -t, t)
	var L := curve.get_baked_length()
	d_slip = curve.get_closest_offset(main.b2g([SLIP_AT[0], SLIP_AT[1], -11.0]))
	d_drive = curve.get_closest_offset(drive_pt)
	d_stop = d_drive - STOP_BACK
	d_end = L - END_BACK
	d_reveal = d_drive + REVEAL_IN
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--carreveal="): d_reveal = d_drive + float(a.substr(12))

func _at(dd: float) -> Transform3D:
	var p := curve.sample_baked(clampf(dd, 0.0, curve.get_baked_length()), true)
	var a := curve.sample_baked(clampf(dd - 2.6, 0.0, curve.get_baked_length()), true)   # 試作281: 1.4 → 2.6 m, the nose follows the road, not each ripple
	var b := curve.sample_baked(clampf(dd + 2.6, 0.0, curve.get_baked_length()), true)
	var f := (b - a).normalized()
	# 試作313 #5（ユーザー「停車位置、建物全体が中央に映る位置に変更」）: over the last metres the nose comes round to the middle
	# of the front (her eyes sit 0.4 m left of the car's line, so the line is aimed that much right of it)
	var w := clampf((dd - (d_end - CAR_STOP_SHORT - 11.0)) / 11.0, 0.0, 1.0) if d_end > 0.0 else 0.0
	if w > 0.0:
		var mid: Vector3 = main.b2g(HOUSE_MID)
		var to: Vector3 = mid - p; to.y = 0.0
		var side: Vector3 = to.normalized().cross(Vector3.UP) * 0.4
		var aim: Vector3 = mid + side - p; aim.y = f.y * aim.length()
		f = f.slerp(aim.normalized(), w * w * (3.0 - 2.0 * w)).normalized()
	var basis := Basis.looking_at(f, Vector3.UP)
	return Transform3D(basis, p)

# ---------------------------------------------------------------- the car
func _build_car():
	car = Node3D.new(); car.name = "car1"; add_child(car)
	# the parked one goes (this is it, on its way up)
	var src: MeshInstance3D = null
	for mi in main.S.env_node.find_children("ext_car*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).visible = false
		if src == null: src = mi
	if src:
		var body := MeshInstance3D.new(); body.mesh = src.mesh; body.name = "car_body"
		var sc: float = src.global_basis.get_scale().x
		# Tripo's front is +z in its own frame (furnish.tripo_prop: -Y in Blender); ours is -z
		body.transform = Transform3D(Basis(Vector3.UP, PI).scaled(Vector3(sc, sc, sc)), Vector3.ZERO)
		body.material_override = _cut_mat(src)
		print("CAR body from %s scale=%s aabb=%s" % [src.name, src.global_basis.get_scale(), src.mesh.get_aabb()])
		body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		car.add_child(body)
	_inside()
	# the dark under the car (as ch7 has it on the drive)
	var sh := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(1.9, 3.9); q.orientation = PlaneMesh.FACE_Y
	sh.mesh = q; sh.position = Vector3(0, 0.03, 0)
	var shm := StandardMaterial3D.new(); shm.albedo_color = Color(0, 0, 0, 0.55); shm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var g := Gradient.new(); g.set_color(0, Color(1, 1, 1, 1)); g.set_color(1, Color(1, 1, 1, 0))
	var gt := GradientTexture2D.new(); gt.gradient = g; gt.fill = GradientTexture2D.FILL_RADIAL; gt.fill_from = Vector2(0.5, 0.5); gt.fill_to = Vector2(1.0, 0.5)
	shm.albedo_texture = gt; sh.material_override = shm; sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	car.add_child(sh)
	car.global_transform = _at(0.0)

# the Tripo body, cut at the belt line and behind the windshield's foot: from inside, its hood and fenders show through the glass
const CUT_SHADER := """shader_type spatial;
render_mode cull_disabled;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform sampler2D rm_tex : filter_linear_mipmap;
uniform float belt = 0.98;
uniform float scale = 4.0;
varying vec3 lp;
void vertex() { lp = VERTEX * scale; }
void fragment() {
	// Tripo's frame: +z its front. The hood runs back to z .95 (y .96), the windshield from there up to the roof (z .35,
	// y 1.30), the roof (1.40) back to z -1.25, the hatch down to -1.95. Above the belt behind the windshield's foot is ours;
	// the door mirrors (out at the sides) stay
	bool mirror = abs(lp.x) > 0.80 && lp.z > 0.55 && lp.z < 1.0 && lp.y < 1.18;
	if (lp.y > belt && lp.z < 0.95 && !mirror) discard;
	vec4 a = texture(albedo_tex, UV);
	ALBEDO = a.rgb;
	vec4 rm = texture(rm_tex, UV);
	ROUGHNESS = clamp(rm.g, 0.25, 1.0);
	METALLIC = rm.b * 0.6;
	if (!FRONT_FACING) { ALBEDO *= 0.15; }
}
"""
func _cut_mat(src: MeshInstance3D) -> Material:
	var m0 := src.get_active_material(0) as StandardMaterial3D
	var sm := ShaderMaterial.new(); var sh := Shader.new(); sh.code = CUT_SHADER; sm.shader = sh
	if m0:
		sm.set_shader_parameter("albedo_tex", m0.albedo_texture)
		sm.set_shader_parameter("rm_tex", m0.roughness_texture if m0.roughness_texture else m0.albedo_texture)
	sm.set_shader_parameter("belt", BELT)
	var sc := src.global_basis.get_scale().x
	sm.set_shader_parameter("scale", sc)
	return sm

func _mat(c: Color, rough := 0.85, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = rough; m.metallic = metal
	return m

func _box(parent: Node3D, size: Vector3, at: Vector3, m: Material, rot := Vector3.ZERO, nm := "") -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = size; mi.mesh = bm; mi.material_override = m
	mi.position = at; mi.rotation = rot
	if nm != "": mi.name = nm; mi.set_meta("part", nm)   # (a second of the same name is renamed by Godot: the part is kept here)
	parent.add_child(mi)
	return mi

# 2026-11-21（ユーザー「ここ、作り物っぽい」：Aピラーとルームミラー）: a rounded trim piece between two points, its section an
# ellipse (rx across, ry deep), its ends rounded: the pillars' moulded plastic, not boards
func _rod(parent: Node3D, a: Vector3, b: Vector3, rx: float, ry: float, m: Material, nm := "", lean := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var cm := CapsuleMesh.new()
	var L := a.distance_to(b)
	cm.radius = 0.5; cm.height = maxf(L / rx, 1.0) * 1.0; cm.radial_segments = 16; cm.rings = 6
	mi.mesh = cm; mi.material_override = m
	var f := (b - a).normalized()
	var side := (lean if lean != Vector3.ZERO else Vector3.RIGHT)
	var zx := f.cross(side).normalized(); var xx := zx.cross(f).normalized()
	mi.transform = Transform3D(Basis(xx * rx * 2.0, f * (L / cm.height), zx * ry * 2.0), (a + b) * 0.5)
	if nm != "": mi.name = nm; mi.set_meta("part", nm)   # (a second of the same name is renamed by Godot: the part is kept here)
	parent.add_child(mi)
	return mi

# a slab between two points along z (for the dash's top, the roof, the pillars): its thickness t, its width w
func _slab(parent: Node3D, a: Vector3, b: Vector3, w: float, t: float, m: Material, nm := "") -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var bm := BoxMesh.new()
	var L := a.distance_to(b)
	bm.size = Vector3(w, t, L); mi.mesh = bm; mi.material_override = m
	var f := (b - a).normalized()
	var up := Vector3.UP if absf(f.dot(Vector3.UP)) < 0.95 else Vector3.RIGHT
	mi.transform = Transform3D(Basis.looking_at(f, up), (a + b) * 0.5)
	if nm != "": mi.name = nm; mi.set_meta("part", nm)   # (a second of the same name is renamed by Godot: the part is kept here)
	parent.add_child(mi)
	return mi

func _inside():
	var dash := _mat(Color(0.105, 0.105, 0.11), 0.9)
	var dash2 := _mat(Color(0.16, 0.16, 0.165), 0.7)
	var cloth := _mat(Color(0.30, 0.30, 0.31), 1.0)
	var cloth_d := _mat(Color(0.20, 0.20, 0.21), 1.0)
	var liner := _mat(Color(0.62, 0.60, 0.56), 1.0)
	var trim := _mat(Color(0.45, 0.44, 0.42), 0.8)
	var pillar := _mat(Color(0.30, 0.29, 0.28), 0.85)   # the pillars' grey moulding (darker: the sun behind it, not on it)
	var inn := Node3D.new(); inn.name = "inside"; car.add_child(inn)
	# fitted to the Tripo body (its windshield's foot at z -.95, y .96; its top at z -.30, y 1.32; the roof inside 1.34;
	# the hatch from z 1.30): the dash from the windshield's foot back over the gauges, its face down to the knees
	_slab(inn, Vector3(0, 0.905, -0.93), Vector3(0, 0.885, -0.52), 1.56, 0.04, dash, "dash_top")
	_slab(inn, Vector3(0, 0.88, -0.52), Vector3(0, 0.62, -0.40), 1.56, 0.06, dash2, "dash_face")
	_box(inn, Vector3(1.56, 0.28, 0.45), Vector3(0, 0.74, -0.74), dash, Vector3.ZERO, "dash_body")
	# the hood over the gauges (Natsuki's side), the gauges' glass, the centre stack, the glove box, the vents
	_slab(inn, Vector3(0.37, 0.955, -0.68), Vector3(0.37, 0.935, -0.50), 0.36, 0.035, dash, "binnacle")
	var gauge := _mat(Color(0.05, 0.05, 0.06), 0.2); gauge.emission_enabled = true; gauge.emission = Color(0.9, 0.55, 0.2); gauge.emission_energy_multiplier = 0.15
	_box(inn, Vector3(0.30, 0.10, 0.01), Vector3(0.37, 0.87, -0.555), gauge, Vector3(-0.3, 0, 0), "gauges")
	_box(inn, Vector3(0.24, 0.30, 0.12), Vector3(0.0, 0.70, -0.47), dash, Vector3(-0.25, 0, 0), "stack")
	var lcd := _mat(Color(0.03, 0.05, 0.05), 0.3); lcd.emission_enabled = true; lcd.emission = Color(0.35, 0.75, 0.70); lcd.emission_energy_multiplier = 0.35
	_box(inn, Vector3(0.17, 0.05, 0.01), Vector3(0.0, 0.83, -0.405), lcd, Vector3(-0.25, 0, 0), "radio_lcd")
	_box(inn, Vector3(0.40, 0.16, 0.02), Vector3(-0.40, 0.70, -0.42), dash2, Vector3(-0.2, 0, 0), "glovebox")
	for x in [-0.66, -0.12, 0.12, 0.66]:
		_box(inn, Vector3(0.12, 0.05, 0.02), Vector3(x, 0.84, -0.50), _mat(Color(0.06, 0.06, 0.065), 0.6), Vector3(-0.3, 0, 0), "vent")
	# the floor, the console between the seats, the shift
	_box(inn, Vector3(1.6, 0.04, 2.3), Vector3(0, 0.26, 0.40), cloth_d, Vector3.ZERO, "floor")
	_box(inn, Vector3(0.20, 0.20, 0.60), Vector3(0, 0.40, 0.02), dash, Vector3.ZERO, "console")
	_box(inn, Vector3(0.05, 0.12, 0.05), Vector3(0, 0.56, -0.18), dash2, Vector3(0.3, 0, 0), "shift")
	# the roof's lining and the sun visors (folded up)
	# 試作282（ユーザー「車内、上を見上げたときの箱が気になる」）: the lining was one flat slab ending in a square, lit edge over the
	# windshield, with a board-like header under it. Now it runs to the doors' tops, curves down into the windshield's top in
	# three bent strips, and carries what a roof has: the visors flat against it on their hinges, a dome lamp, two grab handles
	var liner2 := _mat(Color(0.50, 0.49, 0.46), 1.0)
	_box(inn, Vector3(1.60, 0.012, 1.50), Vector3(0, 1.352, 0.56), liner2, Vector3.ZERO, "roof")
	# 試作297（赤字 #6「削れてしまってる」, #27: looking up and left, the trees showed where the roof's front corner should be):
	# the lining began at z -.19 and the bent strips are narrower than the cabin, so over the front doors' corners there was
	# nothing between the A pillar and the lining. A shell over the whole cabin, just above the lining, and the rails along
	# the side windows' tops close it (the shell is seen only where the lining does not reach)
	_box(inn, Vector3(1.76, 0.02, 1.90), Vector3(0, 1.372, 0.50), liner2, Vector3.ZERO, "roof_shell")
	for sx in [-1.0, 1.0]:
		_box(inn, Vector3(0.06, 0.07, 1.75), Vector3(sx * 0.775, 1.335, 0.47), liner2, Vector3.ZERO, "roof_rail")
	var bend := [[1.352, -0.19], [1.348, -0.25], [1.338, -0.29], [1.322, -0.32], [1.30, -0.335]]
	for i in bend.size() - 1:
		_slab(inn, Vector3(0, bend[i][0], bend[i][1]), Vector3(0, bend[i + 1][0], bend[i + 1][1]), 1.46 - 0.03 * i, 0.012, liner2, "roof_bend")
	for x in [-0.37, 0.37]:
		_box(inn, Vector3(0.38, 0.014, 0.16), Vector3(x, 1.338, -0.12), _mat(Color(0.44, 0.43, 0.40), 1.0), Vector3.ZERO, "visor")
		_rod(inn, Vector3(x - 0.20 * signf(x), 1.342, -0.19), Vector3(x + 0.18 * signf(x), 1.342, -0.19), 0.006, 0.006, dash2, "visor_hinge", Vector3(0, -1, 0))
	# 2026-12-02（ユーザー、試作310「ルームライト、箱物っぽい」）: the dome lamp was a pale box with square edges. A car's: an oval
	# moulded bezel in the lining's grey, a milky domed lens in it with its edge rounded off, the little switch at its end
	var bez := MeshInstance3D.new(); var bzm := SphereMesh.new(); bzm.radius = 0.5; bzm.height = 1.0; bzm.radial_segments = 32; bzm.rings = 12
	bez.mesh = bzm; bez.material_override = _mat(Color(0.40, 0.39, 0.37), 0.8); bez.name = "dome_bezel"
	bez.position = Vector3(0, 1.346, 0.12); bez.scale = Vector3(0.19, 0.022, 0.115); inn.add_child(bez)
	var lens := MeshInstance3D.new(); var lm := SphereMesh.new(); lm.radius = 0.5; lm.height = 1.0; lm.radial_segments = 32; lm.rings = 12
	lens.mesh = lm; lens.material_override = _mat(Color(0.74, 0.72, 0.66), 0.35); lens.name = "dome"
	lens.position = Vector3(0, 1.338, 0.12); lens.scale = Vector3(0.13, 0.016, 0.07); inn.add_child(lens)
	_rod(inn, Vector3(0.075, 1.336, 0.12), Vector3(0.087, 1.336, 0.12), 0.006, 0.004, dash2, "dome_switch", Vector3(0, -1, 0))
	for sx in [-1.0, 1.0]:
		_rod(inn, Vector3(sx * 0.66, 1.33, 0.52), Vector3(sx * 0.66, 1.33, 0.70), 0.010, 0.014, dash2, "grab", Vector3(sx, 0, 0))
	# the windshield's frame: the pillars (A, B, C), the roof's front edge, the doors' tops (the belt line) and the doors
	for sx in [-1.0, 1.0]:
		_rod(inn, Vector3(sx * 0.73, 0.94, -0.95), Vector3(sx * 0.68, 1.34, -0.30), 0.040, 0.060, pillar, "pillar_a", Vector3(sx, 0, 0))   # (8時: wider, onto the glass's edge)
		# (2026-11-21 8時「車、ピラーすべて直して」: B and C were a box and a board. Moulded like A, the same grey: B narrow and
		# tall from the belt to the roof, a little in at the top; C broad, leaning back to the hatch)
		_rod(inn, Vector3(sx * 0.74, 0.93, 0.42), Vector3(sx * 0.68, 1.35, 0.44), 0.034, 0.080, pillar, "pillar_b", Vector3(sx, 0, 0))
		# its seat belt: the anchor high on the pillar, the strap hanging down it to the belt line (what says "car" at a glance)
		var webbing := _mat(Color(0.09, 0.09, 0.10), 0.9)
		_rod(inn, Vector3(sx * 0.70, 1.23, 0.385), Vector3(sx * 0.70, 1.16, 0.38), 0.012, 0.028, dash2, "belt_anchor", Vector3(sx, 0, 0))
		_rod(inn, Vector3(sx * 0.695, 1.20, 0.375), Vector3(sx * 0.715, 0.90, 0.36), 0.004, 0.023, webbing, "belt_strap", Vector3(sx, 0, 0))
		_rod(inn, Vector3(sx * 0.725, 0.96, 1.46), Vector3(sx * 0.645, 1.345, 1.26), 0.036, 0.120, pillar, "pillar_c", Vector3(sx, 0, 0))
		_box(inn, Vector3(0.06, 0.70, 1.35), Vector3(sx * 0.80, 0.63, -0.27), cloth_d, Vector3.ZERO, "door_f")
		_box(inn, Vector3(0.06, 0.70, 0.90), Vector3(sx * 0.80, 0.63, 0.86), cloth_d, Vector3.ZERO, "door_r")
		_box(inn, Vector3(0.10, 0.04, 2.45), Vector3(sx * 0.77, 0.975, 0.26), trim, Vector3.ZERO, "belt")
		_box(inn, Vector3(0.09, 0.05, 0.30), Vector3(sx * 0.74, 0.74, -0.22), dash2, Vector3.ZERO, "armrest")
	_box(inn, Vector3(1.44, 0.02, 0.03), Vector3(0, 1.296, -0.34), trim, Vector3.ZERO, "header")   # 試作282: only the thin edge where the lining meets the glass
	_box(inn, Vector3(1.44, 0.08, 0.06), Vector3(0, 1.31, 1.33), trim, Vector3.ZERO, "rear_header")
	_box(inn, Vector3(1.44, 0.04, 0.40), Vector3(0, 0.98, 1.62), cloth_d, Vector3.ZERO, "parcel")
	# the seats: two in front, the bench behind
	for x in [SEAT_MIO.x, SEAT_NAT.x]:
		_box(inn, Vector3(0.50, 0.12, 0.52), Vector3(x, 0.40, 0.10 - (_natfwd() + _natseat() if x == SEAT_NAT.x else 0.0)), cloth, Vector3(0.08, 0, 0), "cushion")
		_slab(inn, Vector3(x, 0.47, 0.38), Vector3(x, 1.10, 0.50), 0.50, 0.12, cloth, "back")
		_box(inn, Vector3(0.26, 0.19, 0.10), Vector3(x, 1.21, 0.53), cloth, Vector3(-0.1, 0, 0), "headrest")
	_box(inn, Vector3(1.36, 0.12, 0.50), Vector3(0, 0.42, 0.98), cloth, Vector3(0.06, 0, 0), "bench")
	_slab(inn, Vector3(0, 0.48, 1.22), Vector3(0, 1.04, 1.32), 1.36, 0.12, cloth, "bench_back")
	# the wheel: a ring on its column, turned by the road (Natsuki's hands on it)
	wheel = Node3D.new(); wheel.name = "wheel"; inn.add_child(wheel)
	wheel.position = WHEEL; wheel.rotation = Vector3(WHEEL_TILT, 0, 0)
	var ring := MeshInstance3D.new(); var tm := TorusMesh.new(); tm.inner_radius = WHEEL_R - 0.016; tm.outer_radius = WHEEL_R + 0.016
	tm.rings = 32; tm.ring_segments = 10; ring.mesh = tm; ring.rotation = Vector3(PI / 2, 0, 0); ring.material_override = _mat(Color(0.06, 0.06, 0.06), 0.55)
	wheel.add_child(ring)
	_box(wheel, Vector3(0.12, 0.10, 0.06), Vector3(0, 0, 0.0), dash2, Vector3.ZERO, "hub")
	for a in [PI / 2, -PI / 2, PI]:
		_box(wheel, Vector3(WHEEL_R - 0.02, 0.03, 0.02), Vector3(cos(a) * WHEEL_R * 0.5, sin(a) * WHEEL_R * 0.5, 0.0), dash2, Vector3(0, 0, a), "spoke")
	_slab(inn, WHEEL + Vector3(0, -0.02, -0.05), WHEEL + Vector3(0, -0.10, -0.24), 0.07, 0.07, dash, "column")
	_tripo_inside(inn)
	# Natsuki's things: the tape on the dash, her phone on the vent
	_tape(inn)
	_phone(inn)
	# the glass: faint, the dash and the sky in it (no more: the road must read through it)
	var glass := StandardMaterial3D.new(); glass.albedo_color = Color(0.55, 0.62, 0.66, 0.07); glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.05; glass.metallic_specular = 0.9; glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	var ws := _slab(inn, Vector3(0, 0.955, -0.97), Vector3(0, 1.33, -0.31), 1.42, 0.004, glass, "windshield")
	ws.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# a little light inside (the sky through the glass): the dash is not lost to black against the bright road
	var fill := OmniLight3D.new(); fill.name = "car_fill"; fill.position = Vector3(0, 1.25, 0.30); fill.omni_range = 2.2
	fill.light_energy = 0.35; fill.light_color = Color(0.85, 0.88, 0.92); fill.shadow_enabled = false; fill.light_specular = 0.05
	car.add_child(fill)
	var fill2 := OmniLight3D.new(); fill2.name = "car_fill2"; fill2.position = Vector3(0, 1.05, -1.0); fill2.omni_range = 1.4
	fill2.light_energy = 0.25; fill2.light_color = Color(1.0, 0.95, 0.88); fill2.shadow_enabled = false; fill2.light_specular = 0.0
	car.add_child(fill2)
	# 2026-11-21 9時（ユーザー「顔が削れてるように見える」：運転する夏希）: the sun from the side window lit half her face and the
	# other half went to the blue of the trees behind, so the face read as cut away. The sky through the windshield onto the two
	# in front: soft, no shadow, from ahead and a little above (it lights the faces, not the roof)
	for x in [SEAT_MIO.x, SEAT_NAT.x]:
		var ff := OmniLight3D.new(); ff.name = "face_fill"; ff.position = Vector3(x * 0.85, 1.08, -0.32); ff.omni_range = 0.75
		ff.omni_attenuation = 1.0; ff.light_energy = float(_carg("facefill", "0.4")); ff.light_color = Color(0.88, 0.92, 1.0)
		ff.shadow_enabled = false; ff.light_specular = 0.0; ff.light_cull_mask = 16   # the people only (layer 5, _people): not the visor, the wheel
		car.add_child(ff)

# 2026-11-21 the user's Tripo dash, front seat and rear bench (画像生成とTripo_8回目; tripo/prep_props.py car_dash, car_seat,
# car_bench). They take the place of the boxes above. Tripo's own axes (measured in Blender, tripo/prep_props.py's import):
# the dash faces the cabin along its +x with the wheel toward its -z; the seats face their +x. Each is turned, sized and stood
# on the floor here; the wheel node (Natsuki's hands) goes to Tripo's wheel and no longer turns (the wheel in the model does not).
var tripo_dash := false
var dash_top_y := -1.0   # the Tripo dash's top under the tape (the tape lies on it)
var caraim := Vector3.ZERO
const DASH_FIT := {"yaw": -90.0, "w": 1.42, "back_z": -0.30, "top": 0.93}
func _prop_in(inn: Node3D, file: String, yaw: float) -> Node3D:
	var n: Node3D = (load(file) as PackedScene).instantiate(); inn.add_child(n)
	n.rotation.y = deg_to_rad(yaw)
	return n

func _local_aabb(inn: Node3D, n: Node3D) -> AABB:
	var bb := AABB(); var first := true
	var inv := inn.global_transform.affine_inverse()
	for g in n.find_children("*", "MeshInstance3D", true, false):
		var m := g as MeshInstance3D
		var b: AABB = (inv * m.global_transform) * m.get_aabb()
		bb = b if first else bb.merge(b); first = false
	return bb

# the highest point of the model's surface over (x, z) in the car's frame (its vertices within 4 cm)
func _top_at(inn: Node3D, n: Node3D, x: float, z: float) -> float:
	var best := -1.0
	var inv := inn.global_transform.affine_inverse()
	for g in n.find_children("*", "MeshInstance3D", true, false):
		var m := g as MeshInstance3D
		var tf: Transform3D = inv * m.global_transform
		for si in m.mesh.get_surface_count():
			var vs: PackedVector3Array = m.mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]
			for v in vs:
				var p: Vector3 = tf * v
				if absf(p.x - x) < 0.04 and absf(p.z - z) < 0.04 and p.y > best: best = p.y
	return best

func _tripo_inside(inn: Node3D):
	if "--boxcar" in OS.get_cmdline_user_args(): return
	var hide := []
	if ResourceLoader.exists("res://props/car_dash.glb"):
		var d := _prop_in(inn, "res://props/car_dash.glb", float(DASH_FIT.yaw))
		var bb := _local_aabb(inn, d)
		var k: float = float(DASH_FIT.w) / bb.size.x
		d.scale = Vector3(k, k, k)
		bb = _local_aabb(inn, d)
		d.position += Vector3(-bb.get_center().x, float(DASH_FIT.top) - bb.end.y, float(DASH_FIT.back_z) - bb.end.z)
		# Tripo's wheel (measured: its rim's far point at model (.29, -.02, -.24)); the ring's middle a little in from it
		var rim: Vector3 = d.transform * Vector3(0.29, -0.023, -0.24)
		wheel.position = rim + Vector3(0, 0, -0.03)
		tripo_dash = true
		dash_top_y = _top_at(inn, d, TAPE_AT.x, TAPE_AT.z); print("CAR dash top under the tape %.3f" % dash_top_y)
		hide += ["dash_top", "dash_face", "dash_body", "binnacle", "gauges", "stack", "radio_lcd", "glovebox", "vent", "column", "hub", "spoke"]
		for c in wheel.get_children(): (c as Node3D).visible = false
		print("CAR tripo dash k=%.2f wheel=%s" % [k, wheel.position])
	if ResourceLoader.exists("res://props/car_seat.glb"):
		for x in [SEAT_MIO.x, SEAT_NAT.x]:
			var st := _prop_in(inn, "res://props/car_seat.glb", 90.0)
			var bb := _local_aabb(inn, st); var k := 1.02 / bb.size.y
			st.scale = Vector3(k, k, k); bb = _local_aabb(inn, st)
			# 2026-11-27（ユーザー「シート、前に出して背中付けて運転している姿勢に」）: her seat slid up to the wheel (NAT_FWD), she with it
			st.position += Vector3(x - bb.get_center().x, 0.28 - bb.position.y, 0.24 - (_natfwd() + _natseat() if x == SEAT_NAT.x else 0.0) - bb.get_center().z)
		hide += ["cushion", "back", "headrest"]
	if ResourceLoader.exists("res://props/car_bench.glb"):
		var bn := _prop_in(inn, "res://props/car_bench.glb", 90.0)
		var bb := _local_aabb(inn, bn); var k := 1.36 / bb.size.x
		bn.scale = Vector3(k, k, k); bb = _local_aabb(inn, bn)
		bn.position += Vector3(-bb.get_center().x, 0.28 - bb.position.y, 1.08 - bb.get_center().z)
		print("CAR tripo bench size=", bb.size)
		hide += ["bench", "bench_back"]
	for a in OS.get_cmdline_user_args():   # check stills: --carhide=visor,pillar_b hides those parts
		if a.begins_with("--carhide="): hide += Array(a.substr(10).split(","))
	for c in inn.get_children():
		for h in hide:
			if c is MeshInstance3D and String(c.get_meta("part", c.name)).begins_with(h): (c as Node3D).visible = false

# the cassette (8 mm: the size of a deck of cards), its label in Natsuki's round hand
var tape_node: Node3D
func _tape(inn: Node3D):
	tape_node = Node3D.new(); tape_node.name = "tape8"; inn.add_child(tape_node)
	tape_node.position = TAPE_AT if dash_top_y < 0.0 else Vector3(TAPE_AT.x, dash_top_y + 0.009, TAPE_AT.z); tape_node.rotation = Vector3(0, 0.35, 0)
	_box(tape_node, Vector3(0.095, 0.016, 0.062), Vector3.ZERO, _mat(Color(0.08, 0.08, 0.085), 0.4), Vector3.ZERO, "shell")
	_box(tape_node, Vector3(0.06, 0.002, 0.03), Vector3(0, 0.0085, 0.006), _mat(Color(0.93, 0.92, 0.86), 0.9), Vector3.ZERO, "label")
	# 2026-11-27（ユーザー赤字 #407）: her hand, not type (ui/label_jouei.png)
	var l := Sprite3D.new(); l.texture = load("res://ui/label_jouei.png"); l.pixel_size = 0.00016; l.shaded = true
	l.rotation = Vector3(-PI / 2, 0, 0); l.position = Vector3(0, 0.0098, 0.006)
	tape_node.add_child(l)

var phone_lb: Label3D
func _phone(inn: Node3D):
	var ph := Node3D.new(); ph.name = "phone"; inn.add_child(ph)
	ph.position = PHONE_AT; ph.rotation = Vector3(-0.3, 0.18, 0)
	_box(ph, Vector3(0.072, 0.15, 0.009), Vector3.ZERO, _mat(Color(0.05, 0.05, 0.06), 0.3), Vector3.ZERO, "case")
	# 2026-11-27（ユーザー「スマホにはマップを表示させる」）: the map of the mountain road, the route in blue to the house; the time
	# and the date stay in the strip at its top (ch1.txt 一.車.スマホ: 八月十四日)
	var scr := StandardMaterial3D.new(); scr.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	scr.albedo_texture = ImageTexture.create_from_image(_map_image()); scr.albedo_color = Color(0.9, 0.9, 0.9)
	var sq := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(0.064, 0.138); sq.mesh = qm
	sq.material_override = scr; sq.position = Vector3(0, 0, 0.0052); sq.name = "screen"; sq.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ph.add_child(sq)
	phone_lb = Label3D.new(); phone_lb.text = "16:52  8月14日"; phone_lb.font = Type.say(); phone_lb.font_size = 32
	phone_lb.pixel_size = 0.00032; phone_lb.modulate = Color(1, 1, 1, 0.95); phone_lb.position = Vector3(0, 0.0635, 0.0058)
	phone_lb.shaded = false; phone_lb.outline_size = 0
	ph.add_child(phone_lb)

# the map on her phone (drawn here: no picture file): pale ground, the green of the hills, grey roads, the route in blue up the
# winding road, her place the arrow at the bottom
func _map_image() -> Image:
	var W := 128; var H := 276
	var im := Image.create(W, H, false, Image.FORMAT_RGB8); im.fill(Color(0.14, 0.15, 0.16))   # (the night look of a map app: on the print a pale map was only white)
	var dot := func(x: float, y: float, r: float, c: Color):
		for yy in range(int(y - r), int(y + r) + 1):
			for xx in range(int(x - r), int(x + r) + 1):
				if xx >= 0 and yy >= 0 and xx < W and yy < H and Vector2(xx - x, yy - y).length() <= r: im.set_pixel(xx, yy, c)
	var line := func(pts: Array, r: float, c: Color):
		for i in pts.size() - 1:
			var a: Vector2 = pts[i]; var b: Vector2 = pts[i + 1]; var n := int(a.distance_to(b)) + 1
			for k in n + 1: dot.call(lerpf(a.x, b.x, float(k) / n), lerpf(a.y, b.y, float(k) / n), r, c)
	# (an independent look at 試作296: one thin line read as a graph, not a map. Few things, thick: blocks of green, a grid of
	# roads, the route in blue, her place and the pin big)
	for g in [[24, 60, 30], [108, 110, 34], [18, 200, 28], [110, 236, 22]]: dot.call(g[0], g[1], g[2], Color(0.17, 0.27, 0.18))
	line.call([Vector2(0, 150), Vector2(128, 172)], 5.0, Color(0.16, 0.26, 0.42))
	for y in [46, 120, 214]: line.call([Vector2(0, y), Vector2(128, y + 8)], 3.5, Color(0.6, 0.6, 0.58))
	for x in [28, 100]: line.call([Vector2(x, 20), Vector2(x + 6, 276)], 3.5, Color(0.6, 0.6, 0.58))
	var way := [Vector2(64, 258), Vector2(64, 222), Vector2(84, 196), Vector2(48, 168), Vector2(80, 134), Vector2(50, 100), Vector2(66, 66)]
	line.call(way, 7.0, Color(0.85, 0.92, 1.0)); line.call(way, 4.5, Color(0.45, 0.75, 1.0))
	dot.call(66, 52, 10.0, Color(0.88, 0.22, 0.18)); dot.call(66, 52, 4.0, Color(1, 1, 1))
	dot.call(64, 258, 11.0, Color(1, 1, 1)); dot.call(64, 258, 8.0, Color(0.25, 0.55, 1.0))
	# the strip at the top (the time is the label over it)
	for y in 22:
		for x in W: im.set_pixel(x, y, Color(0.08, 0.08, 0.10))
	return im

# ---------------------------------------------------------------- the people
func _people():
	for k in ["kiryu", "taiga"]:
		if main.S.has(k + "_node"): (main.S[k + "_node"] as Node3D).visible = false
		if main.S.has(k + "_col"): (main.S[k + "_col"] as Node3D).position.y = -50.0
	# 試作282（ユーザー「夏希、シートに埋もれている。直す」）: the Tripo seat's cushion is higher than the box one SIT_HIP was set
	# for; her thighs were under its top. Up 6 cm and a little forward off the back
	# 試作304（#5「シートの背もたれに夏希の背中を沿わせたい」）: she sat on the front of the cushion, her back a hand's breadth off
	# the seat's back. 2026-12-01（ユーザー「座る位置を8cm後ろにするんじゃなくてシートを8cm前に出す」）: she stays where she
	# sat; her seat comes 8 cm on toward the wheel (NAT_SEAT_FWD) to her back
	_seat("natsuki", SEAT_NAT + NAT_LIFT + Vector3(0, 0, -_natfwd() + float(_carg("natback", "0.0"))), "res://assets/dusk/natsuki_c7.res", "sit_idle")
	_seat_mio()
	main.phones(false)   # 試作277（ユーザー「夏希の手持ちのスマホなくす」）：夏希のスマホは吹き出し口の一台だけ。手の中の物は消す
	_seat("makoto", SEAT_MK, "res://assets/dusk/makoto_talk.res", "sit_a")
	for k in ["natsuki", "makoto"]:   # layer 5: the face fill (_inside) lights them and nothing else
		if main.S.has(k + "_node"):
			for g in (main.S[k + "_node"] as Node).find_children("*", "GeometryInstance3D", true, false): (g as GeometryInstance3D).layers |= 16
	# Makoto sleeps: her eyes stay shut (main.gd _update_faces)
	if main.faces.has("makoto") and not "--mkopen" in OS.get_cmdline_user_args():
		var f = main.faces.makoto
		f.tex = {"open": f.tex.closed, "closed": f.tex.closed, "talk": f.tex.closed}
	if main.S.has("makoto_node"):
		_earphone()
		if not "--mkroll" in OS.get_cmdline_user_args():   # (--mkroll: the clip's own head, for the before picture)
			var msk: Skeleton3D = (main.S.makoto_node as Node).find_children("*", "Skeleton3D", true, false)[0]
			var hr: SkeletonModifier3D = load("res://scripts/headrest.gd").new(); hr.name = "headrest"; msk.add_child(hr)
			earphone.get_parent().remove_child(earphone); add_child(earphone)
			hr.set("follow", earphone); hr.set("follow_at", Vector3(0.066, 0.015, 0.015))
	if main.S.has("natsuki_node"):
		var sk: Skeleton3D = (main.S.natsuki_node as Node).find_children("*", "Skeleton3D", true, false)[0]
		# 2026-12-23（ユーザー、試作349「左腕の肘が身体にめり込んでいるように見える」）: the cream sweater printed as bare paper, arm and
		# body one white shape with no line between: in here it is a deeper cream, so the folds and the arm's own shade print. --natbright: as it was
		if not "--natbright" in OS.get_cmdline_user_args():
			for mi in (main.S.natsuki_node as Node).find_children("*_body*", "MeshInstance3D", true, false):
				for i in range((mi as MeshInstance3D).mesh.get_surface_count()):
					var m0 := (mi as MeshInstance3D).get_active_material(i) as BaseMaterial3D
					if m0 == null or m0.albedo_texture == null: continue
					# 2026-12-28: with the dark band at her neck and cuffs and its ribs (knit.gd); one even tone still read as bare skin. --knit0: as it was
					if "--knit0" in OS.get_cmdline_user_args(): (mi as MeshInstance3D).set_surface_override_material(i, _deeper_cloth(m0, Color(0.50, 0.47, 0.43)))
					else: preload("res://scripts/knit.gd").put_on(m0, "car")
		nat_ik = ReachIK.new(); nat_ik.name = "reach"; sk.add_child(nat_ik)
		nat_ik.setup()
		var nb := (main.S.natsuki_node as Node).find_children("*_body*", "MeshInstance3D", true, false)
		if not nb.is_empty() and not "--handold" in OS.get_cmdline_user_args():
			var oh: Node3D = preload("res://scripts/laphands.gd").new(); add_child(oh)
			if oh.make(nb[0], 0.62): (oh.h.r.root as Node3D).visible = false; oh.close(0.0); oh.visible = false; nat_ik.open_h = oh
			if nat_ik.open_h:
				for ar: Array in nat_ik.arms: if ar[3] < 0.0: nat_ik._sleeve_off_hand(sk, ar)   # (here, under the card, not in the frame she lifts it)
			else: oh.queue_free()

# the same material with only its cloth deeper: her hands and neck are on the same picture and keep their skin (a small mask read
# off that picture; the first try dimmed the whole of it, and the neck went grey under a white face)
func _deeper_cloth(m0: BaseMaterial3D, c: Color) -> BaseMaterial3D:
	var im := m0.albedo_texture.get_image()
	if im == null: return m0
	if im.is_compressed(): im.decompress()
	im.clear_mipmaps(); im.convert(Image.FORMAT_RGB8)
	while im.get_width() > 256: im.shrink_x2()   # (averaged down: resize() took single points of the knit's ridges, and the mask came out in blots)
	im.resize(256, 256)
	var mk := Image.create(256, 256, false, Image.FORMAT_L8)
	for y in 256:
		for x in 256:
			var q := im.get_pixel(x, y)
			# the cream knit: hardly redder than green (skin is), and light
			mk.set_pixel(x, y, Color.WHITE if q.r - q.g < 0.068 and q.r - q.b > 0.0 and q.get_luminance() > 0.45 else Color.BLACK)
	var one := Image.create(4, 4, false, Image.FORMAT_RGBA8); one.fill(c)
	var md := m0.duplicate() as BaseMaterial3D
	md.detail_enabled = true; md.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
	md.detail_mask = ImageTexture.create_from_image(mk); md.detail_albedo = ImageTexture.create_from_image(one)
	if m0.normal_enabled: md.detail_normal = m0.normal_texture
	return md

# 2026-12-11（ユーザー、試作321 #2「ここ自分の足が見えないの変だね」）: looking down from her seat there was the bare floor.
# Her own body sits there now (第7章's mio.glb, its sitting clip), seated as Natsuki is; the head and the hair are not drawn
# (the eye is in it) (--nomiobody: as it was)
func _seat_mio():
	# (the first try turned her rig round by PI and so sat her facing the seat's back, out of sight: the sitting clip on this
	# glb already faces the car's front, as Natsuki's does. --mioflip: that wrong turn, for the before picture)
	if "--nomiobody" in OS.get_cmdline_user_args() or not ResourceLoader.exists("res://assets/dusk/mio.glb"): return
	if not main.S.has("mio_node"): main._load_scene("res://assets/dusk/mio.glb", "mio")
	var inst: Node3D = main.S.mio_node
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		var m3 := mi as MeshInstance3D; var nm := String(m3.name)
		if nm.contains("head") or nm.contains("hair"):
			m3.visible = false
			continue
		m3.extra_cull_margin = 1.0; m3.layers |= 16   # (the face fill lights her as it does the others)
		for i in range(m3.mesh.get_surface_count()):
			var mat := m3.get_active_material(i) as BaseMaterial3D
			if mat != null:
				var d := mat.duplicate() as BaseMaterial3D; d.cull_mode = BaseMaterial3D.CULL_DISABLED; m3.set_surface_override_material(i, d)
	# her back to her seat's back, as Natsuki's is (her seat did not come forward: Natsuki sits 8 cm further back on hers), and the
	# eye a little on (it was 13 cm behind her head's bone, in the headrest: looking down, her own chest hid her lap)
	_seat("mio", SEAT_MIO + NAT_LIFT + Vector3(0, 0, float(_carg("mioback", "0.08"))), "res://assets/dusk/mio_talk.res", "sit_idle")
	if sitters.has("mio") and "--mioflip" in OS.get_cmdline_user_args(): (sitters.mio[1] as Node3D).rotation.y += PI
	_neck_mio(inst)
	if not "--miochair" in OS.get_cmdline_user_args():   # (carlegs.gd: the feet out into the footwell; --miochair: the chair's)
		var msk: Skeleton3D = inst.find_children("*", "Skeleton3D", true, false)[0]
		var lg: SkeletonModifier3D = load("res://scripts/carlegs.gd").new(); lg.name = "carlegs"; msk.add_child(lg)
		lg.set("reach", float(_carg("mioreach", "0.12")))

# 2026-12-21（ユーザー、試作338「人間が人間らしい…かたち」; 買い出しの車 wD 74-89）: with her head not drawn, looking toward the
# driver showed her own neck's hole and the turtleneck's white inside, a headless jumper. Her neck is there, a short column in
# her skin's colour from the neck bone up to the head's, so what she sees of herself is a neck and shoulders (--nomioneck: as before)
func _neck_mio(inst: Node3D):
	if "--nomioneck" in OS.get_cmdline_user_args(): return
	var sks: Array = inst.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty(): return
	var sk: Skeleton3D = sks[0]
	var ni := sk.find_bone("neck_01"); var hi := sk.find_bone("head")
	if ni < 0 or hi < 0: return
	var len := (sk.get_bone_global_rest(hi).origin - sk.get_bone_global_rest(ni).origin).length()
	var ba := BoneAttachment3D.new(); ba.bone_name = "neck_01"; sk.add_child(ba)
	var mi := MeshInstance3D.new(); var cy := CylinderMesh.new()
	cy.top_radius = 0.048; cy.bottom_radius = 0.056; cy.height = len + 0.03; cy.radial_segments = 16; cy.rings = 1; cy.cap_top = true; cy.cap_bottom = false
	mi.mesh = cy; mi.layers |= 16
	# (a plain skin: the head's own material maps its face texture by UV, and a cylinder's UV would put the face on it)
	var m := StandardMaterial3D.new(); m.albedo_color = Color(0.72, 0.56, 0.47); m.roughness = 0.75; mi.material_override = m
	ba.add_child(mi)
	# the bone's own Y need not lie along the neck (試作339, Taiga): laid along neck_01 -> head, in neck_01's frame
	var Bn := sk.get_bone_global_rest(ni)
	var d := (Bn.basis.inverse() * (sk.get_bone_global_rest(hi).origin - Bn.origin)).normalized()
	var x := d.cross(Vector3.FORWARD if absf(d.z) < 0.9 else Vector3.RIGHT).normalized()
	mi.transform = Transform3D(Basis(x, d, x.cross(d)), d * ((len + 0.03) * 0.5 - 0.02))

func _seat(k: String, at: Vector3, lib_path: String, clip: String):
	if not main.S.has(k + "_node"): return
	var inst: Node3D = main.S[k + "_node"]
	var sks: Array = inst.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty(): return
	var sk: Skeleton3D = sks[0]
	var rig := sk.get_parent() as Node3D
	# one clip only on this player (Godot 4.4.1 and many animations on one player: main.gd TALK_CLIPS)
	for ap in inst.find_children("*", "AnimationPlayer", true, false):
		var p := ap as AnimationPlayer
		p.stop()
		for ln in p.get_animation_library_list(): p.remove_animation_library(ln)
		if ResourceLoader.exists(lib_path):
			var src: AnimationLibrary = load(lib_path)
			var lib := AnimationLibrary.new()
			if src.has_animation(clip):
				var an: Animation = src.get_animation(clip).duplicate(); an.loop_mode = Animation.LOOP_LINEAR
				lib.add_animation("sit", an)
			p.add_animation_library("car", lib)
			if p.has_animation("car/sit"): p.play("car/sit")
			# 試作282（ユーザー「真琴、目を開いて動いているから眠っているように見えない」）: her sitting clip is a talking one; asleep
			# she holds one frame of it (the head on the rest is headrest.gd's)
			if k == "makoto" and p.has_animation("car/sit") and not "--mkroll" in OS.get_cmdline_user_args():
				p.seek(0.4, true); p.pause()
	# in the car's frame: facing forward (-z); the rig's own forward is +z (main.place_person: Basis(UP, yaw))
	if main.S.has(k + "_col"): (main.S[k + "_col"] as Node3D).position.y = -50.0
	var holder := Node3D.new(); holder.name = "seat_" + k; car.add_child(holder)
	holder.position = at + Vector3(0, -SIT_HIP, 0.04)
	holder.rotation = Vector3(0, PI, 0)
	sitters[k] = [rig, holder]
const SIT_HIP := 0.31        # the sitting clips (a chair: hips .43 over the feet) set lower: in the car the feet are on its floor (.28), the hips on the cushion (car.gd probe)
var sitters := {}

var earphone: MeshInstance3D
func _earphone():
	# one earphone (white), in her left ear: the other hangs
	var sk: Skeleton3D = (main.S.makoto_node as Node).find_children("*", "Skeleton3D", true, false)[0]
	var ba := BoneAttachment3D.new(); ba.bone_name = "head"; sk.add_child(ba)
	earphone = MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.011; sm.height = 0.02; earphone.mesh = sm
	earphone.material_override = _mat(Color(0.92, 0.92, 0.9), 0.4)
	ba.add_child(earphone)
	earphone.position = Vector3(0.075, 0.07, 0.0)

var probed := false
var probe_n := 0
var mk_shut := false
var miocam: Camera3D
func _place_people():
	# 試作282: her eyes shut, whenever the faces are made (they may come after this scene's _ready)
	if not mk_shut and main.faces.has("makoto") and not "--mkopen" in OS.get_cmdline_user_args():
		var f = main.faces.makoto
		f.tex = {"open": f.tex.closed, "closed": f.tex.closed, "talk": f.tex.closed}; f.mat.albedo_texture = f.tex.closed; f.state = "closed"
		mk_shut = true
	for k in sitters:
		var r: Node3D = sitters[k][0]; var h: Node3D = sitters[k][1]
		r.global_transform = h.global_transform
	if sitters.has("mio") and "--miocam" in OS.get_cmdline_user_args():   # check stills: her legs seen from the glovebox
		if miocam == null: miocam = Camera3D.new(); miocam.near = 0.02; miocam.fov = 70.0; add_child(miocam)
		var r: Node3D = sitters.mio[0]; var fz := r.global_basis.z.normalized()
		var off := float(_carg("miocamx", "0.0"))
		miocam.global_position = r.global_position + fz * 0.62 + Vector3.UP * 0.62 + r.global_basis.x.normalized() * off
		miocam.look_at(r.global_position + fz * 0.25 + Vector3.UP * 0.2, Vector3.UP); miocam.make_current()
	if not probed and Engine.get_process_frames() > 150 and "--carprobe" in OS.get_cmdline_user_args():
		probed = true
		for k in sitters:
			for ap in (main.S[k + "_node"] as Node).find_children("*", "AnimationPlayer", true, false):
				print("CAR probe %s ap %s playing=%s cur=%s pos=%.2f active=%s libs=%s" % [k, ap.name, ap.is_playing(), ap.current_animation, ap.current_animation_position, ap.active, ap.get_animation_library_list()])
			var sk: Skeleton3D = (main.S[k + "_node"] as Node).find_children("*", "Skeleton3D", true, false)[0]
			var inv := car.global_transform.affine_inverse()
			for b in ["pelvis", "head", "foot_l", "hand_l", "hand_r", "upperarm_r"]:
				var bi := sk.find_bone(b)
				if bi >= 0: print("CAR probe %s %s %s" % [k, b, inv * (sk.global_transform * sk.get_bone_global_pose(bi).origin)])

# ---------------------------------------------------------------- the mirror (Makoto asleep behind, in it)
func _mirror():
	var inn: Node3D = car.get_node("inside")
	var holder := Node3D.new(); holder.name = "mirror"; inn.add_child(holder)
	holder.position = MIRROR; holder.rotation = Vector3(0.05, 0.22, 0)   # turned to the driver
	var hm := _mat(Color(0.07, 0.07, 0.075), 0.65)
	_rod(holder, Vector3(-0.112, 0, -0.016), Vector3(0.112, 0, -0.016), 0.020, 0.040, hm, "mirror_back", Vector3(0, 0, 1))   # a rounded shell, the glass set in its face
	_rod(holder, Vector3(0, 0.02, -0.03), Vector3(0, 0.10, -0.045), 0.011, 0.011, hm, "mirror_stem")
	mirror_vp = SubViewport.new(); mirror_vp.size = Vector2i(384, 112); mirror_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(mirror_vp)
	mirror_cam = Camera3D.new(); mirror_cam.fov = 40.0; mirror_cam.near = 0.05; mirror_cam.far = 120.0
	mirror_vp.add_child(mirror_cam)
	mirror_mesh = MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(0.215, 0.058); mirror_mesh.mesh = q
	mirror_mesh.position = Vector3(0, 0, 0.0045); mirror_mesh.name = "mirror_glass"
	var mm := StandardMaterial3D.new(); mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.albedo_texture = mirror_vp.get_texture(); mm.uv1_scale = Vector3(-1, 1, 1); mm.uv1_offset = Vector3(1, 0, 0)
	mm.albedo_color = Color(0.82, 0.82, 0.84)
	mirror_mesh.material_override = mm; mirror_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(mirror_mesh)

func _mirror_tick():
	if mirror_cam == null or not is_inside_tree() or not mirror_mesh.is_inside_tree(): return
	var cam: Camera3D = player.get_node("Head/Camera")
	var mt := mirror_mesh.global_transform
	var n := mt.basis.z.normalized()                 # the glass faces back (+z of the quad)
	var o := mt.origin
	var e := cam.global_position
	var refl := e - 2.0 * (e - o).dot(n) * n          # the eye seen in the glass
	var fwd := (o - refl).normalized()
	mirror_cam.global_transform = Transform3D(Basis.looking_at(fwd, mt.basis.y), refl)
	mirror_cam.fov = clampf(rad_to_deg(2.0 * atan(0.06 / maxf(refl.distance_to(o), 0.1))) * 1.6, 8.0, 50.0)

# ---------------------------------------------------------------- Mio in her seat
func _seat_player():
	player.fly = true; player.move_enabled = false
	player.collision_layer = 0; player.collision_mask = 0
	player.eye_height = EYE_UP
	player.yaw = 0.0; player.pitch = deg_to_rad(-2.0)
	_follow()

var carlook := Vector2.ZERO
var carcam := Vector3.ZERO      # check stills: the camera outside the car, at this point of its frame, looking at it (--carcam=x,y,z)
func _follow():
	if carcam != Vector3.ZERO:
		var at := car.global_transform * carcam; var to := car.global_transform * (caraim if caraim != Vector3.ZERO else Vector3(0, 0.8, 0))
		player.eye_height = 0.0; player.global_transform = Transform3D(Basis.IDENTITY, at)
		var dv := (to - at).normalized(); player.yaw = atan2(-dv.x, -dv.z); player.pitch = asin(dv.y)
		return
	# turning round to the back seat she leans in over the console (her own seat's back is in the way otherwise)
	var k := smoothstep(deg_to_rad(75.0), deg_to_rad(150.0), absf(player.yaw))
	# she keeps her head level: on the steep drive the car pitches ~10 deg, and looking out of her side window
	# that pitch would roll the whole picture. A third of the car's tilt is felt, the rest her neck takes.
	var cb := car.global_transform.basis.orthonormalized()
	var fw := -cb.z; fw.y = 0.0
	var lvl := Basis.looking_at(fw.normalized(), Vector3.UP) if fw.length() > 0.01 else cb
	var hb := lvl.slerp(cb, 0.33)
	var at := car.global_transform * (SEAT_MIO + Vector3(0.30 * k, 0.03 * k, -0.04 * k - (_eyefwd() if sitters.has("mio") else 0.0)))
	player.global_transform = Transform3D(hb, at)
	player.velocity = Vector3.ZERO
	# she turns in her seat, not round: to her window and back over her shoulder, a little toward Natsuki
	if carlook != Vector2.ZERO: player.yaw = deg_to_rad(carlook.x); player.pitch = deg_to_rad(carlook.y)   # check stills: --carlook=yaw,pitch
	player.yaw = clampf(player.yaw, -2.9, 2.9)
	# 2026-12-22: past her own shoulder, round at the back seat, the headless neck stood up in the view as a pale tube (seen on the
	# stills of the back seat at -138 degrees). No one sees their own neck from there: the body is not drawn while she looks behind
	if main.S.has("mio_node"): (main.S.mio_node as Node3D).visible = absf(player.yaw) < deg_to_rad(104.0)
	player.pitch = clampf(player.pitch, -0.95, 0.55)

# ---------------------------------------------------------------- the title (the gap in the cedars)
func _title():
	title_layer = CanvasLayer.new(); title_layer.layer = 12; add_child(title_layer)
	title_rect = TextureRect.new()
	if ResourceLoader.exists("res://ui/title_logo.png"): title_rect.texture = load("res://ui/title_logo.png")
	title_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; title_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	title_rect.anchor_left = 0.5; title_rect.anchor_right = 0.5; title_rect.anchor_top = 0.5; title_rect.anchor_bottom = 0.5
	# low, over the dark of the dashboard: the house she has just seen stays in the middle of the picture
	var vs := get_viewport().get_visible_rect().size
	var h := vs.y * 0.34
	title_rect.offset_left = -h * 0.5; title_rect.offset_right = h * 0.5; title_rect.offset_top = vs.y * 0.10; title_rect.offset_bottom = vs.y * 0.10 + h
	title_rect.modulate = Color(1, 1, 1, 0); title_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--titlemode="): title_mode = a.substr(12)
	if title_mode == "old": title_mode = ""
	if title_mode != "":
		title_layer.layer = 20   # over the lines' box and the notes
		title_freeze = TextureRect.new(); title_freeze.set_anchors_preset(Control.PRESET_FULL_RECT); title_freeze.visible = false
		title_freeze.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; title_freeze.stretch_mode = TextureRect.STRETCH_SCALE
		title_freeze.mouse_filter = Control.MOUSE_FILTER_IGNORE; title_layer.add_child(title_freeze)
		title_cover = ColorRect.new(); title_cover.color = Color(0.03, 0.13, 0.13, 1); title_cover.set_anchors_preset(Control.PRESET_FULL_RECT)   # the print's own deep teal, not a screen black
		title_cover.visible = false; title_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE; title_layer.add_child(title_cover)
	if title_mode == "full" or title_mode == "stop":
		# (1) the picture cut to black and the name filling it, at once, on a hit; four seconds; cut back to the house
		var hf := vs.y * 0.86
		title_rect.self_modulate = Color(0.94, 0.91, 0.83)   # the paper
		title_rect.offset_left = -hf * 0.5; title_rect.offset_right = hf * 0.5; title_rect.offset_top = -hf * 0.5; title_rect.offset_bottom = hf * 0.5
	elif title_mode == "qt":
		# (2) the moment she sees the house held as a still, and the name slammed on it big, yellow, low on the left, over a
		# jaunty record put on loud (the credits' Mozart, 音楽の冗談): the music is the joke the night is about to make
		var hq := vs.y * 0.62
		title_rect.anchor_left = 0.0; title_rect.anchor_right = 0.0
		title_rect.offset_left = vs.x * 0.05; title_rect.offset_right = vs.x * 0.05 + hq; title_rect.offset_bottom = vs.y * 0.44; title_rect.offset_top = vs.y * 0.44 - hq   # (the anchors are the middle of the screen)
		title_rect.self_modulate = Color(1.0, 0.84, 0.12)
	title_layer.add_child(title_rect)

func _black():
	var layer := CanvasLayer.new(); layer.layer = 15; add_child(layer)
	black = ColorRect.new(); black.color = Color(0, 0, 0, 0); black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE; layer.add_child(black)

# ---------------------------------------------------------------- sounds
func _loop(name: String, db: float) -> AudioStreamPlayer:
	if loops.has(name): return loops[name]
	if "--nosound" in OS.get_cmdline_user_args(): return null
	var s := Sound.stream(name, true)
	if s == null: return null
	var p := AudioStreamPlayer.new(); p.stream = s; p.volume_db = db; add_child(p); p.play()
	loops[name] = p
	print("SOUND loop %s %.1f" % [name, db])
	return p

func _loop_to(name: String, db: float, sec: float):
	var p: AudioStreamPlayer = loops.get(name)
	if p == null: p = _loop(name, -60.0)
	if p == null: return
	var tw := create_tween(); tw.tween_property(p, "volume_db", db, sec)

func _one(name: String, db := 0.0):
	if "--nosound" in OS.get_cmdline_user_args(): return
	Sound.one(self, name, db)

# ---------------------------------------------------------------- the clock
func _process(dt: float):
	if not is_inside_tree() or not car.is_inside_tree(): return
	if card_t > 0.0:
		card_t -= main.card_dt(dt)
		card.visible = true; player.look_enabled = false
		if card_t <= 0.0: card.visible = false; player.look_enabled = true; stage = "drive"; t_stage = 0.0; _radio()
		_drive(0.0)
		return
	card.visible = false
	if stage == "card": stage = "drive"; t_stage = 0.0; _radio()
	t_now += dt; t_stage += dt
	main.story_talking = true
	if demo_car: _demo_car(dt)
	_drive(dt)
	_lines(dt)
	_inspect(dt)
	_title_tick(dt)
	_update_looks()

const STOP_TALK_M := 5.0
var pre_t := -1.0
func _drive(dt: float):
	match stage:
		"drive":
			# up the forest road: slower round the bend above the ravine (the cone, the board), then on to the drive's foot
			var want := 4.6
			if absf(d - d_slip) < 14.0: want = 3.0
			var to_stop := d_stop - d
			if to_stop < 22.0: want = minf(want, maxf(0.0, sqrt(maxf(to_stop, 0.0) * 2.0 * 0.62)))
			v = move_toward(v, want, dt * (1.2 if want > v else 1.8))
			# 2026-12-20（ユーザー試作333「車を停めながら話し始めて」）: her stop lines start as she brakes, the last few metres
			if to_stop < STOP_TALK_M and pre_t < 0.0: pre_t = 0.0
			if pre_t >= 0.0: pre_t += dt
			if to_stop < 0.05 or (to_stop < 0.6 and v < 0.12):
				v = 0.0; stage = "parked"; t_stage = maxf(pre_t, 0.0)
				_loop_to("car_drive", -60.0, 1.2); _loop_to("car_idle", -15.0, 0.8)
				print("CAR parked t=%.1f d=%.1f" % [t_now, d])
		"parked":
			v = 0.0
		"drive_on":
			var want2 := 2.4
			# 2026-11-28（ユーザー「オープニングからアヴァンの流れは残す。家には前みたいに寄ってから、に」）: "stop" drives on past
			# the gap and brakes to a stop short of the porch (d_end - CAR_STOP_SHORT), as near as the old creep came; then the house
			var stop_end := title_mode == "stop" and not ARGS_GAPSTOP
			if stop_end:
				var to_end := d_end - CAR_STOP_SHORT - d
				want2 = minf(want2, sqrt(maxf(to_end, 0.0) * 2.0 * 0.5))
			elif d > d_reveal - 7.0: want2 = lerpf(2.4, 0.55, clampf((d - (d_reveal - 7.0)) / 7.0, 0.0, 1.0))
			v = move_toward(v, want2, dt * 0.9)
			if stop_end:
				if d >= d_end - CAR_STOP_SHORT - 0.05 or (d >= d_end - CAR_STOP_SHORT - 0.6 and v < 0.12):
					v = 0.0; stage = "gap"; t_stage = 0.0
					print("CAR gap t=%.1f d=%.1f" % [t_now, d])
			elif d >= d_reveal:
				stage = "gap"; t_stage = 0.0
				print("CAR gap t=%.1f" % t_now)
		"gap":
			# the car creeps at the gap until she looks at the house (the camera is not taken: the light ahead draws her)
			v = move_toward(v, 0.0 if title_mode == "stop" else 0.45, dt * (0.9 if title_mode == "stop" else 0.6))
			if _looking_at_house() and t_stage > 0.4:
				stage = "title"; t_stage = 0.0; title_t = 0.0
				print("CAR title t=%.1f" % t_now)
				# 試作277（ユーザー「左上テキスト、タイトルバックが出る時点ではなしに」）：題名の前に、左上の証言と案内を消す
				note_lb.text = ""; dlook = {}
				var tw0 := create_tween(); tw0.tween_property(tes_box, "modulate:a", 0.0, 0.8)
				tw0.tween_callback(func(): _clear_box(tes_box); tes_box.modulate.a = 1.0)
		"title":
			v = move_toward(v, 0.0 if (d > d_end - 1.0 or title_mode == "stop") else 0.6, dt * 0.5)
			if title_mode == "stop" and t_stage > TITLE_LOOK + 4.0:   # the name has had its four seconds: a cut, straight to the chapter's card
				stage = "done"
				if demo_car: print("DEMO car done t=%.1f fails=%d" % [t_now, demo_fails])
				# 2026-12-23（ユーザー、試作349「タイトルバックから第1章の章カードが出るまでの間をなくしたい」）: the teal emptied, then
				# went black, then the house loaded, some seconds of nothing. The card itself is put up now, over everything, and stays
				# up while the house loads behind it (main.COVER goes once the house's own card draws)
				_card_now()
				# (ユーザー試作333「BGMがぱすっと切れるのが不自然」) every sound here fades out under the card
				for ap in find_children("*", "AudioStreamPlayer", true, false) + find_children("*", "AudioStreamPlayer3D", true, false):
					create_tween().tween_property(ap, "volume_db", -60.0, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
				get_tree().create_timer(0.5).timeout.connect(_to_dusk)
			elif title_mode != "stop" and t_stage > (12.5 if title_mode == "full" else 9.5):   # (full: the house held, the name, then the house again)
				stage = "out"; t_stage = 0.0
				var tw := create_tween(); tw.tween_property(black, "color:a", 1.0, 1.6)
				_loop_to("car_gravel", -60.0, 1.4); _loop_to("car_drive", -60.0, 1.4); _loop_to("car_idle", -60.0, 1.4)
		"out":
			v = move_toward(v, 0.0, dt * 0.6)
			if t_stage > 2.2:
				stage = "done"
				_one("car_door", -6.0)
				if demo_car: print("DEMO car done t=%.1f fails=%d" % [t_now, demo_fails])
				get_tree().create_timer(1.4).timeout.connect(_to_dusk)
	d = minf(d + v * dt, curve.get_baked_length())
	var tf := _at(d)
	# the body: a slow rock on the old asphalt, a lean into the bends, a nod as it slows
	var fwd := -tf.basis.z
	var turn := 0.0
	if dt > 0.0: turn = prev_fwd.signed_angle_to(fwd, Vector3.UP) / dt
	prev_fwd = fwd
	steer = lerpf(steer, clampf(turn * 2.2, -1.6, 1.6), 1.0 - exp(-dt * 1.6))
	bump_v += (randf_range(-1.0, 1.0) * v * 0.9 - bump * 30.0 - bump_v * 4.0) * dt
	bump += bump_v * dt
	var gravel := 1.6 if d > d_drive else 1.0
	var roll := clampf(-turn * v * 0.012, -0.03, 0.03) + bump * 0.35 * gravel
	var pitch := bump * 0.35 * gravel
	tf.basis = tf.basis * Basis.from_euler(Vector3(pitch * 0.02, 0.0, roll * 0.02))
	tf.origin += tf.basis.y * (bump * 0.004 * gravel)
	car.global_transform = tf
	if wheel: wheel.rotation = Vector3(WHEEL_TILT, 0, 0); wheel.rotate_object_local(Vector3(0, 0, 1), steer * (0.3 if tripo_dash else 1.0))   # (the Tripo wheel does not turn; this node carries her hands round the rim on the bends: ユーザー 11-27「ハンドルを切っているように」)
	if nat_ik: nat_ik.wheel = wheel; _nat_look_tick(dt)
	_place_people()
	_follow()
	_mirror_tick()

func _looking_at_house() -> bool:
	var cam: Camera3D = player.get_node("Head/Camera")
	var to: Vector3 = main.b2g(HOUSE_AT) - cam.global_position
	return (-cam.global_basis.z).angle_to(to) < deg_to_rad(24.0)

func _title_tick(dt: float):
	if title_t < 0.0: return
	var t0 := title_t
	title_t += dt
	var big := title_mode == "full" or title_mode == "stop"
	var shot_at := 1.2 + (TITLE_LOOK if big else 0.0)
	if t0 < shot_at and title_t >= shot_at:   # check stills: --titleshot=<png>, 1.2 s into the name
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--titleshot="): _save_shot(a.substr(12))
	if big or title_mode == "qt":
		# 2026-11-28（ユーザー「一回、建物をじっくり見せたあとに案1＋打撃音のパターンを映像で見てみたい」）: in "full" the house
		# is held for TITLE_LOOK s first (the car creeping, nothing on the screen), then the hit and the name
		var look := TITLE_LOOK if big else 0.0
		var hold := look + (4.0 if big else 5.0)
		if t0 <= look and title_t > look:
			if big:
				title_cover.visible = true
				for k in ["car_gravel", "car_drive", "car_idle"]:
					if loops.has(k): title_vol[k] = (loops[k] as AudioStreamPlayer).volume_db; (loops[k] as AudioStreamPlayer).volume_db = -80.0
				_one("title_hit", 0.0)   # 2026-12-14（2-33）: a board on its frame, not the 3:30 blow
			else:
				var img := get_viewport().get_texture().get_image()
				title_freeze.texture = ImageTexture.create_from_image(img); title_freeze.visible = true
				if not "--nosound" in OS.get_cmdline_user_args():
					title_music = Sound.one(self, "credits_joke", -2.0)
					# 2026-12-11（ユーザー、試作321 #3「車のシーン、途中で音楽の冗談が止まった。ずっと流れててOK」）: it plays on to the
					# end of the car (it was cut with the name), from the top again if it runs out
					if title_music is AudioStreamPlayer:
						var tm := title_music as AudioStreamPlayer
						tm.finished.disconnect(tm.queue_free); tm.finished.connect(tm.play)
					if is_instance_valid(radio_p): create_tween().tween_property(radio_p, "volume_db", -60.0, 0.4)   # one music at a time
			title_rect.modulate.a = 1.0
		if title_mode == "stop": return   # the name stays until the card cuts in (_drive "title")
		if t0 < hold and title_t >= hold:
			title_rect.modulate.a = 0.0; title_cover.visible = false; title_freeze.visible = false
			for k in title_vol: (loops[k] as AudioStreamPlayer).volume_db = title_vol[k]
		return
	var a := clampf(title_t / 1.6, 0.0, 1.0) * clampf((8.2 - title_t) / 1.8, 0.0, 1.0)
	title_rect.modulate.a = a

const CARD1 := [["第 一 章", 46, 40], ["ルール", 150, 90], ["あの別荘には、どうして行ったんですか？", 36, 0]]
func _card_now():
	var holder := Node.new(); holder.name = "card1"; get_tree().root.add_child(holder)
	var c: Control = main.make_card(holder, CARD1, Type.card())
	var layer: CanvasLayer = c.get_parent()
	for h in layer.get_children(): if "up" in h and "card" in h: h.free()   # (the hush would cut the music at once)
	holder.remove_child(layer); layer.owner = null; get_tree().root.add_child(layer); holder.free()
	layer.layer = 100; main.COVER = layer; main.leaving = true   # (it stays up until the house's own card draws)

func _to_dusk():
	main._save_settings(); main.SCENE = "house"; main.NEXT_PLAY = "ch1"; main.FROM_CAR = true   # a --play= on the command line must not bring the car back
	main._keep_used(); get_tree().reload_current_scene()

# ---------------------------------------------------------------- what is said (on its second, like door.gd)
func _lines(dt: float):
	if stage in ["drive", "parked", "stop"]:
		while li < LINES.size() and t_now >= float(LINES[li][0]):
			if LIF[li] == "" or has_flag(LIF[li]): _event(LINES[li])
			li += 1
	if stage == "drive" and pre_t >= 0.0:   # (braking: the first stop lines, before the car is still)
		while si < STOP_LINES.size() and STOP_LINES[si][1] != "choose" and pre_t >= float(STOP_LINES[si][0]):
			if SIF[si] == "" or has_flag(SIF[si]): _event(STOP_LINES[si])
			si += 1
	if stage == "parked":
		# 試作276 の感想（相談2「夏希は澪がよそを見ると話を止める」）: she waits for Mio's eyes between her lines, and for her answer
		var cam: Camera3D = player.get_node("Head/Camera")
		var nat_head: Vector3 = car.global_transform * (SEAT_NAT + Vector3(0, 0.78, -0.05 - NAT_FWD))
		var eyes := rad_to_deg((-cam.global_basis.z).angle_to(nat_head - cam.global_position)) < 50.0
		var between: bool = not (cur.has("text") and typed < String(cur.text).length())
		if choice_wait:
			t_stage -= dt
			if demo_car:
				choice_t += dt
				if choice_t > 2.0: choice_idx = 0; _show_choice(); _car_choose()
		elif between and not eyes:
			t_stage -= dt
			if not nat_paused: nat_paused = true; print("CAR natsuki waits t=%.1f" % t_now)
		else: nat_paused = false
		while not choice_wait and si < STOP_LINES.size() and t_stage >= float(STOP_LINES[si][0]):
			if SIF[si] == "" or has_flag(SIF[si]): _event(STOP_LINES[si])
			si += 1
	if cur.has("text") and typed < String(cur.text).length() and is_instance_valid(cur_lb):
		typed = minf(float(String(cur.text).length()), typed + dt * 15.0)
		_type(cur_lb, String(cur.text), int(typed))
	main.talk_now = _speaking(dt)   # 試作282 (story.gd _speaking)
	# a line goes when the next comes; the last fades out
	if cur.has("text") and typed >= String(cur.text).length():
		read_t += dt
		if read_t > 6.0 + String(cur.text).length() * 0.05:
			var tw := create_tween(); tw.tween_property(lines_box, "modulate:a", 0.0, 1.2)
			tw.tween_callback(func(): _clear_box(lines_box); lines_box.modulate.a = 1.0)
			cur = {}
	if dlook.has("lb") and not is_instance_valid(dlook.lb): dlook = {}
	if dlook.has("lb") and dlook.typed < String(dlook.text).length():
		dlook.typed = minf(float(String(dlook.text).length()), dlook.typed + dt * 20.0)
		_type(dlook.lb, String(dlook.text), int(dlook.typed))

func _event(e: Array):
	if e.size() == 2 and _flag_do(String(e[1])): return
	if demo_car: print("SAY %.1f " % float(e[0]), "：".join(e.slice(1, 3)) if e.size() > 2 else "＞" + String(e[1]))
	match e[1]:
		"note":
			_line_row("", e[2], 22, "note"); cur = {}
			if String(e[2]).contains("ラジオ"): _radio()
		"choose":
			cur = {"choose": e[2], "then": e[3]}
			choice_lbs = []; choice_idx = 0; choice_wait = true; choice_t = 0.0
			lines_box.modulate.a = 1.0
			for i in range(e[2].size()):
				var rc = _line_row("", e[2][i], SAY_SIZE, "choose")
				choice_lbs.append(rc[1])
			for lb in choice_lbs: ((lb as Control).get_parent() as Control).modulate.a = 1.0
			_show_choice(); _choice_place()
		"drive_on":
			stage = "drive_on"; t_stage = 0.0
			_blinker(5)
			_loop_to("car_idle", -60.0, 2.0); _loop_to("car_drive", -17.0, 1.5); _loop_to("car_gravel", -16.0, 2.0)
			print("CAR drive_on t=%.1f" % t_now)
		_:
			if e.size() < 3: print("CAR do (none) ", e[1]); return   # a ＞ this scene does not know
			var who: String = e[1]
			cur = {"who": who, "text": _wrap_row(Tw(e[2])), "who_key": WHO_KEY.get(who, "")}
			typed = 0.0; read_t = 0.0
			lines_box.modulate.a = 1.0
			var r = _line_row(who, "", SAY_SIZE, "say")
			cur_lb = r[1]
			if who == "夏希": _nat_glance()

var choice_wait := false
var choice_t := 0.0
var nat_paused := false
func _car_choose():
	if not choice_wait: return
	choice_wait = false; cur["chosen"] = true
	for i in range(choice_lbs.size()):   # 試作281: an everyday answer leaves no struck rows (story.gd _choose)
		if i == choice_idx: continue
		var row := (choice_lbs[i] as Control).get_parent() as Control
		if row == null: continue
		var tw := create_tween(); tw.tween_property(row, "modulate:a", 0.0, 0.25)
		tw.tween_callback(func(): if is_instance_valid(row) and row.get_parent(): row.get_parent().remove_child(row); row.queue_free())
	if demo_car: print("SAY 選ぶ ", cur.choose[choice_idx])
	_note_pick()
	# what follows the answer goes into the stop's lines here, 4 s apart; the rest of her talk after it
	var then: Array = (cur.then[choice_idx] as Array).duplicate()
	# 試作313 #32: the picked row goes too; her words are her one ordinary line (story.gd _choose)
	var prow := (choice_lbs[choice_idx] as Control).get_parent() as Control if choice_idx < choice_lbs.size() else null
	if prow:
		var tw2 := create_tween(); tw2.tween_property(prow, "modulate:a", 0.0, 0.2)
		tw2.tween_callback(func(): if is_instance_valid(prow) and prow.get_parent(): prow.get_parent().remove_child(prow); prow.queue_free())
	if (then.is_empty() or String((then[0] as Dictionary).get("who", "")) != "澪") and _spoken_pick(String(cur.choose[choice_idx])): then.push_front({"who": "澪", "text": String(cur.choose[choice_idx]).strip_edges()})
	var at := t_stage + 0.3
	var add := []; var adf := []
	for e in then:
		if e.has("text"): add.append([at, e.who, e.text, ""]); adf.append(String(e.get("if", ""))); at += 4.0
		elif e.has("do"): add.append([at, e.do]); adf.append("")
	var shift := maxf(0.0, at + 1.5 - float(STOP_LINES[si][0])) if si < STOP_LINES.size() else 0.0   # (the next of her lines waits till the answer's talk is over)
	for k in range(si, STOP_LINES.size()): STOP_LINES[k][0] = float(STOP_LINES[k][0]) + shift
	for k in range(add.size() - 1, -1, -1): STOP_LINES.insert(si, add[k]); SIF.insert(si, adf[k])
	cur = {}

# 試作315 #3（ユーザー「冒頭、ラジオから流れている音、曲の途中から流すようにして、映像開始からちゃんと流れておいてほしい」）:
# it began at the note at 2 s, from the piece's first bar. Now it is on as the picture comes, from the middle of the piece
const RADIO_FROM := 47.0
func _radio():
	if car_radio_on: return
	car_radio_on = true
	if "--nosound" in OS.get_cmdline_user_args(): return
	var s := Sound.stream("car_radio")
	if s == null: return
	# 2026-12-11（ユーザー、試作321 #3「車のシーン、途中で音楽の冗談が止まった。ずっと流れててOK」）: the record ran out (133 s
	# from where it starts) before the car was done; it goes round again from the same place
	if s is AudioStreamOggVorbis: s = (s as AudioStreamOggVorbis).duplicate(); (s as AudioStreamOggVorbis).loop = true; (s as AudioStreamOggVorbis).loop_offset = RADIO_FROM
	var p := AudioStreamPlayer.new(); p.stream = s; p.volume_db = -30.0; add_child(p); p.play(RADIO_FROM); radio_p = p
	create_tween().tween_property(p, "volume_db", -12.0, 0.6)
	print("SOUND one car_radio from %.1f" % RADIO_FROM)

func _blinker(n: int):
	for i in n * 2:
		get_tree().create_timer(0.2 + i * 0.4).timeout.connect(func(): _one("car_blinker", -14.0))

# Natsuki keeps her eyes on the road; at the hard lines she looks at Mio once, and back
var glance_t := 0.0
var glance_at := ""
func _nat_glance():
	var tx := String(cur.get("text", ""))
	if tx.contains("撮ってきた"): glance_at = "tape"; glance_t = 3.2
	elif tx.contains("澪"): glance_at = "mio"; glance_t = 3.6
	# 2026-11-27（ユーザー「話してる感じもまだ出てないな」）: at the start of each of her lines she looked at Mio a moment.
	# 2026-11-28（ユーザー試作298 #5「こちらを向いて話しかけられるのを繰り返すと違和感。シートに背中を付けているように」）: only when
	# she calls Mio by name, and at the tape; the other lines she says to the road (the nod and a tenth of a turn)
	elif glance_t <= 0.0 and "--natglance" in OS.get_cmdline_user_args(): glance_at = "mio"; glance_t = 1.3

var mirror_next := 6.0
var mirror_on := 0.0
var park_t := 0.0
func _nat_look_tick(dt: float):
	if nat_ik == null: return
	glance_t -= dt
	# 2026-11-27（ユーザー「横から夏希を見ているとき、喋っているように見せたい」）: while she talks her head goes a little to
	# Mio (a fifth of the way) and nods with the words (ReachIK talk_w)
	var talking: bool = main.talk_now == "natsuki"
	var want := 1.0 if glance_t > 0.0 else (0.1 if talking else 0.0)
	# 2026-12-22（中断した直しの見直し「車を停めて話す所では、手をハンドルから離し、体ごと澪へ向ける」）: stopped, she turns to Mio from the
	# waist, once, and stays turned: the near hand down on her thigh, the other left at the bottom of the wheel. While the car
	# moves it is as before (298 #5: her back against the seat, the road). --noparkturn: before
	var parked: bool = stage == "parked" and not "--noparkturn" in OS.get_cmdline_user_args()
	nat_ik.park_w = move_toward(nat_ik.park_w, 1.0 if parked else 0.0, dt / (1.5 if parked else 0.9))
	if parked:
		park_t += dt
		if glance_t <= 0.0: glance_at = "mio"
		# her eyes on Mio while she speaks and while she waits for an answer; in a pause they drop away a moment
		want = maxf(want, 0.95 if talking or choice_wait or fmod(park_t, 7.0) < 5.2 else 0.35)
	nat_ik.point_w = move_toward(nat_ik.point_w, 1.0 if (glance_at == "tape" and glance_t > 0.0) else 0.0, dt * 2.2)
	nat_ik.point_at = tape_node.global_position if tape_node else Vector3.ZERO
	if talking and glance_t <= 0.0: glance_at = "mio"
	nat_ik.look_w = move_toward(nat_ik.look_w, want, dt * 1.4)
	nat_ik.talk_w = move_toward(nat_ik.talk_w, 1.0 if talking else 0.0, dt * 3.0)
	var cam: Camera3D = player.get_node("Head/Camera")
	if glance_at == "tape": nat_ik.look_alt = tape_node.global_position
	else: nat_ik.look_alt = cam.global_position
	# the road: 12 m ahead, a little up from the dash
	nat_ik.look_road = car.global_transform * Vector3(0.37, 1.2, -12.0)
	# 試作339（ユーザー 2026-12-21「人間らしい動き」; 洗い出し 第1章 車「話す間も首と目がほとんど動かない」）: a driver's eyes
	# leave the road now and then for the mirror. Every 9-15 s, when she is not talking or looking at Mio, she looks at the
	# rear-view mirror for about a second (not at Mio: 試作298 #5). --nomirrorlook: the road only
	if "--nomirrorlook" in OS.get_cmdline_user_args(): return
	mirror_next -= dt
	if mirror_next <= 0.0 and not talking and glance_t <= 0.0:
		mirror_next = randf_range(9.0, 15.0); mirror_on = 1.0
	if mirror_on > 0.0:
		mirror_on -= dt
		var mp: Vector3 = car.get_node("inside/mirror").global_position if car.has_node("inside/mirror") else car.global_transform * MIRROR
		var k := clampf(minf(1.0 - mirror_on, mirror_on) * 4.0, 0.0, 1.0)   # eased in and out over a quarter second
		nat_ik.look_road = nat_ik.look_road.lerp(mp, k)

# ---------------------------------------------------------------- what she can look at (E)
const ITEMS := {"tape": ["テープ", "一.車.テープ", 9.0], "phone": ["スマホ", "一.車.スマホ", 9.0], "makoto": ["真琴", "一.車.真琴", 14.0], "window": ["窓の外", "一.車.窓", 30.0]}
func _item_at(k: String) -> Vector3:
	match k:
		"tape": return tape_node.global_position
		"phone": return car.global_transform * PHONE_AT
		"makoto": return car.global_transform * (SEAT_MK + Vector3(0.0, 0.72, 0.02))
		"window": return car.global_transform * Vector3(-2.5, 1.15, -0.1)
	return Vector3.ZERO

func _inspect(_dt: float):
	focus_k = ""
	if stage in ["title", "out", "done"]: note_lb.text = ""; return
	if stage in ["title", "out", "done", "card"]: note_lb.text = ""; return
	var cam: Camera3D = player.get_node("Head/Camera")
	var fwd := -cam.global_basis.z
	var best := 999.0
	for k in ITEMS:
		var to := _item_at(k) - cam.global_position
		var ang := rad_to_deg(fwd.angle_to(to))
		if ang < float(ITEMS[k][2]) and ang < best: best = ang; focus_k = k
	note_lb.text = ("［%s］" % T(String(ITEMS[focus_k][0]))) if focus_k != "" and not looked_at.has(focus_k) else ""
	# 2027-01-01（ユーザー「すべて直しましょう」）: she waits for Mio's eyes, and the car at the gap for them on the house, and nothing told it
	# (80 s and 40 s of nothing happening). The waiting stays; after some seconds of it the foot of the picture says who waits
	wait_nat = wait_nat + _dt if stage == "parked" and nat_paused and not choice_wait else 0.0
	var g: Array = B("一.車.案内") if not "--nocarhint" in OS.get_cmdline_user_args() else []
	if g.size() > 1 and wait_nat > 4.0: note_lb.text = T(String(g[0].note))
	elif g.size() > 1 and stage == "gap" and t_stage > 6.0: note_lb.text = T(String(g[1].note))
var wait_nat := 0.0

func _look(k: String):
	if looked_at.has(k): return
	looked_at[k] = true
	var es: Array = B(String(ITEMS[k][1]))
	var text := ""
	for e in es:
		if e.has("do"): _flag_do(String(e.do))
		elif e.has("text") and text == "": text = String(e.text)
	if text == "": return
	if demo_car: print("SAY 澪＊：", text)
	text = _wrap_row(Tw(text))
	var r = _line_row("澪", "", SAY_SIZE, "testimony")
	dlook = {"lb": r[1], "text": text, "typed": 0.0}
	print("STORY car look %s t=%.1f" % [k, t_now])

func _unhandled_input(e):
	if card_t > 0.0 or stage in ["title", "out", "done"]: return
	var press: bool = (e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_E) or (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED)
	if choice_wait:
		if e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_W, KEY_UP]: _move_choice(-1); return
		if e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_S, KEY_DOWN]: _move_choice(1); return
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_UP: _move_choice(-1); return
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_DOWN: _move_choice(1); return
		if press: _car_choose(); return
	if press and focus_k != "": _look(focus_k)

# ---------------------------------------------------------------- check stills and the unattended run
func _jump(t: float):
	card_t = 0.0; card.visible = false; stage = "drive"; _radio()
	var step := 1.0 / 24.0
	while t_now < t and stage == "drive":
		t_now += step; t_stage += step; _drive(step)
		while li < LINES.size() and t_now >= float(LINES[li][0]):
			if LIF[li] == "" or has_flag(LIF[li]): _event(LINES[li])
			li += 1

func _jump_stop():
	_jump(999.0)

func _jump_gap():
	_jump(999.0)
	var back := 0.5
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--cargapback="): back = float(a.substr(13))   # check movies: from this many metres before the gap
	stage = "drive_on"; t_stage = 0.0; d = d_reveal - back; v = 0.6 if back < 1.0 else 1.2
	li = LINES.size(); si = STOP_LINES.size(); cur = {}; _clear_box(lines_box)
	_drive(0.0)

# the playthrough: she looks at the four things, then ahead at the gap
var aim_k := ""
func _demo_car(dt: float):
	aim_k = ""
	var cam: Camera3D = player.get_node("Head/Camera")
	var aim := Vector3.ZERO
	if stage in ["gap", "drive_on", "title"]: aim = main.b2g(HOUSE_AT)
	elif not demo_looks.is_empty() and t_now >= float(demo_looks[0][0]):
		var k: String = demo_looks[0][1]
		aim = _item_at(k); aim_k = k
		if focus_k == k: _look(k); demo_looks.pop_front()
		elif t_now > float(demo_looks[0][0]) + 10.0: demo_fails += 1; print("DEMO FAIL car: cannot look at ", k, " yaw=%.2f pitch=%.2f off=%.1fdeg" % [player.yaw, player.pitch, rad_to_deg((-cam.global_basis.z).angle_to(aim - cam.global_position))]); demo_looks.pop_front()
	for a in demo_aims:
		if aim == Vector3.ZERO and t_now >= float(a[0]) and t_now < float(a[1]) and stage == "parked":
			aim = (car.global_transform * (SEAT_NAT + Vector3(0, 0.78, -0.05 - NAT_FWD))) if a[2] == "natsuki" else mirror_mesh.global_position
	if aim == Vector3.ZERO and stage == "parked": aim = car.global_transform * (SEAT_NAT + Vector3(0, 0.78, -0.05 - NAT_FWD))   # (she waits for Mio's eyes)
	if aim == Vector3.ZERO: return
	# turn her head (yaw/pitch are the head's, in the car's frame)
	var to_l: Vector3 = (player.global_basis.inverse() * (aim - cam.global_position)).normalized()   # her head is levelled (_follow), not the car's frame
	var k2 := 1.0 - exp(-dt * 3.0)
	var want := atan2(-to_l.x, -to_l.z)
	# right behind her the aim's side flips as she leans in; Makoto is over her left shoulder, so she turns that way
	if absf(want) > 2.3 and aim_k == "makoto": want = absf(want)
	player.yaw = lerpf(player.yaw, want, k2)   # (not the short way round: she turns back the way she came, inside the seat)
	player.pitch = lerpf(player.pitch, asin(clampf(to_l.y, -1.0, 1.0)), k2)

# ---------------------------------------------------------------- Natsuki's hands on the wheel
# Two bones each arm (upper, fore): the hand goes to its place on the ring (ten and two), the elbow down and out.
class ReachIK extends SkeletonModifier3D:
	const WHEEL_R := 0.185
	const PARK_TURN := 15.0
	var wheel: Node3D
	var arms := []      # [upper, lower, hand, side]
	# her eyes: on the road ahead; a glance (look_w) at Mio or at the tape
	var look_road := Vector3.ZERO
	var look_alt := Vector3.ZERO
	var look_w := 0.0
	var neck := -1
	var head := -1
	var spines: Array[int] = []
	var spine_share: Array[float] = []
	var face_v := Vector3.ZERO    # the face's forward in the head bone's frame
	# 2026-11-27: back against the seat (spine_01 leans back), the arms turned out (the elbows down), the hands round the rim
	# with the thumbs inside it, the head nodding while she talks
	var lean := deg_to_rad(14.0)   # 2026-11-28（ユーザー試作298 #5「シートに背中を付けているように」）: 8° still sat her off the back
	var arm_out := deg_to_rad(-20.0)   # (this sign: the elbows down to her sides, not out; the other dropped the near one too far)
	var grip := 1.0
	var talk_w := 0.0
	var off_back := 0.0   # the wrist back from the rim along the forearm, and out from the wheel's middle (m)
	var off_out := 0.0
	var off_z := 0.02     # toward her (the wheel's +z)
	var palm_in := 0.5    # the palm's turn to the wheel's middle (0: straight at the dash)
	var hand_deg := 68.0  # where on the ring (0: the top). 11-27（ユーザー「掴む位置がちょっと変」）: on the outside of the rim; 15時43分（「両腕とももう少し内側に」）80° → 68°, the elbows in (arm_out -20°) (58° and the ring as WHEEL_R put the hands inside the Tripo rim)
	var rim_k := 1.06     # the Tripo ring against WHEEL_R (measured on the stills, 11-27)
	var curl := [0.4, 0.44, 0.28]   # (11-27: more closed read as claws hooked on the rim's inside; the wrist on the rim, the fingers laid round it)
	var talk_t := 0.0
	# 2026-11-28（ユーザー試作298 #6「テープを『それ撮ってきた』と示すとき、指で指すとかのモーション」）: her left hand (Mio's side)
	# leaves the wheel and points at the tape on the dash: point_w 0..1, point_at in the world
	var point_w := 0.0
	var park_w := 0.0     # 0..1: stopped, turned to Mio (_nat_look_tick)
	var point_at := Vector3.ZERO
	var spine0 := -1
	var clav_k := 0.3 if "--clav" in OS.get_cmdline_user_args() else 0.0   # the collarbone's share of the reach (#7, tried: the dark mark under her arm is in the sweater's texture, not the bend. Off)
	var fingers := {}   # side -> [[bone, ...] per finger]; the thumb last
	func setup():
		for u in OS.get_cmdline_user_args():
			if u.begins_with("--parklab="): for c in u.substr(10).split("/"): lab.append(Array(c.split(",")).map(func(v): return float(v)))
		var sk := get_skeleton()
		neck = sk.find_bone("neck_01"); head = sk.find_bone("head"); var sh: Array = NAT_CHEST_SHARE
		for u in OS.get_cmdline_user_args(): if u.begins_with("--natsp="): sh = Array(u.substr(8).split(",")).map(func(v): return float(v))
		for k in 2:
			var bi := sk.find_bone(["spine_02", "spine_03"][k])
			if bi >= 0: spines.append(bi); spine_share.append(float(sh[k]))
		if head >= 0:
			face_v = (sk.get_bone_global_rest(head).basis.inverse() * Vector3(0, 0, 1)).normalized()
		spine0 = sk.find_bone("spine_01")
		for u in OS.get_cmdline_user_args():   # check stills: --natpose=lean,armout,grip (degrees, degrees, 0..1)
			if u.begins_with("--natpose="):
				var v := u.substr(10).split(","); lean = deg_to_rad(float(v[0])); arm_out = deg_to_rad(float(v[1])); grip = float(v[2])
				if v.size() >= 5: off_back = float(v[3]); off_out = float(v[4])
				if v.size() >= 6: curl = [float(v[5]), float(v[5]) * 1.1, float(v[5]) * 0.7]
				if v.size() >= 8: off_z = float(v[6]); palm_in = float(v[7])
				if v.size() >= 10: hand_deg = float(v[8]); rim_k = float(v[9])
		for s in ["l", "r"]:
			var fl := []
			for f in ["index", "middle", "ring", "pinky", "thumb"]:
				var ch := []
				for j in 3:
					var bi := sk.find_bone("%s_0%d_%s" % [f, j + 1, s])
					if bi >= 0: ch.append(bi)
				fl.append(ch)
			fingers[-1.0 if s == "l" else 1.0] = fl
		print("CAR natsuki fingers ", fingers)
		for s in ["l", "r"]:
			var a := sk.find_bone("upperarm_" + s); var b := sk.find_bone("lowerarm_" + s); var c := sk.find_bone("hand_" + s)
			if a >= 0 and b >= 0 and c >= 0: arms.append([a, b, c, -1.0 if s == "l" else 1.0, sk.find_bone("clavicle_" + s)])
	# 2026-12-23（ユーザー、試作349「左腕の肘が身体にめり込んでいるように見える」、夕方の車）: turned to Mio, her near elbow stood out straight at
	# the eye, before her waist: end-on, it read as a stump gone into her. It is back beside her now, and the forearm lies along her thigh
	# 2026-12-25（ユーザー、試作360 #1「腕が身体（服）にめり込んでる」）: 10 cm before the hip joint and inward, the hand drew the forearm through her
	# belly. Out on the thigh, the elbow at her side, clear of the sweater
	var lap_at := Vector3(-0.03, 0.11, -0.22)
	var lap_pole := Vector3(-0.7, -0.5, 0.3)
	var lab: Array = []
	var lab_t := 0.0
	func _process_modification():
		var sk := get_skeleton()
		if sk == null or wheel == null or not is_instance_valid(wheel): return
		if not lab.is_empty():   # check only: --parklab=hx,hy,hz,px,py,pz/…, two seconds each
			if park_w >= 1.0: lab_t += get_process_delta_time()
			var c: Array = lab[mini(int(lab_t / 2.0), lab.size() - 1)]; lap_at = Vector3(c[0], c[1], c[2]); lap_pole = Vector3(c[3], c[4], c[5])
		var inv := sk.global_transform.affine_inverse()
		var car_basis: Basis = wheel.get_parent().global_basis
		var ax_r: Vector3 = (inv.basis * car_basis.x).normalized()    # the car's right, in the skeleton's frame
		if spine0 >= 0 and lean != 0.0:   # back against the seat: her upper body turned back about her hips
			var g0 := sk.get_bone_global_pose(spine0)
			sk.set_bone_global_pose(spine0, Transform3D(Basis(ax_r, lean) * g0.basis, g0.origin))
		var pe := park_w * park_w * (3.0 - 2.0 * park_w)
		if spine0 >= 0 and pe > 0.0:   # her upper body to the passenger seat, off the back rest a little
			var g1 := sk.get_bone_global_pose(spine0)
			var up_s: Vector3 = (inv.basis * car_basis.y).normalized()
			sk.set_bone_global_pose(spine0, Transform3D(Basis(up_s, deg_to_rad(PARK_TURN) * pe) * Basis(ax_r, deg_to_rad(-6.0) * pe) * g1.basis, g1.origin))
		# a quarter of the turn in her chest first (before the hands are put on the wheel), so the neck does not twist alone
		if head >= 0 and look_road != Vector3.ZERO:
			for k in spines.size():   # each takes its share of what is still left, low to high
				var gs := sk.get_bone_global_pose(spines[k])
				var q0 := _look_q(sk, inv)
				sk.set_bone_global_pose(spines[k], Transform3D(Basis(Quaternion.IDENTITY.slerp(q0, spine_share[k])) * gs.basis, gs.origin))
		for arm in arms:
			var side: float = arm[3]
			# the rig's left is the car's... the hands at ten (left) and two (right) of the ring, a little in front of it
			var ang := deg_to_rad(lerpf(hand_deg, 128.0, pe) if side > 0.0 else hand_deg) * side
			var rim_w: Vector3 = wheel.global_transform * Vector3(sin(ang) * WHEEL_R * rim_k, cos(ang) * WHEEL_R * 0.92 * rim_k, 0.0)
			var ctr_w: Vector3 = wheel.global_transform * Vector3.ZERO
			# 2026-11-28（ユーザー試作298 #7「服の脇の部分の変なの」）: the upper arm alone lifted to the wheel pulled the sweater's
			# armpit into a hard fold. The collarbone takes a share of the reach first (forward and a little up), as a shoulder does
			if clav_k > 0.0 and arm.size() > 4 and int(arm[4]) >= 0:
				var cb: int = arm[4]
				var gc := sk.get_bone_global_pose(cb)
				var sh0: Vector3 = sk.get_bone_global_pose(arm[0]).origin
				var want: Vector3 = inv * (wheel.global_transform * Vector3(sin(deg_to_rad(hand_deg) * side) * WHEEL_R, 0.0, 0.0))
				want.y = sh0.y   # forward only: lifted, the shoulder read as a shrug
				var q := Quaternion((sh0 - gc.origin).normalized(), (want - gc.origin).normalized())
				var cang := minf(q.get_angle() * clav_k, deg_to_rad(16.0))
				if q.get_angle() > 0.001: sk.set_bone_global_pose(cb, Transform3D(Basis(Quaternion(q.get_axis().normalized(), cang)) * gc.basis, gc.origin))
			# the palm on the rim from outside it (the wrist back from the rim along the forearm, out from the wheel's middle)
			var sh_w: Vector3 = sk.global_transform * sk.get_bone_global_pose(arm[0]).origin
			var out_w: Vector3 = (rim_w - ctr_w).normalized()
			var tgt_w: Vector3 = rim_w + (sh_w - rim_w).normalized() * (off_back * grip) + out_w * (off_out * grip) + wheel.global_basis.z * (off_z * grip + 0.02 * (1.0 - grip))
			var pole_w: Vector3 = tgt_w + car_basis * Vector3(side * 0.30, -0.45, 0.25)
			# the arm turned out: the pole (the elbow's side) swung down about the shoulder-to-hand line
			var axis_w := (tgt_w - sh_w).normalized()
			pole_w = tgt_w + Basis(axis_w, -side * arm_out) * (pole_w - tgt_w)
			if pe > 0.0:
				var hip_w: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("thigh_" + ("l" if side < 0.0 else "r"))).origin
				if side < 0.0:   # the near hand on her thigh
					var lap: Vector3 = hip_w + car_basis * lap_at
					tgt_w = tgt_w.lerp(lap, pe) + car_basis * Vector3(0.0, 0.10 * sin(pe * PI), 0.0)
					pole_w = pole_w.lerp(sh_w + car_basis * lap_pole, pe)
					if not lab.is_empty(): tgt_w = lap; pole_w = sh_w + car_basis * lap_pole
			var pw := point_w if side < 0.0 and point_at != Vector3.ZERO else 0.0
			if pw > 0.0:
				var e := pw * pw * (3.0 - 2.0 * pw)
				var pt_w: Vector3 = sh_w + (point_at - sh_w).normalized() * 0.46 - Vector3.UP * 0.05 + car_basis.z * 0.03   # (clear of the phone on its vent)
				tgt_w = tgt_w.lerp(pt_w, e)
				pole_w = pole_w.lerp(pt_w + car_basis * Vector3(0.05, -0.5, 0.15), e)
			_two_bone(sk, arm[0], arm[1], arm[2], inv * tgt_w, inv * pole_w)
			if side < 0.0 and open_h: open_h.visible = pw > 0.5
			if pw > 0.5:
				_point(sk, arm, inv * point_at, (pw - 0.5) * 2.0)
				if open_h: _open_hand(sk, arm)
			elif grip > 0.0 and not (side < 0.0 and pe > 0.35): _grip(sk, arm, inv * rim_w, inv * ctr_w, (inv.basis * (-out_w * palm_in - wheel.global_basis.z)).normalized())
		if head >= 0 and look_road != Vector3.ZERO:
			var q := _look_q(sk, inv)
			if neck >= 0:
				var gn := sk.get_bone_global_pose(neck)
				sk.set_bone_global_pose(neck, Transform3D(Basis(Quaternion.IDENTITY.slerp(q, NAT_NECK_SHARE)) * gn.basis, gn.origin))
				q = _look_q(sk, inv)
			var gh := sk.get_bone_global_pose(head)
			var nod := Quaternion.IDENTITY
			if talk_w > 0.0:
				talk_t += get_process_delta_time() if is_inside_tree() else 0.016
				var a := (0.6 * sin(talk_t * 5.1) + 0.4 * sin(talk_t * 8.3 + 1.3)) * 0.06 * talk_w   # (試作304 #6: 0.09 pulled the neck)
				var b := sin(talk_t * 2.3) * 0.05 * talk_w
				nod = Quaternion(ax_r, a) * Quaternion(Vector3.UP, b)
			sk.set_bone_global_pose(head, Transform3D(Basis(nod * q) * gh.basis, gh.origin))
	func _look_q(sk: Skeleton3D, inv: Transform3D) -> Quaternion:
			var e := look_w * look_w * (3.0 - 2.0 * look_w)
			var tgt: Vector3 = look_road.lerp(look_alt, e) if look_alt != Vector3.ZERO else look_road
			var gh := sk.get_bone_global_pose(head)
			var f := (gh.basis * face_v).normalized()
			var to := (inv * tgt - gh.origin).normalized()
			var q := Quaternion(f, to)
			var ang := q.get_angle()
			if ang > 1.3: q = Quaternion(q.get_axis().normalized(), 1.3)
			return q
	# the hand on the rim: the palm turned to it, the four fingers closed round it, the thumb laid along its inside
	func _grip(sk: Skeleton3D, arm: Array, rim: Vector3, ctr: Vector3, palm_want: Vector3):
		var fl: Array = fingers.get(arm[3], [])
		if fl.size() < 5 or fl[1].is_empty() or fl[3].is_empty(): return
		var hb: int = arm[2]
		var gh := sk.get_bone_global_pose(hb)
		var k0 := sk.get_bone_global_pose(fl[0][0]).origin; var k3 := sk.get_bone_global_pose(fl[3][0]).origin
		var across := (k3 - k0).normalized()
		var fdir := (sk.get_bone_global_pose(fl[1][0]).origin - gh.origin).normalized()
		# the palm's side is the one the curl closes to; turn the hand about the forearm so it faces the rim
		var palm: Vector3 = fdir.cross(across).normalized() * float(arm[3])   # (the left hand is the mirror of the right)
		var to_rim := palm_want - fdir * palm_want.dot(fdir)
		if to_rim.length() > 0.001:
			var tw := Quaternion(palm, to_rim.normalized())
			var tw_ang := clampf(tw.get_angle(), 0.0, 1.2) * grip
			if tw.get_angle() > 0.001: sk.set_bone_global_pose(hb, Transform3D(Basis(Quaternion(tw.get_axis().normalized(), tw_ang)) * gh.basis, gh.origin))
		gh = sk.get_bone_global_pose(hb)
		k0 = sk.get_bone_global_pose(fl[0][0]).origin; k3 = sk.get_bone_global_pose(fl[3][0]).origin
		across = (k3 - k0).normalized()
		fdir = (sk.get_bone_global_pose(fl[1][0]).origin - gh.origin).normalized()
		palm = fdir.cross(across).normalized() * float(arm[3])
		# the sign that closes the fingers toward the palm
		var sgn := 1.0 if across.cross(fdir).dot(palm) > 0.0 else -1.0
		for fi in 4:
			for j in fl[fi].size():
				var bi: int = fl[fi][j]
				var g := sk.get_bone_global_pose(bi)
				sk.set_bone_global_pose(bi, Transform3D(Basis(across, sgn * curl[j] * grip) * g.basis, g.origin))
		# the thumb: to the wheel's middle side of the rim, along it
		var th: Array = fl[4]
		if th.size() >= 2:
			var g := sk.get_bone_global_pose(th[0])
			var tip := sk.get_bone_global_pose(th[th.size() - 1]).origin
			var want := (ctr - rim).normalized() * 0.03 + (rim - g.origin)
			var q := Quaternion((tip - g.origin).normalized(), want.normalized())
			var qa := clampf(q.get_angle(), 0.0, 0.9) * grip
			if q.get_angle() > 0.001: sk.set_bone_global_pose(th[0], Transform3D(Basis(Quaternion(q.get_axis().normalized(), qa)) * g.basis, g.origin))
	# 2026-12-29（ユーザー、版381「夏希がテープを示す、手の形がへん。掌を上にして示す形にしよう」）: it was a pointing finger, the other three
	# shut, and read as a lump. The open hand, its palm up, held out to the thing; the fingers a little bent, more toward the little
	# one, the thumb off to the side. The forearm turns over with it (a wrist alone cannot)
	func _point(sk: Skeleton3D, arm: Array, at: Vector3, k: float):
		var fl: Array = fingers.get(arm[3], [])
		if fl.size() < 5 or fl[1].is_empty() or fl[3].is_empty(): return
		var hb: int = arm[2]; var eb: int = arm[1]
		var up: Vector3 = (sk.global_transform.affine_inverse().basis * (Vector3.UP + (wheel.get_parent() as Node3D).global_basis.z * 0.35)).normalized()   # (tipped to whoever it is shown to)
		var gh := sk.get_bone_global_pose(hb)
		var fdir := (sk.get_bone_global_pose(fl[1][0]).origin - gh.origin).normalized()
		var q := Quaternion(fdir, (at - gh.origin).normalized()); var qa := clampf(q.get_angle(), 0.0, 0.7) * k
		if q.get_angle() > 0.001: sk.set_bone_global_pose(hb, Transform3D(Basis(Quaternion(q.get_axis().normalized(), qa)) * gh.basis, gh.origin))
		for pass_i in 2:   # first the forearm about its own line, then what is left in the wrist
			gh = sk.get_bone_global_pose(hb); var ge := sk.get_bone_global_pose(eb)
			var ax := (gh.origin - ge.origin).normalized() if pass_i == 0 else (sk.get_bone_global_pose(fl[1][0]).origin - gh.origin).normalized()
			var fd := (sk.get_bone_global_pose(fl[1][0]).origin - gh.origin).normalized()
			var ac := (sk.get_bone_global_pose(fl[3][0]).origin - sk.get_bone_global_pose(fl[0][0]).origin).normalized()
			var pm: Vector3 = fd.cross(ac).normalized() * float(arm[3])
			var a0 := (pm - ax * pm.dot(ax)); var a1 := (up - ax * up.dot(ax))
			if a0.length() < 0.05 or a1.length() < 0.05: continue
			var tw := a0.normalized().signed_angle_to(a1.normalized(), ax) * k * ((0.62 if open_h == null else 0.10) if pass_i == 0 else 1.0)   # (turned so far, the forearm's sleeve wrung itself thin at the elbow; the open hand has a wrist of its own)
			var bi: int = eb if pass_i == 0 else hb; var g := sk.get_bone_global_pose(bi)
			sk.set_bone_global_pose(bi, Transform3D(Basis(ax, tw) * g.basis, g.origin))
		gh = sk.get_bone_global_pose(hb)
		var across := (sk.get_bone_global_pose(fl[3][0]).origin - sk.get_bone_global_pose(fl[0][0]).origin).normalized()
		fdir = (sk.get_bone_global_pose(fl[1][0]).origin - gh.origin).normalized()
		var palm: Vector3 = fdir.cross(across).normalized() * float(arm[3])
		var sgn := 1.0 if across.cross(fdir).dot(palm) > 0.0 else -1.0
		for fi in 4:
			for j in fl[fi].size():
				var bi: int = fl[fi][j]; var g := sk.get_bone_global_pose(bi)
				sk.set_bone_global_pose(bi, Transform3D(Basis(across, sgn * [0.10, 0.20, 0.14][mini(j, 2)] * (1.0 + 0.45 * fi) * k) * g.basis, g.origin))
	# her own hand has its fingers grown together and, held out, was a lump whichever way it was turned: while she shows the tape the hand
	# with every finger its own (laphands.gd, props/mio_arm_l.glb) is on her wrist, and hers drawn in to nothing under it. --handold: hers
	var open_h: Node3D
	# 2026-12-29（ユーザー「車の夏希、腕が細くなっている」）: her hand drawn in to nothing took the sleeve's end with it (the cuff hangs partly on the hand's
	# bone) and the forearm ran out to a point. The cloth's share of the hand is given to the forearm first; the hand alone is drawn in
	var sleeved := false
	func _sleeve_off_hand(sk: Skeleton3D, arm: Array):
		sleeved = true
		if "--sleeveold" in OS.get_cmdline_user_args(): return
		var hb: int = arm[2]; var eb: int = arm[1]; var fl: Array = fingers.get(arm[3], [])
		var hands := {hb: true}
		for i in sk.get_bone_count(): if hands.has(sk.get_bone_parent(i)): hands[i] = true
		var hr := sk.get_bone_global_rest(hb); var d := (sk.get_bone_global_rest(fl[1][0]).origin - hr.origin); var L := d.length(); d /= L
		var cuff := L * 0.06   # (the open hand brings its own wrist and cuff from there on)
		for mi: MeshInstance3D in sk.find_children("*", "MeshInstance3D", true, false):
			if mi.skin == null or not mi.mesh is ArrayMesh or mi.mesh.get_blend_shape_count() > 0: continue
			var bones := []; var ei := -1
			for i in mi.skin.get_bind_count():
				var b := mi.skin.get_bind_bone(i)
				if b < 0: b = sk.find_bone(mi.skin.get_bind_name(i))
				bones.append(b); if b == eb: ei = i
			if ei < 0: continue
			var am := ArrayMesh.new(); var n_done := 0
			for si in mi.mesh.get_surface_count():
				var ar: Array = mi.mesh.surface_get_arrays(si); var vs: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
				var fmt: int = (mi.mesh as ArrayMesh).surface_get_format(si)
				if ar[Mesh.ARRAY_BONES] != null:
					var bo: PackedInt32Array = ar[Mesh.ARRAY_BONES]; var wt: PackedFloat32Array = ar[Mesh.ARRAY_WEIGHTS]; var n := bo.size() / vs.size()
					for v in vs.size():
						for j in n:
							var q := v * n + j
							if wt[q] <= 0.0 or not hands.has(bones[bo[q]]): continue
							var at: Vector3 = sk.get_bone_global_rest(bones[bo[q]]) * (mi.skin.get_bind_pose(bo[q]) * vs[v])
							if (at - hr.origin).dot(d) < cuff: bo[q] = ei; n_done += 1
					ar[Mesh.ARRAY_BONES] = bo
				am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar, [], {}, fmt & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
				am.surface_set_material(si, mi.mesh.surface_get_material(si))
			var ov := []
			for si in mi.mesh.get_surface_count(): ov.append(mi.get_surface_override_material(si))
			if n_done > 0:
				mi.mesh = am
				for si in ov.size(): mi.set_surface_override_material(si, ov[si])
			print("CARSLEEVE ", mi.name, " moved ", n_done, " L ", L)
	func _open_hand(sk: Skeleton3D, arm: Array):
		if not sleeved: _sleeve_off_hand(sk, arm)
		var fl: Array = fingers.get(arm[3], [])
		var hb: int = arm[2]; var gh := sk.get_bone_global_pose(hb)
		var fd := (sk.get_bone_global_pose(fl[1][0]).origin - gh.origin).normalized()
		var ac := (sk.get_bone_global_pose(fl[3][0]).origin - sk.get_bone_global_pose(fl[0][0]).origin).normalized()
		var g := sk.global_transform
		var f := (g.basis * fd).normalized(); var bb := -(g.basis * (fd.cross(ac).normalized() * float(arm[3]))).normalized()   # the back of the hand
		bb = (bb - f * bb.dot(f)).normalized()
		(open_h.get("h").l.root as Node3D).global_transform = Transform3D(Basis(bb.cross(-f), bb, -f), g * gh.origin - f * 0.012)
		sk.set_bone_global_pose(hb, Transform3D(gh.basis * 0.02, gh.origin))
	func _two_bone(sk: Skeleton3D, a: int, b: int, c: int, t: Vector3, pole: Vector3):
		var ga := sk.get_bone_global_pose(a); var gb := sk.get_bone_global_pose(b); var gc := sk.get_bone_global_pose(c)
		var A := ga.origin; var Bp := gb.origin; var C := gc.origin
		var l1 := A.distance_to(Bp); var l2 := Bp.distance_to(C)
		if l1 < 0.01 or l2 < 0.01: return
		var to := t - A
		var dist := clampf(to.length(), absf(l1 - l2) + 0.01, l1 + l2 - 0.005)
		var dir := to.normalized()
		var cos_a := clampf((l1 * l1 + dist * dist - l2 * l2) / (2.0 * l1 * dist), -1.0, 1.0)
		var pl := pole - A
		var bend := (pl - dir * pl.dot(dir))
		if bend.length() < 0.001: bend = Vector3.DOWN
		bend = bend.normalized()
		var B2 := A + dir * (l1 * cos_a) + bend * (l1 * sqrt(1.0 - cos_a * cos_a))
		var C2 := A + dir * dist
		var q1 := Quaternion((Bp - A).normalized(), (B2 - A).normalized())
		var na := Transform3D(Basis(q1) * ga.basis, A)
		sk.set_bone_global_pose(a, na)
		var gb2 := sk.get_bone_global_pose(b)
		var gc2 := sk.get_bone_global_pose(c)
		var q2 := Quaternion((gc2.origin - gb2.origin).normalized(), (C2 - gb2.origin).normalized())
		sk.set_bone_global_pose(b, Transform3D(Basis(q2) * gb2.basis, gb2.origin))

func _natfwd() -> float: return float(_carg("natfwd", str(NAT_FWD)))
const NAT_SEAT_FWD := 0.08   # 試作304 #5: her seat only (not she), on toward the wheel to her back (--natseat=0: as 試作303)
func _eyefwd() -> float: return float(_carg("eyefwd", "0.06"))   # (with her body in the seat: _seat_mio)
func _natseat() -> float: return float(_carg("natseat", str(NAT_SEAT_FWD)))
func _carg(k: String, d: String) -> String:   # check stills: --k=value
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + k + "="): return a.substr(k.length() + 3)
	return d

