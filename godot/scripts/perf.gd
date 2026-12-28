extends Node
# 重さ（2026-11-13、ユーザー「僕のPCではせめて滑らかに動いてほしい」）。ゲームの最初に1つだけ root に置き、場面が変わっても残る。
# 1) 重さの記録：場面ごとの1コマの時間を数え、10秒ごとに「重さの記録.txt」（書き出した版は RULES.exe の隣）を書き直す。
#    遊び終わったら、ユーザーがこのファイルを送る。
# 2) 画質の自動の切り替え：場面が始まって 4 秒たってから、3 秒の平均が 1コマ 22ms（45fps）より重ければ、画質を一段下げる。
#    高（今の画）→ 低（main._quality(false)：内部の解像度 0.6＋FSR、霧を粗く、影を軽く）→ 最低（解像度 0.5、霧なし）。
#    Q キーで自分で選んだら、自動は止まる。書き出した版だけで動く（確認の画は変わらない）。
const FILE := "重さの記録.txt"
const SLOW_MS := 22.0
var main: Node                      # the current main (it is made again at each scene change)
var where := ""
var segs := []                      # [{"where", "q", "n", "sum", "over33", "over50", "ms": [frame ms]}]
var cur: Dictionary = {}
var since_scene := 0.0
var win_sum := 0.0; var win_n := 0
var write_t := 0.0
var auto := true
var level := 2                      # 2 高, 1 低, 0 最低
var notes := []
var stalls := 0
var started := ""

func _ready():
	process_mode = PROCESS_MODE_ALWAYS
	started = Time.get_datetime_string_from_system(false, true)
	# 試作282 の重さの記録（17時半に 3.8 秒止まった）: the step down to 最低 changes the lights' shadows and the fog, and the
	# shaders are made again at that moment. The level the last run came down to is kept, and the next run starts there
	var cf := ConfigFile.new()
	if cf.load(LEVEL_FILE) == OK:
		var lv := int(cf.get_value("perf", "level", 2))
		if lv < 2: level = lv; notes.append("0:00  前回の画質（%s）から始めた" % ["最低", "低", "高"][level])
	elif RenderingServer.get_rendering_device() and RenderingServer.get_rendering_device().get_device_type() == RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU:
		# 試作313 #35（序章の始めが高画質で 10fps、そこから低・最低へ二度下がり、そのたびに止まった）: with no level kept from
		# before, a GPU built into the CPU starts where it would end up, at 最低 (Q still gives 高)
		level = 0; notes.append("0:00  CPU 内蔵の GPU なので、最低の画質から始めた")

const LEVEL_FILE := "user://perf_level.cfg"
func _keep_level():
	var cf := ConfigFile.new(); cf.set_value("perf", "level", level); cf.save(LEVEL_FILE)

# 試作282 の重さの記録（場面の頭に 3〜4 秒の止まりが4回）: what a scene draws for the first time (a lamp's shadow, a material)
# has its shaders made then, mid-play. At the scene's start, under its card, a small hidden camera at her eye looks round
# once (eight ways, one a frame), so they are made before she can see anything
const WARM_PROPS := ["res://props/radio.glb", "res://props/tripod_case.glb", "res://props/police_car.glb", "res://props/police_head.glb",
	"res://props/minicam.glb", "res://props/cord_reel.glb", "res://props/mio_arm_l.glb", "res://props/mio_arm_r.glb",
	"res://props/police_body_nohead.glb", "res://props/police_pose_nohead.glb", "res://props/kiryu_arm_l.glb", "res://props/kiryu_arm_r.glb"]
func _warm(m: Node):
	if not (m is Node3D or m is Node) or not m.get("player"): return
	var pl = m.get("player")
	if not (pl is Node3D) or not pl.has_node("Head/Camera"): return
	var pc: Camera3D = pl.get_node("Head/Camera")
	var vp := SubViewport.new(); vp.size = Vector2i(320, 200); vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var cam := Camera3D.new(); cam.fov = 90.0; cam.attributes = pc.attributes; cam.environment = pc.environment
	vp.add_child(cam); m.add_child(vp); cam.current = true
	# 試作310 の感想 #39 (2〜5 秒の止まりが場面の途中に): the props a scene loads only when they are needed (the radio,
	# the police car, the camera case…) had their materials made then. They are held in front of this camera once too
	var held := Node3D.new(); cam.add_child(held); held.position = Vector3(0, 0, -2.0); held.scale = Vector3.ONE * 0.2
	for path in WARM_PROPS:
		if ResourceLoader.exists(path):
			var ps = load(path)
			if ps is PackedScene: held.add_child((ps as PackedScene).instantiate())
	for i in 9:
		get_tree().process_frame.connect(func():
			if not is_instance_valid(cam) or not is_instance_valid(pc): return
			cam.global_transform = Transform3D(Basis(Vector3.UP, TAU * float(i) / 8.0) * Basis(Vector3.RIGHT, -0.15), pc.global_position), CONNECT_ONE_SHOT)
		await get_tree().process_frame
	if is_instance_valid(vp): vp.queue_free()

func set_main(m: Node, w: String):
	main = m
	if w != where or cur.is_empty():
		where = w; cur = {"where": w, "q": level, "n": 0, "sum": 0.0, "over33": 0, "over50": 0, "ms": []}
		segs.append(cur)
	since_scene = 0.0; win_sum = 0.0; win_n = 0
	if level < 2: _apply(level)
	if OS.has_feature("template") or "--warm" in OS.get_cmdline_user_args(): _warm.call_deferred(m)

func user_chose(high: bool):   # Q
	auto = false; level = 2 if high else 1; _keep_level()
	notes.append("%s  Q キーで画質を%s に（自動の切り替えは止めた）" % [_clock(), "高" if high else "低"])

func _what_now() -> String:
	if not (main and is_instance_valid(main)): return ""
	# 試作313 #35: the stops were written with "()" (main has no clock of its own): the scene's own script has it
	var src: Object = main.get("story") if main.get("story") != null and is_instance_valid(main.get("story")) else main
	var t = src.get("t_now"); var c = src.get("cur")
	var say := ""
	if c is Dictionary:
		say = str(c.get("text", c.get("note", c.get("do", c.get("mission", "")))))
		if c.has("who"): say = String(c.who) + "：" + say
	if say.length() > 24: say = say.substr(0, 24) + "…"
	return ("場面の %.1f 秒" % float(t) if t != null else "") + ("、" + say if say != "" else "")

func _clock() -> String:
	var t := Time.get_ticks_msec() / 1000.0
	return "%d:%02d" % [int(t / 60.0), int(t) % 60]

var last_us := 0
func _process(_dt: float):
	var now := Time.get_ticks_usec()
	var ms := (now - last_us) / 1000.0 if last_us > 0 else 16.7   # the real time between frames (not the engine's delta)
	last_us = now
	var dt := ms / 1000.0
	since_scene += dt
	if not cur.is_empty() and since_scene > 1.5:   # the first frames of a scene are its loading, not its weight
		cur.n += 1; cur.sum += ms
		if ms > 33.4: cur.over33 += 1
		if ms > 50.0: cur.over50 += 1
		if (cur.ms as Array).size() < 60000: (cur.ms as Array).append(ms)
		# 試作310 の感想 #39（場面の途中で 2〜5 秒止まる）: each long stop is written with what was on screen then, so the
		# next 重さの記録 says where it was
		if ms > 400.0 and stalls < 40:
			stalls += 1
			notes.append("%s  %s：%.1f 秒止まった（%s）" % [_clock(), where, ms / 1000.0, _what_now()])
	# 試作125: at 最低 and still under 12 a second (a last resort: the baked bounce is brighter and flatter), the bounce light (VoxelGI) goes to the baked one, once a scene
	# 試作125 の重さの記録（第1章が「最低でも平均 5739.9 ms」）: a frame of the next scene's loading is not its weight
	if auto and level == 0 and since_scene > 4.0 and ms < 500.0 and main and is_instance_valid(main) and main.get("gi_mode") == 1 and main.get("voxel_gi"):
		win_sum += ms; win_n += 1
		if win_n >= 60 or win_sum > 3000.0:
			var avg0 := win_sum / win_n
			if avg0 > 80.0:
				main._set_gi(0)
				notes.append("%s  %s：最低でも平均 %.1f ms なので、照り返しを焼いた物に" % [_clock(), where, avg0])
				cur = {"where": where + "（焼いた照り返し）", "q": level, "n": 0, "sum": 0.0, "over33": 0, "over50": 0, "ms": []}; segs.append(cur)
				since_scene = 2.0
			win_sum = 0.0; win_n = 0
	if auto and level > 0 and since_scene > 4.0 and ms < 500.0 and main and is_instance_valid(main):
		win_sum += ms; win_n += 1
		if win_n >= 90 or win_sum > 3000.0:
			var avg := win_sum / win_n
			if avg > SLOW_MS:
				level -= 1; _apply(level); _keep_level()
				notes.append("%s  %s：平均 %.1f ms で重いので、画質を自動で%s に" % [_clock(), where, avg, ["最低", "低", "高"][level]])
				cur = {"where": where, "q": level, "n": 0, "sum": 0.0, "over33": 0, "over50": 0, "ms": []}; segs.append(cur)
				since_scene = 2.0
			win_sum = 0.0; win_n = 0
	write_t += dt
	if write_t > 10.0: write_t = 0.0; write()

func _apply(l: int):
	if not (main and is_instance_valid(main)): return
	main._quality(l >= 2)
	if l == 0:
		get_viewport().scaling_3d_scale = 0.5
		# 試作125 (ユーザー「明るすぎて夏希が白飛び」「明るすぎる」、123 を最低で): with one lamp's shadow, the others lit
		# through the walls and every room came out about half again as bright (NOTES 2026-11-15 夜). Two, as at 低
		main.shadow_n = 2
		main.trees_far(40.0)
		if main.env: main.env.volumetric_fog_enabled = false

func _notification(what):
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_EXIT_TREE: write()

func write():
	if not is_inside_tree(): return
	var dir := OS.get_executable_path().get_base_dir() if OS.has_feature("template") else ProjectSettings.globalize_path("user://")
	var f := FileAccess.open(dir.path_join(FILE), FileAccess.WRITE)
	if f == null: return
	var vp := get_viewport()
	f.store_line("重さの記録（遊び終わったら、このファイルをチャットに送ってください）")
	f.store_line("始めた時刻 %s　遊んだ時間 %s" % [started, _clock()])
	f.store_line("CPU %s（%d スレッド）　GPU %s %s　%s" % [OS.get_processor_name(), OS.get_processor_count(), RenderingServer.get_video_adapter_vendor(), RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_api_version()])
	f.store_line("画面 %s　ウィンドウ %s　内部の解像度 %.2f　いまの画質 %s　自動の切り替え %s" % [DisplayServer.screen_get_size(), get_window().size, vp.scaling_3d_scale, ["最低", "低", "高"][level], "あり" if auto else "なし（Q キー）"])
	f.store_line("")
	f.store_line("場面\t画質\t秒\t平均fps\t平均ms\t遅い1%のms\t最も遅いms\t33msを超えたコマ\t50msを超えたコマ")
	for s in segs:
		if s.n < 10: continue
		var a: Array = (s.ms as Array).duplicate(); a.sort()
		var p99: float = a[int(a.size() * 0.99)] if a.size() > 0 else 0.0
		var mx: float = a[a.size() - 1] if a.size() > 0 else 0.0
		f.store_line("%s\t%s\t%.0f\t%.1f\t%.1f\t%.1f\t%.0f\t%d\t%d" % [s.where, ["最低", "低", "高"][s.q], s.sum / 1000.0, 1000.0 * s.n / maxf(s.sum, 1.0), s.sum / s.n, p99, mx, s.over33, s.over50])
	if not notes.is_empty():
		f.store_line("")
		for n in notes: f.store_line(n)
	f.close()
