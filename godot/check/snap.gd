extends Node
# 自動の通しの途中で、決めた所で画を撮る（snap.sh が重ねたプロジェクトの boot.gd に足す）。撮らない間は 3D を描かない（窓の大きさはそのまま。字の大きさが窓で決まるので）。
# 撮り終えたら止まる。
#   --snaps=<file>   1行に1枚：「名前 いつ [+待つ秒] [x y 目の高さ yaw pitch]」
#     いつ：数字なら、ゲームを始めてからの秒（--fixed-fps の刻み）。@ で始めれば、その式が真になったとき（空白なしで書く）。
#           式の中では m＝main、s＝main.story、st＝いまの場面が始まってからの秒。例 @m.play=="h21"&&st>20、@s.hs==5
#     x y は間取りの座標（plan）、yaw・pitch は度（Godot の向き）。座標がなければ主人公の目で撮る。
#   --snapdir=<dir>  png を書く所
#   near を足すと、目の前 0.5m のまわり 0.6m にある物の名前と箱を出す（画に入った物の正体を調べる）。
#   ray=x,y（画の割合）を足すと、その点の先にある物の名前を近い順に出す。
#   tape を足すと、ray= はテープの中のカメラから。
#   pose=<人> を足すと、その人の骨の形（modifier を当てた後）を <dir>/<名前>.pose に書く（godot/check/armpose.py で測る。腕だけの確認台でも読める）。
#   clean を足すと網点なし・明かりつき、dist=<m> で look= の距離。
# 5秒ごとに SNAPCLK を出す。
var shots := []; var t := 0.0; var i := 0; var hold := -1; var dir := "/tmp"
var cam: Camera3D; var prev: Camera3D; var prev_t := Transform3D(); var prev_fov := 75.0
var full := Vector2i(960, 540)
var lamp: OmniLight3D
var rolling := ""; var roll_n := 0; var roll_t := 0.0
var cur_main: Node; var st := 0.0; var wait := -1.0
func _ready():
	process_mode = PROCESS_MODE_ALWAYS
	process_priority = 100000   # after the player's own camera work: our camera is the one drawn
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--snaps="):
			for l in FileAccess.get_file_as_string(a.substr(8)).split("\n"):
				var w := l.strip_edges().split(" ", false)
				if w.size() >= 2 and not w[0].begins_with("#"): shots.append(w)
		if a.begins_with("--snapdir="): dir = a.substr(10)
	for w in shots: if "jerk" in w: jk_on = true
	full = get_window().size
	_small(true)

var small := false
var jk_v := {}
var jk_t := {}
var shown := true   # the window's viewport is drawn
func _subs():   # the small screens too (a camera's finder, a monitor): the scene drawn again for each kept the runs slow
	for v in get_tree().root.find_children("*", "SubViewport", true, false):
		(v as SubViewport).disable_3d = small
		if not small and v.has_meta("snapoff"): v.remove_meta("snapoff"); RenderingServer.viewport_set_active((v as SubViewport).get_viewport_rid(), true)

# item=<鍵>：主人公を、その物の前（1.0m、空いている向き）に立たせて向ける。名前の札が出るか、その物が見えるかを撮る（+0.8 を付ける）
var placed := {}
func _key(on: bool):   # press=E：Ｅを 0.3 秒押す（話の途中で押せるか、など）
	var e := InputEventKey.new(); e.keycode = KEY_E; e.physical_keycode = KEY_E; e.pressed = on; Input.parse_input_event(e)
var stick := []   # 撮るまで、向きと場所をこのまま保つ（場面の側が主人公を向け直すことがある）
func _at_item(k: String):
	var st0 = _main().story; var pos = null
	if "up_items" in st0 and st0.up_items.has(k): pos = st0.up_items[k].pos
	elif "items" in st0 and st0.items is Dictionary and st0.items.has(k): pos = st0.items[k].pos
	if pos == null and "targets" in st0:
		for q in st0.targets: if q.k == k: pos = q.pos
	if pos == null and "gaps" in st0:
		for q in st0.gaps: if q.key == k: pos = q.at
	if pos == null: print("SNAPITEM %s: none" % k); return
	var pl: CharacterBody3D = st0.player; var sp := pl.get_world_3d().direct_space_state; var fl := 0.0
	for f in [-2.6, 0.0, 2.75]: if pos.y > f - 0.05: fl = f
	for d in [1.0, 1.25, 0.8, 1.5]:
		for j in 16:
			var a := TAU * j / 16.0; var at := Vector3(pos.x + cos(a) * d, fl + 0.02, pos.z + sin(a) * d)
			if at.x + 4.8 > 9.8 or at.x + 4.8 < 0.1 or at.z + 6.3 < 0.1 or at.z + 6.3 > 7.9: continue   # 家の中だけ
			var sh := CapsuleShape3D.new(); sh.radius = 0.19; sh.height = 1.4
			var q := PhysicsShapeQueryParameters3D.new(); q.shape = sh; q.transform = Transform3D(Basis(), at + Vector3(0, 0.9, 0)); q.exclude = [pl.get_rid()]
			if not sp.intersect_shape(q, 1).is_empty(): continue
			var eye := at + Vector3(0, 1.5, 0); var to: Vector3 = pos - eye
			var rq := PhysicsRayQueryParameters3D.create(eye, pos - to.normalized() * 0.4); rq.exclude = [pl.get_rid()]
			if not sp.intersect_ray(rq).is_empty() or not _main().own_side(k, eye, pos): continue
			var fq := PhysicsRayQueryParameters3D.create(at + Vector3(0, 0.6, 0), at - Vector3(0, 0.3, 0)); fq.exclude = [pl.get_rid()]
			if sp.intersect_ray(fq).is_empty(): continue
			pl.global_position = at; pl.yaw = atan2(-to.x, -to.z); pl.pitch = asin(to.normalized().y); pl.velocity = Vector3.ZERO; stick = [pl, at, pl.yaw, pl.pitch]
			print("SNAPITEM %s at plan(%.2f, %.2f)" % [k, at.x + 4.8, at.z + 6.3]); return
	print("SNAPITEM %s: nowhere to stand" % k)

func _small(on: bool):
	get_viewport().disable_3d = on; small = on; _subs()
	# the window keeps its size: story.gd sizes its type by the window when a scene starts (u), so a small window made the lines unreadable


func _main() -> Node:
	var c := get_tree().current_scene
	if c == null: return null
	if "story" in c or "ppl" in c: return c   # （ppl：証言の部屋 interview.gd）
	for n in c.get_children():
		if "story" in n or "ppl" in n: return n
	return null

#   --facesweep  通しの間、主人公の目から顔が見えている人を、人ごとに 20 秒おき（1章で 8 枚まで）に撮る。名前は <番号>_<章>_<人>。
#                log の SWEEP の行に、顔の場所（画の割合）と半分の高さ。夜の顔が白く抜けていないかを一度に見る（2026-12-31）
var sweep := "--facesweep" in OS.get_cmdline_user_args()
var sw_t := 0.0; var sw_n := {}; var sw_last := {}; var sw_i := 0
func _sweep(m: Node, dt: float):
	sw_t += dt
	if sw_t < 0.5 or m == null or not ("S" in m): return
	sw_t = 0.0
	var cn := get_viewport().get_camera_3d()
	if cn == null: return
	for who in ["taiga", "kiryu", "natsuki", "makoto", "mio", "yota"]:
		var key := "%s_%s" % [str(m.get("play")), who]
		if int(sw_n.get(key, 0)) >= 8 or t - float(sw_last.get(key, -99.0)) < 20.0: continue
		var at := _head_of(m, who)
		if at == Vector3.INF: continue
		var d := cn.global_position.distance_to(at)
		if d < 0.5 or d > 4.5: continue
		var sk: Skeleton3D
		for q: Skeleton3D in m.S[who + "_node"].find_children("*", "Skeleton3D", true, false): if q.find_bone("head") >= 0 and q.is_visible_in_tree(): sk = q; break
		var bi := sk.find_bone("head")
		var turn := (sk.global_transform * sk.get_bone_global_pose(bi)).basis.orthonormalized() * sk.get_bone_global_rest(bi).basis.orthonormalized().inverse()
		if turn.z.dot((cn.global_position - at).normalized()) < 0.35: continue
		var rq := PhysicsRayQueryParameters3D.create(cn.global_position, at); rq.hit_from_inside = false
		if m.get("player") is CollisionObject3D: rq.exclude = [(m.get("player") as CollisionObject3D).get_rid()]
		var h := cn.get_world_3d().direct_space_state.intersect_ray(rq)
		if not h.is_empty() and (h.position as Vector3).distance_to(at) > 0.35: continue
		sw_n[key] = int(sw_n.get(key, 0)) + 1; sw_last[key] = t; sw_i += 1
		var r0 := 0.145 / (2.0 * d * tan(deg_to_rad(cn.fov) * 0.5))
		print("SWEEP %03d_%s d=%.2f r=%.3f st=%.1f" % [sw_i, key, d, r0, st])
		shots.append(["%03d_%s" % [sw_i, key], "0", "aim=" + who]); return

func _coords(w: Array) -> Array:
	var r := []
	for k in range(2, w.size()):
		if String(w[k]).is_valid_float() and not String(w[k]).begins_with("+"): r.append(float(w[k]))   # +秒 は待つ秒（座標ではない）
	return r

# do=式：いつ が真になったとき一度だけ動かす（主人公を置く、自動の歩きを止めるなど）。Expression の && は両側を必ず計算するので、
# いつ の式の中に set を書くと、まだ真でないうちから毎コマ動いてしまう。;; で区切って続けて書ける
func _run_do(q: String):
	var m := _main()
	for ex in q.split(";;"):
		var e := Expression.new()
		if e.parse(ex, ["m", "s", "st"]) != OK: print("SNAP bad do ", ex); continue
		e.execute([m, m.get("story"), st], null, true)

func _due(w: Array) -> bool:
	var when := String(w[1])
	if not when.begins_with("@"): return t >= float(when)
	var m := _main()
	if m == null: return false
	var e := Expression.new()
	if e.parse(when.substr(1), ["m", "s", "st"]) != OK: print("SNAP bad ", when); return false
	var v = e.execute([m, m.get("story"), st], null, false)
	return not e.has_execute_failed() and bool(v)

var slow_ms := -1.0; var slow_u := 0
func _slow():   # --slow=ミリ秒：それより長くかかったコマを、場面の秒と一緒に出す（固まる所を探す。HEADLESS=1 と使う）
	if slow_ms < 0.0:
		slow_ms = 0.0
		for a in OS.get_cmdline_user_args(): if a.begins_with("--slow="): slow_ms = float(a.substr(7))
	var n := Time.get_ticks_usec()
	if slow_ms > 0.0 and slow_u > 0 and (n - slow_u) / 1000.0 > slow_ms:
		var m := _main(); var s0 = m.get("story") if m else null
		print("SLOW %.0f ms st=%.2f %s" % [(n - slow_u) / 1000.0, st, str(s0.get("t_now")) if s0 is Object and "t_now" in s0 else ""])
	slow_u = n

func _process(dt: float):
	_slow()
	if int((t + dt) / 5.0) != int(t / 5.0): print("SNAPCLK %.1f drawn %d of %d, %.0fs" % [t + dt, Engine.get_frames_drawn(), Engine.get_process_frames(), Time.get_ticks_msec() / 1000.0])
	t += dt
	if small and Engine.get_process_frames() % 24 == 0: _subs()
	# between the pictures the window's viewport is not drawn at all: its lines, cards and print alone took 0.2 s a frame here
	if shown == small: shown = not small; RenderingServer.viewport_set_active(get_tree().root.get_viewport_rid(), shown)
	if small and Engine.get_process_frames() % 24 == 0:
		for v in get_tree().root.find_children("*", "SubViewport", true, false): 
			if not v.has_meta("snapoff"): v.set_meta("snapoff", 1); RenderingServer.viewport_set_active((v as SubViewport).get_viewport_rid(), false)
	# roll=秒：その行の「いつ」から、毎コマを <名前>_0000.jpg … に撮る（短い動画用。24コマ／秒）。撮り終えたら終わる
	if rolling != "":
		if roll_n >= 0: get_viewport().get_texture().get_image().save_jpg("%s/%s_%04d.jpg" % [dir, rolling, roll_n], 0.96)
		roll_n += 1; roll_t -= dt
		if roll_t <= 0.0: print("SNAP roll end"); get_tree().quit()
		return
	if stick and is_instance_valid(stick[0]):
		if i < shots.size() and " item=" in " " + " ".join(PackedStringArray(shots[i])):
			var off: float = absf(wrapf(stick[0].yaw - stick[2], -PI, PI)) + absf(stick[0].pitch - stick[3]) + stick[0].global_position.distance_to(stick[1])
			if off > 0.3 and not placed.has("off%d" % i): placed["off%d" % i] = 1; print("SNAPITEM moved by the scene: %.2f" % off)
			for dk in ["demo3", "demo5", "demo6", "demo_on"]:   # 自動の歩きを止める
				if dk in _main().story: _main().story.set(dk, false)
			stick[0].auto_path = []; stick[0].global_position = stick[1]; stick[0].yaw = stick[2]; stick[0].pitch = stick[3]; stick[0].velocity = Vector3.ZERO
		else: stick = []
	if i < shots.size() and _due(shots[i]):
		for wr in shots[i]:
			if String(wr).begins_with("item=") and not placed.has(shots[i][0]): placed[shots[i][0]] = 1; _at_item(String(wr).substr(5))
			if wr == "press=E" and not placed.has("press%d" % i): placed["press%d" % i] = 1; print("SNAP press E, mode %s" % str(_main().story.get("mode"))); _key(true); get_tree().create_timer(0.3).timeout.connect(_key.bind(false))
			if wr == "lamps" and not placed.has("lamps"):   # lamps：灯りの笠（lampshade_*）が光っているか、その灯りの強さ
				placed["lamps"] = 1
				for lm: MeshInstance3D in _main().S.env_node.find_children("lampshade_*", "MeshInstance3D", true, false):
					var mt = lm.get_active_material(0); var kk := String(lm.name).substr(10); var li = _main().lights.get(kk)
					if kk.begins_with("lantern_"):
						for bo in _main().S.env_node.find_children("*lantern*body*", "MeshInstance3D", true, false):
							var bb: AABB = bo.global_transform * bo.get_aabb()
							if bb.grow(0.3).intersects(lm.global_transform * lm.get_aabb()): print("SNAPBODY ", bo.name, " ", bb, " vis ", bo.is_visible_in_tree(), " layers ", lm.layers, " ", bo.layers)
					print("SNAPLAMP %s vis=%s emi=%s x%.2f tex=%s light=%s" % [kk, lm.is_visible_in_tree(), mt.get("emission_enabled"), float(mt.get("emission_energy_multiplier")) if mt is BaseMaterial3D else -1.0, mt.get("emission_texture"), str(lm.global_transform * lm.get_aabb()) + str(mt.emission) + str(li.visible) + " %.2f spec %.2f" % [li.light_energy, li.light_specular] if li else "none"])
			if String(wr).begins_with("roll="): rolling = shots[i][0]; roll_t = float(String(wr).substr(5)); roll_n = -10; _small(false); RenderingServer.viewport_set_active(get_tree().root.get_viewport_rid(), true); shown = true; print("SNAP roll st=%.2f" % st); return
	if i < shots.size() and "bones" in shots[i]: _watch()
	if jk_on: _jerk()
	var m := _main()
	if m != cur_main: cur_main = m; st = 0.0
	st += dt
	if sweep and i >= shots.size() and hold < 0: _sweep(m, dt)
	if i >= shots.size():
		if shots.size() > 0 and not sweep: get_tree().quit()
		return
	if hold < 0 and wait < 0.0 and "--snapany" in OS.get_cmdline_user_args():   # --snapany：行の順でなく、来た所から撮る（通しを1回で回し、来なかった行で止まらない）
		for j in range(i, shots.size()):
			if _due(shots[j]): var sw: Array = shots[j]; shots[j] = shots[i]; shots[i] = sw; break
	var w: Array = shots[i]
	if hold >= 0:
		if hold == 0 and "clean" in w and m and m.get("riso"):   # clean：網点を切り、目の横に白い明かりを足す（体の形を見るため。見せる画には使わない）
			m.riso.set_shader_parameter("enabled", 0.0)
			lamp = OmniLight3D.new(); lamp.light_energy = 1.2; lamp.omni_range = 5.0; lamp.shadow_enabled = false; get_tree().root.add_child(lamp)
			lamp.global_position = (cam if cam else get_viewport().get_camera_3d()).global_position + Vector3(0, 0.3, 0)
		if hold == 0 and "raw" in w and m and m.get("riso"):   # raw：網点を切るだけ（明かりは足さない）。刷りの数字も log に出す（同じ画に刷りだけを何通りも試すため）
			var dd := {}
			for p in m.riso.shader.get_shader_uniform_list(): dd[p.name] = m.riso.get_shader_parameter(p.name)
			print("RISO ", var_to_str(dd).replace("\n", " ")); m.riso.set_shader_parameter("enabled", 0.0)
		hold += 1
		if cam:
			cam.make_current()
			if prev and is_instance_valid(prev): prev.global_transform = cam.global_transform; prev.fov = cam.fov
		if hold == 9:
			for k in w: if String(k).begins_with("pose="): _pose_out(String(k).substr(5), "%s/%s.pose" % [dir, w[0]])
		if hold == 10:
			get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, w[0]])
			print("SNAP %s t=%.1f st=%.1f" % [w[0], t, st])
			var mm0 := _main()
			if mm0 and not ("S" in mm0): mm0 = null
			if prev and is_instance_valid(prev): print("SNAPCAM %s plan(%.2f, %.2f) y=%.2f" % [w[0], prev.global_position.x + 4.8, prev.global_position.z + 6.3, prev.global_position.y])
			if "near" in w:
				var cn: Camera3D = cam if cam else get_viewport().get_camera_3d()
				var pc := cn.global_position - cn.global_basis.z * 0.5
				for mi in get_tree().root.find_children("*", "MeshInstance3D", true, false):
					if not mi.is_visible_in_tree() or mi.mesh == null: continue
					var bb: AABB = mi.global_transform * mi.get_aabb()
					if bb.grow(0.35).has_point(pc) and (bb.size.length() < 6.0 or "nearall" in w): print("SNAPNEAR %s %s plan(%.2f, %.2f) y=%.2f size=%s" % [w[0], mi.get_path(), bb.position.x + 4.8, bb.position.z + 6.3, bb.position.y, bb.size])
			for wo in w:   # ray=x,y（画の割合 0〜1）：その点の先にある物を、近い順に（三角まで当てる）
				if not String(wo).begins_with("ray="): continue
				var rv := String(wo).substr(4).split(","); var cr: Camera3D = cam if cam else get_viewport().get_camera_3d()
				if "tape" in w and m.story and "tcam" in m.story: cr = m.story.tcam   # tape：テープの中のカメラから（割合はテープの画の中で）
				var sp := Vector2(float(rv[0]), float(rv[1])) * cr.get_viewport().get_visible_rect().size
				var ro := cr.project_ray_origin(sp); var rd := cr.project_ray_normal(sp); var hits := []
				for mi in get_tree().root.find_children("*", "MeshInstance3D", true, false):
					if not mi.is_visible_in_tree() or mi.mesh == null or not (mi.global_transform * mi.get_aabb()).grow(0.02).intersects_ray(ro, rd): continue
					var iv: Transform3D = mi.global_transform.affine_inverse(); var lo: Vector3 = iv * ro; var ld: Vector3 = iv.basis * rd
					for sf in mi.mesh.get_surface_count():
						var ar: Array = mi.mesh.surface_get_arrays(sf); var vs: PackedVector3Array = ar[0]; var ix = ar[12]
						var m3 = mi.get_active_material(sf); var best := 1e9
						for k in range(0, (ix.size() if ix else vs.size()) - 2, 3):
							var h = Geometry3D.ray_intersects_triangle(lo, ld, vs[ix[k]] if ix else vs[k], vs[ix[k + 1]] if ix else vs[k + 1], vs[ix[k + 2]] if ix else vs[k + 2])
							if h != null: best = minf(best, (mi.global_transform * h).distance_to(ro))
						if best < 1e8: hits.append([best, "%s #%d %s" % [mi.get_path(), sf, String(m3.resource_name) if m3 else ""], ro + rd * best])
				hits.sort_custom(func(a, b): return a[0] < b[0])
				for h in hits.slice(0, 6): print("SNAPRAY %s %s %.2fm %s plan(%.2f, %.2f) y=%.2f" % [w[0], wo, h[0], h[1], h[2].x + 4.8, h[2].z + 6.3, h[2].y])
			if mm0:   # where each person stands (plan x, y, height), to find one in a wall
				for who in ["mio", "natsuki", "kiryu", "taiga", "makoto"]:
					var r0: Node3D = mm0._rig_of(who) if mm0.S.has(who + "_node") and is_instance_valid(mm0.S[who + "_node"]) else null
					if r0 and is_instance_valid(r0) and r0.is_visible_in_tree(): print("SNAPWHO %s %s plan(%.2f, %.2f) y=%.2f yaw=%.0f" % [w[0], who, r0.global_position.x + 4.8, r0.global_position.z + 6.3, r0.global_position.y, rad_to_deg(r0.global_rotation.y)])
			if "bones" in w and mm0:   # bones：頭のまわりの骨の動き（休みの形から）を出す。顔の比を face_ratio.py で測る
				for who in ["mio", "natsuki", "kiryu", "taiga", "makoto"]:
					if not mm0.S.has(who + "_node") or not is_instance_valid(mm0.S[who + "_node"]): continue
					for sk: Skeleton3D in (mm0.S[who + "_node"] as Node).find_children("*", "Skeleton3D", true, false):
						for b in ["head", "neck_01", "spine_03"]:
							var ba := bone_seen(sk, b)
							print("SNAPBONE %s %s %s %s %s" % [w[0], who, b, ",".join(ba), (mm0.S[who + "_node"] as Node).scene_file_path.trim_prefix("res://assets/")])
			if cam:
				cam.queue_free(); cam = null
				if prev and is_instance_valid(prev): prev.transform = prev_t; prev.fov = prev_fov
			if prev and is_instance_valid(prev): prev.make_current()
			if "raw" in w and m and m.get("riso"): m.riso.set_shader_parameter("enabled", 1.0)
			if lamp:
				lamp.queue_free(); lamp = null
				if m and m.get("riso"): m.riso.set_shader_parameter("enabled", 1.0)
			_small(true); hold = -1; i += 1; wait = -1.0
		return
	if wait < 0.0 and _due(w):
		wait = 0.0
		for wr in w: if String(wr).begins_with("do="): _run_do(String(wr).substr(3))
		for k in w: if String(k).begins_with("+"): wait = float(String(k).substr(1))
	if wait >= 0.0:
		for wr in w: if String(wr).begins_with("keep="): _run_do(String(wr).substr(5))   # keep=式：撮るまで毎コマ（場面の側が向け直すとき）
		wait -= dt
		if wait <= 0.0:
			wait = 0.0; _small(false); hold = 0
			prev = get_viewport().get_camera_3d()
			if prev: prev_t = prev.transform; prev_fov = prev.fov
			var c := _coords(w)
			for k in w:   # look=<person>: from 1.8 m before them (and a little to their right), at their chest
				if String(k).begins_with("look="):
					# look=<person>[@<度>]：その人のまわりを度だけ回った所から（0 は前、90 は左手側、180 は後ろ）
					var lw := String(k).substr(5).split("@"); var ang := deg_to_rad(float(lw[1])) if lw.size() > 1 else 0.0
					var mm := _main(); var r: Node3D = mm._rig_of(lw[0]) if mm else null
					if r:
						var f := r.global_basis.z; f.y = 0.0; f = f.normalized().rotated(Vector3.UP, ang)
						var sx := f.cross(Vector3.DOWN).normalized()
						var eye := r.global_position + f * 1.8 + sx * 0.5 + Vector3.UP * 1.5
						for k9 in w:   # dist=<m>：近づく・離れる（既定 1.8）
							if String(k9).begins_with("dist="): eye = r.global_position + f * float(String(k9).substr(5)) + Vector3.UP * 1.35
						var at := r.global_position + Vector3.UP * 1.1
						cam = Camera3D.new(); get_tree().root.add_child(cam)
						if prev: cam.fov = prev.fov; cam.environment = prev.environment; cam.attributes = prev.attributes
						cam.near = 0.03; cam.look_at_from_position(eye, at, Vector3.UP); cam.make_current()
			for k in w:   # face=<人>[@<度>]：その人の顔の前 0.7 m、顔の高さから（座っていても顔に合う）
				if String(k).begins_with("face=") and _main():
					var fw2 := String(k).substr(5).split("@"); var a2 := deg_to_rad(float(fw2[1])) if fw2.size() > 1 else 0.0
					var hn2 := _head_of(_main(), fw2[0]); var r2: Node3D = _main()._rig_of(fw2[0])
					if hn2 != Vector3.INF and r2:
						var f2 := r2.global_basis.z; f2.y = 0.0; f2 = f2.normalized().rotated(Vector3.UP, a2)
						var at2 := hn2 + Vector3.UP * 0.06
						cam = Camera3D.new(); get_tree().root.add_child(cam)
						if prev: cam.fov = prev.fov; cam.environment = prev.environment; cam.attributes = prev.attributes
						cam.near = 0.03; cam.fov = 40.0; cam.look_at_from_position(at2 + f2 * 0.7 + Vector3.UP * 0.03, at2, Vector3.UP); cam.make_current()
			if "lights" in w: _lights_on(w[0])
			for k in w:   # aim=<人>：主人公の目の位置のまま、その人の顔へ向けて撮る（自動の通しは話す人を見ていないことがある）
				if String(k).begins_with("aim=") and prev and _main():
					var hn := _head_of(_main(), String(k).substr(4))
					if hn != Vector3.INF:
						print("SNAPAIM %s %s %.2fm" % [w[0], k, prev.global_position.distance_to(hn)])
						cam = Camera3D.new(); get_tree().root.add_child(cam); cam.fov = prev.fov; cam.near = prev.near; cam.environment = prev.environment; cam.attributes = prev.attributes; cam.cull_mask = prev.cull_mask
						cam.look_at_from_position(prev.global_position, hn + Vector3.DOWN * 0.16, Vector3.UP); cam.make_current()
			# tilt=<度>：主人公の目のまま、下へ（負）・上へ（正）向けて撮る。pan=<度>：主人公の目のまま、左へ（正）・右へ（負）回す
			var tl := 0.0; var pn := 0.0; var tp := false
			for k in w:
				if String(k).begins_with("tilt="): tl = float(String(k).substr(5)); tp = true
				if String(k).begins_with("pan="): pn = float(String(k).substr(4)); tp = true
			if tp and prev and cam == null:
				cam = Camera3D.new(); get_tree().root.add_child(cam)
				cam.fov = prev.fov; cam.environment = prev.environment; cam.attributes = prev.attributes; cam.near = 0.03
				cam.global_transform = prev.global_transform
				cam.global_rotate(Vector3.UP, deg_to_rad(pn))
				cam.rotate_object_local(Vector3.RIGHT, deg_to_rad(tl))
				cam.make_current()
			if cam == null and c.size() >= 5:
				cam = Camera3D.new(); get_tree().root.add_child(cam)
				if prev: cam.fov = prev.fov; cam.environment = prev.environment; cam.attributes = prev.attributes
				cam.near = 0.03
				cam.global_position = Vector3(c[0] - 4.8, c[2], c[1] - 6.3)
				cam.rotation = Vector3(deg_to_rad(c[4]), deg_to_rad(c[3]), 0.0)
				cam.make_current()
				for k in w:   # aim=<名前の頭>：その名前の物（MeshInstance3D）の真ん中へ向ける
					if String(k).begins_with("aim="):
						for q in get_tree().root.find_children(String(k).substr(4) + "*", "MeshInstance3D", true, false):
							if (q as MeshInstance3D).is_visible_in_tree():
								cam.look_at((q as MeshInstance3D).global_transform * (q as MeshInstance3D).get_aabb().get_center(), Vector3.UP); print("SNAPAIM ", q.name); break
				# 試し（2026-12-09）：lookrec＝手すりの定点のカメラを見る
				var mm2 := _main()
				if "lookrec" in w and mm2 and mm2.get("story") and mm2.story.get("fixed_cam") and is_instance_valid(mm2.story.fixed_cam):
					cam.look_at(mm2.story.fixed_cam.global_position + Vector3(0, 0.05, 0) + Vector3(0, float(c[5]) if c.size() > 5 else 0.0, 0), Vector3.UP)


var seen := {}   # the poses as the skin gets them (after the modifiers: Skeleton3D puts the clip's own back afterwards)
func bone_seen(sk: Skeleton3D, b: String) -> Array:
	var x: Transform3D = seen.get("%d %s" % [sk.get_instance_id(), b], sk.get_bone_global_pose(sk.find_bone(b)) * _bind(sk, b))
	var r := []
	for v in [x.basis.x, x.basis.y, x.basis.z, x.origin]: r.append_array(["%.5f" % v.x, "%.5f" % v.y, "%.5f" % v.z])
	return r

func _watch():
	var m := _main()
	if m == null: return
	for who in ["mio", "natsuki", "kiryu", "taiga", "makoto"]:
		if not m.S.has(who + "_node") or not is_instance_valid(m.S[who + "_node"]): continue
		for sk: Skeleton3D in (m.S[who + "_node"] as Node).find_children("*", "Skeleton3D", true, false):
			if sk.has_meta("snapw") or sk.find_bone("head") < 0: continue
			sk.set_meta("snapw", true)
			sk.skeleton_updated.connect(func():
				for b in ["head", "neck_01", "spine_03"]:
					var bi := sk.find_bone(b)
					if bi >= 0: seen["%d %s" % [sk.get_instance_id(), b]] = sk.get_bone_global_pose(bi) * _bind(sk, b))

# jerk（行のどこかに書く）：毎コマ、人の頭・肘・手が一コマで大きく動いたら JERK と出す（絵が一気に変わる・ぴくつく所を探す）。人が出る・消えるのも
var jk_on := false; var jk := {}; var jk0 := {}; var jk_vis := {}
func _jerk():
	var m := _main()
	if m == null: return
	for who in ["mio", "natsuki", "kiryu", "taiga", "makoto"]:
		if not m.S.has(who + "_node") or not is_instance_valid(m.S[who + "_node"]): continue
		var nd: Node = m.S[who + "_node"]
		for sk: Skeleton3D in nd.find_children("*", "Skeleton3D", true, false):
			if sk.find_bone("head") < 0: continue
			var v := sk.is_visible_in_tree(); var kk: String = who + str(sk.get_instance_id())
			if jk_vis.get(kk, v) != v: print("JERK %s %s t=%.2f st=%.2f at plan(%.2f, %.2f)" % [who, "appears" if v else "gone", t, st, sk.global_position.x + 4.8, sk.global_position.z + 6.3])
			jk_vis[kk] = v
			if not sk.has_meta("jk"):
				sk.set_meta("jk", true)
				sk.skeleton_updated.connect(func():
					for b in ["head", "pelvis", "lowerarm_l", "lowerarm_r", "hand_l", "hand_r"]:
						var bi := sk.find_bone(b)
						if bi >= 0: jk[kk + " " + b] = sk.global_transform * sk.get_bone_global_pose(bi))
			if not v: for b in ["head", "pelvis", "lowerarm_l", "lowerarm_r", "hand_l", "hand_r"]: jk0.erase(kk + " " + b)
			else:
				for b in ["head", "pelvis", "lowerarm_l", "lowerarm_r", "hand_l", "hand_r"]:
					var q: String = kk + " " + b
					if not jk.has(q): continue
					if jk0.has(q):
						var a: Transform3D = jk0[q]; var c: Transform3D = jk[q]
						var dg := rad_to_deg(a.basis.get_rotation_quaternion().angle_to(c.basis.get_rotation_quaternion())); var dm := a.origin.distance_to(c.origin)
						if dg > (9.0 if b in ["head", "pelvis"] else 25.0) or dm > (0.05 if b in ["head", "pelvis"] else 0.09):
							var ap: AnimationPlayer = nd.find_children("*", "AnimationPlayer", true, false)[0]
							print("JERK %s %s %.0fdeg %.1fcm t=%.2f st=%.2f %s %.2f" % [who, b, dg, dm * 100.0, t, st, ap.current_animation, ap.current_animation_position if ap.is_playing() else -1.0])
						# a twitch: there and back again, a few times in half a second (2026-12-29, the elbow of 版381 #13)
						var vel: Vector3 = c.origin - a.origin; var pv: Vector3 = jk_v.get(q, Vector3.ZERO)
						if vel.length() > 0.004 and pv.length() > 0.004 and vel.dot(pv) < 0.0:
							var l: Array = jk_t.get(q, []); l.append(t); while l.size() > 0 and t - float(l[0]) > 0.6: l.pop_front()
							jk_t[q] = l
							if l.size() >= 3: print("TWITCH %s %s t=%.2f %.1fcm" % [who, b, t, vel.length() * 100.0]); l.clear()
						jk_v[q] = vel
					jk0[q] = jk[q]

func _bind(sk: Skeleton3D, b: String) -> Transform3D:   # the skin's own bind: the import may have turned the bones since the glb
	for me: MeshInstance3D in sk.find_children("*_head*", "MeshInstance3D", true, false):
		if me.skin == null: continue
		for i in me.skin.get_bind_count():
			var n := me.skin.get_bind_name(i)
			if n == b or (n == "" and me.skin.get_bind_bone(i) == sk.find_bone(b)): return me.skin.get_bind_pose(i)
	return Transform3D()

# lights：撮る人たちの顔に、どの灯りがどれだけ届いているか（影は見ない。白く飛ぶ元を探す）
func _lights_on(n: String):
	var m := _main()
	for who in ["kiryu", "taiga", "makoto", "natsuki"]:
		var h := _head_of(m, who) if m else Vector3.INF
		if h == Vector3.INF: continue
		h.y += 0.05; var o := []
		for l: Light3D in get_tree().root.find_children("*", "Light3D", true, false):
			if not l.is_visible_in_tree() or l.light_energy < 0.001: continue
			var e := l.light_energy
			if l is OmniLight3D or l is SpotLight3D:
				var rg: float = l.get("omni_range") if l is OmniLight3D else l.get("spot_range"); var d := l.global_position.distance_to(h); if d > rg: continue
				e *= pow(maxf(1.0 - pow(d / rg, 4.0), 0.0), 2.0) * pow(maxf(d, 0.05), -(l.get("omni_attenuation") if l is OmniLight3D else l.get("spot_attenuation")))
				if l is SpotLight3D and (-l.global_basis.z).angle_to(h - l.global_position) > deg_to_rad(l.get("spot_angle")): continue
			if e > 0.03: o.append([e, "%s/%s %.2f at %s%s" % [l.get_parent().name, l.name, e, (l.global_position + Vector3(4.8, 0, 6.3)).snappedf(0.01), " 影" if l.shadow_enabled else ""]])
		o.sort_custom(func(a, b): return a[0] > b[0])
		print("SNAPLIT %s %s: " % [n, who], " | ".join(o.slice(0, 6).map(func(q): return q[1])))

func _head_of(m: Node, who: String) -> Vector3:
	var n: Node = m.S.get(who + "_node") if m.S.has(who + "_node") else null
	if n == null or not is_instance_valid(n): return Vector3.INF
	for sk: Skeleton3D in n.find_children("*", "Skeleton3D", true, false):
		var h := sk.find_bone("head")
		if h >= 0 and sk.is_visible_in_tree(): return sk.global_transform * sk.get_bone_global_pose(h).origin
	return Vector3.INF

# pose=: every bone as the skin gets it (the modifiers' poses are put back after the draw: read at skeleton_updated)
func _pose_out(who: String, path: String):
	var m := _main(); var n = m.S.get(who + "_node") if m and "S" in m else null
	if n == null or not is_instance_valid(n): print("SNAPPOSE no ", who); return
	for sk: Skeleton3D in (n as Node).find_children("*", "Skeleton3D", true, false):
		if sk.find_bone("hand_l") < 0 or not sk.is_visible_in_tree(): continue
		var g := func():
			var d := {"_scene": (n as Node).scene_file_path, "_path": str(sk.get_path()), "_xf": sk.global_transform, "_mods": sk.get_children().filter(func(c): return c is SkeletonModifier3D).map(func(c): return [str(c.name), c.get_script().resource_path if c.get_script() else c.get_class()])}
			for b in sk.get_bone_count(): d[sk.get_bone_name(b)] = [sk.get_bone_pose_position(b), sk.get_bone_pose_rotation(b), sk.get_bone_pose_scale(b), sk.get_bone_global_pose(b), sk.get_bone_global_rest(b), sk.get_bone_parent(b)]
			# what lies within reach of the hands (the thing held, the wood pushed): its bare shape, for the bench (handbench)
			var hs := [sk.global_transform * sk.get_bone_global_pose(sk.find_bone("hand_l")).origin, sk.global_transform * sk.get_bone_global_pose(sk.find_bone("hand_r")).origin]
			var near := []
			for mi: MeshInstance3D in get_tree().root.find_children("*", "MeshInstance3D", true, false):
				if mi.mesh == null or not mi.is_visible_in_tree() or mi.skin != null or sk.is_ancestor_of(mi): continue
				var bb: AABB = mi.global_transform * mi.get_aabb()
				if bb.size.length() > 4.0 or not (bb.grow(0.25).has_point(hs[0]) or bb.grow(0.25).has_point(hs[1])): continue
				var am := ArrayMesh.new()
				for q in mi.mesh.get_surface_count():
					var ar := mi.mesh.surface_get_arrays(q); var a2 := []; a2.resize(Mesh.ARRAY_MAX)
					for z in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_INDEX]: a2[z] = ar[z]
					am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a2)
				var fn := "%s_%d.res" % [path, near.size()]; ResourceSaver.save(am, fn); near.append([str(mi.name), fn, mi.global_transform])
			d["_near"] = near
			for m7 in sk.get_children():   # (handfix.gd の、いま持っている物)
				if m7.get("board") is Dictionary and not (m7.board as Dictionary).is_empty(): d["_ctx"] = {"board": m7.board, "top_r": m7.top_r}
			FileAccess.open(path, FileAccess.WRITE).store_string(var_to_str(d)); print("SNAPPOSE ", path)
		sk.skeleton_updated.connect(g, CONNECT_ONE_SHOT); return
