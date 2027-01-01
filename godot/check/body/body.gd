extends Node
# 赤字用のコンタクトシート（2026-11-27）：自動の通しを最後まで回しながら、実際の画面（字幕・カードもそのまま）を
# カットの変わり目と N 秒ごとに1枚ずつ撮る。撮らない間は窓を小さくして 3D を描かない（PV の clip.gd と同じ考え方）。
#   --contact=<dir>     <dir>/0000.png … と <dir>/shots.tsv（1枚1行：番号 時計 章 時刻 理由 位置名 カメラ）
#   --cevery=3          N 秒ごと（ゲームの時計。--frameclock の秒）
#   --cdelay=0.35       カットを見つけてから撮るまでの秒（フェードやカメラの落ち着き待ち）
#   --cstill=12         カメラが動いていない間は、この秒数ごとにしか撮らない（止まって喋る所）
#   --cfast=2           ゲームを1コマあたり2倍の速さで進める（通す時間がおよそ半分。撮る画は変わらない。PV の clip.gd と同じ）
# カットの見つけ方：使うカメラが替わった／場面が替わった／1コマでカメラが 0.5m か 20度より大きく跳んだ／
#                   画面いっぱいの紙（章のカード、暗転の紙）が出た・消えた
var dir := "/tmp/contact"; var every := 3.0; var delay := 0.35
var t := 0.0; var next_periodic := 0.0; var full := Vector2i(1920, 1080)
var prev_cam: Camera3D; var prev_xf := Transform3D(); var prev_scene: Node; var prev_card := false
var due := -1.0; var due_why := ""; var rec := -1; var n := 0; var f := 0
var tsv: FileAccess
var warm := 4   # --cwarm=4: frames drawn before the one saved (the fog and the exposure settle over a few frames)
var still := 12.0; var last_xf := Transform3D(); var last_shot := -99.0   # --cstill=12: a camera that has not moved is shot again only after this many seconds
var c_from := -1.0; var c_to := 1e9   # --cfrom=, --cto= (2026-12-22)
var fast := 1.0   # --cfast=2: the game runs twice as fast per frame (half the frames to go through; contact.sh makes main.gd's frame clock follow)
var layers: Array = []
# --cwho (2026-12-21、ユーザー「人が写っているところはその動きも含めて不自然でないかを一つずつつぶさに見て」): after each shot, each
# person of the scene again from a camera of our own, 2 m off and a little above, before her, beside or behind (the side a
# wall does not hide): <n>_<who>.png. The player's eye seldom holds them; this does, every shot
# --cside=x,y,z,tx,ty,tz (2026-12-22): with each shot, the same moment again from a camera of our own standing at plan x,y (z up), looking at t: <n>_side.png
var side_at := PackedFloat32Array(); var side_f := 0
var who_every := 1   # --cwhoevery=N: the people too only on every N-th shot (outdoors at dusk each one costs as much as a shot)
var who_on := false; var who_q: Array = []; var who_f := 0; var wcam: Camera3D; var who_back: Camera3D

func _ready():
	process_mode = PROCESS_MODE_ALWAYS
	process_priority = 100000
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--contact="): dir = x.substr(10)
		if x.begins_with("--cevery="): every = float(x.substr(9))
		if x.begins_with("--cdelay="): delay = float(x.substr(9))
		if x.begins_with("--cfast="): fast = float(x.substr(8))
		if x.begins_with("--cwarm="): warm = int(x.substr(8))
		if x.begins_with("--cfrom="): c_from = float(x.substr(8))
		if x.begins_with("--cto="): c_to = float(x.substr(6))
		if x.begins_with("--cstill="): still = float(x.substr(9))
		if x == "--cwho": who_on = true
		if x.begins_with("--cside="): side_at = PackedFloat32Array(Array(x.substr(8).split(",")).map(func(q): return float(q)))
		if x.begins_with("--cwhoevery="): who_every = maxi(1, int(x.substr(12)))
	DirAccess.make_dir_recursive_absolute(dir)
	tsv = FileAccess.open(dir + "/shots.tsv", FileAccess.WRITE)
	tsv.store_line("n\tclock\tchapter\ttime\twhy\tname\tcam")
	full = get_window().size
	var w := get_window()
	if DisplayServer.get_name() != "headless": w.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS; w.content_scale_size = full   # 2026-11-27: 1920x1080 に固定すると、窓の大きさで真ん中を決める章カードが左上にずれた（ユーザーの赤字）。窓と同じ大きさの画面として並べる
	_small(true)
	get_tree().node_added.connect(func(k: Node): if k is CanvasLayer: layers.append(k))
	# 2027-01-01: SubViewports made after _small(true) (the camcorder's screen in 第1章…) went on drawing every frame
	get_tree().node_added.connect(func(k: Node):
		if k is SubViewport and is_small and not k.has_meta("contact_mode"):
			_hush.call_deferred(k))
	for l in get_tree().root.find_children("*", "CanvasLayer", true, false): layers.append(l)

var is_small := false
var svs: Array = []
func _hush3d():
	# the game itself turns some SubViewports on every frame (main.gd's phone screen, anbako.gd): while small, no 3D in any of them
	if f % 24 == 0: svs = get_tree().root.find_children("*", "SubViewport", true, false)
	for v in svs:
		if is_instance_valid(v) and not v.has_meta("contact_d3"):
			v.set_meta("contact_d3", v.disable_3d); v.disable_3d = true
func _unhush3d():
	for v in get_tree().root.find_children("*", "SubViewport", true, false):
		if v.has_meta("contact_d3"): v.disable_3d = v.get_meta("contact_d3"); v.remove_meta("contact_d3")
func _hush(k: SubViewport):
	if is_instance_valid(k) and is_small and not k.has_meta("contact_mode"):
		k.set_meta("contact_mode", k.render_target_update_mode); k.render_target_update_mode = SubViewport.UPDATE_DISABLED
func _small(on: bool):
	is_small = on
	if on: svs = get_tree().root.find_children("*", "SubViewport", true, false); _hush3d()
	else: _unhush3d()
	if DisplayServer.get_name() != "headless": get_window().size = Vector2i(full.x / 10, full.y / 10) if on else full
	RenderingServer.render_loop_enabled = not on
	# 描かない設定だけでは家の中で毎コマ描かれていた（llvmpipe が回り続け、1コマ 1秒以上）。3D を切り、SubViewport も止める
	get_viewport().disable_3d = on
	for v in get_tree().root.find_children("*", "SubViewport", true, false):
		if on:
			if not v.has_meta("contact_mode"): v.set_meta("contact_mode", v.render_target_update_mode)
			v.render_target_update_mode = SubViewport.UPDATE_DISABLED
		elif v.has_meta("contact_mode"):
			v.render_target_update_mode = v.get_meta("contact_mode"); v.remove_meta("contact_mode")
	Engine.time_scale = fast
	Engine.max_physics_steps_per_frame = maxi(8, int(ceil(fast * 60.0 / 24.0)) + 2)

# the game's main node (main.gd) under the boot, or the chapter node itself (interview, stand-in card)
func _chapter_node() -> Node:
	var c := get_tree().current_scene
	if c == null: return null
	if "play" in c or "which" in c or "chap" in c: return c
	for k in c.get_children():
		if "play" in k: return k
	return c

func _chapter() -> Array:
	var c := _chapter_node()
	if c == null: return ["?", ""]
	if "play" in c:
		var M = c.get_script()
		return [String(c.play), String(M.TIME) if M and "TIME" in M else ""]
	if "which" in c: return ["i%d" % int(c.which), ""]
	if "chap" in c: return [String(c.chap), ""]
	return [String(c.name), ""]

func _card_up() -> bool:
	var vs := get_viewport().get_visible_rect().size
	layers = layers.filter(func(l): return is_instance_valid(l))
	for l in layers:
		if not l.is_inside_tree() or not (l as CanvasLayer).visible: continue
		for k in l.get_children():
			if k is ColorRect or k is TextureRect or k is Panel:
				var cr := k as Control
				if cr.is_visible_in_tree() and cr.modulate.a * cr.self_modulate.a > 0.6 and cr.size.x >= vs.x * 0.9 and cr.size.y >= vs.y * 0.9:
					if k is ColorRect and (k as ColorRect).color.a < 0.6: continue
					return true
	return false

func _name(cam: Camera3D, ch: Array) -> String:
	# the same form as the game's F12 (main.gd): where the player stands, so house_shots.py / close.py can take it again
	var c := _chapter_node()
	var p = c.get("player") if c and "player" in c else null
	if p and is_instance_valid(p):
		var pp: Vector3 = p.global_position
		var sc := "house-" + String(ch[1]) if ch[1] != "" else String(ch[0])
		var s := "shot_%s_x%.2f_z%.2f_yaw%.0f_pitch%.0f_t%.1f" % [sc, pp.x, pp.z, rad_to_deg(p.yaw), rad_to_deg(p.pitch), t]
		if ch[1] != "": s += "_y%.2f" % pp.y
		return s + ".png"
	return "shot_%s_t%.1f.png" % [ch[0], t]

func _process(dt: float):
	t += dt
	f += 1
	if is_small: _hush3d()
	if side_f > 0:
		side_f += 1
		if side_f > warm + 1:
			get_viewport().get_texture().get_image().save_png("%s/%04d_side.png" % [dir, n - 1]); side_f = 0
			if who_back and is_instance_valid(who_back): who_back.make_current(); prev_cam = who_back; prev_xf = who_back.global_transform
			_small(true)
		return
	if who_q.size() > 0:
		_who_step(); return
	if meas_wait > 0:
		meas_wait -= 1
		if meas_wait == 0: _measure_finish()
		return
	if f % 48 == 0 and OS.get_cmdline_user_args().has("--cperf"):
		print("CPERF f=%d ms=%d proc=%.1f phys=%.1f nav=%.1f objs=%d nodes=%d draw=%d" % [f, Time.get_ticks_msec(), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_NAVIGATION_PROCESS) * 1000.0, Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	var cam := get_viewport().get_camera_3d()
	var scene := get_tree().current_scene
	# looking for cuts (every frame: cheap)
	var why := ""
	if scene != prev_scene: why = "場面"
	elif cam != prev_cam: why = "カメラ"
	elif cam:
		var xf := cam.global_transform
		var ang := xf.basis.get_rotation_quaternion().angle_to(prev_xf.basis.get_rotation_quaternion())
		if xf.origin.distance_to(prev_xf.origin) > 0.5 or ang > deg_to_rad(20.0): why = "カット"
	if f % 4 == 0:
		var card := _card_up()
		if card != prev_card: why = "カード" if card else "カード明け"
		prev_card = card
	prev_scene = scene; prev_cam = cam
	if cam: prev_xf = cam.global_transform
	if t < c_from: why = ""   # --cfrom=<s>: nothing is shot before this clock
	if t > c_to: get_tree().quit(); return
	if why != "" and due < 0.0 and rec < 0: due = t + delay; due_why = why
	# shooting: grow the window and draw, save the third frame (the first ones can still be the small window's)
	if rec >= 0:
		rec += 1
		if rec == 1 and OS.get_cmdline_user_args().has("--crim"): _rim()
		if OS.get_cmdline_user_args().has("--cwarmtest") and rec in [2, 3, 6, 12]:
			get_viewport().get_texture().get_image().save_png("%s/%04d_w%d.png" % [dir, n, rec])
		if rec >= warm:
			var ch := _chapter()
			var img := get_viewport().get_texture().get_image()
			img.save_png("%s/%04d.png" % [dir, n])
			var cs := ""
			if cam:
				var o := cam.global_position; var r := cam.global_rotation_degrees
				cs = "%.2f,%.2f,%.2f,%.0f,%.0f,%.0f" % [o.x, o.y, o.z, r.y, r.x, cam.fov]
			tsv.store_line("%d\t%.1f\t%s\t%s\t%s\t%s\t%s" % [n, t, ch[0], ch[1], due_why, _name(cam, ch), cs]); tsv.flush()
			print("CONTACT %d t=%.1f %s %s %s ms=%d" % [n, t, ch[0], ch[1], due_why, Time.get_ticks_msec()])
			if cam: last_xf = cam.global_transform
			last_shot = t
			_measure_start(cam, n)
			if side_at.size() == 6 and cam:
				if wcam == null:
					wcam = Camera3D.new(); wcam.fov = 60.0; wcam.near = 0.05; add_child(wcam)
				wcam.global_position = Vector3(side_at[0] - 4.8, side_at[2], side_at[1] - 6.3)
				wcam.look_at(Vector3(side_at[3] - 4.8, side_at[5], side_at[4] - 6.3)); wcam.make_current(); who_back = cam; side_f = 1
			n += 1; rec = -1; due = -1.0
			if side_f == 0: _small(true)
		return
	if due < 0.0 and t >= maxf(next_periodic, c_from):
		# 止まって喋る所：カメラが前に撮ったときから動いていなければ、still 秒たつまで撮らない（描くのが一番重いので、撮る前に間引く）
		var moved := cam == null or cam.global_transform.origin.distance_to(last_xf.origin) > 0.08 \
			or cam.global_transform.basis.get_rotation_quaternion().angle_to(last_xf.basis.get_rotation_quaternion()) > deg_to_rad(3.0)
		if moved or t - last_shot >= still: due = t; due_why = "%s秒" % str(every)
		else: next_periodic = t + every
	if due >= 0.0 and t >= due:
		next_periodic = t + every   # the next periodic one counts from this shot (a cut resets it)
		rec = 0; _small(false)

func _who_start(back: Camera3D):
	var c := _chapter_node()
	if c == null or not c.has_method("_rig_of") or not ("S" in c): return
	for k in ["mio", "natsuki", "kiryu", "taiga", "makoto"]:
		if not c.S.has(k + "_node") or not is_instance_valid(c.S[k + "_node"]): continue
		var r: Node3D = c._rig_of(k)
		if r and r.is_visible_in_tree(): who_q.append([k, r])
	if who_q.is_empty(): return
	if wcam == null:
		wcam = Camera3D.new(); wcam.fov = 50.0; wcam.near = 0.05; add_child(wcam)
	who_back = back; who_f = 0

# where to stand to see r: 2 m off at chest height + .5, the first of before / 40° aside / beside / behind a wall leaves clear
func _who_place(r: Node3D):
	var sk: Skeleton3D = r.find_children("*", "Skeleton3D", true, false)[0] if r.find_children("*", "Skeleton3D", true, false).size() > 0 else null
	var hip := r.global_position + Vector3(0, 1.0, 0); var head := hip + Vector3(0, 0.6, 0)
	if sk:
		var hb := sk.find_bone("pelvis"); var eb := sk.find_bone("head")
		if hb >= 0: hip = sk.global_transform * sk.get_bone_global_pose(hb).origin
		if eb >= 0: head = sk.global_transform * sk.get_bone_global_pose(eb).origin
	var lying := head.y - hip.y < 0.35
	var tgt := (hip + head) * 0.5 if lying else hip.lerp(head, 0.35)
	var fw := r.global_basis.z; fw.y = 0.0
	if lying:   # across her, from above: the axis head-hips, the camera off to one side of it
		var ax := head - hip; ax.y = 0.0
		fw = ax.cross(Vector3.UP).normalized() if ax.length() > 0.05 else Vector3.BACK
	fw = fw.normalized() if fw.length() > 0.01 else Vector3.BACK
	var up := 1.4 if lying else 0.5
	var sp := get_viewport().world_3d.direct_space_state
	var best := Vector3.ZERO; var bd := -1.0
	for a in [0.0, 40.0, -40.0, 90.0, -90.0, 140.0, -140.0, 180.0]:
		var d := fw.rotated(Vector3.UP, deg_to_rad(a)) * (1.2 if lying else 2.0) + Vector3(0, up, 0)
		var q := PhysicsRayQueryParameters3D.create(tgt, tgt + d)
		var hit := sp.intersect_ray(q)
		var got := d.length() if hit.is_empty() else maxf((hit.position - tgt).length() - 0.15, 0.0)
		if got > bd + 0.3: bd = got; best = tgt + d.normalized() * got
		if hit.is_empty(): break
	if bd < 0.6: best = tgt + Vector3(0, 1.3, 0) + fw * 0.3   # boxed in: from above
	wcam.global_position = best
	wcam.look_at(tgt, Vector3.UP if absf((best - tgt).normalized().dot(Vector3.UP)) < 0.95 else fw)

func _who_step():
	var w: Array = who_q[0]
	if not is_instance_valid(w[1]): who_q.pop_front(); return
	if who_f == 0:
		_who_place(w[1])
		for l in layers:
			if is_instance_valid(l) and (l as CanvasLayer).visible:
				(l as CanvasLayer).visible = false
				hidden_layers.append(l)
	wcam.make_current()
	who_f += 1
	if who_f >= warm + 1:
		get_viewport().get_texture().get_image().save_png("%s/%04d_%s.png" % [dir, n - 1, w[0]])
		who_q.pop_front(); who_f = 0
		if who_q.is_empty():
			for l in hidden_layers:
				if is_instance_valid(l): (l as CanvasLayer).visible = true
			hidden_layers.clear()
			if who_back and is_instance_valid(who_back): who_back.make_current(); prev_cam = who_back; prev_xf = who_back.global_transform
			_small(true)

func _exit_tree():
	if tsv: tsv.flush()

# --crim (2026-12-22、改善点の提案 8「夜の人物に紙の色の細い縁」。試しの画だけで、ゲームには入れない): a thin edge of paper on the
# people, on the side their light comes from (a shell behind the body, drawn bright: the print leaves it as paper)
const RIM := """shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;
uniform vec3 lamp; uniform float px = 3.0; uniform float low = -0.15;
varying vec3 wn; varying vec3 wp;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	vec4 c = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec2 n = normalize((PROJECTION_MATRIX * vec4(mat3(MODELVIEW_MATRIX) * NORMAL, 0.0)).xy + vec2(1e-5));
	c.xy += n * px / VIEWPORT_SIZE * 2.0 * c.w;
	vec4 far = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0) + vec4(0.0, 0.0, -0.18, 0.0));   // its depth 18 cm behind: the hair's cards and folds do not show it inside the outline
	c.z = far.z / far.w * c.w;
	POSITION = c;
}
void fragment() { if (dot(normalize(wn), normalize(lamp - wp)) < low) discard; ALBEDO = vec3(2.5); }
"""
var rim_m: ShaderMaterial
func _rim():
	var root := get_tree().root
	var lamp := root.find_child("wound_back", true, false) as Node3D
	if lamp == null: return
	if rim_m == null:
		rim_m = ShaderMaterial.new(); var sh := Shader.new(); sh.code = RIM; rim_m.shader = sh
		rim_m.set_shader_parameter("px", 4.0 * get_viewport().get_visible_rect().size.y / 1080.0)
	rim_m.set_shader_parameter("lamp", lamp.global_position)
	for sk in root.find_children("*", "Skeleton3D", true, false):
		for mi in sk.find_children("*", "MeshInstance3D", true, false):
			if (mi as MeshInstance3D).skin == null or not (mi as Node3D).is_visible_in_tree(): continue
			for i in (mi as MeshInstance3D).mesh.get_surface_count():
				var m: Material = (mi as MeshInstance3D).get_active_material(i)
				if m == null or m.next_pass == rim_m: continue
				m = m.duplicate(); m.next_pass = rim_m; (mi as MeshInstance3D).set_surface_override_material(i, m)

# ===================== 体の確認（2027-01-01、ユーザー「人物の体の変なところまとめて確認したい」） =====================
# 撮るたびに、その場の人の骨（modifier を当てた後の形。skeleton_updated で読む）を測って body.tsv に書く。
# 1行＝1枚×1人×1部位。列：n who part value flag screen_h onscreen vis_joints
# 印の付いた人だけ、--cwho の横からの画も撮る（同じ人・同じ印は章ごとに1回まで）。
var btsv: FileAccess
var meas_wait := -1; var meas_n := -1; var meas_cam: Camera3D
var meas_done := {}   # skeleton id -> true for this shot
var meas_rows: Array = []
var meas_conn: Array = []
var hidden_layers: Array = []
var dbg_seen := {}
var flag_people: Array = []
var who_seen := {}   # "chapter|who|part" -> true

func _people() -> Array:
	var out: Array = []
	for sk in get_tree().root.find_children("*", "Skeleton3D", true, false):
		var s := sk as Skeleton3D
		if _fb(s, "upperarm_l") < 0 or _fb(s, "hand_r") < 0:
			if not dbg_seen.has(s.get_instance_id()):
				dbg_seen[s.get_instance_id()] = true
				print("BODY skip ", s.get_path(), " bones=", s.get_bone_count(), " ", s.get_bone_name(0) if s.get_bone_count() > 0 else "", ",", s.get_bone_name(mini(5, s.get_bone_count() - 1)) if s.get_bone_count() > 0 else "")
			continue
		if not s.is_visible_in_tree(): continue
		var vis_mesh := false
		for mi in s.find_children("*", "MeshInstance3D", true, false):
			if (mi as Node3D).is_visible_in_tree(): vis_mesh = true; break
		if not vis_mesh: continue
		out.append(s)
	return out

func _who_name(s: Skeleton3D) -> String:
	var c := _chapter_node()
	if c and "S" in c:
		for k in c.S.keys():
			var v = c.S[k]
			if String(k).ends_with("_node") and v is Node and is_instance_valid(v) and (v == s or (v as Node).is_ancestor_of(s)):
				return String(k).trim_suffix("_node")
	var p: Node = s
	var names: Array = []
	for i in 4:
		p = p.get_parent()
		if p == null: break
		names.append(String(p.name))
	return "/".join(PackedStringArray(names))

func _g(s: Skeleton3D, b: String) -> Transform3D:
	var i := _fb(s, b)
	return s.global_transform * s.get_bone_global_pose(i) if i >= 0 else Transform3D()

func _gr(s: Skeleton3D, b: String) -> Transform3D:
	var i := _fb(s, b)
	return s.get_bone_global_rest(i) if i >= 0 else Transform3D()

# the turn about the bone's own axis (Y) of the rotation taking rest to pose, both relative to parent frames given
func _twist_y(q: Quaternion) -> float:
	var a := rad_to_deg(2.0 * atan2(q.y, q.w))
	return fposmod(a + 180.0, 360.0) - 180.0

func _swing(q: Quaternion) -> float:
	# angle by which the Y axis moved
	var y := q * Vector3.UP
	return rad_to_deg(y.angle_to(Vector3.UP))

# rotation of child relative to parent in pose, against the same in rest
func _rel(s: Skeleton3D, parent: String, child: String) -> Quaternion:
	var ip := _fb(s, parent); var ic := _fb(s, child)
	if ip < 0 or ic < 0: return Quaternion()
	var pr := (s.get_bone_global_rest(ip).affine_inverse() * s.get_bone_global_rest(ic)).basis.orthonormalized()
	var pp := (s.get_bone_global_pose(ip).affine_inverse() * s.get_bone_global_pose(ic)).basis.orthonormalized()
	return (pr.inverse() * pp).get_rotation_quaternion()

func _seg_dist(p: Vector3, a: Vector3, b: Vector3) -> float:
	var ab := b - a; var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
	return p.distance_to(a + ab * t)

func _measure(s: Skeleton3D):
	if not is_instance_valid(s) or meas_done.has(s.get_instance_id()): return
	meas_done[s.get_instance_id()] = true
	var who := _who_name(s)
	var cam := meas_cam
	# visibility on the player's screen
	var joints := ["head", "neck_01", "pelvis", "hand_l", "hand_r", "lowerarm_l", "lowerarm_r", "upperarm_l", "upperarm_r", "calf_l", "calf_r", "foot_l", "foot_r"]
	var vs := get_viewport().get_visible_rect().size
	var ymin := 1e9; var ymax := -1e9; var xmin := 1e9; var xmax := -1e9; var on := 0; var seen := 0
	var sp := get_viewport().world_3d.direct_space_state
	var pts := {}
	for j: String in joints:
		if _fb(s, j) < 0: continue
		var p := _g(s, j).origin
		pts[j] = p
		if cam == null or cam.is_position_behind(p): continue
		var sc := cam.unproject_position(p)
		if sc.x < 0 or sc.y < 0 or sc.x > vs.x or sc.y > vs.y: continue
		on += 1
		xmin = minf(xmin, sc.x); xmax = maxf(xmax, sc.x); ymin = minf(ymin, sc.y); ymax = maxf(ymax, sc.y)
		var q := PhysicsRayQueryParameters3D.create(cam.global_position, p)
		var hit := sp.intersect_ray(q)
		if hit.is_empty() or (hit.position as Vector3).distance_to(p) < 0.12: seen += 1
	var sh := (ymax - ymin) / vs.y if on >= 2 else 0.0
	var box := "%.0f,%.0f,%.0f,%.0f" % [xmin, ymin, xmax, ymax] if on >= 2 else ""
	var base := [meas_n, who, sh, on, seen, box]
	var rows: Array = []
	var flagged := false
	# the body's frame: front from the feet (rest), carried by the pelvis
	var fr_rest := Vector3.ZERO
	for sd: String in ["l", "r"]:
		if _fb(s, "ball_" + sd) >= 0: fr_rest += _gr(s, "ball_" + sd).origin - _gr(s, "foot_" + sd).origin
	fr_rest.y = 0.0; fr_rest = fr_rest.normalized() if fr_rest.length() > 1e-4 else Vector3.BACK
	var pel_q := (s.get_bone_global_pose(_fb(s, "pelvis")).basis.orthonormalized() * s.get_bone_global_rest(_fb(s, "pelvis")).basis.orthonormalized().inverse())
	var chest := "spine_03" if _fb(s, "spine_03") >= 0 else "neck_01"
	var ch_q := (s.get_bone_global_pose(_fb(s, chest)).basis.orthonormalized() * s.get_bone_global_rest(_fb(s, chest)).basis.orthonormalized().inverse())
	var sgb := s.global_transform.basis.orthonormalized()
	var front := (sgb * (ch_q * fr_rest)).normalized()
	var upv := (sgb * (ch_q * Vector3.UP)).normalized()
	for sd: String in ["l", "r"]:
		var ua := "upperarm_" + sd; var la := "lowerarm_" + sd; var hd := "hand_" + sd
		if _fb(s, ua) < 0 or _fb(s, la) < 0 or _fb(s, hd) < 0: continue
		var sh_p := _g(s, ua).origin; var el := _g(s, la).origin; var wr := _g(s, hd).origin
		var r_up := _gr(s, ua).origin.distance_to(_gr(s, la).origin) * s.global_transform.basis.get_scale().x
		var r_lo := _gr(s, la).origin.distance_to(_gr(s, hd).origin) * s.global_transform.basis.get_scale().x
		var k_up := sh_p.distance_to(el) / maxf(r_up, 1e-4); var k_lo := el.distance_to(wr) / maxf(r_lo, 1e-4)
		rows.append(["腕の長さ_上腕_" + sd, "%.2f" % k_up, absf(k_up - 1.0) > 0.06])
		rows.append(["腕の長さ_前腕_" + sd, "%.2f" % k_lo, absf(k_lo - 1.0) > 0.06])
		var ud := (el - sh_p).normalized(); var ld := (wr - el).normalized()
		var bend := rad_to_deg(ud.angle_to(ld))
		rows.append(["ひじの曲がり_" + sd, "%.0f" % bend, false])
		# reversed elbow: the rest front of the upper arm carried by its rotation
		var iu := _fb(s, ua)
		var R := (s.get_bone_global_pose(iu).basis.orthonormalized() * s.get_bone_global_rest(iu).basis.orthonormalized().inverse())
		var ud0 := (_gr(s, la).origin - _gr(s, ua).origin).normalized()
		var a0 := fr_rest - ud0 * fr_rest.dot(ud0); a0 = a0.normalized()
		var a := (sgb * (R * a0)).normalized()
		var rev := bend > 15.0 and ld.dot(a) < -0.05
		rows.append(["ひじの逆曲がり_" + sd, "%.2f" % ld.dot(a), bend > 15.0 and ld.dot(a) < -0.15])
		# where the elbow points (bent > 25°): not inward to the body's middle, not forward
		if bend > 25.0:
			var mid := sh_p + (wr - sh_p) * clampf((el - sh_p).dot((wr - sh_p)) / maxf((wr - sh_p).length_squared(), 1e-6), 0.0, 1.0)
			var pole := (el - mid); pole = pole.normalized() if pole.length() > 1e-4 else Vector3.ZERO
			var outv := (sh_p - _g(s, chest).origin); outv -= upv * outv.dot(upv); outv = outv.normalized() if outv.length() > 1e-4 else Vector3.ZERO
			var pin := -pole.dot(outv); var pfw := pole.dot(front)
			rows.append(["ひじの向き_内_" + sd, "%.2f" % pin, pin > 0.6])
			rows.append(["ひじの向き_前_" + sd, "%.2f" % pfw, pfw > 0.6 and wr.y < sh_p.y])
		# upper arm's own turn (about its axis) against rest, relative to the clavicle
		var cl := "clavicle_" + sd
		if _fb(s, cl) >= 0:
			var tu := _twist_y(_rel(s, cl, ua))
			rows.append(["上腕のねじれ_" + sd, "%.0f" % tu, absf(tu) > 80.0])
		# the forearm bone rolling as one piece, the whole turn upper arm -> hand, the wrist
		var roll := _twist_y(_rel(s, ua, la))
		rows.append(["前腕の回り_骨_" + sd, "%.0f" % roll, absf(roll) > 45.0])
		var tot := _twist_y(_rel(s, ua, hd)) if s.get_bone_parent(_fb(s, hd)) >= 0 else 0.0
		rows.append(["前腕のひねり_合計_" + sd, "%.0f" % tot, absf(tot) > 100.0])
		var wq := _rel(s, s.get_bone_name(s.get_bone_parent(_fb(s, hd))), hd)
		var wsw := _swing(wq); var wtw := _twist_y(wq)
		rows.append(["手首の折れ_" + sd, "%.0f" % wsw, wsw > 70.0])
		rows.append(["手首だけのねじれ_" + sd, "%.0f" % wtw, absf(wtw) > 60.0])
		# the hand sunk in the trunk
		var pel := _g(s, "pelvis").origin; var top := _g(s, chest).origin
		var dtr := _seg_dist(wr, pel, top)
		rows.append(["手が胴に近い_" + sd, "%.2f" % dtr, dtr < 0.06])
	for sd: String in ["l", "r"]:
		var th := "thigh_" + sd; var ca := "calf_" + sd; var ft := "foot_" + sd
		if _fb(s, th) < 0 or _fb(s, ca) < 0 or _fb(s, ft) < 0: continue
		var hp := _g(s, th).origin; var kn := _g(s, ca).origin; var an := _g(s, ft).origin
		var ud := (kn - hp).normalized(); var ld := (an - kn).normalized(); var bend := rad_to_deg(ud.angle_to(ld))
		var it := _fb(s, th)
		var R := (s.get_bone_global_pose(it).basis.orthonormalized() * s.get_bone_global_rest(it).basis.orthonormalized().inverse())
		var ud0 := (_gr(s, ca).origin - _gr(s, th).origin).normalized()
		var a0 := fr_rest - ud0 * fr_rest.dot(ud0); a0 = a0.normalized()
		var a := (sgb * (R * a0)).normalized()
		rows.append(["ひざの逆曲がり_" + sd, "%.2f" % -ld.dot(a), bend > 15.0 and ld.dot(a) > 0.05])
	if _fb(s, "head") >= 0 and _fb(s, chest) >= 0:
		var hq := _rel(s, chest, "head")
		var hsw := _swing(hq); var htw := _twist_y(hq)
		rows.append(["首の曲がり", "%.0f" % hsw, hsw > 60.0])
		rows.append(["首のねじれ", "%.0f" % htw, absf(htw) > 80.0])
	for r in rows:
		if r[2]: flagged = true
		meas_rows.append(base + [r[0], r[1], 1 if r[2] else 0])
	if flagged: flag_people.append([who, s, rows.filter(func(x): return x[2]).map(func(x): return x[0])])

func _measure_start(cam: Camera3D, shot: int):
	meas_cam = cam; meas_n = shot; meas_done.clear(); meas_rows.clear(); flag_people.clear()
	meas_conn.clear()
	for s in _people():
		var cb := _measure.bind(s)
		s.skeleton_updated.connect(cb); meas_conn.append([s, cb])
	meas_wait = 3

func _measure_finish():
	for c in meas_conn:
		if is_instance_valid(c[0]) and (c[0] as Skeleton3D).skeleton_updated.is_connected(c[1]): (c[0] as Skeleton3D).skeleton_updated.disconnect(c[1])
	meas_conn.clear()
	for s in _people(): _measure(s)   # the still ones that did not update
	if btsv == null:
		btsv = FileAccess.open(dir + "/body.tsv", FileAccess.WRITE)
		btsv.store_line("n\twho\tscreen_h\tonscreen\tseen\tbox\tpart\tvalue\tflag")
	for r in meas_rows:
		btsv.store_line("\t".join(PackedStringArray(r.map(func(x): return str(x)))))
	btsv.flush()
	# the side view, once per chapter, person and kind of mark
	var ch := _chapter()
	for fp in flag_people:
		var key := "%s|%s|%s" % [ch[0], fp[0], ",".join(PackedStringArray(fp[2]))]
		if who_seen.has(key) or not is_instance_valid(fp[1]): continue
		who_seen[key] = true
		who_q.append([fp[0].replace("/", "_"), (fp[1] as Skeleton3D).get_parent()])
	if who_q.size() > 0:
		if wcam == null:
			wcam = Camera3D.new(); wcam.fov = 50.0; wcam.near = 0.05; add_child(wcam)
		who_back = meas_cam; who_f = 0
		if who_on: _small(false)
		else: who_q.clear()

const MIX := {"pelvis": "Hips", "spine_03": "Spine2", "neck_01": "Neck", "head": "Head",
	"clavicle_l": "LeftShoulder", "upperarm_l": "LeftArm", "lowerarm_l": "LeftForeArm", "hand_l": "LeftHand",
	"clavicle_r": "RightShoulder", "upperarm_r": "RightArm", "lowerarm_r": "RightForeArm", "hand_r": "RightHand",
	"thigh_l": "LeftUpLeg", "calf_l": "LeftLeg", "foot_l": "LeftFoot", "ball_l": "LeftToeBase",
	"thigh_r": "RightUpLeg", "calf_r": "RightLeg", "foot_r": "RightFoot", "ball_r": "RightToeBase"}
func _fb(s: Skeleton3D, b: String) -> int:
	var i := s.find_bone(b)
	if i < 0 and MIX.has(b):
		i = s.find_bone("mixamorig_" + MIX[b])
		if i < 0: i = s.find_bone("mixamorig:" + MIX[b])
	return i
