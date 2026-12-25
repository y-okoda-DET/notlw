## 腕と手を、自分の体（服）の外に置く（2026-12-25、ユーザー、試作360 #1「腕が身体（服）にめり込んでる ※これ系の事象、他で起こっていないか総点検」）
##
## 総点検（godot/check/sink）で、座っている人の前腕が太ももに 10cm 前後、立ち話の人の前腕が腹に 5cm ほど入ったままの所が、章をまたいで見つかった。
## 動きの元（クリップ）は細い体で作られていて、着ている服の厚みを知らない。一つずつ直さず、描く直前に、服の表面より内へ入ったぶんだけ手首を外へ出す。
## 胴と太ももの服の表面は、骨のまわりの半径の表（高さ 6 × 向き 16）にして、人の形ごとに一度だけ作る。手の向きと指は変えない。
## --armoutold: 入れる前
extends SkeletonModifier3D

const BODY := {"pelvis": "spine_01", "spine_01": "spine_02", "spine_02": "spine_03", "spine_03": "neck_01", "thigh_l": "calf_l", "thigh_r": "calf_r"}
const NH := 6
const NA := 16
const TOUCH := 0.012           # the cloth gives this much (metres)
const FAR := 0.13              # a hand is never moved further than this
static var tables := {}
var tb := {}
var arms := []                 # per side: {ua, la, ha, k, off}
var amount := 1.0
var last_ms := 0

static func put_on(sk: Skeleton3D) -> Node:
	if "--armoutold" in OS.get_cmdline_user_args() or sk.has_node("armout"): return null
	var m: SkeletonModifier3D = load("res://scripts/armout.gd").new(); m.name = "armout"; sk.add_child(m)
	sk.child_entered_tree.connect(func(n: Node): if n != m and n is SkeletonModifier3D: m._last.call_deferred())
	return m

func _last(): if is_inside_tree() and get_index() < get_parent().get_child_count() - 1: get_parent().move_child(self, -1)

func _part(sk: Skeleton3D, bi: int) -> String:
	var i := bi
	while i >= 0:
		var n := sk.get_bone_name(i)
		if BODY.has(n) or n.begins_with("lowerarm") and not n.contains("twist"): return n
		if n.begins_with("upperarm") or n.begins_with("clavicle") or n.begins_with("calf") or n.begins_with("neck") or n.begins_with("head") or n.begins_with("hand"): return ""
		i = sk.get_bone_parent(i)
	return ""

func _build(sk: Skeleton3D):
	var key := ""
	for m in sk.find_children("*", "MeshInstance3D", true, false): if (m as MeshInstance3D).skin and (m as MeshInstance3D).mesh: key += str((m as MeshInstance3D).mesh.get_rid().get_id()) + ","
	arms = []
	for sd in ["l", "r"]:
		var a := {"ua": sk.find_bone("upperarm_" + sd), "la": sk.find_bone("lowerarm_" + sd), "ha": sk.find_bone("hand_" + sd), "k": sk.find_bone("middle_01_" + sd), "off": Vector3.ZERO, "pole": Vector3.ZERO, "sd": sd}
		if a.ua < 0 or a.la < 0 or a.ha < 0: tb = {}; return
		arms.append(a)
	if tables.has(key): tb = tables[key]; return
	var body := {}; var fore := {"lowerarm_l": [], "lowerarm_r": []}
	for b in BODY:
		var i := sk.find_bone(b); var j := sk.find_bone(BODY[b])
		if i < 0 or j < 0: tb = {}; return
		var to: Vector3 = (sk.get_bone_global_rest(i).affine_inverse() * sk.get_bone_global_rest(j)).origin
		var ax := to.normalized(); var x := ax.cross(Vector3.FORWARD if absf(ax.z) < 0.8 else Vector3.RIGHT).normalized()
		var c := []; for q in NH * NA: c.append([])
		body[b] = {"i": i, "ax": ax, "x": x, "y": ax.cross(x), "len": to.length(), "c": c}
	for m in sk.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null or mi.skin == null: continue
		var low := String(mi.name).to_lower()
		if low.contains("hair") or low.contains("head") or low.contains("eye") or low.contains("lash"): continue
		var sn := mi.skin; var bones := []; var parts := []; var xf := []
		for q in sn.get_bind_count():
			var bi := sn.get_bind_bone(q)
			if bi < 0: bi = sk.find_bone(sn.get_bind_name(q))
			bones.append(bi); parts.append(_part(sk, bi) if bi >= 0 else ""); xf.append(sk.get_bone_global_rest(bi) * sn.get_bind_pose(q) if bi >= 0 else Transform3D())
		for s in mi.mesh.get_surface_count():
			var ar := mi.mesh.surface_get_arrays(s); var vs: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]; var bs = ar[Mesh.ARRAY_BONES]; var ws = ar[Mesh.ARRAY_WEIGHTS]
			if bs == null or vs.is_empty(): continue
			var w: int = bs.size() / vs.size(); var step := maxi(1, vs.size() / 9000)
			for v in range(0, vs.size(), step):
				var bw := 0.0; var bk := 0
				for q in w: if ws[v * w + q] > bw: bw = ws[v * w + q]; bk = bs[v * w + q]
				var p: String = parts[bk]
				if p == "" or bw < 0.5: continue
				var g: Vector3 = (xf[bk] as Transform3D) * vs[v]
				if fore.has(p):
					var fi := sk.find_bone(p); var f0 := sk.get_bone_global_rest(fi).origin; var f1 := sk.get_bone_global_rest(sk.find_bone("hand_" + p.right(1))).origin
					var h := (g - f0).dot((f1 - f0).normalized())
					if h > 0.0: fore[p].append((g - f0 - (f1 - f0).normalized() * h).length())
					continue
				var e: Dictionary = body[p]; var l: Vector3 = sk.get_bone_global_rest(e.i).affine_inverse() * g; var hh := l.dot(e.ax) / float(e.len)
				if hh < -0.05 or hh > 1.05: continue
				var f: Vector3 = l - (e.ax as Vector3) * l.dot(e.ax)
				e.c[int(clampf(hh, 0.0, 0.999) * NH) * NA + int(fposmod(atan2(f.dot(e.y), f.dot(e.x)), TAU) / TAU * NA) % NA].append(f.length())
	for b in body:
		var r := PackedFloat32Array(); r.resize(NH * NA); var all := []
		for q in NH * NA:
			var c: Array = body[b].c[q]; c.sort(); r[q] = c[int(c.size() * 0.75)] if c.size() > 0 else -1.0
			if c.size() > 0: all.append(r[q])
		all.sort(); var md: float = all[all.size() / 2] if all.size() > 0 else 0.0
		for q in NH * NA: if r[q] < 0.0: r[q] = md * 0.9
		body[b].r = r; body[b].erase("c")
	var fr := 0.035
	var fa: Array = fore.lowerarm_l + fore.lowerarm_r; fa.sort()
	if fa.size() > 0: fr = fa[fa.size() / 2]
	tb = {"body": body, "fore": fr}; tables[key] = tb

# the cloth's radius round the bone, there (between the cells, so that nothing jumps)
func _r(e: Dictionary, h: float, an: float) -> float:
	var y := clampf(h * NH - 0.5, 0.0, NH - 1.001); var x := fposmod(an / TAU * NA - 0.5, NA); var y0 := int(y); var x0 := int(x) % NA; var x1 := (x0 + 1) % NA; var r: PackedFloat32Array = e.r
	return lerpf(lerpf(r[y0 * NA + x0], r[y0 * NA + x1], x - int(x)), lerpf(r[(y0 + 1) * NA + x0], r[(y0 + 1) * NA + x1], x - int(x)), y - y0)

func _process_modification():
	var sk := get_skeleton()
	if sk == null or amount <= 0.0 or not sk.is_visible_in_tree(): return
	if arms.is_empty(): _build(sk)
	if tb.is_empty(): return
	var sc := maxf(0.001, sk.global_basis.get_scale().x)
	var ms := Time.get_ticks_msec(); var fresh := ms - last_ms > 400; last_ms = ms
	var dt := get_process_delta_time(); var kk := 1.0 if fresh else 1.0 - exp(-dt * 12.0)
	var inv := {}; var fw := {}
	for b in tb.body: fw[b] = sk.get_bone_global_pose(tb.body[b].i); inv[b] = (fw[b] as Transform3D).affine_inverse()
	for a in arms:
		var g1 := sk.get_bone_global_pose(a.ua); var g2 := sk.get_bone_global_pose(a.la); var g3 := sk.get_bone_global_pose(a.ha)
		var S := g1.origin; var E := g2.origin; var W := g3.origin
		var K: Vector3 = sk.get_bone_global_pose(a.k).origin - W if a.k >= 0 else Vector3.ZERO
		var l1 := S.distance_to(E); var l2 := E.distance_to(W); var w := W; var e := E; var pole := E
		for it in 6:
			var worst := 0.0; var push := Vector3.ZERO; var wq := 1.0
			for q in [[0.08, 0.0, tb.fore], [0.25, 0.0, tb.fore], [0.45, 0.0, tb.fore], [0.7, 0.0, tb.fore], [0.95, 0.0, float(tb.fore) * 0.85], [1.0, 0.8, 0.016 / sc], [1.0, 1.6, 0.012 / sc]]:
				var p: Vector3 = e.lerp(w, q[0]) + K * float(q[1])
				for b in tb.body:
					var bd: Dictionary = tb.body[b]; var l: Vector3 = (inv[b] as Transform3D) * p; var h: float = l.dot(bd.ax) / float(bd.len)
					if h < -0.15 or h > 1.15: continue
					var f: Vector3 = l - (bd.ax as Vector3) * l.dot(bd.ax); var r := f.length()
					if r < 0.004: continue
					var dp: float = (_r(bd, h, atan2(f.dot(bd.y), f.dot(bd.x))) + float(q[2]) - TOUCH / sc - r) * smoothstep(-0.15, 0.05, h) * (1.0 - smoothstep(0.95, 1.15, h))
					if dp > worst: worst = dp; wq = float(q[0]); push = (fw[b] as Transform3D).basis.orthonormalized() * (f / r) * dp
			if worst < 0.001: break
			# an elbow that rests on a thigh (sitting, leaning forward): it swings out round the line shoulder-wrist, and what
			# that cannot give is lifted at the wrist's end too
			if wq < 0.5: pole += push / (1.0 - wq)
			w += push / maxf(0.5, wq) if wq >= 0.4 else push * 0.35
			if (w - W).length() > FAR / sc: w = W + (w - W).normalized() * FAR / sc
			if (pole - E).length() > FAR / sc: pole = E + (pole - E).normalized() * FAR / sc
			e = _elbow(S, pole, w, l1, l2)
		a.off = (a.off as Vector3).lerp(w - W, kk); a.pole = (a.pole as Vector3).lerp(pole - E, kk)
		if (a.off as Vector3).length() + (a.pole as Vector3).length() < 0.0008: continue
		w = W + (a.off as Vector3) * amount; e = _elbow(S, E + (a.pole as Vector3) * amount, w, l1, l2)
		var hd := (w - e).normalized()
		sk.set_bone_global_pose(a.ua, Transform3D(Basis(Quaternion((E - S).normalized(), (e - S).normalized())) * g1.basis, S))
		g2 = sk.get_bone_global_pose(a.la)
		var W2 := sk.get_bone_global_pose(a.ha).origin
		sk.set_bone_global_pose(a.la, Transform3D(Basis(Quaternion((W2 - g2.origin).normalized(), hd)) * g2.basis, g2.origin))
		sk.set_bone_global_pose(a.ha, Transform3D(g3.basis, sk.get_bone_global_pose(a.ha).origin))   # the hand keeps its way

func _elbow(S: Vector3, E: Vector3, w: Vector3, l1: float, l2: float) -> Vector3:
	var n := w - S; var d := clampf(n.length(), absf(l1 - l2) + 0.004, l1 + l2 - 0.003); n = n.normalized()
	var a := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d); var pl := E - S; pl -= n * pl.dot(n)
	return S + n * a + (pl.normalized() if pl.length() > 0.001 else Vector3.DOWN) * sqrt(maxf(l1 * l1 - a * a, 0.0))
