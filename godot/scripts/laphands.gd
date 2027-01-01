## Mio's two hands in the interviews (interview.gd): the hands she has in the night (props/mio_arm_*.glb: every finger its own), in place of the
## baked ones. 2026-12-29（ユーザー、版381 #34「証言のシーン、澪の手がずっと変」）: those were lumps with the fingers grown together, and they hung over the edge of her
## knees, touching nothing. Now they lie one over the other on her lap, on the wool itself; when she says what is not so, the
## upper one closes on the lower and both take hold of the skirt.
extends Node3D
const SH := """shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
uniform sampler2D tex : source_color, filter_linear_mipmap; uniform float k = 0.75; uniform float cuff = 0.02; uniform float hem = 0.0; uniform float hemup = 0.6; uniform vec3 wool = vec3(0.1); uniform mat4 to_hand = mat4(1.0); uniform vec3 cutn = vec3(0.0, 0.0, 1.0);
varying float lz;
void vertex() { lz = dot((to_hand * vec4(VERTEX, 1.0)).xyz, cutn); }
void fragment() { if (lz > cuff) discard; ALBEDO = lz > hem || !FRONT_FACING ? wool * (FRONT_FACING ? 0.85 + 0.15 * sin(UV.x * 900.0) : 0.6) : texture(tex, UV).rgb * k; if (lz > hem || !FRONT_FACING) NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, hemup)); ROUGHNESS = 0.75; SPECULAR = 0.2; }   // (the last of the wrist is the sleeve's hem: her forearm comes down steeper than the hand lies, and the sleeve's round end does not cover the slant)
"""
var h := {}                    # side -> {root, sk, ax: [[bone, rest, axis, share, thumb]]}
var wrist := {}                # side -> the wrist's place (world), for the arm's reach
var skirt := PackedVector3Array()
var up_h := 0.0

static func _arg(k: String, d: float) -> float:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--" + k + "="): return float(a.get_slice("=", 1))
	return d

func make(old: MeshInstance3D, k: float) -> bool:
	for sd in ["l", "r"]:
		var path := "res://props/mio_arm_%s.glb" % sd
		if not ResourceLoader.exists(path): return false
		var root := Node3D.new(); add_child(root)
		var inst: Node3D = (load(path) as PackedScene).instantiate(); root.add_child(inst)
		var sk: Skeleton3D = inst.find_children("*", "Skeleton3D", true, false)[0]
		var to_h := Transform3D(); var nd: Node3D = sk
		while nd != root: to_h = nd.transform * to_h; nd = nd.get_parent()
		var ax := []
		# the hand was modelled with its fingers spread; at rest they lie side by side (spread and bent, they read as a rake)
		var dirs := {}
		for f in ["index", "middle", "ring", "pinky"]:
			var b1 := sk.find_bone("%s_01_%s" % [f, sd])
			if b1 >= 0: dirs[f] = (to_h * sk.get_bone_global_rest(b1)).basis.orthonormalized().y
		for f in ["index", "middle", "ring", "pinky", "thumb"]:
			var qj := Quaternion()
			if f != "thumb" and f != "middle" and dirs.has(f) and dirs.has("middle"):
				var d0: Vector3 = dirs[f]; var m0: Vector3 = dirs.middle; var yaw := Vector2(-d0.z, d0.x).angle_to(Vector2(-m0.z, m0.x))
				qj = Quaternion(Vector3.UP, -yaw * _arg("lapjoin", 0.45))
				print("LAPHANDS join %s %s %.1f deg" % [sd, f, rad_to_deg(yaw)])
			if f == "thumb":
				# 2027-01-01（ユーザー「もう少し外旋させて」）: the thumb pointed down under the palm and was seen from nowhere in front: a hand turned over as far as
				# it goes. At rest on a thigh it lies beside the hand, on the inner side, a little lower
				var tb := sk.find_bone("thumb_01_" + sd); var te := sk.find_bone("thumb_03_" + sd)
				if tb >= 0 and te >= 0:
					var d0: Vector3 = ((to_h * sk.get_bone_global_rest(te)).origin - (to_h * sk.get_bone_global_rest(tb)).origin).normalized()
					var d1 := Vector3((1.0 if sd == "l" else -1.0) * _arg("lapthx", 0.5), _arg("lapthy", -0.2), -0.84).normalized()
					qj = Quaternion().slerp(Quaternion(d0, d1), _arg("lapth", 1.0))
			for j in 3:
				var bi := sk.find_bone("%s_0%d_%s" % [f, j + 1, sd])
				if bi < 0: continue
				var g0: Basis = (to_h * sk.get_bone_global_rest(bi)).basis.orthonormalized(); var gb := Basis(qj) * g0
				var rq := sk.get_bone_rest(bi).basis.get_rotation_quaternion()
				if j == 0: rq = rq * (g0.inverse() * Basis(qj) * g0).get_rotation_quaternion()
				var a: Vector3 = gb.y.cross(Vector3.DOWN).normalized()
				if f == "thumb":
					var o: Vector3 = (to_h * sk.get_bone_global_rest(bi)).origin
					a = gb.y.cross((Vector3(0.0, -0.035, -0.075) - o).normalized()).normalized()
				ax.append([bi, rq, (gb.inverse() * a).normalized(), [0.75, 1.0, 0.7][j] * {"index": 0.8, "middle": 0.95, "ring": 1.05, "pinky": 1.1, "thumb": 0.45}[f], f == "thumb"])
		var sm := ShaderMaterial.new(); var sh := Shader.new(); sh.code = SH; sm.shader = sh
		for mi: MeshInstance3D in inst.find_children("*", "MeshInstance3D", true, false):
			var src := mi.mesh.surface_get_material(0) as BaseMaterial3D
			if src: sm.set_shader_parameter("tex", src.albedo_texture)
			var rel := Transform3D(); var nm: Node3D = mi
			while nm != root: rel = nm.transform * rel; nm = nm.get_parent()
			sm.set_shader_parameter("to_hand", Projection(rel))
			mi.material_override = sm; mi.layers = old.layers; mi.cast_shadow = old.cast_shadow; mi.extra_cull_margin = 0.5
			mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		sm.set_shader_parameter("k", _arg("lapk", k)); sm.set_shader_parameter("cuff", _arg("lapcuff", 0.009)); sm.set_shader_parameter("hemup", _arg("laphemup", 0.8)); sm.set_shader_parameter("hem", _arg("laphem", -0.003)); sm.set_shader_parameter("wool", Vector3.ONE * _arg("lapwool", 0.06))
		h[sd] = {"root": root, "sk": sk, "ax": ax, "mat": sm}
	return true

# the wool under a point: the highest of the skirt round it
func _under(p: Vector3, r := 0.018) -> float:
	var y := -INF
	for v in skirt: if absf(v.x - p.x) < r and absf(v.z - p.z) < r: y = maxf(y, v.y)
	return y

# the skirt as it lies on her now (its skin worked out here: the engine's own baking gives nothing for a skin bound by names)
func _skirt_now(mi: MeshInstance3D):
	var sk := mi.get_node_or_null(mi.skeleton) as Skeleton3D
	var ms := []
	if sk and mi.skin:
		for i in mi.skin.get_bind_count():
			var b := mi.skin.get_bind_bone(i)
			if b < 0: b = sk.find_bone(mi.skin.get_bind_name(i))
			ms.append(sk.global_transform * sk.get_bone_global_pose(maxi(b, 0)) * mi.skin.get_bind_pose(i))
	for si in mi.mesh.get_surface_count():
		var arr := mi.mesh.surface_get_arrays(si)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		if ms.is_empty() or arr[Mesh.ARRAY_BONES] == null:
			for q in v: skirt.append(mi.global_transform * q)
			continue
		var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]; var wt: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]; var n := bo.size() / v.size()
		for i in v.size():
			var o := Vector3.ZERO; var ws := 0.0
			for j in n:
				var w: float = wt[i * n + j]
				if w > 0.0: o += ((ms[bo[i * n + j]] as Transform3D) * v[i]) * w; ws += w
			if ws > 0.0: skirt.append(o / ws)

# 2026-12-29（ユーザー「証言シーン、澪の手首が内旋してる」）: each hand had a way of its own, laid inward across the end of a forearm that came straight
# down: the wrist was broken inward by 60 degrees. The elbows stand a little out from her sides now, the forearms come in from there, and each hand
# goes on the way its own forearm goes
# 2027-01-01（ユーザー「よくなった／まだ手首が内旋してる」）: her forearms slope down by 40 degrees, and a hand laid flat at the forearm's own angle in plan is seen
# broken inward by 10 to 15 from in front. It is laid about 9 degrees in of ahead (the forearm 41), the back of it a little outward: seen from the front it goes straight on
var hand_way := {}             # side -> [the way the fingers go, the back of the hand] (world)
var arm := {}                  # side -> [shoulder, upper arm's length, forearm's length] (world)
var pole := {}                 # side -> the elbow's way out (interview.gd gives it to her arms)
func _elbow(sd: String, w: Vector3) -> Vector3:
	var a: Array = arm[sd]; var sp: Vector3 = a[0]; var l1: float = a[1]; var l2: float = a[2]
	var n := w - sp; var d := minf(n.length(), l1 + l2 - 0.005); n = n.normalized()
	var k := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d); var pl: Vector3 = pole[sd]
	return sp + n * k + (pl - n * pl.dot(n)).normalized() * sqrt(maxf(l1 * l1 - k * k, 0.0))

# c: the middle of the lap (between the two wrists as the forms had them); fwd, right: hers
func lay(c: Vector3, fwd: Vector3, right: Vector3, skirt_mesh: MeshInstance3D, elbow := {}):
	if skirt_mesh: _skirt_now(skirt_mesh)
	# 2026-12-29（ユーザーの写真 docs/参考写真/手_7）: each palm flat on its own thigh, the wrist low; the under (right) hand runs mostly forward, over
	# the lap's edge, the upper (left) one lies across its knuckles, so that the under one's fingers come out past it
	# 2027-01-01（ユーザー「斜めと正面からの腕、人体の構造上変」）: the hands lay so far out toward her knees that her arms were all but straight, two tubes with no
	# elbow. Nearer to her (back), a hand apart (out): the forearms come in from the sides and the elbows show (her arms themselves: tripo/interview/arm_length.py)
	# 2027-01-01（ユーザー「ひじが内旋してる」）: to lay one hand on the other so near to her, her elbows stood out and her forearms ran straight across
	# her (80 to 86 degrees inward of ahead): her upper arms were rolled inward. Now as one sits in seiza: the upper arms hang at her sides (5 to 8
	# degrees out), the forearms go forward and a little in (under 40), each hand on its own thigh. interview.gd --armdbg prints the angles
	var back := _arg("lapback", 0.03); var out := _arg("lapout", 0.1)
	var spec := {"r": [right * out - fwd * back, (-right * _arg("laprx", 0.62) + fwd * 0.80).normalized(), 0.0], "l": [-right * _arg("laplo", 0.095) - fwd * (back - _arg("laplb", -0.005)), (right * _arg("laplx", 0.90) + fwd * 0.45).normalized(), _arg("laplh", 0.0)]}
	for sd in spec:
		var p: Vector3 = c + spec[sd][0]; var f: Vector3 = spec[sd][1]
		var sg := 1.0 if sd == "r" else -1.0
		pole[sd] = (right * sg * _arg("lapelb", 0.6) + Vector3.DOWN * 0.6 + fwd * _arg("lapelf", -0.7)).normalized()
		if arm.has(sd):
			var w0 := p + Vector3.UP * 0.02
			var el := _elbow(sd, w0); var g := w0 - el; g.y = 0.0
			elbow[sd] = el
			print("LAPELB %s elbow %s shoulder %s wrist %s" % [sd, el, arm[sd][0], w0])
			f = Basis(Vector3.UP, deg_to_rad(_arg("lapyaw" + sd, -27.0)) * sg) * g.normalized()   # (+: a little further in than the forearm)
		var tip := p + f * 0.13
		var y0 := _under(p); var y1 := _under(tip)
		if y0 == -INF: y0 = c.y - 0.03
		if y1 == -INF: y1 = y0
		p.y = y0 + _arg("lapup", 0.0) + float(spec[sd][2]) * 0.6
		f.y = clampf((y1 + _arg("lapup", 0.0) * 0.75 + float(spec[sd][2]) - p.y) / 0.13, -0.6, 0.6); f = f.normalized()
		var fa := f
		if elbow.has(sd):   # and bends at the wrist no more than a resting hand does: the wrist is up as far as that takes, the fingers on the wool
			fa = (p + Vector3.UP * 0.02 - (elbow[sd] as Vector3)).normalized()
			f = (f * (1.0 - _arg("lapbend", 0.0)) + fa * _arg("lapbend", 0.0)).normalized()
			p.y = maxf(p.y, _under(p + f * 0.14) + _arg("lapup", 0.0) + float(spec[sd][2]) - f.y * 0.14)
		wrist[sd] = p + fa * _arg("lapover", 0.042)   # (her own sleeve comes on over the hand's cuff)
		var bb := (Vector3.UP - f * f.y).normalized()
		bb = bb.rotated(f, deg_to_rad(_arg("laproll", 18.0)) * sg)   # (+: the thumb's side up, the back of the hand a little outward)
		p += Vector3.UP * 0.04 * sin(deg_to_rad(absf(_arg("laproll", 18.0)))) * 0.6
		hand_way[sd] = [f, bb]
		(h[sd].root as Node3D).global_transform = Transform3D(Basis(bb.cross(-f), bb, -f), p)
		if arm.has(sd):
			var fw: Vector3 = p - _elbow(sd, wrist[sd])
			print("LAPHANDS %s inward: forearm %.0f, hand %.0f deg; down: forearm %.0f, hand %.0f; elbow out %.3f" % [sd, rad_to_deg(atan2(-fw.dot(right) * sg, fw.dot(fwd))), rad_to_deg(atan2(-f.dot(right) * sg, f.dot(fwd))), rad_to_deg(asin(-fw.normalized().y)), rad_to_deg(asin(-f.y)), (_elbow(sd, wrist[sd]) - c).dot(right) * sg])
		# the hand ends across the sleeve's own line, not across its own: cut square to the hand, its open end stood out behind the cuff
		var cn := (Vector3(0, 0, 1) * (1.0 - _arg("lapcut", 0.8)) + Basis(bb.cross(-f), bb, -f).inverse() * (-fa) * _arg("lapcut", 0.8)).normalized()
		(h[sd].mat as ShaderMaterial).set_shader_parameter("cutn", cn)
	var bx := AABB(skirt[0], Vector3.ZERO) if not skirt.is_empty() else AABB()
	for v in skirt: bx = bx.expand(v)
	print("LAPHANDS c %s wrists %s skirt %d %s" % [c, wrist, skirt.size(), bx])
	close(0.0)

func close(k: float):          # 0 lying, 1 holding
	for sd in h:
		var a := lerpf(_arg("lapcurl", 0.28), _arg("lapfist", 1.0 if sd == "r" else 0.9), k)
		for x in h[sd].ax: (h[sd].sk as Skeleton3D).set_bone_pose_rotation(x[0], (x[1] as Quaternion) * Quaternion(x[2], a * float(x[3])))
