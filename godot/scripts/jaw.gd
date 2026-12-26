## 2026-12-26（別の担当の見直し「桐生の顔が割れて読めない」、顔の縦横の比）: the chin of the generated heads is weighted to the neck and
## the chest (kiryu: neck 0.63, chest 0.37), so a head bent over what is in the hands left its chin behind: the face was drawn out by
## up to 30 % (去年の桐生). Everything above the jaw's line goes with the skull; under it the old weights come back over 3 cm.
## Once a mesh, as the people are loaded (main.gd _load_scene). --jaw0: as it was (check only)
extends RefCounted
static var DONE := {}
static func put_on(inst: Node):
	if "--jaw0" in OS.get_cmdline_user_args(): return
	for mi: MeshInstance3D in inst.find_children("*_head", "MeshInstance3D", true, false):
		if mi.skin == null or not (mi.mesh is ArrayMesh): continue
		if not DONE.has(mi.mesh): DONE[mi.mesh] = _mend(mi)
		if DONE[mi.mesh] == null: continue
		var own := []
		for i in mi.get_surface_override_material_count(): own.append(mi.get_surface_override_material(i))
		mi.mesh = DONE[mi.mesh]
		for i in own.size(): mi.set_surface_override_material(i, own[i])

static func _mend(mi: MeshInstance3D):
	var sk := mi.get_node_or_null(mi.skeleton) as Skeleton3D; var s := mi.skin; var hb := -1; var nb := -1
	for i in s.get_bind_count():
		var n := String(s.get_bind_name(i))
		if n == "" and sk and s.get_bind_bone(i) >= 0: n = sk.get_bone_name(s.get_bind_bone(i))
		if n == "head": hb = i
		elif n == "neck_01": nb = i
	if hb < 0 or nb < 0: return null
	var h := s.get_bind_pose(hb).affine_inverse().origin; var f := h - s.get_bind_pose(nb).affine_inverse().origin; f.y = 0.0; f = f.normalized(); var side := Vector3.UP.cross(f)
	var am := mi.mesh as ArrayMesh; var q := []; var xs := []
	for k in am.get_surface_count():
		for v: Vector3 in am.surface_get_arrays(k)[Mesh.ARRAY_VERTEX]:
			var p := v - h; q.append(Vector3(p.dot(side), p.y, p.dot(f)))
			if absf(p.y + 0.02) < 0.01: xs.append(p.dot(side))
	if xs.is_empty(): return null
	xs.sort(); var x0: float = xs[xs.size() / 2]
	var fr := {}   # the face's front edge down its middle, by 4 mm
	for p: Vector3 in q:
		if absf(p.x - x0) < 0.01 and p.y < 0.0 and p.y > -0.13: var c := int(floor(p.y / 0.004)); fr[c] = maxf(fr.get(c, -9.0), p.z)
	var y := -5
	while y > -28 and fr.get(y - 1, -9.0) > fr.get(y, -9.0) - 0.014: y -= 1
	var chin := Vector2(float(fr.get(y, 0.08)), y * 0.004); var ang := Vector2(chin.x - 0.080, chin.y * 0.45)   # (forward, up): under the chin, and the jaw's corner under the ear
	var out := ArrayMesh.new(); var moved := 0; out.blend_shape_mode = am.blend_shape_mode
	for b in am.get_blend_shape_count(): out.add_blend_shape(am.get_blend_shape_name(b))
	for k in am.get_surface_count():
		var ar := am.surface_get_arrays(k); var vs: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]; var bo: PackedInt32Array = ar[Mesh.ARRAY_BONES]; var we: PackedFloat32Array = ar[Mesh.ARRAY_WEIGHTS]; var per := we.size() / maxi(1, vs.size())
		for i in vs.size():
			var p := vs[i] - h; var fz := p.dot(f)
			var u := clampf((fz - ang.x) / maxf(chin.x - ang.x, 0.01), 0.0, 1.2); var ly := lerpf(ang.y, chin.y, u) - 0.010
			var a := smoothstep(-0.030, 0.0, p.y - ly) * smoothstep(ang.x - 0.040, ang.x, fz)
			if a <= 0.001: continue
			var at := -1; var lo := 0
			for j in per:
				if bo[i * per + j] == hb and we[i * per + j] > 0.0: at = j
				if we[i * per + j] < we[i * per + lo]: lo = j
			if at < 0: at = lo; bo[i * per + at] = hb; we[i * per + at] = 0.0
			var tot := 0.0
			for j in per: tot += we[i * per + j]
			for j in per: we[i * per + j] = we[i * per + j] / maxf(tot, 0.0001) * (1.0 - a) + (a if j == at else 0.0)
			moved += 1
		# where the skin's picture is cut (one point, two places in the picture): faceink.gd reads round each pixel and must not read over the cut
		var uv: PackedVector2Array = ar[Mesh.ARRAY_TEX_UV]; var co := PackedColorArray(); co.resize(vs.size()); co.fill(Color.WHITE); var first := {}
		for i in uv.size():
			var g := Vector3i((vs[i] * 20000.0).round())
			if not first.has(g): first[g] = [i]
			else: first[g].append(i)
		for g in first:
			var cut := false
			for i in first[g]: cut = cut or uv[i].distance_to(uv[first[g][0]]) > 0.004
			if cut:
				for i in first[g]: co[i] = Color(0, 1, 1)
		ar[Mesh.ARRAY_COLOR] = co
		ar[Mesh.ARRAY_BONES] = bo; ar[Mesh.ARRAY_WEIGHTS] = we
		var fl := am.surface_get_format(k) & (Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		out.add_surface_from_arrays(am.surface_get_primitive_type(k), ar, am.surface_get_blend_shape_arrays(k), {}, fl); out.surface_set_material(k, am.surface_get_material(k)); out.surface_set_name(k, am.surface_get_name(k))
	print("JAW %s chin %.3f %.3f, %d points with the skull" % [mi.name, chin.x, chin.y, moved])
	return out
