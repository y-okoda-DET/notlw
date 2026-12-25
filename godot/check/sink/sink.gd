extends Node
# 腕・手が自分の体（服）にめり込んでいないかの検査（2026-12-25、ユーザー、試作360 #1「腕が身体（服）にめり込んでる ※これ系の事象、他で起こっていないか総点検」）。
# 自動の通しを回しながら、見えている人ごとに測る。胴（pelvis〜spine_03）と太ももは、服の表面の点から「骨のまわりの半径の表」（高さ6×向き16）を
# 一度だけ作り、ひじから先の表面の点が、その半径より内側に何 cm 入ったかを見る。
# 1人1行：SINK t 章 誰 側 部位 frac=1.5cm より深く入った点の割合 deep=いちばん深い所(cm) in=どの骨の中か x z（間取り） seen=画に入っているか
const BODY := {"pelvis": "spine_01", "spine_01": "spine_02", "spine_02": "spine_03", "spine_03": "neck_01", "thigh_l": "calf_l", "thigh_r": "calf_r"}
const ARM := ["lowerarm", "hand"]
const NH := 6
const NA := 16
var info := {}; var pose := {}; var t := 0.0; var nxt := 0.0; var every := 1.0; var scan := 0.0

func _ready():
	process_mode = PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args(): if a.begins_with("--sink="): every = float(a.substr(7))

func _part(sk: Skeleton3D, bi: int) -> String:   # the finger bones count as the hand, the twist bones as their arm
	var i := bi
	while i >= 0:
		var n := sk.get_bone_name(i)
		if BODY.has(n) or n in ["lowerarm_l", "lowerarm_r", "hand_l", "hand_r"]: return n
		if n.begins_with("upperarm") or n.begins_with("clavicle") or n.begins_with("calf") or n.begins_with("neck") or n.begins_with("head"): return ""
		i = sk.get_bone_parent(i)
	return ""

func _build(sk: Skeleton3D) -> Dictionary:
	var body := {}; var arm := {}
	for b in BODY:
		var i := sk.find_bone(b); var j := sk.find_bone(BODY[b])
		if i < 0 or j < 0: return {}
		var to: Vector3 = (sk.get_bone_global_rest(i).affine_inverse() * sk.get_bone_global_rest(j)).origin
		var ax := to.normalized(); var x := ax.cross(Vector3.FORWARD if absf(ax.z) < 0.8 else Vector3.RIGHT).normalized()
		var r := []; r.resize(NH * NA); r.fill(0.0)
		body[b] = {"i": i, "ax": ax, "x": x, "y": ax.cross(x), "len": to.length(), "r": r}
	for m in sk.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null or mi.skin == null: continue
		var low := String(mi.name).to_lower()
		if low.contains("hair") or low.contains("head") or low.contains("eye") or low.contains("lash"): continue
		var sn := mi.skin; var bones := []; var parts := []
		for k in sn.get_bind_count():
			var bi := sn.get_bind_bone(k)
			if bi < 0: bi = sk.find_bone(sn.get_bind_name(k))
			bones.append(bi); parts.append(_part(sk, bi) if bi >= 0 else "")
		for s in mi.mesh.get_surface_count():
			var ar := mi.mesh.surface_get_arrays(s); var vs: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]; var bs = ar[Mesh.ARRAY_BONES]; var ws = ar[Mesh.ARRAY_WEIGHTS]
			if bs == null or vs.is_empty(): continue
			var w: int = bs.size() / vs.size(); var step := maxi(1, vs.size() / 40000)
			for v in range(0, vs.size(), step):
				var bw := 0.0; var bk := 0
				for q in w: if ws[v * w + q] > bw: bw = ws[v * w + q]; bk = bs[v * w + q]
				var p: String = parts[bk]
				if p == "" or bw < 0.5: continue
				var g: Vector3 = sk.get_bone_global_rest(bones[bk]) * (sn.get_bind_pose(bk) * vs[v])   # in the skeleton, at rest
				if BODY.has(p):
					var e: Dictionary = body[p]; var l: Vector3 = sk.get_bone_global_rest(e.i).affine_inverse() * g
					var h := l.dot(e.ax) / float(e.len)
					if h < -0.05 or h > 1.05: continue
					var c := _cell(e, l, clampf(h, 0.0, 0.999)); e.r[c[0]] = maxf(e.r[c[0]], c[1])
				else:
					if not arm.has(p): arm[p] = {"i": sk.find_bone(p), "v": []}
					arm[p].v.append(sk.get_bone_global_rest(arm[p].i).affine_inverse() * g)
	for p in arm:
		var a: Array = arm[p].v; var out := []; var st := maxi(1, a.size() / 90)
		for k in range(0, a.size(), st): out.append(a[k])
		arm[p].v = out
	return {"body": body, "arm": arm}

func _cell(e: Dictionary, l: Vector3, h: float) -> Array:
	var f: Vector3 = l - (e.ax as Vector3) * l.dot(e.ax)
	return [int(h * NH) * NA + int(fposmod(atan2(f.dot(e.y), f.dot(e.x)), TAU) / TAU * NA) % NA, f.length()]

func _keep(sk: Skeleton3D):
	var d := {}
	for i in sk.get_bone_count(): d[i] = sk.global_transform * sk.get_bone_global_pose(i)
	pose[sk.get_instance_id()] = d

func _who(sk: Node) -> String:
	var p := sk
	while p and p != get_tree().root:
		var l := String(p.name).to_lower()
		for k in ["mio", "natsuki", "kiryu", "kikite", "taiga", "makoto", "yota", "youta", "police", "keisatsu"]: if l.contains(k): return k
		p = p.get_parent()
	return "?%s" % sk.get_parent().name

func _process(dt: float):
	t += dt; scan -= dt
	if scan <= 0.0:
		scan = 3.0
		for sk in get_tree().root.find_children("*", "Skeleton3D", true, false):
			if sk.has_meta("sink") or sk.get_bone_count() < 20: continue
			sk.set_meta("sink", 1); var d := _build(sk)
			if d.is_empty() or (d.arm as Dictionary).is_empty(): continue
			info[sk.get_instance_id()] = d; (sk as Skeleton3D).skeleton_updated.connect(_keep.bind(sk))
	if t < nxt: return
	nxt = t + every
	var cam := get_viewport().get_camera_3d(); var sc := get_tree().current_scene
	for id in info.keys():
		if not is_instance_id_valid(id): info.erase(id); pose.erase(id); continue
		var sk: Skeleton3D = instance_from_id(id)
		if not sk.is_visible_in_tree() or not pose.has(id): continue
		var ps: Dictionary = pose[id]; var d: Dictionary = info[id]; var k := sk.global_basis.get_scale().x
		for p in d.arm:
			var a: Dictionary = d.arm[p]; var n := 0; var deep := 0.0; var where := ""; var sd: String = String(p).right(1)
			for v in a.v:
				var g: Vector3 = (ps[a.i] as Transform3D) * v; var best := 0.0; var bn := ""
				for b in d.body:
					var e: Dictionary = d.body[b]; var l: Vector3 = (ps[e.i] as Transform3D).affine_inverse() * g; var h := l.dot(e.ax) / float(e.len)
					if h < 0.0 or h > 1.0: continue
					var c := _cell(e, l, minf(h, 0.999)); var dp: float = (float(e.r[c[0]]) - float(c[1])) * k
					if dp > best: best = dp; bn = b
				if best > 0.015: n += 1
				if best > deep: deep = best; where = bn
			var fr := float(n) / maxf(1.0, a.v.size())
			if fr < 0.08: continue
			var o: Vector3 = (ps[a.i] as Transform3D).origin
			var seen := 1 if cam and cam.is_position_in_frustum(o) and cam.global_position.distance_to(o) < 14.0 else 0
			var pl := ""
			for q in OS.get_cmdline_user_args(): if q.begins_with("--play="): pl = q.substr(7)
			print("SINK %.1f %s %s %s frac=%.2f deep=%.1f in=%s x=%.2f z=%.2f d=%.1f seen=%d" % [t, pl, _who(sk), p, fr, deep * 100.0, where, o.x + 4.8, o.z + 6.3, cam.global_position.distance_to(o) if cam else -1.0, seen])
