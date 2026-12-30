## 明るさ（改善点の提案 2026-12-22 の 6、ユーザー「採る」）。試し刷りの一枚：夜の刷りのいちばん濃い所に、その夜の時刻が
## 後の時刻ほど地に近い濃さで刷ってある。最後の「三時半」がかろうじて読める濃さに合わせる。はじめての NEW GAME の前に一度だけ
## 出し（title.gd）、あとは OPTIONS の BRIGHTNESS から。ポーズの中では、夜の画そのものを見ながら替える（pause.gd）。
## 仕組みは shaders/riso2.gdshader の screen_lift（刷り上がりの暗い所を持ち上げる。II が標準で、刷りは一画素も変わらない）
extends Control
const Type = preload("res://scripts/type.gd")
const LIFT := [0.88, 1.0, 1.12, 1.25, 1.4]   # I..V
const NAMES := ["I", "II", "III", "IV", "V"]
const DARK := Color(0.0, 0.199, 0.138)         # the night print's darkest: paper * both inks (riso2.gdshader)
const PALE := Color(0.925, 0.90, 0.84)
const HOURS := [["二十時", "8:00", 0.42], ["二十一時", "9:00", 0.26], ["二十二時", "10:00", 0.17], ["二十三時", "11:00", 0.115],
	["零時", "12:00", 0.08], ["二時", "2:00", 0.055], ["三時半", "3:30", 0.034]]   # how much of the paper is in the letters

static func level(p: Dictionary) -> int:
	for a in OS.get_cmdline_user_args():   # check pictures
		if a.begins_with("--bright="): return clampi(int(a.substr(9)), 1, 5)
	return clampi(int(p.get("bright", 2)), 1, 5)
static func apply(lv: int): RenderingServer.global_shader_parameter_set("screen_lift", LIFT[clampi(lv, 1, 5) - 1])

var lv := 2
var u := 1.0
var o := Vector2.ZERO
var ground: ColorRect
var hours: Array = []
var picks: Array = []
var go: Label

func _lifted(c: Color) -> Color:
	var g: float = 1.0 / LIFT[lv - 1]
	return Color(pow(c.r, g), pow(c.g, g), pow(c.b, g))

func _lb(text: String, size: float, at: Vector2, col: Color) -> Label:
	var l := Label.new(); l.text = text; l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", Type.say()); l.add_theme_font_size_override("font_size", int(size * u))
	l.add_theme_color_override("font_color", col); l.position = o + at * u; add_child(l)
	return l

func setup(first: int):
	lv = first
	set_anchors_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE
	var en := TranslationServer.get_locale().begins_with("en")
	ground = ColorRect.new(); ground.size = get_viewport().get_visible_rect().size; ground.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(ground)
	var soft := PALE * Color(1, 1, 1, 0.62)
	_lb("Proof print" if en else "試し刷り", 40, Vector2(200, 170), PALE * Color(1, 1, 1, 0.8))
	_lb("Set the ink so that \"3:30,\" at the far right, is just barely readable." if en else "いちばん右の「三時半」が、かろうじて読める濃さに合わせてください。", 26, Vector2(200, 240), soft)
	var x := 200.0
	for h in HOURS:
		var l := _lb(h[1] if en else h[0], 62, Vector2(x, 455), PALE)
		hours.append(l); x += Type.say().get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(62 * u)).x / u + 46.0
	for i in 5:
		picks.append(_lb(NAMES[i], 40, Vector2(200 + i * 92, 730), PALE))
	go = _lb("Enter to print at this level" if en else "Enter で、この濃さにする", 26, Vector2(200, 850), PALE * Color(1, 1, 1, 0.8))
	_lb("Use Left/Right or the mouse to adjust. You can change this anytime in OPTIONS." if en else "左右かマウスで選びます。あとから OPTIONS でも替えられます。", 22, Vector2(200, 900), soft)
	_draw_level()

func _draw_level():
	ground.color = _lifted(DARK)
	for i in hours.size(): (hours[i] as Label).add_theme_color_override("font_color", _lifted(DARK.lerp(PALE, HOURS[i][2])))
	for i in 5: (picks[i] as Label).add_theme_color_override("font_color", PALE if i == lv - 1 else PALE * Color(1, 1, 1, 0.38))
	apply(lv)

func step(d: int): lv = clampi(lv + d, 1, 5); _draw_level()

func _has(l: Label, p: Vector2) -> bool: return Rect2(l.position - Vector2(18, 10) * u, l.get_combined_minimum_size() + Vector2(36, 20) * u).has_point(p)
# where a click landed: a level (1..5), 0 = print it, -1 = nothing
func at(p: Vector2) -> int:
	for i in 5:
		if _has(picks[i], p): return i + 1
	return 0 if _has(go, p) else -1
