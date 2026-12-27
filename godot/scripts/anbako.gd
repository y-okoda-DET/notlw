## 「暗箱」：第3章 一時、居間（2026-12-26、ユーザーの指示文 docs/資料/暗箱_指示文_2026-12-26.md。1回目は居間だけの試作）。
## 誰も頼まない発見。澪が貼ったテープの端をめくり、ランタンとろうそくを消すと、板のすき間から入った光が、外の景色を部屋の中に
## 逆さに映す。スクリーンを引き出すと一つの像になり、灯りを点けて消すと、車から降りた夏希が同じ回数だけスマホの光を返す。
##
## 作り：穴に置いた目（SubViewport）で外を写し、部屋の壁・家具・布に、穴を通る光線のとおりに映す（PROJ。だから向きも大きさも
## 明るさも、置いた所で勝手に決まる。穴に近い布は小さく明るく、遠い布は大きく暗い）。スクリーンは家の一つの網に溶けているので、
## 夜の初めにその三角だけを切り出して、動かせる物にする（_cut_screen）。
## 目的・説明・達成の知らせは出さない。見つけなかった人には何も変わらない。
extends Node3D

const HW := preload("res://scripts/handwork.gd")
const SCR0 := Vector3(0.4275, 1.75, 1.35)        # plan: the middle of the cloth as it stands before the west window
const EYES_FIRST := 20.0                         # s: her eyes in the dark, the first time
const EYES_NEXT := 3.0
const LAMPS := ["lantern_living", "candle_dining"]
const COUNT_WAIT := 3.0                          # s after the last time it went dark: she has finished
const TIRED := 40.0                              # s: the arm comes down
const NAT_CAR := [5.25, -8.62]                   # plan: at the car's side
const NAT_AT := [4.65, -8.5]                     # (ch3.gd YARD_AT)

var st: Node; var main: Node; var player: Node3D
var hole := Vector3.ZERO
var flap := false
var on := {"lantern_living": true, "candle_dining": true}
var e0 := {}
var lv := {"lantern_living": 1.0, "candle_dining": 1.0}
var dark_t := 0.0
var been_dark := false
var eyes := 0.0                 # 0..1: how much of the picture her eyes have
var room := Vector2.ONE         # the baked light of this room and of the dining room, 1 as it was
var chunks := []                # the house's materials about here, with the two rooms' light in them
var dim_sh: Shader
var leaks := []                 # [lamp of another room, its strength]
var proj: ShaderMaterial
var clothed: ShaderMaterial
var vp_t := 0.0; var vp: SubViewport; var eye: Camera3D
var scr: Node3D; var scr_body: StaticBody3D; var held := false; var scr_moved := false
var hold_d := 1.1; var roll_t := 0.0
var lights_out := []            # the lamps outside: lit only while she watches
var phone: MeshInstance3D; var phone_l: OmniLight3D; var arm: SkeletonModifier3D
var nat := ""                   # "" | out | wave | answer | done | back
var nt := 0.0
var tired := 0.0
var offs := 0                   # how often it has gone dark since her arm went up
var last_off := -1.0
var answer_n := 0
var seen_t := 0.0
var answered := false
var said := false
var closing := 0.0
var look := ""
var t := 0.0

const PROJ := """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled;
uniform sampler2D img : source_color, filter_linear, repeat_disable;
uniform mat4 view;            // the world into the eye at the hole
uniform vec3 hole;
uniform vec2 tn;              // its half width and half height at one metre
uniform float amount = 0.0;
uniform float cloth = 0.22;   // how white what it falls on is
uniform float gain = 1.25;
uniform float both = 0.0;     // the cloth: it shows on its back too
uniform vec3 scr_c; uniform vec3 scr_n = vec3(1.0, 0.0, 0.0); uniform vec2 scr_h = vec2(0.0);
varying vec3 wp; varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment() {
	vec3 d = wp - hole; float r = length(d); vec3 n = d / r;
	vec3 c = (view * vec4(hole - n, 1.0)).xyz;          // straight on through the hole, to what is out there
	float ok = step(c.z, -0.01);
	vec2 uv = vec2(0.5) + 0.5 * vec2(c.x, -c.y) / (-c.z * tn);
	uv.x += 0.0016 * sin(uv.y * 46.0 + TIME * 1.7) * sin(uv.y * 7.0 - TIME * 0.6);   // the rain, running
	vec2 e = min(uv, 1.0 - uv); ok *= smoothstep(0.0, 0.06, min(e.x, e.y)) * step(wp.x + 4.8, 4.05);
	float bl = 0.0015; vec3 s = vec3(0.0); float w = 0.0;
	for (int i = -2; i <= 2; i++) for (int j = -2; j <= 2; j++) { float g = exp(-0.35 * float(i * i + j * j)); s += g * texture(img, uv + vec2(float(i), float(j) * 1.6) * bl).rgb; w += g; }
	float l = dot(s / w, vec3(0.30, 0.55, 0.15));
	l = pow(clamp(l * gain, 0.0, 1.35), 0.80);
	vec3 col = mix(vec3(0.04, 0.16, 0.34), vec3(0.95, 0.93, 0.86), smoothstep(0.10, 0.95, l)) * l;   // dark blue, and the paper; no orange
	float face = both > 0.5 ? 1.0 : smoothstep(0.02, 0.35, -dot(wn, n));
	// what is behind the cloth has its shadow
	float dn = dot(n, scr_n); float tt = dot(scr_c - hole, scr_n) / (abs(dn) < 1e-4 ? 1e-4 : dn); vec3 q = hole + n * tt - scr_c;
	if (both < 0.5 && scr_h.x > 0.0 && tt > 0.0 && tt < r - 0.03 && abs(dot(q, cross(vec3(0.0, 1.0, 0.0), scr_n))) < scr_h.x && abs(q.y) < scr_h.y) ok = 0.0;
	ALBEDO = col * amount * cloth * ok * face * min(9.0 / (r * r), 3.0);
}"""

func setup(story: Node):
	st = story; main = story.main; player = story.player
	name = "anbako"
	for k in LAMPS:
		if main.lights.has(k) and is_instance_valid(main.lights[k]): e0[k] = float((main.lights[k] as Light3D).get_meta("e", (main.lights[k] as Light3D).light_energy))
	var gq: Dictionary = st._gap("g1")
	var s: Dictionary = HW.find_slit(main.S.env_node, gq.at, Vector3(0, 0, 1))
	var a: Vector3 = s.s0 if (s.s0 as Vector3).x < (s.s1 as Vector3).x else s.s1
	var b: Vector3 = s.s1 if a == s.s0 else s.s0
	hole = a.lerp(b, clampf(0.10 / a.distance_to(b), 0.0, 1.0))
	_cut_screen()
	print("ANBAKO hole plan(%.2f, %.2f) y=%.2f screen=%s" % [hole.x + 4.8, hole.z + 6.3, hole.y, scr != null])

# ---------------------------------------------------------------- the screen, out of the one mesh of the house
func _cut_screen():
	var boxes := [AABB(st.gp(0.38, 0.90, 0.81), Vector3(0.10, 1.05, 1.70)), AABB(st.gp(0.10, 1.42, 0.0), Vector3(0.57, 1.87, 0.66))]
	scr = Node3D.new(); scr.name = "screen_moved"; main.add_child(scr); scr.global_position = st.gp(SCR0.x, SCR0.y, 0.0)
	var got := 0
	for mi: MeshInstance3D in main.S.env_node.find_children("env_static*", "MeshInstance3D", true, false):
		var bb: AABB = mi.global_transform * mi.get_aabb()
		if not boxes.any(func(q): return bb.intersects(q)): continue
		var am := mi.mesh as ArrayMesh
		if am == null: continue
		var tf := mi.global_transform; var cut := ArrayMesh.new(); var part := ArrayMesh.new(); var mats := []; var pm := []; var any := false
		for k in am.get_surface_count():
			var ar := am.surface_get_arrays(k); var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]; var ix: PackedInt32Array = ar[Mesh.ARRAY_INDEX]
			var m: Material = mi.get_active_material(k)
			if ix.is_empty() or not boxes.any(func(q): return (tf * _aabb(v)).intersects(q)): cut.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar); mats.append(m); continue
			var inside := PackedByteArray(); inside.resize(v.size())
			for i in v.size():
				var w := tf * v[i]; var b := 0
				if boxes[0].has_point(w): b |= 1
				if boxes[1].has_point(w) and w.y > 0.004: b |= 2
				inside[i] = b
			var keep := PackedInt32Array(); var take := PackedInt32Array()
			for i in range(0, ix.size(), 3):
				if inside[ix[i]] & inside[ix[i + 1]] & inside[ix[i + 2]]: take.append_array([ix[i], ix[i + 1], ix[i + 2]])
				else: keep.append_array([ix[i], ix[i + 1], ix[i + 2]])
			if take.is_empty(): cut.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar); mats.append(m); continue
			any = true; got += take.size() / 3
			var a2 := ar.duplicate(); a2[Mesh.ARRAY_INDEX] = take; part.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a2); pm.append(m)
			if not keep.is_empty(): ar[Mesh.ARRAY_INDEX] = keep; cut.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar); mats.append(m)
		if not any: continue
		mi.mesh = cut
		for k in mats.size(): mi.set_surface_override_material(k, mats[k])
		var p := MeshInstance3D.new(); p.mesh = part; p.name = "cloth"; p.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		scr.add_child(p); p.global_transform = tf
		for k in pm.size(): p.set_surface_override_material(k, pm[k].duplicate() if pm[k] else null)
	if got == 0: scr.queue_free(); scr = null; print("ANBAKO no screen found"); return
	print("ANBAKO screen %d triangles" % got)
	# the box she bumps into goes with it
	for sb: StaticBody3D in main.find_children("*", "StaticBody3D", true, false):
		for cs: CollisionShape3D in sb.find_children("*", "CollisionShape3D", false, false):
			if cs.shape is BoxShape3D and cs.global_position.distance_to(st.gp(0.475, 1.75, 0.95)) < 0.12: cs.disabled = true; print("ANBAKO collider ", sb.name)
	scr_body = StaticBody3D.new(); var c2 := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(0.10, 1.9, 0.5)   # (its pole: past the cloth's edge she can brush by)
	c2.shape = bx; scr_body.add_child(c2); scr.add_child(scr_body); scr_body.position = Vector3(0, 0.95, 0)

func _aabb(v: PackedVector3Array) -> AABB:
	var b := AABB(v[0], Vector3.ZERO)
	for i in v.size(): b = b.expand(v[i])
	return b

func _cloth_mid() -> Vector3: return scr.global_transform * Vector3(0, 1.35, 0) if scr else Vector3.INF

# ---------------------------------------------------------------- what she can do
func in_room() -> bool:
	var p := player.global_position + Vector3(4.8, 0, 6.3)
	return p.y < 1.0 and p.x > -0.2 and p.x < 4.05 and p.z > -0.2 and p.z < 8.2

func _lamp_at(k: String) -> Vector3: return (main.lights[k] as Node3D).global_position

func looked() -> String:
	if not in_room() or closing > 0.0 or not st.trace.is_empty() or st.mode != st.FREE: return ""
	var c: Camera3D = player.get_node("Head/Camera")
	if not flap and st._looking_at(hole, 1.7, 14.0): return "tape"
	for k in LAMPS:
		if e0.has(k) and st._looking_at(_lamp_at(k), 1.9, 13.0): return k
	if scr and st._looking_at(_cloth_mid(), 2.1, 24.0): return "screen"
	return ""

func note() -> String:
	match look:
		"tape": return "［テープの端］"
		"lantern_living": return "［ランタン］"
		"candle_dining": return "［ろうそく］"
		"screen": return "［スクリーン］"
	return ""

# true: the press was for something of hers
func press() -> bool:
	if held: _let_go(); return true
	match look:
		"tape": _flap_start(); return true
		"lantern_living", "candle_dining": _lamp(look, not on[look]); return true
		"screen": held = true; hold_d = clampf(Vector2(player.global_position.x - scr.global_position.x, player.global_position.z - scr.global_position.z).length(), 0.70, 1.0); (scr_body.get_child(0) as CollisionShape3D).disabled = true; st.Sound.one(st, "ch3_blanket", -14.0, _cloth_mid()); return true
	return false

func _let_go():
	print("ANBAKO screen left plan(%.2f, %.2f) yaw=%.0f" % [scr.global_position.x + 4.8, scr.global_position.z + 6.3, rad_to_deg(scr.global_rotation.y)])
	held = false; (scr_body.get_child(0) as CollisionShape3D).disabled = Vector2(player.global_position.x - scr.global_position.x, player.global_position.z - scr.global_position.z).length() < 0.5; st.Sound.one(st, "ch3_blanket", -18.0, _cloth_mid())

func _flap_start():
	var gq: Dictionary = st._gap("g1"); var n := Vector3(0, 0, 1)
	var s: Dictionary = HW.find_slit(main.S.env_node, gq.at, n)
	var old: Array = gq.get("strips", [])
	if is_instance_valid(gq.get("tape")): (gq.tape as Node3D).visible = false
	var h: Node = st._hand_work()
	if old.is_empty(): old = h.put(s, n)
	st.trace = {"gq": gq}; st.note_lb.text = ""; h.expo = 0.45
	h.peel_lim = 0.17; h.begin_peel(gq, s, n, old, 0.10, _flapped.bind(gq))
	h.ru = 0.0 if h.P(0, 0).x < h.P(h.L, 0).x else h.L   # (the end by the window's middle: the picture comes in where the screen can go)
	h.quit_cb = func(): gq["strips"] = h.strips.duplicate(); st.trace = {}

func _flapped(gq: Dictionary):
	flap = true; gq["strips"] = st.hw.strips.duplicate(); st.trace = {}
	print("ANBAKO flap t=%.1f" % st.t_now)

func _lamp(k: String, to: bool):
	if on[k] == to: return
	on[k] = to
	var l: Light3D = main.lights[k]
	st.Sound.one(st, "tape_clunk" if k == "lantern_living" else "ch3_blanket", -16.0, l.global_position)
	for mi: MeshInstance3D in main.S.env_node.find_children("lampshade_" + k + "*", "MeshInstance3D", true, false): mi.visible = to or k == "lantern_living"
	for mi: MeshInstance3D in main.S.env_node.find_children("lampshade_" + k + "*", "MeshInstance3D", true, false):
		if k == "lantern_living" and mi.get_active_material(0) is BaseMaterial3D:
			if not mi.has_meta("own"): mi.material_override = mi.get_active_material(0).duplicate(); mi.set_meta("own", 1)
			(mi.material_override as BaseMaterial3D).emission_enabled = to
	if not to and nat == "gone" and not answered: nat = ""   # (the house has gone dark again: she gets out again)
	if k == "lantern_living" and not to: st.set_flag("anbako_dark")   # (第6章: it did not burn the whole night)
	print("ANBAKO lamp %s %s t=%.1f" % [k, to, st.t_now])
	if k == "lantern_living" and not to and nat == "wave" and flap: offs += 1; last_off = t; print("ANBAKO off ", offs)

# ---------------------------------------------------------------- 第6章の夜明け（指示文【5】、4回目の手2）: of those who saw it at one. The boards let the first
# light in, and before it is only light it is, for some seconds, what stands outside: the car, upside down, where it was. No one by it.
# It stays until she has had it before her (from the hall, or in the room), then goes over into the white (＞screen_light's own). Nothing says so
const DAWN_SCR := [1.25, 2.75]   # where the car falls on it, turned half to the hall: seen square from the door
var dn_t := -1.0; var dn_see := 0.0; var dn_k := 0.0; var dn_done: Callable
func dawn(story: Node, done: Callable):
	setup(story); dn_done = done; on.lantern_living = false; on.candle_dining = false
	if scr:
		var p: Vector3 = st.gp(DAWN_SCR[0], DAWN_SCR[1], 0.0); var h: Vector3 = (hole - p).normalized() + (st.gp(4.2, 3.3, 0.0) - p).normalized()
		scr.global_position = p; scr.global_rotation.y = atan2(-h.z, h.x); scr_moved = true
	_make(); leaks.clear()
	var ev := Environment.new(); ev.background_mode = Environment.BG_COLOR; ev.background_color = Color(0.80, 0.88, 1.0); ev.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; ev.ambient_light_color = Color(0.70, 0.80, 1.0); ev.ambient_light_energy = 0.55
	eye.environment = ev; dn_t = 0.0
	print("ANBAKO dawn t=%.1f" % st.t_now)
var DN_AMT := 2.0
func dawn_tick(dt: float):
	if dn_t < 0.0: return
	dn_t += dt
	for a_ in OS.get_cmdline_user_args(): if a_.begins_with("--dnamt="): DN_AMT = float(a_.substr(8))   # check only
	var cam: Camera3D = player.get_node("Head/Camera")
	if dn_k > 0.8 and (_sees(cam, st.gp(0.05, 3.9, 1.45)) or scr and _sees(cam, _cloth_mid())): dn_see += dt
	var going := dn_see > 4.5
	if going and dn_done.is_valid(): dn_done.call(); dn_done = Callable()
	dn_k = move_toward(dn_k, 0.0 if going else 1.0, dt / (3.5 if going else 5.0))
	vp_t -= dt
	# (2026-12-27: whoever walked past it without a look had the whole outdoors drawn a second time to the chapter's end: only while the
	# wall or the cloth is where she looks, from this floor)
	var near := false
	for q in [st.gp(0.05, 3.9, 1.45), st.gp(0.6, 6.5, 1.2), _cloth_mid() if scr else st.gp(1.2, 5.6, 1.5)]: near = near or absf(cam.global_position.y - (q as Vector3).y) < 1.6 and cam.global_position.distance_to(q) < 8.5 and (-cam.global_basis.z).angle_to((q as Vector3) - cam.global_position) < deg_to_rad(62.0)
	if vp_t <= 0.0 and (near or dn_t < 0.5): vp_t = 1.0 / 15.0; vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	for l in lights_out: (l as Light3D).light_energy = float(l.get_meta("e")) * 1.5 if near or dn_t < 0.5 else 0.0
	if scr: proj.set_shader_parameter("scr_c", scr.global_position + Vector3(0, 1.75, 0)); proj.set_shader_parameter("scr_n", scr.global_basis.x.normalized()); proj.set_shader_parameter("scr_h", Vector2(0.78, 0.47))
	var a := dn_k * dn_k * (3.0 - 2.0 * dn_k); proj.set_shader_parameter("amount", DN_AMT * 0.42 * a); clothed.set_shader_parameter("amount", DN_AMT * a)   # (the walls round it lower: the cloth is what is looked at)
	if going and dn_k <= 0.0:
		dn_t = -1.0; vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		for l in lights_out: (l as Light3D).light_energy = 0.0

func is_dark() -> bool: return not on.lantern_living and not on.candle_dining

# ---------------------------------------------------------------- the picture
func _make():
	var tn := Vector2(tan(deg_to_rad(37.0)), tan(deg_to_rad(25.0)))
	vp = SubViewport.new(); vp.size = Vector2i(800, int(800 * tn.y / tn.x)); vp.render_target_update_mode = SubViewport.UPDATE_DISABLED; vp.msaa_3d = Viewport.MSAA_2X; add_child(vp)
	eye = Camera3D.new(); vp.add_child(eye); eye.near = 0.30; eye.far = 45.0; eye.fov = 50.0
	var at := hole + Vector3(0, 0, -0.10)
	eye.global_transform = Transform3D(Basis(), at).looking_at(st.gp(NAT_AT[0] - 0.6, NAT_AT[1], 0.75), Vector3.UP)
	eye.make_current()
	# out there it is lit for the picture alone, brighter than the night is: she has to be a person at one look
	var car: Vector3 = st.gp(6.3, -8.0, 0.0)
	for q in [[Color(0.70, 0.82, 1.0), 1.2, 13.0, st.gp(2.4, -12.8, 3.2)], [Color(1.0, 0.86, 0.66), 1.2, 3.0, car + Vector3(0, 0.95, 0)], [Color(0.80, 0.88, 1.0), 0.9, 7.5, st.gp(3.6, -4.6, 2.4)]]:
		var l := OmniLight3D.new(); l.light_color = q[0]; l.set_meta("e", q[1]); l.light_energy = 0.0; l.omni_range = q[2]; l.omni_attenuation = 0.7; l.light_volumetric_fog_energy = 0.0; l.light_specular = 0.2; add_child(l); l.global_position = q[3]; lights_out.append(l)
	proj = ShaderMaterial.new(); var sh := Shader.new(); sh.code = PROJ; proj.shader = sh
	proj.set_shader_parameter("img", vp.get_texture()); proj.set_shader_parameter("hole", hole); proj.set_shader_parameter("tn", tn)
	proj.set_shader_parameter("view", Projection(eye.global_transform.affine_inverse()))
	clothed = proj.duplicate(); clothed.set_shader_parameter("cloth", 1.0); clothed.set_shader_parameter("both", 1.0)
	# the meshes of the house go through several rooms: the baked light goes out by where a point is (in here, the dining room), not by the mesh
	dim_sh = Shader.new(); dim_sh.code = (load("res://shaders/lightmapped.gdshader") as Shader).code.replace("uniform float bounce = 1.0;", "uniform float bounce = 1.0;\nuniform vec2 rooms = vec2(1.0);   // this room, the dining room\nvarying vec3 wp;\nvoid vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz + vec3(4.8, 0.0, 6.3); }").replace("* bounce", "* bounce * mix(1.0, mix(rooms.x, rooms.y, smoothstep(3.6, 5.6, wp.z)), (1.0 - smoothstep(3.94, 4.06, wp.x)) * (1.0 - step(2.6, wp.y)))")
	var made := {}
	var all: Array = main.S.env_node.find_children("env_static*", "MeshInstance3D", true, false)
	if scr: all.append_array(scr.find_children("cloth*", "MeshInstance3D", true, false))
	for mi: MeshInstance3D in all:
		var bb: AABB = mi.global_transform * mi.get_aabb(); var p := bb.position + Vector3(4.8, 0, 6.3)
		if p.y > 2.4 or p.x > 3.9 or p.y + bb.size.y < 0.3 or p.z + bb.size.z < 0.1: continue
		mi.material_overlay = clothed if String(mi.name).begins_with("cloth") else proj
		for k in mi.mesh.get_surface_count():
			var m := mi.get_active_material(k) as ShaderMaterial
			if m == null: continue
			if not made.has(m):
				var m2 := m.duplicate() as ShaderMaterial; m2.shader = dim_sh; made[m] = m2; main.lm_mats.append(m2); chunks.append(m2)
				var bn = m.get_shader_parameter("bounce"); if bn != null: m2.set_shader_parameter("bounce", bn)
			mi.set_surface_override_material(k, made[m])
	_leaks()
	print("ANBAKO picture made, %d materials" % chunks.size())

func _leaks():
	leaks.clear()
	# the hall's and the cellar's lamps have no shadows: they came through the walls into the dark. While it is dark in here they are low
	for l: Light3D in main.lights.values().filter(func(q): return q is Light3D):
		if l.shadow_enabled and l != main.lights.get("fresnel_key") or l.name in LAMPS or main.lights.find_key(l) in LAMPS: continue
		if l is DirectionalLight3D: leaks.append([l, l.light_energy]); continue
		if l == main.lights.get("fresnel_key"): leaks.append([l, float(l.get_meta("e", l.light_energy)), 0.12]); continue   # (its pool through the door stays, low)
		if not (l is OmniLight3D): continue
		var q: Vector3 = l.global_position + Vector3(4.8, 0, 6.3); var c := Vector3(clampf(q.x, 0.0, 4.0), clampf(q.y, 0.0, 2.45), clampf(q.z, 0.0, 8.0))
		if q.y < 2.7 and q.distance_to(c) > 0.02 and q.distance_to(c) < (l as OmniLight3D).omni_range: leaks.append([l, float(l.get_meta("e", l.light_energy))])

# 0時半（指示文【2】、ユーザー「その案を採る」：稲光は初めから二度）: before the first tape is on, as she comes into the living room, it
# lightens twice, and for a blink the woods stand small and upside down on the wall across from the window. No one says anything.
# Only while that wall is before her; with the tape on it does not come again.
var fl_n := 0; var fl_t := -1.0; var fl_wait := 0.0
func flash_tick(dt: float, sealed: bool):
	if fl_t < 0.0:
		fl_wait = maxf(fl_wait - dt, 0.0)
		if fl_n >= 2 or sealed or fl_wait > 0.0 or not in_room(): return
		var cam: Camera3D = player.get_node("Head/Camera"); var seen := false
		for p in [st.gp(0.05, 3.9, 1.45), st.gp(1.2, 5.6, 1.5)]: seen = seen or (-cam.global_basis.z).angle_to((p as Vector3) - cam.global_position) < deg_to_rad(27.0 if fl_n == 0 else 42.0)
		if not seen: return
		fl_t = 0.0; fl_n += 1; fl_wait = 2.2   # (the second close on the first, before she has turned away to the window)
		print("ANBAKO flash %d t=%.1f" % [fl_n, st.t_now])
		get_tree().create_timer(1.7 if fl_n == 1 else 2.4).timeout.connect(func(): st.Sound.one(st, "thunder2", -11.0, st.gp(2.6, -20.0, 12.0)))
	fl_t += dt
	var fl := exp(-pow((fl_t - 0.16) / 0.05, 2.0)) + 0.85 * exp(-pow((fl_t - 0.42) / 0.13, 2.0))
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE if fl_t < 0.9 else SubViewport.UPDATE_DISABLED
	for l in lights_out: (l as Light3D).light_energy = float(l.get_meta("e")) * (2.0 if fl_t < 0.9 else 0.0)
	proj.set_shader_parameter("amount", FL_AMT * fl); clothed.set_shader_parameter("amount", FL_AMT * 0.25 * fl)
	# 2026-12-26: over the lamp's own light on the wall nothing of it was to be seen. The whole sky is white for the blink, the woods black
	# against it, and the flames draw in at the clap of air (the lamp and the candles, and what the room has of them)
	if eye.environment == null:
		eye.environment = _white()
	var duck := 1.0 - 0.72 * smoothstep(0.02, 0.14, fl_t) * (1.0 - smoothstep(0.55, 1.0, fl_t))
	for k in LAMPS:
		if e0.has(k): main.lights[k].set_meta("e", e0[k] * duck); main.lights[k].light_energy = e0[k] * duck
	_room(Vector2.ONE * duck)
	if fl_t > 1.0: eye.environment = null; fl_t = -1.0; proj.set_shader_parameter("amount", 0.0); clothed.set_shader_parameter("amount", 0.0)
var FL_AMT := 4.0
# the lamps as they are at one o'clock, if all this was made ready at half past twelve
func fresh():
	for k in LAMPS:
		if main.lights.has(k) and is_instance_valid(main.lights[k]): e0[k] = float((main.lights[k] as Light3D).get_meta("e", (main.lights[k] as Light3D).light_energy))
	if vp: _leaks()

func _picture(want: bool):
	if vp == null and (want or not on.lantern_living or not on.candle_dining): _make()
	if vp == null: return
	if want and scr: proj.set_shader_parameter("scr_c", scr.global_position + Vector3(0, 1.75, 0)); proj.set_shader_parameter("scr_n", scr.global_basis.x.normalized()); proj.set_shader_parameter("scr_h", Vector2(0.78, 0.47))
	# the outside is the house's whole outdoors drawn a second time: 15 times a second is enough for so soft a picture
	vp_t = maxf(vp_t - get_process_delta_time(), -0.1)
	if want and vp_t <= 0.0: vp_t += 1.0 / 15.0; vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	elif not want: vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	for l in lights_out: (l as Light3D).light_energy = float(l.get_meta("e")) if want else 0.0

# ---------------------------------------------------------------- Natsuki, by the car
func _nat_node() -> Node3D: return main.S.natsuki_node as Node3D
func _nat_come():
	if not main.S.has("natsuki_node") or st.yard_t >= 0.0 and not st.yard_gone: return
	nat = "out"; nt = 0.0
	var r: Node3D = st._rig("natsuki"); _nat_node().visible = true; r.visible = true
	var at: Vector3 = st.gp(NAT_CAR[0], NAT_CAR[1], 0.0); var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 2.5, at - Vector3.UP * 6.0); q.exclude = st._car_rids() + [player.get_rid()]
	var hit: Dictionary = player.get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty(): at.y = (hit.position as Vector3).y
	var d := hole - at; d.y = 0.0
	r.global_transform = Transform3D(Basis(Vector3.UP, atan2(-1.0, 0.1)), at)
	# on the cloth her hair went with the night behind her and her legs with the ground: a white patch with a lamp. The picture alone lifts all of her
	_figure(true)
	main.set_stand("natsuki", "talk/idle", 0.0)
	main.walk_to("natsuki", [[NAT_AT[0], NAT_AT[1], at.y]], func(): _nat_stand(), atan2(d.x, d.z))
	phone = MeshInstance3D.new(); var pb := SphereMesh.new(); pb.radius = 0.11; pb.height = 0.22; phone.mesh = pb
	var pm := StandardMaterial3D.new(); pm.emission_enabled = true; pm.emission = Color(0.92, 0.96, 1.0); pm.emission_energy_multiplier = 14.0; phone.material_override = pm; add_child(phone)
	phone_l = OmniLight3D.new(); phone_l.light_color = Color(0.86, 0.92, 1.0); phone_l.light_energy = 0.75; phone_l.omni_range = 4.5; phone_l.omni_attenuation = 0.35; phone_l.light_volumetric_fog_energy = 0.0; add_child(phone_l)
	phone.visible = false; phone_l.visible = false
	print("ANBAKO natsuki out t=%.1f" % st.t_now)

var figm := []   # (as white as her light, the light going out was a hand a little thinner: she is half as bright, and darker while it is out)
func _figure(want: bool):   # (an overlay does not draw on a skinned body here: the light is in her own materials)
	var c := 0
	for mi: MeshInstance3D in _nat_node().find_children("*", "MeshInstance3D", true, false):
		for i in mi.get_surface_override_material_count():
			var m := mi.get_active_material(i) as BaseMaterial3D
			if m == null: continue
			if not mi.has_meta("anb%d" % i): mi.set_meta("anb%d" % i, m); m = m.duplicate(); mi.set_surface_override_material(i, m)
			if want: m.emission_enabled = true; m.emission_texture = null; m.emission = Color(0.86, 0.93, 1.0); m.emission_energy_multiplier = 0.15; m.next_pass = null; figm.append(m); c += 1
			else: mi.set_surface_override_material(i, mi.get_meta("anb%d" % i)); mi.remove_meta("anb%d" % i)
	print("ANBAKO figure %s %d" % [want, c])

func _nat_stand():
	if nat != "out": return
	nat = "wave"; nt = 0.0; tired = 0.0; offs = 0; last_off = -1.0
	var sk: Skeleton3D = _nat_node().find_children("*", "Skeleton3D", true, false)[0]
	arm = load("res://scripts/reach.gd").new(); arm.side = "r"; arm.w = 0.0; arm.pole = Vector3.DOWN; sk.add_child(arm)
	print("ANBAKO wave t=%.1f" % st.t_now)

func _nat_tick(dt: float):
	if nat == "": 
		if is_dark() and flap and dark_t > (7.0 if not been_dark or eyes < 0.9 else 2.0) and not answered: _nat_come()
		return
	nt += dt
	var r: Node3D = st._rig("natsuki"); var b := r.global_basis.orthonormalized(); var lit := false
	if nat in ["wave", "answer", "done"] and is_instance_valid(arm):
		arm.w = move_toward(arm.w, 1.0, dt / 1.1)
		var sw := sin(t * 2.1) * (1.0 if nat == "wave" else 0.15)
		arm.target = r.global_position + b * Vector3(-0.36 - 0.16 * sw, 1.80, 0.20); lit = true
		var hp: Vector3 = arm.hand_at + arm.arm_dir * 0.13 if arm.hand_at != Vector3.INF else arm.target
		phone.global_position = hp; phone.basis = b; phone_l.global_position = r.global_position + b * Vector3(-0.5, 1.35, 1.0)
	match nat:
		"wave":
			if offs > 0 and is_dark() and t - last_off > COUNT_WAIT and eyes > 0.75: nat = "answer"; nt = -0.7; answer_n = mini(offs, 5); print("ANBAKO answer %d t=%.1f" % [answer_n, st.t_now])
			elif offs == 0 and tired > TIRED: _nat_back()
			if eyes > 0.9: tired += dt   # (she is not tired before she could be seen)
		"answer":
			if nt > 0.0:
				var k := fmod(nt, 1.25); lit = not (nt < answer_n * 1.25 and k < 0.62)
			if nt > answer_n * 1.25 + 0.6:
				nat = "done"; nt = 0.0
				if not answered: answered = true; st.set_flag("anbako_answer", answer_n); st.set_flag("anb%d" % answer_n)   # (anb1..anb5: the lines of the later chapters that say the number)
				offs = 0
		"done":
			if not said and nt > 1.4: said = true; st._say_tes(st.B("暗箱.返事.%d" % int(st.get_flag("anbako_answer", 1)))[0].text)
			if nt > 2.4: nat = "wave"; nt = 0.0; tired = 0.0   # (she may go on: Natsuki goes on answering)
		"back":
			lit = false
	if is_instance_valid(phone): phone.visible = lit; phone_l.visible = lit
	for m: BaseMaterial3D in figm: m.emission_energy_multiplier = move_toward(m.emission_energy_multiplier, 0.15 if lit or nat == "out" else 0.075, dt * 0.6)

func _nat_back():
	nat = "back"; nt = 0.0
	if is_instance_valid(arm): arm.queue_free()
	main.walk_to("natsuki", [[NAT_CAR[0], NAT_CAR[1], st._rig("natsuki").global_position.y]], func(): _nat_gone())
	print("ANBAKO natsuki back t=%.1f" % st.t_now)

func _nat_gone():
	_figure(false)
	if is_instance_valid(arm): arm.queue_free()
	if is_instance_valid(phone): phone.queue_free()
	if is_instance_valid(phone_l): phone_l.queue_free()
	if nat != "": st._hide("natsuki"); _nat_node().visible = false; main.walkers.erase("natsuki")
	nat = "gone" if nat != "" else ""

# ---------------------------------------------------------------- every frame, while she is free to go about at one
func tick(dt: float):
	t += dt
	look = "" if held else looked()
	st.mission_off = in_room() and (flap or held or been_dark or is_dark())
	if held: _drag(dt)
	if closing > 0.0: _close_tick(dt); return
	var d := is_dark()
	if d: dark_t += dt
	else: dark_t = 0.0
	var need := EYES_NEXT if been_dark else EYES_FIRST
	if d and flap: eyes = minf(1.0, eyes + dt / need); been_dark = been_dark or eyes >= 1.0
	else: eyes = maxf(0.0, eyes - dt / 0.12)
	# the lamps
	for k in LAMPS:
		if not e0.has(k): continue
		var l: Light3D = main.lights[k]; lv[k] = move_toward(lv[k], 1.0 if on[k] else 0.0, dt / 0.06)
		l.set_meta("e", e0[k] * lv[k]); if lv[k] < 1.0 or String(l.get_meta("flick", "")) == "": l.light_energy = e0[k] * lv[k]
	_picture(flap and (d or eyes > 0.0) and in_room())
	var l1: float = lv.lantern_living; var l2: float = lv.candle_dining
	var sg := _sign(dt)   # (0..1: the gust)
	if sg > 0.0:
		for k in LAMPS: if e0.has(k): main.lights[k].light_energy = e0[k] * lv[k] * (1.0 - SG_DUCK * sg)
	_room(Vector2(0.03 + 0.80 * l1 + 0.17 * l2, 0.03 + 0.30 * l1 + 0.67 * l2) * (1.0 - SG_DUCK * sg))
	if vp != null:
		var a := eyes * eyes * (3.0 - 2.0 * eyes) * (1.0 if d else 0.06)
		proj.set_shader_parameter("amount", a * 2.6); clothed.set_shader_parameter("amount", a * 2.6)
	if sg > 0.0 and vp != null:   # (after _picture, which has put the outside away)
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		for l in lights_out: (l as Light3D).light_energy = float(l.get_meta("e")) * 2.0
		if eye.environment == null: eye.environment = _white()
		var fl := sg * (0.62 + 0.38 * pow(sin(sg_t * 5.2 + 0.4), 2.0) + 0.10 * sin(sg_t * 23.0))   # (far lightning, inside the clouds)
		proj.set_shader_parameter("amount", SG_AMT * fl); clothed.set_shader_parameter("amount", SG_AMT * 0.25 * fl)
	if flap: _nat_tick(dt)
	# seen: the picture in one piece on the cloth, before her
	if d and eyes > 0.7 and scr and nat in ["out", "wave", "answer", "done"] and st._looking_at(_cloth_mid(), 5.0, 26.0) and _on_cloth(st._rig("natsuki").global_position + Vector3(0, 1.3, 0)):
		seen_t += dt
		if seen_t > 2.0 and not st.has_flag("anbako_seen"): st.set_flag("anbako_seen", true); print("ANBAKO seen t=%.1f" % st.t_now)
	if (is_dark() or flap or not on.lantern_living or not on.candle_dining) and not in_room() and player.global_position.y < 1.0: _close()

# 2026-12-27（ユーザー、札「足す」：1時、外の光が壁に一度だけひとりでに映る）: a gust gets under the end of her tape. It lifts and
# trembles for two seconds, the flames draw in, and by the far lightning what is outside stands upside down on the wall across from
# the window; then the tape lies down again. Once, while that wall is before her, from the room or from the hall by its door. No words. --nosign: without it
func _white() -> Environment:   # the whole sky white for the blink, the woods black against it
	var ev := Environment.new(); ev.background_mode = Environment.BG_COLOR; ev.background_color = Color(0.92, 0.96, 1.0); ev.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; ev.ambient_light_color = Color(0.5, 0.6, 0.75); ev.ambient_light_energy = 0.05
	return ev
const SG_DUCK := 0.60
var SG_AMT := 1.8
var sg_t := -1.0; var sg_done := false; var sg_see := 0.0; var sg_strips := []
func _sign_seen() -> bool:
	var cam: Camera3D = player.get_node("Head/Camera"); var p := player.global_position + Vector3(4.8, 0, 6.3)
	if p.y > 1.0 or not (in_room() or (p.x < 5.6 and p.z > 1.6 and p.z < 5.0)): return false
	return _sees(cam, st.gp(0.05, 3.9, 1.45)) or _sees(cam, st.gp(1.2, 5.6, 1.5))
func _sees(cam: Camera3D, w: Vector3) -> bool:
	var c := cam.global_position
	if (-cam.global_basis.z).angle_to(w - c) > deg_to_rad(26.0): return false
	var q := PhysicsRayQueryParameters3D.create(c, w); if player is CollisionObject3D: q.exclude = [(player as CollisionObject3D).get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return hit.is_empty() or c.distance_to(hit.position) > c.distance_to(w) - 0.6
func _sign(dt: float) -> float:
	if sg_t < 0.0:
		if sg_done or "--nosign" in OS.get_cmdline_user_args() or flap or is_dark() or been_dark or held or not st.trace.is_empty() or st.mode != st.FREE: return 0.0
		sg_see = sg_see + dt if _sign_seen() else 0.0
		if sg_see < 0.25: return 0.0
		if vp == null: _make()
		sg_done = true; sg_t = 0.0; sg_strips.clear(); var gq: Dictionary = st._gap("g1")
		for w in (gq.get("strips", []) as Array).map(func(q): return q.get("mi")) + [gq.get("tape")]:
			var mi := w as MeshInstance3D
			if mi == null or not is_instance_valid(mi) or not mi.is_inside_tree(): continue
			var b := mi.global_transform * mi.get_aabb(); var far := b.end if absf(b.end.x - hole.x) > absf(b.position.x - hole.x) else b.position
			if hole.x > b.position.x - 0.12 and hole.x < b.end.x + 0.12: sg_strips.append([mi, mi.global_transform, Vector3(far.x, 0.0, b.position.z), signf(far.x - hole.x) , maxf(absf(far.x - hole.x), 0.05)])
		st.Sound.one(st, "ch8_wind", -11.0, hole); st.Sound.one(st, "tape_rip", -19.0, hole)
		get_tree().create_timer(5.0).timeout.connect(func(): st.Sound.one(st, "thunder2", -20.0, st.gp(2.6, -20.0, 12.0)))
		print("ANBAKO sign t=%.1f plan(%.2f, %.2f) strips=%d" % [st.t_now, player.global_position.x + 4.8, player.global_position.z + 6.3, sg_strips.size()])
	sg_t += dt
	if "--signdump" in OS.get_cmdline_user_args() and sg_t > 1.0 and not has_meta("dumped"): set_meta("dumped", 1); vp.get_texture().get_image().save_png("/tmp/sg_vp.png")
	for a_ in OS.get_cmdline_user_args(): if a_.begins_with("--signamt="): SG_AMT = float(a_.substr(10))   # check only
	var a := smoothstep(0.0, 0.30, sg_t) * (1.0 - smoothstep(1.75, 2.25, sg_t))
	for q in sg_strips:
		if not is_instance_valid(q[0]): continue
		var ang := asin(clampf(0.055 * a * (0.8 + 0.2 * sin(sg_t * 21.0)) / float(q[4]), 0.0, 0.5)) * float(q[3]); var pv: Vector3 = q[2]
		(q[0] as Node3D).global_transform = Transform3D(Basis(), pv) * Transform3D(Basis(Vector3.UP, ang), Vector3.ZERO) * Transform3D(Basis(), -pv) * (q[1] as Transform3D)
	if sg_t > 2.3:
		for q in sg_strips:
			if is_instance_valid(q[0]): (q[0] as Node3D).global_transform = q[1]
		sg_t = -1.0; eye.environment = null; proj.set_shader_parameter("amount", 0.0); clothed.set_shader_parameter("amount", 0.0)
	return a

func _room(v: Vector2):
	if v == room: return
	room = v
	var k := lerpf(0.04, 1.0, clampf(maxf(v.x, v.y) * 1.4 - 0.05, 0.0, 1.0))
	for q in leaks:
		if not is_instance_valid(q[0]): continue
		var kk := maxf(k, float(q[2]) if q.size() > 2 else 0.0); (q[0] as Light3D).set_meta("e", float(q[1]) * kk); (q[0] as Light3D).light_energy = float(q[1]) * kk
	for m in chunks: (m as ShaderMaterial).set_shader_parameter("rooms", v)

# the screen, by its case: drawn after her as far as her arm lets it, pushed off when she comes close; its foot goes round the
# furniture, and the cloth turns to the light of its own accord
const FURN := [[1.55, 1.25, 2.30, 2.45], [0.07, 2.85, 1.05, 3.95], [2.90, 0.75, 3.75, 2.75], [0.0, 4.0, 0.60, 4.70], [3.20, 4.4, 4.05, 4.8]]   # plan x0, y0, x1, y1
func _drag(dt: float):
	var p := Vector2(player.global_position.x + 4.8, player.global_position.z + 6.3); var c := Vector2(scr.global_position.x + 4.8, scr.global_position.z + 6.3)
	var d := c - p; var r := d.length(); var to := c
	if r > hold_d: to = p + d / r * hold_d
	elif r < 0.62: to = p + d / maxf(r, 0.01) * 0.62
	to = c.lerp(to, 1.0 - exp(-dt * 7.0))
	to.x = clampf(to.x, 0.42, 3.6); to.y = clampf(to.y, 0.95, 5.4)
	for q in FURN:   # out of it by the nearest side
		var n := Vector2(clampf(to.x, q[0], q[2]), clampf(to.y, q[1], q[3])); var o := to - n; var g := o.length()
		if g > 0.0001 and g < 0.20: to = n + o / g * 0.20
		elif g <= 0.0001:
			var e := [to.x - q[0], q[2] - to.x, to.y - q[1], q[3] - to.y]; var m: float = e.min(); var k := e.find(m)
			if k == 0: to.x = q[0] - 0.20
			elif k == 1: to.x = q[2] + 0.20
			elif k == 2: to.y = q[1] - 0.20
			else: to.y = q[3] + 0.20
	if to.distance_to(c) > 0.0004: roll_t += to.distance_to(c)
	if to.distance_to(Vector2(SCR0.x, SCR0.y)) > 0.15: scr_moved = true
	if roll_t > 0.55: roll_t = 0.0; st.Sound.one(st, "ch3_blanket", -20.0, scr.global_position)
	scr.global_position = st.gp(to.x, to.y, 0.0)
	var h := hole - scr.global_position
	if scr_moved: scr.global_rotation.y = lerp_angle(scr.global_rotation.y, atan2(-h.z, h.x), 1.0 - exp(-dt * 3.0))   # (the cloth faces plan +x as it stands)
	if p.distance_to(to) > 2.4: _let_go()

# where a point out there falls on the cloth: true when it does
func _on_cloth(q: Vector3) -> bool:
	if scr == null: return false
	var n := scr.global_basis.x.normalized(); var v := hole - q; var dn := v.dot(n)
	if absf(dn) < 0.0001: return false
	var c := scr.global_position + Vector3(0, 1.75, 0); var k := (c - q).dot(n) / dn
	if k < 1.0: return false
	var h := q + v * k - c
	return absf(h.y) < 0.44 and absf(h.dot(Vector3.UP.cross(n))) < 0.74

# on her way out: the lantern and the candle lit again, the end pressed back down. In short
var shade: ColorRect
func _close():
	if held: _let_go()
	closing = 0.001; look = ""
	player.move_enabled = false
	var cl := CanvasLayer.new(); cl.layer = 30; add_child(cl); shade = ColorRect.new(); shade.color = Color(0.012, 0.045, 0.05, 0.0); shade.set_anchors_preset(Control.PRESET_FULL_RECT); cl.add_child(shade)

func _close_tick(dt: float):
	var c0 := closing; closing += dt
	shade.color.a = smoothstep(0.0, 0.35, closing) * (1.0 - smoothstep(1.7, 2.2, closing))
	player.move_enabled = closing > 1.7
	if c0 < 0.5 and closing >= 0.5:
		if flap: st.Sound.one(st, "ch3_tape", -8.0, player.global_position)
		for k in LAMPS: if e0.has(k): _lamp(k, true); lv[k] = 1.0; (main.lights[k] as Light3D).set_meta("e", e0[k]); (main.lights[k] as Light3D).light_energy = e0[k]
		var gq: Dictionary = st._gap("g1")
		if flap:
			for q in gq.get("strips", []): if is_instance_valid(q.get("mi")): (q.mi as Node).queue_free()
			var rec: Dictionary = st.SEAL_STRIPS.get("g1", {}); gq["strips"] = []
			if not rec.is_empty(): gq["strips"] = st._hand_work().put(rec, Vector3(0, 0, 1))
			elif is_instance_valid(gq.get("tape")): (gq.tape as Node3D).visible = true
			if gq.has("off"): gq.erase("off")
			if gq.has("pn"): gq.erase("pn")
			(gq.player as AudioStreamPlayer3D).stop()
		flap = false; eyes = 0.0; dark_t = 0.0; _picture(false)
		_room(Vector2.ONE)
		if proj: proj.set_shader_parameter("amount", 0.0); clothed.set_shader_parameter("amount", 0.0)
		if nat != "": _nat_gone(); nat = ""
	if closing >= 2.2: closing = 0.0; shade.get_parent().queue_free(); player.move_enabled = true; print("ANBAKO closed t=%.1f" % st.t_now)
