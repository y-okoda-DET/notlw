## 2026-12-26（別の担当の見直し「顔が白い面で、目と口が読めない」：零時の桐生・5章の真琴・去年の大河）: in a flat light a face a few metres
## off printed as one pale shape: the picture on its skin is averaged away with distance, and the dots take what is left. A second
## pass over each head darkens what is darker than the skin about it (brows, lashes, nostrils, the line of the mouth), and more the
## smaller the face is in the frame. Near by it does next to nothing. It adds no line that is not in the skin's own picture.
## --ink0: without (check only)
extends RefCounted
const CODE := """shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float near_k = 0.35; uniform float far_k = 5.0;
float y(vec3 c) { return dot(c, vec3(0.30, 0.55, 0.15)); }
void fragment() {
	vec2 sz = vec2(textureSize(tex, 0)); vec2 dx = dFdx(UV) * sz; vec2 dy = dFdy(UV) * sz;
	float lod = max(0.0, 0.5 * log2(max(dot(dx, dx), dot(dy, dy))));
	float a = y(textureLod(tex, UV, max(0.0, lod - 1.0)).rgb);           // a little sharper than the eye would have it
	float b = y(textureLod(tex, UV, max(lod + 1.6, 5.2)).rgb);
	float r = clamp(a / max(b, 0.02), 0.0, 1.0);
	float k = mix(near_k, far_k, smoothstep(1.2, 4.2, lod)) * smoothstep(0.10, 0.22, b);   // (not in the hair)
	ALBEDO = vec3(max(pow(smoothstep(0.0, 0.94, r), k), 0.06));
}"""
static var SH: Shader
static func put_on(d: BaseMaterial3D):
	if "--ink0" in OS.get_cmdline_user_args() or d == null or d.albedo_texture == null or d.next_pass != null: return
	if SH == null: SH = Shader.new(); SH.code = CODE
	var m := ShaderMaterial.new(); m.shader = SH; m.set_shader_parameter("tex", d.albedo_texture); d.next_pass = m
