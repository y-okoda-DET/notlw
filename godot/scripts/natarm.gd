## 夏希の腕を、人の腕の長さと太さにし、ひじで曲がるようにする（2026-12-31 のレビュー「腕が曲がった管やゴムのように見える」、ユーザー 2027-01-01「直す」）。
## もらった体は、腕の骨が袖の前の端を通っていた（ひじで約5cm ずれ）。端を軸に曲がるので、折れずにしなる管に見える。骨も短く（上腕 21.6cm・前腕 20.0cm、
## この身長なら 27・23cm 前後）、slimarm.gd で細くした分だけ余計に管だった。
## 1. 肩・ひじ・手首の骨を、袖の真ん中に置き直す  2. 長さ  3. 太さを腕の形に（二の腕、ひじ、前腕のふくらみ、手首）  4. 曲がる所をひじの前後 3cm に絞り、ひじの先を出す
## 使うのは第4章と第11章のテープ（fps.gd _stage）だけ。--natarm0：入れる前（点検用）
extends RefCounted
const UPPER := 0.270
const FORE := 0.230
# the sleeve's radius along the arm: [how far along (0 the shoulder, 1 the elbow, 2 the wrist), metres]
const R := [[0.0, 0.050], [0.35, 0.046], [0.7, 0.041], [0.93, 0.038], [1.0, 0.038], [1.25, 0.040], [1.6, 0.034], [1.88, 0.029], [2.0, 0.027], [2.4, 0.027]]
const BEND := 0.030      # half the length over which the elbow bends
const BUMP := 0.009      # the elbow's point
static var made := {}    # the body as it came -> [the mesh, the skin, {bone: its rest}]

static func _prof(q: float) -> float:
	for i in range(1, R.size()):
		if q <= R[i][0]: return lerpf(R[i - 1][1], R[i][1], smoothstep(R[i - 1][0], R[i][0], maxf(q, R[i - 1][0])))
	return R[R.size() - 1][1]

static func put_on(inst: Node, ap: AnimationPlayer):
	if "--natarm0" in OS.get_cmdline_user_args(): return
	var sk := inst.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var mi: MeshInstance3D = null
	for m in sk.find_children("*body*", "MeshInstance3D", true, false): if (m as MeshInstance3D).skin: mi = m
	if mi == null or sk.has_meta("natarm"): return
	var src: ArrayMesh = load("res://scripts/slimarm.gd").orig.get(mi.mesh.get_rid().get_id(), mi.mesh)
	var id := src.get_rid().get_id()
	if not made.has(id): made[id] = _make(sk, mi, src)
	var r: Array = made[id]
	if r.is_empty(): return
	for b in r[2]: sk.set_bone_rest(b, r[2][b]); sk.set_bone_pose_position(b, (r[2][b] as Transform3D).origin)
	mi.mesh = r[0]; mi.skin = r[1]; sk.set_meta("natarm", true)
	if "--armdbg" in OS.get_cmdline_user_args(): sk.skeleton_updated.connect(func(): _measure(sk))
	# the clips carry each bone's place too: theirs is the old arm's
	for ln in ap.get_animation_library_list():
		var lib := ap.get_animation_library(ln).duplicate() as AnimationLibrary
		for an in lib.get_animation_list():
			var a := lib.get_animation(an).duplicate() as Animation; var hit := false
			for t in a.get_track_count():
				if a.track_get_type(t) != Animation.TYPE_POSITION_3D: continue
				var b := sk.find_bone(a.track_get_path(t).get_concatenated_subnames())
				if not r[2].has(b): continue
				for k in a.track_get_key_count(t): a.track_set_key_value(t, k, (r[2][b] as Transform3D).origin)
				hit = true
			if hit: lib.remove_animation(an); lib.add_animation(an, a)
		ap.remove_animation_library(ln); ap.add_animation_library(ln, lib)

static func _make(sk: Skeleton3D, mi: MeshInstance3D, src: ArrayMesh) -> Array:
	var t0 := Time.get_ticks_msec(); var sc := maxf(sk.global_basis.get_scale().x, 0.01)   # (her skeleton is drawn 1.13 times as large: the lengths here are the room's)
	var sn := mi.skin; var bind := []
	for q in sn.get_bind_count():
		var bi := sn.get_bind_bone(q)
		bind.append(bi if bi >= 0 else sk.find_bone(sn.get_bind_name(q)))
	var of := {}; for q in bind.size(): of[bind[q]] = q
	var M: Transform3D = sk.get_bone_global_rest(bind[0]) * sn.get_bind_pose(0); var Mi := M.affine_inverse()
	var ng := {}; for b in sk.get_bone_count(): ng[b] = sk.get_bone_global_rest(b)
	var ar := src.surface_get_arrays(0); var vs: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]; var ns: PackedVector3Array = ar[Mesh.ARRAY_NORMAL]
	var bs: PackedInt32Array = ar[Mesh.ARRAY_BONES]; var ws: PackedFloat32Array = ar[Mesh.ARRAY_WEIGHTS]; var ix: PackedInt32Array = ar[Mesh.ARRAY_INDEX]
	var per: int = bs.size() / vs.size()
	var old := vs.duplicate(); var moved := {}
	for s in ["l", "r"]:
		var bA := sk.find_bone("upperarm_" + s); var bB := sk.find_bone("lowerarm_" + s); var bC := sk.find_bone("hand_" + s); var bT := sk.find_bone("lowerarm_twist_" + s)
		if bA < 0 or bB < 0 or bC < 0: return []
		var A: Vector3 = ng[bA].origin; var B: Vector3 = ng[bB].origin; var C: Vector3 = ng[bC].origin
		var D := (C - A).normalized(); var e1 := (Vector3.BACK - D * D.z).normalized(); var e2 := D.cross(e1)   # e1: forward
		var sB := (B - A).dot(D); var sC := (C - A).dot(D)
		var mine := {}   # which binds are this arm's
		for q in bind.size():
			var nm := sk.get_bone_name(bind[q])
			if nm.begins_with("upperarm") and nm.ends_with("_" + s) or nm.begins_with("lowerarm") and nm.ends_with("_" + s): mine[q] = 1
			elif bind[q] == bC or nm.ends_with("_" + s) and (nm.begins_with("index") or nm.begins_with("middle") or nm.begins_with("ring") or nm.begins_with("pinky") or nm.begins_with("thumb")): mine[q] = 2
		# the sleeve's middle and its radius, every 2 cm
		var NB := int(ceil((sC + 0.04) / 0.02)); var lo := []; var hi := []; var lst := []
		for i in NB: lo.append(Vector2(9, 9)); hi.append(Vector2(-9, -9))
		for v in vs.size():
			var g := M * old[v]; var d := g - A; var x := d.dot(D)
			if x < -0.06 or x > sC + 0.30: continue
			var w1 := 0.0; var w2 := 0.0
			for q in per:
				var k: int = mine.get(bs[v * per + q], 0)
				if k == 1: w1 += ws[v * per + q]
				elif k == 2: w2 += ws[v * per + q]
			if w1 + w2 < 0.02: continue
			var p := Vector2(d.dot(e1), d.dot(e2))
			lst.append([v, x, p, w1, w2])
			var bn := int(x / 0.02)
			if x >= 0.10 and bn < NB and w1 + w2 > 0.3 and p.length() < 0.14: lo[bn] = lo[bn].min(p); hi[bn] = hi[bn].max(p)
		var cen := []; var rad := []
		for i in NB:
			if lo[i].x > 8.0: cen.append(null); rad.append(0.0)
			else: cen.append((lo[i] + hi[i]) * 0.5); var h: Vector2 = (hi[i] - lo[i]) * 0.5; rad.append((h.x + h.y) * 0.5)
		for i in range(NB - 1, -1, -1): if cen[i] == null: cen[i] = cen[i + 1] if i + 1 < NB else Vector2.ZERO; rad[i] = rad[i + 1] if i + 1 < NB else 0.04
		for it in 2:
			var c2 := cen.duplicate(); var r2 := rad.duplicate()
			for i in range(1, NB - 1): cen[i] = (c2[i - 1] + c2[i] * 2.0 + c2[i + 1]) / 4.0; rad[i] = (r2[i - 1] + r2[i] * 2.0 + r2[i + 1]) / 4.0
		var at := func(a: Array, x: float): var y := clampf(x / 0.02 - 0.5, 0.0, NB - 1.001); return lerp(a[int(y)], a[int(y) + 1], y - int(y))
		var cA: Vector2 = at.call(cen, 0.10) * 0.8; var cB: Vector2 = at.call(cen, sB); var cC: Vector2 = at.call(cen, sC) * 0.5
		var A1 := A + e1 * cA.x + e2 * cA.y; var B1 := A + D * sB + e1 * cB.x + e2 * cB.y; var C1 := C + e1 * cC.x + e2 * cC.y
		var B2 := A1 + (B1 - A1).normalized() * UPPER / sc; var C2 := B2 + (C1 - B1).normalized() * FORE / sc
		print("NATARM %s the bones were off the sleeve's middle by %.3f %.3f %.3f; upper %.3f -> %.3f fore %.3f -> %.3f" % [s, cA.length(), cB.length(), cC.length(), A.distance_to(B) * sc, UPPER, B.distance_to(C) * sc, FORE])
		ng[bA].origin = A1; ng[bB].origin = B2
		if bT >= 0: ng[bT].origin = B2 + (C2 - B2) * clampf((sk.get_bone_global_rest(bT).origin - B).dot(D) / maxf(sC - sB, 0.01), 0.0, 1.0)
		for b in sk.get_bone_count():
			var pa := b
			while pa >= 0 and pa != bC: pa = sk.get_bone_parent(pa)
			if pa == bC: ng[b].origin = sk.get_bone_global_rest(b).origin + (C2 - C1)
		var qB: int = of.get(bB, -1); var qA: int = of.get(bA, -1); var qT: int = of.get(bT, qB)
		for e in lst:
			var v: int = e[0]; var x: float = e[1]; var p: Vector2 = e[2]; var wh: float = e[4]
			var g := M * old[v]; var c: Vector2 = at.call(cen, maxf(x, 0.10))
			var side := 1.0 - smoothstep(0.070, 0.120, (p - c).length()) * (1.0 - smoothstep(0.14, 0.20, x))      # her side, across the armpit: less and less (cut off at a line, the armpit tore)
			if side <= 0.0: continue
			if x < 0.02 or e[3] + wh < 0.3 and x > 0.16: continue
			var q := x / sB if x < sB else 1.0 + (x - sB) / (sC - sB)
			var line := A1.lerp(B2, q) if q < 1.0 else B2.lerp(C2, q - 1.0) if q < 2.0 else C2 + D * (x - sC)
			var k: float = _prof(q) / sc / maxf(at.call(rad, maxf(x, 0.10)), 0.01)
			var o := (p - c) * k
			# the elbow's point, behind
			var back := maxf(0.0, -o.normalized().x); o.x -= BUMP * back * back * exp(-pow((q - 1.0) * sB / 0.020, 2.0))
			var to := line + e1 * o.x + e2 * o.y
			var hand := smoothstep(0.35, 0.9, wh)
			to = to.lerp(g + (C2 - C1), hand)
			var on := smoothstep(0.02, 0.15, x) * side
			vs[v] = Mi * g.lerp(to, on); moved[v] = true
			# what carries it
			var sum := {}
			for z in per: sum[bs[v * per + z]] = sum.get(bs[v * per + z], 0.0) + ws[v * per + z]
			var d2 := (q - 1.0) * (UPPER if q < 1.0 else FORE) / sc; var low := smoothstep(-BEND, BEND, d2); var tw := clampf(q - 1.0, 0.0, 1.0)
			var neu := {qA: (1.0 - low) * (1.0 - wh), qB: low * (1.0 - tw) * (1.0 - wh), qT: low * tw * (1.0 - wh)}
			if qT == qB: neu = {qA: (1.0 - low) * (1.0 - wh), qB: low * (1.0 - wh)}
			var onw := smoothstep(0.05, 0.16, x) * side; var mix := {}
			for z in sum: mix[z] = float(sum[z]) * (1.0 - onw) if mine.get(z, 0) != 2 else float(sum[z])
			for z in neu: mix[z] = mix.get(z, 0.0) + float(neu[z]) * onw
			var ks := mix.keys(); ks.sort_custom(func(a, b): return mix[a] > mix[b])
			var tot := 0.0
			for z in mini(per, ks.size()): tot += mix[ks[z]]
			for z in per: bs[v * per + z] = ks[z] if z < ks.size() else 0; ws[v * per + z] = float(mix[ks[z]]) / tot if z < ks.size() else 0.0
	# the normals of what moved (points that share a place share one)
	var key := {}; var acc := {}
	for v in moved: key[v] = Vector3i(old[v] * 20000.0)
	for i in range(0, ix.size(), 3):
		if not (moved.has(ix[i]) or moved.has(ix[i + 1]) or moved.has(ix[i + 2])): continue
		var n := (vs[ix[i + 2]] - vs[ix[i]]).cross(vs[ix[i + 1]] - vs[ix[i]])
		for z in 3:
			var kk: Vector3i = key.get(ix[i + z], Vector3i(old[ix[i + z]] * 20000.0)); acc[kk] = acc.get(kk, Vector3.ZERO) + n
	for v in moved:
		var n: Vector3 = acc.get(key[v], Vector3.ZERO)
		if n.length() > 1e-9: ns[v] = n.normalized()
	ar[Mesh.ARRAY_VERTEX] = vs; ar[Mesh.ARRAY_NORMAL] = ns; ar[Mesh.ARRAY_BONES] = bs; ar[Mesh.ARRAY_WEIGHTS] = ws
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(src.surface_get_primitive_type(0), ar, [], {}, src.surface_get_format(0) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
	out.surface_set_material(0, src.surface_get_material(0)); out.surface_set_name(0, src.surface_get_name(0))
	var sn2 := Skin.new(); var rest := {}
	for q in bind.size():
		sn2.add_bind(bind[q], (ng[bind[q]] as Transform3D).affine_inverse() * M); sn2.set_bind_name(q, sn.get_bind_name(q))
	for b in sk.get_bone_count():
		if (ng[b] as Transform3D).origin.distance_to(sk.get_bone_global_rest(b).origin) < 1e-5: continue
		var pa := sk.get_bone_parent(b); rest[b] = (ng[pa] as Transform3D).affine_inverse() * (ng[b] as Transform3D) if pa >= 0 else ng[b]
	print("NATARM %d points, %d ms" % [moved.size(), Time.get_ticks_msec() - t0])
	return [out, sn2, rest]

# the upper arm turned about itself until its own hinge faces the way the forearm folds (an arm swung to its place by the shortest way keeps the turn it hung
# with: held up to her head, the elbow bent a quarter turn off its hinge). The forearm and the hand stay where they are
static func unroll(sk: Skeleton3D, s: String, k: float):
	var ua := sk.find_bone("upperarm_" + s); var la := sk.find_bone("lowerarm_" + s); var ha := sk.find_bone("hand_" + s)
	var A := sk.get_bone_global_pose(ua); var B := sk.get_bone_global_pose(la); var C := sk.get_bone_global_pose(ha)
	var u := (B.origin - A.origin).normalized(); var f := (C.origin - B.origin).normalized(); var fl := f - u * f.dot(u)
	if fl.length() < 0.15: return       # (a straight arm has no such way)
	var fr: Vector3 = A.basis.orthonormalized() * sk.get_bone_global_rest(ua).basis.orthonormalized().inverse() * Vector3.BACK
	fr -= u * fr.dot(u)
	if fr.length() < 0.05: return
	var an := fr.normalized().signed_angle_to(fl.normalized(), u) * k * smoothstep(0.15, 0.45, fl.length())
	sk.set_bone_global_pose(ua, Transform3D(Basis(u, an) * A.basis, A.origin)); sk.set_bone_global_pose(la, B)

# check only (--armdbg), as the pose is drawn: the elbow's bend; "roll", how far the upper arm is turned about itself from where its own hinge would bend it that
# way (0: the forearm folds to the front of the arm; a person's gives some 60 either way, by turning at the shoulder); the hand's bend from the forearm, and the
# palm's turn about it from the elbow's plane (a person's: 0 to 170, thumb up to palm down ...)
static var last_dbg := 0
static func _measure(sk: Skeleton3D):
	if Engine.get_process_frames() - last_dbg < 12 and Engine.get_process_frames() != last_dbg: return
	last_dbg = Engine.get_process_frames()
	var deg := func(v: float) -> int: return int(round(rad_to_deg(v)))
	for s in ["l", "r"]:
		var g := func(n: String) -> Transform3D: return sk.get_bone_global_pose(sk.find_bone(n + "_" + s))
		var A: Transform3D = g.call("upperarm"); var B: Transform3D = g.call("lowerarm"); var C: Transform3D = g.call("hand")
		var u := (B.origin - A.origin).normalized(); var f := (C.origin - B.origin).normalized()
		var h: Vector3 = ((g.call("middle_01") as Transform3D).origin - C.origin).normalized()
		var fr: Vector3 = A.basis.orthonormalized() * sk.get_bone_global_rest(sk.find_bone("upperarm_" + s)).basis.orthonormalized().inverse() * Vector3.BACK
		fr = (fr - u * fr.dot(u)).normalized(); var fl := (f - u * f.dot(u)).normalized()
		var pn: Vector3 = h.cross((g.call("index_01") as Transform3D).origin - (g.call("pinky_01") as Transform3D).origin) * (1.0 if s == "l" else -1.0)
		var inn := (u - f * u.dot(f)).normalized(); pn = (pn - f * pn.dot(f)).normalized()
		print("NARM %s upper %s fore %s | bend %d roll %d | hand bend %d palm %d | L %.3f %.3f" % [s, u.snapped(Vector3.ONE * 0.01), f.snapped(Vector3.ONE * 0.01), deg.call(u.angle_to(f)), deg.call(fr.signed_angle_to(fl, u)), deg.call(f.angle_to(h)), deg.call(inn.signed_angle_to(pn, f)), A.origin.distance_to(B.origin), B.origin.distance_to(C.origin)])
