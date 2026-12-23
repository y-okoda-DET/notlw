## 第6章、袖を洗う（2026-12-23、ユーザー「ここの一連、ビジュアルと動き、リッチにして」）。The water, the bowl it runs over, the blood
## that goes with it to the drain, and the first light that comes in at the window while she washes. ch6.gd holds the hands
## and the time (wash 0..1); this only shows it: set(on, wash) every frame.
extends Node3D
const BOWL := Vector2(0.60, 0.335)          # the bowl's floor (m)
var tp := Vector3.ZERO                      # the tap's mouth
var floor_y := 0.0
var drain := Vector3.ZERO
var wrist := Vector3.ZERO                   # where the water meets her wrist (world), each frame from ch6
var on_k := 0.0                             # 0..1: the water, eased
var red := 0.0
var t := 0.0
var stream: MeshInstance3D; var sm: ShaderMaterial
var below: MeshInstance3D                    # from her wrist on down: broken, wider
var film: MeshInstance3D; var fm: ShaderMaterial
var run: MeshInstance3D; var rm: ShaderMaterial
var crown: CPUParticles3D; var drips: CPUParticles3D; var pat: CPUParticles3D
var sheen: Array = []
var dawn: SpotLight3D
var dawn_h: SpotLight3D
var fill: OmniLight3D
var drop_t := -1.0

# running water: what is behind it bent through it, bright only along its edges and where it catches the light; smooth at the
# mouth, braided lower down
const STREAM_SH := """shader_type spatial;
render_mode cull_back, depth_draw_never, shadows_disabled, specular_schlick_ggx;
uniform sampler2D scr : hint_screen_texture, filter_linear;
uniform float amount = 0.0;
uniform float broken = 0.0;
uniform vec3 ink : source_color = vec3(0.0);
uniform float inkk = 0.0;
varying float v_h;
float h1(float x) { return fract(sin(x * 91.7) * 43758.5); }
float n1(float x) { float i = floor(x); float f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(h1(i), h1(i + 1.0), f); }
void vertex() {
	v_h = UV.y;
	float a = atan(VERTEX.z, VERTEX.x);
	float neck = mix(1.0, 0.62, smoothstep(0.0, 0.5, UV.y)) + broken * 0.7 * UV.y;
	float br = (0.05 + broken * 0.5) * sin(a * 3.0 + UV.y * 24.0 - TIME * 30.0) + (0.08 + broken * 0.5) * (n1(UV.y * 9.0 - TIME * 22.0 + a) - 0.5);
	VERTEX.xz *= (neck + br * smoothstep(0.1, 0.8, UV.y + broken)) * mix(0.25, 1.0, amount);
	VERTEX.x += 0.0025 * sin(UV.y * 7.0 - TIME * 9.0) * UV.y;
}
void fragment() {
	float wob = n1(UV.y * 40.0 - TIME * 34.0) - 0.5;
	vec3 n = normalize(NORMAL + vec3(wob * 0.5, 0.0, 0.0));
	vec2 off = -n.xy * vec2(0.030, 0.045);
	vec3 b = texture(scr, SCREEN_UV + off).rgb;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	float line = smoothstep(0.62, 0.95, n1(UV.x * 9.0 + 3.0 * n1(UV.y * 6.0 - TIME * 16.0))) * smoothstep(0.35, 0.8, n1(UV.y * 14.0 - TIME * 26.0));
	// (2026-12-23, first pictures: on the pale steel the clear water was not to be seen) one side of it dark, the other bright
	float side = dot(NORMAL, vec3(1.0, 0.0, 0.0));
	float dark = smoothstep(0.15, 0.75, -side) * 0.72 + smoothstep(0.80, 0.98, side) * 0.55;
	vec3 c = b * mix(vec3(1.0), ink, inkk) * (0.62 - 0.55 * dark) + vec3(0.80, 0.88, 0.96) * (smoothstep(0.25, 0.60, side) * (1.0 - smoothstep(0.62, 0.85, side)) * 0.75 + line * 0.55 + rim * 0.12) * (1.0 - inkk * 0.6);
	ALBEDO = vec3(0.0); EMISSION = c; ROUGHNESS = 0.05; SPECULAR = 0.8; NORMAL = n;
	ALPHA = clamp(amount * 3.0, 0.0, 1.0) * mix(1.0, 0.75 + 0.25 * line, broken);
}
"""
# the bowl's floor under running water: rings from where it lands, the sheet running to the drain and turning into it, the
# blood drawn out in it into threads
const FILM_SH := """shader_type spatial;
render_mode depth_draw_opaque, shadows_disabled, specular_schlick_ggx;
uniform vec2 hit = vec2(0.0);
uniform vec2 drn = vec2(0.0);
uniform float amount = 0.0;
uniform float red = 0.0;
uniform float tm = 0.0;
uniform float drop = 9.0;
varying vec2 p;
float h2(vec2 q) { return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453); }
float n2(vec2 q) { vec2 i = floor(q); vec2 f = fract(q); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 q) { float a = 0.5; float s = 0.0; for (int i = 0; i < 4; i++) { s += a * n2(q); q = q * 2.1 + 7.3; a *= 0.5; } return s; }
float wave(vec2 q) {
	float d = length(q - hit);
	float w = sin(d * 210.0 - tm * 26.0) * exp(-d * 11.0) * amount;
	w += 0.8 * (n2(q * 70.0 + vec2(tm * 1.3, -tm * 1.9)) - 0.5) * amount * exp(-d * 3.0);
	float r = length(q - drn);
	w += 0.35 * sin(atan(q.y - drn.y, q.x - drn.x) * 5.0 + 34.0 * r + tm * 6.0) * exp(-r * 18.0) * amount;
	w += sin(d * 150.0 - drop * 34.0) * exp(-(d - drop * 0.22) * (d - drop * 0.22) * 784.0) * exp(-drop * 2.2);
	return w;
}
void vertex() { p = VERTEX.xz; }
void fragment() {
	float e = 0.0012;
	float w0 = wave(p); float wx = wave(p + vec2(e, 0.0)); float wz = wave(p + vec2(0.0, e));
	vec3 nm = normalize(vec3(-(wx - w0) * 0.55, 1.0, -(wz - w0) * 0.55));
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(nm, 0.0)).xyz);
	// carried by the flow: from the hit, round, and in at the drain
	vec2 q = p - drn; float r = length(q); float a = atan(q.y, q.x);
	float spin = a + 0.55 * log(r + 0.012) * 3.0 + tm * 0.55;
	vec2 fl = vec2(spin * 1.6, log(r + 0.012) * 3.2 + tm * 0.9);
	float th = fbm(fl + 0.8 * fbm(fl * 1.7 + tm * 0.2));
	float near = exp(-length(p - hit) * 5.0);
	float way = max(near, exp(-abs(dot(q, vec2(-(hit - drn).y, (hit - drn).x)) / max(length(hit - drn), 0.01)) * 14.0) * step(r, length(hit - drn) + 0.05));
	float b = smoothstep(0.62 - 0.40 * red, 0.80 - 0.22 * red, th * 0.8 + 0.42 * way + 0.12 * red) * smoothstep(0.0, 0.12, red);
	float hole = 1.0 - smoothstep(0.034, 0.040, r);
	vec3 metal = vec3(0.30, 0.32, 0.34) * (0.92 + 0.08 * n2(p * vec2(12.0, 420.0)));
	vec3 water = mix(metal, vec3(0.055, 0.085, 0.12), 0.72 * clamp(amount * 1.4, 0.0, 1.0));
	vec3 c = mix(water, vec3(0.62, 0.075, 0.03), b * 0.94);
	c = mix(c, vec3(0.01), hole);
	ALBEDO = c; METALLIC = 0.0; SPECULAR = 0.75; ROUGHNESS = mix(0.38, 0.07, clamp(amount * 2.0 + 0.3, 0.0, 1.0));
	// the window over the sink, in the water: a bright bar broken up by the rings
	float bar = smoothstep(0.55, 0.95, n2(vec2(p.x * 7.0 + nm.x * 9.0, p.y * 30.0 + nm.z * 14.0 + 3.0))) ;
	float crest = smoothstep(0.10, 0.30, nm.z + 0.5 * nm.x);
	EMISSION = vec3(0.60, 0.72, 0.84) * (crest * 0.50 + bar * 0.05) * amount * (1.0 - 0.65 * b) * (1.0 - hole);
}
"""
# what runs down over her wrist and the sleeve before it falls: a thin moving skin of water on a tube round the forearm
const RUN_SH := """shader_type spatial;
render_mode cull_back, depth_draw_never, shadows_disabled;
uniform float amount = 0.0;
uniform float red = 0.0;
float h2(vec2 q) { return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453); }
float n2(vec2 q) { vec2 i = floor(q); vec2 f = fract(q); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	float n = n2(vec2(UV.x * 22.0 + 1.5 * n2(vec2(UV.y * 5.0, TIME)), UV.y * 7.0 - TIME * 2.0));
	float s = smoothstep(0.66, 0.82, n);
	float ends = smoothstep(0.0, 0.25, UV.y) * (1.0 - smoothstep(0.75, 1.0, UV.y));
	ALBEDO = mix(vec3(0.70, 0.80, 0.90), vec3(0.70, 0.10, 0.04), red); ROUGHNESS = 0.05; SPECULAR = 0.8;
	EMISSION = ALBEDO * 0.25;
	ALPHA = s * ends * amount * 0.75;
}
"""
func _mat(code: String) -> ShaderMaterial:
	var sh := Shader.new(); sh.code = code
	var m := ShaderMaterial.new(); m.shader = sh; return m
func _mi(mesh: Mesh, m: Material) -> MeshInstance3D:
	var o := MeshInstance3D.new(); o.mesh = mesh; o.material_override = m; o.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; o.ignore_occlusion_culling = true
	add_child(o); return o
func _drops(n: int, life: float, r: float) -> CPUParticles3D:
	var c := CPUParticles3D.new(); c.amount = n; c.lifetime = life; c.emitting = false
	var dm := SphereMesh.new(); dm.radius = r; dm.height = r * 2.8; dm.radial_segments = 8; dm.rings = 4; c.mesh = dm
	var m := StandardMaterial3D.new(); m.albedo_color = Color(0.72, 0.80, 0.88, 0.85); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.05; m.metallic_specular = 0.9; m.emission_enabled = true; m.emission = Color(0.55, 0.66, 0.76); m.emission_energy_multiplier = 0.35
	c.material_override = m; c.gravity = Vector3(0, -9.8, 0); c.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(c); return c

func setup(tap: Vector3, drain_at: Vector3):
	tp = tap; drain = drain_at; floor_y = drain_at.y
	_tap_pipe()
	var cy := CylinderMesh.new(); cy.top_radius = 0.0100; cy.bottom_radius = 0.0100; cy.height = 1.0; cy.radial_segments = 20; cy.rings = 40; cy.cap_top = false; cy.cap_bottom = false
	sm = _mat(STREAM_SH); stream = _mi(cy, sm)
	below = _mi(cy, _mat(STREAM_SH)); (below.material_override as ShaderMaterial).set_shader_parameter("broken", 1.0)
	var pm := PlaneMesh.new(); pm.size = BOWL; fm = _mat(FILM_SH); film = _mi(pm, fm)
	film.global_position = Vector3(drain.x, floor_y + 0.012, drain.z)
	fm.set_shader_parameter("drn", Vector2.ZERO)
	var tb := CylinderMesh.new(); tb.top_radius = 0.034; tb.bottom_radius = 0.040; tb.height = 0.17; tb.radial_segments = 28; tb.rings = 8; tb.cap_top = false; tb.cap_bottom = false
	rm = _mat(RUN_SH); run = _mi(tb, rm)
	crown = _drops(90, 0.42, 0.0017); crown.direction = Vector3.UP; crown.spread = 68.0
	crown.initial_velocity_min = 0.45; crown.initial_velocity_max = 1.15; crown.scale_amount_min = 0.5; crown.scale_amount_max = 1.5
	crown.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING; crown.emission_ring_axis = Vector3.UP; crown.emission_ring_radius = 0.016; crown.emission_ring_inner_radius = 0.006; crown.emission_ring_height = 0.004
	drips = _drops(26, 0.34, 0.0026); drips.direction = Vector3.DOWN; drips.spread = 8.0; drips.initial_velocity_min = 0.05; drips.initial_velocity_max = 0.25
	drips.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; drips.emission_box_extents = Vector3(0.05, 0.004, 0.03)
	pat = _drops(60, 0.30, 0.0014); pat.direction = Vector3.UP; pat.spread = 75.0; pat.initial_velocity_min = 0.25; pat.initial_velocity_max = 0.8
	pat.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; pat.emission_sphere_radius = 0.02
	# the light the water throws back up: two patterned lights turning against each other over the bowl, the wall and her hands
	var tex := _net()
	for i in 2:
		var s := SpotLight3D.new(); s.light_projector = tex; s.light_color = Color(0.78, 0.88, 1.0); s.light_energy = 0.0
		s.spot_range = 1.1; s.spot_angle = 42.0; s.spot_attenuation = 0.7; s.shadow_enabled = false; s.light_specular = 0.0; s.light_volumetric_fog_energy = 0.0; s.light_cull_mask = 0xFFFFF & ~2
		add_child(s); s.global_position = Vector3(drain.x + (0.05 if i else -0.05), floor_y + 0.02, drain.z)
		s.look_at(s.global_position + Vector3(0.05 if i else -0.05, 1.0, -0.12 if i else 0.30), Vector3.RIGHT)
		sheen.append(s)
	# the window is over the sink: the day's first light through the gap between two of its boards, a hand wide, across the bowl
	dawn = SpotLight3D.new(); dawn.light_color = Color(0.86, 0.92, 1.0); dawn.light_energy = 0.0; dawn.spot_range = 3.0; dawn.spot_angle = 30.0
	dawn.spot_attenuation = 0.25; dawn.shadow_enabled = true; dawn.light_projector = _slit(); dawn.light_volumetric_fog_energy = 2.2; dawn.shadow_bias = 0.02
	add_child(dawn)
	dawn.global_position = Vector3(drain.x + 0.42, floor_y + 1.12, drain.z + 0.22)
	dawn.look_at(Vector3(drain.x - 0.03, floor_y + 0.16, drain.z - 0.06), Vector3.UP)
	# (seen: her hands in it were one white shape. They take a third of it, by their own layer)
	dawn_h = dawn.duplicate(); dawn.light_cull_mask = 0xFFFFF & ~2; dawn_h.light_cull_mask = 2; dawn_h.shadow_enabled = false; dawn_h.light_volumetric_fog_energy = 0.0
	add_child(dawn_h); dawn_h.global_transform = dawn.global_transform
	fill = OmniLight3D.new(); fill.light_color = Color(0.70, 0.82, 1.0); fill.light_energy = 0.0; fill.omni_range = 0.9; fill.shadow_enabled = false; fill.light_specular = 0.6
	fill.light_volumetric_fog_energy = 0.0
	add_child(fill); fill.global_position = Vector3(drain.x, floor_y + 0.55, drain.z + 0.12)
	visible = false

# a net of light, as on the wall by water: ridges of two noises
func _net() -> ImageTexture:
	var n := FastNoiseLite.new(); n.noise_type = FastNoiseLite.TYPE_CELLULAR; n.frequency = 0.045; n.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	n.domain_warp_enabled = true; n.domain_warp_amplitude = 9.0; n.domain_warp_frequency = 0.03
	var img := Image.create(256, 256, false, Image.FORMAT_RGB8)
	for y in 256:
		for x in 256:
			var v := pow(1.0 - clampf((n.get_noise_2d(x, y) + 1.0) * 0.9, 0.0, 1.0), 3.0)
			var f := clampf(1.0 - Vector2(x - 128, y - 128).length() / 126.0, 0.0, 1.0)
			v *= smoothstep(0.0, 0.5, f); img.set_pixel(x, y, Color(v, v, v))
	return ImageTexture.create_from_image(img)
func _slit() -> ImageTexture:
	var img := Image.create(128, 128, false, Image.FORMAT_RGB8)
	for y in 128:
		for x in 128:
			var d := absf(y - 64.0 + 2.5 * sin(x * 0.07)) ; var v := 1.0 - smoothstep(5.0, 10.0, d)
			v *= smoothstep(2.0, 26.0, x) * (1.0 - smoothstep(98.0, 126.0, x)); img.set_pixel(x, y, Color(v, v, v))
	return ImageTexture.create_from_image(img)

# the house's tap is two straight rods (furnish.py furn_tap); this near, a bent pipe over them, with its mouth and its handle
func _tap_pipe():
	var x := tp.x; var zb := tp.z + 0.175; var top := tp.y + 0.052
	var path := [Vector3(x, top - 0.258, zb), Vector3(x, top - 0.045, zb)]
	for i in 7: var a := PI * 0.5 * i / 6.0; path.append(Vector3(x, top - 0.045 + 0.045 * sin(a), zb - 0.045 + 0.045 * cos(a)))
	for i in 9: var a := PI * 0.5 * i / 8.0; path.append(Vector3(x, top - 0.032 + 0.032 * cos(a), tp.z + 0.032 - 0.032 * sin(a)))
	path.append(tp + Vector3(0, -0.001, 0))
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 24
	for i in path.size():
		var d: Vector3 = ((path[mini(i + 1, path.size() - 1)] as Vector3) - (path[maxi(i - 1, 0)] as Vector3)).normalized()
		var u := Vector3.RIGHT; var v := d.cross(u).normalized()
		var r := 0.0145 if i < path.size() - 4 else 0.0165
		for j in n + 1:
			var a := TAU * j / n; var o := u * cos(a) + v * sin(a)
			st.set_normal(o); st.set_uv(Vector2(float(j) / n, float(i) / path.size())); st.add_vertex((path[i] as Vector3) + o * r)
	for i in path.size() - 1:
		for j in n:
			var a := i * (n + 1) + j; var b := a + n + 1
			for q in [a, a + 1, b, a + 1, b + 1, b]: st.add_index(q)
	var m := StandardMaterial3D.new(); m.albedo_color = Color(0.46, 0.48, 0.50); m.metallic = 0.25; m.roughness = 0.28; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var pipe := MeshInstance3D.new(); pipe.mesh = st.commit(); pipe.material_override = m; pipe.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; get_parent().add_child(pipe)
	var hb := CylinderMesh.new(); hb.top_radius = 0.019; hb.bottom_radius = 0.021; hb.height = 0.034; hb.radial_segments = 20
	var h := MeshInstance3D.new(); h.mesh = hb; h.material_override = m; h.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; get_parent().add_child(h)
	h.global_position = Vector3(x + 0.075, top - 0.241, zb)
	for k in 2:
		var bm := BoxMesh.new(); bm.size = Vector3(0.052, 0.008, 0.010); var c := MeshInstance3D.new(); c.mesh = bm; c.material_override = m; h.add_child(c)
		c.position = Vector3(0, 0.021, 0); c.rotation.y = PI * 0.5 * k + 0.4

func _span(m: MeshInstance3D, a: Vector3, b: Vector3):
	m.global_transform = Transform3D(Basis.from_scale(Vector3(1.0, maxf(a.y - b.y, 0.001), 1.0)), Vector3((a.x + b.x) * 0.5, (a.y + b.y) * 0.5, (a.z + b.z) * 0.5))

# every frame. on: the tap is open. wash 0..1; squeeze 0..1: how hard she wrings it (the red comes with it)
func tick(dt: float, on: bool, wash: float, squeeze := 0.0, fore := Vector3(0, 0, 1)):
	t += dt; visible = true
	on_k = move_toward(on_k, 1.0 if on else 0.0, dt * (3.5 if on else 2.4))
	red = clampf(smoothstep(0.02, 0.24, wash) * (1.0 - smoothstep(0.62, 0.98, wash)) + 0.45 * squeeze * (1.0 - smoothstep(0.75, 1.0, wash)), 0.0, 1.0)
	var top := tp + Vector3(0, 0.0, 0)
	var w := wrist if wrist != Vector3.ZERO else top + Vector3(0, -0.12, 0)
	var meet := Vector3(top.x, w.y + 0.028, top.z)
	var over: bool = Vector2(w.x - top.x, w.z - top.z).length() < 0.09 and w.y < top.y
	if not over: meet = Vector3(top.x, floor_y + 0.012, top.z)
	_span(stream, top, meet); sm.set_shader_parameter("amount", on_k); stream.visible = on_k > 0.01
	below.visible = over and on_k > 0.02
	var fall := Vector3(meet.x + 0.012, w.y - 0.025, meet.z + 0.01)
	_span(below, fall, Vector3(fall.x, floor_y + 0.012, fall.z))
	var bm := below.material_override as ShaderMaterial
	bm.set_shader_parameter("amount", on_k * 0.9); bm.set_shader_parameter("ink", Color(0.95, 0.24, 0.10)); bm.set_shader_parameter("inkk", red * 0.85)
	var hit := (fall if over else meet) - film.global_position
	fm.set_shader_parameter("hit", Vector2(hit.x, hit.z)); fm.set_shader_parameter("amount", on_k); fm.set_shader_parameter("red", red); fm.set_shader_parameter("tm", t)
	run.visible = false   # (2026-12-23, seen: its bright threads stood off her sleeve as white flakes; the sleeve's own wet and the drops do it)
	run.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, fore.normalized())), w + fore.normalized() * 0.05); rm.set_shader_parameter("amount", on_k); rm.set_shader_parameter("red", red * 0.8)
	crown.global_position = meet; crown.emitting = on_k > 0.5
	pat.global_position = Vector3(meet.x + hit.x * 0.0, floor_y + 0.016, (fall if over else meet).z); pat.emitting = on_k > 0.5
	drips.global_position = w + Vector3(0, -0.035, 0); drips.emitting = over and (on_k > 0.3 or squeeze > 0.2)
	(drips.material_override as StandardMaterial3D).albedo_color = Color(0.72, 0.80, 0.88, 0.85).lerp(Color(0.75, 0.14, 0.05, 0.95), red)
	(drips.material_override as StandardMaterial3D).emission = Color(0.55, 0.66, 0.76).lerp(Color(0.55, 0.10, 0.03), red)
	for i in 2:
		var s: SpotLight3D = sheen[i]
		s.rotate_object_local(Vector3.FORWARD, dt * (0.5 if i else -0.37))
		s.light_energy = on_k * (0.9 + 0.35 * sin(t * (5.1 + 1.7 * i)) * sin(t * 2.3 + i)) * 0.42
	# the light comes as the red goes
	dawn.light_energy = move_toward(dawn.light_energy, 0.5 + 1.9 * smoothstep(0.35, 1.0, wash), dt * 1.0)
	dawn_h.light_energy = dawn.light_energy * 0.30
	fill.light_energy = move_toward(fill.light_energy, 0.035 + 0.055 * smoothstep(0.2, 1.0, wash), dt * 0.2)
	if drop_t >= 0.0: drop_t += dt
	fm.set_shader_parameter("drop", drop_t if drop_t >= 0.0 else 9.0)

# one drop from the tap, after it is shut
func one_drop():
	var d := _drops(1, 0.3, 0.0032); d.one_shot = true; d.direction = Vector3.DOWN; d.spread = 0.0; d.initial_velocity_min = 0.0; d.initial_velocity_max = 0.0
	d.global_position = tp; d.emitting = true
	var fallt := sqrt(2.0 * (tp.y - floor_y) / 9.8)
	d.lifetime = fallt
	get_tree().create_timer(fallt).timeout.connect(func(): drop_t = 0.0)
	get_tree().create_timer(1.5).timeout.connect(d.queue_free)

func close():
	for l in sheen: (l as Light3D).light_energy = 0.0
	create_tween().tween_property(dawn, "light_energy", 0.0, 6.0); create_tween().tween_property(dawn_h, "light_energy", 0.0, 6.0); create_tween().tween_property(fill, "light_energy", 0.0, 3.0)
	crown.emitting = false; drips.emitting = false; pat.emitting = false
