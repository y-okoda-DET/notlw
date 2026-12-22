## 遊びの途中で止める（2026-12-14、やること一覧 2-09。ユーザー「そうだね、ポーズメニューにしよう」）。Esc（パッドはメニューの
## ボタン）で開き、もう一度 Esc か CONTINUE で戻る。題名画面の OPTIONS と同じ頁（同じ字、同じ並び、右下に寄せる）を、題名画面の
## 地の色で画面を全部覆った上に出す（作品世界の外でよいのは題名画面だけ、の例外をこの頁にも広げる：決定事項 2026-12-14）。
## 止めている間は、木を止め（get_tree().paused）、時の速さを 0 にする（create_timer の多くは止めても進むため）。音も止まる。
## QUIT は題名画面へ戻る（いまの章の頭から CONTINUE できる。章の頭で保存しているので）。
extends CanvasLayer

const ORANGE := Color(0.91, 0.46, 0.27)
const PAPER := Color(0.945, 0.925, 0.875)
const INK := Color(0.03, 0.13, 0.14)
const LOGO_AT := Vector2(77, 350)
const LOGO_FOOT := 957.8
const RIGHT := 1770.0
const ROW := 62.0
const SIZE := 36
const SPACING := 6
const Title = preload("res://scripts/title.gd")
const Proof = preload("res://scripts/proof.gd")
const Type = preload("res://scripts/type.gd")

static var open := false
var main: Node
var u := 1.0
var o := Vector2.ZERO
var font: FontVariation
var rows := []
var sel := 0
var mark: ColorRect
var keep_scale := 1.0
var keep_mouse := Input.MOUSE_MODE_VISIBLE

static func toggle(m: Node):
	if open: return
	var p = load("res://scripts/pause.gd").new(); p.main = m; p.name = "Pause"
	m.get_tree().root.add_child(p)

func _ready():
	open = true
	layer = 110
	process_mode = Node.PROCESS_MODE_ALWAYS
	keep_scale = Engine.time_scale; keep_mouse = Input.mouse_mode
	get_tree().paused = true; Engine.time_scale = 0.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var vs := get_viewport().get_visible_rect().size
	u = minf(vs.x / 1920.0, vs.y / 1080.0); o = Vector2((vs.x - 1920.0 * u) * 0.5, vs.y - 1080.0 * u)
	font = FontVariation.new(); font.base_font = load("res://fonts/Anton-Regular.ttf"); font.spacing_glyph = int(SPACING * u)
	font.fallbacks = [Type.say()]   # (日本語: the lines' type, where Anton has no glyph)
	var bg := ColorRect.new(); bg.color = INK; bg.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(bg)
	var logo := TextureRect.new(); logo.texture = load("res://ui/title_logo_misreg.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.position = o + LOGO_AT * u; logo.size = logo.texture.get_size() * u
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE; logo.modulate.a = 0.35; add_child(logo)
	mark = ColorRect.new(); mark.color = ORANGE; mark.size = Vector2(24, 6) * u; mark.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(mark)
	var vl := Label.new(); vl.text = load("res://scripts/main.gd").version(); vl.mouse_filter = Control.MOUSE_FILTER_IGNORE   # 2-20
	vl.add_theme_font_size_override("font_size", int(15 * u)); vl.add_theme_color_override("font_color", Color(0.92, 0.9, 0.85, 0.45))
	vl.position = Vector2(24, 18) * u; add_child(vl)
	_rows(0)
	t0 = Time.get_ticks_msec()
	print("PAUSE open t=%d lines=%d" % [t0, _said()])

# check runs: --pauseshot=<png> saves the page a second after it opens; --pausehold=<s> closes it by itself after s real seconds
var t0 := 0
var shot_done := false
func _process(_dt):
	var el := (Time.get_ticks_msec() - t0) / 1000.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pauseshot=") and not shot_done and el > 1.0:
			shot_done = true; get_viewport().get_texture().get_image().save_png(a.substr(12)); print("PAUSE shot ", a.substr(12))
		if a.begins_with("--pausehold=") and el > float(a.substr(12)): _close(); return

func _said() -> int:   # how many lines the story has shown (the check: nothing goes on while it is up)
	var st = main.get("story") if main and is_instance_valid(main) else null
	return int(st.get("said_n")) if st and is_instance_valid(st) and st.get("said_n") != null else -1

func _items() -> Array:
	var p := Title._prefs()
	var q: bool = bool(p.get("q", true)); var v: int = int(p.get("vol", 2)); var sv: int = int(p.get("sens", 3))
	return [["cont", "CONTINUE"],
		["lang", "LANGUAGE  " + ("ENGLISH" if TranslationServer.get_locale().begins_with("en") else "日本語")],
		["q", "QUALITY  " + ("HIGH" if q else "LOW")], ["vol", "VOLUME  " + ["I", "II", "III"][clampi(v - 1, 0, 2)]],
		["bright", "BRIGHTNESS  " + Proof.NAMES[Proof.level(p) - 1]],
		["sens", "LOOK SPEED  " + ["I", "II", "III", "IV", "V"][clampi(sv - 1, 0, 4)]], ["inv", "INVERT LOOK  " + ("ON" if bool(p.get("inv", false)) else "OFF")],
		["subs", "SUBTITLES  " + ("CLEAR" if bool(p.get("subs", false)) else "NORMAL")],
		["eadv", "DIALOGUE  " + ("PRESS E" if bool(p.get("eadv", false)) else "AUTO")], ["quit", "QUIT"]]

func _rows(first: int):
	for r in rows: (r.lb as Node).queue_free()
	rows = []
	var items := _items(); var n := items.size()
	for i in n:
		var lb := Label.new(); lb.text = String(items[i][1])
		lb.add_theme_font_override("font", font)
		lb.add_theme_font_size_override("font_size", int(SIZE * u))
		lb.add_theme_color_override("font_color", PAPER); lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(lb)
		var sz := lb.get_combined_minimum_size()
		var asc: float = font.get_ascent(int(SIZE * u))
		var foot := o.y + LOGO_FOOT * u - (n - 1 - i) * ROW * u
		lb.position = Vector2(o.x + RIGHT * u - sz.x, foot - asc)
		rows.append({"key": items[i][0], "lb": lb, "foot": foot, "asc": asc})
	sel = clampi(first, 0, n - 1)
	_show()

func _show():
	for i in rows.size(): (rows[i].lb as Label).modulate.a = 1.0 if i == sel else 0.59
	var r: Dictionary = rows[sel]
	mark.position = Vector2((r.lb as Label).position.x - 46.0 * u, float(r.foot) - float(r.asc) * 0.45 - 3.0 * u)

func _move(d: int):
	sel = (sel + d + rows.size()) % rows.size(); _show(); _tick()

func _choose():
	var k: String = rows[sel].key
	var p := Title._prefs()
	match k:
		"cont": _close(); return
		"quit": _quit(); return
		"lang":
			p["lang"] = "ja" if TranslationServer.get_locale().begins_with("en") else "en"; Title._save_prefs(p)
			TranslationServer.set_locale(String(p.lang))
		"q":
			p["q"] = not bool(p.get("q", true)); Title._save_prefs(p)
			if main and is_instance_valid(main): main._quality(bool(p.q)); main.SET["q"] = bool(p.q)
		"vol": p["vol"] = (int(p.get("vol", 2)) % 3) + 1; Title._save_prefs(p); Title._apply_vol()
		"bright": p["bright"] = (Proof.level(p) % 5) + 1; Title._save_prefs(p); Proof.apply(int(p.bright))   # (the night itself is behind the page)
		"sens": p["sens"] = (int(p.get("sens", 3)) % 5) + 1; Title._save_prefs(p); _player_prefs()
		"inv": p["inv"] = not bool(p.get("inv", false)); Title._save_prefs(p); _player_prefs()
		"subs", "eadv":
			p[k] = not bool(p.get(k, false)); Title._save_prefs(p)
			var st = main.get("story") if main and is_instance_valid(main) else null
			if k == "eadv" and st and is_instance_valid(st) and "e_adv" in st: st.e_adv = bool(p.eadv)
	_tick(); _rows(sel)

func _player_prefs():
	var pl = main.get("player") if main and is_instance_valid(main) else null
	if pl and is_instance_valid(pl) and pl.has_method("read_prefs"): pl.read_prefs()

func _close():
	print("PAUSE close lines=%d" % _said())
	get_tree().paused = false; Engine.time_scale = keep_scale
	Input.mouse_mode = keep_mouse
	open = false; queue_free()

func _quit():
	print("PAUSE quit")
	get_tree().paused = false; Engine.time_scale = 1.0
	open = false
	if main and is_instance_valid(main): main.to_title()
	queue_free()

func _tick():
	var path := "res://sound/dial_tick.wav"
	if not ResourceLoader.exists(path): path = "res://sound/dial_tick.ogg"
	if not ResourceLoader.exists(path): return
	var a := AudioStreamPlayer.new(); a.stream = load(path); a.volume_db = -8.0; a.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(a); a.play(); a.finished.connect(a.queue_free)

func _input(e):
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_ESCAPE: _close()
			KEY_W, KEY_UP: _move(-1)
			KEY_S, KEY_DOWN: _move(1)
			KEY_E, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE: _choose()
		get_viewport().set_input_as_handled()
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP: _move(-1)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN: _move(1)
		elif e.button_index == MOUSE_BUTTON_LEFT:
			var i := _row_under(e.position)
			if i >= 0: sel = i; _choose()
		get_viewport().set_input_as_handled()
	elif e is InputEventMouseMotion:
		var i := _row_under(e.position)
		if i >= 0 and i != sel: sel = i; _show()
		get_viewport().set_input_as_handled()

func _row_under(p: Vector2) -> int:
	for i in rows.size():
		var lb: Label = rows[i].lb
		if Rect2(lb.position - Vector2(60, 6) * u, lb.size + Vector2(70, 12) * u).has_point(p): return i
	return -1
