## 2026-12-26（別の担当の見直し「顔が白い面で、目と口が読めない」：零時の桐生・5章の真琴・去年の大河）: in a flat light a face a few metres
## off printed as one pale shape: lit past what the paper can show, the picture on its skin averaged away with distance, and the dots
## take what is left. A second pass over each head darkens what is darker than the skin about it (brows, lashes, nostrils, the line of the mouth), and more the
## smaller the face is in the frame. Near by it does next to nothing. It adds no line that is not in the skin's own picture.
## --ink0: without (check only)
extends RefCounted
const CODE := """shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D scr : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform float knee = 1.2; uniform float top = 2.6;   // against the light about it (the print lifts each part of the sheet by its own mean, riso2.gdshader dodge_gain): above the knee the lit face is pressed together, so that it does not go to bare paper
uniform float rim = 0.0;   // hands about a flame (put_hands)
uniform float near_k = 0.35; uniform float far_k = 4.5;
float y(vec3 c) { return dot(c, vec3(0.30, 0.55, 0.15)); }
float ys(vec3 c) { return dot(c, vec3(0.80, 0.16, 0.04)); }   // the skin's picture, seen mostly by its red: lips are pale in it (by brightness they printed as black lipstick), brows and eyes are not
void fragment() {
	vec2 sz = vec2(textureSize(tex, 0)); vec2 dx = dFdx(UV) * sz; vec2 dy = dFdy(UV) * sz;
	float lod = max(0.0, 0.5 * log2(max(dot(dx, dx), dot(dy, dy))));
	float far = smoothstep(1.2, 3.4, lod);   // what is dark within 3 mm is drawn as dark there (jaw.gd _ink), so a brow or an eye is not thinner than the dots
	float r = clamp(mix(ys(textureLod(tex, UV, max(0.0, lod - 2.5)).rgb) / max(COLOR.b, 0.02), COLOR.g, far), 0.0, 1.0);
	if (COLOR.a > 0.3) {   // the front of the face, whose picture is whole: the darkest within a pixel or so
		vec2 px = dFdx(UV) * mix(0.3, 1.4, far), py = dFdy(UV) * mix(0.3, 1.4, far); float a = 9.0;
		for (int i = -1; i <= 1; i++) for (int j = -1; j <= 1; j++) a = min(a, ys(textureLod(tex, UV + (px * float(i) + py * float(j)) * (i != 0 && j != 0 ? 0.7 : 1.0), max(0.0, lod - 0.7)).rgb));
		r = min(r, mix(1.0, clamp(a / max(COLOR.b, 0.02), 0.0, 1.0), smoothstep(0.3, 1.0, COLOR.a)));
	}
	float k = mix(near_k, far_k, smoothstep(1.2, 4.2, lod)) * (1.0 + 0.9 * smoothstep(3.4, 4.8, lod)) * COLOR.r;   // (r: not in the hair)
	vec3 c = textureLod(scr, SCREEN_UV, 0.0).rgb; float l = y(c);
	vec2 o = vec2(0.045, 0.08); float m = y(textureLod(scr, SCREEN_UV, 6.0).rgb) * 2.0;
	m += y(textureLod(scr, SCREEN_UV + vec2(o.x, 0.0), 6.0).rgb) + y(textureLod(scr, SCREEN_UV - vec2(o.x, 0.0), 6.0).rgb) + y(textureLod(scr, SCREEN_UV + vec2(0.0, o.y), 6.0).rgb) + y(textureLod(scr, SCREEN_UV - vec2(0.0, o.y), 6.0).rgb);
	m = max(m / 6.0, 0.002); float kn = knee * m;
	float room = (top - knee) * m; float l2 = l <= kn ? l : kn + room * (1.0 - exp(-(l - kn) / room));
	float turn = 1.0 - 0.85 * rim * smoothstep(0.35, 1.0, l / m) * smoothstep(0.22, 0.70, 1.0 - clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0));   // the sides of each finger fall off: lit flat from 5 cm off the hand was one pale lump
	k *= smoothstep(0.15, 0.7, l / m);   // (a face in the dark keeps what light it has)
	ALBEDO = turn * c * (l2 / max(l, 0.0001)) * max(pow(smoothstep(0.0, 0.80, r), k), 0.06);
	if (rim > 0.0) { vec3 t = textureLod(tex, UV, lod).rgb; ALBEDO = mix(c, ALBEDO, smoothstep(0.10, 0.22, (t.r - t.b) / max(t.r + t.b, 0.01)) * smoothstep(0.08, 0.20, y(t))); }   // the skin only: her sleeves are as they were
}"""
static var SH: Shader
static func put_hands(root: Node):   # who carries the candle
	for mi: MeshInstance3D in root.find_children("*_body", "MeshInstance3D", true, false):
		for i in mi.get_surface_override_material_count():
			var d := mi.get_surface_override_material(i) as BaseMaterial3D
			put_on(d)
			if d and d.next_pass is ShaderMaterial:
				for q in [["near_k", 0.01], ["far_k", 0.01], ["knee", 0.9], ["top", 1.8], ["rim", 1.0]]: d.next_pass.set_shader_parameter(q[0], q[1])
static func put_on(d: BaseMaterial3D):
	if "--ink0" in OS.get_cmdline_user_args() or d == null or d.albedo_texture == null or d.next_pass != null: return
	if SH == null: SH = Shader.new(); SH.code = CODE
	var m := ShaderMaterial.new(); m.shader = SH; m.set_shader_parameter("tex", d.albedo_texture)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--fk="): var q := a.substr(5).split(","); m.set_shader_parameter("knee", float(q[0])); m.set_shader_parameter("top", float(q[1])); m.set_shader_parameter("far_k", float(q[2]))
	d.next_pass = m
