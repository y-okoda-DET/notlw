## パッド（コントローラー）で遊ぶ（2026-12-10、ユーザーが採った UI の検証「パッドで遊べない。案内の字が入力に合わせて変わらない」）。
## ゲームの中はキーとマウスで書かれている（Input.is_key_pressed(KEY_E) など、各章のスクリプトに散らばっている）。
## ここで、パッドの入力をキーとマウスの入力に置き換えて流し込む（Input.parse_input_event）。各章のスクリプトは変えない。
## 割り当て（Xbox 型の名前。PlayStation 型は同じ位置のボタン）：
##   左スティック … W A S D（歩く）　　右スティック … マウスの動き（見る）
##   A … E（調べる・決める）　B … Q（板打ちでその窓を終える）　X … R（巻き戻し）　Y … F（早送り）
##   LT … 右クリック（のぞく・耳を当てる・ラジオを上げる）　RT … 左クリック（振る）
##   LB／RB … ホイール（選ぶ・傾ける）　十字キー … W A S D（選ぶ・寄る）　ビュー … Tab（絵コンテ）　メニュー … Esc
## 最後に触ったのがパッドなら active が真になり、案内の字（story.gd Tw）がパッドのボタンの名前に変わる。
extends Node

static var active := false
const ME := 77                     # the device id on the events made here (so they do not switch active back off)
const DEAD := 0.28
const LOOK := 900.0                # px/s of mouse motion at full right stick (the player's own speed setting multiplies it)
var held := {}                     # keycode -> true while the stick holds it
var trig := {JOY_AXIS_TRIGGER_LEFT: false, JOY_AXIS_TRIGGER_RIGHT: false}

const BUTTON_KEY := {
	JOY_BUTTON_A: KEY_E, JOY_BUTTON_B: KEY_Q, JOY_BUTTON_X: KEY_R, JOY_BUTTON_Y: KEY_F,
	JOY_BUTTON_BACK: KEY_TAB, JOY_BUTTON_START: KEY_ESCAPE,
	JOY_BUTTON_DPAD_UP: KEY_W, JOY_BUTTON_DPAD_DOWN: KEY_S, JOY_BUTTON_DPAD_LEFT: KEY_A, JOY_BUTTON_DPAD_RIGHT: KEY_D,
}

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS

func _input(e: InputEvent):
	if e.device == ME: return
	if e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf((e as InputEventJoypadMotion).axis_value) > DEAD):
		if not active: active = true; Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif e is InputEventKey or e is InputEventMouseButton or (e is InputEventMouseMotion and (e as InputEventMouseMotion).relative.length() > 2.0):
		active = false
	if e is InputEventJoypadButton:
		var b := (e as InputEventJoypadButton).button_index
		if BUTTON_KEY.has(b): _key(BUTTON_KEY[b], e.pressed)
		elif b == JOY_BUTTON_LEFT_SHOULDER and e.pressed: _wheel(MOUSE_BUTTON_WHEEL_UP)
		elif b == JOY_BUTTON_RIGHT_SHOULDER and e.pressed: _wheel(MOUSE_BUTTON_WHEEL_DOWN)

func _process(dt: float):
	if Input.get_connected_joypads().is_empty(): return
	var j: int = Input.get_connected_joypads()[0]
	# the left stick: W A S D, held while the stick is over the dead zone
	var lx := Input.get_joy_axis(j, JOY_AXIS_LEFT_X); var ly := Input.get_joy_axis(j, JOY_AXIS_LEFT_Y)
	_stick(KEY_W, ly < -0.45); _stick(KEY_S, ly > 0.45); _stick(KEY_A, lx < -0.45); _stick(KEY_D, lx > 0.45)
	# the right stick: the mouse's motion (a curve, so a small push looks slowly)
	var r := Vector2(Input.get_joy_axis(j, JOY_AXIS_RIGHT_X), Input.get_joy_axis(j, JOY_AXIS_RIGHT_Y))
	if r.length() > DEAD:
		var k := (r.length() - DEAD) / (1.0 - DEAD)
		var m := InputEventMouseMotion.new(); m.device = ME
		m.relative = r.normalized() * k * k * LOOK * dt
		Input.parse_input_event(m)
	# the triggers: the mouse's buttons
	for ax in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
		var on := Input.get_joy_axis(j, ax) > 0.5
		if on != trig[ax]:
			trig[ax] = on
			var b := InputEventMouseButton.new(); b.device = ME; b.pressed = on
			b.button_index = MOUSE_BUTTON_RIGHT if ax == JOY_AXIS_TRIGGER_LEFT else MOUSE_BUTTON_LEFT
			b.position = get_viewport().get_visible_rect().size * 0.5
			Input.parse_input_event(b)

func _stick(k: Key, on: bool):
	if on == held.has(k): return
	if on: held[k] = true
	else: held.erase(k)
	_key(k, on)

func _key(k: Key, on: bool):
	var e := InputEventKey.new(); e.device = ME; e.keycode = k; e.physical_keycode = k; e.pressed = on
	Input.parse_input_event(e)

func _wheel(b: MouseButton):
	for on in [true, false]:
		var e := InputEventMouseButton.new(); e.device = ME; e.button_index = b; e.pressed = on
		e.position = get_viewport().get_visible_rect().size * 0.5
		Input.parse_input_event(e)

# the prompts: a line that tells which key to press says the pad's button instead, while the pad is what she last touched
const SWAP := [
	# (a hand that holds and moves: the trigger, not Ａ. The thumb is on the stick)
	["［Ｅ（押したまま）マウス", "［ＲＴ（押したまま）右スティック"], ["［Ｅ（押したまま）端を", "［ＲＴ（押したまま）端を"], ["［Ｅ（押したまま）板の端", "［ＲＴ（押したまま）板の端"], ["Ｅ（押したまま）　貼りはじめる", "ＲＴ（押したまま）　貼りはじめる"],
	["Ｅ（左クリック）", "Ａ"], ["ＷＡＳＤ", "左スティック"], ["Ｗ／Ｓ", "十字キー"], ["右クリック", "ＬＴ"], ["右ボタン", "ＬＴ"],
	["左クリック", "ＲＴ"], ["ホイール", "ＬＢ／ＲＢ"], ["マウス", "右スティック"], ["Ｔａｂ", "ビュー"], ["Tab", "ビュー"],
	["　　Ｆ１２ 画面の保存", ""], ["Ｆ１２ 画面の保存", ""], ["　Ｅｓｃ マウス解放", ""], ["Ｅｓｃ マウス解放", ""],
	["Ｅ", "Ａ"], ["Ｆ（", "Ｙ（"], ["Ｒ　", "Ｘ　"], ["Ｗ　", "左スティック　"], ["Ｗ ", "左スティック "], ["Ｓ ", "左スティック "], ["［Ｓ　", "［左スティック下　"], ["Ｑ", "Ｂ"],
]
# 試作339（やること一覧 2-01④「パッドのボタンの置き換え表に英語」）: the same for the English lines (lang/text.csv en)
const SWAP_EN := [
	["[E (hold) + Mouse", "[RT (hold) + Right stick"], ["[E (hold)  Pinch", "[RT (hold)  Pinch"], ["[E (hold)  Grab", "[RT (hold)  Grab"], ["E (hold)  Start", "RT (hold)  Start"],
	["    F12  Screenshot", ""], ["   F12  Screenshot", ""], ["F12  Screenshot", ""], ["   Esc  Free the mouse", ""], ["Esc  Free the mouse", ""],
	["E (left click)", "A"], ["WASD", "Left stick"], ["W/S", "D-pad"], ["Right click", "LT"], ["Right button", "LT"],
	["Left click", "RT"], ["Wheel", "LB/RB"], ["Mouse", "Right stick"], ["the mouse", "the right stick"], ["Tab  ", "View  "],
	["[E", "[A"], ["   E  ", "   A  "], ["Hold E", "Hold A"], ["[F (", "[Y ("], ["[R  ", "[X  "], ["[W ", "[Left stick "], ["[Q", "[B"], ["[S  ", "[Left stick down  "],
]
static func swap(s: String) -> String:
	if not active: return s
	if s.contains("[") or s.contains("WASD") or s.contains("Mouse") or s.contains("F12  ") or s.contains(" click") or s.contains("Wheel  ") or s.begins_with("Tab  "):
		var e := s
		for p in SWAP_EN: e = e.replace(p[0], p[1])
		return e
	if not (s.contains("［") or s.contains("マウス") or s.contains("Ｆ１２") or s.contains("ＷＡＳＤ")): return s
	var r := s.replace("​", "")
	for p in SWAP: r = r.replace(p[0], p[1])
	return r
