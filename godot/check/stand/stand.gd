extends Node
# 人の立ち位置の検査（2026-12-23、ユーザー「38庭に人が立つところ、車にめり込んでない？」「立ち位置…で齟齬がないか全体を点検」）
# 自動の通しを回しながら、見えている人の骨の位置を1秒ごとに測る。家の形（三角形）は、ゲームとは別の物理の空間に写して当てる
# （ゲームの当たり判定には触らない）。1人1行：STAND t 章 時刻 誰 x y z（間取りの座標） gap=足もとの地面からの高さ hit=体の芯が突き抜けた物
#   near=体のまわりに食い込んだ物 with=重なった人 seen=画に入っているか（0 いない 1 入っている 2 さえぎられている）
const SEGS := [["pelvis", "spine_03"], ["spine_03", "neck_01"], ["neck_01", "head"], ["thigh_l", "calf_l"], ["calf_l", "foot_l"], ["thigh_r", "calf_r"], ["calf_r", "foot_r"],
	["upperarm_l", "lowerarm_l"], ["lowerarm_l", "hand_l"], ["upperarm_r", "lowerarm_r"], ["lowerarm_r", "hand_r"]]
const LOW := ["ball_l", "ball_r", "foot_l", "foot_r", "pelvis", "head", "hand_l", "hand_r", "calf_l", "calf_r"]
const SKIP := ["ext_sugi", "sugi", "grass", "leaf", "rain", "cloud", "shiori"]
var space: RID; var bodies := {}; var rid_of := {}; var pose := {}; var every := 1.0; var t := 0.0; var nxt := 0.0; var scan := 0.0; var scene: Node
var ball := SphereShape3D.new()

func _ready():
	process_mode = PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--stand="): every = float(a.substr(8))
		if a.begins_with("--sbones="): bones_of = a.substr(9)
		if a.begins_with("--sprobet="): probe_t = float(a.substr(10))
		if a.begins_with("--sprobe="): probe.append(a.substr(9).split_floats(","))
	space = PhysicsServer3D.space_create(); PhysicsServer3D.space_set_active(space, true)

func _rigged(n: Node) -> bool:
	var p := n
	while p:
		if p is Skeleton3D or p.has_node("AnimationPlayer") and p.find_children("*", "Skeleton3D", true, false).size() > 0 and p.get_parent() != null and p != get_tree().current_scene and String(p.name).length() < 24 and p.get_child_count() < 6: return true
		p = p.get_parent()
	return false

func _scan():
	for id in bodies.keys():
		if not is_instance_id_valid(id): PhysicsServer3D.free_rid(bodies[id].rid); rid_of.erase(bodies[id].rid); bodies.erase(id)
	for m in get_tree().root.find_children("*", "MeshInstance3D", true, false):
		var id: int = m.get_instance_id()
		if bodies.has(id) or m.mesh == null or m.has_meta("stand_no"): continue
		var low := String(m.name).to_lower(); var no := false
		for s in SKIP: if low.contains(s): no = true
		if no or m.skin != null or _rigged(m) or m.mesh.get_aabb().size.length() * m.global_basis.get_scale().x < 0.12: m.set_meta("stand_no", 1); continue
		if not m.is_visible_in_tree(): continue
		var sh: Shape3D = m.mesh.create_trimesh_shape()
		if sh == null: m.set_meta("stand_no", 1); continue
		var b := PhysicsServer3D.body_create(); PhysicsServer3D.body_set_mode(b, PhysicsServer3D.BODY_MODE_STATIC); PhysicsServer3D.body_set_space(b, space)
		PhysicsServer3D.body_add_shape(b, sh.get_rid()); PhysicsServer3D.body_set_state(b, PhysicsServer3D.BODY_STATE_TRANSFORM, m.global_transform)
		bodies[id] = {"rid": b, "sh": sh, "m": m, "xf": m.global_transform, "vis": true}; rid_of[b] = m

func _keep(sk: Skeleton3D):
	var d := {}
	for i in sk.get_bone_count(): d[sk.get_bone_name(i)] = sk.global_transform * sk.get_bone_global_pose(i).origin
	pose[sk.get_instance_id()] = d

func _who(sk: Node) -> String:
	var p := sk; var s := ""
	while p and p != get_tree().root:
		var l := String(p.name).to_lower()
		for k in ["mio", "natsuki", "kiryu", "taiga", "makoto", "yota", "youta", "police", "keisatsu"]: if l.contains(k): return k
		s = String(p.name); p = p.get_parent()
	return "?%s" % sk.get_parent().name

func _ray(st: PhysicsDirectSpaceState3D, a: Vector3, b: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a, b); q.hit_back_faces = true; return st.intersect_ray(q)
func _nm(h: Dictionary) -> String:
	var m = rid_of.get(h.rid); return String(m.name) if m and is_instance_valid(m) else "?"

# --sprobe=x,y,r[,z]: the heights (cm) of what lies under z (1.0 m) round a plan point, every 5 cm, and the names of it
var probe := []; var probe_t := 6.0   # --sprobet=N: when
var bones_of := ""   # --sbones=makoto: each low bone's height over what is under it, and where it is
func _probe(st: PhysicsDirectSpaceState3D, p: PackedFloat64Array):
	var z: float = p[3] if p.size() > 3 else 1.0; var names := {}
	print("PROBE %s  x %.2f..%.2f across, y %.2f.. down" % [p, p[0] - p[2], p[0] + p[2], p[1] - p[2]])
	var y: float = p[1] - p[2]
	while y <= p[1] + p[2] + 0.001:
		var row := "PROBE %5.2f |" % y; var x: float = p[0] - p[2]
		while x <= p[0] + p[2] + 0.001:
			var h := _ray(st, Vector3(x - 4.8, z, y - 6.3), Vector3(x - 4.8, z - 5.0, y - 6.3))
			row += "    ." if h.is_empty() else "%5d" % roundi(h.position.y * 100.0)
			if h: names[_nm(h) if not _nm(h).begins_with("@") else "%s in %s %s" % [_nm(h), (rid_of[h.rid] as Node).get_parent().name, (rid_of[h.rid] as MeshInstance3D).get_aabb().size]] = 1
			x += 0.05
		print(row); y += 0.05
	print("PROBE ", names.keys())

func _physics_process(_dt):
	if get_tree().current_scene == null: return
	t += _dt
	if get_tree().current_scene != scene: scene = get_tree().current_scene; scan = 0.0
	if t < nxt: return
	nxt = t + every
	if t >= scan: scan = t + 4.0; _scan()
	for id in bodies:
		if not is_instance_id_valid(id): continue
		var o: Dictionary = bodies[id]; var m: MeshInstance3D = o.m
		if not m.is_inside_tree(): continue
		var v := m.is_visible_in_tree()
		if v != o.vis: o.vis = v; PhysicsServer3D.body_set_collision_layer(o.rid, 1 if v else 0)
		if v and m.global_transform != o.xf: o.xf = m.global_transform; PhysicsServer3D.body_set_state(o.rid, PhysicsServer3D.BODY_STATE_TRANSFORM, o.xf)
	var st := PhysicsServer3D.space_get_direct_state(space)
	if st == null: return
	if t > probe_t: for p in probe: _probe(st, p)
	if t > probe_t and not probe.is_empty(): get_tree().quit(); return
	var cam := get_viewport().get_camera_3d(); var all := []
	for sk in get_tree().root.find_children("*", "Skeleton3D", true, false):
		if not sk.has_meta("stand"): sk.set_meta("stand", 1); sk.skeleton_updated.connect(_keep.bind(sk)); continue
		if not sk.is_visible_in_tree() or not pose.has(sk.get_instance_id()): continue
		var P: Dictionary = pose[sk.get_instance_id()]
		if P.has("pelvis"):
			var shown := false
			for m in sk.find_children("*", "MeshInstance3D", true, false): if m.is_visible_in_tree(): shown = true
			if shown: all.append([_who(sk), P])
	var main = scene.get_child(0) if scene.get_child_count() > 0 else scene
	var ch := "?"; var tm := ""
	for c in [scene] + scene.get_children():
		if "play" in c: ch = String(c.play); var M = c.get_script(); tm = String(M.TIME) if M and "TIME" in M else ""; break
	for e in all:
		var P: Dictionary = e[1]; var hits := {}; var near := {}; var wth := {}
		for s in SEGS:
			if not (P.has(s[0]) and P.has(s[1])): continue
			var h := _ray(st, P[s[0]], P[s[1]])
			if h: hits[s[0] + ">" + _nm(h)] = 1
		for b in [["pelvis", 0.09], ["spine_03", 0.10], ["head", 0.08]]:
			if not P.has(b[0]): continue
			ball.radius = b[1]; var q := PhysicsShapeQueryParameters3D.new(); q.shape = ball; q.transform = Transform3D(Basis(), P[b[0]])
			for h in st.intersect_shape(q, 4): near[b[0] + ">" + _nm(h)] = 1
		var gap := 99.0; var on := ""; var bl := ""
		for b in LOW:
			if not P.has(b): continue
			var h := _ray(st, P[b] + Vector3(0, 0.25, 0), P[b] - Vector3(0, 4, 0))
			if h and str(e[0]) == bones_of: bl += " %s=%.2f(%.2f,%.2f,%.2f)" % [b, P[b].y - h.position.y, P[b].x + 4.8, P[b].z + 6.3, P[b].y]
			if h and P[b].y - h.position.y < gap: gap = P[b].y - h.position.y; on = b + ">" + _nm(h)
		for e2 in all:
			if is_same(e2, e): continue
			var P2: Dictionary = e2[1]; var best := 9.0; var bs := ""
			for s in SEGS:
				for s2 in SEGS:
					if not (P.has(s[0]) and P.has(s[1]) and P2.has(s2[0]) and P2.has(s2[1])): continue
					var c2 := Geometry3D.get_closest_points_between_segments(P[s[0]], P[s[1]], P2[s2[0]], P2[s2[1]]); var d: float = c2[0].distance_to(c2[1])
					var core := int(s[0] in ["pelvis", "spine_03", "neck_01"]) + int(s2[0] in ["pelvis", "spine_03", "neck_01"])
					d -= [0.08, 0.14, 0.24][core]
					if d < best: best = d; bs = s[0] + "/" + s2[0]
			if best < 0.0: wth["%s:%s:%.2f" % [e2[0], bs, best]] = 1
		var seen := 0; var far := -1.0
		if cam and P.has("spine_03"):
			far = cam.global_position.distance_to(P.spine_03)
			for b in ["head", "spine_03", "pelvis"]:
				if cam.is_position_in_frustum(P[b]):
					var h := _ray(st, cam.global_position, P[b]); seen = 1 if h.is_empty() or h.position.distance_to(P[b]) < 0.2 or _nm(h).to_lower().contains("glass") else maxi(seen, 2)
					if seen == 1: break
		var c: Vector3 = P.pelvis
		print("STAND %.1f %s %s %s %.2f %.2f %.2f gap=%.3f(%s) far=%.1f seen=%d hit=%s near=%s with=%s" % [t, ch, tm, e[0], c.x + 4.8, c.z + 6.3, c.y, gap, on, far, seen, ",".join(hits.keys()), ",".join(near.keys()), ",".join(wth.keys())])
		if bl != "": print("BONES %.1f %s%s" % [t, e[0], bl])
