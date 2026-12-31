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
uniform float rim_lo = 0.35; uniform float rim_hi = 1.0;   // how lit the hand must be for it (put_skin: also in half light)
uniform float rim_a = 0.22; uniform float rim_b = 0.70; uniform float far_edge = 0.0;   // how wide the edge is
uniform vec3 hand_a = vec3(1e6); uniform vec3 hand_b = vec3(1e6);   // put_skin: where the two hands are (Hands, below): a pale jersey is as much skin as skin is, by its colour
uniform float neck_k = 1.2; uniform vec3 neck_at = vec3(1e6); uniform float bare = 0.0;   // bare: in short sleeves (taiga): his arms too
uniform float cloth_edge = 0.0;   // put_skin
uniform float boost = 0.0;   // put_skin: the middle of an arm or a hand up, against jeans that print as the same blue
uniform float lift = 0.0;   // skin darker than the light about it is raised a little, so that it does not go the same ink as the wall behind
uniform float ear = 0.0;   // (set with hair_edge, only in the scenes that need it) 2026-12-26（採点「耳が白くとがって出る」：21時・0時半の真琴）: across a room the hair goes the wall's own dark, and the lit ears stood out from it as two white points
uniform float hair_edge = 0.0;   // story.gd _hair_edge: a thin light along the hair's outline, where the whole head was lost before a dark wall
uniform float thin = 0.0;   // 2026-12-31（ユーザー「お化けみたいに見える」、ろうそくの真琴）: 1 = none of the thickening: two metres off, her eyes were two black holes and her mouth a bar
uniform float near_k = 0.35; uniform float far_k = 4.5;
float y(vec3 c) { return dot(c, vec3(0.30, 0.55, 0.15)); }
float ys(vec3 c) { return dot(c, vec3(0.80, 0.16, 0.04)); }   // the skin's picture, seen mostly by its red: lips are pale in it (by brightness they printed as black lipstick), brows and eyes are not
void fragment() {
	vec2 sz = vec2(textureSize(tex, 0)); vec2 dx = dFdx(UV) * sz; vec2 dy = dFdy(UV) * sz;
	float lod = max(0.0, 0.5 * log2(max(dot(dx, dx), dot(dy, dy))));
	float far = smoothstep(1.2, 3.4, lod);   // what is dark within 3 mm is drawn as dark there (jaw.gd _ink), so a brow or an eye is not thinner than the dots
	float r = clamp(mix(ys(textureLod(tex, UV, max(0.0, lod - 2.5)).rgb) / max(COLOR.b, 0.02), COLOR.g, far), 0.0, 1.0);
	float r0 = clamp(ys(textureLod(tex, UV, max(0.0, lod - 1.0)).rgb) / max(COLOR.b, 0.02), 0.0, 1.0);
	if (COLOR.a > 0.3) {   // the front of the face, whose picture is whole: the darkest within a pixel or so
		vec2 px = dFdx(UV) * mix(0.3, 1.4, far), py = dFdy(UV) * mix(0.3, 1.4, far); float a = 9.0;
		for (int i = -1; i <= 1; i++) for (int j = -1; j <= 1; j++) a = min(a, ys(textureLod(tex, UV + (px * float(i) + py * float(j)) * (i != 0 && j != 0 ? 0.7 : 1.0), max(0.0, lod - 0.7)).rgb));
		r = min(r, mix(1.0, clamp(a / max(COLOR.b, 0.02), 0.0, 1.0), smoothstep(0.3, 1.0, COLOR.a)));
	}
	r = mix(r, r0, thin);
	float k = mix(near_k, far_k, smoothstep(1.2, 4.2, lod)) * (1.0 + 0.9 * smoothstep(3.4, 4.8, lod)) * COLOR.r;   // (r: not in the hair)
	vec3 c = textureLod(scr, SCREEN_UV, 0.0).rgb; float l = y(c);
	vec2 o = vec2(0.045, 0.08); float m = y(textureLod(scr, SCREEN_UV, 6.0).rgb) * 2.0;
	m += y(textureLod(scr, SCREEN_UV + vec2(o.x, 0.0), 6.0).rgb) + y(textureLod(scr, SCREEN_UV - vec2(o.x, 0.0), 6.0).rgb) + y(textureLod(scr, SCREEN_UV + vec2(0.0, o.y), 6.0).rgb) + y(textureLod(scr, SCREEN_UV - vec2(0.0, o.y), 6.0).rgb);
	m = max(m / 6.0, 0.002); float kn = knee * m;
	float room = (top - knee) * m; float l2 = l <= kn ? l : kn + room * (1.0 - exp(-(l - kn) / room));
	float wide = far_edge * smoothstep(0.0005, 0.0014, length(dFdx(VERTEX)));   // by how many millimetres a dot covers there: at two metres a finger's edge is thinner than the dots
	float tiny = far_edge * smoothstep(0.0015, 0.0023, length(dFdx(VERTEX)));   // across a room a hand is all edge: it stays the light patch it was (and lit from the side it keeps its lit edge)
	float turn = 1.0 - 0.85 * rim * (1.0 - tiny) * (1.0 - far_edge * smoothstep(0.6, 1.1, l / m)) * smoothstep(rim_lo, rim_hi, l / m) * smoothstep(mix(rim_a, 0.03, wide), mix(rim_b, 0.34, wide), 1.0 - clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0));   // the sides of each finger fall off: lit flat from 5 cm off the hand was one pale lump
	l2 *= 1.0 + lift * smoothstep(0.04, 0.20, l / m) * (1.0 - smoothstep(0.55, 1.15, l / m)) * (rim > 0.0 ? 1.0 : COLOR.r);
	l2 *= 1.0 + boost * smoothstep(0.02, 0.15, l / m) * (1.0 - smoothstep(1.0, 2.0, l / m));
	k *= smoothstep(0.12, 0.5, l / m);
	k += 1.1 * COLOR.r * smoothstep(1.2, 2.6, l / m);   // burnt by a flame, the iris went to paper with the skin about it
	float close = (rim > 0.0 ? 0.0 : COLOR.r) * (1.0 - smoothstep(0.0008, 0.0012, length(dFdy(VERTEX))));   // a face that fills the frame, by a flame: a side of the nose turned from it, only a little cooler, went to the blue plate, a black wedge by the eye
	vec3 tint = textureLod(scr, SCREEN_UV, 6.0).rgb; c = mix(c, tint * l / max(y(tint), 0.0001), 0.6 * close * smoothstep(0.4, 0.9, l / m)); k += 0.9 * close;   // (a face in the dark keeps what light it has)
	ALBEDO = turn * c * (l2 / max(l, 0.0001)) * max(pow(smoothstep(0.0, 0.80, r), k), 0.06);
	if (rim <= 0.0) {   // the head, off the face (COLOR.r 0): the ears, and the hair
		float t = y(textureLod(tex, UV, lod).rgb); float off = 1.0 - COLOR.r;
		ALBEDO *= 1.0 - ear * smoothstep(0.8, 2.4, lod) * off * smoothstep(0.10, 0.22, t);
		// a sheen that comes in slowly toward the outline and mostly from above, broken by the strands (an even line round the head read as headphones)
		vec3 nn = normalize(NORMAL); float up = clamp(dot(nn, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz) * 0.6 + 0.4, 0.0, 1.0);
		float hs = pow(1.0 - abs(dot(nn, normalize(VIEW))), 1.6) * mix(0.25, 1.0, up) * mix(0.55, 1.35, smoothstep(0.3, 1.7, y(textureLod(tex, UV, max(lod - 1.0, 0.0)).rgb) / max(y(textureLod(tex, UV, lod + 3.0).rgb), 0.002)));
		// only before the dark: before a wall that is itself a little lit (4時 on the stairs) the black head stands by itself, and the sheen went the wall's own tone, a bite out of the crown
		float wall = max(max(y(textureLod(scr, SCREEN_UV + vec2(o.x, 0.0), 5.0).rgb), y(textureLod(scr, SCREEN_UV - vec2(o.x, 0.0), 5.0).rgb)), y(textureLod(scr, SCREEN_UV - vec2(0.0, o.y), 5.0).rgb));
		// 2026-12-27（採点「髪の輪が帽子のように見える」、22時の夏希）: from ear to ear it was a band. It falls from the side that has more light, and goes out over the crown
		float yl = y(textureLod(scr, SCREEN_UV - vec2(o.x * 2.5, 0.0), 6.0).rgb), yr = y(textureLod(scr, SCREEN_UV + vec2(o.x * 2.5, 0.0), 6.0).rgb);
		float sd = clamp((yr - yl) / (yr + yl + 0.0005) * 3.0, -1.0, 1.0); hs *= mix(0.08, 1.15, smoothstep(-0.15, 0.55, nn.x * (abs(sd) < 0.15 ? -1.0 : sign(sd))));
		ALBEDO += vec3(0.62, 0.80, 1.0) * hair_edge * off * (1.0 - smoothstep(0.05, 0.14, t)) * hs * (1.0 - smoothstep(0.003, 0.010, wall));
	}
	if (rim > 0.0 && neck_at.x < 1e5) {   // the body's part of the neck is pressed and lifted as the face over it is: left as it was lit it stood under the face as a white post
		vec3 wn = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz; float kf = neck_k * m, rf = 1.15 * neck_k * m;
		float lf = l <= kf ? l : kf + rf * (1.0 - exp(-(l - kf) / rf)); lf *= 1.0 + 0.7 * smoothstep(0.04, 0.20, l / m) * (1.0 - smoothstep(0.55, 1.15, l / m));
		c *= mix(1.0, lf / max(l, 0.0001) * mix(1.0, 0.82, smoothstep(0.5, 1.6, l / m)), max(bare, 1.0 - smoothstep(0.13, 0.20, distance(wn, neck_at))));   // (and a little under it: the jaw's shade)
	}
	float near_hand = 1.0;
	if (hand_a.x < 1e5) { vec3 w = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz; near_hand = 1.0 - smoothstep(0.10, 0.16, min(distance(w, hand_a), distance(w, hand_b))); }
	if (rim > 0.0) { vec3 t = textureLod(tex, UV, lod).rgb; 
		// her clothes: where they are lit as the room behind is, the sleeve's and the side's outline falls off, as a drawn one would (1時: an arm by her side was gone in the cupboard; the drive: a blue jersey in the blue)
		vec3 cl = textureLod(scr, SCREEN_UV, 0.0).rgb; cl *= 1.0 - cloth_edge * smoothstep(0.30, 0.75, l / m) * smoothstep(0.42, 0.86, 1.0 - clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0));
		ALBEDO = mix(cl, mix(c, ALBEDO, near_hand), smoothstep(0.10, 0.22, (t.r - t.b) / max(t.r + t.b, 0.01)) * smoothstep(0.08, 0.20, y(t))); }   // the skin only: her sleeves are as they were but for that edge
}"""
static var SH: Shader
# 見直し2回目（別の担当「手が服や床の色に溶けて、手首から先がない」：監督の夏希、2時の桐生、去年の陽太）: everyone's hands,
# every scene: the sides of a hand and of each finger fall off, so a hand has an edge against jeans or a floor of its own tone.
class Hands extends Node:
	var sk: Skeleton3D; var mats := []; var at := []
	func _ready():   # (attachments, not the bones' poses: those are read before reach.gd and the others have moved the arm)
		for n in ["hand_l", "lowerarm_l", "hand_r", "lowerarm_r", "neck_01"]:
			var ba := BoneAttachment3D.new(); ba.bone_name = n; sk.add_child(ba); at.append(ba)
	func _process(_dt):
		if not is_instance_valid(sk) or not sk.is_visible_in_tree(): return
		for m: ShaderMaterial in mats: m.set_shader_parameter("neck_at", (at[4] as Node3D).global_position)
		for i in 2:
			var h: Vector3 = at[i * 2].global_position; var p: Vector3 = h + (h - at[i * 2 + 1].global_position).normalized() * 0.07
			for m: ShaderMaterial in mats: m.set_shader_parameter("hand_a" if i == 0 else "hand_b", p)
# 2026-12-29（ユーザー、版381「夏希の顔が明るくなりすぎて白く見える」「全員の顔が明るくなりすぎて白く見える。全体直す」）: by day, in the car and in the
# house, the light on a face is well over what is about it, and even pressed it went to bare paper. By day it is held under the
# middle of the sheet (main.gd sets this before the people are made; the nights stay as they were)
static var day := false
# 2026-12-31（ユーザー「これ真琴の顔が白いままだね」）: and at night too (that fix was for the day only): by a phone or a torch the face and the bare arms went to
# paper (零時の大河と真琴、4時の真琴). Not in the tape and not at dawn in 序章, whose faces are lit for those pictures (main.gd)
static var night := false
static func put_skin(d: BaseMaterial3D, inst: Node):
	if "--noskin" in OS.get_cmdline_user_args() or d == null or d.next_pass != null: return
	put_on(d)
	if d.next_pass is ShaderMaterial:
		for q in [["near_k", 0.01], ["far_k", 0.01], ["rim", 1.0], ["rim_lo", 0.02], ["rim_hi", 0.16], ["rim_a", 0.10], ["rim_b", 0.52], ["far_edge", 1.0], ["lift", 0.7], ["boost", 1.8], ["knee", 0.7 if day else (1.3 if night else 2.0)], ["top", 1.3 if day else (2.3 if night else 4.0)], ["neck_k", 0.8 if night else 1.2], ["cloth_edge", 0.0 if "--cloth0" in OS.get_cmdline_user_args() else 0.7]]: d.next_pass.set_shader_parameter(q[0], q[1])
		var h: Hands = inst.get_node_or_null("skin_hands")
		if h == null:
			h = Hands.new(); h.name = "skin_hands"; h.sk = inst.find_children("*", "Skeleton3D", true, false)[0]
			if h.sk.find_bone("hand_l") < 0 or h.sk.find_bone("lowerarm_l") < 0: h.free(); return
			inst.add_child(h)
		h.mats.append(d.next_pass)
		if String(inst.name) == "taiga": d.next_pass.set_shader_parameter("bare", 1.0)
static func put_hands(root: Node):   # who carries the candle
	for mi: MeshInstance3D in root.find_children("*_body", "MeshInstance3D", true, false):
		for i in mi.get_surface_override_material_count():
			var d := mi.get_surface_override_material(i) as BaseMaterial3D
			put_on(d)
			if d and d.next_pass is ShaderMaterial:
				for q in [["near_k", 0.01], ["far_k", 0.01], ["knee", 0.9], ["top", 1.8], ["rim", 1.0], ["rim_lo", 0.35], ["rim_hi", 1.0], ["rim_a", 0.22], ["rim_b", 0.70], ["far_edge", 0.0], ["boost", 0.0]]: d.next_pass.set_shader_parameter(q[0], q[1])
static func put_on(d: BaseMaterial3D):
	if "--ink0" in OS.get_cmdline_user_args() or d == null or d.albedo_texture == null or d.next_pass != null: return
	if SH == null: SH = Shader.new(); SH.code = CODE
	var m := ShaderMaterial.new(); m.shader = SH; m.set_shader_parameter("tex", d.albedo_texture); m.set_shader_parameter("lift", 0.7)
	if day: m.set_shader_parameter("knee", 0.48); m.set_shader_parameter("top", 0.90)
	elif night: m.set_shader_parameter("knee", 0.85); m.set_shader_parameter("top", 1.6)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--fk="): var q := a.substr(5).split(","); m.set_shader_parameter("knee", float(q[0])); m.set_shader_parameter("top", float(q[1])); m.set_shader_parameter("far_k", float(q[2]))
	d.next_pass = m
