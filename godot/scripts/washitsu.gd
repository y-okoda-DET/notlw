## 証言の部屋（八畳の客間）の上半分。2026-12-27（ユーザー、赤丸「このあたりがただの立体組合せにしか見えない」）：天井の際、横木、明かり窓を、
## 本物の和室の納まりで組む。寸法は柱 105 mm からの木割（『日本家屋構造 製図編』）：付鴨居 4/10、内法長押 9/10（鴨居のすぐ上に載り、柱の前を
## 通って、柱の面から成の 1/5 出る。上へ薄くなる）、天井廻縁 5/10（出は長押に同じ）、竿縁 3/10 角の猿頬で 1.5 尺ごと・床の間に平行、
## 天井板 1.2 尺の羽重ね、落掛は長押の 1.5〜2 枚分上。光（interview.gd BAND）には触れない：どの部材も、窓から澪へ来る日の道の外にある。
## Axes as in Blender's layout.json: x east, y north, z up; iv.b2g() turns them.
extends RefCounted

const D := 0.105
const W0 := -1.82; const W1 := 1.82; const H := 2.40
const UCHI := 1.76                       # the kamoi's lower face
const NG0 := 1.80; const NG1 := 1.895    # the frieze rail
const PROUD := 0.03                      # a post's face, out from the plaster
const OUT := PROUD + 0.018               # the rail's and the ledge's, out from the plaster
const OTO := 2.10; const OTO_T := 0.045  # the alcove's lintel: the sun comes in under it

const WOOD := """shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform vec3 ax = vec3(1.0, 0.0, 0.0); uniform vec3 tone : source_color = vec3(0.30, 0.21, 0.14); uniform float seed = 0.0;
varying vec3 wp;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { wp = VERTEX; }
void fragment() {
	float a = dot(wp, ax); vec3 r = wp - ax * a; float c = r.x + r.y * 1.37 + r.z * 0.73;
	float w = n(vec2(a * 1.1 + seed * 7.0, c * 9.0 + seed)) * 0.05;
	float g = 0.55 * n(vec2(a * 2.2 + seed * 3.1, (c + w) * 95.0)) + 0.45 * n(vec2(a * 5.0, (c + w) * 260.0 + seed));
	float s = n(vec2(a * 0.9 + seed * 11.0, c * 5.0));
	ALBEDO = tone * mix(0.52, 1.35, g) * mix(0.75, 1.12, s); ROUGHNESS = 0.7;
}"""
const CLAY := """shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform vec3 tone : source_color = vec3(0.60, 0.57, 0.50);
varying vec3 wp;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() { vec2 p = vec2(wp.x + wp.z * 1.3, wp.y); float a = n(p * 3.1) * 0.5 + n(p * 9.0) * 0.3 + n(p * 60.0) * 0.2; ALBEDO = tone * mix(0.78, 1.08, a); ROUGHNESS = 1.0; }"""
# what sixty years do to the plaster over the rail: smoke up under the ledge, runs down from it, dust on the rail's back
const AGE := """shader_type spatial;
render_mode unshaded, blend_mul, shadows_disabled, depth_draw_never;
varying vec3 wp;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	if (wp.y < 1.86) discard;
	float u = wp.x + wp.z; float t = (wp.y - 1.86) / 0.54;
	float blot = smoothstep(0.45, 0.8, n(vec2(u * 2.3, wp.y * 4.0)) * 0.6 + n(vec2(u * 7.0, wp.y * 11.0)) * 0.4);
	float run = smoothstep(0.62, 0.9, n(vec2(u * 16.0, 3.0))) * smoothstep(0.25 + 0.5 * n(vec2(u * 5.0, 9.0)), 1.0, t);
	float d = 0.40 * smoothstep(0.5, 1.0, t) + 0.38 * blot + 0.45 * run + 0.30 * smoothstep(0.16, 0.05, t);
	ALBEDO = mix(vec3(1.0), vec3(0.42, 0.36, 0.28), clamp(d, 0.0, 0.9));
}"""

var iv: Node; var room: Node3D
var sh_w := Shader.new(); var sh_c := Shader.new(); var clay: ShaderMaterial; var k := 0

func build(it: Node):
	iv = it; room = iv.room; sh_w.code = WOOD; sh_c.code = CLAY
	clay = ShaderMaterial.new(); clay.shader = sh_c
	for mi: MeshInstance3D in room.find_children("*", "MeshInstance3D", true, false):
		var n := String(mi.name)
		for p in ["nageshiN", "nageshiS", "kamoiS", "saobuchi", "ceiling", "toko_otoshi_bar"]: if n.begins_with(p): mi.visible = false
		if n.begins_with("toko_waki_wall"):   # the alcove's side by its post faces the paper: a white band beside the post
			var cm := ShaderMaterial.new(); cm.shader = sh_c; cm.set_shader_parameter("tone", Color(0.40, 0.37, 0.31)); mi.material_override = cm
		if n.begins_with("wallS") or n.begins_with("wallN") or n.begins_with("kokabe"):
			var am := ShaderMaterial.new(); var s := Shader.new(); s.code = AGE; am.shader = s; mi.material_overlay = am
	var f := W1 - PROUD     # the posts' faces
	# the corner posts
	for cx in [-1.0, 1.0]:
		for cy in [-1.0, 1.0]: _bar([cx * (f + D * 0.5) - D * 0.5, cx * (f + D * 0.5) + D * 0.5], [cy * (f + D * 0.5) - D * 0.5, cy * (f + D * 0.5) + D * 0.5], [0.0, H], 2)
	# the south wall has no doors: its kamoi is a thin one, let in between the posts
	var px: float = iv.POST_X
	for r in [[-f, px - D * 0.5], [px + D * 0.5, f]]: _bar(r, [W0, W0 + PROUD - 0.006], [UCHI, NG0 + 0.004], 0)
	# the frieze rail: on the kamoi, over the posts' faces, thinner toward its top
	var rail := [[0.0, NG0], [OUT, NG0], [OUT, NG0 + 0.012], [OUT - 0.017, NG1], [0.0, NG1]]
	for s in ["S", "N", "E"]: _run(s, rail, -f, f, Color(0.41, 0.30, 0.20))
	# the ledge under the ceiling
	var led := [[0.0, H - D * 0.5], [OUT - 0.007, H - D * 0.5], [OUT, H - D * 0.5 + 0.007], [OUT, H], [0.0, H]]
	for s in ["S", "N", "E", "W"]: _run(s, led, -f, f, Color(0.33, 0.24, 0.16))
	# the ceiling: battens a foot and a half apart, along the alcove; boards across them, each lapped over the next
	for i in range(-3, 4):
		var x := i * 0.455; var a := D * 0.15; var c := 0.010
		_prism([[x - a, H], [x - a, H - 2.0 * a + c], [x - a + c, H - 2.0 * a], [x + a - c, H - 2.0 * a], [x + a, H - 2.0 * a + c], [x + a, H]], 1, W0 + 0.02, W1 - 0.02, Color(0.27, 0.19, 0.125))
	for i in 10:
		var y0 := W0 + 0.364 * i; var y1 := minf(y0 + 0.364, W1 + 0.02)
		_prism([[y0, H + 0.009], [y1, H], [y1, H + 0.02], [y0, H + 0.03]], 0, W0 - 0.05, W1 + 0.05, Color(0.56, 0.43, 0.30) * (0.86 + 0.28 * fposmod(sin(i * 12.9) * 43.7, 1.0)))
		if i > 0: _prism([[y0 - 0.004, H - 0.001], [y0 + 0.003, H - 0.001], [y0 + 0.003, H + 0.012], [y0 - 0.004, H + 0.012]], 0, W0, W1, Color(0.03, 0.022, 0.018))
	# the west side: the lintel and the wall over it, across the alcove and its shelf; the sides of the shelf's recess, up to its own ceiling
	for r in [[-f, -0.13], [0.03, f]]: _bar([-1.905, W0 + 0.012], r, [OTO, OTO + OTO_T], 1)
	_clay(-1.895, W0, W0, W1, OTO + OTO_T, H + 0.32)
	_clay(-2.24, W0, W0 - 0.08, W0, 0.0, H + 0.32); _clay(-2.52, W0, W1, W1 + 0.08, H, H + 0.32); _clay(-2.52, -1.88, -0.12, -0.05, H, H + 0.32)
	_clay(-3.0, W0, 1.92, 1.98, 0.0, 2.55)   # the house goes on past the alcove: without it the north sky came round the alcove's corner, onto the sides of the two recesses (no higher: the evening sun comes over it)
	# the nails' covers, where the rail crosses a post
	for q in [["S", px], ["N", -1.41], ["N", 1.41]]:
		var m := MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = 0.013; cy.bottom_radius = 0.021; cy.height = 0.008; cy.radial_segments = 6; m.mesh = cy
		var bm := StandardMaterial3D.new(); bm.albedo_color = Color(0.10, 0.10, 0.09); bm.roughness = 0.6; m.material_override = bm; m.name = "kugikakushi"
		var sg := 1.0 if q[0] == "S" else -1.0
		room.add_child(m); m.position = iv.b2g([q[1], sg * (W0 + OUT - 0.002), (NG0 + NG1) * 0.5]); m.rotation.x = (-PI / 2.0 if q[0] == "S" else PI / 2.0)

# the window in a wall that faces east at x: its frame on the room's side, upright bars in it (連子), and the wall's thickness round it
func window(x: float, y0: float, y1: float, z0: float, z1: float, bars := true):
	for e in [[y0, y0 + 0.028], [y1 - 0.028, y1]]: _bar([x - 0.075, x + 0.014], e, [z0, z1], 2)
	for e in [[z0 - 0.028, z0], [z1, z1 + 0.028]]: _bar([x - 0.075, x + 0.014], [y0, y1], e, 1)
	if not bars: return
	var n := int(round((y1 - y0) / 0.115))
	for i in range(1, n):
		var y := lerpf(y0, y1, float(i) / n); _bar([x - 0.040, x - 0.024], [y - 0.006, y + 0.006], [z0, z1], 2)

func _clay(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float): _box([x0, x1], [y0, y1], [z0, z1], clay)
func _bar(x: Array, y: Array, z: Array, along: int): _box(x, y, z, _wood(along, Color(0.27, 0.19, 0.125)))
func _wood(along: int, tone: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = sh_w; k += 1
	m.set_shader_parameter("ax", [Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)][along]); m.set_shader_parameter("seed", float(k) * 0.37); m.set_shader_parameter("tone", tone); return m
func _box(x: Array, y: Array, z: Array, mat: Material):
	if x[1] - x[0] < 0.001 or y[1] - y[0] < 0.001 or z[1] - z[0] < 0.001: return
	var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(x[1] - x[0], z[1] - z[0], y[1] - y[0]); m.mesh = b; m.material_override = mat; m.name = "washitsu"
	room.add_child(m); m.position = iv.b2g([(x[0] + x[1]) * 0.5, (y[0] + y[1]) * 0.5, (z[0] + z[1]) * 0.5])
# a length along a wall, its section given as [out from the plaster, height]
func _run(side: String, sec: Array, a: float, b: float, tone: Color):
	var p := []
	for q in sec: p.append([(W0 + q[0]) if side in ["S", "W"] else (W1 - q[0]), q[1]])
	_prism(p, 0 if side in ["S", "N"] else 1, a, b, tone)
# a section [across, up] drawn out along x (0) or y (1), flat faces
func _prism(sec: Array, along: int, a: float, b: float, tone: Color):
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var P := func(q: Array, t: float) -> Vector3: return iv.b2g([t, q[0], q[1]]) if along == 0 else iv.b2g([q[0], t, q[1]])
	var c := Vector2.ZERO
	for q in sec: c += Vector2(q[0], q[1]) / sec.size()
	var mid: Vector3 = P.call([c.x, c.y], (a + b) * 0.5)
	var face := func(v: Array):
		var n: Vector3 = (v[1] - v[0]).cross(v[2] - v[0])
		if n.length() < 1e-9: return
		n = n.normalized(); var o: Array = v
		if n.dot((v[0] + v[1] + v[2]) / 3.0 - mid) < 0.0: n = -n
		else: o = [v[0], v[2], v[1]]   # Godot's fronts run clockwise
		for x in o: st.set_normal(n); st.add_vertex(x)
	for i in sec.size():
		var q0: Array = sec[i]; var q1: Array = sec[(i + 1) % sec.size()]
		var v0: Vector3 = P.call(q0, a); var v1: Vector3 = P.call(q1, a); var v2: Vector3 = P.call(q1, b); var v3: Vector3 = P.call(q0, b)
		face.call([v0, v1, v2]); face.call([v0, v2, v3])
		face.call([P.call([c.x, c.y], a), v0, v1]); face.call([P.call([c.x, c.y], b), v3, v2])
	var m := MeshInstance3D.new(); m.mesh = st.commit(); m.material_override = _wood(along, tone); m.name = "washitsu"; room.add_child(m)
