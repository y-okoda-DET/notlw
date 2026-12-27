extends Node3D
## 第4章 三時半、勝手口のカット（2026-12-28、ユーザー「ちょっと安っぽく見える。挿入されるムービーシーンみたいなもんだから、ごくリッチにしたい」）。
## One action, close, on a camera that all but stands still: the door is drawn outward, and the tape she put down its seam at half past
## twelve comes off the leaf from the top down, in jerks, standing up into the room as it lets go; the light from outside runs down the
## seam behind it. The last hand's breadth holds, and tears. Then someone stands in the light.
## The tape is a real sheet: every row of it is worked out each frame (stuck on both sides / stretched over the gap / free and curling).
## fps.gd makes it at ＞door and frees it at its TAPE_CUT.

const CX := 9.979            # plan: the leaf's face, and the corner it makes with the lining (its face is y 5.335, 3 cm deep to the casing)
const CY := 5.334
const HW := 0.028            # what of its width is turned the corner onto the lining
const HL := 0.047            # and what lies on the leaf
const Z0 := 1.17             # what is built of it (the frame shows about 1.25 to 1.41)
const Z1 := 1.49
const ZT := 1.284            # where it tears (1.376 up)
const MIR := 2.66            # all of it is worked out from the top down and hung upside down (z → MIR - z): the pull is at the knob (0.95 m), under the frame, and runs up
const T_TEAR := 0.99
const NV := 84
const NJ := 6
const NL := 12
# 2026-12-28 夜（ユーザー「ドアを思い切り引っ張ったときのテープの剥がれ方、それでオッケー？」）: it came off by itself, slowly, before the door had
# moved. Now the door does it: a first pull (0.42, the tape takes it and holds), then with the whole weight (0.86): the leaf jumps
# 5 cm, and from the knob upward the tape is off in a tenth of a second and torn. After that the door is let come slowly
# the seam's gap (m) by the second, and how far the peeling has come
const GAP := [[0.0, 0.0], [0.42, 0.0], [0.48, 0.011], [0.56, 0.007], [0.64, 0.009], [0.86, 0.009], [0.98, 0.056], [1.10, 0.044], [1.24, 0.050], [1.60, 0.056], [2.10, 0.10], [2.70, 0.20], [3.8, 0.38]]
const FRONT := [[0.0, 1.50], [0.87, 1.49], [0.97, ZT + 0.004], [1.00, 1.14]]

var fps
var t := 0.0
var cam: Camera3D
var key: OmniLight3D
var beam: SpotLight3D
var card: MeshInstance3D
var parts := {}
var mats := {}
var noise := FastNoiseLite.new()
var pivot: Node3D
var piv0 := 0.0
var piv1 := 1.6
var strands: MeshInstance3D
var slit: MeshInstance3D

const SH := """shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform float zt; uniform float torn = 0.0; uniform int part = 0;   // 0 the half on the reveal, 1 the leaf's half, 2 what stays on the leaf, 3 glue
varying vec3 q;   // u across (-1 the reveal's edge, 0 the corner, 1 the leaf's edge), z, how free it is
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
float fb(vec2 p) { return n(p) * 0.55 + n(p * 2.1 + 3.7) * 0.3 + n(p * 4.3 + 9.1) * 0.15; }
void vertex() { q = vec3(UV.x, UV.y, COLOR.r); }
float creases(vec2 p) {   // drawn wrinkles, running off the seam at a slant, and the weave
	float a = fb(vec2(p.x * 1.1 + p.y * 70.0, p.y * 44.0 - p.x * 0.7)), b = fb(vec2(p.y * 150.0 + p.x * 2.6, p.x * 3.0 + 5.0));
	float r = abs(a - 0.5) * 2.0, r2 = abs(b - 0.5) * 2.0;
	return pow(1.0 - r, 10.0) * (0.35 + 0.5 * n(p * vec2(3.0, 60.0))) + pow(1.0 - r2, 9.0) * 0.28 + fb(vec2(p.x * 5.0, p.y * 190.0)) * 0.35;
}
void fragment() {
	float zl = zt + (n(vec2(q.x * 5.0, 2.0)) - 0.5) * 0.016 + (n(vec2(q.x * 26.0, 7.0)) - 0.5) * 0.006 + q.x * 0.006;   // the torn line, ragged
	float e = 0.985 - 0.05 * n(vec2(q.y * 900.0, 1.0)) - 0.03 * n(vec2(q.y * 210.0, 5.0));   // the sides: cut, and frayed a little
	if (abs(q.x) > e) discard;
	if (part <= 1 && torn > 0.5 && abs(q.y - zl) < 0.0012 + 0.0016 * n(vec2(q.x * 60.0, 4.0))) discard;
	if (part == 1 && torn > 0.5 && q.y < zl && q.x > 0.34 + 0.30 * n(vec2(q.y * 160.0, 3.0)) + 0.14 * n(vec2(q.y * 620.0, 8.0))) discard;
	if (part == 2 && (torn < 0.5 || q.y > zl || q.x < 0.40 + 0.30 * n(vec2(q.y * 160.0, 3.0)) + 0.14 * n(vec2(q.y * 620.0, 8.0)))) discard;
	float c0 = creases(q.xy), cx = creases(q.xy + vec2(0.03, 0.0)), cy = creases(q.xy + vec2(0.0, 0.0008));
	float weave = 0.5 + 0.5 * sin(q.y * 5200.0) * sin(q.x * 150.0);
	vec3 nn = NORMAL; vec3 tx = normalize(dFdx(VERTEX)), ty = normalize(cross(nn, tx));
	NORMAL = normalize(nn + tx * (c0 - cx) * 1.3 + ty * (c0 - cy) * 1.9);
	vec3 face = vec3(0.075, 0.077, 0.085) * (0.55 + 2.6 * pow(c0, 1.4) + 0.25 * weave);
	// the sticky side: paler, with paint it brought away and strings of glue
	float pk = smoothstep(0.56, 0.66, fb(vec2(q.x * 7.0, q.y * 95.0))); float st = smoothstep(0.62, 0.9, n(vec2(q.x * 60.0, q.y * 34.0)));
	vec3 back = mix(vec3(0.40, 0.375, 0.33), vec3(0.15, 0.13, 0.12), 0.45 * st) ; back = mix(back, vec3(0.62, 0.58, 0.52), pk * 0.85);
	bool sticky = part <= 1 && FRONT_FACING;
	ALBEDO = sticky ? back : face; ROUGHNESS = sticky ? 0.42 : 0.62; SPECULAR = 0.45;
	BACKLIGHT = vec3(0.20, 0.19, 0.17) * (1.0 - 0.5 * weave);
	if (part == 3) {
		float g = q.z * (0.35 + 0.65 * smoothstep(0.35, 0.7, fb(vec2(q.x * 6.0, q.y * 80.0))));
		if (g < 0.22 + 0.5 * h(floor(vec2(q.x * 90.0, q.y * 3000.0)))) discard;
		ALBEDO = vec3(0.40, 0.375, 0.33); ROUGHNESS = 0.35; NORMAL = nn;
	}
}"""

# what is out there: the storm's grey, the rain across it, and then someone
const OUT_SH := """shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float t; uniform float who = 0.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.98, 78.2))) * 43758.5); }
void fragment() {
	vec2 u = UV; float b = 0.16 + 0.34 * smoothstep(0.75, 0.25, u.y);
	float r = 0.0;
	for (int i = 0; i < 3; i++) {
		float s = 620.0 + 330.0 * float(i); float c = floor((u.x + u.y * 0.05) * s); float f = fract(u.y * (1.9 + 0.8 * float(i)) - t * (6.0 + h(vec2(c, float(i))) * 4.0) + h(vec2(c, 3.0)));
		r += smoothstep(0.80, 1.0, f) * smoothstep(0.5, 0.15, abs(fract((u.x + u.y * 0.05) * s) - 0.5)) * step(0.80, h(vec2(c, 7.0 + float(i)))) * 0.42;
	}
	float cx = mix(1.30, 0.50, smoothstep(0.0, 1.0, who)) + 0.004 * sin(t * 2.1); float x = abs(u.x - cx) * 1.8, y = (0.5 - u.y) * 1.9;   // metres; y from 1.35
	float hw = mix(0.055, 0.215, smoothstep(0.075, -0.07, y)); float d = min(x - hw, length(vec2(x, (y - 0.205) * 0.80)) - 0.082);
	float body = 1.0 - smoothstep(-0.030, 0.045, d);
	ALBEDO = vec3(0.80, 0.90, 1.0) * (b * (1.0 - 0.975 * body) + r * (1.0 - 0.92 * body));
}"""

const SLIT_SH := """shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, blend_add;
uniform float t; uniform float amt = 0.0; uniform float z0; uniform float z1; uniform float fr;
float h(float p) { return fract(sin(p * 127.1) * 43758.5453); }
float n(float p) { float i = floor(p), f = fract(p); return mix(h(i), h(i + 1.0), f * f * (3.0 - 2.0 * f)); }
void fragment() {
	float z = mix(z0, z1, UV.y); float w = (0.10 + 0.32 * n(z * 90.0) + 0.10 * n(z * 700.0)) * amt; float x = abs(UV.x - 0.5);
	float a = 1.0 - smoothstep(w * 0.6, w + 0.05, x); a *= smoothstep(fr - 0.012, fr + 0.020, z); a *= 0.80 + 0.20 * n(t * 9.0 + z * 40.0);
	ALBEDO = vec3(0.80, 0.90, 1.0) * 1.3 * a;
}"""

func gp(x: float, y: float, z: float) -> Vector3: return fps.gp(x, y, z)

static func _key(k: Array, x: float) -> float:
	for i in range(1, k.size()):
		if x <= float(k[i][0]):
			var a := clampf((x - float(k[i - 1][0])) / (float(k[i][0]) - float(k[i - 1][0])), 0.0, 1.0)
			return lerpf(float(k[i - 1][1]), float(k[i][1]), a * a * (3.0 - 2.0 * a))
	return float(k[-1][1])

func _mat(part: int) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = mats.sh; m.set_shader_parameter("zt", ZT); m.set_shader_parameter("part", part); return m

func setup(f, piv: Node3D, open: float):
	fps = f; pivot = piv
	if pivot: piv0 = pivot.rotation.y; piv1 = open
	noise.seed = 5; noise.frequency = 1.0
	mats["sh"] = Shader.new(); (mats.sh as Shader).code = SH
	for p in [0, 1, 2, 3]:
		var mi := MeshInstance3D.new(); mi.mesh = ArrayMesh.new(); mi.material_override = _mat(p); mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		mi.extra_cull_margin = 1.0; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if p < 2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi); parts[p] = mi
	strands = MeshInstance3D.new(); strands.mesh = ArrayMesh.new(); strands.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; strands.extra_cull_margin = 1.0; strands.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sm := StandardMaterial3D.new(); sm.albedo_color = Color(0.62, 0.58, 0.50); sm.roughness = 0.3; sm.cull_mode = BaseMaterial3D.CULL_DISABLED; sm.backlight_enabled = true; sm.backlight = Color(0.5, 0.5, 0.5); strands.material_override = sm; add_child(strands)
	card = MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(1.8, 1.9); card.mesh = qm
	var om := ShaderMaterial.new(); om.shader = Shader.new(); om.shader.code = OUT_SH; card.material_override = om; card.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(card); card.look_at_from_position(gp(10.75, 5.62, 1.35), gp(11.6, 5.98, 1.35), Vector3.UP)
	# what comes round the leaf's edge from outside, as soon as the tape is off it: a line of light in the corner, running down behind the peeling
	slit = MeshInstance3D.new(); var sq := QuadMesh.new(); sq.size = Vector2(0.007, Z1 - Z0); slit.mesh = sq; slit.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; slit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var lm := ShaderMaterial.new(); lm.shader = Shader.new(); lm.shader.code = SLIT_SH; slit.material_override = lm; add_child(slit)
	beam = SpotLight3D.new(); beam.light_color = Color(0.80, 0.90, 1.0); beam.spot_range = 3.0; beam.spot_angle = 24.0; beam.spot_attenuation = 0.4; beam.shadow_enabled = true; beam.shadow_bias = 0.01; beam.shadow_normal_bias = 0.2
	beam.light_volumetric_fog_energy = 1.2; beam.set_meta("own_shadow", true); add_child(beam)
	beam.look_at_from_position(gp(11.15, 5.60, 1.75), gp(9.93, 5.30, 1.31), Vector3.UP)
	key = OmniLight3D.new(); key.light_color = Color(1.0, 0.84, 0.64); key.omni_range = 0.9; key.light_energy = 0.0; key.shadow_enabled = false; key.light_specular = 0.6; key.light_volumetric_fog_energy = 0.0
	key.set_meta("own_shadow", true); add_child(key); key.global_position = gp(9.74, 5.06, 1.56)
	cam = Camera3D.new(); cam.fov = 24.0; cam.near = 0.02; add_child(cam)
	var at := CameraAttributesPractical.new()
	at.dof_blur_far_enabled = true; at.dof_blur_far_distance = 0.50; at.dof_blur_far_transition = 0.30; at.dof_blur_near_enabled = true; at.dof_blur_near_distance = 0.32; at.dof_blur_near_transition = 0.10; at.dof_blur_amount = 0.08
	cam.attributes = at
	_frame(); cam.make_current()

func tick(dt: float):
	t += dt; _frame()

func gap() -> float: return _key(GAP, t)

func _leaf(d: float, z: float, lift := 0.0) -> Vector3:   # a point of the leaf's face, d in from its edge
	var r := CY - 4.40 - d; var a := asin(clampf(gap() / (CY - 4.40), 0.0, 1.0))
	return gp(CX - lift + sin(a) * r, 4.40 + cos(a) * r, MIR - z)

func _frame():
	var g := gap(); var fr := _key(FRONT, t); var torn := t >= T_TEAR
	if pivot: pivot.rotation.y = piv0 + signf(piv1 - piv0) * asin(clampf(g / (CY - 4.40), 0.0, 1.0))
	# the camera: a hand's breadth nearer in the whole of it, and not steady only where the last of it lets go
	var k := clampf(t / 3.7, 0.0, 1.0); k = k * k * (3.0 - 2.0 * k)
	cam.look_at_from_position(gp(lerpf(9.590, 9.612, k), lerpf(5.105, 5.120, k), lerpf(1.345, 1.340, k)), gp(9.972, lerpf(5.302, 5.312, k), lerpf(1.330, 1.326, k)), Vector3.UP)
	var jolt := 0.0   # the frame it is fixed to takes the two pulls
	if t > 0.42: jolt += 0.0011 * exp(-13.0 * (t - 0.42)) * sin(60.0 * (t - 0.42))
	if t > 0.87: jolt += 0.0042 * exp(-7.5 * (t - 0.87)) * sin(46.0 * (t - 0.87))
	cam.global_position += Vector3(jolt * 0.5, jolt, 0); cam.rotate_object_local(Vector3.FORWARD, jolt * 1.6)
	var who := smoothstep(2.75, 3.45, t)
	(card.material_override as ShaderMaterial).set_shader_parameter("t", t); (card.material_override as ShaderMaterial).set_shader_parameter("who", who)
	var sm: ShaderMaterial = slit.material_override; sm.set_shader_parameter("t", t); sm.set_shader_parameter("fr", fr); sm.set_shader_parameter("z0", Z0); sm.set_shader_parameter("z1", Z1)
	sm.set_shader_parameter("amt", smoothstep(0.86, 1.05, t)); var sp := _leaf(-0.001, (Z0 + Z1) * 0.5, 0.0012)
	slit.global_transform = Transform3D(Basis.looking_at(sp - cam.global_position, Vector3.UP), sp); slit.visible = g < 0.09
	beam.light_energy = 6.0 * (1.0 - 0.80 * smoothstep(2.95, 3.40, t))
	key.light_energy = 0.15
	for p in parts: ((parts[p] as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("torn", 1.0 if torn else 0.0)
	_sheet(g, fr, torn)

func _tz(z: float) -> float:   # when the peeling comes past this height
	for i in range(1, FRONT.size()):
		if z >= float(FRONT[i][1]):
			var a := clampf((z - float(FRONT[i][1])) / maxf(float(FRONT[i - 1][1]) - float(FRONT[i][1]), 0.0001), 0.0, 1.0)
			return lerpf(float(FRONT[i][0]), float(FRONT[i - 1][0]), a)
	return 99.0

# a row of the free sheet: from its foot at the reveal (how much of that half has come up: up) out along it, as it swings and curls
func _free(z: float, tau: float, up: float) -> Array:
	var w := noise.get_noise_2d(z * 9.0, t * 1.3); var gust := 0.6 + 0.4 * sin(t * 2.3 + 1.0)
	var sw := 1.0 - exp(-7.0 * tau) * cos(19.0 * tau)                         # it springs up off the leaf, past its rest and back
	var after := maxf(t - T_TEAR, 0.0)
	var kick := 0.95 * exp(-3.8 * after) * sin(19.0 * after) * smoothstep(1.45, ZT, z) if after > 0.0 else 0.0
	if kick < 0.0: kick *= 0.3   # (it swings back half-heartedly: all the way, it looked stuck down again)
	var fl := gust * (0.10 * sin(t * 8.0 - z * 21.0) + 0.05 * sin(t * 13.0 + z * 37.0)) * minf(tau * 2.0, 1.0)
	var b0 := lerpf(PI * 0.5 + 0.35 * sw, 0.95 + 0.25 * w, up) + kick * 0.5 + fl * 0.4
	var b1 := lerpf(PI * 0.5 + (1.15 + 0.5 * w) * sw, 2.35 + 0.5 * w, up) + kick + fl
	return [b0, b1]

func _sheet(g: float, fr: float, torn: bool):
	var vj := PackedVector3Array(); var vl := PackedVector3Array(); var vr := PackedVector3Array(); var vg := PackedVector3Array()
	var uj := PackedVector2Array(); var ul := PackedVector2Array(); var cg := PackedColorArray()
	var tips := []
	for iv in NV + 1:
		var z := lerpf(Z0, Z1, float(iv) / NV); var tau := t - _tz(z); var zz := MIR - z
		var held := torn and z < ZT                                            # below the tear its reveal half stays down
		var up := 0.0
		if torn and not held: up = smoothstep(ZT + 0.095, ZT - 0.01, z) * smoothstep(0.0, 0.30, t - T_TEAR) * 0.92
		var f := smoothstep(0.0, 0.055, tau)
		var ang := _free(z, maxf(tau, 0.0), up)
		var jit := noise.get_noise_2d(z * 30.0, 4.0)
		# the reveal's half, from the corner (u 0) to its edge (u -1): the part that has come up belongs to the free sheet
		var foot := gp(CX - up * HW, CY, zz); var ln := HL + HW * up
		var pts := []                                                             # the free sheet, from its foot
		var c := foot; var m := NJ + NL
		for i in m + 1:
			pts.append(c)
			var s := (float(i) + 0.5) / m; var a: float = lerpf(ang[0], ang[1], s)
			c += (gp(CX + cos(a), CY - sin(a), zz) - gp(CX, CY, zz)) * (ln / m)
		for i in NJ + 1:
			var u := float(i) / NJ                                                # 0 corner .. 1 edge
			var p := gp(CX - u * HW, CY - 0.0006 - 0.0008 * maxf(0.0, jit) * (1.0 - u), zz)
			if u < up:   # it has come up: this far along the free sheet from its foot
				p = _along(pts, (up - u) * HW / ln)
			vj.append(p); uj.append(Vector2(-u, z))
		# the leaf's half
		var pe := clampf(g * (0.95 + 0.5 * jit) + 0.0015, 0.0, HL * 0.94)         # how far in from the edge it has let go, where it still holds
		var lf := _leaf(pe, z, 0.0006); var cn := gp(CX, CY, zz)
		for i in NL + 1:
			var u := float(i) / NL; var d := u * HL; var p: Vector3
			if d <= pe:
				var k := d / maxf(pe, 0.0001); p = cn.lerp(lf, k); p += (gp(CX - 1.0, CY - 0.4, zz) - gp(CX, CY, zz)) * (0.10 * pe * k * (1.0 - k) * 4.0 * (0.4 + jit))   # drawn tight, a little slack here and there
			else: p = _leaf(d, z, 0.0006)
			if f > 0.0: p = p.lerp(_along(pts, (up * HW + d) / ln), f)
			vl.append(p); ul.append(Vector2(u, z)); vr.append(_leaf(d, z, 0.0008)); vg.append(_leaf(d, z, 0.0004)); cg.append(Color(smoothstep(0.02, 0.12, tau), 0, 0))
		if tau > 0.0 and tau < 0.24 and z > ZT: tips.append([z, tau])
	_put(0, vj, uj, NJ, PackedColorArray(), false); _put(1, vl, ul, NL, PackedColorArray(), true); _put(2, vr, ul, NL, PackedColorArray(), true); _put(3, vg, ul, NL, cg, true)
	_strands(tips, vl)

func _along(pts: Array, s: float) -> Vector3:
	var x := clampf(s, 0.0, 1.0) * (pts.size() - 1); var i := mini(int(x), pts.size() - 2)
	return (pts[i] as Vector3).lerp(pts[i + 1], x - i)

func _put(p: int, v: PackedVector3Array, uv: PackedVector2Array, nu: int, col: PackedColorArray, flip: bool):
	var w := nu + 1; var nrm := PackedVector3Array(); nrm.resize(v.size()); var idx := PackedInt32Array()
	for iv in NV + 1:
		for iu in w:
			var a := v[iv * w + maxi(iu - 1, 0)]; var b := v[iv * w + mini(iu + 1, nu)]
			var c := v[maxi(iv - 1, 0) * w + iu]; var d := v[mini(iv + 1, NV) * w + iu]
			var n := (d - c).cross(b - a); nrm[iv * w + iu] = (-n if flip else n).normalized()
	for iv in NV:
		for iu in nu:
			var a := iv * w + iu
			if flip: idx.append_array([a, a + 1, a + w, a + 1, a + w + 1, a + w])
			else: idx.append_array([a, a + w, a + 1, a + 1, a + w, a + w + 1])
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = nrm; arr[Mesh.ARRAY_TEX_UV] = uv; arr[Mesh.ARRAY_INDEX] = idx
	if col.size(): arr[Mesh.ARRAY_COLOR] = col
	var am: ArrayMesh = (parts[p] as MeshInstance3D).mesh; am.clear_surfaces(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)

# strings of glue between the sheet and the leaf, just above where it is coming off; each holds a moment and is gone
func _strands(tips: Array, vl: PackedVector3Array):
	var am: ArrayMesh = strands.mesh; am.clear_surfaces()
	var v := PackedVector3Array(); var nr := PackedVector3Array(); var ix := PackedInt32Array()
	var side := cam.global_basis.x
	for tp in tips:
		var z: float = tp[0]; var iv := int(round((z - Z0) / (Z1 - Z0) * NV))
		for j in 3:
			var r := absf(noise.get_noise_2d(z * 400.0 + j * 31.0, 9.0)) * 2.0
			if float(tp[1]) > 0.05 + 0.19 * fposmod(r * 7.0, 1.0): continue
			var iu := 3 + int(fposmod(r * 23.0, 1.0) * (NL - 4)); var a := vl[iv * (NL + 1) + iu]; var b := _leaf(HL * float(iu) / NL, z - 0.004, 0.0)
			var mid := a.lerp(b, 0.5) + Vector3(0, -0.0015, 0); var wd := 0.00035 + 0.0004 * fposmod(r * 5.0, 1.0)
			var n0 := v.size()
			for q in [[a, wd * 1.8], [mid, wd * 0.6], [b, wd * 2.0]]:
				v.append((q[0] as Vector3) - side * float(q[1])); v.append((q[0] as Vector3) + side * float(q[1])); nr.append(cam.global_basis.z); nr.append(cam.global_basis.z)
			ix.append_array([n0, n0 + 1, n0 + 2, n0 + 1, n0 + 3, n0 + 2, n0 + 2, n0 + 3, n0 + 4, n0 + 3, n0 + 5, n0 + 4])
	if ix.is_empty(): return
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = nr; arr[Mesh.ARRAY_INDEX] = ix
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
