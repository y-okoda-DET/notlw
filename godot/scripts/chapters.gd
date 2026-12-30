## 章の目次（やること一覧 2-11、試作339。応募の版だけ）。F5 で開く。どの章でも、証言の部屋でも開ける（Key が木の根に居続ける）。
## 開いている間は pause.gd と同じく木と時の速さを止める。もう一度 F5 か Esc で戻る。
extends CanvasLayer
const Type = preload("res://scripts/type.gd")

# やること一覧 2-11（試作339）: the judges' build (the one zip: its exe is NightOfTheLivingWitness.exe, build.sh) has the
# list too, as a chapter index on the card's paper: rows in the player's language, 2時半の扉 as a row of its own, a mark
# on the nine rows of the short route (序章 → 行きの車 → 23時の扉 → 2時半の扉 → 3時半 → 地下 → 第6章 → 証言 三 → 第11章). The user's own builds (RULES.exe)
# do not. A chapter begun from the index is not kept for CONTINUE, and the night it begins in has nothing done in it
# (the optional acts: the cut hand, the charged phone and the rest, all "not done"). --chapters: the index on a dev run
# rows: [group (ja), group (en), item (ja), item (en), play, state, "r" = on the short route, column 0 the night / 1 after]
const INDEX := [
	["序章", "Prologue", "夜明け（5時）", "Dawn, 5:00 a.m.", "ch0", "", "r", 0],
	["第1章", "Chapter 1", "行きの車", "The drive", "ch1car", "", "r", 0],
	["第1章", "Chapter 1", "夕方", "Evening", "ch1", "", "", 0],
	["第2章", "Chapter 2", "20時、停電から", "8:00 p.m., the blackout", "ch1", "card2", "", 0],
	["第2章", "Chapter 2", "21時と22時", "9:00 and 10:00 p.m.", "h21", "", "", 0],
	["第2章", "Chapter 2", "23時の扉", "11:00 p.m., the door", "door", "", "r", 0],
	["第3章", "Chapter 3", "零時から2時", "Midnight to 2:00 a.m.", "ch3", "", "", 0],
	["第3章", "Chapter 3", "2時半の扉", "2:30 a.m., the door", "ch3", "t230", "r", 0],
	["第4章", "Chapter 4", "3時半", "3:30 a.m.", "ch4", "", "r", 0],
	["第5章", "Chapter 5", "地下（4時）", "The cellar, 4:00 a.m.", "ch5", "", "r", 0],
	["第6章", "Chapter 6", "片づけ（4時20分）", "Cleanup, 4:20 a.m.", "ch6", "", "r", 0],
	["証言", "Testimony", "一", "I", "i1", "", "", 1],
	["第7章", "Chapter 7", "監督（同じ夜の2時）", "The director, 2:00 a.m. the same night", "ch8", "", "", 1],
	["証言", "Testimony", "二", "II", "i2", "", "", 1],
	["第8章", "Chapter 8", "去年の夏", "Last summer", "ch7", "", "", 1],
	["証言", "Testimony", "三", "III", "i3", "", "r", 1],
	["第9章", "Chapter 9", "再生", "Playback", "ch11", "", "r", 1]]
# 2026-12-21（ユーザー「その場面をプレイしてもらうことで魅力は伝わるかがやや不安。前提となる体験が抜けている」）: a route
# row begun from the index first shows one page of her account of what was skipped: her own lines (澪＊) from those scenes,
# word for word, no new text. Keyed by play + state. After the drive comes 23:00; 2:30 → 3:30 → 4:00 follow one another
# in the game; after 第6章 the route skips two testimonies
const INDEX_PAGES := {
	"door": ["八時ごろには、外はひどい雨になっていました。", "何回目かの本番の途中で、電気が消えたんです。", "窓に、板を打ちつけました。釘が、なかなか入らなくて。",
		"九時ごろには、みんな居間に集まっていました。ラジオは、同じ放送を繰り返していました。", "放送の続きを、みんな待っていたので。夏希には、悪いことをしたと思っています。",
		"夏希は、車へ行きました。止めなかったのは、夏希が自分で決めたことだったからです。", "細い窓から、車の中の明かりが見えました。ラジオを聞いているのか、ずっと、点いたままでした。"],
	"ch3t230": ["零時ごろ、大河くんが地下から上がってきました。発電機に、燃料を足しに行っていたんです。", "大河くんは、自分から下りていきました。閂は、大河くんが自分でかけました。",
		"最後の一か所をふさぐと、家が、静かになったような気がしました。", "桐生さんは自分のカメラを、三脚から外していました。",
		"桐生さんは、助けを呼びに行きました。", "一緒に行けばよかったのでしょうか。"],
	"i3": ["地下の扉は、開いたままでした。下からは、発電機の音しか、しませんでした。", "夏希は、毛布の下で、動きませんでした。",
		"玄関の靴は、三人ぶんでした。そろえたままでした。", "外は、もう、明るくなりかけていました。"]}
# the index's page, on the card's paper: two columns, the night (played in order) and what comes after it; in each, a
# chapter's name once, and its parts under it. The short route's rows in full ink with a diamond; the others a
# little lighter, still plainly to be chosen. Up/Down (or the mouse) to choose, Enter to begin; the title's orange dash
# marks the chosen row
static func draw_index(layer: CanvasLayer):
	var M = load("res://scripts/main.gd")
	var vs: Vector2 = layer.get_viewport().get_visible_rect().size
	var u: float = vs.y / 1080.0
	var en := TranslationServer.get_locale().begins_with("en")
	var bg := ColorRect.new(); bg.color = M.CARD_BG; bg.set_anchors_preset(Control.PRESET_FULL_RECT); bg.mouse_filter = Control.MOUSE_FILTER_IGNORE; layer.add_child(bg)
	var font: Font = Type.say()
	var soft = M.CARD_INK * Color(1, 1, 1, 0.72)
	var head = M._card_label("Chapters" if en else "章を選ぶ", int(40 * u), font, M.CARD_INK)
	head.position = Vector2(200, 84) * u; bg.add_child(head)
	var lines: Array = ["This is made to be played from the start, in order.",
		"Short on time? Play the nine marked scenes in order from the top to follow the main story.",
		"Up/Down or mouse to select, Enter to begin. Press F5 anytime during play to reopen this menu."] if en else [
		"はじめから順に遊ぶように作っています。",
		"時間が限られているときは、印の9つを上から順にどうぞ。物語の大筋がつながります。",
		"上下かマウスで選び、Enter で始めます。遊んでいる途中でも、F5 でこの目次を開けます。"]
	for i in lines.size():
		var l = M._card_label(lines[i], int(22 * u), font, soft); l.position = Vector2(200, 146 + i * 34) * u; bg.add_child(l)
	var cols := [["The night", "その夜"], ["After", "そのあと"]]
	var colx := [200.0, 965.0]
	var ix := [300.0, 250.0]   # the items, from the column (2026-12-30: "The director, 2:00 a.m. the same night" ran off the right edge)
	var rects := []
	var rows := []
	var y := [352.0, 352.0]
	var last := ["", ""]
	for c in 2:
		var ch = M._card_label(cols[c][0] if en else cols[c][1], int(24 * u), font, soft); ch.position = Vector2(colx[c], 296) * u; bg.add_child(ch)
		var rule := ColorRect.new(); rule.color = M.CARD_INK * Color(1, 1, 1, 0.35); rule.size = Vector2(700, 1.5) * u; rule.position = Vector2(colx[c], 332) * u; bg.add_child(rule)
	for i in INDEX.size():
		var r: Array = INDEX[i]
		var c: int = r[7]
		var grp: String = r[1] if en else r[0]
		if grp != last[c] and last[c] != "": y[c] += 14.0
		var route: bool = r[6] == "r"
		var ink = M.CARD_INK if route else M.CARD_INK * Color(1, 1, 1, 0.84)
		if grp != last[c]:
			var g = M._card_label(grp, int(26 * u), font, ink); g.position = Vector2(colx[c] + 30, y[c]) * u; bg.add_child(g)
		last[c] = grp
		if route:
			var mk := ColorRect.new(); mk.color = M.CARD_INK; mk.size = Vector2(10, 10) * u; mk.pivot_offset = mk.size / 2.0
			mk.rotation = PI / 4.0; mk.position = Vector2(colx[c] + ix[c] - 32, y[c] + 13) * u; bg.add_child(mk)
		var lb = M._card_label(String(r[3] if en else r[2]), int(28 * u), font, ink); lb.position = Vector2(colx[c] + ix[c], y[c]) * u; bg.add_child(lb)
		var dash := ColorRect.new(); dash.color = Color(0.91, 0.46, 0.27); dash.size = Vector2(22, 5) * u; dash.position = Vector2(colx[c] - 8, y[c] + 17) * u
		dash.visible = false; bg.add_child(dash)
		rects.append(Rect2(Vector2(colx[c] - 20, y[c] - 6) * u, Vector2(760, 46) * u))
		rows.append(dash)
		y[c] += 46.0
	var grain := ColorRect.new(); grain.set_anchors_preset(Control.PRESET_FULL_RECT); grain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new(); sh.code = M.CARD_GRAIN
	var gm := ShaderMaterial.new(); gm.shader = sh; grain.material = gm
	bg.add_child(grain)
	layer.set_meta("rects", rects); layer.set_meta("dashes", rows)
	mark_row(layer, 0)

# her account of the skipped scenes, on the card's paper: a small head, her lines as the testimony is set elsewhere
# (left, one under another), and how to go on
static func draw_account(layer: CanvasLayer, lines: Array):
	var M = load("res://scripts/main.gd")
	var vs: Vector2 = layer.get_viewport().get_visible_rect().size
	var u: float = vs.y / 1080.0
	var en := TranslationServer.get_locale().begins_with("en")
	var bg := ColorRect.new(); bg.color = M.CARD_BG; bg.set_anchors_preset(Control.PRESET_FULL_RECT); bg.mouse_filter = Control.MOUSE_FILTER_IGNORE; layer.add_child(bg)
	var font: Font = Type.say()
	var soft = M.CARD_INK * Color(1, 1, 1, 0.72)
	var fs = int(30 * u)
	var step := 58.0
	var y: float = (1080.0 - 70.0 - lines.size() * step * 1.4 - 90.0) / 2.0
	var head = M._card_label("Mio's account of what came before" if en else "ここまでのことを、澪はこう話している", int(24 * u), font, soft)
	head.position = Vector2(420, y) * u; bg.add_child(head)
	y += 70.0
	var I: Script = load("res://scripts/interview.gd")
	for l in lines:
		var t: String = I.wrap_ja(String(TranslationServer.translate(String(l))), 38)   # (the testimony's own line breaking)
		var lb = M._card_label(t, fs, font, M.CARD_INK)
		lb.position = Vector2(420, y) * u; bg.add_child(lb)
		y += step + (t.count("\n")) * font.get_height(fs) / u
	var go = M._card_label("Enter to begin" if en else "Enter で始める", int(22 * u), font, soft)
	go.position = Vector2(420, y + 40) * u; bg.add_child(go)
	var grain := ColorRect.new(); grain.set_anchors_preset(Control.PRESET_FULL_RECT); grain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new(); sh.code = M.CARD_GRAIN
	var gm := ShaderMaterial.new(); gm.shader = sh; grain.material = gm
	bg.add_child(grain)

static func mark_row(layer: CanvasLayer, i: int):
	var d: Array = layer.get_meta("dashes")
	i = wrapi(i, 0, d.size())
	for k in d.size(): (d[k] as ColorRect).visible = k == i
	layer.set_meta("sel", i)

static func build() -> bool:   # the judges' one zip (its exe's name, build.sh), or a dev run with --chapters
	return OS.get_executable_path().get_file().get_basename() == "NightOfTheLivingWitness" or "--chapters" in OS.get_cmdline_user_args()

class Key extends Node:   # on the root from the first scene on
	func _ready(): process_mode = Node.PROCESS_MODE_ALWAYS
	func _input(e):
		if not (e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_F5): return
		if load("res://scripts/pause.gd").open or get_tree().root.has_node("Chapters"): return
		get_viewport().set_input_as_handled()
		var c: Node = load("res://scripts/chapters.gd").new(); c.name = "Chapters"; get_tree().root.add_child(c)

var paged := []            # the row whose account page is up ([]: the index)
var keep_scale := 1.0
var keep_mouse := Input.MOUSE_MODE_VISIBLE
func _ready():
	layer = 120; process_mode = Node.PROCESS_MODE_ALWAYS
	keep_scale = Engine.time_scale; keep_mouse = Input.mouse_mode
	get_tree().paused = true; Engine.time_scale = 0.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	draw_index(self)

func _close():
	get_tree().paused = false; Engine.time_scale = keep_scale; Input.mouse_mode = keep_mouse
	name = "ChaptersOld"; queue_free()

func _input(e):
	var click: bool = e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT
	var key: int = e.keycode if e is InputEventKey and e.pressed and not e.echo else 0
	if e is InputEventKey or e is InputEventMouse: get_viewport().set_input_as_handled()
	if key in [KEY_ESCAPE, KEY_F5]: _close(); return
	var yes: bool = key in [KEY_E, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]
	if not paged.is_empty():
		if yes or click: _go(paged)
		return
	var sel: int = get_meta("sel")
	match key:
		KEY_W, KEY_UP: mark_row(self, sel - 1)
		KEY_S, KEY_DOWN: mark_row(self, sel + 1)
		KEY_A, KEY_LEFT, KEY_D, KEY_RIGHT: mark_row(self, _across(sel))
	if yes: _choose(INDEX[sel])
	if click or e is InputEventMouseMotion:
		var rects: Array = get_meta("rects")
		for k in rects.size():
			if (rects[k] as Rect2).has_point(e.position):
				mark_row(self, k)
				if click: _choose(INDEX[k])
				return

static func _across(i: int) -> int:   # the other column's row, as far down it as this one
	var mine := range(INDEX.size()).filter(func(k): return INDEX[k][7] == INDEX[i][7])
	var other := range(INDEX.size()).filter(func(k): return INDEX[k][7] != INDEX[i][7])
	return other[mini(mine.find(i), other.size() - 1)]

func _choose(r: Array):
	var pg: String = r[4] + r[5]
	if not INDEX_PAGES.has(pg): _go(r); return
	for n in get_children(): n.queue_free()
	paged = r; draw_account(self, INDEX_PAGES[pg])

func _go(r: Array):
	var M = load("res://scripts/main.gd"); var T = load("res://scripts/title.gd"); var O = load("res://scripts/order.gd")
	var tree := get_tree(); var play: String = r[4]
	print("CHAPTERS go ", play, " ", r[5])
	_close(); Engine.time_scale = 1.0
	T.clear_night(); T.INDEX_RUN = true
	M.TIME = ""; M.CH3_AT = r[5] if play == "ch3" else ""; M.DEV_STATE = r[5] if play != "ch3" else ""
	var ms := tree.root.find_children("*", "", true, false).filter(func(n): return n.get_script() == M)
	# the interview room (no main in the tree): it goes at once. Taken down the usual way, its running talk goes on for a
	# frame outside the tree, races to its end and starts the next chapter over the one chosen
	if ms.is_empty() and tree.current_scene: tree.current_scene.free()
	if play == "door":
		if ms.size() > 0: ms[0].to_night(true)
		else:
			M.SCENE = "night"; M.FROM_STORY = true
			tree.change_scene_to_file(String(ProjectSettings.get_setting("application/run/main_scene")))
	elif play in O.LATE_ORDER and play != "ch6": O.start(self, play)
	else: O._to_house(tree, play)
