## 夏希の肩と腕を細く（2026-12-27、採点 1「夏希の肩と二の腕が太い」）。もらった体は二の腕の服がふくらんでいて、白い服に光が当たると肩幅の広い腕に見える。
## 服の点を、腕の骨の線へ寄せる。寄せる量は腕の骨が持つ重みに合わせるので、胴とのつなぎ目に段は出ない。手首と手は変えない。
## 体の形は1つの夜で同じなので、作った物は使い回す。--slimarm0: 入れる前（点検用）
extends RefCounted
const UPPER := 0.60      # what is left of the distance to the bone, at the upper arm
const FORE := 0.70       # and at the elbow; at the wrist nothing is taken
const SHOULDER := 0.022  # m: the shoulder's own point comes in and down by this
static var made := {}
static var orig := {}     # the slimmed mesh -> the one it was made from (natarm.gd)

static func put_on(inst: Node):
	if "--slimarm0" in OS.get_cmdline_user_args(): return
	for sk: Skeleton3D in inst.find_children("*", "Skeleton3D", true, false):
		for mi: MeshInstance3D in sk.find_children("*body*", "MeshInstance3D", true, false):
			if mi.skin == null or not mi.mesh is ArrayMesh or mi.mesh.get_blend_shape_count() > 0: continue
			var id := mi.mesh.get_rid().get_id()
			if made.has(id): mi.mesh = made[id]; continue
			var m := _slim(sk, mi)
			if m == null: continue
			orig[m.get_rid().get_id()] = mi.mesh; made[id] = m; made[m.get_rid().get_id()] = m; mi.mesh = m

static func _slim(sk: Skeleton3D, mi: MeshInstance3D) -> ArrayMesh:
	var seg := {}
	for s in ["l", "r"]:
		var a := sk.find_bone("upperarm_" + s); var b := sk.find_bone("lowerarm_" + s); var c := sk.find_bone("hand_" + s)
		if a < 0 or b < 0 or c < 0: return null
		seg[s] = [sk.get_bone_global_rest(a).origin, sk.get_bone_global_rest(b).origin, sk.get_bone_global_rest(c).origin]
	var sn := mi.skin; var side := []; var to_rest := []
	for q in sn.get_bind_count():
		var bi := sn.get_bind_bone(q)
		if bi < 0: bi = sk.find_bone(sn.get_bind_name(q))
		var nm := sk.get_bone_name(bi) if bi >= 0 else ""
		side.append(("l" if nm.ends_with("_l") else "r") if nm.begins_with("upperarm") or nm.begins_with("lowerarm") else "")
		to_rest.append(sk.get_bone_global_rest(bi) * sn.get_bind_pose(q) if bi >= 0 else Transform3D())
	var out := ArrayMesh.new(); var n := 0
	for si in mi.mesh.get_surface_count():
		var ar := mi.mesh.surface_get_arrays(si); var vs: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]; var bs = ar[Mesh.ARRAY_BONES]; var ws = ar[Mesh.ARRAY_WEIGHTS]
		if bs != null and not vs.is_empty():
			var per: int = bs.size() / vs.size()
			for v in vs.size():
				var w := {"l": 0.0, "r": 0.0}; var top := 0.0; var tk := 0
				for q in per:
					var x: float = ws[v * per + q]; var bk: int = bs[v * per + q]
					if side[bk] != "": w[side[bk]] += x
					if x > top: top = x; tk = bk
				var s := "l" if w.l > w.r else "r"
				if w[s] < 0.02: continue
				var g: Vector3 = (to_rest[tk] as Transform3D) * vs[v]; var A: Vector3 = seg[s][0]; var B: Vector3 = seg[s][1]; var C: Vector3 = seg[s][2]
				var t1 := clampf((g - A).dot(B - A) / (B - A).length_squared(), 0.0, 1.0); var t2 := clampf((g - B).dot(C - B) / (C - B).length_squared(), 0.0, 1.0)
				var p1 := A.lerp(B, t1); var p2 := B.lerp(C, t2); var near_up := g.distance_to(p1) <= g.distance_to(p2)
				var p := p1 if near_up else p2
				var k := lerpf(UPPER, FORE, t1) if near_up else lerpf(FORE, 1.0, smoothstep(0.35, 0.95, t2))
				var to := p + (g - p) * k + Vector3(-signf(A.x) * SHOULDER, -SHOULDER * 0.6, 0) * (1.0 - t1) * (1.0 if near_up else 0.0)
				vs[v] = (to_rest[tk] as Transform3D).affine_inverse() * g.lerp(to, smoothstep(0.0, 1.0, w[s])); n += 1
			ar[Mesh.ARRAY_VERTEX] = vs
		out.add_surface_from_arrays(mi.mesh.surface_get_primitive_type(si), ar, [], {}, mi.mesh.surface_get_format(si) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		out.surface_set_material(si, mi.mesh.surface_get_material(si)); out.surface_set_name(si, mi.mesh.surface_get_name(si))
	print("SLIMARM %s %d points" % [mi.name, n])
	return out
