## 腕の模型の袖に、布の皺と袖口を足す（2026-12-31、採点「板打ちの袖が平たい筒に見える」、ユーザー「すべて直しましょう」）
# The arm models (props/*_arm_*.glb) have a smooth sleeve, and printed in one ink it was a flat pipe. Over the model's own picture: the cuff a
# turned edge standing off the wrist, the cloth pushed up behind it in a few slanting folds, more of them where the arm bends, their hollows dark and
# their ridges light. The hand is left as it is. The upper sleeve (story.gd _sleeve_cloth) goes on in the same cloth
extends RefCounted
const CODE := """shader_type spatial;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap_anisotropic;
uniform bool has_nrm = false;
uniform vec3 tint = vec3(1.0);
uniform mat4 to_arm; uniform mat4 from_arm;
uniform vec3 stump = vec3(0.033, -0.045, 0.297);
uniform float cuff = 0.02;
uniform float amp = 0.0062;
uniform float deep = 1.0;
varying float fo; varying float zz; varying float an;
float sq(float x) { return x * x; }
float fold(float th, float z) {   // -1 a hollow .. 1 a ridge
	float a = sin(6.2832 * (z * 17.0 + 0.23 * sin(th + 0.6)) + 0.9 * sin(th * 2.0 + 1.1));
	float b = sin(6.2832 * (z * 9.0 - 0.34 * cos(th - 0.8)) + 1.7);
	float f = 1.0 - 2.0 * pow(abs(a) + 1e-4, 0.65);
	float k = 0.34 + 0.75 * exp(-sq((z - cuff - 0.045) / 0.035)) + 0.45 * smoothstep(0.15, 0.24, z);
	return (f * (0.65 + 0.35 * sin(th + 2.0 + z * 14.0)) + 0.40 * b) * k * smoothstep(cuff + 0.016, cuff + 0.034, z) * mix(1.0, 0.25, smoothstep(0.24, 0.29, z));   // (the open end lies inside the upper sleeve)
}
float lip(float z) { float q = (z - cuff - 0.010) / 0.0105; return exp(-q * q * q * q); }
float high(float th, float z) { return amp * fold(th, z) + 0.0060 * lip(z); }
void vertex() {
	vec3 p = (to_arm * vec4(VERTEX, 1.0)).xyz; vec3 n = normalize((to_arm * vec4(NORMAL, 0.0)).xyz);
	zz = p.z; fo = 0.0; an = 0.0;
	if (p.z > cuff - 0.004) {
		vec2 c = stump.xy * clamp(p.z / stump.z, 0.0, 1.1); vec2 r = p.xy - c; float R = max(length(r), 0.01);
		float th = atan(r.y, r.x); vec3 out_d = vec3(r / R, 0.0); vec3 tan_d = vec3(-out_d.y, out_d.x, 0.0);
		float h = high(th, p.z);
		float dz = (high(th, p.z + 0.002) - high(th, p.z - 0.002)) / 0.004; float dt = (high(th + 0.05, p.z) - high(th - 0.05, p.z)) / (0.1 * R);
		float on = smoothstep(cuff - 0.004, cuff + 0.002, p.z);
		p += out_d * h * on; n = normalize(n - (vec3(0.0, 0.0, 1.0) * dz + tan_d * dt) * on * 0.9);
		fo = fold(th, p.z); an = th;
	}
	VERTEX = (from_arm * vec4(p, 1.0)).xyz; NORMAL = normalize((from_arm * vec4(n, 0.0)).xyz);
}
void fragment() {
	vec3 c = texture(tex, UV).rgb * tint;
	if (has_nrm) NORMAL_MAP = texture(nrm, UV).rgb;
	float cl = smoothstep(cuff - 0.002, cuff + 0.003, zz);
	float k = mix(0.50, 1.32, smoothstep(-0.75, 0.75, fo));
	k *= 1.0 + 0.55 * lip(zz) - 0.75 * exp(-sq((zz - cuff - 0.026) / 0.0045)) - 0.5 * exp(-sq((zz - cuff + 0.001) / 0.0025));   // the turned edge, the seam behind it, the dark where it leaves the wrist
	float rib = 0.5 + 0.5 * sin(an * 44.0); k *= mix(0.88 + 0.22 * rib, 1.0, smoothstep(0.2, 1.2, fwidth(an) * 44.0));
	ALBEDO = c * mix(1.0, mix(1.0, k, deep), cl);
	ROUGHNESS = mix(0.75, 0.95, cl); SPECULAR = mix(0.3, 0.12, cl);
}
"""
static func put_on(arm: Node3D, tint := Color(1, 1, 1), cuff := 0.02, deep := 1.0):
	var inst := arm.get_child(0) as Node3D
	var sh := Shader.new(); sh.code = CODE
	for mi: MeshInstance3D in inst.find_children("*", "MeshInstance3D", true, false):
		var src := mi.mesh.surface_get_material(0) as BaseMaterial3D
		if src == null: continue
		var sm := ShaderMaterial.new(); sm.shader = sh
		sm.set_shader_parameter("tex", src.albedo_texture)
		if src.normal_enabled and src.normal_texture: sm.set_shader_parameter("nrm", src.normal_texture); sm.set_shader_parameter("has_nrm", true)
		var rel := Transform3D(); var nd: Node3D = mi
		while nd != inst: rel = nd.transform * rel; nd = nd.get_parent()
		sm.set_shader_parameter("to_arm", Projection(rel)); sm.set_shader_parameter("from_arm", Projection(rel.affine_inverse()))
		sm.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b)); sm.set_shader_parameter("cuff", cuff); sm.set_shader_parameter("deep", deep)
		mi.material_override = sm
