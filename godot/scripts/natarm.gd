## 夏希の腕を、人の腕の長さと太さにし、ひじで曲がるようにする（2026-12-31 のレビュー「腕が曲がった管やゴムのように見える」、ユーザー 2027-01-01「直す」）。
## もらった体は、腕の骨が袖の前の端を通っていた（ひじで約5cm ずれ）。端を軸に曲がるので、折れずにしなる管に見える。骨も短く（上腕 21.6cm・前腕 20.0cm、
## この身長なら 27・23cm 前後）、slimarm.gd で細くした分だけ余計に管だった。
## 1. 肩・ひじ・手首の骨を、袖の真ん中に置き直す  2. 長さ  3. 太さを腕の形に（二の腕、ひじ、前腕のふくらみ、手首）  4. 曲がる所をひじの前後 3cm に絞り、ひじの先を出す
## 使うのは第4章と第11章のテープ（fps.gd _stage）だけ。--natarm0：入れる前（点検用）
extends RefCounted
const UPPER := 0.270
const FORE := 0.230
# the sleeve's radius along the arm: [how far along (0 the shoulder, 1 the elbow, 2 the wrist), metres]
const R := [[-0.1, 0.052], [0.1, 0.051], [0.35, 0.0475], [0.6, 0.0430], [0.88, 0.0375], [1.0, 0.0360], [1.25, 0.0365], [1.6, 0.031], [1.88, 0.027], [2.0, 0.026], [2.4, 0.026]]
const LIFT := 0.025      # how far a raised upper arm's middle is carried up, to lie in line from the shoulder to the elbow (2027-01-02「二の腕が斜めからだとえぐれて見える」)
const BEND := 0.027      # half the length over which the elbow bends
const SHARE := 0.7
const CAP := 0.24
const WING := 0.8       # how much of the arm's hold on her side is given back to the body
const BUMP := 0.011      # the elbow's point
const HELP := [["sleeve_", "upperarm_"], ["elbow_", "upperarm_"], ["foremid_", "lowerarm_"], ["shoulder_", "upperarm_"], ["lift_", "upperarm_"]]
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
	if "--armdbg" in OS.get_cmdline_user_args(): print("NBONES ", range(sk.get_bone_count()).map(func(b): return sk.get_bone_name(b)).filter(func(n): return n.ends_with("_l") and not n.contains("_0")))
	var src: ArrayMesh = load("res://scripts/slimarm.gd").orig.get(mi.mesh.get_rid().get_id(), mi.mesh)
	var id := src.get_rid().get_id()
	for x in ["l", "r"]:   # helper bones (class Sleeve): the sleeve's top, the elbow (half the bend), the middle of the forearm's turn
		for h in HELP:
			if sk.find_bone(h[0] + x) < 0:
				var nb := sk.get_bone_count(); sk.add_bone(h[0] + x); sk.set_bone_parent(nb, sk.find_bone(h[1] + x))
	if not made.has(id): made[id] = _make(sk, mi, src)
	var r: Array = made[id]
	if r.is_empty(): return
	for b in r[2]: sk.set_bone_rest(b, r[2][b]); sk.set_bone_pose_position(b, (r[2][b] as Transform3D).origin)
	mi.mesh = r[0]; mi.skin = r[1]; sk.set_meta("natarm", true)
	var sv := Sleeve.new(); sv.name = "sleeve"; sk.add_child(sv)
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

# every edge with both ends within r of c, and longer than 6 mm, is cut in two, and its triangles with it (told by place, so both sides of a seam are cut alike)
static func _finer(ar: Array, per: int, ix: PackedInt32Array, c: Vector3, r: float) -> PackedInt32Array:
	var vs: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]; var bs: PackedInt32Array = ar[Mesh.ARRAY_BONES]; var ws: PackedFloat32Array = ar[Mesh.ARRAY_WEIGHTS]
	var n0 := vs.size(); var near := PackedByteArray(); near.resize(n0); var least := r * 0.065
	for v in n0: near[v] = 1 if vs[v].distance_to(c) < r else 0
	var mid := {}; var pairs := []; var out := PackedInt32Array()
	for i in range(0, ix.size(), 3):
		var t := [ix[i], ix[i + 1], ix[i + 2]]; var m := [-1, -1, -1]; var cut := 0
		for z in 3:
			var a: int = t[z]; var b: int = t[(z + 1) % 3]
			if near[a] + near[b] < 2 or vs[a].distance_to(vs[b]) < least: continue
			var k := Vector2i(mini(a, b), maxi(a, b))
			if not mid.has(k): mid[k] = n0 + pairs.size(); pairs.append(k)
			m[z] = mid[k]; cut += 1
		if cut == 0: out.append_array([t[0], t[1], t[2]]); continue
		if cut == 3: out.append_array([t[0], m[0], m[2], m[0], t[1], m[1], m[2], m[1], t[2], m[0], m[1], m[2]]); continue
		if cut == 1:
			var z := 0 if m[0] >= 0 else 1 if m[1] >= 0 else 2
			out.append_array([t[z], m[z], t[(z + 2) % 3], m[z], t[(z + 1) % 3], t[(z + 2) % 3]])
		else:
			var z := 0 if m[0] < 0 else 1 if m[1] < 0 else 2      # the edge left whole
			var A: int = t[z]; var B: int = t[(z + 1) % 3]; var C: int = t[(z + 2) % 3]; var p: int = m[(z + 1) % 3]; var q: int = m[(z + 2) % 3]
			out.append_array([A, B, p, A, p, q, q, p, C])
	for q in ar.size():
		if ar[q] == null or q in [Mesh.ARRAY_INDEX, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]: continue
		var a = ar[q]; var st: int = a.size() / n0
		for k: Vector2i in pairs:
			if q == Mesh.ARRAY_NORMAL: a.append(((a[k.x] + a[k.y]) as Vector3).normalized())
			elif q == Mesh.ARRAY_TANGENT:
				var t := Vector3(a[k.x * 4] + a[k.y * 4], a[k.x * 4 + 1] + a[k.y * 4 + 1], a[k.x * 4 + 2] + a[k.y * 4 + 2]).normalized(); a.append_array([t.x, t.y, t.z, a[k.x * 4 + 3]])
			else: for z in st: a.append((a[k.x * st + z] + a[k.y * st + z]) * 0.5)
		ar[q] = a
	for k: Vector2i in pairs:
		var sum := {}
		for e in [k.x, k.y]: for z in per: if ws[e * per + z] > 0.0: sum[bs[e * per + z]] = sum.get(bs[e * per + z], 0.0) + ws[e * per + z] * 0.5
		var ks := sum.keys(); ks.sort_custom(func(a, b): return sum[a] > sum[b]); var tot := 0.0
		for z in mini(per, ks.size()): tot += sum[ks[z]]
		for z in per: bs.append(ks[z] if z < ks.size() else 0); ws.append(float(sum[ks[z]]) / tot if z < ks.size() else 0.0)
	ar[Mesh.ARRAY_BONES] = bs; ar[Mesh.ARRAY_WEIGHTS] = ws
	return out

static func _make(sk: Skeleton3D, mi: MeshInstance3D, src: ArrayMesh) -> Array:
	var t0 := Time.get_ticks_msec(); var sc := maxf(sk.global_basis.get_scale().x, 0.01)   # (her skeleton is drawn 1.13 times as large: the lengths here are the room's)
	var sn := mi.skin; var bind := []
	for q in sn.get_bind_count():
		var bi := sn.get_bind_bone(q)
		bind.append(bi if bi >= 0 else sk.find_bone(sn.get_bind_name(q)))
	var of := {}; for q in bind.size(): of[bind[q]] = q
	var nq: int = bind.size()   # the two binds after the body's own: the sleeves' tops
	var M: Transform3D = sk.get_bone_global_rest(bind[0]) * sn.get_bind_pose(0); var Mi := M.affine_inverse()
	var ng := {}; for b in sk.get_bone_count(): ng[b] = sk.get_bone_global_rest(b)
	var ar := src.surface_get_arrays(0); var vs: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]; var ns: PackedVector3Array = ar[Mesh.ARRAY_NORMAL]
	var bs: PackedInt32Array = ar[Mesh.ARRAY_BONES]; var ws: PackedFloat32Array = ar[Mesh.ARRAY_WEIGHTS]; var ix: PackedInt32Array = ar[Mesh.ARRAY_INDEX]
	var per: int = bs.size() / vs.size()
	if per < 8:   # room for what the helper bones carry
		var b8 := PackedInt32Array(); b8.resize(vs.size() * 8); var w8 := PackedFloat32Array(); w8.resize(vs.size() * 8)
		for v in vs.size(): for z in per: b8[v * 8 + z] = bs[v * per + z]; w8[v * 8 + z] = ws[v * per + z]
		bs = b8; ws = w8; per = 8
	ar[Mesh.ARRAY_BONES] = bs; ar[Mesh.ARRAY_WEIGHTS] = ws
	for s in ["l", "r"]:   # finer where the elbows bend: under the elbow the mesh is coarse, and bent as far as a hand on her head takes it (150 degrees) its long triangles cut the corner as a torn edge (2027-01-02)
		var eb := sk.find_bone("lowerarm_" + s)
		if eb < 0: continue
		for it in 2: ix = _finer(ar, per, ix, Mi * ng[eb].origin, Mi.basis.get_scale().x * 0.095)
	vs = ar[Mesh.ARRAY_VERTEX]; ns = ar[Mesh.ARRAY_NORMAL]; bs = ar[Mesh.ARRAY_BONES]; ws = ar[Mesh.ARRAY_WEIGHTS]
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
		# the sleeve's outline at each place along it and each way round: what is puffed or hollow in it is taken out, only its knit and small folds stay
		var NA := 24; var rm := []
		for i in NB: var l := []; l.resize(NA); l.fill(0.0); rm.append(l)
		for e in lst:
			if e[1] < 0.06 or e[3] + e[4] < 0.6: continue
			var bn := int(e[1] / 0.02); if bn >= NB: continue
			var o: Vector2 = e[2] - cen[bn]; var an := int(fposmod(o.angle(), TAU) / TAU * NA) % NA
			rm[bn][an] = maxf(rm[bn][an], minf(o.length(), 0.10))
		for i in NB:
			for a in NA:
				if rm[i][a] == 0.0: rm[i][a] = maxf(rm[i][(a + 1) % NA], rm[i][(a + NA - 1) % NA]) if maxf(rm[i][(a + 1) % NA], rm[i][(a + NA - 1) % NA]) > 0.0 else float(rad[i])
		for it in 2:
			var r3 := rm.duplicate(true)
			for i in NB:
				for a in NA: rm[i][a] = (r3[i][a] * 2.0 + r3[i][(a + 1) % NA] + r3[i][(a + NA - 1) % NA] + r3[maxi(i - 1, 0)][a] + r3[mini(i + 1, NB - 1)][a]) / 6.0
		var rat := func(x: float, o: Vector2) -> float:
			var y := clampf(x / 0.02 - 0.5, 0.0, NB - 1.001); var z := fposmod(o.angle(), TAU) / TAU * NA - 0.5; var z0 := posmod(int(floor(z)), NA); var z1 := (z0 + 1) % NA; var fz := z - floorf(z); var i := int(y)
			return lerpf(lerpf(rm[i][z0], rm[i][z1], fz), lerpf(rm[i + 1][z0], rm[i + 1][z1], fz), y - i)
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
		var done := {}; var k2 := 0 if s == "l" else 1; var qS: int = nq + k2
		var qB: int = of.get(bB, -1); var qA: int = of.get(bA, -1); var qT: int = of.get(bT, qB); var qC: int = of.get(sk.find_bone("spine_03"), -1)
		for e in lst:
			var v: int = e[0]; var x: float = e[1]; var p: Vector2 = e[2]; var wh: float = e[4]
			var g := M * old[v]; var c: Vector2 = at.call(cen, maxf(x, 0.10))
			var side := 1.0 - smoothstep(0.055, 0.085, (p - c).length()) * (1.0 - smoothstep(0.14, 0.20, x))      # her side, across the armpit: less and less (cut off at a line, the armpit tore)
			if side <= 0.0: continue
			if x < -0.02 or e[3] + wh < 0.3 and x > 0.16: continue
			var q := x / sB if x < sB else 1.0 + (x - sB) / (sC - sB)
			var line := A1.lerp(B2, q) if q < 1.0 else B2.lerp(C2, q - 1.0) if q < 2.0 else C2 + D * (x - sC)
			var k: float = _prof(q) / sc / maxf(at.call(rad, maxf(x, 0.10)), 0.01)
			var o := (p - c) * k
			var o2: Vector2 = (p - c) * _prof(q) / sc / maxf(rat.call(maxf(x, 0.06), p - c), 0.01)
			o = o.lerp(o2, 1.0 - smoothstep(1.70, 1.88, q))
			o = o.lerp(o.normalized() * _prof(q) / sc, 0.9 * exp(-pow((q - 1.0) * sB * sc / 0.045, 4.0)))   # its folds lie flat where it bends: across a bent elbow they stood up as teeth (2027-01-02)
			# the elbow's point, behind
			var back := maxf(0.0, -o.normalized().x); o.x -= BUMP * back * back * exp(-pow((q - 1.0) * sB / 0.020, 2.0))
			var to := line + e1 * o.x + e2 * o.y
			var hand := smoothstep(0.35, 0.9, wh)
			to = to.lerp(g + (C2 - C1), hand)
			var on := smoothstep(-0.02, 0.08, x) * side
			vs[v] = Mi * g.lerp(to, on); moved[v] = true; done[v] = true
			# what carries it
			var sum := {}
			for z in per: sum[bs[v * per + z]] = sum.get(bs[v * per + z], 0.0) + ws[v * per + z]
			var d2 := (q - 1.0) * (UPPER if q < 1.0 else FORE) / sc; var low := smoothstep(-BEND, BEND, d2); var tw := clampf((q - 1.15) / 0.75, 0.0, 1.0)
			var el := minf(low, 1.0 - low) * 2.0      # the elbow's own: half the bend
			var fo := maxf(low - el * 0.5, 0.0); var h := 1.0 - wh
			var neu := {qA: maxf(1.0 - low - el * 0.5, 0.0) * h, nq + 2 + k2: el * h, qB: fo * maxf(1.0 - 2.0 * tw, 0.0) * h, nq + 4 + k2: fo * (1.0 - absf(2.0 * tw - 1.0)) * h, qT: fo * maxf(2.0 * tw - 1.0, 0.0) * h}
			var onw := smoothstep(0.03, 0.12, x) * side; var mix := {}
			for z in sum: mix[z] = float(sum[z]) * (1.0 - onw) if mine.get(z, 0) != 2 else float(sum[z])
			for z in neu: mix[z] = mix.get(z, 0.0) + float(neu[z]) * onw
			# the top of the sleeve goes with the shoulder, its end with the elbow, and the turn between the two is spread along it
			var wa: float = mix.get(qA, 0.0); var up := clampf((q - 0.10) / 0.78, 0.0, 1.0); up = lerpf(up, smoothstep(0.0, 1.0, up), 0.5)
			if wa > 0.0: mix[qA] = wa * up; mix[qS] = wa * (1.0 - up)
			var li := exp(-pow((q - 0.24) / 0.22, 2.0)) * onw; var la_ := 0.0
			for z in [qA, qS]:
				if mix.has(z): la_ += float(mix[z]) * li; mix[z] = float(mix[z]) * (1.0 - li)
			if la_ > 0.0: mix[nq + 8 + k2] = la_
			var ks := mix.keys(); ks.sort_custom(func(a, b): return mix[a] > mix[b])
			var tot := 0.0
			for z in mini(per, ks.size()): tot += mix[ks[z]]
			for z in per: bs[v * per + z] = ks[z] if z < ks.size() else 0; ws[v * per + z] = float(mix[ks[z]]) / tot if z < ks.size() else 0.0
		for z in bs.size():   # what of the shoulder was not touched above goes with the sleeve's top too (left with the upper arm's turn, the seam tore)
			if bs[z] == qA and not done.has(z / per): bs[z] = qS
		# her side, below the armpit, hangs from the body: where it was carried by the arm, arms spread wide (as she lies, after the fall) drew it out like a wing
		for e in lst:
			var v: int = e[0]; var l: float = ((e[2] as Vector2) - (at.call(cen, maxf(e[1], 0.10)) as Vector2)).length()
			var cut := WING * smoothstep(0.050, 0.080, l) * (1.0 - smoothstep(0.14, 0.20, e[1]))   # (by the armpit only: at the elbow the loose sleeve, too, stands that far off, and a deep bend tore it, 2027-01-02)
			if cut <= 0.0: continue
			var give := 0.0; var into := -1; var low_ := -1
			for z in per:
				var bk := bs[v * per + z]
				if ws[v * per + z] <= 0.0: low_ = z
				elif bk == qC: into = z
				elif mine.has(bk) or bk >= nq: give += ws[v * per + z] * cut; ws[v * per + z] *= 1.0 - cut
			if into < 0 and low_ >= 0: into = low_; bs[v * per + into] = qC; ws[v * per + into] = 0.0
			if into >= 0: ws[v * per + into] += give
			else:
				for z in per: ws[v * per + z] /= 1.0 - give
		# the top of the shoulder comes down a little: the sweater's is padded, and with its volume kept (below) it stood up like a shoulder pad
		for e in lst:
			var v: int = e[0]
			if e[1] > 0.12: continue
			var g := M * vs[v]; var r := g - A1; var s0 := smoothstep(0.05, 0.6, float(e[3])) * (1.0 - smoothstep(0.03, 0.11, float(e[1]))) * smoothstep(0.0, 0.035, r.y)
			if s0 > 0.0: g.y -= r.y * CAP * s0; vs[v] = Mi * g; moved[v] = true
		# between the body and the arm: a bone that turns half as far. Without it, an arm held up sagged between the shoulder and the elbow
		for v in vs.size():
			var wa := 0.0; var wb := 0.0
			for z in per:
				var bk := bs[v * per + z]; var wz := ws[v * per + z]
				if wz <= 0.0: continue
				if bk == qS or bk == qA: wa += wz
				elif not mine.has(bk) and bk < nq: wb += wz
			if wa < 0.01 or wb < 0.01: continue
			var h := SHARE * minf(wa, wb); var free := -1
			for z in per:
				var bk := bs[v * per + z]; var wz := ws[v * per + z]
				if wz <= 0.0: free = z; continue
				if bk == qS or bk == qA: ws[v * per + z] = wz * (1.0 - h / wa)
				elif not mine.has(bk) and bk < nq: ws[v * per + z] = wz * (1.0 - h / wb)
			if free >= 0: bs[v * per + free] = nq + 6 + k2; ws[v * per + free] = 2.0 * h
			else:
				var t := 0.0
				for z in per: t += ws[v * per + z]
				for z in per: ws[v * per + z] /= t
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
	if "--armdbg" in OS.get_cmdline_user_args():
		var first := {}; var off := 0; var far := 0.0; var offw := 0
		for v in moved:
			if not first.has(key[v]): first[key[v]] = v; continue
			var u: int = first[key[v]]; var gap := vs[v].distance_to(vs[u])
			if gap > 1e-5: off += 1; far = maxf(far, gap)
			for z in per: if bs[v * per + z] != bs[u * per + z] or absf(ws[v * per + z] - ws[u * per + z]) > 0.01: offw += 1; break
		var ed := {}
		for i in range(0, ix.size(), 3):
			for z in 3:
				var a0: int = ix[i + z]; var b0: int = ix[i + (z + 1) % 3]
				if moved.has(a0) and moved.has(b0):
					var kk: Array = [key[a0], key[b0]]; kk.sort(); ed[kk] = ed.get(kk, 0) + 1
		var open_ := 0
		for kk in ed: if ed[kk] == 1: open_ += 1
		print("NATARM seams: %d points apart (to %.5f), %d weighed apart; open edges %d" % [off, far, offw, open_])
	ar[Mesh.ARRAY_VERTEX] = vs; ar[Mesh.ARRAY_NORMAL] = ns; ar[Mesh.ARRAY_BONES] = bs; ar[Mesh.ARRAY_WEIGHTS] = ws; ar[Mesh.ARRAY_INDEX] = ix
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(src.surface_get_primitive_type(0), ar, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
	out.surface_set_material(0, src.surface_get_material(0)); out.surface_set_name(0, src.surface_get_name(0))
	var sn2 := Skin.new(); var rest := {}; var hs_ := []
	for h in HELP: hs_.append_array([sk.find_bone(h[0] + "l"), sk.find_bone(h[0] + "r")])
	for q in bind.size():
		sn2.add_bind(bind[q], (ng[bind[q]] as Transform3D).affine_inverse() * M); sn2.set_bind_name(q, sn.get_bind_name(q))
	for h in HELP:
		for x in ["l", "r"]:
			var hb := sk.find_bone(h[0] + x); var pb: Transform3D = ng[sk.find_bone(h[1] + x)]
			if h[0] == "elbow_": rest[hb] = Transform3D(Basis(), pb.affine_inverse() * (ng[sk.find_bone("lowerarm_" + x)] as Transform3D).origin); pb = pb * rest[hb]
			sn2.add_bind(hb, pb.affine_inverse() * M)
	for b in sk.get_bone_count():
		if b in hs_: continue
		if (ng[b] as Transform3D).origin.distance_to(sk.get_bone_global_rest(b).origin) < 1e-5: continue
		var pa := sk.get_bone_parent(b); rest[b] = (ng[pa] as Transform3D).affine_inverse() * (ng[b] as Transform3D) if pa >= 0 else ng[b]
	print("NATARM %d points, %d ms" % [moved.size(), Time.get_ticks_msec() - t0])
	return [out, sn2, rest]

# 2027-01-01（ユーザー「上腕のねじれが気になる」）. Last of all that moves her: the walk's clip lets both arms hang rolled in at the shoulder (the left by 85 degrees, the
# right by 35), so the sleeve's seam came round to the front, its ribs ran aslant and the forearms folded across her. 1. an arm that is not busy is turned back
# about its own upper arm, forearm and hand with it, and folds forward. 2. the upper arm's hinge faces the way the forearm folds. 3. what turn is left is spread:
# the sleeve's top stays with the shoulder, its end with the elbow; the forearm carries on from there and the hand's turn is spread down to the cuff
class Sleeve extends SkeletonModifier3D:
	var loose := {"l": 0.0, "r": 0.0}     # how far each arm is its own (fps.gd: not on the wound, not on Mio's sleeve, not on the floor)
	var dump := ""
	const N = preload("res://scripts/natarm.gd")
	func _process_modification():
		var sk := get_skeleton()
		if sk == null: return
		if dump != "":   # (check only)
			var d := {"loose": loose.duplicate()}
			for b in sk.get_bone_count(): d[sk.get_bone_name(b)] = [sk.get_bone_pose_position(b), sk.get_bone_pose_rotation(b), sk.get_bone_pose_scale(b)]
			FileAccess.open("/tmp/pose_%s.txt" % dump, FileAccess.WRITE).store_string(var_to_str(d)); dump = ""
		for s in ["l", "r"]:
			var ua := sk.find_bone("upperarm_" + s); var la := sk.find_bone("lowerarm_" + s); var ha := sk.find_bone("hand_" + s)
			var cl := sk.find_bone("clavicle_" + s); var ch := sk.find_bone("spine_03"); var sl := sk.find_bone("sleeve_" + s); var tb := sk.find_bone("lowerarm_twist_" + s)
			var ra := (sk.get_bone_global_rest(la).origin - sk.get_bone_global_rest(ua).origin).normalized(); var rf := (sk.get_bone_global_rest(ha).origin - sk.get_bone_global_rest(la).origin).normalized()
			if loose[s] > 0.001:
				var t0: float = N._twist(N._turn(sk, ch).inverse() * N._turn(sk, ua), ra); var g := sk.get_bone_global_pose(ua)
				var u0 := (sk.get_bone_global_pose(la).origin - g.origin).normalized()
				sk.set_bone_global_pose(ua, Transform3D(Basis(u0, -t0 * 0.9 * loose[s]) * g.basis, g.origin))
			var A := sk.get_bone_global_pose(ua); var B := sk.get_bone_global_pose(la); var C := sk.get_bone_global_pose(ha)
			var u := (B.origin - A.origin).normalized(); var f := (C.origin - B.origin).normalized(); var fl := f - u * f.dot(u)
			var fr: Vector3 = N._turn(sk, ua) * Vector3.BACK; fr -= u * fr.dot(u)
			if fl.length() > 0.12 and fr.length() > 0.05:
				A.basis = Basis(u, (0.65 if s == "l" else lerpf(0.3, 0.65, loose[s])) * fr.normalized().signed_angle_to(fl.normalized(), u) * smoothstep(0.12, 0.40, fl.length())) * A.basis
				sk.set_bone_global_pose(ua, A)
			var tu := N._turn(sk, ua); var t1: float = N._twist(N._turn(sk, ch).inverse() * tu, ra); var t2: float = N._twist(N._turn(sk, cl).inverse() * tu, ra)
			if sl >= 0: sk.set_bone_global_pose(sl, Transform3D(Basis(u, -lerp_angle(t1, t2, 0.5)) * A.basis, A.origin))
			sk.set_bone_global_pose(la, B)
			var t3: float = N._twist(tu.inverse() * N._turn(sk, la), rf); var t4: float = N._twist(N._turn(sk, la).inverse() * N._turn(sk, ha), rf)
			B.basis = Basis(f, -t3 + 0.25 * (t3 + t4)) * B.basis     # (a quarter of the hand's turn at the elbow, the rest down the forearm: all of it there, a palm turned up pinched the sleeve)
			sk.set_bone_global_pose(la, B)
			sk.set_bone_global_pose(ha, C)
			var sb := sk.find_bone("shoulder_" + s)
			if sb >= 0 and sl >= 0:
				var qs: Quaternion = (N._turn(sk, cl).slerp(N._turn(sk, ch), 0.5)).slerp(N._turn(sk, sl, ua), 0.5)
				sk.set_bone_global_pose(sb, Transform3D(Basis(qs) * sk.get_bone_global_rest(ua).basis.orthonormalized() * Basis.from_scale(A.basis.get_scale()), A.origin))
			var lb := sk.find_bone("lift_" + s)
			if lb >= 0:
				var g4 := sk.get_bone_global_pose(ua); var q7: Quaternion = N._turn(sk, sl, ua).slerp(N._turn(sk, ua), 0.5); var upw: Vector3 = N._turn(sk, ch) * Vector3.UP; var up7 := (upw - u * upw.dot(u)); var k7 := smoothstep(-0.55, 0.15, u.dot(upw)) * up7.length()
				sk.set_bone_global_pose(lb, Transform3D(Basis(q7) * sk.get_bone_global_rest(ua).basis.orthonormalized() * Basis.from_scale(g4.basis.get_scale()), g4.origin + up7.normalized() * LIFT * k7))
			var eb := sk.find_bone("elbow_" + s); var fm := sk.find_bone("foremid_" + s)
			if eb >= 0:   # half way from the upper arm to the forearm
				var rel := Quaternion(u, f)
				sk.set_bone_global_pose(eb, Transform3D(Basis(Quaternion().slerp(rel, 0.5)) * A.basis, B.origin))
			if fm >= 0:
				var tm: float = N._twist(N._turn(sk, la).inverse() * N._turn(sk, ha), rf); B = sk.get_bone_global_pose(la)
				sk.set_bone_global_pose(fm, Transform3D(Basis(f, 0.45 * tm) * B.basis, B.origin))
			if tb >= 0:
				var g := sk.get_bone_global_pose(tb)
				sk.set_bone_global_pose(tb, Transform3D(Basis(f, 0.90 * N._twist(N._turn(sk, la).inverse() * N._turn(sk, ha), rf)) * g.basis, g.origin))

# check only (--armdbg), as the pose is drawn: the elbow's bend; "roll", how far the upper arm is turned about itself from where its own hinge would bend it that
# way (0: the forearm folds to the front of the arm; a person's gives some 60 either way, by turning at the shoulder); the hand's bend from the forearm, and the
# palm's turn about it from the elbow's plane (a person's: 0 to 170, thumb up to palm down ...)
static func _twist(q: Quaternion, ax: Vector3) -> float:   # how far q turns about ax (the rest of it is swing)
	return wrapf(2.0 * atan2(Vector3(q.x, q.y, q.z).dot(ax), q.w), -PI, PI)
static func _turn(sk: Skeleton3D, b: int, as_ := -1) -> Quaternion:   # from the rest to the pose
	return (sk.get_bone_global_pose(b).basis.orthonormalized() * sk.get_bone_global_rest(as_ if as_ >= 0 else b).basis.orthonormalized().inverse()).get_rotation_quaternion()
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
		var ix := [sk.find_bone("spine_03"), sk.find_bone("clavicle_" + s), sk.find_bone("upperarm_" + s), sk.find_bone("lowerarm_" + s), sk.find_bone("hand_" + s)]
		var ra := (sk.get_bone_global_rest(ix[3]).origin - sk.get_bone_global_rest(ix[2]).origin).normalized(); var rf := (sk.get_bone_global_rest(ix[4]).origin - sk.get_bone_global_rest(ix[3]).origin).normalized()
		print("NTWI %s cloth: chest-arm %d collar-arm %d elbow %d wrist %d | rest arm %s" % [s, deg.call(_twist(_turn(sk, ix[0]).inverse() * _turn(sk, ix[2]), ra)), deg.call(_twist(_turn(sk, ix[1]).inverse() * _turn(sk, ix[2]), ra)), deg.call(_twist(_turn(sk, ix[2]).inverse() * _turn(sk, ix[3]), rf)), deg.call(_twist(_turn(sk, ix[3]).inverse() * _turn(sk, ix[4]), rf)), ra.snapped(Vector3.ONE * 0.01)])
