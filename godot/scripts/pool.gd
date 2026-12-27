## 夏希の頭の下の血だまり（2026-12-27、採点 3「血だまりが縁の硬い板に見え、序章とも形と濃さが違う」）。第5章・第6章・序章で同じ物を敷く。
## 前は、第5章と第6章が20角の円い板、序章が液の形だった。形は序章の物（縁が波打ち、板目に沿って流れ、真ん中が少し高い）。
## 縁は1cmで床へ消える（切り口が見えると、床に置いた黒い板になる）。grown: 3時半の半時間後は 0.8、朝の五時は 1.0
extends RefCounted
static func lay(main: Node, h: Vector3, grown := 1.0, glow := 0.45, body := Vector3.ZERO) -> StandardMaterial3D:
	# 2026-12-27: 青い床では橙、橙の床では青に刷られて、同じ血が章ごとに別の物に見えた。どちらの床でも、床より暗い濡れた色にそろえる
	# 試作297（赤字 #2「血溜まりが影に見える」）・試作303「血が白色に」: a red deep enough not to print as paper, lit enough by itself not to print as a shadow
	var mat := StandardMaterial3D.new(); mat.albedo_color = Color(0.30, 0.02, 0.012); mat.roughness = 0.10; mat.metallic_specular = 0.5
	mat.emission_enabled = true; mat.emission = Color(0.46, 0.035, 0.008) * glow
	# nothing given back: wet, the half by her head took the hall's pale light and printed lighter than the rest
	if not "--poolwet" in OS.get_cmdline_user_args(): mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mat.albedo_color = Color(0.46, 0.035, 0.008) * glow; mat.albedo_color.a = 1.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED; mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mat.vertex_color_use_as_albedo = true
	h.y = 0.0
	_cord_under(main, h, 0.30 * grown)
	_blob(main, h, 0.24 * grown, 0.17 * grown, 5, mat, 0.0045)
	# 2026-12-27（ユーザー、序章の画に印「ここにも血溜まりがないとおかしい」）: her head is a hand's breadth off the boards, so from her head's end bare
	# boards showed between it and the pool. It ran back under her throat and her shoulders too (body: the way from her head to her body)
	if body != Vector3.ZERO:
		var bd := Vector3(body.x, 0.0, body.z).normalized()
		_blob(main, h + bd * 0.17 * grown, 0.20 * grown, 0.17 * grown, 31, mat, 0.004); _blob(main, h + bd * 0.30 * grown, 0.17 * grown, 0.13 * grown, 47, mat, 0.0035)
	_blob(main, h + Vector3(0.30, 0.0, 0.06) * grown, 0.07 * grown, 0.035 * grown, 11, mat, 0.003)     # a run along the grain
	_blob(main, h + Vector3(-0.21, 0.0, 0.17) * grown, 0.035 * grown, 0.028 * grown, 23, mat, 0.0025)  # a drop apart
	return mat

# 殴られて倒れた直後（第4章、採点 90点2回目「殴った直後の床に血が無い」）：頭の下から滲み出す。返した物を spread(k) で広げる（k 0..1）
static func fresh(main: Node, h: Vector3, body: Vector3) -> Array:
	var mat := StandardMaterial3D.new(); mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.46, 0.035, 0.008) * 0.28; mat.albedo_color.a = 1.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED; mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mat.vertex_color_use_as_albedo = true
	h.y = 0.0; _cord_under(main, h, 0.30)
	var bd := Vector3(body.x, 0.0, body.z).normalized(); var side := Vector3.UP.cross(bd)
	var out := [_blob(main, h, 0.24, 0.18, 5, mat, 0.0045), _blob(main, h + bd * 0.15, 0.18, 0.15, 31, mat, 0.004), _blob(main, h - bd * 0.12 + side * 0.10, 0.13, 0.045, 11, mat, 0.003)]
	spread(out, 0.0)
	return out

static func spread(blobs: Array, k: float):
	for i in blobs.size():
		var e := smoothstep(0.12 * i, 1.0, k)
		(blobs[i] as Node3D).visible = e > 0.0
		(blobs[i] as Node3D).scale = Vector3(maxf(e, 0.01), 1.0, maxf(e, 0.01))

static func _blob(main: Node, c: Vector3, rx: float, rz: float, seed: int, mat: Material, hmax: float) -> MeshInstance3D:
	var rng := RandomNumberGenerator.new(); rng.seed = seed
	var NA := 64; var NR := 8
	var ph := [rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU]
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ir in NR + 1:
		var t := pow(float(ir) / NR, 0.6)   # 0 middle .. 1 rim; more rings near the rim
		for ia in NA:
			var a := TAU * ia / NA
			var r := (1.0 + 0.16 * sin(3.0 * a + ph[0]) + 0.09 * sin(5.0 * a + ph[1]) + 0.05 * sin(9.0 * a + ph[2])) * t
			var p := Vector3(cos(a) * rx * r, hmax * sqrt(maxf(0.0, 1.0 - pow(t, 6.0))), sin(a) * rz * r)
			var out := Vector3(p.x, 0.0, p.z).normalized() if t > 0.0 else Vector3.ZERO
			st.set_color(Color(1, 1, 1, 1.0 - smoothstep(0.90, 1.0, t)))
			st.set_normal((Vector3.UP + out * minf(6.0 * pow(t, 5.0) * hmax / maxf(rx * 0.15, 0.01), 0.35)).normalized())   # (steeper, the rim caught the dawn as a bright line across the boards)
			st.add_vertex(p)
	for ir in NR:
		for ia in NA:
			var a0 := ir * NA + ia; var a1 := ir * NA + (ia + 1) % NA; var b0 := a0 + NA; var b1 := a1 + NA
			for i in [a0, a1, b0, a1, b1, b0]: st.add_index(i)
	var mi := MeshInstance3D.new(); mi.name = "blood_pool"; mi.mesh = st.commit(); mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	main.add_child(mi); mi.global_position = Vector3(c.x, 0.002, c.z); mi.rotation.y = rng.randf_range(0.0, PI)
	return mi

# 発電機のコードが、ちょうど頭と血だまりの下を通っていて、血に線が入って見えた（採点 3）。そこだけ、血の下に沈める
static func _cord_under(main: Node, h: Vector3, r: float):
	for mi: MeshInstance3D in main.find_children("gencord*", "MeshInstance3D", true, false):
		if not mi.mesh is ArrayMesh: continue
		var out := ArrayMesh.new(); var inv := mi.global_transform.affine_inverse(); var n := 0
		for si in mi.mesh.get_surface_count():
			var ar := mi.mesh.surface_get_arrays(si); var vs: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
			for i in vs.size():
				var w: Vector3 = mi.global_transform * vs[i]
				if absf(w.y) < 0.06 and Vector2(w.x - h.x, w.z - h.z).length() < r: vs[i] = inv * (w + Vector3(0, -0.05, 0)); n += 1
			ar[Mesh.ARRAY_VERTEX] = vs
			out.add_surface_from_arrays(mi.mesh.surface_get_primitive_type(si), ar); out.surface_set_material(si, mi.mesh.surface_get_material(si))
		if n > 0:
			var own := []
			for si in mi.get_surface_override_material_count(): own.append(mi.get_surface_override_material(si))
			mi.mesh = out
			for si in own.size(): if own[si]: mi.set_surface_override_material(si, own[si])
		print("POOL cord %d points of %s" % [n, mi.name])
