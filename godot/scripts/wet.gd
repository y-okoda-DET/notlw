## 雨に濡れた夏希の服。第4章（3時半）と監督の章（2時半、車の横）で使う
# 2026-12-27（採点 90点2回目「監督の章の夏希：服が白く飛び、襟と袖口が読めず、裸に近く見える」）: she has been out in the rain an hour,
# and her pale jersey was printed as dry as her skin, the same tone. Wet wool is darker than the skin at its neck and cuffs, and its
# ribs stand out. The cloth is told from the skin, the hair and the jeans by its own colour (pale and nearly grey) in the one texture
extends RefCounted
const WET_SHADER := """
shader_type spatial;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap_anisotropic;
uniform bool has_nrm = false;
uniform vec4 tint : source_color = vec4(1.0);
uniform float wet = 0.40;
uniform float ribs = 9.0;
float cloth(vec3 q) {
	vec3 s = pow(q, vec3(1.0 / 2.2)); float hi = max(s.r, max(s.g, s.b)); float lo = min(s.r, min(s.g, s.b));
	return smoothstep(0.115, 0.075, (hi - lo) / max(hi, 0.01)) * smoothstep(0.34, 0.46, hi);
}
void fragment() {
	vec3 c = texture(tex, UV).rgb;
	float knit = cloth(textureLod(tex, UV, 3.0).rgb);
	if (has_nrm) { NORMAL_MAP = texture(nrm, UV).rgb; NORMAL_MAP_DEPTH = mix(1.0, 2.2, knit); }
	float f = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	// its ribs: the drawn ones are a few percent of tone, and the print's dots ate them (bare skin, to the eye). Told from the cloth
	// around them and made many times deeper
	// (the cloth around: eight taps, only those on cloth; a low mip ran over the seams of her map and drew squares on her chest)
	vec2 px = 1.0 / vec2(textureSize(tex, 0)); float sum = 0.0; float n = 0.0;
	for (int i = 0; i < 8; i++) {
		float an = float(i) * 0.785398 + 0.3; float r = (i % 2 == 0) ? 13.0 : 22.0;
		vec3 q = textureLod(tex, UV + vec2(cos(an), sin(an)) * r * px, 2.0).rgb;
		float k = cloth(q); sum += dot(q, vec3(0.333)) * k; n += k;
	}
	float fine = dot(textureLod(tex, UV, 1.5).rgb, vec3(0.333));
	float rib = n > 5.0 ? clamp(pow(fine / max(sum / n, 0.001), ribs), 0.15, 2.2) : 1.0;
	vec3 w = c * vec3(0.92, 0.97, 1.08) * wet * mix(1.0, rib, knit) * (1.0 - 0.55 * smoothstep(0.30, 0.85, f));
	ALBEDO = mix(c, w, knit) * tint.rgb; ROUGHNESS = mix(0.8, 0.6, knit); SPECULAR = mix(0.2, 0.35, knit);
}
"""
static func put_on(inst: Node, wet := 0.40, keep := false):   # keep: the hands' own ink (faceink.gd put_skin) stays on it
	for mi: MeshInstance3D in inst.find_children("*", "MeshInstance3D", true, false):
		if String(mi.name).contains("head") or mi.mesh == null: continue
		for si in mi.mesh.get_surface_count():
			var bm := mi.get_active_material(si) as BaseMaterial3D
			if bm == null or bm.albedo_texture == null: continue
			var sm := ShaderMaterial.new(); var sh := Shader.new(); sh.code = WET_SHADER; sm.shader = sh
			sm.set_shader_parameter("wet", wet); sm.set_shader_parameter("tex", bm.albedo_texture); sm.set_shader_parameter("tint", bm.albedo_color)
			if bm.normal_enabled and bm.normal_texture: sm.set_shader_parameter("nrm", bm.normal_texture); sm.set_shader_parameter("has_nrm", true)
			if keep: sm.next_pass = bm.next_pass
			mi.set_surface_override_material(si, sm)
			print("WET %s/%d %s" % [mi.name, si, bm.resource_name])
