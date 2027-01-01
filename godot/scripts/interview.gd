## 証言 一・二・三：インタビューの部屋（数か月後、昼。澪の実家の客間）。
## 第1稿 2026-11-19「インタビューの証言一〜三を作る」、第2稿 2026-11-20「インタビューを作り直す」のスレッド。
## 台本は story/interview.txt、並びは scripts/order.gd、部屋は assets/interview/（blender/interview/export_interview.py）。
## 第2稿で変えたこと（決定事項 2026-11-20、企画書「証言 一〜三（インタビュー）」）：
##   ・答えは一問一答。選んだ文は澪が声に出す言葉として画の下に出る。本当と嘘が混ざり、失敗で止まらない。
##   ・平たい2Dの画面、立ち絵、ロード、「上書きしますか？」をやめた。
##   ・紙芝居にしない：人は骨つき（tripo/interview/*_rig.glb、blender/interview/people/rig2glb.py）で、形から形へ動いて移り、
##     息・首・ペン・拳がいつも動く。選ぶあいだも時間は止めず、カメラが澪の肩越しから手元・口元へ寄る。
##   ・聞き手は名刺を置き、桐生の母から預かったテープを部屋のテレビで再生して、監督の章へつなぐ。
## 画と刷りの決まりは前のまま（docs/資料/インタビュー場面_ゲームへの入れ方_2026-11-16.md）：カメラも人も 12 コマ／秒で進む、
## 昼の刷り（riso2 の look=2）。聞き手の顔と澪の顔は画に出さない（どのカットも口元か胸で切る）。
##
## The house is not loaded here: this node is its own scene (order.gd packs it), and at its end it goes on down the
## late chapters' order.
extends Node3D
const Type = preload("res://scripts/type.gd")
const Main = preload("res://scripts/main.gd")
const Snd = preload("res://scripts/sound.gd")
const A := "res://assets/interview/"
const FPS := 12.0
const PAPER := Color(0.945, 0.925, 0.875)
const INK := Color(0.06, 0.08, 0.14)
const CARD_SEC := 3.2
const AMBIENT := 0.5
static var HAND_K := 0.75           # --handk= for trying
const SUN_DIR := Vector3(0.4, -0.45, 1.0)   # the way the sun goes (blender/interview/build.py: (0.4, -1.0, -0.45))
const SAY_SIZE := 32.0
const PICK_SIZE := 28.0

@export var which := 1

var u := 1.0
var demo := false
var demo_k := 1.0                 # the unattended run goes 40 times as fast (--demo); --demoslow: at the real pace, for check pictures
var only := false                 # --ivonly: quit at the end instead of going on (check runs)
var demo_hush := false            # --ivhush: the unattended run says nothing where the question may be left unanswered
var demo_lie := false             # --ivlie: the unattended run takes the lie where there is one (else the first true answer)
var blocks := {}                  # 台本：name -> Array of entries
var cuts := {}
var cams := {}
var cam: Camera3D
var env: Environment
var riso: ShaderMaterial
var blur_mat: ShaderMaterial
var room: Node3D
var tree_base := Transform3D.IDENTITY
var hide_now: Array = []
var lights_3d: Array = []
var fails := 0
var t_scene := 0.0               # this scene's clock (the people's and the camera's)
# camera playback
var frames: Array = []            # the running cut, one entry per 1/12 s
var frame_t := 0.0
var frame_dt := 1.0 / FPS
# page
var page: Control
var lines_box: VBoxContainer
var note_lb: Label
var font: Font
var skip := false                 # E / click: finish the line being typed, or go on
var last_who := ""

static func T(s: String) -> String: return String(TranslationServer.translate(s)).replace("​", "")
static func b2g(v) -> Vector3: return Vector3(v[0], v[2], -v[1])

# what she did earlier in the night (入口のスレッドが記録を作る。ここでは Engine の meta "night_flags" か --ivflags=a,b を見る)
static func flag(n: String) -> bool:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ivflags=") and n in a.substr(10).split(","): return true
	var f = Engine.get_meta("night_flags", {})
	if not (f is Dictionary): return false
	var v = f.get(n, null)
	return v != null and not (v is bool and v == false)

func _ready():
	var args := OS.get_cmdline_user_args()
	_mio_adj_args()
	demo = "--demo" in args or "--demoslow" in args; only = "--ivonly" in args
	demo_k = 40.0 if "--demo" in args and not "--ivreal" in args else 1.0
	demo_lie = "--ivlie" in args; demo_hush = "--ivhush" in args
	demo_hesitate = "--ivhesitate" in args
	for a in args:
		if a.begins_with("--handk="): HAND_K = float(a.substr(8))
	u = get_viewport().get_visible_rect().size.y / 1080.0
	font = Type.say()
	# 2026-12-23（ユーザー、試作349「急にマウスカーソルが現れた」）: nothing here is pointed at (the wheel or the keys choose, a press answers)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_read_script()
	cuts = JSON.parse_string(FileAccess.get_file_as_string(A + "cuts.json"))
	cams = JSON.parse_string(FileAccess.get_file_as_string(A + "cameras.json"))
	_environment(); _room(); _people(); _tv(); _meishi(); _clipping(); _desk_two(); _lights(); _camera(); _print_layer(); _page()
	Type.Soft.k = 2.2   # the day room is paper white where the night was ink: the pool under the type is made heavier here only
	_sounds()
	_run.call_deferred()

func _exit_tree():
	Type.Soft.k = 1.0

# ================================================================ 台本
func _entry(l: String) -> Dictionary:
	var e := {}
	if l.begins_with("［"):
		var k := l.find("］")
		var c := l.substr(1, k - 1); var rest := l.substr(k + 1).strip_edges()
		e = _entry(rest); e["cond"] = c; return e
	if l.begins_with("？"): return {"pick": int(l.substr(1)), "cards": []}
	if l.begins_with("＞"):
		var w := l.substr(1).split(" ", false)
		e = {"do": w[0], "arg": w[1] if w.size() > 1 else "", "arg2": w[2] if w.size() > 2 else ""}
		if w[0] == "card": e.arg = l.substr(l.find("card") + 5)
		return e
	if l.begins_with("（"): return {"note": l}
	if l.contains("："): return {"who": l.get_slice("：", 0), "text": l.substr(l.find("：") + 1)}
	return {}

func _read_script():
	var name := ""
	var last_pick: Dictionary = {}
	var last_card: Dictionary = {}
	for raw in FileAccess.get_file_as_string("res://story/interview.txt").split("\n"):
		var cmt := raw.find("//")
		var l: String = raw.substr(0, cmt) if cmt >= 0 else raw
		var indented := l.begins_with("    ") or l.begins_with("\t")
		l = l.strip_edges()
		if l == "": continue
		if l.begins_with("【"):
			name = l.trim_prefix("【").trim_suffix("】"); blocks[name] = []; last_pick = {}; last_card = {}; continue
		if name == "": continue
		if indented and not last_card.is_empty():
			var r := _entry(l)
			if r.is_empty(): print("SCRIPT ERROR interview: line not understood: ", l); continue
			(last_card.reply as Array).append(r); continue
		var cond := ""
		var l2 := l
		if l.begins_with("［") and l.find("］・") > 0:
			cond = l.substr(1, l.find("］") - 1); l2 = l.substr(l.find("］") + 1)
		if l2.begins_with("・") and not last_pick.is_empty():
			var parts := l2.substr(1).split("｜")
			last_card = {"text": parts[0].strip_edges(), "truth": true, "lie": "", "say": "", "reply": [], "cond": cond}
			for k in range(1, parts.size()):
				var p := parts[k].strip_edges()
				if p.begins_with("嘘"): last_card.truth = false; last_card.lie = p.substr(2) if p.length() > 2 else "?"
				elif p.begins_with("声="): last_card.say = p.substr(2).strip_edges()
			(last_pick.cards as Array).append(last_card); continue
		last_card = {}
		var e := _entry(l)
		if e.is_empty(): print("SCRIPT ERROR interview: line not understood: ", l); continue
		if e.has("pick"): last_pick = e
		(blocks[name] as Array).append(e)

# ================================================================ the room
func _environment():
	var we := WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.86, 0.88, 0.9)       # past the shoji: the white of an overcast noon
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.80, 0.79, 0.77)   # lights.json world (0.75, 0.78, 0.82), warmed: the room's own walls and tatami return the light
	env.ambient_light_energy = AMBIENT
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.0
	env.ssao_enabled = not "--nossao" in OS.get_cmdline_user_args(); env.ssao_radius = 0.35; env.ssao_intensity = 1.6   # the room has no baked light: the corners still sink
	we.environment = env
	add_child(we)

func _room():
	room = (load(A + "room.glb") as PackedScene).instantiate(); add_child(room)
	for mi in room.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var n := String(m.name)
		if n.begins_with("shoji_paper"):
			# the paper is lit from behind: the day's light and the leaves' shadows show through it (backlight). It is on
			# its own layer so that the sky's soft light, which stands for what the paper lets through, is not stopped by it
			m.layers = 2
			var pm := StandardMaterial3D.new(); pm.albedo_color = Color(0.93, 0.92, 0.89); pm.roughness = 1.0
			pm.backlight_enabled = true; pm.backlight = Color(1, 1, 1)
			pm.cull_mode = BaseMaterial3D.CULL_DISABLED
			pm.emission_enabled = true; pm.emission = Color(0.93, 0.92, 0.89); pm.emission_energy_multiplier = 0.12
			m.material_override = pm
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # 2 mm thick: its own far face would shadow the near one
			_leaf_shadow(m)
		if n == "table_top":   # the lacquer: the baked material kept only its colour
			var tm: BaseMaterial3D = m.get_active_material(0).duplicate(); tm.roughness = 0.34; tm.metallic_specular = 0.6
			m.set_surface_override_material(0, tm)
			m.layers = 1 | 8   # the sheen light (_lights) is for this top only
		if n.begins_with("rec_time") or n.begins_with("recorder_display"):
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_post_s(); _high_window()
	var probe := ReflectionProbe.new(); probe.position = Vector3(0, 0.9, 0); probe.size = Vector3(3.7, 2.4, 3.7)   # the low table's lacquer shows the shoji
	probe.update_mode = ReflectionProbe.UPDATE_ONCE; probe.interior = true; probe.ambient_mode = ReflectionProbe.AMBIENT_ENVIRONMENT
	probe.cull_mask = 1 | 2; probe.box_projection = true; probe.intensity = 1.0
	add_child(probe)

# The garden tree past the shoji is only its shadow on the paper (laid flat on each panel, along the sun's way)
const LEAF_SH := """shader_type spatial;
render_mode unshaded, blend_mul, cull_disabled, shadows_disabled;
uniform float x0 = -9.0; uniform float x1 = 9.0; uniform float y0 = -9.0; uniform float y1 = 9.0;
uniform vec3 tint : source_color = vec3(0.84, 0.84, 0.85);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() { if (wp.x < x0 || wp.x > x1 || wp.y < y0 || wp.y > y1) discard; ALBEDO = tint; }"""
var trees: Array = []
func _leaf_shadow(paper: MeshInstance3D):
	if not ResourceLoader.exists(A + "tree.glb"): return
	var bb: AABB = paper.global_transform * paper.get_aabb()
	var t: Node3D = (load(A + "tree.glb") as PackedScene).instantiate(); tree_base = t.transform
	var holder := Node3D.new(); add_child(holder); holder.add_child(t); trees.append(t)
	var d := SUN_DIR; var z0 := bb.end.z + 0.004
	holder.transform = Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(-d.x / d.z, -d.y / d.z, 0.0004)), Vector3(d.x / d.z * z0, d.y / d.z * z0, z0))
	var sh := Shader.new(); sh.code = LEAF_SH
	var lm := ShaderMaterial.new(); lm.shader = sh
	lm.set_shader_parameter("x0", bb.position.x); lm.set_shader_parameter("x1", bb.end.x)
	lm.set_shader_parameter("y0", bb.position.y); lm.set_shader_parameter("y1", bb.end.y)
	for mi in t.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(mi as MeshInstance3D).material_override = lm
		(mi as MeshInstance3D).extra_cull_margin = 10.0

# the people's meshes are reduced scans: where a fold is open, the bright shoji showed through as white nicks
func _two_sided(n: Node):
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		for i in m.mesh.get_surface_count():
			var mat := m.get_active_material(i)
			if mat is BaseMaterial3D:
				var m2: BaseMaterial3D = mat.duplicate(); m2.cull_mode = BaseMaterial3D.CULL_DISABLED; m2.metallic_specular = 0.0
				if "hand" in String(mat.resource_name) or "hand" in String(m.name): m2.albedo_color = Color(HAND_K, HAND_K, HAND_K)   # the hands' skin is paper-white in the day print without this: no fingers
				m.set_surface_override_material(i, m2)

func _lights():
	# one soft sun-less "sky" from the north, low, that the paper does not stop (shadow_caster_mask), a weak return from the
	# south, and the sun itself on the paper's back, where only the leaves and the lattice shadow it
	var sky := DirectionalLight3D.new(); sky.name = "sky"
	sky.light_color = Color(0.97, 0.98, 1.0); sky.light_energy = 1.8
	sky.rotation = Vector3(deg_to_rad(-16), deg_to_rad(180), 0)     # from the north (-z) down into the room
	sky.shadow_enabled = true; sky.light_angular_distance = 9.0; sky.shadow_blur = 2.0
	sky.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; sky.directional_shadow_max_distance = 8.0
	sky.shadow_caster_mask = 1
	sky.light_specular = 0.0
	sky.light_cull_mask = 1
	add_child(sky); lights_3d.append(sky)
	var fill := DirectionalLight3D.new(); fill.name = "fill"
	fill.light_color = Color(1.0, 0.97, 0.92); fill.light_energy = 0.22
	fill.rotation = Vector3(deg_to_rad(-25), 0, 0)                  # from the south
	fill.shadow_enabled = false; fill.light_cull_mask = 1; fill.light_specular = 0.0
	add_child(fill); lights_3d.append(fill)
	var sheen := DirectionalLight3D.new(); sheen.name = "sheen"
	sheen.light_color = Color(0.97, 0.98, 1.0); sheen.light_energy = 0.12; sheen.light_specular = 9.0
	sheen.rotation = Vector3(deg_to_rad(-20), deg_to_rad(180), 0); sheen.shadow_enabled = true; sheen.shadow_caster_mask = 1
	sheen.light_angular_distance = 9.0; sheen.directional_shadow_max_distance = 8.0
	sheen.light_cull_mask = 8
	add_child(sheen); lights_3d.append(sheen)
	var sun := DirectionalLight3D.new(); sun.name = "sun"
	sun.light_energy = 0.62; sun.light_specular = 0.0
	sun.basis = Basis.looking_at(SUN_DIR.normalized(), Vector3.UP)
	sun.shadow_enabled = false
	sun.light_cull_mask = 2
	add_child(sun); lights_3d.append(sun)
	_band_make()
	# 2026-12-27（採点「聞き手の服が一色につぶれる」）: against the paper her navy cardigan was one flat black. What the table and the far wall
	# give back, low and from one side, on her alone: her sleeve comes off her body, the folds print
	var back := DirectionalLight3D.new(); back.name = "kikite_back"; back.light_color = Color(0.97, 0.98, 1.0); back.light_energy = float(_ivarg("--kikiteback=", 0.75)); back.light_specular = 0.0
	back.rotation = Vector3(deg_to_rad(-12), deg_to_rad(_ivarg("--kikiteyaw=", -52.0)), 0); back.shadow_enabled = false; back.light_cull_mask = 1 << 10
	add_child(back); lights_3d.append(back)
	if ppl.has("kikite"): _kikite_layer()

# The window: long and low, up under the ceiling of the alcove and over its shelf, in two rows; its slats slide (無双窓), so a row stands open
# by a hand or by two. The upper row gives 一's hands, 二's collar, 三's mouth. When she says nothing or lies, in 二 and 三, the light is down
# on her hands: the tree outside has moved off the lower row, beside the scroll, and onto the upper. No picture's edge reaches it
# (the highest is k2's, 1.73 m at the alcove's back)
const THRU := 0.055                 # the sun comes down 5 cm on its way through the wall's 8
const LOW_FROM := 1.16              # the lower row stands beside the scroll
const WEST_SUN := {1: [1.0, -0.70, -0.835], 2: [1.0, -0.80, -0.668], 3: [1.0, -0.80, -0.618]}
func _wbox(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, mat: Material):
	if z1 - z0 < 0.002 or y1 - y0 < 0.002: return
	var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(x1 - x0, z1 - z0, y1 - y0); m.mesh = b; m.material_override = mat; m.name = "highwin"
	room.add_child(m); m.position = b2g([(x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5])
func _clip(poly: Array, ax: int, at: float, keep_low: bool) -> Array:   # a polygon of [point, normal, uv], cut by one plane
	var out := []
	for i in poly.size():
		var a: Array = poly[i]; var b: Array = poly[(i + 1) % poly.size()]
		var da: float = (a[0][ax] - at) * (1.0 if keep_low else -1.0); var db: float = (b[0][ax] - at) * (1.0 if keep_low else -1.0)
		if da <= 0.0: out.append(a)
		if (da < 0.0 and db > 0.0) or (da > 0.0 and db < 0.0):
			var t := da / (da - db); out.append([a[0].lerp(b[0], t), a[1].lerp(b[1], t), a[2].lerp(b[2], t)])
	return out
func _cut_wall(mi: MeshInstance3D, keeps: Array):   # the wall as it was, only where [y0, y1, z0, z1] (Blender) says it stays: the plaster under the window is untouched
	var nm := ArrayMesh.new(); var X := mi.global_transform; var I := X.affine_inverse()
	for si in mi.mesh.get_surface_count():
		var arr := mi.mesh.surface_get_arrays(si); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]; var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]; var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var uv := PackedVector2Array()
		if arr[Mesh.ARRAY_TEX_UV] != null: uv = arr[Mesh.ARRAY_TEX_UV]
		for t in range(0, ix.size(), 3):
			for k: Array in keeps:
				var p := []
				for q in 3: var id := ix[t + q]; p.append([X * v[id], n[id], uv[id] if uv.size() else Vector2.ZERO])
				p = _clip(p, 2, -float(k[0]), true); p = _clip(p, 2, -float(k[1]), false); p = _clip(p, 1, float(k[2]), false); p = _clip(p, 1, float(k[3]), true)
				for q in range(1, p.size() - 1):
					for c: Array in [p[0], p[q], p[q + 1]]: st.set_normal(c[1]); st.set_uv(c[2]); st.add_vertex(I * (c[0] as Vector3))
		if uv.size(): st.generate_tangents()
		st.commit(nm); nm.surface_set_material(nm.get_surface_count() - 1, mi.get_active_material(si))
	mi.mesh = nm
var wa: RefCounted   # the room over the frieze rail (washitsu.gd). --oldtop: as it was (check only)
func _high_window():
	var toko: MeshInstance3D; var wall: MeshInstance3D; var wood: Material
	for mi: MeshInstance3D in room.find_children("*", "MeshInstance3D", true, false):
		var n := String(mi.name)
		if n.begins_with("toko_back"): toko = mi
		elif n.begins_with("wakiback"): wall = mi
		elif n.begins_with("kamoiW"): wood = mi.get_active_material(0)
		elif n.begins_with("wallW_kokabe") or n.begins_with("toko_otoshi") or n.begins_with("toko_ceiling"):
			mi.visible = n.begins_with("toko_otoshi_bar")
	if toko == null or wall == null or wood == null: print("SCRIPT ERROR interview: the west wall's parts are not there"); fails += 1; return
	if not "--oldtop" in OS.get_cmdline_user_args(): wa = load("res://scripts/washitsu.gd").new(); wa.build(self)
	var n1 := clampi(which, 1, 3); var S: Array = WEST_SUN[n1]; var up := 0.5 * (0.195 if n1 == 1 else 0.10); var f: Array = BAND[n1][0]
	var tm: Material = toko.get_active_material(0); var wm: Material = wall.get_active_material(0); var top := 2.72
	for w in [[toko, -2.44, -0.05, 1.82, tm], [wall, -2.14, -1.82, -0.12, wm]]:
		var x: float = w[1]; var z: float = float(f[2]) - float(S[2]) * (float(f[0]) - x); var y0: float = w[2]; var y1: float = w[3]   # where the band, carried back, meets this wall
		var keep := [[y0 - 0.1, y1 + 0.1, -0.1, z - up]]
		var lo := maxf(0.33 + absf(float(S[2]) * x) - 0.10, 1.875); var hi := 0.33 + absf(float(S[2]) * x) + 0.10 + THRU     # and her hands'; no lower than k2's edge
		if n1 > 1 and x < -2.3:
			keep = [[y0 - 0.1, y1 + 0.1, -0.1, lo], [y0 - 0.1, LOW_FROM, lo, hi], [y0 - 0.1, y1 + 0.1, hi, z - up]]
			if wa: wa.window(x, LOW_FROM, y1, lo, hi)
			else: for e in [lo - 0.03, hi]: _wbox(x - 0.07, x + 0.012, LOW_FROM, y1, e, e + 0.03, wood)
		var zt := z + up + THRU
		if zt < 2.4: keep.append([y0 - 0.1, y1 + 0.1, zt, 2.5])
		_cut_wall(w[0], keep)
		_wbox(x - 0.08, x, y0, y1, maxf(zt, 2.4), top, w[4])
		if wa: wa.window(x, y0, y1, z - up, zt)
		else: for e in [z - up - 0.03, zt]: _wbox(x - 0.07, x + 0.012, y0, y1, e, e + 0.03, wood)
	_wbox(-2.52, -1.86, -0.12, 1.90, top, top + 0.04, tm); _wbox(-2.22, -1.82, -1.90, -0.12, top, top + 0.04, wm)   # the two have their own ceilings, higher than the room's
	if wa: return
	_wbox(-1.92, -1.81, -1.82, 1.82, 2.40, top, wm); _wbox(-1.90, -1.80, -1.82, 1.82, 2.34, 2.40, wood)            # and the wall over the room's edge comes down to them
func _ivarg(k: String, d: float) -> float:
	for a in OS.get_cmdline_user_args(): if a.begins_with(k): return float(a.substr(k.length()))
	return d
func _kikite_layer():
	for gi in (ppl.kikite.root as Node).find_children("*", "GeometryInstance3D", true, false): (gi as GeometryInstance3D).layers |= 1 << 10

# ================================================================ the band of light（2026-12-26、90点への直し 1、ユーザー「全部この案で渡す」）
# The room is sunk, and one slant of light comes in from high in the west wall (_high_window). It climbs by the testimony:
# 一 it lies on her hands, 二 it has come up to her collar, 三 on her mouth. In 三, as she says a lie, it goes down off her mouth, with
# the fist (nothing on the page says so). Her eyes stay out of every picture. --band0: the even room as it was (check only)
# 2026-12-27: this light is the measure, as it stands (ユーザー「2回目の光の強弱にすることを優先して」「うーん2回目のほうがいいなあ」「2回目の画が成立するような
# 光源、部屋の状態にはしてくださいね」): do not touch it; the room is built to it. Carried back past the walls, its planes leave through the west
# wall almost level (they climb 5 cm in a metre), so what makes it is a long low window high in that wall and the evening sun from the
# north-west (WEST_SUN), lower each time. --westsun puts out the lamp that stands for it and lets that sun itself in: the proof (check only)
const BAND := {1: [[0.0, -0.50, 0.33], 0.16, 20.0], 2: [[0.02, -0.64, 0.725], 0.085, 24.0], 3: [[0.02, -0.60, 0.845], 0.085, 24.0]}   # where it falls (Blender's axes), its width there (m), its slant
const BAND_FROM := [-1.35, 1.6, 1.75]
const BAND_LIE := 0.755
# how far the room is sunk: [ambient, sky, fill, band]
const LIT_HERO := [0.12, 0.12, 0.0, 5.0]      # Mio alone
const LIT_ROOM := [0.30, 0.42, 0.03, 5.0]     # the interviewer, the set, the room
const HERO_CUTS := ["澪_口元", "n_澪_正面", "c_澪_正面", "選ぶ_口元", "澪_拳", "澪_手_沈黙"]
var band: SpotLight3D
var band_z := 0.0; var band_to := 0.0; var band_n := 0
func _band_on() -> bool: return band != null
func _band_make():
	if "--band0" in OS.get_cmdline_user_args(): return
	band = SpotLight3D.new(); band.name = "band"; add_child(band)
	band.light_color = Color(1.0, 0.99, 0.96); band.shadow_enabled = true; band.shadow_blur = 0.4; band.light_specular = 0.0; band.spot_range = 9.0; band.spot_angle = 44.0
	band.spot_attenuation = 0.01; band.spot_angle_attenuation = 0.01; band.light_cull_mask = 1 | 8; band.shadow_caster_mask = 1; band.shadow_bias = 0.02; band.light_volumetric_fog_energy = 0.0
	_band_set(1)
func _band_set(n: int):
	if band == null or band_n == n: return
	band_n = n; var q: Array = BAND[n]; band_z = float(q[0][2]); band_to = band_z
	var dist := (b2g(q[0]) - b2g(BAND_FROM)).length(); var span := 2.0 * dist * tan(deg_to_rad(44.0)); var hw := maxi(int(float(q[1]) / span * 512.0), 2)
	var im := Image.create(1024, 1024, false, Image.FORMAT_RGB8); im.fill(Color.BLACK); im.fill_rect(Rect2i(0, 512 - hw, 1024, 2 * hw), Color.WHITE)
	if n == 1: im.fill_rect(Rect2i(500, 490, 26, 16), Color.BLACK)   # a notch in its upper edge: what came in between her arm and her side lay on her skirt as a white scrap
	band.light_projector = ImageTexture.create_from_image(im); _band_aim()
var west: DirectionalLight3D
func _west_sun():   # check only (--westsun): the sun itself through the window
	west = DirectionalLight3D.new(); west.name = "west"; west.light_color = Color(1.0, 0.99, 0.96); west.light_specular = 0.0; west.shadow_enabled = true
	west.shadow_bias = 0.02; west.shadow_blur = 0.4; west.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; west.directional_shadow_max_distance = 9.0
	west.light_cull_mask = 1 | 8; west.shadow_caster_mask = 1; west.basis = Basis.looking_at(b2g(WEST_SUN[clampi(which, 1, 3)]).normalized(), Vector3.UP); add_child(west)
func _band_aim():
	var q: Array = BAND[band_n]; var lp := b2g(BAND_FROM); var la := b2g([q[0][0], q[0][1], band_z])
	band.global_transform = Transform3D(Basis.looking_at((la - lp).normalized(), Vector3.UP), lp); band.rotate_object_local(Vector3(0, 0, 1), deg_to_rad(float(q[2])))
func _band_tick(dt: float):
	if band == null or is_equal_approx(band_z, band_to): return
	band_z = move_toward(band_z, band_to, dt * 0.075); _band_aim()
func _lit(name: String):
	if band == null: return
	# the cuts of her hands alone: the band is down on them (in 三 it has gone from her mouth to her fist)
	var hands := name in ["澪_拳", "澪_手_沈黙"]
	_band_set(1 if hands else clampi(which, 1, 3))
	# 2026-12-27（採点「光の縁がぎざぎざで、手が白く飛ぶ」）: close on the hands the sleeve's shadow lay torn over the pleats; the band has its own edges there, and is lower, so that the knuckles print
	band.shadow_caster_mask = 1 << 19 if hands else 1   # (nobody casts; with the shadow off the light has no projector, and there was no band)
	if band_n == 3 and ppl.has("mio") and float(ppl.mio.fist_to) > 0.5 and band_to != BAND_LIE: band_z = BAND_LIE; band_to = BAND_LIE; _band_aim()   # (the lie is still said)
	var q: Array = LIT_HERO if name in HERO_CUTS and not "--ivroomlit" in OS.get_cmdline_user_args() else LIT_ROOM   # (--ivroomlit: a still of 選ぶ_口元 as it is while she chooses, where the light of the first of the three cuts stays)
	env.ambient_light_energy = q[0]
	for l in lights_3d:
		if l.name == "sky": l.light_energy = q[1]
		elif l.name == "fill": l.light_energy = q[2]
	band.light_energy = 0.0 if name in RECEIVE.values() or name.begins_with("受_") else (2.6 if hands else q[3])   # (from behind the interviewer it caught one shoulder alone)
	_sleeve_lift(name)
	if "--westsun" in OS.get_cmdline_user_args():
		if west == null: _west_sun()
		west.light_energy = band.light_energy; band.light_energy = 0.0

# 2026-12-28（採点 版380「証言一の澪の左袖の輪郭が、光の境で切れて布の切れ端に見える」、ユーザー「この修正全てを反映させて」）: over the band her
# left arm went into the same black as her side and the wall, and the lit piece of the sleeve hung there alone. The band is not
# touched: what it gives back off the table (white paper, pale wood) reaches her sleeve and her lap, very weakly, on her alone
var lift1: OmniLight3D
func _sleeve_lift(name: String):
	var on := which == 1 and name in ["澪_口元", "n_澪_正面"] and ppl.has("mio")
	if lift1 == null:
		if not on: return
		lift1 = OmniLight3D.new(); lift1.name = "sleeve_lift"; lift1.light_color = Color(0.94, 0.96, 1.0); lift1.light_specular = 0.0; lift1.shadow_enabled = false
		lift1.omni_range = _ivarg("--sr=", 1.1); lift1.omni_attenuation = 0.8; lift1.light_cull_mask = 1 << 11; lift1.light_volumetric_fog_energy = 0.0; add_child(lift1)
		lift1.position = b2g([_ivarg("--sx=", -0.42), _ivarg("--sy=", -0.20), _ivarg("--sz=", 0.50)])
		for gi in (ppl.mio.root as Node).find_children("*", "GeometryInstance3D", true, false): (gi as GeometryInstance3D).layers |= 1 << 11
	lift1.light_energy = _ivarg("--sleevelift=", 0.09) if on else 0.0

# ================================================================ the two people (骨つき)
# Each is the Tripo body on the game_engine rig, its forms as one-key animations (rig2glb.py). The pose every 1/12 s is
# the blend of two forms (from → to, eased) with what a living body adds on top: the breath, the head's small drift and
# where it looks, a nod, the pen's hand, and (Mio) the fist. The additions are turns about the world's axes through the
# bone (lateral = x, up = y, the facing = z), so they read the same whichever way the rig's bones were rolled.
var ppl := {}          # "kikite" / "mio" -> person (Dictionary)
const BREATH := {"kikite": [4.6, 1.0], "mio": [3.7, 1.0]}   # period (s), depth

func _people():
	if ResourceLoader.exists(A + "kikite_rig.glb"): ppl["kikite"] = _person("kikite", "kikite_rig.glb", "seiza", 1.0)
	if ResourceLoader.exists(A + "mio_rig.glb"): ppl["mio"] = _person("mio", "mio_rig.glb", "lap", -1.0)
	if ppl.has("kikite"): _pencil(ppl.kikite); _kikite_layer()
	# (件 7 の「手は天板の上」: tried with a reach from the shoulder; her arms are too short for this low table and came out
	# straight and stiff, a standing woman's. Left in the lap as before; --handtable to see the try)
	if ppl.has("mio") and not "--laphandsold" in OS.get_cmdline_user_args(): _lap_hands(ppl.mio)
	if ppl.has("kikite"): _rest_hands(ppl.kikite)
	if ppl.has("mio") and "--handtable" in OS.get_cmdline_user_args(): _table_hands(ppl.mio)
	# 2026-12-10（ユーザー、試作320 18「影、不自然なのでもとに戻す」）: the knuckles' shading (件 18) is off; --knuckles to see it
	if "--knuckles" in OS.get_cmdline_user_args():
		for k in ppl: _knuckles(ppl[k])
	for k in ppl: _pose(ppl[k], 0.0)
	# 2026-12-10（ユーザー、試作320 07「ここの影が変」）: the new front angle (件 7) looks into her right armpit, a deep fold of
	# the scanned sweater where no light reaches: it came out pure black, a slit cut in the cloth (and a black notch by the
	# arm's outer edge). The sweater takes a little light through from its back side (backlight), so the fold's far side
	# is lit like cloth; the lit side is unchanged. --mioback=v (0 for the old look)
	var mback := 0.5
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--mioback="): mback = float(a.substr(10))
	if ppl.has("mio") and mback > 0.0:
		var mb := (ppl.mio.root as Node).find_child("mio_body", true, false) as MeshInstance3D
		if mb:
			for si in mb.mesh.get_surface_count():
				var bm := mb.get_active_material(si) as BaseMaterial3D
				if bm and bm.albedo_texture and String(bm.albedo_texture.resource_path).contains("basecolor"):
					var d := bm.duplicate() as BaseMaterial3D
					d.backlight_enabled = true; d.backlight = Color(mback, mback, mback)
					mb.set_surface_override_material(si, d)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--meshdbg") and ppl.has("mio"):
			var hide := a.substr(10) if a.length() > 10 else ""
			for mi in (ppl.mio.root as Node).find_children("*", "MeshInstance3D", true, false):
				print("MESHDBG %s" % mi.name)
				if hide != "" and String(mi.name).containsn(hide): (mi as MeshInstance3D).visible = false

# 2026-12-10（件 7）: in her answer's cut her hands lie on the table top (her two forms have them in her lap). Each arm is
# reached there from the shoulder; when she lies they leave the table for her lap and close there (the fist, as before).
const TABLE_HANDS := {"l": [-0.15, -0.31, 0.40], "r": [0.15, -0.31, 0.40]}   # she faces north: her left is west (-x)   # Blender: the wrists, on Mio's edge of the top
var table_iks: Array = []
var table_k := 0.0            # 1 while her answer's cut is up
# a two-bone reach (as fps.gd's Hold): the upper arm turns so the elbow lies toward the pole, the forearm so the wrist
# comes to the target. Target and pole are in the world; w blends it in
class TableHand extends SkeletonModifier3D:
	var side := "l"
	var target := Vector3.ZERO
	var pole := Vector3.ZERO
	var w := 0.0
	var turn = null                # the hand's own way in the world, kept (Basis); null: it goes with the forearm
	var hinge := Vector3.ZERO      # the elbow's own axis in the upper arm (as she was modelled, her hands in her lap)
	var said := 0.0
	var fore := Vector3.ZERO
	var told := false
	# --armdbg: the arm as a body has it. turn: how far the upper arm is rolled off its own hinge (+ inward); fore: the forearm's way inward of straight ahead
	func _dbg(sk: Skeleton3D, sp: Vector3, el: Vector3, wr: Vector3):
		said += 1.0
		if "--armdbg" in OS.get_cmdline_user_args(): fore = sk.global_transform.basis * (wr - el)
		if said != 4.0 or not "--armdbg" in OS.get_cmdline_user_args(): return
		var sg := 1.0 if side == "r" else -1.0; var gt := sk.global_transform; var S := gt * sp; var E := gt * el; var W := gt * wr
		var f := W - E; var u := E - S
		var g := gt.basis.orthonormalized() * sk.get_bone_global_pose(sk.find_bone("upperarm_" + side)).basis.orthonormalized(); var ax := (g * hinge).normalized(); var now := u.cross(f).normalized(); var un := u.normalized()
		var a0 := (ax - un * ax.dot(un)).normalized()
		print("ARM %s S %s E %s W %s | upper: out %.0f fwd %.0f | fore: in %.0f down %.0f | bend %.0f | turn %.0f" % [side, S, E, W, rad_to_deg(atan2(u.x * sg, -u.y)), rad_to_deg(atan2(-u.z, -u.y)), rad_to_deg(atan2(-f.x * sg, -f.z)), rad_to_deg(asin(-f.normalized().y)), rad_to_deg(u.angle_to(f)), rad_to_deg(a0.signed_angle_to(now, un)) * sg])
	func _process_modification():
		var sk := get_skeleton()
		if sk == null or w <= 0.001: return
		var ua := sk.find_bone("upperarm_" + side); var la := sk.find_bone("lowerarm_" + side); var ha := sk.find_bone("hand_" + side)
		if ua < 0 or la < 0 or ha < 0: return
		var inv := sk.global_transform.affine_inverse()
		var t: Vector3 = inv * target
		var pl: Vector3 = (inv.basis * pole).normalized()
		var sp := sk.get_bone_global_pose(ua).origin
		var l1 := sp.distance_to(sk.get_bone_global_pose(la).origin); var l2 := sk.get_bone_global_pose(la).origin.distance_to(sk.get_bone_global_pose(ha).origin)
		var n := t - sp; var d := minf(n.length(), l1 + l2 - 0.005); n = n.normalized()
		var a := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
		var pv := (pl - n * pl.dot(n)).normalized()
		var elbow := sp + n * a + pv * sqrt(maxf(l1 * l1 - a * a, 0.0))
		var g1 := sk.get_bone_global_pose(ua)
		var q1 := Quaternion((sk.get_bone_global_pose(la).origin - sp).normalized(), (elbow - sp).normalized())
		sk.set_bone_global_pose(ua, Transform3D(Basis(Quaternion().slerp(q1, w)) * g1.basis, g1.origin))
		if hinge != Vector3.ZERO and not "--noroll" in OS.get_cmdline_user_args():
			# the elbow bends about one axis only: the upper arm is rolled until that axis stands square to the bend (the cloth of the elbow faced another way)
			var gr := sk.get_bone_global_pose(ua); var un := (elbow - sp).normalized(); var ax := gr.basis.orthonormalized() * hinge; ax = (ax - un * ax.dot(un)).normalized()
			var nw := un.cross((sp + n * d - elbow).normalized())
			if nw.length() > 0.05: sk.set_bone_global_pose(ua, Transform3D(Basis(un, ax.signed_angle_to(nw.normalized(), un) * w) * gr.basis, gr.origin))
		var g2 := sk.get_bone_global_pose(la)
		var q2 := Quaternion((sk.get_bone_global_pose(ha).origin - g2.origin).normalized(), (sp + n * d - g2.origin).normalized())
		sk.set_bone_global_pose(la, Transform3D(Basis(Quaternion().slerp(q2, w)) * g2.basis, g2.origin))
		_dbg(sk, sp, elbow, sp + n * d)
		if turn != null:
			var g3 := sk.get_bone_global_pose(ha)
			sk.set_bone_global_pose(ha, Transform3D(Basis((inv.basis.orthonormalized() * (turn as Basis)).get_rotation_quaternion()).scaled(g3.basis.get_scale()), g3.origin))

# 2026-12-29（ユーザー、版381 #33「interview3／手が机にめり込む」）: the interviewer's forms were set with their fingertips up to 2 cm down in the table, or in
# what lies on it. Each frame, the hand is lifted from the wrist by as much as its deepest fingertip is under what is below it.
# --handsink: as it was
class RestHand extends TableHand:
	var things: Array = []         # MeshInstance3D: the table's top and what lies on it
	var tips: Array = []
	var last := 0.0
	func _process_modification():
		var sk := get_skeleton()
		if sk == null or not sk.is_inside_tree(): return
		if tips.is_empty(): for f in ["thumb", "index", "middle", "ring", "pinky"]: tips.append([sk.find_bone("%s_02_%s" % [f, side]), sk.find_bone("%s_03_%s" % [f, side])])
		var ha := sk.find_bone("hand_" + side); var la := sk.find_bone("lowerarm_" + side); var ua := sk.find_bone("upperarm_" + side)
		var g := sk.global_transform; var need := 0.0
		for t in tips:
			if t[0] < 0 or t[1] < 0: continue
			var a: Vector3 = g * sk.get_bone_global_pose(t[0]).origin; var b: Vector3 = g * sk.get_bone_global_pose(t[1]).origin
			var tip := b + (b - a).normalized() * 0.022
			for q in [b, tip]:
				for m: MeshInstance3D in things:
					if not is_instance_valid(m) or not m.is_inside_tree() or not m.is_visible_in_tree(): continue
					var bb := m.get_aabb(); var l: Vector3 = m.global_transform.affine_inverse() * q
					if l.x < bb.position.x or l.x > bb.end.x or l.z < bb.position.z or l.z > bb.end.z: continue
					var top: float = (m.global_transform * bb).end.y
					if top - q.y < 0.10: need = maxf(need, top + 0.0065 - q.y)
		last = lerpf(last, clampf(need, 0.0, 0.05), 0.35) if last > 0.0 else clampf(need, 0.0, 0.05)
		if last < 0.0005: return
		var hg: Transform3D = g * sk.get_bone_global_pose(ha)
		target = hg.origin + Vector3.UP * last; w = 1.0; turn = hg.basis.orthonormalized()
		var s0: Vector3 = g * sk.get_bone_global_pose(ua).origin; var e0: Vector3 = g * sk.get_bone_global_pose(la).origin
		pole = e0 - (s0 + hg.origin) * 0.5
		super()

func _rest_hands(p: Dictionary):
	if "--handsink" in OS.get_cmdline_user_args(): return
	var sk: Skeleton3D = p.sk; var th := []; var c: Vector3 = b2g([0.0, 0.33, 0.33]); var nm := []
	for mi: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		if (p.root as Node).is_ancestor_of(mi) or (ppl.has("mio") and (ppl.mio.root as Node).is_ancestor_of(mi)): continue
		if mi.mesh == null: continue
		var bb := mi.global_transform * mi.get_aabb()
		if bb.end.y < c.y - 0.05 or bb.end.y > c.y + 0.10 or absf(bb.get_center().x - c.x) > 0.8 or absf(bb.get_center().z - c.z) > 0.6: continue
		if bb.size.y > 0.4: continue
		th.append(mi); nm.append("%s %.3f" % [mi.name, bb.end.y])
	print("RESTHANDS on ", nm)
	for sd in ["l", "r"]:
		var rh := RestHand.new(); rh.side = sd; rh.things = th; rh.name = "rest_" + sd; sk.add_child(rh)

# 2026-12-25（ユーザー、試作360 #37「澪の手が身体にめり込む」）: the forms rest her hands on her lap, but her back is then rounded, turned
# and tipped (MIO_SIT), and her arms went with it, the hands down through her thighs. They are held where the form has them
var lap_iks: Array = []
var lap_at := {}               # side -> [[wrist, hand's way] lying open, closed]
func _lap_hands(p: Dictionary):
	var sk: Skeleton3D = p.sk
	if not (p.forms as Dictionary).has("fist"): return
	for side in ["l", "r"]: lap_at[side] = []
	for f in ["lap", "fist"]:
		_set_form_pose(p, f, f, 1.0); sk.force_update_all_bone_transforms()
		for side in ["l", "r"]:
			var g := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("hand_" + side))
			lap_at[side].append([g.origin + Vector3(0, 0.003, 0), g.basis.orthonormalized(), (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("lowerarm_" + side))).origin])
	_set_form_pose(p, "lap", "lap", 1.0)
	sk.force_update_all_bone_transforms()
	for side in ["l", "r"]:
		var th := TableHand.new(); th.side = side; th.name = "lap_" + side; th.w = 1.0; sk.add_child(th); lap_iks.append(th)
		var gu := sk.get_bone_global_pose(sk.find_bone("upperarm_" + side)); var gl := sk.get_bone_global_pose(sk.find_bone("lowerarm_" + side)).origin
		th.hinge = gu.basis.orthonormalized().inverse() * (gl - gu.origin).cross(sk.get_bone_global_pose(sk.find_bone("hand_" + side)).origin - gl).normalized()
	_good_hands(p)
	_lap_tick(0.0)
	_armpits(p)

# 2027-01-01: with her elbows out from her sides a pinhole stood open under each arm, between two edges of the scanned sweater, and the
# light on the wall came through it: a white dot in the cloth. A little of the same wool behind it
func _armpits(p: Dictionary):
	var sk: Skeleton3D = p.sk; var bi := sk.find_bone("spine_03"); var body := (p.root as Node).find_child("mio_body", true, false) as MeshInstance3D
	if bi < 0 or body == null or not body.mesh.surface_get_material(0) is BaseMaterial3D: print("STORY interview armpits: no cloth"); return
	var arr := body.mesh.surface_get_arrays(0); var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]; var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var m: BaseMaterial3D = body.mesh.surface_get_material(0).duplicate(); var bi_ := 0; var bd := INF
	for i in vs.size():
		var d := vs[i].distance_to(Vector3(0.0, 0.62, 0.57))
		if d < bd: bd = d; bi_ = i
	m.uv1_scale = Vector3.ZERO; m.uv1_offset = Vector3(uv[bi_].x, uv[bi_].y, 0.0); m.normal_enabled = false
	var g := (sk.global_transform * sk.get_bone_global_pose(bi)).affine_inverse()
	var ba := BoneAttachment3D.new(); ba.name = "armpits"; ba.bone_idx = bi; sk.add_child(ba)
	for sg in [-1.0, 1.0]:
		var e := MeshInstance3D.new(); var sp := SphereMesh.new(); sp.radius = 1.0; sp.height = 2.0; sp.radial_segments = 16; sp.rings = 8; e.mesh = sp; e.material_override = m; e.layers = body.layers; e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ba.add_child(e); e.transform = g * Transform3D(Basis().scaled(Vector3(0.016, 0.055, 0.020)), Vector3(0.128 * sg, 0.615, _ivarg("--pitz=", 0.665)))

# 2026-12-29（ユーザー、版381 #34「証言のシーン、澪の手がずっと変」）: laphands.gd. --oldhands: the baked ones
var lap_h: Node3D = null
func _good_hands(p: Dictionary):
	if "--oldhands" in OS.get_cmdline_user_args(): return
	var old: MeshInstance3D = null; var skirt: MeshInstance3D = null
	for mi: MeshInstance3D in (p.root as Node).find_children("*", "MeshInstance3D", true, false):
		if String(mi.name).begins_with("mio_hands"): old = mi
		elif String(mi.name).begins_with("mio_skirt"): skirt = mi
	if old == null: return
	lap_h = load("res://scripts/laphands.gd").new(); lap_h.top_level = true; (p.root as Node).add_child(lap_h); lap_h.global_transform = Transform3D()
	if not lap_h.make(old, HAND_K): lap_h.queue_free(); lap_h = null; return
	old.visible = false
	var a: Vector3 = lap_at.r[0][0]; var b: Vector3 = lap_at.l[0][0]
	var right := a - b; right.y = 0.0; right = right.normalized()
	(p.sk as Skeleton3D).force_update_all_bone_transforms()
	var lsk := p.sk as Skeleton3D
	for sd in ["l", "r"]:
		var sh: Vector3 = lsk.global_transform * lsk.get_bone_global_pose(lsk.find_bone("upperarm_" + sd)).origin
		var elb: Vector3 = lsk.global_transform * lsk.get_bone_global_pose(lsk.find_bone("lowerarm_" + sd)).origin
		var ha: Vector3 = lsk.global_transform * lsk.get_bone_global_pose(lsk.find_bone("hand_" + sd)).origin
		lap_h.arm[sd] = [sh, sh.distance_to(elb), elb.distance_to(ha)]
	lap_h.lay((a + b) * 0.5, Vector3.UP.cross(right), right, skirt, {"r": lap_at.r[0][2], "l": lap_at.l[0][2]})
	print("LAPELBOW ", lap_at.r[0][2], lap_at.l[0][2])

func _lap_tick(fist: float):
	if lap_h: lap_h.close(smoothstep(0.0, 1.0, fist))
	if "--armdbg" in OS.get_cmdline_user_args() and lap_h and not lap_iks.is_empty() and lap_iks[0].said > 5.0:   # the wrist: the hand against its own forearm, in her plan and as the front cut (17 deg down) sees it
		for ik in lap_iks:
			if ik.fore == Vector3.ZERO or ik.told: continue
			ik.told = true; var sg := 1.0 if ik.side == "r" else -1.0; var hw: Array = lap_h.hand_way[ik.side]; var hf: Vector3 = hw[0]; var up := Vector3(0.0, 1.0, 0.0)
			var pl := func(v: Vector3): return rad_to_deg(atan2(-v.x * sg, -v.z))
			var sc := func(v: Vector3): return rad_to_deg(atan2(-v.x * sg, -v.y * cos(0.3) - v.z * sin(0.3)))
			print("WRIST %s plan: fore %.0f hand %.0f | seen from the front: fore %.0f hand %.0f | back of the hand outward %.0f | bend down %.0f" % [ik.side, pl.call(ik.fore), pl.call(hf), sc.call(ik.fore), sc.call(hf), rad_to_deg(asin(clampf((hw[1] as Vector3).dot(Vector3.RIGHT) * sg, -1, 1))), rad_to_deg(asin(-hf.normalized().y) - asin(-(ik.fore as Vector3).normalized().y))])
	for ik in lap_iks:
		var a: Array = lap_at[ik.side][0]; var b: Array = lap_at[ik.side][1]
		ik.target = (a[0] as Vector3).lerp(b[0], fist); ik.turn = (a[1] as Basis).slerp(b[1], fist)
		if lap_h: ik.target = lap_h.wrist[ik.side]
		ik.pole = (a[2] as Vector3) - (ik.target as Vector3) + Vector3(0, -0.2, 0)
		if lap_h: ik.pole = lap_h.pole[ik.side]

func _table_hands(p: Dictionary):
	var sk: Skeleton3D = p.sk
	for side in ["l", "r"]:
		if sk.find_bone("upperarm_" + side) < 0 or sk.find_bone("hand_" + side) < 0: return
		var th := TableHand.new(); th.side = side
		th.target = b2g(TABLE_HANDS[side])
		th.pole = b2g([-0.5 if side == "l" else 0.5, -0.4, -0.7])   # elbows out to the side and down
		sk.add_child(th)
		table_iks.append(th)

# 試作297（赤字 #28「このへんが気になる」, circled: the two points where the cardigan meets the white collar by the neck):
# the generated cardigan stands up in two little navy ears at the collar's outer corners (|x| 3.5–10 cm, up to 1.274 m
# in the rest form while the collar's top is at about 1.255). They are pressed down to the collar's height here, on
# the body's own vertices (bind space: glTF y-up), before anything poses it.
var COLLAR_FIX := 1.0
func _collar_fix(root: Node):
	for mi in root.find_children("kikite_body*", "MeshInstance3D", true, false):
		var am := (mi as MeshInstance3D).mesh as ArrayMesh
		if am == null: continue
		var nm := ArrayMesh.new(); var moved := 0
		for si in am.get_surface_count():
			var arr := am.surface_get_arrays(si)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var top := am.get_aabb().end.y; var c0 := top - 0.024   # the ears' tips are the body's top; the collar's top 2.4 cm under (3 cm bared the neck's foot)
			for i in v.size():
				var q := v[i]
				var ax := absf(q.x)
				if q.y > c0 and ax > 0.032 and ax < 0.11:
					var w := clampf((ax - 0.032) / 0.012, 0.0, 1.0) * clampf((0.11 - ax) / 0.015, 0.0, 1.0) * COLLAR_FIX
					v[i] = Vector3(q.x, lerpf(q.y, c0 + (q.y - c0) * 0.15, w), q.z); moved += 1
			arr[Mesh.ARRAY_VERTEX] = v
			var bs := am.surface_get_blend_shape_arrays(si)
			nm.add_surface_from_arrays(am.surface_get_primitive_type(si), arr, bs, {}, am.surface_get_format(si) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
			nm.surface_set_material(si, am.surface_get_material(si))
		(mi as MeshInstance3D).mesh = nm
		print("COLLAR_FIX moved ", moved)

# 2026-12-02（ユーザー「証言の聞き手の首の付け根に、継ぎ目が見える」、仕上げからいまへ）: the head's neck (Tripo) ends 2 cm above
# the body's, and between them the body's own neck stump showed, flat and a shade off, with a line across. The head's neck is
# carried down into the collar (its lowest 3.5 cm stretched down by NECK_EXT): it is a little wider than the stump and covers it
var NECK_EXT := 0.035
var NECK_BAND := 0.025   # the band above the neck's lowest point that is carried down (the front ends higher, under the chin)
func _neck_ext(root: Node):
	for mi in root.find_children("kikite_head*", "MeshInstance3D", true, false):
		var am := (mi as MeshInstance3D).mesh as ArrayMesh
		if am == null: continue
		var nm := ArrayMesh.new(); var moved := 0
		var b := am.get_aabb().position.y
		# the neck's end is not level (higher in front, under the chin): its own lowest point round the neck, in 24 sectors
		var cx := 0.0; var cz := 0.0; var n := 0
		var all: Array = []
		for si in am.get_surface_count():
			var vv: PackedVector3Array = am.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]; all.append(vv)
			for q in vv: if q.y < b + 0.01: cx += q.x; cz += q.z; n += 1
		cx /= maxf(n, 1); cz /= maxf(n, 1)
		var lo := []; lo.resize(24); lo.fill(INF)
		for vv in all:
			for q in vv:
				if q.y > b + 0.08 or Vector2(q.x - cx, q.z - cz).length() > 0.075: continue
				var s := int(fposmod(atan2(q.x - cx, q.z - cz), TAU) / TAU * 24.0) % 24
				lo[s] = minf(lo[s], q.y)
		for si in am.get_surface_count():
			var arr := am.surface_get_arrays(si)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			for i in v.size():
				var q := v[i]
				if q.y > b + 0.08 or Vector2(q.x - cx, q.z - cz).length() > 0.075: continue
				var s := int(fposmod(atan2(q.x - cx, q.z - cz), TAU) / TAU * 24.0) % 24
				var h := q.y - float(lo[s])
				if h < NECK_BAND:
					var k := clampf(1.0 - h / NECK_BAND, 0.0, 1.0); k = k * k * (3.0 - 2.0 * k)
					v[i] = Vector3(q.x, q.y - (NECK_EXT + float(lo[s]) - b) * k, q.z); moved += 1   # each sector's end down to one level, NECK_EXT under the lowest
			arr[Mesh.ARRAY_VERTEX] = v
			var bs := am.surface_get_blend_shape_arrays(si)
			nm.add_surface_from_arrays(am.surface_get_primitive_type(si), arr, bs, {}, am.surface_get_format(si) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
			nm.surface_set_material(si, am.surface_get_material(si))
		(mi as MeshInstance3D).mesh = nm
		print("NECK_EXT moved ", moved, " centre ", cx, ",", cz)
		# which way is the front: the chin stands out from the neck's axis
		var fz := 0.0; var fn := 0; var nf := -INF
		for vv in all:
			for q in vv:
				if q.y > b + 0.09 and q.y < b + 0.13 and absf(q.x - cx) < 0.03: fz += q.z - cz; fn += 1
		var sg := signf(fz) if fn > 0 else 1.0
		for vv in all:
			for q in vv:
				if q.y < b + 0.03 and absf(q.x - cx) < 0.02: nf = maxf(nf, (q.z - cz) * sg)   # the neck's front
		if PLATE > 0.0: _plate_down(root, cx, cz, sg, nf, b)
		if STUMP_K < 1.0: _stump_in(root, cx, cz, b)

# 2026-12-02: the plate under the chin is the body's own neck front (skin, 3 cm tall, its top 1–2 cm over the collar's
# edge), standing 6 cm in front of the head's neck: the stroke form bends the head down and back off it, and it shows bare.
# Pressed down into the collar's opening (only what is in front of the head's neck and between the collar's points)
var PLATE := 1.0
var PLATE_Y := 0.018   # the plate is pressed down to this far under the head's neck end (bind space)
var PLATE_X := 0.05
func _plate_down(root: Node, cx: float, cz: float, sg: float, nf: float, hb: float):
	for mi in root.find_children("kikite_body*", "MeshInstance3D", true, false):
		var am := (mi as MeshInstance3D).mesh as ArrayMesh
		if am == null: continue
		var nm := ArrayMesh.new(); var moved := 0
		var y0 := hb - PLATE_Y
		for si in am.get_surface_count():
			var arr := am.surface_get_arrays(si)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			for i in v.size():
				var q := v[i]
				if q.y <= y0 or (q.z - cz) * sg < nf + 0.005: continue
				var ax := absf(q.x - cx)
				if ax > PLATE_X: continue
				var w := clampf((PLATE_X - ax) / 0.012, 0.0, 1.0) * clampf(((q.z - cz) * sg - nf - 0.005) / 0.01, 0.0, 1.0) * PLATE
				v[i] = Vector3(q.x, lerpf(q.y, y0 + (q.y - y0) * 0.1, w), q.z); moved += 1
			arr[Mesh.ARRAY_VERTEX] = v
			var bs := am.surface_get_blend_shape_arrays(si)
			nm.add_surface_from_arrays(am.surface_get_primitive_type(si), arr, bs, {}, am.surface_get_format(si) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
			nm.surface_set_material(si, am.surface_get_material(si))
		(mi as MeshInstance3D).mesh = nm
		print("PLATE moved ", moved, " sg ", sg, " nf ", nf, " y0 ", y0, " body top ", am.get_aabb().end.y)

# the body's own neck stump stood a little proud of the head's neck in front (a flat plate under the chin, with a pale line
# across): drawn in toward the neck's axis, under the head's neck, it is hidden
var STUMP_K := 1.0   # off (1.0): it did not reach the plate; --stump=k,y,r for checks
func _stump_in(root: Node, cx: float, cz: float, hb: float):
	for mi in root.find_children("kikite_body*", "MeshInstance3D", true, false):
		var am := (mi as MeshInstance3D).mesh as ArrayMesh
		if am == null: continue
		var nm := ArrayMesh.new(); var moved := 0
		for si in am.get_surface_count():
			var arr := am.surface_get_arrays(si)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			for i in v.size():
				var q := v[i]
				var r := Vector2(q.x - cx, q.z - cz)
				if q.y > hb - STUMP_Y and r.length() < STUMP_R:
					var k := clampf((q.y - (hb - STUMP_Y)) / 0.01, 0.0, 1.0)
					var r2 := r * lerpf(1.0, STUMP_K, k)
					v[i] = Vector3(cx + r2.x, q.y, cz + r2.y); moved += 1
			arr[Mesh.ARRAY_VERTEX] = v
			var bs := am.surface_get_blend_shape_arrays(si)
			nm.add_surface_from_arrays(am.surface_get_primitive_type(si), arr, bs, {}, am.surface_get_format(si) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
			nm.surface_set_material(si, am.surface_get_material(si))
		(mi as MeshInstance3D).mesh = nm
		print("STUMP_IN moved ", moved)
# 2026-12-27（採点 90点2回目「聞き手の襟が割れた紙に見える」）: the generated blouse collar is a few flat plates set at angles, each
# lit as its own tone, with cracks drawn between them in the texture and its normal map. Its white points take one round normal (out from the
# neck, and up), and where a point has only white round it, one clean spot of the cloth: a plain band of white cotton
const SOFT_Y := 0.075; const SOFT_R := 0.115
func _collar_soft(root: Node):
	for mi: MeshInstance3D in root.find_children("kikite_body*", "MeshInstance3D", true, false):
		var am := mi.mesh as ArrayMesh
		if am == null: continue
		var top := am.get_aabb().end.y; var nm := ArrayMesh.new(); var soft := 0; var plain := 0
		for si in am.get_surface_count():
			var arr := am.surface_get_arrays(si)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]; var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]; var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			var bm := mi.get_active_material(si) as BaseMaterial3D
			var near := PackedInt32Array(); var cx := 0.0; var cz := 0.0
			for i in v.size():
				if v[i].y > top - SOFT_Y and absf(v[i].x) < SOFT_R: near.append(i); cx += v[i].x; cz += v[i].z
			if bm and bm.albedo_texture and near.size() > 20:
				cx /= near.size(); cz /= near.size()
				var im := bm.albedo_texture.get_image()
				if im.is_compressed(): im.decompress()
				var white := PackedByteArray(); white.resize(v.size()); var W := im.get_width(); var H := im.get_height()
				var best := -1; var bv := 0.0
				for i in near:
					var c := im.get_pixel(clampi(int(fposmod(uv[i].x, 1.0) * W), 0, W - 1), clampi(int(fposmod(uv[i].y, 1.0) * H), 0, H - 1))
					if c.v > 0.30 and c.s < 0.24:   # (the skin of the neck's stump is warmer, the cardigan dark)
						white[i] = 1
						if c.v > bv and c.v < 0.93: bv = c.v; best = i
				var inner := white.duplicate()
				for t in range(0, idx.size(), 3):
					if white[idx[t]] + white[idx[t + 1]] + white[idx[t + 2]] < 3: for k in 3: inner[idx[t + k]] = 0
				for i in near:
					if white[i] == 0: continue
					var r := Vector3(v[i].x - cx, 0.0, v[i].z - cz).normalized()
					n[i] = (r + Vector3.UP * 0.55 + n[i] * 0.12).normalized(); soft += 1
					if inner[i] and best >= 0: uv[i] = uv[best]; plain += 1
				arr[Mesh.ARRAY_NORMAL] = n; arr[Mesh.ARRAY_TEX_UV] = uv
			nm.add_surface_from_arrays(am.surface_get_primitive_type(si), arr, am.surface_get_blend_shape_arrays(si), {}, am.surface_get_format(si) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
			nm.surface_set_material(si, am.surface_get_material(si))
		mi.mesh = nm
		print("COLLAR_SOFT %d plain %d top %.3f" % [soft, plain, top])

# 2026-12-28（採点 版380「聞き手の襟が、破れた紙に見える」。3人とも）: the generated blouse was a heap of small plates with holes and dark knots
# between them, and no light or colour made them one cloth. What stands inside the cardigan's neck is taken away (its plates, the
# body's own neck stump, the knots of hair) and one blouse is sewn in: from under the cardigan's rim up to the neck, and
# a round collar turned down on it, its two fronts rounded off where they meet. Skinned as the cloth it takes the place of (--oldcollar)
const COLLAR_C := Vector3(0.0, 0.0, -0.912)
const COLLAR_NECK := Vector3(0.0, 0.0, -0.940)
# the cardigan's rim round that centre, every 10 degrees from the front to her left (bind space): radius, height
const RIM_R := [0.073, 0.074, 0.075, 0.078, 0.078, 0.076, 0.075, 0.076, 0.077, 0.079, 0.082, 0.081, 0.079, 0.074, 0.073, 0.072, 0.075, 0.080, 0.084, 0.080, 0.075, 0.072, 0.072, 0.073, 0.078, 0.077, 0.077, 0.081, 0.079, 0.077, 0.077, 0.079, 0.077, 0.079, 0.078, 0.076]
const RIM_Y := [0.757, 0.757, 0.758, 0.762, 0.767, 0.772, 0.778, 0.785, 0.792, 0.798, 0.801, 0.802, 0.803, 0.804, 0.805, 0.806, 0.806, 0.805, 0.804, 0.805, 0.806, 0.806, 0.805, 0.804, 0.802, 0.802, 0.801, 0.798, 0.791, 0.783, 0.775, 0.768, 0.763, 0.760, 0.757, 0.756]
static func _ring(a: Array, th: float) -> float:   # smoothed over its neighbours
	var f := fposmod(th / TAU, 1.0) * a.size(); var i := int(f); var k := f - i; var r := 0.0; var w := 0.0
	for j in range(-2, 4):
		var g := exp(-pow(j - k, 2) / 2.0); r += float(a[posmod(i + j, a.size())]) * g; w += g
	return r / w

func _new_collar(root: Node):
	var t0 := Time.get_ticks_msec()
	for mi: MeshInstance3D in root.find_children("kikite_body*", "MeshInstance3D", true, false):
		var am := mi.mesh as ArrayMesh
		if am == null: continue
		var nm := ArrayMesh.new(); var gone := 0
		var bv := PackedVector3Array(); var bb := PackedInt32Array(); var bw := PackedFloat32Array(); var per := 4
		for si in am.get_surface_count():
			var arr := am.surface_get_arrays(si)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]; var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]; var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			var bm := mi.get_active_material(si) as BaseMaterial3D; var im: Image = null
			if bm and bm.albedo_texture:
				im = bm.albedo_texture.get_image()
				if im.is_compressed(): im.decompress()
			var cut := PackedByteArray(); cut.resize(v.size()); var knot := PackedByteArray(); knot.resize(v.size()); var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			per = arr[Mesh.ARRAY_BONES].size() / v.size()
			for i in v.size():
				var q := v[i] - COLLAR_C
				if v[i].y < 0.70 or Vector2(q.x, q.z).length() > 0.13: continue
				bv.append(v[i]); bb.append_array(arr[Mesh.ARRAY_BONES].slice(i * per, i * per + per)); bw.append_array(arr[Mesh.ARRAY_WEIGHTS].slice(i * per, i * per + per))
				var c := Color(0.1, 0.1, 0.3)
				if im: c = im.get_pixel(clampi(int(fposmod(uv[i].x, 1.0) * im.get_width()), 0, im.get_width() - 1), clampi(int(fposmod(uv[i].y, 1.0) * im.get_height()), 0, im.get_height() - 1))
				var navy := c.b > c.r * 1.12 and c.v < 0.55 and c.s > 0.15
				var th := atan2(q.x, q.z)
				if not navy and v[i].y > _ring(RIM_Y, th) - 0.03 and Vector2(q.x, q.z).length() < _ring(RIM_R, th) + (0.004 if c.v > 0.3 else 0.03): cut[i] = 1
				elif v[i].y > _ring(RIM_Y, th) - 0.05:
					if not navy: knot[i] = 1   # what is left of them on the shoulders: made the cardigan's own cloth, below
					var dr := Vector3(q.x, 0.0, q.z).normalized()
					n[i] = n[i].lerp((dr * 0.7 + Vector3.UP * 0.7).normalized(), 0.75 * smoothstep(0.05, 0.03, _ring(RIM_Y, th) - v[i].y) * smoothstep(0.13, 0.11, Vector2(q.x, q.z).length())).normalized()
			var keep := PackedInt32Array(); var plain := PackedInt32Array()
			for t in range(0, idx.size(), 3):
				if cut[idx[t]] + cut[idx[t + 1]] + cut[idx[t + 2]] >= 2: gone += 1; continue
				var into := plain if knot[idx[t]] + knot[idx[t + 1]] + knot[idx[t + 2]] > 0 else keep
				into.append(idx[t]); into.append(idx[t + 1]); into.append(idx[t + 2])
				if knot[idx[t]] + knot[idx[t + 1]] + knot[idx[t + 2]] > 0: plain = into
				else: keep = into
			if keep.is_empty(): continue
			arr[Mesh.ARRAY_INDEX] = keep; arr[Mesh.ARRAY_NORMAL] = n
			nm.add_surface_from_arrays(am.surface_get_primitive_type(si), arr, am.surface_get_blend_shape_arrays(si), {}, am.surface_get_format(si) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
			nm.surface_set_material(nm.get_surface_count() - 1, am.surface_get_material(si))
			if not plain.is_empty():
				arr[Mesh.ARRAY_INDEX] = plain
				nm.add_surface_from_arrays(am.surface_get_primitive_type(si), arr, am.surface_get_blend_shape_arrays(si), {}, am.surface_get_format(si) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
				var pm := StandardMaterial3D.new(); pm.albedo_color = Color(0.25, 0.29, 0.42); pm.roughness = 0.9; pm.cull_mode = BaseMaterial3D.CULL_DISABLED
				nm.surface_set_material(nm.get_surface_count() - 1, pm)
		if bv.size() < 100: continue
		mi.mesh = nm
		_sew(mi, bv, bb, bw, per)
		print("NEW_COLLAR cut ", gone, " near ", bv.size(), " in ", Time.get_ticks_msec() - t0, " ms")

func _sew(mi: MeshInstance3D, bv: PackedVector3Array, bb: PackedInt32Array, bw: PackedFloat32Array, per: int):
	const N := 96
	const FALL := 0.0026   # the turned-down collar's thickness
	var rows := []; var tones := []; var at_u := []
	for k in 25: at_u.append(k / 24.0)   # 0 at the cardigan's rim, 1 at the fold by the neck
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if per == 8: st.set_skin_weight_count(SurfaceTool.SKIN_8_WEIGHTS)
	for j in N:
		var th := TAU * j / N; var dir := Vector3(sin(th), 0.0, cos(th))
		var rr := _ring(RIM_R, th); var ry := _ring(RIM_Y, th)
		var rim := COLLAR_C + dir * (rr - 0.001) + Vector3.UP * (ry - 0.003)
		var front := 0.5 + 0.5 * cos(th)   # 1 at the front, 0 at the back
		var neck := COLLAR_NECK + Vector3(dir.x * 0.050, lerpf(0.829, 0.786, front), dir.z * 0.054)
		var out := (rim - neck); out.y = 0.0; out = out.normalized() if out.length() > 0.002 else dir
		var row := [COLLAR_C + dir * (rr + 0.004) + Vector3.UP * (ry - 0.028), COLLAR_C + dir * (rr + 0.001) + Vector3.UP * (ry - 0.014)]; var tone := [0.4, 0.4]
		var ad := absf(wrapf(th, -PI, PI))
		var edge := 0.16   # how near the rim the collar's edge comes; at the front the two halves round off up to the neck
		var o := clampf((ad - 0.05) / 0.42, 0.0, 1.0); edge = lerpf(1.02, 0.16, sqrt(1.0 - (1.0 - o) * (1.0 - o)))
		for u: float in at_u:
			var p := rim.lerp(neck, u); p.y = lerpf(rim.y, neck.y, u * u * 0.45 + u * 0.55)   # it rises more steeply near the neck
			var up := (Vector3.UP * 0.8 + out * 0.6).normalized()
			p += up * FALL * smoothstep(edge - 0.02, edge + 0.02, u) * (1.0 + 0.8 * sin(clampf((u - edge) / maxf(1.0 - edge, 0.05), 0.0, 1.0) * PI))   # a little full between its edge and the fold
			row.append(p); tone.append((1.0 - 0.8 * exp(-pow((u - edge + 0.035) / 0.035, 2))) * lerpf(0.35, 1.0, smoothstep(0.0, 0.16, u)))   # the shadow its edge lays on the blouse, and the cardigan's
		row.append(neck + Vector3.UP * 0.0032 - out * 0.0012); row.append(neck + Vector3.UP * 0.0015 - out * 0.0034); row.append(neck - Vector3.UP * 0.012 - out * 0.004)
		for q in 3: tone.append([1.0, 0.7, 0.35][q])
		rows.append(row); tones.append(tone)
	var M: int = rows[0].size()
	# the bones: of the six nearest points of what was there, taken at 24 x 6 places of the cloth and shared out between them
	var CJ := 24; var CK := 6; var node := []
	for j in CJ:
		for k in CK:
			var p: Vector3 = rows[j * N / CJ][k * (M - 1) / (CK - 1)]; var best := []
			for i in bv.size():
				var d := bv[i].distance_squared_to(p)
				if best.size() < 6 or d < best[-1][0]:
					best.append([d, i]); best.sort_custom(func(x, y): return x[0] < y[0])
					if best.size() > 6: best.pop_back()
			var acc := {}; var s := 0.0
			for e in best:
				var g := 1.0 / (sqrt(e[0]) + 0.004); s += g
				for q in per: acc[bb[e[1] * per + q]] = float(acc.get(bb[e[1] * per + q], 0.0)) + bw[e[1] * per + q] * g
			for q in acc: acc[q] /= s
			node.append(acc)
	for j in N:
		for k in M:
			var fj := float(j) * CJ / N; var fk := float(k) * (CK - 1) / (M - 1); var j0 := int(fj); var k0 := mini(int(fk), CK - 2); var acc := {}; var s := 0.0
			for c in [[0, 0], [0, 1], [1, 0], [1, 1]]:
				var g: float = (fj - j0 if c[0] else 1.0 - fj + j0) * (fk - k0 if c[1] else 1.0 - fk + k0)
				var nd: Dictionary = node[((j0 + c[0]) % CJ) * CK + k0 + c[1]]
				for q in nd: acc[q] = float(acc.get(q, 0.0)) + float(nd[q]) * g
			var ks := acc.keys(); ks.sort_custom(func(x, y): return acc[x] > acc[y]); ks = ks.slice(0, per)
			for q in ks: s += acc[q]
			var ob := PackedInt32Array(); var ow := PackedFloat32Array()
			for q in per: ob.append(ks[q] if q < ks.size() else 0); ow.append(acc[ks[q]] / s if q < ks.size() else 0.0)
			var tn: float = tones[j][k]
			st.set_bones(ob); st.set_weights(ow); st.set_color(Color(tn, tn, tn)); st.set_smooth_group(0); st.add_vertex(rows[j][k])
	for j in N:
		for k in M - 1:
			var a := j * M + k; var b := ((j + 1) % N) * M + k
			for q in [a, b, a + 1, b, b + 1, a + 1]: st.add_index(q)
	st.generate_normals()
	var m := StandardMaterial3D.new(); m.albedo_color = Color(0.72, 0.72, 0.71); m.vertex_color_use_as_albedo = true; m.roughness = 0.95; m.metallic_specular = 0.2; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var c := MeshInstance3D.new(); c.name = "kikite_blouse"; c.mesh = st.commit(); c.material_override = m; c.skin = mi.skin; c.layers = mi.layers
	mi.get_parent().add_child(c); c.transform = mi.transform; c.skeleton = c.get_path_to(mi.get_node(mi.skeleton)) if mi.has_node(mi.skeleton) else mi.skeleton

func _neck_dbg(root: Node):   # check only: head green, body red, the back patch blue
	for mi in root.find_children("kikite_*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		for si in m.mesh.get_surface_count():
			var c := Color(0, .8, 0) if m.name.begins_with("kikite_head") else (Color(.8, 0, 0) if si == 0 else Color(0, 0, .9))
			if not (m.name.begins_with("kikite_head") or m.name.begins_with("kikite_body")): continue
			var sm := StandardMaterial3D.new(); sm.albedo_color = c; sm.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.set_surface_override_material(si, sm)
var STUMP_Y := 0.035   # from this far under the head's neck end
var STUMP_R := 0.062

func _person(key: String, file: String, rest_form: String, facing: float) -> Dictionary:
	var root: Node3D = (load(A + file) as PackedScene).instantiate(); add_child(root)
	_two_sided(root)
	if key == "kikite" and COLLAR_FIX > 0.0: _collar_fix(root)
	if key == "kikite" and NECK_EXT > 0.0: _neck_ext(root)
	if key == "kikite":
		if "--oldcollar" in OS.get_cmdline_user_args(): _collar_soft(root)
		else: _new_collar(root)
	if key == "kikite" and "--neckdbg" in OS.get_cmdline_user_args(): _neck_dbg(root)
	var sk: Skeleton3D = root.find_children("*", "Skeleton3D", true, false)[0]
	var ap: AnimationPlayer = root.find_children("*", "AnimationPlayer", true, false)[0]
	var forms := {}
	for an in ap.get_animation_list():
		var a: Animation = ap.get_animation(an)
		var f := {}
		for t in a.get_track_count():
			var bi := sk.find_bone(String(a.track_get_path(t).get_concatenated_subnames()))
			if bi < 0 or a.track_get_key_count(t) == 0: continue
			var ent: Dictionary = f.get(bi, {})
			match a.track_get_type(t):
				Animation.TYPE_POSITION_3D: ent["p"] = a.track_get_key_value(t, 0)
				Animation.TYPE_ROTATION_3D: ent["r"] = a.track_get_key_value(t, 0)
			f[bi] = ent
		forms[String(an)] = f
	ap.stop(); ap.get_parent().remove_child(ap); ap.queue_free()
	var p := {"key": key, "root": root, "sk": sk, "forms": forms, "from": rest_form, "to": rest_form, "k": 1.0, "dur": 0.9,
		"facing": facing, "axes": {}, "bones": {}, "breath": 0.0, "look": Vector2.ZERO, "look_to": Vector2.ZERO,
		"nod": -1.0, "pen": "", "pen_t": 0.0, "fist": 0.0, "fist_to": 0.0, "seed": randf() * 100.0, "tense": 0.0}
	for b in ["spine_01", "spine_02", "spine_03", "neck_01", "head", "clavicle_l", "clavicle_r", "hand_l", "hand_r", "lowerarm_l", "lowerarm_r", "upperarm_l", "upperarm_r"]:
		p.bones[b] = sk.find_bone(b)
	# the bones' local axes for the world's lateral, up and facing, measured once in the resting form
	_set_form_pose(p, rest_form, rest_form, 1.0)
	sk.force_update_all_bone_transforms()
	for b in p.bones:
		var bi: int = p.bones[b]
		if bi < 0: continue
		var gb: Basis = (sk.global_transform.basis.orthonormalized() * sk.get_bone_global_pose(bi).basis.orthonormalized()).inverse()
		p.axes[bi] = [(gb * Vector3.RIGHT).normalized(), (gb * Vector3.UP).normalized(), (gb * Vector3(0, 0, facing)).normalized()]
	return p

var NECK_FIX := [14.0, 0.0, -10.0]   # (deg) the neck back up into the collar in the stroke form: pitch, yaw, roll; --neckfix=a,b,c
var MIO_SIT := [9.0, 12.0, 4.0, 5.0, -14.0, 3.0, 4.0]   # (deg) turned, rounded, over on one hip, the left shoulder, the head away, tipped, down; --miosit= for checks
var MIO_ADJ := [-4.0, 4.0, 3.0]   # clavicles about the facing axis (deg), neck and head up (deg); --mioadj=a,b,c for checks
func _mio_adj_args():
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--collarfix="): COLLAR_FIX = float(a.substr(12))
		if a.begins_with("--neckext="): NECK_EXT = float(a.substr(10))
		if a.begins_with("--neckband="): NECK_BAND = float(a.substr(11))
		if a.begins_with("--plate="): var pl_ = a.substr(8).split(","); PLATE = float(pl_[0]); PLATE_Y = float(pl_[1]); PLATE_X = float(pl_[2])
		if a.begins_with("--stump="): var st_ = a.substr(8).split(","); STUMP_K = float(st_[0]); STUMP_Y = float(st_[1]); STUMP_R = float(st_[2])
		if a.begins_with("--neckfix="): NECK_FIX = Array(a.substr(10).split(",")).map(func(v): return float(v))
		if a.begins_with("--miosit="): MIO_SIT = Array(a.substr(9).split(",")).map(func(v): return float(v))
		if a.begins_with("--mioadj="): MIO_ADJ = Array(a.substr(9).split(",")).map(func(v): return float(v))

func _form_bone(p: Dictionary, form: String, bi: int) -> Array:
	var f: Dictionary = p.forms.get(form, {})
	var sk: Skeleton3D = p.sk
	var rest := sk.get_bone_rest(bi)
	var e: Dictionary = f.get(bi, {})
	return [e.get("p", rest.origin), e.get("r", rest.basis.get_rotation_quaternion())]

func _set_form_pose(p: Dictionary, a: String, b: String, k: float, extra := {}):
	var sk: Skeleton3D = p.sk
	var e := k * k * (3.0 - 2.0 * k)
	for bi in sk.get_bone_count():
		var fa := _form_bone(p, a, bi); var fb := _form_bone(p, b, bi)
		var pos: Vector3 = (fa[0] as Vector3).lerp(fb[0], e)
		var rot: Quaternion = (fa[1] as Quaternion).slerp(fb[1], e)
		if extra.has(bi): rot = rot * (extra[bi] as Quaternion)
		sk.set_bone_pose_position(bi, pos); sk.set_bone_pose_rotation(bi, rot)

# a turn about a world axis (0 lateral, 1 up, 2 facing) of `deg`, added to what the bone already turns
func _turn(p: Dictionary, extra: Dictionary, bone: String, axis: int, deg: float):
	var bi: int = p.bones.get(bone, -1)
	if bi < 0 or absf(deg) < 0.0001: return
	var q := Quaternion((p.axes[bi][axis] as Vector3), deg_to_rad(deg))
	extra[bi] = (extra.get(bi, Quaternion.IDENTITY) as Quaternion) * q

static func _wob(t: float, s: float) -> float:
	# a slow drift: three sines that never line up
	return 0.55 * sin(t * 0.37 + s) + 0.3 * sin(t * 0.83 + s * 1.7) + 0.15 * sin(t * 1.9 + s * 0.3)

func _pose(p: Dictionary, dt: float):
	# the forms
	if p.k < 1.0: p.k = minf(1.0, float(p.k) + dt / float(p.dur))
	var t: float = t_scene + float(p.seed)
	var f: float = p.facing
	var x := {}
	# the breath: the chest rises and opens a little, the shoulders with it; the neck takes it back so the head stays
	var per: float = BREATH[p.key][0] * (1.0 - 0.25 * float(p.tense))
	p.breath = float(p.breath) + dt * TAU / per
	var br := sin(float(p.breath)) * float(BREATH[p.key][1]) * (1.0 + 0.4 * float(p.tense))
	_turn(p, x, "spine_02", 0, -f * 0.7 * br)
	_turn(p, x, "spine_03", 0, -f * 1.1 * br)
	_turn(p, x, "neck_01", 0, f * 1.4 * br)
	_turn(p, x, "clavicle_l", 2, 1.1 * br)
	_turn(p, x, "clavicle_r", 2, -1.1 * br)
	# the head: a slow drift, where it is looking (lerped), a nod
	p.look = (p.look as Vector2).lerp(p.look_to, 1.0 - exp(-dt * 3.0))
	var nod := 0.0
	if float(p.nod) >= 0.0:
		p.nod = float(p.nod) + dt
		nod = 6.0 * sin(PI * clampf(float(p.nod) / 0.75, 0.0, 1.0))
		if float(p.nod) > 0.75: p.nod = -1.0
	var pitch: float = 1.3 * _wob(t * 0.9, 1.0) + (p.look as Vector2).y + nod
	var yaw: float = 2.0 * _wob(t * 0.7, 4.0) + (p.look as Vector2).x
	_turn(p, x, "neck_01", 0, f * pitch * 0.35); _turn(p, x, "head", 0, f * pitch * 0.65)
	_turn(p, x, "neck_01", 1, yaw * 0.4); _turn(p, x, "head", 1, yaw * 0.6)
	_turn(p, x, "spine_01", 2, 0.6 * _wob(t * 0.5, 7.0))   # the weight shifting on the knees
	if p.key == "mio" or p.key == "kikite":
		# 試作297（赤字 #28: the shot is the interviewer's, q_聞き手_口元; both sit the same way, so both)（赤字 #28「このへんが気になる」: her shoulders' tops by the neck, and the collar under her chin): the shoulders
		# let down a little (the clip held them up into two points by the collar), the chin lifted off the collar
		_turn(p, x, "clavicle_l", 2, MIO_ADJ[0]); _turn(p, x, "clavicle_r", 2, -MIO_ADJ[0])
		_turn(p, x, "neck_01", 0, -f * MIO_ADJ[1]); _turn(p, x, "head", 0, -f * MIO_ADJ[2])
	if p.key == "mio" and not "--oldfront" in OS.get_cmdline_user_args():
		# 2026-12-23: and her body itself: both sides the same, bolt upright. She sits off her middle: her weight on one hip, her
		# back a little round, one shoulder forward and lower, her face down and away; it shifts, slowly, as she is asked
		var sl := MIO_SIT; var dr := 0.75 + 0.25 * _wob(t * 0.35, 2.0)
		_turn(p, x, "spine_01", 1, sl[0] * 0.5); _turn(p, x, "spine_02", 1, sl[0] * 0.3); _turn(p, x, "spine_03", 1, sl[0] * 0.2)
		_turn(p, x, "spine_01", 0, f * sl[1] * 0.25 * dr); _turn(p, x, "spine_02", 0, f * sl[1] * 0.40 * dr); _turn(p, x, "spine_03", 0, f * sl[1] * 0.35 * dr)
		_turn(p, x, "spine_01", 2, sl[2]); _turn(p, x, "spine_03", 2, -sl[2] * 1.5)
		_turn(p, x, "clavicle_l", 2, sl[3]); _turn(p, x, "clavicle_l", 1, -sl[3])
		_turn(p, x, "neck_01", 1, sl[4] * 0.4); _turn(p, x, "head", 1, sl[4] * 0.6); _turn(p, x, "neck_01", 2, sl[5]); _turn(p, x, "head", 0, f * sl[6])
	if p.key == "kikite":
		# 2026-11-29（ユーザー、試作300 #32「首と体が合ってない」、証言二の頭 a_聞き手_顎）: in the stroke form (her fingers on the tape)
		# the clip bends the neck far forward and to the side, out of the white collar: the neck's skin stood bare beside it. The
		# neck is held back up into the collar and the head takes the bend instead, so she still looks down at the tape
		var w := (float(p.k) if String(p.to) == "stroke" else 0.0) + ((1.0 - float(p.k)) if String(p.from) == "stroke" else 0.0)
		if w > 0.0:
			var nk := Vector3(NECK_FIX[0], NECK_FIX[1], NECK_FIX[2]) * w
			_turn(p, x, "neck_01", 0, -f * nk.x); _turn(p, x, "head", 0, f * nk.x)
			_turn(p, x, "neck_01", 2, -nk.z); _turn(p, x, "head", 2, nk.z)
			_turn(p, x, "neck_01", 1, -nk.y); _turn(p, x, "head", 1, nk.y)
	# the pen: writing is small turns of the wrist, a stop is the hand lifted off the page and held
	if String(p.pen) != "" and p.has("pen_hand"):
		p.pen_t = float(p.pen_t) + dt
		var hb := String(p.pen_hand); var lb := "lowerarm_" + hb.substr(5)
		if p.pen == "write":
			var w := float(p.pen_t)
			_turn(p, x, hb, 1, 4.0 * sin(w * TAU * 2.6) + 1.5 * sin(w * TAU * 0.7))
			_turn(p, x, hb, 0, f * 2.0 * absf(sin(w * TAU * 1.3)))
			_turn(p, x, lb, 1, 1.6 * sin(w * TAU * 0.45))
		elif p.pen == "stop":
			var up := clampf(float(p.pen_t) / 0.18, 0.0, 1.0)
			_turn(p, x, hb, 0, -f * 7.0 * up)
	# Mio's fist
	if p.key == "mio":
		p.fist = move_toward(float(p.fist), float(p.fist_to), dt / (0.35 if float(p.fist_to) > float(p.fist) else 1.6))
	if p.key == "mio":
		for ik in table_iks: (ik as TableHand).w = table_k * (1.0 - clampf(float(p.fist) * 2.0, 0.0, 1.0))
		if "--ikdbg" in OS.get_cmdline_user_args() and not table_iks.is_empty():
			var sk2: Skeleton3D = p.sk; var hb := sk2.find_bone("hand_l")
			print("IKDBG k=%.2f hand_l=%s target=%s active=%s" % [table_k, str(sk2.global_transform * sk2.get_bone_global_pose(hb).origin), str(b2g(TABLE_HANDS.l)), str((table_iks[0] as TableHand).w)])
	if p.key == "mio": _lap_tick(float(p.fist))
	if p.key == "mio" and float(p.fist) > 0.0:
		_set_form_pose(p, "lap", "fist", float(p.fist), x)
	else:
		_set_form_pose(p, p.from, p.to, p.k, x)
	if p.key == "kikite": _pencil_tick(p)

func _form(who: String, form: String, dur := 0.9):
	if not ppl.has(who): return
	var p: Dictionary = ppl[who]
	if not (p.forms as Dictionary).has(form): print("SCRIPT ERROR interview: no form ", who, " ", form); fails += 1; return
	if p.to == form and float(p.k) >= 1.0: return
	p.from = p.to if float(p.k) >= 0.5 else p.from
	p.to = form; p.k = 0.0; p.dur = dur
	if form != "write": p.pen = ""

# the pencil: in the write form it is in the writing hand (where the write file had it); otherwise it lies on the notebook
var pencil: Array = []
var pencil_rel: Array = []
var pencil_rest: Array = []
func _pencil(p: Dictionary):
	for n in (p.root as Node).find_children("kikite_pencil*", "MeshInstance3D", true, false): pencil.append(n)
	if pencil.is_empty(): return
	var sk: Skeleton3D = p.sk
	_set_form_pose(p, "write", "write", 1.0); sk.force_update_all_bone_transforms()
	var pg: Vector3 = (pencil[0] as Node3D).global_position
	var best := ""; var bd := 9.0
	for h in ["hand_l", "hand_r"]:
		var g: Vector3 = (sk.global_transform * sk.get_bone_global_pose(sk.find_bone(h))).origin
		if g.distance_to(pg) < bd: bd = g.distance_to(pg); best = h
	p.pen_hand = best
	var hg: Transform3D = sk.global_transform * sk.get_bone_global_pose(sk.find_bone(best))
	# lying on the notebook: the same pencil, its long axis turned flat and across the page
	var gw: Transform3D = (pencil[0] as Node3D).global_transform
	var ab: AABB = (pencil[0] as MeshInstance3D).get_aabb()
	var ax := Vector3.RIGHT if ab.size.x >= maxf(ab.size.y, ab.size.z) else (Vector3.UP if ab.size.y >= ab.size.z else Vector3.BACK)
	var L: Vector3 = (gw.basis * ax).normalized()
	var d := Vector3(cos(deg_to_rad(20.0)), 0.0, sin(deg_to_rad(20.0)))
	var grest := Transform3D(Basis(Quaternion(L, d)) * gw.basis, b2g([0.30, 0.47, 0.338]))
	# 2026-11-29（ユーザー、試作300 #25「紙と鉛筆の位置が合ってない」、証言一 ペン）: the writing hand's pencil came down just off the
	# notebook's near edge, writing on the table. The notebook is drawn up under the pencil's point (its point 4 cm inside the
	# page), the page staying under her other hand; the pencil, laid down, goes with it
	var pc: Vector3 = gw * ab.get_center(); var half: float = 0.5 * ab.size[ax.max_axis_index()] * (gw.basis * ax).length()
	var shift := _notebook_under(pc - L * half, pc + L * half)
	grest.origin += shift
	for n in pencil:
		var g := (n as Node3D).global_transform
		pencil_rel.append(hg.affine_inverse() * g)
		pencil_rest.append(grest * (gw.affine_inverse() * g))
	# 2026-12-25（ユーザー、試作360 #28「鉛筆が机にめり込んでいる」）: its height was one written number. It lies on what is under it: its lowest
	# point on the page's top
	page_top = -99.0
	for n in find_children("notebook*", "MeshInstance3D", true, false): page_top = maxf(page_top, ((n as Node3D).global_transform * (n as MeshInstance3D).get_aabb()).end.y)
	if page_top > -90.0:
		var low := _pencil_low(pencil_rest)
		print("IV pencil rest low %.4f page %.4f" % [low, page_top])
		for i in pencil_rest.size(): pencil_rest[i].origin.y += page_top + 0.0005 - low
	_set_form_pose(p, "seiza", "seiza", 1.0)

var page_top := -99.0
func _pencil_low(at: Array) -> float:
	var low := 99.0
	for i in pencil.size():
		var m := (pencil[i] as MeshInstance3D).mesh
		for sf in m.get_surface_count():
			for v in (m.surface_get_arrays(sf)[Mesh.ARRAY_VERTEX] as PackedVector3Array): low = minf(low, (at[i] * v).y)
	return low

# moves the notebook (and its pages) in its own plane so the lower of the two ends given is 4 cm inside it; returns the move
func _notebook_under(e0: Vector3, e1: Vector3) -> Vector3:
	var tip := e0 if e0.y < e1.y else e1
	var nb: MeshInstance3D = null; var parts := []
	for n in find_children("notebook*", "MeshInstance3D", true, false):
		parts.append(n)
		if String(n.name) == "notebook" or nb == null: nb = n
	if nb == null: print("IV no notebook"); return Vector3.ZERO
	var bb := nb.get_aabb(); var lt := nb.global_transform.affine_inverse() * tip
	var thin := bb.size.min_axis_index(); var mv := Vector3.ZERO; var m := float(_iv_arg("nbin", "0.04"))
	for a in 3:
		if a == thin: continue
		var lo := bb.position[a] + m; var hi := bb.end[a] - m
		if lt[a] < lo: mv[a] = lt[a] - lo
		elif lt[a] > hi: mv[a] = lt[a] - hi
	var g := nb.global_transform.basis * mv
	for n in parts: (n as Node3D).global_position += g
	print("IV notebook moved ", g, " tip ", tip)
	return g

func _iv_arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + k + "="): return a.substr(k.length() + 3)
	return d

func _pencil_tick(p: Dictionary):
	if pencil.is_empty(): return
	var held: bool = (p.to == "write" and float(p.k) > 0.5) or (p.from == "write" and float(p.k) < 0.5)
	var sk: Skeleton3D = p.sk
	var hg: Transform3D = sk.global_transform * sk.get_bone_global_pose(sk.find_bone(p.pen_hand))
	var at := []
	for i in pencil.size(): at.append((hg * pencil_rel[i]) if held else pencil_rest[i])
	if held and page_top > -90.0:   # its point on the page, not through it
		var up := clampf(page_top + 0.0003 - _pencil_low(at), 0.0, 0.03)
		for i in at.size(): at[i].origin.y += up
	for i in pencil.size(): (pencil[i] as Node3D).global_transform = at[i]

func _show_people():
	if ppl.has("kikite"): (ppl.kikite.root as Node3D).visible = not ("people" in hide_now)
	if ppl.has("mio"): (ppl.mio.root as Node3D).visible = not ("mio" in hide_now)

var people_t := 0.0
func _people_tick(dt: float):
	# the people are drawn at the print's 12 a second, like the camera
	people_t += dt
	if people_t < 1.0 / FPS: return
	var step := people_t; people_t = 0.0
	for k in ppl: _pose(ppl[k], step)

# ================================================================ the deck and the set, the card
var tv_root: Node3D
var deck_root: Node3D
var screen: MeshInstance3D
var screen_mat: ShaderMaterial
var screen_lb: Label3D
# 2026-12-11（ユーザー、試作321 #23「黒い丸みたいなの変」）: the set's own tube bulges forward through the flat picture 3 cm in
# from its face, a dark disc over it. The picture sits just under the face now (--tvin=m)
var TV_GLASS_IN := 0.004
func _tv_in() -> float:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--tvin="): return float(a.substr(7))
	return TV_GLASS_IN
const TV_AT := [-1.96, -0.95, 0.42]      # Blender: on the low cabinet of the tokowaki (west wall, south of the post), facing east. 2026-12-07（#24 まだ浮いている）: at x -1.50 it stood 30 cm out in the room, in front of the cabinet (the cabinet is in the recess, x -2.14..-1.82)
const SCREEN_SH := """shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float on = 0.0;      // 0 dark glass, 1 the deck's blue, 2 the tape (the hall at two o'clock, through the finder)
uniform float tm = 0.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 uv = UV;
	vec3 c = vec3(0.025, 0.028, 0.032);   // 試作281: the dead glass darker, so the picture, when it comes, is a light in it
	if (on > 0.5 && on < 1.5) c = vec3(0.12, 0.26, 0.75);
	if (on > 1.5) {
		// 試作281（ユーザー「テレビに映像が写っているように見えない」）: the hall at two, as the small camera saw it: the lit hall
		// beyond the door frame bright, the frame and the floor's boards running away, the stair's rail, the picture
		// rolling a little. Bright enough to be a lit tube (it was grey on grey)
		float roll = fract(tm * 0.11);
		float band = smoothstep(0.0, 0.04, abs(uv.y - roll)) * 0.2 + 0.8;
		float n = h(floor(uv * vec2(220.0, 160.0)) + floor(tm * 24.0));
		float wob = sin(uv.y * 40.0 + tm * 3.0) * 0.002;
		vec2 q = uv + vec2(wob, 0.0);
		float inner = step(0.36, q.x) * step(q.x, 0.62) * step(0.16, q.y) * step(q.y, 0.80);          // the lit doorway
		float frame = (step(0.33, q.x) * step(q.x, 0.65) * step(0.12, q.y) * step(q.y, 0.84)) - inner; // its frame
		float boards = smoothstep(0.78, 1.0, q.y) * (0.55 + 0.45 * step(0.5, fract((q.x - 0.5) / (1.2 - q.y) * 6.0)));
		float rail = smoothstep(0.012, 0.0, abs((q.y - 0.30) - (q.x - 0.70) * 0.9)) * step(0.68, q.x);   // the stair's rail, down to the right
		float wallL = smoothstep(0.0, 0.33, q.x) * 0.18;
		c = vec3(0.06) + vec3(0.62) * inner + vec3(0.30) * frame + vec3(0.35) * boards * (1.0 - inner) + wallL;
		c += vec3(0.4) * rail;
		c = c * band + (n - 0.5) * 0.08;
		c *= vec3(0.9, 0.97, 1.05);
	}
	// 試作277（ユーザー「テレビに表示されているように」、証言 一）: it read as a card stuck on the glass. A tube's picture: scan
	// lines, the phosphor's three stripes, a soft glow, rounded dark corners, and the glass's own sheen over it
	if (on > 0.5) {
		float scan = 0.72 + 0.28 * sin(uv.y * 480.0 * 3.14159);
		float tri = mod(floor(FRAGCOORD.x), 3.0);
		vec3 ph = tri < 1.0 ? vec3(1.12, 0.94, 0.94) : (tri < 2.0 ? vec3(0.94, 1.12, 0.94) : vec3(0.94, 0.94, 1.12));
		c = c * scan * ph * 1.25 + c * 0.18;
		c *= 0.96 + 0.04 * sin(tm * 50.0);
	}
	vec2 d = uv - 0.5;
	c *= 1.0 - dot(d, d) * 2.2;
	float corner = smoothstep(0.5, 0.44, max(abs(d.x) * 1.04, abs(d.y) * 1.08) + 0.06 * dot(d, d));
	c *= corner;
	float sheen = smoothstep(0.35, 0.0, length(uv - vec2(0.3, 0.22))) * 0.06;
	ALBEDO = c + vec3(sheen);
}"""

func _tv():
	var at := b2g(TV_AT)
	tv_root = Node3D.new(); add_child(tv_root)
	deck_root = Node3D.new(); add_child(deck_root)
	# 試作315 #24（ユーザー「テレビとデッキが宙に浮いている」、証言 一）: the set stood on the deck's height even while the deck
	# was not in the room yet (it comes with her: 証言 二), and the cabinet's top was a number. The set now stands on what is
	# under it (the highest top of the room's meshes there), and the deck, when it comes, on the set, as decks were kept
	at.y = _top_under(at, at.y)
	var w := 0.46
	if ResourceLoader.exists("res://props/crt_tv.glb"):
		var t: Node3D = (load("res://props/crt_tv.glb") as PackedScene).instantiate(); tv_root.add_child(t)
		t.rotation.y = deg_to_rad(8.0)
		var bb := _aabb(t); var k := w / bb.size.z
		t.scale = Vector3(k, k, k)
		bb = _aabb(t)
		t.global_position += Vector3(at.x - 0.02 - bb.get_center().x, at.y - bb.position.y, at.z - bb.get_center().z)
		bb = _aabb(t)
		if ResourceLoader.exists("res://props/vcr.glb"):
			var v: Node3D = (load("res://props/vcr.glb") as PackedScene).instantiate(); deck_root.add_child(v)
			v.scale = Vector3(0.44, 0.68, 0.44); v.rotation.y = deg_to_rad(90.0)
			var vb := _aabb(v)
			# 2026-12-07（ユーザー「デッキはテレビの下に置く」）: the deck on the cabinet, the set on the deck. The set is lifted
			# by the deck's height when the deck is in the room (_set_deck), and stands on the cabinet before it comes
			v.global_position += Vector3(bb.get_center().x - vb.get_center().x, at.y - vb.position.y, bb.get_center().z - vb.get_center().z)
			deck_lift = _aabb(v).size.y + 0.002
		# the glass: a little in front of the set's face, most of its width
		screen = MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(bb.size.z * 0.66, bb.size.y * 0.57); screen.mesh = q
		var sh := Shader.new(); sh.code = SCREEN_SH; screen_mat = ShaderMaterial.new(); screen_mat.shader = sh; screen.material_override = screen_mat
		add_child(screen)
		# 2026-11-29（ユーザー、試作300 #26「テレビの中からテレビが出てきているように見える」）: the set is turned 8°, the glass
		# was not: square to the room at the front of the turned set's box, its edges stood out of the face like a second set.
		# On the set's own face now, turned with it (the box measured in the set's own frame)
		var inv := t.global_transform.affine_inverse(); var lb := AABB(); var lf := true
		for mi in t.find_children("*", "MeshInstance3D", true, false):
			var la: AABB = (inv * (mi as MeshInstance3D).global_transform) * (mi as MeshInstance3D).get_aabb()
			lb = la if lf else lb.merge(la); lf = false
		q.size = Vector2(lb.size.z * 0.66, lb.size.y * 0.57) * k
		screen.global_transform = t.global_transform.orthonormalized() * Transform3D(Basis(Vector3.UP, deg_to_rad(90.0)), Vector3(lb.end.x - _tv_in() / k, lb.position.y + lb.size.y * 0.565, lb.get_center().z) * k)
		screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for a in OS.get_cmdline_user_args():
			if a == "--tvdbg":
				for mi in t.find_children("*", "MeshInstance3D", true, false): print("TVDBG %s %s" % [mi.name, (inv * (mi as MeshInstance3D).global_transform) * (mi as MeshInstance3D).get_aabb()])
			if a.begins_with("--tvhide="):
				for mi in t.find_children("*", "MeshInstance3D", true, false):
					if String(mi.name).containsn(a.substr(9)): (mi as MeshInstance3D).visible = false
		screen_lb = Label3D.new(); screen_lb.font = Type.cam(); screen_lb.font_size = 48; screen_lb.pixel_size = 0.0003   # 2026-12-11（ユーザー、試作321 #23「RECという文字が大きく表示されすぎ」）: half
		screen_lb.modulate = Color(0.85, 0.88, 0.9); screen_lb.outline_size = 0; screen_lb.shaded = false; screen_lb.text = ""
		screen_lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		add_child(screen_lb)
		screen_lb.global_transform = screen.global_transform * Transform3D(Basis(), Vector3(-q.size.x * 0.30, q.size.y * 0.36, 0.002))
	# the deck comes with her: it is in the room once she has played the tape (証言 一), and stays (二、三、第11章)
	_set_deck(which >= 2)

var deck_lift := 0.0
var _deck_on := false
# the deck in the room or not; the set (and its glass and the words on it) stands on it when it is
func _set_deck(on: bool):
	deck_root.visible = on
	if on == _deck_on: return
	_deck_on = on
	var d := Vector3(0.0, deck_lift if on else -deck_lift, 0.0)
	for n in [tv_root, screen, screen_lb]:
		if n: (n as Node3D).global_position += d

# the top of whatever stands under a point (the room's meshes whose box holds it), at most half a metre over the guess
func _top_under(p: Vector3, guess: float) -> float:
	var best := -1.0
	for g in get_tree().root.find_children("*", "MeshInstance3D", true, false):
		var m := g as MeshInstance3D
		if not m.is_visible_in_tree() or (tv_root and tv_root.is_ancestor_of(m)) or (deck_root and deck_root.is_ancestor_of(m)): continue
		var b: AABB = m.global_transform * m.get_aabb()
		if b.size.y > 1.2 or b.end.y > guess + 0.5 or b.end.y < 0.05: continue
		if p.x < b.position.x or p.x > b.end.x or p.z < b.position.z or p.z > b.end.z: continue
		best = maxf(best, b.end.y)
	print("IV tv stands at %.3f (guess %.3f)" % [best if best > 0.0 else guess, guess])
	return best if best > 0.0 else guess

func _aabb(n: Node3D) -> AABB:
	var bb := AABB(); var first := true
	for g in n.find_children("*", "MeshInstance3D", true, false):
		var m := g as MeshInstance3D
		var b2: AABB = m.global_transform * m.get_aabb(); bb = b2 if first else bb.merge(b2); first = false
	return bb

# 名刺：91 × 55 mm, laid on the table to her (証言 一), left there (二、三)
var meishi: Node3D
func _meishi():
	meishi = Node3D.new(); add_child(meishi)
	var m := MeshInstance3D.new(); var bx := BoxMesh.new(); bx.size = Vector3(0.091, 0.0004, 0.055); m.mesh = bx
	var mat := StandardMaterial3D.new(); mat.albedo_color = Color(0.95, 0.94, 0.91); mat.roughness = 0.9; m.material_override = mat
	meishi.add_child(m)
	# printed lines (a name, a line of small type): marks, not words
	for r in [[-0.012, 0.010, 0.040, 0.0035], [-0.008, -0.004, 0.048, 0.0016], [-0.008, -0.010, 0.040, 0.0016], [0.022, 0.018, 0.020, 0.0016]]:
		var l := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(r[2], 0.0002, r[3]); l.mesh = b
		var lm := StandardMaterial3D.new(); lm.albedo_color = Color(0.15, 0.15, 0.16); l.material_override = lm
		meishi.add_child(l); l.position = Vector3(r[0], 0.0003, -r[1])
	meishi.visible = which >= 2
	meishi.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(4.0)), b2g(MEISHI_DOWN))
# 2026-12-31（採点「証言二が証言一と見分けられない」、ユーザー「すべて直しましょう」。光は変えない）: when she comes the second time she has been through the tapes. They lie
# in a line across the table between the two of them, the ones still to see in a pile at her elbow; the recorder has made room for
# them, her cup is out of the way, and Mio's stands between her hands, which are on the table until she is asked about Yota. --olddesk
const ROW2_Y := 0.07
func _two() -> bool: return which == 2 and not "--olddesk" in OS.get_cmdline_user_args()
func _slide(prefix: String, by: Vector3):
	for m in room.find_children(prefix + "*", "MeshInstance3D", true, false): (m as Node3D).global_position += by
func _desk_two():
	if not _two(): return
	_slide("rec", b2g([0.62, -0.04, 0.0])); _slide("cup_i", b2g([-1.18, 0.10, 0.0])); _slide("cup_m", b2g([0.34, -0.09, 0.0]))
	var rng := RandomNumberGenerator.new(); rng.seed = 22
	for i in 9: _cassette([-0.62 + 0.125 * i, ROW2_Y + rng.randf_range(-0.004, 0.004), 0.3602], rng.randf_range(-2.5, 2.5), i)
	for i in 5: _cassette([-0.36 + rng.randf_range(-0.004, 0.004), 0.42 + rng.randf_range(-0.004, 0.004), 0.3602 + 0.0185 * i], 12.0 + rng.randf_range(-6.0, 6.0), 9 + i)
func _cassette(at: Array, deg: float, k: int):   # a small tape in its case: dark, a paper label with a hand's marks on it, read from the interviewer's side
	var n := Node3D.new(); add_child(n)
	var part := func(sz: Vector3, p: Vector3, col: Color, ro: float):
		var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = sz; m.mesh = b; m.position = p
		var mt := StandardMaterial3D.new(); mt.albedo_color = col; mt.roughness = ro; m.material_override = mt; n.add_child(m)
	part.call(Vector3(0.090, 0.018, 0.062), Vector3(0, 0.009, 0), Color(0.035, 0.035, 0.04), 0.45)
	part.call(Vector3(0.070, 0.0006, 0.034), Vector3(0, 0.0183, 0.006), Color(0.93, 0.92, 0.88), 0.9)
	part.call(Vector3(0.078, 0.011, 0.0006), Vector3(0, 0.009, 0.0312), Color(0.93, 0.92, 0.88), 0.9)
	for r in [[-0.010 - 0.004 * (k % 3), 0.0, 0.030, 0.0034], [0.004, 0.010, 0.046 - 0.006 * (k % 4), 0.0016]]:
		part.call(Vector3(r[2], 0.0004, r[3]), Vector3(r[0], 0.0187, r[1]), Color(0.15, 0.15, 0.17), 0.9)
	n.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(deg + 180.0)), b2g(at))
# 2026-12-05（決定事項、レビュー5）: the one real thing from that night in the room: a newspaper clipping of the accident (the
# chemical works on the coast, the next prefecture), out of the interviewer's bag, at the end of the table on her side.
# No one touches it or speaks of it. When they have gone (【三.結び】 ＞clipping), the player may look at it: a cut down onto
# it and one line of Mio's at the top left. props/clipping.png: made here (/tmp script, PIL + Noto Serif CJK, OFL)
const CLIP_AT := [0.36, 0.33, 0.3606]   # (clear of the cup at the table's end)
var clip: MeshInstance3D
func _clipping():
	clip = MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(0.135, 0.18); clip.mesh = q
	var mat := StandardMaterial3D.new(); mat.albedo_texture = load("res://props/clipping.png"); mat.roughness = 0.95
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; mat.alpha_scissor_threshold = 0.5; mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	clip.material_override = mat; add_child(clip)
	# flat on the table, its top toward the interviewer (+y in Blender), turned a little off square
	clip.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(-11.0)) * Basis(Vector3.RIGHT, -PI / 2), b2g(CLIP_AT))
	clip.rotate_object_local(Vector3.FORWARD, PI)

func _clip_look():
	# ［切り抜き｜Ｅ］ for a while; Ｅ: down onto it, her line at the top left. Not pressed: it stays where it was, and the room goes on
	if clip == null: return
	note_lb.text = T("［Ｅ　切り抜き］")
	skip = false
	var t := 0.0; var go := false
	while t < 7.0:
		await get_tree().process_frame
		t += get_process_delta_time() * (1.0 if not demo else 4.0)
		if skip or (demo and "--ivclip" in OS.get_cmdline_user_args() and t > 1.0): go = true; break
	skip = false
	note_lb.text = ""
	if not go: return
	print("IV clipping looked")
	var c := Camera3D.new(); add_child(c); c.fov = 38.0
	var at: Vector3 = clip.global_position
	c.global_transform = Transform3D(Basis(), at + Vector3(0.0, 0.34, 0.06)).looking_at(at, Vector3(0, 0, 1).rotated(Vector3.UP, deg_to_rad(-11.0)))   # its headline upright in the picture
	if cam: cam.current = false
	c.make_current(); frames = []
	Snd.one(self, "c7_pencil", -30.0)   # (paper: the faintest touch)
	var tl := _top_left(T("隣の県では、あの夜、たくさんの人が避難していました。私は、そのころ、扉の前にいました。"))
	await _hold(6.5 if not demo else 2.0)
	tl.queue_free()
	c.queue_free()
	if cam: cam.make_current()

# Mio's line at the top left, under a short rule (story.gd's testimony row)
func _top_left(text: String) -> Control:
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation", int(14 * u))
	var rule := ColorRect.new(); rule.color = Color(PAPER.r, PAPER.g, PAPER.b, 0.85)
	rule.custom_minimum_size = Vector2(26 * u, 2 * u); rule.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(rule)
	var lb := _label(26.0); lb.text = wrap_ja(text, 26); lb.add_theme_constant_override("line_spacing", int(6 * u))
	row.add_child(lb)
	page.add_child(row); row.position = Vector2(60 * u, 54 * u)
	return row

const MEISHI_FROM := [-0.08, 0.36, 0.3605]   # from under her fingers on the tape (the stroke form)
const MEISHI_DOWN := [-0.12, 0.25, 0.3605]   # pushed toward Mio, in front of the tape

# ================================================================ camera
# the shots made here (Blender's axes, as cuts.json): the choosing, the answer, the pen, the set
const SHOTS := {
	"選ぶ_肩越し": [[0.55, -1.50, 0.84], [-0.06, 0.80, 0.24], 58.0, 0.0, [], [0.48, -1.28, 0.82], 8.0],
	"手_確認上": [[-0.25, -0.15, 0.95], [0.0, -0.60, 0.33], 34.0, 0.0, ["people"], [-0.25, -0.15, 0.95], 10.0],   # (check stills only)
	"手_確認横": [[-0.85, -0.45, 0.62], [0.0, -0.60, 0.33], 30.0, 0.0, ["people"], [-0.85, -0.45, 0.62], 10.0],
	"選ぶ_手元": [[-0.85, -0.52, 0.44], [0.0, -0.58, 0.30], 38.0, 0.0, ["people"], [-0.70, -0.54, 0.42], 10.0],
	# 2026-11-22（全体レビュー 2）：口元の二つは顎から下しか入っていなかった。20 cm 上げて、鼻から胸までに
	# 2027-01-01（遊んだ記録、証言の手.png）: at the end of its slow move in the foot of the picture cut her hands. Lower, and it stops sooner: they are whole in it
	"選ぶ_口元": [[0.0, 0.50, 0.86], [0.0, -0.66, 0.505], 33.0, 0.0, ["people"], [0.0, 0.41, 0.85], 14.0],   # （2026-12-26：顔を出さない決まり。鼻まで入る枠を、口の下まで下げた）
	"澪_口元": [[0.0, 0.42, 0.70], [0.0, -0.72, 0.70], 42.0, 0.17, ["people"], [0.0, 0.38, 0.70], 4.0],
	# a lie: after her words, her hands in her lap closing (from her side, under the table's edge)
	"澪_拳": [[-0.80, -0.52, 0.42], [0.0, -0.60, 0.28], 46.0, 0.0, ["people"], [-0.74, -0.53, 0.41], 3.0],
	"ペン": [[-0.30, 0.02, 0.85], [0.18, 0.46, 0.36], 40.0, 0.0, ["mio"], [-0.27, 0.06, 0.82], 4.0],
	"名刺": [[-0.16, -0.30, 0.78], [-0.10, 0.36, 0.33], 50.0, 0.0, ["mio"], [-0.15, -0.24, 0.75], 4.0],
	# 2026-12-07（#24）: the set moved back onto the cabinet in the recess (TV_AT x -1.96): the four look 46 cm further in
	"テレビ_引き": [[-0.40, -0.40, 0.76], [-1.94, -0.95, 0.70], 32.0, 0.0, [], [-0.62, -0.30, 0.73], 4.0],
	"テレビ_正面": [[-0.45, -0.95, 0.72], [-1.94, -0.95, 0.72], 30.0, 0.0, ["mio", "people"], [-0.45, -0.95, 0.72], 1.0],
	"テレビ_上": [[-1.46, -0.95, 2.2], [-1.94, -0.95, 0.6], 30.0, 0.0, ["mio", "people"], [-1.46, -0.95, 2.2], 1.0],
	"テレビ_寄る": [[-0.55, -0.40, 0.74], [-1.94, -0.95, 0.70], 36.0, 0.0, [], [-1.40, -0.93, 0.70], 5.0],
	# 2026-12-23（ユーザー、試作349「証言の澪の正面：作品でいちばん『人形』に見える画」）: square on, at her chest's height, level, on a blank
	# wall: a dressmaker's figure. These two (they stood for the cuts of the same names in cuts.json) come from beside the
	# interviewer: her body turned three-quarter, the post behind her, the table's edge and the cup before her. --oldfront: as they were
	"n_澪_正面": [[0.98, 0.42, 0.74], [-0.02, -0.72, 0.50], 46.0, 0.0, ["people"], [0.93, 0.36, 0.73], 2.5],
	"c_澪_正面": [[-0.88, 0.40, 0.60], [0.03, -0.72, 0.47], 50.0, 0.0, ["people"], [-0.82, 0.34, 0.60], 2.5],
	"澪_手_沈黙": [[-0.85, -0.52, 0.44], [0.0, -0.58, 0.30], 44.0, 0.0, ["people"], [-0.78, -0.53, 0.43], 6.0],
}
# 2026-12-10（レビューで採った件 7「証言の澪の正面」）: her answer was a flat cut of her mouth from the empty place across the
# table (the interviewer hidden). Now from where the interviewer sits, at a seated eye's height, past her shoulder (its edge
# near in the lower right; her head out of the frame), the table top across the lower third, the post of the
# south wall standing behind her. Her face stays out (the room's rule: every cut stops at the mouth or below): the frame's
# top edge climbs each testimony, 一 at her chest, 二 at her chin, 三 at her mouth (the interviewer's head is above it).
# [start, at, lens, shift_y, hide, end, seconds] as SHOTS
const MIO_FRONT := {
	1: [[0.55, 1.50, 0.95], [0.0, -0.72, 0.30], 55.0, 0.0, [], [0.53, 1.44, 0.95], 4.0],
	2: [[0.55, 1.50, 0.95], [0.0, -0.72, 0.42], 55.0, 0.0, [], [0.53, 1.44, 0.95], 4.0],
	3: [[0.55, 1.50, 0.95], [0.0, -0.72, 0.555], 70.0, 0.0, [], [0.53, 1.44, 0.95], 4.0],
}
# 2026-12-26: with the band of light (BAND) from nearer, she at the side of the picture and the wall empty before her
const MIO_LIT := {
	1: [[0.80, 0.10, 0.62], [-0.16, -0.62, 0.38], 46.0, 0.0, ["people"], [0.76, 0.07, 0.61], 4.0],
	2: [[0.70, 0.50, 0.72], [-0.27, -0.72, 0.655], 60.0, 0.0, ["people"], [0.67, 0.46, 0.72], 4.0],
	3: [[0.62, 0.45, 0.76], [-0.25, -0.72, 0.745], 74.0, 0.0, ["people"], [0.60, 0.42, 0.76], 4.0],
}
# 2026-12-28（採点「聞き手の側が3回とも同じ障子と上着で、何回目かわからない」、ユーザー「映画的なカット、カメラあったらより良くなるように試してみていいよ」）:
# where she is looked at from says how near she has come. 一: across the table, past Mio's shoulder, a stranger small in the paper light. 二: from the window's side, she is dark
# against the room, the set with the tape behind her, her hands on the notes. 三: from the recorder on the table, low, leaning over it, nearer at
# every question, until the last two, from behind Mio: her back is between us and the one who asks. No light is moved. The words
# at the foot of 一 lie on the table's dark side, not on its white top. --oldask: as they were
# name of the cut in the script -> [start, at, lens, shift_y, hide, end, seconds]; a list of them is gone through one at each use
const ASKER := {
	"m_聞き手_胸": [[[0.42, -1.42, 0.66], [0.05, 0.92, 0.27], 45.0, 0.0, [], [0.37, -1.30, 0.65], 9.0]],
	"p_聞き手_胸": [[[-0.44, -1.42, 0.66], [0.0, 0.92, 0.27], 45.0, 0.0, [], [-0.40, -1.34, 0.65], 6.0]],
	"a_聞き手_顎": [[[1.65, 0.70, 0.62], [0.0, 0.62, 0.37], 40.0, 0.0, [], [1.52, 0.70, 0.60], 7.0]],
	"b_T1_寄る": [[[1.15, 0.64, 0.56], [0.0, 0.70, 0.40], 45.0, 0.0, ["mio"], [0.88, 0.66, 0.52], 13.0]],
	"i_聞き手_顎": [[[1.20, 0.60, 0.50], [0.05, 0.74, 0.42], 58.0, 0.0, ["mio"], [1.08, 0.61, 0.50], 6.0]],
	"k3b_聞き手_顎": [[[1.30, 0.74, 0.60], [0.0, 0.80, 0.50], 52.0, 0.0, ["mio"], [1.22, 0.74, 0.60], 6.0]],
	# the receiving cut on a true answer, her mouth out of it (the model's smile: 2026-11-23); 一 keeps its chest from the front
	"受_二": [[[0.86, 0.50, 0.70], [0.02, 0.62, 0.34], 45.0, 0.0, ["mio"], [0.80, 0.52, 0.68], 6.0]],
	"受_三": [[[0.05, -0.06, 0.41], [0.02, 0.92, 0.50], 40.0, 0.0, ["mio"], [0.05, -0.02, 0.41], 8.0]],
	"受_三_嘘": [[[0.05, -0.06, 0.41], [0.02, 0.92, 0.62], 42.0, 0.0, ["mio"], [0.05, 0.02, 0.41], 8.0]],
	"q_聞き手_口元": [[[0.02, -0.22, 0.40], [0.02, 0.92, 0.56], 35.0, 0.0, ["mio"], [0.02, -0.12, 0.40], 12.0]],
	"k3c_聞き手_口元": [
		[[0.05, -0.06, 0.41], [0.02, 0.92, 0.60], 38.0, 0.0, ["mio"], [0.05, -0.02, 0.41], 10.0],
		[[0.05, 0.02, 0.42], [0.02, 0.92, 0.70], 42.0, 0.0, ["mio"], [0.05, 0.08, 0.42], 10.0],
		[[0.0, -1.62, 0.84], [0.0, 0.92, 0.50], 50.0, 0.0, [], [0.0, -1.50, 0.84], 8.0]],
}
var ask_i := {}
const ASK_LIT := {   # before the question is hers: the same side, a little farther off
	"n_澪_正面": [[0.92, 0.22, 0.66], [-0.14, -0.62, 0.42], 40.0, 0.0, ["people"], [0.86, 0.16, 0.64], 2.5],
	"c_澪_正面": [[0.80, 0.62, 0.72], [-0.25, -0.72, 0.60], 48.0, 0.0, ["people"], [0.75, 0.56, 0.72], 2.5],
}
var POST_X := -0.6   # the post in the south wall (Blender x): off her shoulder, the frame split at its left third

func _post_s():
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--postx="): POST_X = float(a.substr(8))
		if a == "--nopost": return
	var wood: Material = null
	for mi in room.find_children("kamoiS*", "MeshInstance3D", true, false):
		wood = (mi as MeshInstance3D).get_active_material(0)
	var m := MeshInstance3D.new(); var bm := BoxMesh.new()
	bm.size = Vector3(0.105, 2.4, 0.03)   # Godot axes: x across, y up, z out of the wall (3 cm proud of the plaster)
	m.mesh = bm
	var wm := StandardMaterial3D.new(); wm.albedo_color = Color(0.50, 0.38, 0.27); wm.roughness = 0.75   # (a copy of the kamoi's baked wood came out black: this one has no light of its own)
	if wood is BaseMaterial3D and (wood as BaseMaterial3D).albedo_texture: wm.albedo_texture = (wood as BaseMaterial3D).albedo_texture
	m.material_override = wm
	room.add_child(m)
	m.position = b2g([POST_X, -1.82 + 0.015, 1.2])

# 受けの画：the interviewer after an answer, cut lower each time (証言 一 胸、二 顎、三 口元)
const RECEIVE := {1: "k3a_聞き手_胸", 2: "k3b_聞き手_顎", 3: "k3c_聞き手_口元"}

func _camera():
	cam = Camera3D.new(); cam.near = 0.05; cam.far = 40.0
	cam.projection = Camera3D.PROJECTION_FRUSTUM; cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.cull_mask = 1 | 2
	add_child(cam); cam.current = true
	_set_cam({"loc": [0, -1.3, 0.5], "at": [0, 1.82, 0.55], "lens": 35.0, "hide": ["people", "mio"]})

func _set_cam(f: Dictionary):
	var loc := b2g(f.loc); var at := b2g(f.at)
	cam.position = loc
	var fwd := (at - loc).normalized()
	var up := Vector3.UP if absf(fwd.dot(Vector3.UP)) < 0.9999 else Vector3(0, 0, -1)
	cam.basis = Basis.looking_at(fwd, up)
	if f.has("roll"): cam.rotate_object_local(Vector3(0, 0, 1), deg_to_rad(float(f.roll)))
	var size: float = cam.near * 36.0 / float(f.lens)
	cam.set_frustum(size, Vector2(0, float(f.get("shift_y", 0.0)) * size), cam.near, cam.far)
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	hide_now = f.get("hide", [])
	_show_people()
	if blur_mat: blur_mat.set_shader_parameter("px", float(f.get("blur", 0.0)))
	if f.has("sway"):
		var t := TAU * float(f.sway)
		for tr in trees:
			tr.transform = tree_base
			tr.rotate_x(0.02 * sin(t)); tr.rotate_z(-0.035 * sin(t + 0.7)); tr.position.x = tree_base.origin.x + 0.03 * sin(t + 1.3)

# a shot of SHOTS as frames at 12 a second: from its start to its end over its seconds, slow at both ends
func _asks(name: String) -> bool: return ASKER.has(name) and not "--oldask" in OS.get_cmdline_user_args()
func _asker(name: String) -> Array: return ASKER[name][mini(int(ask_i.get(name, 0)), ASKER[name].size() - 1)]

func _shot_frames(name: String, sec := 0.0) -> Array:
	var s: Array = _asker(name) if _asks(name) else SHOTS[name]
	if name == "澪_口元" and not "--oldfront" in OS.get_cmdline_user_args():
		s = ((MIO_LIT if band else MIO_FRONT)[clampi(which, 1, 3)] as Array).duplicate(true)
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--frontx="): var dx := float(a.substr(9)); s[0][0] += dx; s[5][0] += dx
	if band and ASK_LIT.has(name): s = ASK_LIT[name]
	if name == "選ぶ_口元" and _two(): s = s.duplicate(true); s[0][0] += 0.26; s[5][0] += 0.26   # (her cup stands right before her hands in 二)
	if name == "c_澪_正面" and _two(): s = [[-0.98, 0.74, 0.74], [0.02, -0.56, 0.445], 40.0, 0.0, ["people"], [-0.92, 0.66, 0.73], 2.5]   # her hands and the line of tapes are in it
	var dur: float = sec if sec > 0.0 else float(s[6])
	var n := maxi(int(dur * FPS), 1)
	var out: Array = []
	for i in n:
		var t := float(i) / float(maxi(n - 1, 1)); t = t * t * (3.0 - 2.0 * t) if name != "テレビ_寄る" else t * t
		var loc: Array = []
		for j in 3: loc.append(lerpf(float(s[0][j]), float(s[5][j]), t))
		out.append({"loc": loc, "at": s[1], "lens": s[2], "shift_y": s[3], "hide": s[4]})
	return out

# a cut: its frames laid out one per 1/12 s (hold = that many); sec > 0 stretches it to that length
func _cut(name: String, sec := 0.0) -> float:
	frames = []; _lit(name)
	table_k = 1.0 if name == "澪_口元" or (_two() and (name.begins_with("e_N5") or name.begins_with("d_N3") or name in ["c_澪_正面", "選ぶ_肩越し"])) else 0.0
	if _asks(name):
		frames = _shot_frames(name, sec); frame_dt = 1.0 / FPS; ask_i[name] = int(ask_i.get(name, 0)) + 1
	elif SHOTS.has(name) and not (name.ends_with("澪_正面") and "--oldfront" in OS.get_cmdline_user_args()):
		frames = _shot_frames(name, sec)
		frame_dt = 1.0 / FPS
	elif cuts.shots.has(name):
		for f in cuts.shots[name]:
			for i in int(f.get("hold", 1)): frames.append(f)
		frame_dt = (sec / frames.size()) if sec > 0.0 else 1.0 / FPS
	elif cams.has(name):
		_still(name); return 0.0
	else:
		print("SCRIPT ERROR interview: no cut ", name); fails += 1; return 0.0
	frame_t = 0.0
	_set_cam(frames[0])
	return frames.size() * frame_dt

func _still(name: String):
	if name == "部屋":   # check only: --ivcam=x,y,z,to x,y,z,mm
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--ivcam="):
				var q := a.substr(8).split_floats(","); frames = []; _lit("k2_引き_柱で割る")
				_set_cam({"loc": [q[0], q[1], q[2]], "at": [q[3], q[4], q[5]], "lens": q[6], "hide": []})
		return
	# 件 7: the still of her front (＞cam k4_澪_口元) is the new answer's framing too
	if name == "k4_澪_口元" and not "--oldfront" in OS.get_cmdline_user_args(): name = "澪_口元"
	if _asks(name): _cut(name); return
	if SHOTS.has(name):
		_cut(name)
		var f0: Dictionary = frames[0]
		frames = []; _set_cam(f0); return
	if not cams.has(name): print("SCRIPT ERROR interview: no camera ", name); fails += 1; return
	frames = []; _lit(name)
	var c: Dictionary = cams[name]
	_set_cam({"loc": c.loc, "at": c.at, "lens": c.lens, "shift_y": c.get("shift_y", 0.0), "hide": c.get("hide", [])})

func _process(dt: float):
	t_scene += dt
	_people_tick(dt); _band_tick(dt)
	if frames.size() > 0:
		frame_t += dt
		var i := mini(int(frame_t / frame_dt), frames.size() - 1)
		_set_cam(frames[i])
	if screen_mat: screen_mat.set_shader_parameter("tm", t_scene)

# ================================================================ the print
const BLUR := """shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float px = 0.0;   // the whip pan's smear, px at 1920 wide
void fragment() {
	vec3 c = vec3(0.0); float w = 0.0;
	float r = px / 1920.0;
	for (int i = -8; i <= 8; i++) { float k = 1.0 - abs(float(i)) / 9.0; c += textureLod(screen_tex, SCREEN_UV + vec2(float(i) / 8.0 * r, 0.0), 0.0).rgb * k; w += k; }
	COLOR = vec4(c / w, 1.0);
}"""
func _print_layer():
	var bl := CanvasLayer.new(); bl.layer = 9; add_child(bl)
	var br := ColorRect.new(); br.set_anchors_preset(Control.PRESET_FULL_RECT); br.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new(); sh.code = BLUR
	blur_mat = ShaderMaterial.new(); blur_mat.shader = sh; br.material = blur_mat
	bl.add_child(br)
	var layer := CanvasLayer.new(); layer.layer = 10; add_child(layer)
	var bb := BackBufferCopy.new(); bb.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT; layer.add_child(bb)
	var r := ColorRect.new(); r.set_anchors_preset(Control.PRESET_FULL_RECT); r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	riso = ShaderMaterial.new(); riso.shader = load("res://shaders/riso2.gdshader")
	riso.set_shader_parameter("look", 2.0); riso.set_shader_parameter("cell_px", 2.6)
	riso.set_shader_parameter("exposure", 1.3)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--print="): riso.set_shader_parameter("enabled", float(a.substr(8)))
		if a.begins_with("--pexp="): riso.set_shader_parameter("exposure", float(a.substr(7)))
	r.material = riso
	layer.add_child(r)

# ================================================================ the sound of the room
func _sounds():
	for s in [["iv_room", -16.0], ["iv_leaves", -24.0]]:
		var st := Snd.stream(String(s[0]), true)
		if st == null: continue
		var p := AudioStreamPlayer.new(); p.stream = st; p.volume_db = float(s[1]); add_child(p); p.play()

# ================================================================ the page (as story.gd sets it)
func _label(size: float, col := Color(0, 0, 0, 0), shadow := true) -> Label:
	var lb := Label.new()
	lb.add_theme_font_override("font", font)
	lb.add_theme_font_size_override("font_size", int(size * u))
	lb.add_theme_color_override("font_color", PAPER if col.a == 0.0 else col)
	if shadow:
		Type.soft(lb, u)
		if size >= 26.0: Type.band(lb, 0.40)   # (2026-12-26: the band of light passes under the words; not the speaker's small name, a plate came under it)
	# 2026-12-11（ユーザー、試作321 #22「袋文字はやめたい」）: no ink edge round the letters (試作232 had one); the soft shadow stays
	lb.autowrap_mode = TextServer.AUTOWRAP_OFF
	lb.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return lb

func _page():
	var layer := CanvasLayer.new(); layer.layer = 13; add_child(layer)
	page = Control.new(); page.set_anchors_preset(Control.PRESET_FULL_RECT); page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(page)
	lines_box = VBoxContainer.new()
	lines_box.anchor_left = 0.08; lines_box.anchor_right = 0.92; lines_box.anchor_top = 1.0; lines_box.anchor_bottom = 1.0
	lines_box.offset_bottom = -64 * u; lines_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	lines_box.add_theme_constant_override("separation", int(6 * u))
	page.add_child(lines_box)
	note_lb = _label(24)
	note_lb.anchor_left = 0.075; note_lb.anchor_top = 1.0; note_lb.anchor_bottom = 1.0
	note_lb.offset_top = -50 * u; note_lb.offset_bottom = -18 * u
	page.add_child(note_lb)

# break a long sentence at its commas and stops, n full-width letters to a line at most
static func wrap_ja(s: String, n: int) -> String:
	# 試作339（やること一覧 2-01①「証言の部屋で語の途中で折れない」②「1行約40字まで」）: a translated line (mostly half-width
	# letters) is broken between words only, about 1.4 half-width letters for each full-width one asked (30 -> 42)
	var half := 0
	for ch in s: if ch.unicode_at(0) < 0x2000: half += 1
	if s.length() > 0 and half * 2 > s.length(): return wrap_words(s, int(round(n * 1.4)))
	var out := ""; var line := ""
	var i := 0
	while i < s.length():
		line += s[i]; i += 1
		if line.length() >= n - 8 and i < s.length():
			var c := s[i - 1]
			var nxt := s[i]
			if (c in "、。」？" or line.length() >= n) and not (nxt in "、。」？…　"):
				if s.length() - i >= 3: out += line + "\n"; line = ""
	return out + line

static func wrap_words(s: String, lim: int) -> String:
	var out: Array = []; var line := ""
	for w in s.split(" ", false):
		if line != "" and line.length() + 1 + w.length() > lim: out.append(line); line = w
		else: line = w if line == "" else line + " " + w
	if line != "": out.append(line)
	# no single word left alone on the last line: take one more down with it
	if out.size() >= 2 and not String(out[-1]).contains(" "):
		var prev: PackedStringArray = String(out[-2]).split(" ")
		if prev.size() >= 3: out[-1] = prev[-1] + " " + out[-1]; prev.remove_at(prev.size() - 1); out[-2] = " ".join(prev)
	return "\n".join(out)

func _clear(b: Container):
	for c in b.get_children(): b.remove_child(c); c.queue_free()

# a spoken line at the foot of the frame; the speaker's name in small type when the speaker changes (story.gd)
func _say_row(who: String, text: String) -> Label:
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation", int(14 * u)); row.alignment = BoxContainer.ALIGNMENT_CENTER
	if who != "":   # 試作282: every spoken line carries its name (字幕の決まり)
		var w := _label(23); w.text = T(who) + "　"; w.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(w)
	last_who = who
	var lb := _label(SAY_SIZE); lb.text = wrap_ja(T(text), 30); lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(lb)
	lines_box.add_child(row)
	# 字幕は折り返しを含めて3行まで（試作277、story.gd _fit_lines と同じ決まり。docs/字幕の決まり.md）
	while lines_box.get_child_count() > 1:
		var total := 0
		for r in lines_box.get_children(): total += _row_lines(r)
		if total <= 3: break
		var c := lines_box.get_child(0); lines_box.remove_child(c); c.queue_free()
	for i in range(lines_box.get_child_count()):
		(lines_box.get_child(i) as Control).modulate.a = 1.0 if i == lines_box.get_child_count() - 1 else 0.5
	return lb

static func _row_lines(row: Node) -> int:
	var n := 0
	for c in row.get_children():
		if c is Label and (c as Label).text != "" and not String((c as Label).text).ends_with("　"): n = maxi(n, String((c as Label).text).count("\n") + 1)
	return maxi(n, 1)

# type a line in, then hold it; E / click finishes the typing, then goes on
func _type(lb: Label, cps := 22.0, hold := 1.4):
	var n := lb.text.length()
	lb.visible_characters = 0
	var t := 0.0
	skip = false
	while t * cps < n:
		await get_tree().process_frame
		if not is_instance_valid(lb): return
		t += minf(get_process_delta_time(), 0.25) * demo_k
		if skip: skip = false; break
		lb.visible_characters = mini(n, int(t * cps))
	lb.visible_characters = -1
	await _hold(hold + n * 0.035)

func _hold(sec: float):
	var t := 0.0
	skip = false
	while t < sec:
		await get_tree().process_frame
		t += minf(get_process_delta_time(), 0.25) * demo_k
		if skip: skip = false; break

func _unhandled_input(e):
	if e is InputEventKey and e.pressed and not e.echo:
		if picking:
			if e.keycode in [KEY_W, KEY_UP]: _move_pick(-1)
			elif e.keycode in [KEY_S, KEY_DOWN]: _move_pick(1)
			elif e.keycode in [KEY_E, KEY_ENTER, KEY_SPACE]: pick_go = true
		elif e.keycode in [KEY_E, KEY_ENTER, KEY_SPACE]: skip = true
		if e.keycode == KEY_F12: _save_frame()
	elif e is InputEventMouseButton and e.pressed:
		if picking:
			if e.button_index == MOUSE_BUTTON_WHEEL_UP: _move_pick(-1)
			elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN: _move_pick(1)
			elif e.button_index == MOUSE_BUTTON_LEFT: pick_go = true
		elif e.button_index == MOUSE_BUTTON_LEFT: skip = true

func _save_frame():
	var d := OS.get_executable_path().get_base_dir()
	get_viewport().get_texture().get_image().save_png("%s/shot_interview%d_%d.png" % [d, which, Time.get_ticks_msec()])

# ================================================================ answering
var picking := false
var pick_go := false
var pick_idx := 0
var pick_rows: Array = []         # [{card, lb}]
const FALTER := 0.8               # s she stops at the 「……」 of a true answer
var said_whole_once := false      # (レビュー④) the note on holding the key goes once a line has been said whole
var demo_hesitate := false        # --ivhesitate: the unattended run lets go half way through the first answer (check stills)
var hesitated := false
var hush := ""                    # ＞hush <block>：the next question may be left unanswered: her silence is counted, at HUSH_END the block plays
const HUSH_FROM := 6.0            # the four answers are read first
const HUSH_END := 20.0            # seconds on the count
var choose_cam := false           # ＞choose_in：the next question is watched from over her shoulder, coming in

func _speak_held() -> bool:
	return Input.is_key_pressed(KEY_E) or Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_ENTER) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)

# the counted silence, under the answers, set as one of her lines
func _hush_row() -> Label:
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation", int(14 * u))
	var w := _label(23); w.text = T("澪") + "　"; w.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var lb := _label(PICK_SIZE); row.add_child(w); row.add_child(lb); lines_box.add_child(row)
	return lb

func _move_pick(d: int):
	pick_idx = posmod(pick_idx + d, pick_rows.size())
	_show_pick()

func _show_pick():
	for i in pick_rows.size():
		var lb: Label = pick_rows[i].lb
		lb.add_theme_color_override("font_color", PAPER if i == pick_idx else Color(PAPER.r, PAPER.g, PAPER.b, 0.62))

func _strike(lb: Label, dur := 0.9):
	var fs := lb.get_theme_font_size("font_size")
	var lh := font.get_height(fs) + lb.get_theme_constant("line_spacing")
	var lines := lb.text.split("\n")
	for i in lines.size():
		var s2 = load("res://scripts/story.gd").Strike.new()
		s2.u = u; s2.anim = dur
		s2.w = font.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		s2.position = Vector2(0, i * lh); s2.size = Vector2(s2.w, font.get_height(fs))
		s2.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lb.add_child(s2)

# the choosing camera: over her shoulder onto the interviewer waiting, then her hands, then her mouth; it does not stop
func _choose_frames() -> Array:
	return _shot_frames("選ぶ_肩越し") + _shot_frames("選ぶ_手元") + _shot_frames("選ぶ_口元")

# one question: the answers she could give, at the foot of the frame; she says one. Time goes on while she chooses
func _pick(e: Dictionary):
	var cards: Array = (e.cards as Array).filter(func(c): return String(c.cond) == "" or flag(String(c.cond)))
	if cards.is_empty(): return
	# 2026-12-05（決定事項、レビュー④「言いかけてやめる」）: once chosen, she says it only while the key is held, a letter at a
	# time. Let go part way and it stops there: what she had said stays in the transcript with the transcriber's line
	# through it, and the answers come back. The first time, a bracketed note says how (it goes once a line is said whole)
	var struck_said := ""
	var card: Dictionary
	var lie := false
	var lb2: Label
	var n := 0
	while true:
		_clear(lines_box); last_who = ""
		if struck_said != "":
			var sr := _say_row("澪", struck_said); _strike(sr, 0.01); (sr.get_parent() as Control).modulate.a = 0.5
		pick_rows = []
		for c in cards:
			var row := HBoxContainer.new(); row.add_theme_constant_override("separation", int(12 * u))
			var dash := _label(PICK_SIZE); dash.text = "—"
			var lb := _label(PICK_SIZE); lb.text = wrap_ja(T(String(c.text)), 34); lb.add_theme_constant_override("line_spacing", int(4 * u))
			row.add_child(dash); row.add_child(lb)
			lines_box.add_child(row)
			pick_rows.append({"card": c, "lb": lb})
		pick_idx = 0
		_show_pick()
		note_lb.text = ""   # 2026-11-29（ユーザー、試作300「左下のW／Sはいらないかな。これまでも選択肢を選んできているから」）
		# the room goes on: the camera comes in, the interviewer waits, Mio looks down at her hands
		if choose_cam or struck_said != "":
			frames = _choose_frames(); frame_dt = 1.0 / FPS; frame_t = 0.0; _set_cam(frames[0])
		choose_cam = false
		if ppl.has("mio"): ppl.mio.look_to = Vector2(0, 7.0); ppl.mio.tense = 0.6
		if ppl.has("kikite"): ppl.kikite.look_to = Vector2(-2.0, 2.0)
		picking = true; pick_go = false
		var wait_t := 0.0
		var hush_lb: Label = null
		var hush_i := pick_idx
		while not pick_go:
			await get_tree().process_frame
			wait_t += get_process_delta_time() * demo_k
			if hush != "":
				if pick_idx != hush_i: hush_i = pick_idx; wait_t = minf(wait_t, HUSH_FROM - 3.0)   # she is looking for the words again
				var sec := wait_t - HUSH_FROM
				if sec >= 0.0:
					if hush_lb == null:
						hush_lb = _hush_row()
					hush_lb.text = load("res://scripts/story.gd").sil(sec)
				elif hush_lb: (hush_lb.get_parent() as Control).queue_free(); hush_lb = null
				if sec >= HUSH_END:
					picking = false
					var b := hush; hush = ""
					for r in pick_rows: _strike(r.lb)
					print("SAY 澪：（沈黙・20秒）"); print("IV answer 沈黙")
					await _hold(1.6); _clear(lines_box)
					_receive(false)
					await _block(b)
					return
				if demo and demo_hush: continue
			if demo and wait_t > 3.0: pick_idx = _demo_choice(); _show_pick(); pick_go = true
		picking = false
		if hush_lb: (hush_lb.get_parent() as Control).queue_free()
		note_lb.text = ""
		card = pick_rows[pick_idx].card
		for i in pick_rows.size():
			if i != pick_idx: _strike(pick_rows[i].lb)
		await _hold(0.9)
		_clear(lines_box)
		lie = not bool(card.truth)
		# she says it: her mouth's cut, the line at the foot of the frame. A lie: her hands close in her lap as she says it
		_cut("澪_口元")
		if ppl.has("mio"):
			ppl.mio.look_to = Vector2(0, 3.0)
			if lie: ppl.mio.fist_to = 1.0; ppl.mio.tense = 1.0; band_to = BAND_LIE if which == 3 else band_to
			else: ppl.mio.tense = 0.2
		if ppl.has("kikite"): ppl.kikite.look_to = Vector2.ZERO
		# 2026-12-26（ユーザー「澪は、嘘のときだけ言いよどまない」）: on the cards no answer has a 「……」. In her mouth a true answer that
		# weighs stops once, at its 「……」 (｜声=…), the key held or not; a lie runs to its end
		var said: String = String(card.say) if String(card.say) != "" else String(card.text)
		lb2 = _say_row("澪", said)
		n = lb2.text.length()
		lb2.visible_characters = 0
		if not said_whole_once: note_lb.text = T("［Ｅ（押したまま）　言う］")
		var t := 0.0
		var started := false
		var let_go := false
		var stop_at := _dots(lb2.text) if String(card.say) != "" else -1
		var stop_t := FALTER
		var fresh := true        # the key that chose is still down: it does not count until it has been let go once
		while t * 20.0 < n:
			await get_tree().process_frame
			var down := demo or _speak_held()
			if stop_at > 0 and stop_t > 0.0 and lb2.visible_characters > stop_at:
				stop_t -= get_process_delta_time() * demo_k
				if stop_t <= 0.0 and not down: started = false   # let go while she stood still: she has not given it up; the key goes on with it
				continue
			if fresh:
				if not down or demo: fresh = false
				continue
			if down:
				started = true
				t += get_process_delta_time() * demo_k
				lb2.visible_characters = mini(n, int(t * 20.0))
				if demo and demo_hesitate and not hesitated and lb2.visible_characters > n * 0.5: let_go = true; hesitated = true; break
			elif started:
				let_go = true; break
		if let_go and lb2.visible_characters < n:
			# she stops: the half line, crossed out, stays; the answers come back
			var part := String(lb2.text).substr(0, maxi(1, lb2.visible_characters)).replace("\n", "")
			print("IV hesitate 澪：%s" % part)
			lb2.text = wrap_ja(part, 30); lb2.visible_characters = -1
			_strike(lb2, 0.6)
			if ppl.has("mio"): ppl.mio.fist_to = 0.0; ppl.mio.tense = 0.8
			if band: band_to = float(BAND[band_n][0][2])
			await _hold(1.6)
			struck_said = part
			continue
		break
	said_whole_once = true; note_lb.text = ""; hush = ""
	print("SAY 澪：%s" % (String(card.say) if String(card.say) != "" else String(card.text)))
	print("IV answer %s %s" % ["嘘=" + String(card.lie) if lie else "本当", String(card.text).substr(0, 12)])
	lb2.visible_characters = -1
	if lie: _cut("澪_拳")   # 2026-11-22（全体レビュー 2）: the fist was never in a picture; it closes here, seen
	await _hold(0.6 + n * 0.03 + (1.2 if lie else 0.0))
	Snd.one(self, "c7_pencil", -14.0)
	await _hold(0.45)
	# the pen: a true answer is written down at length; at a lie the pen stops for a moment, then goes on a little
	_form("kikite", "write", 0.5)
	_cut("ペン")
	var stops := false
	for r in card.reply:
		if String(r.get("do", "")) == "pen_stop": stops = true
	if ppl.has("kikite"):
		ppl.kikite.pen = "write"; ppl.kikite.pen_t = 0.0
		if lie or stops:
			await _hold(0.8)
			ppl.kikite.pen = "stop"; ppl.kikite.pen_t = 0.0
			print("IV pen stop")
			await _hold(1.4)
			ppl.kikite.pen = "write"; ppl.kikite.pen_t = 0.0
			await _hold(0.9)
		else:
			print("IV pen write")
			await _hold(3.2)
		ppl.kikite.pen = ""
	# 受けの画
	# 試作276 の感想（点検5「本当の答えのとき、聞き手の口元が笑って見える」、ユーザー OK 2026-11-23）: the head has no mouth that
	# moves (one Tripo mesh, its smile in it). On a true answer the receiving cut stays at her chest, the pen in it: the mouth
	# out of the picture. On a lie it goes down to the chin and the mouth, as before (the smile then reads as knowing)
	_receive(lie)
	if lie: get_tree().create_timer(3.0 / demo_k).timeout.connect(_unfist)
	for r in card.reply:
		if String(r.get("do", "")) in ["pen_stop", "pen_write"]: continue
		await _one(r)

func _receive(lie: bool):
	if "--oldask" in OS.get_cmdline_user_args(): _still(RECEIVE[which] if lie else RECEIVE[1]); return
	_still({1: "k3a_聞き手_胸", 2: "k3b_聞き手_顎" if lie else "受_二", 3: "受_三_嘘" if lie else "受_三"}[clampi(which, 1, 3)])

func _unfist():
	if band: band_to = float(BAND[band_n][0][2])
	if ppl.has("mio"): ppl.mio.fist_to = 0.0; ppl.mio.tense = 0.3

func _demo_choice() -> int:
	# the unattended run: the lie where there is one (--ivlie), else the first true answer
	for i in pick_rows.size():   # (2026-12-26: the card the night with Makoto adds in 証言二, so that the run says it)
		if not demo_lie and String(pick_rows[i].card.cond).begins_with("promise_"): return i
	for i in pick_rows.size():
		if demo_lie != bool(pick_rows[i].card.truth): return i
	return 0

# check stills: --ivstill=名前[@コマ][+形][+fist][+deck][+meishi][+tv=on|tape],…  --ivout=フォルダ（1枚ずつ撮って終わる）
func _stills(spec: String):
	var out := "/tmp"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ivout="): out = a.substr(8)
	if Main.COVER and is_instance_valid(Main.COVER): Main.COVER.queue_free()
	Main.COVER = null
	var k := 0
	for item in spec.split(","):
		var parts := item.split("+")
		var nm := parts[0].get_slice("@", 0); var fr := int(parts[0].get_slice("@", 1)) if parts[0].contains("@") else 0
		var form := "seiza"; var fist := 0.0
		for q in range(1, parts.size()):
			var w := String(parts[q])
			if w == "fist": fist = 1.0
			elif w == "lie" and band: band_z = BAND_LIE; band_to = BAND_LIE; _band_aim()   # （帯が下りたところ）
			elif w == "deck": _set_deck(true)
			elif w == "meishi": meishi.visible = true
			elif w == "cuff": cuff_on = true
			elif w.begins_with("tv="):
				if screen_mat: screen_mat.set_shader_parameter("on", 1.0 if w == "tv=on" else 2.0)
				if screen_lb and w != "tv=on": screen_lb.text = "ＲＥＣ　２：００"
			elif w.begins_with("t="): t_scene = float(w.substr(2))
			else: form = w
		if ppl.has("kikite"): ppl.kikite.from = form; ppl.kikite.to = form; ppl.kikite.k = 1.0; ppl.kikite.pen = ""
		if ppl.has("mio"): ppl.mio.fist = fist; ppl.mio.fist_to = fist
		for p in ppl: _pose(ppl[p], 0.0)
		if cuff_on and not cuff_done: cuff_done = true; _cuff_stain()
		if SHOTS.has(nm) or cuts.shots.has(nm) or ASKER.has(nm):
			_cut(nm); var fs := frames; frames = []; _set_cam(fs[clampi(fr, 0, fs.size() - 1)])
		else: _still(nm)
		for i in 8: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%02d_%s.png" % [out, k, item.replace("@", "_").replace("+", "_").replace("=", "")]); k += 1
	get_tree().quit()

# ================================================================ the script runner
var ended := false
func _run():
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ivstill="): await _stills(a.substr(10)); return
	var nm: String = ["", "一", "二", "三"][which]
	if not blocks.has(nm): print("SCRIPT ERROR interview: no block for ", which); _finish(); return
	await _block(nm)
	if not ended: _finish()

func _block(name: String):
	if not blocks.has(name): print("SCRIPT ERROR interview: no block ", name); fails += 1; return
	print("IV block ", name)
	var q: Array = blocks[name]
	var i := 0
	while i < q.size() and not ended:
		var e: Dictionary = q[i]; i += 1
		if e.has("do") and String(e["do"]) == "go":
			var to := String(e.arg)
			if blocks.has(to): await _block(to)
			else: print("IV go ", to); _finish()
			return
		await _one(e)

func _one(e: Dictionary):
	if e.has("cond") and not flag(String(e.cond)): return
	if e.has("who"):
		var text := String(e.text)
		print("SAY %s：%s" % [e.who, text])
		if e.who == "澪" and ppl.has("mio"): ppl.mio.look_to = Vector2(0, 4.0)
		await _type(_say_row(String(e.who), text))
	elif e.has("note"):
		print("SAY %s" % e.note)
		note_lb.text = T(String(e.note)); await _hold(2.2); note_lb.text = ""
	elif e.has("pick"):
		await _pick(e)
	elif e.has("do"):
		var a := String(e.arg)
		match String(e["do"]):
			"card": await _card(a)
			"cut":
				var d := _cut(a, float(e.arg2) if String(e.arg2) != "" else 0.0)
				# a cut that moves is watched to its end before the talk goes on, unless it was given a length to talk over
				if String(e.arg2) == "" and frames.size() > 1 and _moves(a): await _hold(d)
			"cam": _still(a)
			"hand": _form("kikite", a if a != "none" else "seiza")
			"wait": await _hold(float(a))
			# 2026-11-28 (user: "証言二の選択音はなしにします"): the novel-game "decision" chime never sounds, even if a script asks for it
			"sound":
				if a != "決定": Snd.one(self, a, -6.0)
			"choose_in": choose_cam = true
			"hush": hush = a
			"clipping": await _clip_look()
			"fist":
				if ppl.has("mio"):
					ppl.mio.fist_to = 1.0; ppl.mio.tense = 1.0
					get_tree().create_timer(3.5 / demo_k).timeout.connect(_unfist)
			"pen_write":
				_form("kikite", "write", 0.5)
				if ppl.has("kikite"): ppl.kikite.pen = "write"; ppl.kikite.pen_t = 0.0
			"pen_stop":
				if ppl.has("kikite"): ppl.kikite.pen = "stop"; ppl.kikite.pen_t = 0.0
			"glance_hands":
				# she looks down at Mio's hands once, says nothing
				if ppl.has("kikite"):
					ppl.kikite.look_to = Vector2(0, 14.0)
					await _hold(1.4)
					ppl.kikite.look_to = Vector2.ZERO
			"cuff_stain": _cuff_stain()
			"card_on_table": await _card_on_table()
			"deck_play": await _deck_play()
			"silence": await _silence()
			"end": _finish()
			_: print("SCRIPT ERROR interview: ＞", e["do"]); fails += 1

func _moves(name: String) -> bool:
	if SHOTS.has(name) or ASKER.has(name): return true
	if not cuts.shots.has(name): return false
	var fs: Array = cuts.shots[name]
	return fs.size() > 1 and (fs[0].loc != fs[-1].loc or fs[0].at != fs[-1].at or fs[0].lens != fs[-1].lens)

# 試作289（第6章の「消えずに残る物」、ユーザー OK 2026-11-25「袖口と電池、賛成」）: the cuff she wiped the tripod with
# (第6章) keeps a brown mark. The left one: 選ぶ_手元 looks at her left side. Pressed onto the cuff from the camera side, warm
# enough that the print gives it orange dots on the blue sweater. Nobody speaks of it
var cuff_on := false
var cuff_done := false
func _cuff_stain(bone := "hand_l", col := Color(0.62, 0.3, 0.12), amax := 0.8):
	if not ppl.has("mio"): return
	var sk: Skeleton3D = ppl.mio.sk
	var bi := sk.find_bone(bone)
	if bi < 0: print("STORY interview cuff: no bone ", bone); return
	var ba := BoneAttachment3D.new(); ba.bone_idx = bi; sk.add_child(ba)
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new(); rng.seed = 6
	# a smear along the cuff's edge (u = around the wrist), thin across it (v = along the arm), its edge worn by the wash
	var nz := FastNoiseLite.new(); nz.seed = 6; nz.frequency = 0.09
	for y in 64:
		for x in 64:
			var d := Vector2((x - 32) / 30.0, (y - 36) / 13.0).length() + nz.get_noise_2d(x, y) * 0.45 + rng.randf_range(-0.05, 0.05)
			img.set_pixel(x, y, Color(col.r, col.g, col.b, clampf((1.0 - d) * 1.4, 0.0, amax)))
	var dc := Decal.new(); dc.texture_albedo = ImageTexture.create_from_image(img)
	dc.size = Vector3(0.06, 0.08, 0.045); dc.normal_fade = 0.0; dc.upper_fade = 0.0; dc.lower_fade = 0.0
	ba.add_child(dc)
	# the attachment follows the bone only after a frame; then the stain sits a few cm up the forearm from the wrist
	# (the bone's -Y), pressed straight down onto the back of the cuff (her hands rest in her lap)
	await get_tree().process_frame; await get_tree().process_frame
	if not is_instance_valid(dc): return
	dc.position = Vector3(0, -0.012, 0); dc.global_basis = Basis(Vector3.BACK, PI / 2.0); dc.global_position += Vector3.UP * 0.012
	print("STORY interview cuff stain at ", dc.global_position)

# 名刺：her hand goes out flat over the table with the card under her fingers, and leaves it in front of Mio
func _card_on_table():
	print("IV meishi")
	_cut("名刺")
	_form("kikite", "stroke", 0.8)
	# 2026-11-27（ユーザー赤字 #432「名刺を投げるアニメーションはやめたい。やるなら机の上に置いた名刺を示すとか」）: the card is
	# already on the table in front of Mio; her hand goes out to it and rests by it a moment (it no longer slides)
	meishi.visible = true
	meishi.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(4.0)), b2g(MEISHI_DOWN))
	await _hold(1.6)
	_form("kikite", "seiza", 1.0)
	await _hold(1.2)

# the deck: she has brought it; the tape goes in (heard), the set comes on, its blue, then the tape's picture
func _deck_play():
	print("IV deck")
	if ppl.has("kikite"): ppl.kikite.look_to = Vector2(-18.0, 4.0)
	if ppl.has("mio"): ppl.mio.look_to = Vector2(16.0, 2.0)
	_cut("テレビ_引き")
	_set_deck(true)
	Snd.one(self, "cassette_in", -8.0)
	await _hold(1.3)
	Snd.one(self, "tape_clunk", -8.0)
	await _hold(0.6)
	Snd.one(self, "iv_tv_on", -16.0)
	if screen_mat: screen_mat.set_shader_parameter("on", 1.0)
	await _hold(1.4)
	if screen_mat: screen_mat.set_shader_parameter("on", 2.0)
	if screen_lb: screen_lb.text = "ＲＥＣ　２：００"
	await _hold(1.0)

# 証言 二の終わり：she does not answer. Her hands in her lap, the room's sound, then the cut
func _silence():
	print("IV silence")
	_clear(lines_box)
	_cut("澪_手_沈黙")
	if ppl.has("mio"): ppl.mio.look_to = Vector2(0, 9.0); ppl.mio.tense = 0.8
	await _hold(4.5)

func _card(arg: String):
	var p := arg.split("｜")
	var rows := [[p[0].strip_edges(), 46, 40], [p[1].strip_edges() if p.size() > 1 else "", 150, 0]]
	var c: ColorRect = Main.make_card(self, rows, Type.card())
	print("SAY （カード）%s" % rows[1][0])
	for i in Main.CARD_SETTLE: await get_tree().process_frame   # (試作361 #8: the long first frames of loading do not count as the card's time)
	if Main.COVER and is_instance_valid(Main.COVER): Main.COVER.queue_free()
	Main.COVER = null
	await _hold(CARD_SEC)
	c.get_parent().queue_free()

func _finish():
	if ended: return
	ended = true
	print("DEMO DONE interview %d fails=%d" % [which, fails])
	if only: get_tree().quit(); return
	load("res://scripts/order.gd").go(self, "i%d" % which)

# ---------------------------------------------------------------- 2026-12-10（レビューで採った件 18「手元の指の関節の影」）
# The generated hands are one smooth skin: in the close shots of the table (k5_手元, the cards) the fingers read flat. Over
# each person an overlay multiplies in, along every finger bone, a little roundness (darker toward the finger's edges as
# seen) and at the two finger joints a thin crease with a soft shadow just past it. Taken from the bones each frame,
# after the skeleton is posed (the table hands' reach included).
const KNUCKLE_SH := """
shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
uniform vec3 seg_a[30];
uniform vec3 seg_b[30];
uniform float rad = 0.0105;
uniform float crease = 0.5;
varying vec3 wp;
varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment() {
	float m = 1.0;
	vec3 vd = normalize(CAMERA_POSITION_WORLD - wp);
	for (int i = 0; i < 30; i++) {
		vec3 a = seg_a[i]; vec3 ab = seg_b[i] - a;
		float L = length(ab);
		if (L < 0.001) continue;
		vec3 d = ab / L;
		float t = dot(wp - a, d);
		if (t < -0.006 || t > L + 0.004) continue;
		float r = length(wp - a - d * t);
		if (r > rad * 1.6) continue;
		// roundness: the skin turning away from the eye darkens
		float edge = 1.0 - abs(dot(wn, vd));
		m = min(m, 1.0 - 0.32 * smoothstep(0.35, 0.95, edge));
		// the joint at the segment's start: a crease, and a soft shade on its far side
		if (i % 3 != 0) {
			float c = 1.0 - smoothstep(0.0009, 0.0022, abs(t));
			float sh = smoothstep(0.0, 0.002, t) * (1.0 - smoothstep(0.002, 0.009, t));
			m = min(m, 1.0 - crease * c - 0.18 * sh);
		}
	}
	ALBEDO = vec3(m);
}
"""
const FINGERS := ["thumb", "index", "middle", "ring", "pinky"]
var knuckle := {}            # person key -> [material, [[b1,b2,b3] per finger per side]]
func _knuckles(p: Dictionary):
	var sk: Skeleton3D = p.sk
	var chains := []
	for side in ["l", "r"]:
		for f in FINGERS:
			var c := []
			for j in ["01", "02", "03"]: c.append(sk.find_bone("%s_%s_%s" % [f, j, side]))
			if c.has(-1): return
			chains.append(c)
	var mat := ShaderMaterial.new(); var sh := Shader.new(); sh.code = KNUCKLE_SH; mat.shader = sh
	for mi in (p.root as Node).find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_overlay = mat
	knuckle[p.key] = [mat, chains]
	sk.skeleton_updated.connect(_knuckle_tick.bind(p))

func _knuckle_tick(p: Dictionary):
	var sk: Skeleton3D = p.sk
	var mat: ShaderMaterial = knuckle[p.key][0]
	var A := PackedVector3Array(); var B := PackedVector3Array()
	var gt := sk.global_transform
	for c in knuckle[p.key][1]:
		var q := [gt * sk.get_bone_global_pose(c[0]).origin, gt * sk.get_bone_global_pose(c[1]).origin, gt * sk.get_bone_global_pose(c[2]).origin]
		var tip: Vector3 = q[2] + (q[2] - q[1]) * 0.85
		A.append(q[0]); B.append(q[1]); A.append(q[1]); B.append(q[2]); A.append(q[2]); B.append(tip)
	mat.set_shader_parameter("seg_a", A); mat.set_shader_parameter("seg_b", B)

func _dots(s: String) -> int:   # where her voice stops: the 「……」, or the English "..."
	return maxi(s.find("…", 1), s.find("...", 1))
