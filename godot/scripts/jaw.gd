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
	var t0 := Time.get_ticks_msec(); var sk := mi.get_node_or_null(mi.skeleton) as Skeleton3D; var s := mi.skin; var hb := -1; var nb := -1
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
	var out := ArrayMesh.new(); var moved := 0; var qi := 0; out.blend_shape_mode = am.blend_shape_mode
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
		ar[Mesh.ARRAY_COLOR] = _ink(mi.get_active_material(k), ar[Mesh.ARRAY_TEX_UV], q, qi, Vector2(x0, chin.x - 0.09), ar[Mesh.ARRAY_INDEX], chin, ang); qi += vs.size()
		ar[Mesh.ARRAY_BONES] = bo; ar[Mesh.ARRAY_WEIGHTS] = we
		var fl := am.surface_get_format(k) & (Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		out.add_surface_from_arrays(am.surface_get_primitive_type(k), ar, am.surface_get_blend_shape_arrays(k), {}, fl); out.surface_set_material(k, am.surface_get_material(k)); out.surface_set_name(k, am.surface_get_name(k))
	print("JAW %s chin %.3f %.3f, %d points with the skull, %d ms" % [mi.name, chin.x, chin.y, moved, Time.get_ticks_msec() - t0])
	return out

# For faceink.gd, at each point of the face: r, 1 on the face and 0 in the hair; g, the darkest there is within 3 mm (brow, lashes,
# nostrils, mouth), against b, the skin's own brightness. Read here and not in the shader: the skin's picture is cut into
# scraps with hair between them, and a shader that reads round a pixel reads the hair (a line down the jaw, 2026-12-26)
static func _lin(c: Color) -> float: c = c.srgb_to_linear(); return c.r * 0.80 + c.g * 0.16 + c.b * 0.04   # (faceink.gd ys)
static func _ink(mat: Material, uv: PackedVector2Array, q: Array, at: int, mid: Vector2, ind: PackedInt32Array, chin: Vector2, ang: Vector2) -> PackedColorArray:
	var co := PackedColorArray(); co.resize(uv.size()); co.fill(Color(0, 1, 1, 0))
	var tex: Texture2D = (mat as BaseMaterial3D).albedo_texture if mat is BaseMaterial3D else null
	var im: Image = tex.get_image() if tex else null
	if im == null or im.is_empty(): print("JAW no picture on the skin ", mat, " ", tex); return co
	if im.is_compressed(): im.decompress()
	var w := im.get_width(); var h := im.get_height()
	var ix := PackedInt32Array(); var lum := PackedFloat32Array(); var skin := []
	for i in uv.size():
		var p: Vector3 = q[at + i]
		if p.z < mid.y or p.y < -0.14 or p.y > 0.14: continue
		var l := _lin(im.get_pixel(clampi(int(fposmod(uv[i].x, 1.0) * w), 0, w - 1), clampi(int(fposmod(uv[i].y, 1.0) * h), 0, h - 1)))
		ix.append(i); lum.append(l)
		if absf(p.x - mid.x) < 0.05 and p.y < 0.03 and p.y > -0.06 and l > 0.12: skin.append(l)
	if skin.size() < 50: print("JAW no skin found: %d of %d" % [skin.size(), ix.size()]); return co
	skin.sort(); var b: float = skin[skin.size() / 2]
	var dark := {}; var sum := {}
	for n in ix.size():
		var p: Vector3 = q[at + ix[n]]; var r := lum[n] / b
		var big := Vector3i((p / 0.012).floor()); var m: Vector2 = sum.get(big, Vector2.ZERO); sum[big] = m + Vector2(minf(r, 1.0), 1.0)
		if r > 0.7: continue
		var c := Vector3i((p / 0.002).floor())
		for a in [Vector3i.ZERO, Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]: dark[c + a] = minf(dark.get(c + a, 1.0), r)
	for n in ix.size():
		var p: Vector3 = q[at + ix[n]]; var g := Vector3i((p / 0.012).floor()); var m := Vector2.ZERO
		for a in [Vector3i.ZERO, Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0)]: m += sum.get(g + a, Vector2.ZERO)
		co[ix[n]] = Color(smoothstep(0.30, 0.50, m.x / maxf(m.y, 1.0)), minf(lum[n] / b, dark.get(Vector3i((p / 0.002).floor()), 1.0)), b, 0.0)
	# the front of the face is a piece of its own whose picture is whole: within it the shader may read round a pixel (a), but not at its edge
	var on := 0
	for i in uv.size(): on += int(co[i].r > 0.5)
	if on > uv.size() * 0.6 and not ind.is_empty():
		var ed := {}
		for t in range(0, ind.size(), 3):
			for e in 3:
				var a := ind[t + e]; var c := ind[t + (e + 1) % 3]; var key := Vector2i(mini(a, c), maxi(a, c)); ed[key] = ed.get(key, 0) + 1
		for i in uv.size(): co[i].a = 1.0
		for n in ix.size(): co[ix[n]].g = minf(lum[n] / b, 1.0)
		for key in ed:
			if ed[key] == 1: co[key.x].a = 0.0; co[key.y].a = 0.0
	# 2026-12-28（真琴の首に黒いしみ）: under the chin there is nothing to draw, only strands and shade painted on the throat: they came out
	# as a hole. There the skin's own brightness is given as next to nothing, so no point of it counts as darker than the skin
	for n in ix.size():
		var p: Vector3 = q[at + ix[n]]   # (z forward, y up; the jaw's under edge as in fix() above)
		if p.y < lerpf(ang.y, chin.y, clampf((p.z - ang.x) / maxf(chin.x - ang.x, 0.01), 0.0, 1.2)) - 0.006: var c := co[ix[n]]; co[ix[n]] = Color(c.r, 1.0, 0.02, 0.0)
	return co
