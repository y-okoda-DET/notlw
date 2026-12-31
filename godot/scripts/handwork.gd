## 手の仕事（2026-12-25、ユーザー、試作360 #15「テープ作業全体的に直したい。より良い体験に…作業内容から、作業中の流れも含めて考えて。
## シワのことだけいうのも変。塞げているかどうかの話になるはず」、#23「この板を剥がすやつも、テープ張りと同様に作業してください」）。
## 設計は docs/資料/手の仕事の設計_2026-12-25.md。
##
## 三つの仕事が、同じ体の使い方で一つにつながる。澪は体を寄せ（画は切り替わらない）、両手が画に入り、Ｅ（か左ボタン）が
## 「手に力を入れる」、マウスが「手を動かす」。文字の評価は無い。ふさげたかどうかは、すき間の光・風の音・ろうそくの光の揺れで分かる。
##   lay   0時半：端を親指で止め、ロールを引いて渡し、離して切る。渡しただけのテープは風に浮いて鳴る。てのひらで押さえた所から
##         光が消え、風が細くなる。すき間がまだ見えていれば、もう一枚。全部ふさがると、音がやむ
##   wet   玄関の下：同じ手つき。濡れた木には付かない。袖で拭いて、もう一度貼る。いちど静かになり、また雨がしみて、はがれる
##   peel  4時：自分で貼った端をつまんで引く。はがれた所から、光と風が戻る（貼った時の逆）
##   board 4時の外：自分で打った釘の、板の端をつかんで手前へ引く。風が押す間は、よく抜ける。両端が抜けると、板が外れる
extends Node

const Sound := preload("res://scripts/sound.gd")
const TW := 0.048              # the tape's width
const BIN := 0.03              # a piece of the slit
const STEP := 0.025            # a piece of a strip
const SPAN := 1.12             # one pull: what her two arms reach
const MOUSE := 0.00095         # metres the hand goes for a pixel of the mouse
const PALM := 0.055            # half the palm's length along the strip
const ROLL_R := 0.050

var st: Node
var main: Node
var player: Node3D
var on := false
var kind := ""                 # lay | wet | peel | board
var phase := ""
var pt := 0.0                  # seconds in this phase
var t := 0.0
var auto := false              # the unattended run does the work itself
var mv := Vector2.ZERO
var need_release := true
var held := false
var done_cb: Callable
var quit_cb: Callable          # she stood back before it was done (Ｓ): what is laid stays, and she can come back to it
var gave_up := false
var hold_l: Node3D             # peel: the candle on her left palm
var hint_cb: Callable          # (what, where): what the other says while she works

# the wall: a point (u along, v across, w off it)
var o := Vector3.ZERO
var ud := Vector3.RIGHT
var vd := Vector3.UP
var nn := Vector3.BACK
var L := 1.0
var h := 0.02                  # the slit's height
var corner := 0.0              # a strip across a corner: how far her hand keeps out of it
var wind: AudioStreamPlayer3D
var strips: Array = []         # {u0,v0,u1,v1,press,mi,layer}
var cur = null
var ru := 0.0; var rv := 0.0   # the hand
var glow: Array = []; var glow_v: Array = []
var spill := PackedFloat32Array()
var lit := false               # the slit's light was there before she came to it, and stays when she goes (other_*)
var open_u := 0.0              # where along it most is open
var open_f := 1.0              # how much of the slit is open
var laid := 0
var tries := 0
var wiped: Array = []
var wet_mi: MeshInstance3D
var ahead := 0.0
var way := 1.0                 # which way she draws it: +1 to the right (or up)
var stick := 0.0               # the roll has caught: how far her hand must be ahead of it before it lets go
var run := 0.0                 # and how much runs off before it catches again
var end_sg := 1                # peel: which end she took (+1 the far end, -1 the near)
var told := {}
var used := {}

# boards
var boards: Array = []
var bi := 0
var outs := [0.0, 0.0]
var pull := 0.0
var side := 0                  # the end she has hold of: 0 left, 1 right (in the picture)
var board_cb: Callable
var bt0 := Transform3D()
var bl := 0.6; var bh := 0.14
var lines_wait := false
var said_t := 0.0              # what was said a moment ago is still on the page
var taut := false              # the tape is out to what her arms reach
# the four are not the same work twice over: the first is hard, the second splits at an end, the third slips out of her wet
# fingers and has to be taken again, the last goes all at once when its first end is out
const WAYS := ["hard", "split", "slip", "loose"]
var slipped := false
var flap := false              # (set for one of them) the first end laid comes up once in a gust
var flapped := false
var flap_far := false
var flame_u := 9.0             # where along the slit another holds a candle to it (9: no one)
var strain := 0
var swap := 0.0                # the board: her hands on their way from one end to the other
var swap_p := {}
const SWAP := 0.42
var slip_t := 0.0
var giving := 0.0              # how much of the nail is on its way out just now
var keep_wet := 0

# the wind comes in gusts
var gust := 0.3
var gust_t := 2.0
var gust_on := false
var knock := 0.0

# the eye
var cc: Camera3D
var hush := 0.0
var expo := 1.0                # how much of the room's light is left on the boards when she stands before them (her own shadow)
var cam_b := Transform3D()
var cam0 := Vector3.ZERO
var lean := 0.0
var leaving := false
var fov_b := 54.0
var arms := {}
var roll: Node3D
var lamp: OmniLight3D
var lamp_e := 0.0
var snd_t := 0.0

func setup(story: Node):
	st = story; main = story.main; player = story.player

func P(u: float, v: float, w := 0.0) -> Vector3: return o + ud * u + vd * v + nn * w

# ================================================================ the slit between two boards
# the slit nearest `c` on the wall facing n (env.glb board_*): {s0, s1, h, v} or the wall's own place where there is none
static func find_slit(env: Node, c: Vector3, n: Vector3) -> Dictionary:
	var axis := Vector3(1, 0, 0) if absf(n.x) < 0.5 else Vector3(0, 0, 1)
	var edges := []
	for b in env.find_children("board_*", "MeshInstance3D", true, false):
		var m := b as MeshInstance3D
		if String(m.name).begins_with("board_cellar") or not m.is_visible_in_tree(): continue
		var bc: Vector3 = (m.global_transform * m.get_aabb()).get_center()
		if Vector2(bc.x - c.x, bc.z - c.z).length() > 0.9 or absf(bc.y - c.y) > 0.9: continue
		# each board's own top and bottom edge, by its sides as they stand in the world (a board nailed a little crooked has a
		# box taller than itself)
		var la: AABB = m.get_aabb(); var sz := la.size; var bs := m.global_transform.basis
		var wsz := Vector3(sz.x * bs.x.length(), sz.y * bs.y.length(), sz.z * bs.z.length())
		var ord := [0, 1, 2]; ord.sort_custom(func(i, j): return wsz[i] > wsz[j])
		var lc := la.get_center()
		var hv := Vector3.ZERO; hv[ord[1]] = sz[ord[1]] * 0.5
		var lv := Vector3.ZERO; lv[ord[0]] = sz[ord[0]] * 0.5
		var tf := m.global_transform
		var ends := []
		for sg in [1.0, -1.0]:
			var e0: Vector3 = tf * (lc + hv * sg - lv); var e1: Vector3 = tf * (lc + hv * sg + lv)
			ends.append([e0, e1] if (e1 - e0).dot(axis) >= 0.0 else [e1, e0])
		var hi_e: Array = ends[0] if (ends[0][0] as Vector3).y + (ends[0][1] as Vector3).y > (ends[1][0] as Vector3).y + (ends[1][1] as Vector3).y else ends[1]
		var lo_e: Array = ends[1] if hi_e == ends[0] else ends[0]
		var fc := -99.0
		for k in 8: fc = maxf(fc, (tf * (lc + Vector3(sz.x * (0.5 if k & 1 else -0.5), sz.y * (0.5 if k & 2 else -0.5), sz.z * (0.5 if k & 4 else -0.5))) - c).dot(n))
		edges.append({"top": hi_e, "bot": lo_e, "a0": ((hi_e[0] as Vector3) - c).dot(axis), "a1": ((hi_e[1] as Vector3) - c).dot(axis), "cy": bc.y, "f": fc})
	var y_at := func(e: Array, a: float) -> float:
		var a0: float = ((e[0] as Vector3) - c).dot(axis); var a1: float = ((e[1] as Vector3) - c).dot(axis)
		return lerpf((e[0] as Vector3).y, (e[1] as Vector3).y, clampf((a - a0) / maxf(a1 - a0, 0.001), 0.0, 1.0))
	var best := 0.5; var out := {}
	for i in edges.size():
		var lw: Dictionary = edges[i]; var up := {}; var a_lo := 0.0; var a_hi := 0.0; var gap := 99.0
		for j in edges.size():
			var cj: Dictionary = edges[j]
			if j == i or float(cj.cy) <= float(lw.cy): continue
			var l0 := maxf(float(lw.a0), float(cj.a0)) + 0.02; var h0 := minf(float(lw.a1), float(cj.a1)) - 0.02
			if h0 - l0 < 0.25: continue
			var g: float = y_at.call(cj.bot, (l0 + h0) * 0.5) - y_at.call(lw.top, (l0 + h0) * 0.5)
			if g > -0.005 and g < gap: gap = g; up = cj; a_lo = l0; a_hi = h0
		if up.is_empty() or gap < 0.002 or gap > 0.12: continue
		var ys: Array = [a_lo, a_hi].map(func(a): return (y_at.call(up.bot, a) + y_at.call(lw.top, a)) * 0.5)
		var d := absf((float(ys[0]) + float(ys[1])) * 0.5 - c.y)
		if d < best:
			best = d
			var off: Vector3 = n * (maxf(float(lw.f), float(up.f)) + 0.003)
			var p0: Vector3 = c + axis * a_lo + off; p0.y = ys[0]
			var p1: Vector3 = c + axis * a_hi + off; p1.y = ys[1]
			# how far it stands open at its widest, not at its middle
			var hh := 0.0
			for q in 5: hh = maxf(hh, y_at.call(up.bot, lerpf(a_lo, a_hi, q / 4.0)) - y_at.call(lw.top, lerpf(a_lo, a_hi, q / 4.0)))
			out = {"s0": p0, "s1": p1, "h": clampf(hh, 0.008, 0.075)}
	if out.is_empty():
		var f := 0.012
		for e in edges: f = maxf(f, float(e.f) + 0.003)
		out = {"s0": c + n * f - axis * 0.32, "s1": c + n * f + axis * 0.32, "h": 0.02}
	return out

# ================================================================ into the work and out of it
func _frame(s: Dictionary, n: Vector3):
	o = s.s0; L = (s.s0 as Vector3).distance_to(s.s1); ud = ((s.s1 as Vector3) - o) / L
	nn = n; vd = nn.cross(ud).normalized(); h = s.h; corner = float(s.get("corner", 0.0))
	if vd.y < -0.01: vd = -vd
	# in the picture u goes to the right (or up a door's edge)
	var right := Vector3.UP.cross(nn)
	if absf(ud.y) < 0.7 and ud.dot(right) < 0.0: o = s.s1; ud = -ud
	elif ud.y < -0.7: o = s.s1; ud = -ud

func _enter(k: String, eye: Vector3, at: Vector3, fv := 54.0):
	_note_pool(3.5)   # (white letters over pale tape and boards)
	on = true; kind = k; t = 0.0; gave_up = false; leaving = false; lean = 0.0; need_release = true; mv = Vector2.ZERO; told = {}; gust_t = 1.4; gust_on = false
	var pc: Camera3D = player.get_node("Head/Camera")
	cc = Camera3D.new(); cc.name = "hands_eye"; cc.near = 0.02; cc.fov = pc.fov; cc.far = pc.far; cc.cull_mask = pc.cull_mask
	st.add_child(cc); cc.global_transform = pc.global_transform; cc.make_current(); cc.attributes = CameraAttributesPractical.new()
	cam_b = Transform3D(Basis(), eye).looking_at(at, Vector3.UP); cam0 = eye; fov_b = fv
	player.look_enabled = false; player.move_enabled = false; player.velocity = Vector3.ZERO
	for sd in ["r", "l"]: arms[sd] = _mk_arm(sd)
	lamp = OmniLight3D.new(); lamp.light_color = Color(1.0, 0.76, 0.48); lamp.omni_range = 1.5; lamp.omni_attenuation = 1.3; lamp.light_energy = 0.0
	lamp.shadow_enabled = true; lamp.shadow_blur = 1.6; lamp.light_specular = 0.0; lamp.light_volumetric_fog_energy = 0.0; st.add_child(lamp)
	if flame_u < 9.0 and k == "lay":
		fill = OmniLight3D.new(); fill.light_color = Color(1.0, 0.80, 0.56); fill.omni_range = 1.3; fill.light_energy = 0.16; fill.shadow_enabled = false; fill.light_specular = 0.0; fill.light_volumetric_fog_energy = 0.0; st.add_child(fill); fill.global_position = P(-0.28, -0.22, 0.52)
	lamp.global_position = at + nn * 0.42 - Vector3.UP * 0.22 + cam_b.basis.x * 0.34

# gq: the gap (its wind player); s: find_slit; n: into the room
func begin_lay(gq: Dictionary, s: Dictionary, n: Vector3, lamp_k: float, then: Callable, wet := false, old := []):
	_frame(s, n); wind = gq.player; strips = old.duplicate(); cur = null; laid = strips.size(); tries = 0; done_cb = then; lamp_e = lamp_k
	var tall := absf(ud.y) > 0.7
	var mid := P(L * 0.5, 0.0)
	# 2026-12-29（ユーザー、版381「左端が見えない。直す。あと、勝手口も上の方が見えない」）: 0.62 and L * 0.62 before: a step farther back, both ends in the picture
	var d := 0.90 if tall else maxf(0.70, L * 0.74)
	if wet: _enter("wet", mid + nn * 0.54 + Vector3.UP * 0.43 - cam_side() * 0.04, mid + Vector3.UP * 0.035, 52.0)   # 2026-12-29: nearer (ユーザー「貼っている感覚がない、ビジュアルも分かりづらい」)
	elif tall: _enter("lay", P(0.34, 0.0) + nn * d - cam_side() * 0.10 + Vector3.UP * 0.18, P(0.34, 0.0), 56.0)
	else: _enter("lay", mid + nn * d + Vector3.UP * 0.12, mid, 54.0)
	ru = 0.0; rv = 0.0
	_mk_roll(); _mk_glow(); _go("roll")
	if wet:
		if wiped.is_empty() or keep_wet < 1:
			wiped = []; wiped.resize(int(ceil(L / 0.05))); wiped.fill(0.0)
		tries = keep_wet
		var wsum := 0.0
		for w0 in wiped: wsum += float(w0)
		if tries > 0 and wsum / maxi(1, wiped.size()) <= 0.86: _go("wipe")   # (she stood back from it once: on from there)
		wet_mi = _wet_sheet(); st.add_child(wet_mi); (wet_mi.material_override as ShaderMaterial).set_shader_parameter("a", 0.62 * (1.0 - wsum / maxi(1, wiped.size())))   # (as wet as she left it)
	if wind: wind.global_position = mid; if wind.stream and not wind.playing: wind.play()

func begin_peel(gq: Dictionary, s: Dictionary, n: Vector3, old: Array, lamp_k: float, then: Callable):
	_frame(s, n); wind = gq.player; strips = []; laid = 0; done_cb = then; lamp_e = lamp_k
	for q in old: strips.append(q)
	var mid := P(L * 0.5, 0.0)
	_enter("peel", mid + nn * maxf(0.60, L * 0.62) + Vector3.UP * 0.12, mid, 54.0)
	_mk_glow(); for b in glow_v.size(): glow_v[b] = 0.0
	if not gq.has("pn"): peel_c += 1; gq["pn"] = peel_c   # (once a seam, however often she comes back to it)
	hold_p = Vector3.INF; peel_n = gq.pn; pgq = gq; torn = gq.get("torn", false)
	ru = L; rv = 0.0; cur = null
	_go("find")
	if wind: wind.global_position = mid; if wind.stream and not wind.playing: wind.play()

func cam_side() -> Vector3: return Vector3.UP.cross(nn)

func _go(p: String): phase = p; pt = 0.0

func _leave(): leaving = true; _go("leave")

# the longest run her palm has been over holds; the rest she tears off
func _keep_pressed(s: Dictionary):
	var pr: PackedFloat32Array = s.press; var n := pr.size() - 1; var a := 0; var best := [0, -1]
	for i in n + 2:
		if i <= n and pr[i] >= 1.0: continue
		if i - 1 - a > int(best[1]) - int(best[0]): best = [a, i - 1]
		a = i + 1
	if int(best[1]) - int(best[0]) < 3: _drop(s, false); strips.erase(s); return
	if int(best[1]) - int(best[0]) == n: return
	var p0 := Vector2(float(s.u0), float(s.v0)); var d := Vector2(float(s.u1), float(s.v1)) - p0
	var q0 := p0 + d * float(best[0]) / n; var q1 := p0 + d * float(best[1]) / n
	s.u0 = q0.x; s.v0 = q0.y; s.u1 = q1.x; s.v1 = q1.y
	pr = PackedFloat32Array(); pr.resize(maxi(2, int(ceil(_len(s) / STEP))) + 1); pr.fill(1.0); s.press = pr
	Sound.one(st, "ch3_tape", -7.0, P(q1.x, q1.y)); cur = null; _ribbon(s)

func _stand_back():
	gave_up = true
	if kind == "wet": keep_wet = tries
	if kind == "wet":   # nothing holds on wet wood, pressed or not
		for s in strips: if not s.get("gone", false): _drop(s, false)
	elif phase == "press" and cur != null: _keep_pressed(cur)
	if kind == "lay" and open_places().is_empty(): gave_up = false   # (it is shut all the same)
	if phase == "grab": pull = 0.0; _board_pose(0.0); (boards[bi] as Node).set_meta("half", [bt0, outs.duplicate(), slipped])
	cur = null; _leave()

func _note_pool(k: float):
	var sf: Node = st.note_lb.get_node_or_null("soft")
	if sf: sf.set("kk", k)

func _finish():
	_note_pool(2.0 if bool(preload("res://scripts/title.gd").pref("subs", false)) else 1.0)
	on = false; phase = ""; peel_lim = 0.0
	for sd in arms: (arms[sd].root as Node).queue_free()
	arms = {}
	if corner > 0.0: for q in strips: if is_instance_valid(q.mi): for e in (q.mi as Node).get_children(): (e as Node3D).visible = false
	for n in [cc, roll, lamp, wet_mi, fill, fill2]: if is_instance_valid(n): (n as Node).queue_free()
	roll = null; wet_mi = null; fill = null; fill2 = null; st.note_lb.anchor_left = 0.075
	for q in shades: if is_instance_valid(q): (q as Node).queue_free()
	shades = []
	if is_instance_valid(off_sh): off_sh.queue_free()
	off_sh = null
	for g in glow: if is_instance_valid(g): (g as Node).queue_free()
	glow = []; glow_v = []
	(player.get_node("Head/Camera") as Camera3D).make_current()
	player.look_enabled = true; player.move_enabled = true
	hold_l = null; var back_cb := quit_cb; quit_cb = Callable()
	if gave_up:
		if back_cb.is_valid(): back_cb.call()
	elif done_cb.is_valid(): done_cb.call()

func mouse(rel: Vector2): mv += rel

func note() -> String:
	st.note_lb.anchor_left = 0.075
	if kind == "peel":   # (clear of the candle in her hand; 2027-01-01: and all of it inside the picture)
		var nw: float = st.font.get_string_size(st.T("［Ｅ（押したまま）端を　つまんで　　マウス　付いているほうへ　引く］") + "  " + st.T("［Ｓ　離れる］"), HORIZONTAL_ALIGNMENT_LEFT, -1, st.note_lb.get_theme_font_size("font_size")).x
		st.note_lb.anchor_left = clampf(0.97 - nw / st.get_viewport().get_visible_rect().size.x, 0.075, 0.47)
	if not on or leaving or lean < 0.9: return ""
	if said_t > 0.0: return ""   # (the last words are still there: the keys' line does not stand under them)
	if phase == "pull" and taut: return _note_of()
	if int(used.get("peelpeel" if phase == "find" else ("lay" + phase if kind == "wet" and phase != "wipe" else kind + phase), 0)) > 1 and pt < 5.0: return ""   # (known by now; it comes back to a hand that stands still)
	var back: String = "" if pt < 5.0 or held or not phase in STANDS else "  " + st.T("［Ｓ　離れる］")
	return _note_of() + back if _note_of() != "" else ""

const STANDS := ["roll", "press", "wipe", "find", "peel", "grab"]   # where Ｓ takes her away from it
func _note_of() -> String:
	match phase:
		"roll": return st.T("［マウス　テープを　すき間の端へ　　Ｅ（押したまま）　貼りはじめる］")
		"pull": return st.T("［マウス　すき間の　端まで　引く　　Ｅを離して　切る］")
		"press": return st.T("［Ｅ（押したまま）マウス　てのひらで　押さえていく］")
		"wipe": return st.T("［Ｅ（押したまま）マウス　袖で　拭く］")
		"find", "peel": return st.T("［Ｅ（押したまま）端を　つまんで　　マウス　付いているほうへ　引く］")
		"grab": return "" if _way() == "loose" and pt < 7.0 else st.T("［Ｅ（押したまま）板の端を　つかんで　　マウス　手前へ　引く］")
	return ""

func tick(dt: float):
	if not on: return
	t += dt; pt += dt; shove = maxf(0.0, shove - dt / 0.9)
	said_t = 2.6 if lines_wait and kind == "board" else said_t - dt
	player.move_enabled = false; player.look_enabled = false   # (the scenes set these every frame)
	lean = move_toward(lean, 0.0 if leaving else 1.0, dt / 0.6)
	var pc: Camera3D = player.get_node("Head/Camera")
	var e := smoothstep(0.0, 1.0, lean)
	if not leaving: _follow(dt)
	cc.global_transform = pc.global_transform.interpolate_with(cam_b if shove <= 0.0 else Transform3D(cam_b.basis.rotated(cam_b.basis.z, 0.022 * _jolt()), cam_b.origin + nn * 0.040 * _jolt()), e); cc.fov = lerpf(pc.fov, fov_b, e)
	if not cc.current and e > 0.0: cc.make_current()
	if absf(ud.y) > 0.7 and kind == "lay": hush = move_toward(hush, 1.0 if phase == "sealed" or leaving and not gave_up else 0.0, dt / 0.8)   # the back door shut: dark tape on a dark door has to be told from it, and the white frame beside it is no light coming in
	else: hush = 0.0
	var ex := lerpf(1.0, lerpf(expo, 0.95, hush), e); (cc.attributes as CameraAttributesPractical).exposure_multiplier = ex
	if not glow.is_empty(): ((glow[0] as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("gain", 1.0 / ex)   # (the slit's light comes from outside: it keeps its strength)
	var key: bool = Input.is_key_pressed(KEY_E) or (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED)
	if not key: need_release = false
	held = key and not need_release and not leaving
	_gust(dt)
	var d := _screen(mv); mv = Vector2.ZERO
	if auto and lean >= 1.0 and not leaving: d = _auto(dt)
	if leaving or lean < 0.6: d = Vector2.ZERO; held = held and false
	if not auto and not leaving and lean >= 1.0 and not lines_wait and phase in STANDS and not held and (Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)): _stand_back()
	match kind:
		"lay", "wet": _lay(dt, d)
		"peel": _peel(dt, d)
		"board": _board(dt, d)
	if kind != "board": _slit(dt)
	else: _board_light(dt)
	_hands(dt)
	if kind == "wet" and on: _hand_shade()   # (the same by the floor: hand, wet light and tiles were one tone)
	if kind == "board" and on: _hand_shade()   # (after the hands: a frame late it stood beside them)
	if leaving and lean <= 0.0: _finish()

# the mouse's way in the picture, in the wall's own metres
func _screen(m: Vector2) -> Vector2:
	var b := cc.global_basis
	var ax := Vector2(b.x.dot(ud), b.y.dot(ud)).normalized(); var ay := Vector2(b.x.dot(vd), b.y.dot(vd)).normalized()
	return Vector2(m.x * ax.x - m.y * ax.y, m.x * ay.x - m.y * ay.y) * MOUSE * float(player.mouse_sens) / 0.0022   # (OPTIONS' look speed goes for her hands too)

# down a door's edge she goes with her hand (a window's slit is all in the picture)
func _follow(dt: float):
	if kind == "board":   # her weight goes to the end she has hold of, and back as she pulls
		var sg := 0.0 if phase != "grab" or lines_wait else (1.0 if side == 1 else -1.0)
		var want := cam0 + ud * sg * 0.19 + nn * (0.06 * pull + 0.05 * float(outs[side])) + Vector3.UP * 0.12 * maxf(float(outs[0]), float(outs[1]))   # (and she looks down behind the board, at what is coming out of the wall)
		cam_b.origin = cam_b.origin.lerp(want, 1.0 - exp(-dt * 3.0)); return
	if kind in ["lay", "peel"] and absf(ud.y) < 0.7:   # and along a window's she leans a little after her hand
		# (peeling toward the near end she keeps the hand right of the candle: her eye goes farther than the hand does)
		if phase == "sealed" and flame_u < 9.0:   # shut: her eye goes back to the flame by it, upright now
			var ox := (cam_b.origin - P(L * 0.5, 0.0)).dot(ud)
			cam_b.origin += ud * (flame_u + 0.20 - L * 0.5 - ox) * (1.0 - exp(-dt * 3.2))
			cam_b.origin.y = lerpf(cam_b.origin.y, P(0.0, 0.0).y + 0.17, 1.0 - exp(-dt * 3.2)); return
		var to := (clampf(ru, 0.0, L) - L * 0.5) * (0.80 if kind == "peel" else 0.16) - (0.15 if kind == "peel" and phase == "peel" and end_sg > 0 else 0.0)
		var o0 := (cam_b.origin - P(L * 0.5, 0.0)).dot(ud)
		cam_b.origin += ud * (to - o0) * (1.0 - exp(-dt * (5.0 if kind == "peel" else 2.5))); return
	if kind != "lay": return
	var y := P(clampf(ru, 0.15, L - 0.42) if phase != "sealed" else L + 0.02, 0.0).y + 0.18 * float(phase != "sealed")   # (shut: up to where she cut it)
	if phase == "sealed": y = P(L - 0.03, 0.0).y; cam_b.origin += nn * (0.98 - (cam_b.origin - o).dot(nn)) * (1.0 - exp(-dt * 3.4))   # (and back a step: the length of it, dark now where the light was, up to its torn end)
	cam_b.origin.y = lerpf(cam_b.origin.y, y, 1.0 - exp(-dt * 3.0))

func _gust(dt: float):
	gust_t -= dt
	if gust_t <= 0.0:
		gust_on = not gust_on; gust_t = randf_range(1.1, 1.7) if gust_on else randf_range(1.8, 3.4)
		if gust_on and kind == "board": Sound.one(st, "ch8_wind", -5.0, P(0, 0, 0.8))
	gust = move_toward(gust, 1.0 if gust_on else 0.3, dt * 2.2)
	if gust_on and (open_f > 0.3 or kind == "board"):
		knock -= dt
		if knock <= 0.0: knock = randf_range(0.2, 0.42); Sound.one(st, "ch3_rattle", (-22.0 if kind != "board" else -12.0) + 4.0 * gust, P(L * 0.5, 0.0))

# ================================================================ laying
func _new_strip(u: float, v: float) -> Dictionary:
	var mi := MeshInstance3D.new(); mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; mi.material_override = tape_mat(); st.add_child(mi)
	if corner > 0.0 or kind == "wet": (mi.material_override as StandardMaterial3D).albedo_color = PALE if kind != "wet" else Color(0.16, 0.16, 0.17)   # (on the dark door the same grey was lost)
	return {"u0": u, "v0": v, "u1": u, "v1": v, "press": PackedFloat32Array(), "mi": mi, "layer": strips.size()}

const GLUE := Color(0.31, 0.31, 0.32)
const GLUE_F := Color(0.33, 0.33, 0.34)
const PALE := Color(0.19, 0.19, 0.20)
static func tape_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = Color(0.185, 0.185, 0.195); m.roughness = 0.82; m.metallic = 0.0; m.metallic_specular = 0.25; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

func _len(s: Dictionary) -> float: return Vector2(float(s.u1) - float(s.u0), float(s.v1) - float(s.v0)).length()

# 2026-12-29（ユーザー、版381「ここだけテープを貼っている感覚がない…作業が終わらなかった」）: by the front door the strip could be led
# down under the tiles, out of sight, or let go of a hand long: then it covered nothing, and the roll came back without end
const WET_V := 0.014
func _lay(dt: float, d: Vector2):
	match phase:
		"roll":
			ru = clampf(ru + d.x, -0.05, L + 0.05); rv = clampf(rv + d.y, -0.10, 0.10)
			if kind == "wet": rv = clampf(rv, 0.004, WET_V)
			if held and lean >= 1.0:
				cur = _new_strip(ru, rv); strips.append(cur); used["layroll"] = int(used.get("layroll", 0)) + 1
				Sound.one(st, "ch3_tape", -12.0, P(ru, rv)); ahead = 0.0; stick = 0.0; way = 1.0; taut = false; run = randf_range(0.14, 0.30); _go("pull")
		"pull":
			# the roll does not run by itself: it lags behind her hand, sticks now and then until she draws harder, and what lies loose
			# already is a sail (in a gust it holds her back, and lifts)
			if kind == "wet" and not held: d = Vector2.ZERO
			var a := Vector2(float(cur.u0), float(cur.v0)); var gk := clampf((gust - 0.3) / 0.7, 0.0, 1.0); var sail := gk * smoothstep(0.15, 0.6, _len(cur))
			if absf(ru - a.x) > 0.012 or absf(d.x) > 0.0005: way = signf(ru - a.x) if absf(ru - a.x) > 0.012 else signf(d.x)   # (from either end)
			var dx := d.x * way
			ahead = clampf(ahead + dx, 0.0, 0.14) if dx >= 0.0 or ahead > 0.0 else 0.0
			var go := 0.0
			if stick > 0.0: if ahead > stick: stick = 0.0; run = randf_range(0.14, 0.34); _pitch(Sound.one(st, "ch3_tape", -9.0, P(ru, rv)), 0.80, 0.90)
			if stick <= 0.0:
				go = minf(ahead, dt * (0.25 + 9.0 * ahead) * (1.0 - 0.45 * sail)); ahead -= go; run -= go
				if run <= 0.0: stick = randf_range(0.022, 0.045)
			if dx < 0.0 and ahead <= 0.0: go = dx
			var q := Vector2(ru, rv) + Vector2(go * way, d.y * 0.45 + dt * 0.035 * sail * sin(t * 7.0)).limit_length(dt * 1.5)   # (the slit leads her hand: up and down it goes less than half as far)
			if (q - a).length() > SPAN:   # as far as her two arms go: it draws tight, once, and no more comes off the roll
				q = a + (q - a).normalized() * SPAN; ahead = 0.0; stick = 0.0; run = 0.3
				if not taut: taut = true; _pitch(Sound.one(st, "ch3_rattle", -13.0, P(ru, rv)), 1.5, 1.6); _pitch(Sound.one(st, "ch3_tape", -10.0, P(ru, rv)), 0.62, 0.66)
			elif (q - a).length() < SPAN - 0.03: taut = false
			var went := (q - Vector2(ru, rv)).length()
			ru = clampf(q.x, -0.06, L + 0.06); rv = clampf(q.y, -0.12, 0.12)
			if kind == "wet": rv = clampf(rv, 0.004, WET_V)
			cur.u1 = ru; cur.v1 = rv
			snd_t += went
			if snd_t > 0.045: snd_t = 0.0; _pitch(Sound.one(st, "ch3_tape", -16.0, P(ru, rv)), 0.93, 1.12)
			if kind == "wet":   # one length, end to end: let go halfway it hangs from the roll and she goes on; at the far end she tears it
				var whole: bool = open_places().is_empty() or _len(cur) >= minf(L - 0.06, SPAN - 0.02)
				if whole and (not held or ru >= L + 0.02 or ru <= -0.02):
					Sound.one(st, "tape_rip", -9.0, P(ru, rv)); laid += 1; used["laypull"] = int(used.get("laypull", 0)) + 1; _go("cut")
			elif not held:
				if _len(cur) < 0.05: (cur.mi as Node).queue_free(); strips.erase(cur); cur = null; _go("roll")
				else:
					Sound.one(st, "tape_rip", -9.0, P(ru, rv)); laid += 1; used["laypull"] = int(used.get("laypull", 0)) + 1; _go("cut")
		"cut":   # her wrist turns over and tears it at the roll
			if pt > 0.34:
				var n := maxi(2, int(ceil(_len(cur) / STEP))); var pr := PackedFloat32Array(); pr.resize(n + 1); pr.fill(0.0)
				pr[0] = 1.0; pr[1] = 1.0   # (under her thumb)
				cur.press = pr; _go("press")
		"press":
			var ln := _len(cur); var dir := Vector2(float(cur.u1) - float(cur.u0), float(cur.v1) - float(cur.v0)) / ln
			var was := Vector2(ru, rv)
			var hard := gust_on and held and open_f > 0.02   # in a gust what is behind the tape leans on her hand: it goes slower, and a place takes longer to hold
			if hard: d *= 0.42
			ru = clampf(ru + d.x, -0.08, L + 0.08); rv = clampf(rv + d.y, -0.12, 0.12)
			if kind == "wet": rv = lerpf(float(cur.v0), float(cur.v1), clampf((ru - float(cur.u0)) / (float(cur.u1) - float(cur.u0)), 0.0, 1.0))   # (her palm keeps to the strip)
			if corner > 0.0 and held and not shoved:   # the back door alone: the storm leans on the leaf from outside, once, under her hand
				var hd := 0
				for x in cur.press: if x >= 1.0: hd += 1
				if float(hd) / (cur.press as PackedFloat32Array).size() > 0.55:
					shoved = true; shove = 1.0; gust_on = true; gust = 1.0; gust_t = 1.8
					var p3: PackedFloat32Array = cur.press
					for i in p3.size(): if absf(ln * i / (p3.size() - 1) - absf(ru - float(cur.u0))) < 0.20: p3[i] = 0.0   # (it has lifted under her palm: there again)
					cur.press = p3
					Sound.one(st, "ch3_thud", -3.0, P(ru, 0.0) - nn * 0.1); Sound.one(st, "creak3", -7.0, P(ru, 0.0)); _pitch(Sound.one(st, "ch3_rattle", -4.0, P(ru, 0.0)), 0.7, 0.8)
			if flap and pt > 0.5:   # alone at this one: the wind gets in under the end she has gone on from, and it is open again there
				var done := 0
				for x in cur.press: if x >= 1.0: done += 1
				if float(done) / (cur.press as PackedFloat32Array).size() > 0.6:
					flap = false; flapped = true; flap_far = Vector2(ru - float(cur.u0), 0.0).length() < ln * 0.5; flap_done = true; gust_on = true; gust = 1.0; gust_t = 1.6
					var p2: PackedFloat32Array = cur.press; var far: bool = Vector2(ru - float(cur.u0), 0.0).length() < ln * 0.5
					for i in p2.size():
						var si := ln * i / (p2.size() - 1)
						if (ln - si if far else si) < minf(0.24, ln * 0.35): p2[i] = 0.0
					cur.press = p2; var fp := P(float(cur.u1) if far else float(cur.u0), 0.0)
					Sound.one(st, "tape_rip", -7.0, fp); _pitch(Sound.one(st, "ch3_rattle", -8.0, fp), 0.9, 1.0)
			var rel := Vector2(ru - float(cur.u0), rv - float(cur.v0)); var s := rel.dot(dir); var off := absf(rel.dot(Vector2(-dir.y, dir.x)))
			var pr: PackedFloat32Array = cur.press; var n := pr.size() - 1; var full := true; var got := 0.0
			# (the way her hand went, so that a quick stroke leaves nothing out between two frames)
			var s0 := Vector2(was.x - float(cur.u0), was.y - float(cur.v0)).dot(dir)
			for i in n + 1:
				var si := ln * i / n
				if held and off < 0.055 and si > minf(s, s0) - PALM and si < maxf(s, s0) + PALM:
					if pr[i] < 1.0: got += 1.0 - pr[i]
					pr[i] = minf(1.0, pr[i] + maxf(dt * (4.5 if hard else 9.0), absf(s - s0) / ((3.4 if hard else 1.6) * PALM)))   # (one pass of the hand shuts it, however quick)
				elif gust_on and kind != "wet" and pr[i] > 0.0 and pr[i] < 1.0: pr[i] = maxf(0.0, pr[i] - dt * 2.0)   # (half stuck: it lifts again)
				if pr[i] < 1.0: full = false
			if got > 0.0 and not full:   # nothing is open any more: what lies past the slit's end is smoothed down with it
				cur.press = pr
				if open_places().is_empty(): pr.fill(1.0); full = true
				elif kind == "wet":
					var hn := 0
					for x in pr: if x >= 1.0: hn += 1
					if hn >= pr.size() * 0.86: pr.fill(1.0); full = true
			cur.press = pr
			if held and off < 0.055 and (Vector2(ru, rv) - was).length() > 0.0005:
				snd_t += (Vector2(ru, rv) - was).length()
				if snd_t > 0.09: snd_t = 0.0; _pitch(Sound.one(st, "ch3_blanket", -14.0 if got > 0.0 else -22.0, P(ru, rv)), 1.5, 1.8)
			if pt > 4.0 and not full and not held: _hint("press", "")
			if full: used["laypress"] = int(used.get("laypress", 0)) + 1; _pressed()
		"sealed":
			if kind == "wet":
				if pt > 2.2:
					for s in strips: if not s.get("gone", false): _drop(s, true)   # (all of them: it does not hold on wet wood)
					_go("lost")
			elif pt > (2.3 if used.has("shut") else 3.0): used["shut"] = 1; _leave()   # (the quiet: nothing is said over it)
		"lost":
			if pt > 1.9: _leave()
		"falls":
			if pt > 0.45 and not told.has("fell"): told["fell"] = true; _drop(cur, false)
			if pt > 1.5: ru = 0.0; rv = 0.0; _go("wipe")
		"wipe":
			ru = clampf(ru + d.x, -0.05, L + 0.05); rv = clampf(rv + d.y, -0.05, 0.08)
			if held:
				for i in wiped.size():
					var c := (i + 0.5) * L / wiped.size()
					if absf(c - ru) < 0.075 and float(wiped[i]) < 1.0: wiped[i] = minf(1.0, float(wiped[i]) + absf(d.x) * 9.0 + dt * 0.8)
				snd_t += absf(d.x)
				if snd_t > 0.10: snd_t = 0.0; _pitch(Sound.one(st, "ch3_blanket", -10.0, P(ru, rv)), 0.8, 0.95)
			var sum := 0.0
			for w in wiped: sum += float(w)
			(wet_mi.material_override as ShaderMaterial).set_shader_parameter("a", 0.62 * (1.0 - sum / wiped.size()))
			if sum / wiped.size() > 0.86: _hint("wet", ""); ru = 0.0; rv = 0.0; need_release = not auto; _go("roll")

func _pressed():
	if kind == "wet" and tries == 0:
		tries = 1; _go("falls"); return
	var left := open_places()
	if left.is_empty() or kind == "wet": _go("sealed"); return   # (2026-12-29: by the front door the second strip always holds, for its two seconds)
	# still open somewhere: the roll again, and the one with the candle says where
	var m := 0.0
	for x in left: m += float(x) / left.size()
	_hint("open", "" if m > 0.38 and m < 0.62 else ("lo" if m <= 0.38 else "hi"))
	ru = clampf(float(left[0]) * L - 0.02, 0.0, L); need_release = not auto; _go("roll")   # (a key still down laid the next strip where her hand happened to be)

func _hint(what: String, where: String):
	if told.has(what + str(laid)): return
	told[what + str(laid)] = true
	if hint_cb.is_valid(): hint_cb.call(what, where)

# the strip lets go of wet wood: from one end on, bending as it goes, down onto the tiles
func _drop(s: Dictionary, slow: bool):
	s["gone"] = true; (s.mi as Node3D).visible = false
	Sound.one(st, "tape_rip", -16.0, P((float(s.u0) + float(s.u1)) * 0.5, 0.0))
	var ln := _len(s); var n := maxi(3, int(ceil(ln / STEP))); var p0 := Vector2(float(s.u0), float(s.v0)); var d := (Vector2(float(s.u1), float(s.v1)) - p0) / maxf(ln, 0.001); var ac := Vector2(-d.y, d.x) * TW * 0.5
	var rows := []
	for i in n + 1:
		var c := p0 + d * ln * i / n; rows.append([P(c.x - ac.x, c.y - ac.y, 0.002), P(c.x, c.y, 0.003), P(c.x + ac.x, c.y + ac.y, 0.002)])
	loop_h = P(p0.x, p0.y); _let_fall(rows, 0.9 if slow else 0.45)

# ---------------------------------------------------------------- what is still open
func _closed(u: float, v: float) -> bool:
	for s in strips:
		if s.get("gone", false) or (s.press as PackedFloat32Array).is_empty(): continue
		var a := float(s.u0); var b := float(s.u1)
		if u < minf(a, b) - 0.004 or u > maxf(a, b) + 0.004 or absf(b - a) < 0.01: continue
		var k := (u - a) / (b - a); var pr: PackedFloat32Array = s.press
		if absf(v - lerpf(float(s.v0), float(s.v1), k)) <= TW * 0.5 and pr[clampi(int(round(k * (pr.size() - 1))), 0, pr.size() - 1)] >= 1.0: return true
	return false

func _open_at(bi_: int) -> float:
	var u := (bi_ + 0.5) * L / glow.size(); var n := 0
	for k in 5: if not _closed(u, h * (k / 4.0 - 0.5) * 0.96): n += 1
	return n / 5.0

func open_places() -> Array:
	var out := []
	for b in glow.size(): if _open_at(b) > 0.0: out.append((b + 0.5) / glow.size())
	return out

func _slit(dt: float):
	if corner > 0.0 and cc:   # shut: the leaf's last board is seen to be a board (black, it looked like the gap still open)
		if fill == null: fill = OmniLight3D.new(); fill.light_color = Color(1.0, 0.86, 0.70); fill.omni_range = 0.95; fill.light_energy = 0.0; fill.shadow_enabled = false; fill.light_specular = 0.0; fill.light_volumetric_fog_energy = 0.0; st.add_child(fill)
		for q in strips: if is_instance_valid(q.mi): for e in (q.mi as Node).get_children(): (e as Node3D).visible = phase == "sealed" or e.name == &"low"
		if phase == "sealed":   # (and the tape a sheet on it, darker than all round it, as in the other rooms: in the stile's own tone it was a slat)
			for q in strips:
				if is_instance_valid(q.mi): (q.mi.material_override as StandardMaterial3D).albedo_color = PALE.lerp(Color(0.085, 0.085, 0.09), smoothstep(0.0, 0.8, pt))
		fill.light_energy = move_toward(fill.light_energy, 0.28 if phase == "sealed" else 0.0, dt * 0.9); fill.global_position = P(L - 0.16, 0.0) - cam_side() * 0.20 + nn * 0.42
		if fill2 == null: fill2 = fill.duplicate(); st.add_child(fill2)
		fill2.light_energy = fill.light_energy; fill2.global_position = P(L - 0.62, 0.0) - cam_side() * 0.12 + nn * 0.34   # (and lower down: it went black under the join)
	var sum := 0.0; var mid := 0.0; spill.resize(glow.size())
	for b in glow.size():
		var op := _open_at(b); var sp := 0.0; sum += op; mid += op * (b + 0.5)
		# under a strip not pressed yet the light comes out at both its edges and washes over the boards; her palm shuts it
		if op > 0.0 and cur != null and phase in ["pull", "cut", "press"] and not cur.get("gone", false) and _under(cur, (b + 0.5) * L / glow.size()): op *= 0.45; sp = 0.4 if kind == "wet" else 1.0
		spill[b] = move_toward(float(spill[b]), sp, dt * 6.0)
		glow_v[b] = move_toward(float(glow_v[b]), op, dt * 5.0)
		var g := glow[b] as MeshInstance3D
		g.visible = maxf(_glow_at(b), _glow_at(b + 1)) > 0.004
		g.set_instance_shader_parameter("glow", Vector2(_glow_at(b), _glow_at(b + 1)) * (0.65 + 0.45 * gust + 0.06 * sin(t * 7.0 + b)) * (1.0 if lit else smoothstep(0.0, 0.7, lean)))
		# (what comes out at a strip's edges thins toward its ends: cut off square it was a white box)
		g.set_instance_shader_parameter("spill", Vector2(_spill_at(b), _spill_at(b + 1)) * (0.45 + 0.75 * gust + 1.1 * maxf(0.0, _jolt())) * (0.85 + 0.15 * sin(t * 9.0 - b * 0.8)))
		for c in g.get_children():
			(c as MeshInstance3D).visible = cur == null or cur.get("gone", false) or not phase in ["pull", "cut", "press"] or not _under(cur, (b + 0.5) * L / glow.size())   # (the light on the frame came through the strip's fold)
			for k in ["glow", "spill"]: (c as MeshInstance3D).set_instance_shader_parameter(k, g.get_instance_shader_parameter(k))
	open_f = sum / maxi(1, glow.size())
	if is_instance_valid(wet_mi):
		var oa := PackedFloat32Array(); oa.resize(40)
		for b in mini(40, glow.size()): oa[b] = clampf(float(glow_v[b]) + float(spill[b]), 0.0, 1.0)
		(wet_mi.material_override as ShaderMaterial).set_shader_parameter("open_a", oa); (wet_mi.material_override as ShaderMaterial).set_shader_parameter("nb", mini(40, glow.size()))
	if sum > 0.0: open_u = mid / sum / glow.size() * L
	if wind:
		# the narrower it is, the higher it whistles; shut, it stops at once
		var v := lerpf(-24.0, -5.0, sqrt(open_f)) + 4.0 * (gust - 0.6) if open_f > 0.0 else -80.0
		if open_f > 0.0: wind.volume_db = maxf(wind.volume_db, -34.0)   # (the moment it is open it is heard)
		wind.volume_db = move_toward(wind.volume_db, v, dt * (160.0 if open_f <= 0.0 else 40.0))
		wind.pitch_scale = 1.0 + 0.55 * (1.0 - sqrt(open_f))
		if sum > 0.0: wind.global_position = P(mid / sum / glow.size() * L, 0.0)
	# the candle by her: it shakes with what comes through, and stands still when nothing does
	var shake := (0.55 * sin(t * 11.0) * sin(t * 6.3 + 1.0) + 0.25 * sin(t * 23.0)) * open_f * gust
	if lamp: lamp.light_energy = lamp_e * smoothstep(0.0, 1.0, lean) * (1.0 + shake) * (1.0 - hush)
	for s in strips: if not s.get("gone", false) or not s.has("set"): _ribbon(s)

func _glow_at(e: int) -> float:
	if corner > 0.0:   # (on the tall one, near her eye, one piece's step was seen)
		var v := 0.0
		for j in range(-2, 2): v += float(glow_v[clampi(e + j, 0, glow_v.size() - 1)])
		return v * 0.25
	return (float(glow_v[maxi(e - 1, 0)]) + float(glow_v[mini(e, glow_v.size() - 1)])) * 0.5

func _spill_at(e: int) -> float:
	var v := 0.0
	if e <= 0 or e >= spill.size(): return 0.0   # (at the slit's own ends it comes to nothing: cut off there it was a sheet of paper)
	for j in range(-2, 2): v += float(spill[e + j]) if e + j >= 0 and e + j < spill.size() else 0.0
	return v * 0.25

func _under(s: Dictionary, u: float) -> bool: return u > minf(float(s.u0), float(s.u1)) and u < maxf(float(s.u0), float(s.u1))

# one strip as it lies: flat where it is pressed, bellied off the wood by the wind where it is not
func _ribbon(s: Dictionary):
	var ln := _len(s)
	if ln < 0.004 or s.get("gone", false): return
	var pr: PackedFloat32Array = s.press; var pulling := pr.is_empty()
	if not pulling and not s.has("live") and s != cur:
		s["live"] = true       # (laid and pressed: drawn once more, then left)
	elif s.has("live") and kind != "peel": return
	var n := maxi(2, int(ceil(ln / STEP))) if pulling else pr.size() - 1
	var dir := Vector2(float(s.u1) - float(s.u0), float(s.v1) - float(s.v0)) / ln; var ac := Vector2(-dir.y, dir.x)
	var base := 0.0008 + 0.0006 * float(s.layer)
	var rows := []
	for i in n + 1:
		var k := float(i) / n; var c := Vector2(float(s.u0), float(s.v0)) + dir * ln * k
		var lo := 0.0; var end_c := 0.0
		if corner > 0.0 and i == 0 and c.x < 0.04: c.x = -0.046   # (to just off the floor: run into it, the end was a black stain)
		if corner > 0.0: c.x = minf(c.x, L - 0.016)   # (cut under the head of the frame: run into it, the end was a row of steps)
		if pulling: lo = k
		else:
			if kind == "peel" and pr[i] <= 0.0: rows.append([]); continue
			for j in range(-2, 3): lo += (1.0 - pr[clampi(i + j, 0, n)]) * [0.1, 0.2, 0.4, 0.2, 0.1][j + 2]
			end_c = lo * smoothstep(0.82, 1.0, k)
		var w := base; var tw_up := 0.0
		if pulling: w += ROLL_R * 0.55 * k * k + (0.001 if taut else 0.004) * gust * absf(sin(t * 14.0 + k * 9.0)) * sin(PI * k)
		else:
			# under her hand it cannot stand higher than the hand: her fingers went into the strip and one came out of it alone
			var und := 0.0 if s != cur or phase != "press" else 1.0 - smoothstep(0.10, 0.17, absf(ln * k - absf(ru - float(s.u0)) - 0.03))
			var up := 0.0   # the end the wind has had: it stands off the boards and turns over
			if flapped and s == cur and phase == "press":
				up = lo * smoothstep(0.22, 0.0, ln * (1.0 - k) if flap_far else ln * k)
				w += up * (0.045 + 0.018 * sin(t * 11.0)); c += ac * up * up * (0.075 + 0.018 * sin(t * 7.0)) * (1.0 if P(0, 1).y > P(0, 0).y == (ac.y > 0.0) else -1.0) - dir * up * up * 0.045 * (1.0 if flap_far else -1.0)
			tw_up = up
			w += lo * (0.012 + (0.010 + 0.028 * gust) * absf(sin(t * 8.0 - k * 7.0))) * (1.0 - 0.75 * und) + end_c * 0.03 * (1.0 - und)
		var row := []
		for a in 3:   # bowed across, too, where the wind has it
			var hw := TW * 0.5 + (0.0 if corner <= 0.0 else 0.004 * smoothstep(0.02, 0.14, ln * (1.0 - k)) if pulling else 0.002)   # (across a corner it has to reach the frame)
			var pt3 := P(c.x + ac.x * hw * (a - 1), c.y + ac.y * hw * (a - 1), w + tw_up * 0.022 * (a - 1) + (lo * 0.006 - corner * 0.75 * (1.0 - lo) if a == 1 else 0.0))
			if corner > 0.0 and ac.y * (a - 1) * cam_side().dot(vd) > 0.0: pt3 += (cam_side() + nn) * (0.020 * smoothstep(0.02, 0.14, ln * (1.0 - k)) if pulling else 0.020) + nn * 0.005   # (and to lie up its side: a pale line of the frame left bare looked like light still coming in)
			if corner > 0.0 and c.x > L - 0.03: pt3 += ud * 0.013 * (a - 1) * (1.0 if ac.y * cam_side().dot(vd) > 0.0 else -1.0)   # (torn off aslant)
			row.append(pt3)
		rows.append(row)
	var stl := SurfaceTool.new(); stl.begin(Mesh.PRIMITIVE_TRIANGLES)
	_sheet(stl, rows)
	if kind == "peel" and s.has("f0"):
		var bk := []
		for e in [1, -1]:
			# (what still holds is drawn by its points, up to the last whole one: the rest of it as far as the fold)
			var ff: float = float(s.f1) if e > 0 else float(s.f0)
			if (ln - ff if e > 0 else ff) > 0.001 and float(s.f1) - float(s.f0) > 0.03:
				var q1 := Vector2(float(s.u0), float(s.v0)) + dir * ff; var q2: Vector2 = q1 - dir * float(e) * minf(STEP * 1.3, float(s.f1) - float(s.f0)); var hv := ac * TW * 0.5
				_sheet(stl, [[P(q1.x - hv.x, q1.y - hv.y, base + 0.0003), P(q1.x, q1.y, base + 0.0003), P(q1.x + hv.x, q1.y + hv.y, base + 0.0003)], [P(q2.x - hv.x, q2.y - hv.y, base + 0.0003), P(q2.x, q2.y, base + 0.0003), P(q2.x + hv.x, q2.y + hv.y, base + 0.0003)]])
			if s == cur and phase == "peel" and e == end_sg: bk.append(s.get("hand", [])); continue
			var fe: float = float(s.f1) if e > 0 else float(s.f0); var of := ln - fe if e > 0 else fe
			if of > 0.02: bk.append(_hang(Vector2(float(s.u0), float(s.v0)) + dir * fe, dir * e, of))
		_fold(s, bk)
	stl.generate_normals(); (s.mi as MeshInstance3D).mesh = stl.commit()
	if corner > 0.0 and kind == "lay": _edge(s, rows)
	if kind == "wet":   # its shadow on the wood: pale on the pale tiles and by the light it had no edge
		if (s.mi as Node).get_child_count() == 0:
			var e2 := MeshInstance3D.new(); var em := StandardMaterial3D.new(); em.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; em.albedo_color = Color(0.012, 0.014, 0.018); em.cull_mode = BaseMaterial3D.CULL_DISABLED
			e2.material_override = em; e2.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; e2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; (s.mi as Node).add_child(e2)
		var under := []
		for row in rows:
			if row.is_empty(): under.append([]); continue
			var mid3: Vector3 = row[1]; under.append([mid3 + ((row[0] as Vector3) - mid3) * 1.34 - nn * 0.0016, mid3 - nn * 0.0016, mid3 + ((row[2] as Vector3) - mid3) * 1.34 - nn * 0.0016])
		var st2 := SurfaceTool.new(); st2.begin(Mesh.PRIMITIVE_TRIANGLES); _sheet(st2, under); ((s.mi as Node).get_child(0) as MeshInstance3D).mesh = st2.commit()

# shut, the strip's edge on the leaf and its torn end catch the candle: a plain black band by black boards was a gap again
func _edge(s: Dictionary, rows: Array):
	if (s.mi as Node).get_child_count() == 0:
		var e := MeshInstance3D.new(); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(0.46, 0.40, 0.33); m.cull_mode = BaseMaterial3D.CULL_DISABLED
		e.material_override = m; e.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; (s.mi as Node).add_child(e)
	var e3 := (s.mi as Node).get_child(0) as MeshInstance3D
	var i0 := 0 if ((rows[0][0] as Vector3) - (rows[0][2] as Vector3)).dot(cam_side()) < 0.0 else 2   # (the side on the leaf)
	var stl := SurfaceTool.new(); stl.begin(Mesh.PRIMITIVE_TRIANGLES); var line := []
	for q in rows: var a3: Vector3 = q[i0]; var inw := ((q[1] as Vector3) - a3).normalized() * 0.0018; line.append([a3 + nn * 0.004, a3 + inw + nn * 0.004, a3 + inw * 2.0 + nn * 0.004])
	_sheet(stl, line)
	var hi: int = rows.size() - 1 if float(s.u1) > float(s.u0) else 0; var end3 := []
	for a in 3: var c3: Vector3 = (rows[hi][a] as Vector3) + nn * 0.004; end3.append([c3, c3 - ud * 0.0016, c3 - ud * 0.0032])
	_sheet(stl, end3); e3.mesh = stl.commit(); e3.visible = phase == "sealed"
	if (s.mi as Node).get_child_count() < 2: var e4 := e3.duplicate() as MeshInstance3D; e4.name = "low"; (s.mi as Node).add_child(e4)
	var el := (s.mi as Node).get_child(1) as MeshInstance3D; var lo_i := rows.size() - 1 - hi; end3 = []; stl = SurfaceTool.new(); stl.begin(Mesh.PRIMITIVE_TRIANGLES)   # (its foot is seen all the while: black on black, the strip had no end)
	for a in 3: var c4: Vector3 = (rows[lo_i][a] as Vector3) + nn * 0.004; end3.append([c4, c4 + ud * 0.0016, c4 + ud * 0.0032])
	_sheet(stl, end3); el.mesh = stl.commit(); el.visible = true

# what is folded back shows its glue side: paler, or the fold was two black boxes with a step between
func _fold(s: Dictionary, parts: Array):
	while (s.mi as Node).get_child_count() < 2:
		var f := MeshInstance3D.new(); var m := tape_mat(); m.albedo_color = GLUE_F if (s.mi as Node).get_child_count() == 0 else GLUE; f.material_override = m; f.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; (s.mi as Node).add_child(f)
	for k in 2:   # the fold itself by the candle, and what hangs below it out of its light
		var st2 := SurfaceTool.new(); st2.begin(Mesh.PRIMITIVE_TRIANGLES); var any := false
		for q in parts:
			var pc := (q as Array).slice(0, 17) if k == 0 else (q as Array).slice(16)
			if (q as Array).size() < 17 or q != s.get("hand", null): pc = [] if k == 0 else q
			if pc.size() > 1: _sheet(st2, pc); any = true
		if any: st2.generate_normals()
		((s.mi as Node).get_child(k) as MeshInstance3D).mesh = st2.commit() if any else null

func _sheet(stl: SurfaceTool, rows: Array):
	for i in rows.size() - 1:
		var a: Array = rows[i]; var b: Array = rows[i + 1]
		if a.is_empty() or b.is_empty(): continue
		for k in 2:
			for q in [a[k], b[k], b[k + 1], a[k], b[k + 1], a[k + 1]]: stl.set_smooth_group(0); stl.add_vertex(q)

# ================================================================ peeling
func _peel(dt: float, d: Vector2):
	if strips.is_empty() and phase != "opened": _go("opened")
	match phase:
		"find":
			ru = clampf(ru + d.x, -0.05, L + 0.05); rv = clampf(rv + d.y, -0.10, 0.10)
			if held and lean >= 1.0:
				# the strip whose end her hand is nearest, and by that end
				var bd := 99.0
				for q in strips:
					var ql := _len(q); var q0 := Vector2(float(q.u0), float(q.v0)); var qd := (Vector2(float(q.u1), float(q.v1)) - q0) / maxf(ql, 0.001)
					for f in [float(q.get("f0", 0.0)), float(q.get("f1", ql))]:
						var dd := Vector2(ru, rv).distance_to(q0 + qd * f) - 0.02 * float(q.layer)
						if dd < bd: bd = dd; cur = q
				var pr: PackedFloat32Array = cur.press; var n := pr.size() - 1
				if not cur.has("f0"): cur["f0"] = 0.0; cur["f1"] = _len(cur)
				var a0 := Vector2(float(cur.u0), float(cur.v0)); var dr := (Vector2(float(cur.u1), float(cur.v1)) - a0).normalized(); var h0 := Vector2(ru, rv)
				# by where it is stuck now, not by where it once ended; an end already off is taken up again unless she goes to the other
				var d1 := h0.distance_to(a0 + dr * float(cur.f1)); var d0 := h0.distance_to(a0 + dr * float(cur.f0))
				if int(cur.get("end", 0)) > 0: d1 -= 0.12
				elif int(cur.get("end", 0)) < 0: d0 -= 0.12
				end_sg = 1 if d1 < d0 else -1; cur["end"] = end_sg
				ahead = 0.0; pull = 0.0; _go("peel"); Sound.one(st, "ch3_tape", -20.0, P(ru, rv))
				if n < 1: strips.erase(cur); cur = null; _go("find")
		"peel":
			var ln := _len(cur); var dir := Vector2(float(cur.u1) - float(cur.u0), float(cur.v1) - float(cur.v0)) / ln
			var go := -d.dot(dir) * end_sg     # toward the end still stuck
			if held: ahead = clampf(ahead + go, 0.0, 0.16)
			else: ahead = move_toward(ahead, 0.0, dt * 0.5)
			# the glue holds, gives a little all at once, and holds again
			var give := 0.0
			var easy := 2.4 if peel_n == 3 and _len(cur) - (float(cur.f1) - float(cur.f0)) > 0.15 else 1.0
			if pull > 0.0: give = minf(ahead, dt * (0.35 + 2.6 * ahead) * easy); pull -= give / easy
			elif ahead > 0.045: pull = randf_range(0.05, 0.11); _pitch(Sound.one(st, "tape_rip" if randf() < 0.25 else "ch3_tape", -11.0, P(ru, rv)), 0.8, 1.05)
			if give > 0.0:
				ahead -= give * 0.75
				if end_sg > 0: cur.f1 = float(cur.f1) - give
				else: cur.f0 = float(cur.f0) + give
				var pr: PackedFloat32Array = cur.press; var n := pr.size() - 1
				for i in n + 1:
					var si := ln * i / n
					if si > float(cur.f1) or si < float(cur.f0): pr[i] = 0.0
				cur.press = pr
			var f: float = float(cur.f1) if end_sg > 0 else float(cur.f0)
			var fr := Vector2(float(cur.u0), float(cur.v0)) + dir * f
			ru = fr.x; rv = fr.y
			var off := ln - f if end_sg > 0 else f
			cur["hand"] = _loop(fr, -dir * end_sg, off)
			if peel_lim > 0.0 and off > peel_lim:   # (暗箱: only the end of it; what is off hangs from what holds, anbako.gd)
				cur.erase("hand"); cur = null; _go("opened"); return
			if peel_n == 2 and not torn and off > maxf(0.30, ln * 0.45) and float(cur.f1) - float(cur.f0) > 0.2: _tear(cur, f); return
			if float(cur.f1) - float(cur.f0) < 0.02:
				Sound.one(st, "tape_rip", -6.0, P(ru, rv)); _let_fall(cur.get("hand", [])); (cur.mi as Node).queue_free(); strips.erase(cur); cur = null; used["peelpeel"] = int(used.get("peelpeel", 0)) + 1
				_go("find" if not strips.is_empty() else "opened"); need_release = need_release or not auto
			elif not held and pt > 0.2 and ahead <= 0.0: pt = 0.0; _go("find")
		"opened":
			if not pgq.has("off"): peel_off += 1; pgq["off"] = peel_off
			if last_off():   # the last of them: the whole house is open, and the wind goes through it (the candle all but goes out: ch5.gd)
				gust = 1.0
				if not told.has("through"): told["through"] = true; Sound.one(st, "ch8_wind", -3.0, P(L * 0.5, 0, 0.6)); Sound.one(st, "ch3_rattle", -6.0, P(0, 0))
			if pt > (2.8 if last_off() else 1.5): _leave()

var hold_p := Vector3.INF
var fill: OmniLight3D
var fill2: OmniLight3D
var shoved := false
var flap_done := false
var shove := 0.0               # the back door pushed in, once
func _jolt() -> float: return sin(PI * minf(1.0, (1.0 - shove) * 3.2)) if shove > 0.69 else 0.18 * sin(t * 38.0) * shove if shove > 0.0 else 0.0
var peel_lim := 0.0            # >0: she takes only this much of the end off, and lets it hang
var peel_c := 0
var peel_off := 0             # how many are off: the last is the last to come off, not the last she began
func last_off() -> bool: return int(pgq.get("off", 0)) == 4
var pgq := {}
var peel_n := 0                # which seam of the night's: the second tears short in her hand, the third lets go all at once
var torn := false
# what she has pulled off goes from her fingers to the floor, and lies there: each place along it comes down in its turn and lies flat
func _let_fall(rows: Array, lead := 0.0):
	rows = rows.filter(func(q): return not q.is_empty())
	if rows.size() < 3: return
	var mi := MeshInstance3D.new(); mi.material_override = tape_mat(); mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; st.add_child(mi)
	if kind == "wet": (mi.material_override as StandardMaterial3D).albedo_color = Color(0.40, 0.40, 0.42); (mi.material_override as StandardMaterial3D).emission_enabled = true; (mi.material_override as StandardMaterial3D).emission = Color(0.03, 0.03, 0.035)   # (down on the tiles only the lamps reach it: this comes out in the print as the grey it had on the door)
	if kind == "peel": (mi.material_override as StandardMaterial3D).albedo_color = GLUE
	var sh: MeshInstance3D = null
	if kind == "wet":   # its shadow under it, as when it was up
		sh = MeshInstance3D.new(); var em := StandardMaterial3D.new(); em.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; em.albedo_color = Color(0.012, 0.014, 0.018); em.cull_mode = BaseMaterial3D.CULL_DISABLED
		sh.material_override = em; sh.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.add_child(sh)
	var gy := _ground(Vector3(loop_h.x, 0, loop_h.z) + nn * 0.15) + 0.004; var to := []; var at := Vector3(loop_h.x, gy, loop_h.z) + nn * (0.10 if kind != "wet" else 0.13); var tot := 0.0; var cur_at := Vector3.INF; var cur_fw := Vector3.ZERO
	for i in range(1, rows.size()): tot += (rows[i][1] as Vector3).distance_to(rows[i - 1][1])
	var arc := 0.0; var ph0 := randf_range(0.0, 1.2); var an := randf_range(-0.5, 0.5); var pc: Vector3 = rows[0][1]
	for q in rows:
		var c: Vector3 = q[1]; var st1 := c.distance_to(pc); pc = c; an += st1 * randf_range(-5.0, 6.0)
		arc += st1; an = clampf(an, -0.30, 0.38) if kind != "wet" else 0.34 * sin(arc * 8.5 + ph0) - 0.05   # (along the door, in a slack wave: straight, it was a batten; the shoes stand a hand farther out)
		var fw := (ud if absf(ud.y) < 0.7 else Vector3.UP.cross(nn)) * cos(an) + nn * sin(an); fw.y = 0.0; at += fw.normalized() * st1
		var ac := fw.normalized().cross(Vector3.UP) * TW * 0.5; var up := Vector3.UP * randf_range(0.0, 0.012)
		if kind == "wet":   # (its last hand's breadth turned back on itself in one round: rolled tight, it was a small box)
			var ov := arc - (tot - 0.115)
			if ov > 0.0:
				if cur_at == Vector3.INF: cur_at = at; cur_fw = fw.normalized()
				var rr := 0.034; var th := minf(ov / rr, 2.5); at = cur_at + cur_fw * (rr * sin(th) + maxf(0.0, ov - 2.5 * rr) * cos(2.5)); up = Vector3.UP * (rr - rr * cos(th) + maxf(0.0, ov - 2.5 * rr) * sin(2.5)); ac = cur_fw.cross(Vector3.UP) * TW * 0.5
		to.append([at - ac + up, at + up, at + ac + up * (0.3 if cur_at == Vector3.INF else 1.0)])
	var low := 9.0
	for q in rows: low = minf(low, (q[1] as Vector3).y)
	mi.create_tween().tween_method(func(x: float):
		var now := []
		for i in rows.size():
			var h0: float = (rows[i][1] as Vector3).y; var x1 := maxf(0.0, x - lead * float(i) / rows.size()); var k := clampf((4.9 * x1 * x1) / maxf(h0 - gy, 0.05), 0.0, 1.0)   # (it falls as a thing falls; the lower end is down first)
			var row := []
			for a in 3: row.append((rows[i][a] as Vector3).lerp(to[i][a], k))
			now.append(row)
		var stl := SurfaceTool.new(); stl.begin(Mesh.PRIMITIVE_TRIANGLES); _sheet(stl, now); stl.generate_normals(); mi.mesh = stl.commit()
		if sh:
			var st2 := SurfaceTool.new(); st2.begin(Mesh.PRIMITIVE_TRIANGLES)
			_sheet(st2, now.map(func(q): var m3: Vector3 = q[1]; return [m3 + (q[0] - m3) * 1.12 - Vector3.UP * 0.003, m3 - Vector3.UP * 0.003, m3 + (q[2] - m3) * 1.12 - Vector3.UP * 0.003])); sh.mesh = st2.commit()
		, 0.0, 0.62 + lead, 0.62 + lead)
	st.get_tree().create_timer(0.55 + lead * 0.6).timeout.connect(func(): if is_instance_valid(mi): Sound.one(st, "ch3_blanket", -20.0, at))

# it tears off short: what she had is in her hand, then on the floor; the rest still holds and has to be picked up again
func _tear(s: Dictionary, f: float):
	torn = true; pgq["torn"] = true; Sound.one(st, "tape_rip", -4.0, P(ru, rv))
	_let_fall(s.get("hand", []))
	var ln := _len(s); var p0 := Vector2(float(s.u0), float(s.v0)); var d := (Vector2(float(s.u1), float(s.v1)) - p0) / ln
	var a: float = float(s.f0); var b: float = float(s.f1)
	if end_sg > 0: b = f; s.u1 = (p0 + d * f).x; s.v1 = (p0 + d * f).y
	else: a = 0.0; b -= f; s.u0 = (p0 + d * f).x; s.v0 = (p0 + d * f).y
	s.f0 = a; s.f1 = b; s.erase("hand"); s.erase("end")
	var pr := PackedFloat32Array(); pr.resize(maxi(2, int(ceil(_len(s) / STEP))) + 1); pr.fill(1.0)
	for i in pr.size():
		var si := _len(s) * i / (pr.size() - 1)
		if si > b + 0.001 or si < a - 0.001: pr[i] = 0.0
	s.press = pr; cur = null; need_release = not auto; used["peelpeel"] = 0; _go("find")

var loop_h := Vector3.ZERO     # where her fingers have the end
# the end already off, folded back over what still holds, up to her fingers
func _loop(fr: Vector2, adv: Vector2, off: float) -> Array:
	var k := minf(1.0, off / 0.16)
	var p0 := P(fr.x, fr.y, 0.002); var av := ud * adv.x + vd * adv.y; var ac := (ud * -adv.y + vd * adv.x) * TW * 0.5
	loop_h = p0 + av * (0.02 + 0.10 * k + ahead * 0.6) + nn * (0.015 + 0.10 * k)
	var p1 := p0 - av * 0.026 * k + nn * 0.052 * k   # (a round fold, not a corner)
	var rows := []
	for i in 17:
		var q := i / 16.0; var c := p0 * (1 - q) * (1 - q) + p1 * 2.0 * q * (1 - q) + loop_h * q * q
		var sk := av * 0.016 * sin(PI * minf(1.0, q * 1.6))   # (drawn down, not straight back: the fold lies aslant)
		rows.append([c - ac * (1.0 - 0.35 * q) - sk, c + nn * 0.004 * sin(PI * q), c + ac * (1.0 - 0.35 * q) + sk])
	# what is off already hangs from her fingers, curling on its glue
	var hang := clampf(off - 0.20, 0.0, 0.62)
	if hang > 0.02:
		var sw := av * (0.10 * gust * sin(t * 5.0) - 0.05) + nn * 0.05
		for i in range(1, 11):
			var q := i / 10.0 * hang; var tw := q * 3.2 + 0.25 * sin(t * 3.1 + q * 5.0)
			var c := loop_h - Vector3.UP * q * (1.0 - 0.25 * q) + sw * q + (av * sin(q * 9.0) + nn * (1.0 - cos(q * 9.0))) * 0.022
			rows.append(_across(c, ac, av, q, tw))
	return rows

# a tape that hangs shows its flat side: within a few centimetres it has turned from across the slit to across the fall
func _across(c: Vector3, ac: Vector3, av: Vector3, q: float, tw: float) -> Array:
	var k := smoothstep(0.0, 0.07, q); var a2 := (ac.normalized().slerp((av * cos(tw * 0.35) + nn * sin(tw * 0.35)).normalized(), k)).normalized() * TW * 0.5
	return [c - a2, c + nn * 0.002, c + a2]

# an end she has let go of: it folds off the boards where it still holds, and hangs down the wall, stirred by what comes in
func _hang(fr: Vector2, adv: Vector2, off: float) -> Array:
	var p0 := P(fr.x, fr.y, 0.002); var av := (ud * adv.x + vd * adv.y).normalized(); var ac := (ud * -adv.y + vd * adv.x).normalized() * TW * 0.5
	var ln := minf(off, 0.72); var rows := [[p0 - ac, p0, p0 + ac]]
	for i in range(1, 15):
		var q := i / 14.0 * ln; var b := smoothstep(0.0, 0.10, q)
		var c := p0 - av * minf(q, 0.05) * (1.0 - 0.5 * b) + nn * (0.012 + 0.028 * b + 0.02 * q * (1.0 + gust * sin(t * 3.4 - q * 6.0))) - Vector3.UP * maxf(0.0, q - 0.03) + av * 0.03 * q * sin(t * 2.3 - q * 4.0)
		rows.append(_across(c, ac, av, q, 0.8 * sin(q * 5.0 + t * 0.9)))
	return rows

# ================================================================ boards
# nodes: the boards, first to last; n: out of the wall; after(i): what comes when the i-th is off (it may talk: the work waits)
func begin_boards(nodes: Array, n: Vector3, after: Callable, then: Callable):
	boards = nodes; bi = 0; nn = n; ud = Vector3.UP.cross(nn).normalized(); vd = Vector3.UP; board_cb = after; done_cb = then; lamp_e = 0.0; wind = null
	var bb := AABB(); var first := true
	for b in boards:
		var q: AABB = (b as MeshInstance3D).global_transform * (b as MeshInstance3D).get_aabb(); bb = q if first else bb.merge(q); first = false
	var c := bb.get_center(); L = absf(bb.size.dot(ud.abs())); o = c - ud * L * 0.5 + nn * absf(bb.size.dot(nn.abs())) * 0.5
	_enter("board", c + nn * 0.74 + Vector3.UP * 0.30, c + Vector3.UP * 0.02, 54.0)
	_board_take()

func _board_take():
	if bi >= boards.size(): _go("done"); return
	var b := boards[bi] as MeshInstance3D
	bt0 = b.global_transform; outs = [0.0, 0.0]; pull = 0.0; side = 0; slipped = false; slip_t = 0.0; giving = 0.0
	if b.has_meta("half"):   # she left it with an end out: it is as she left it
		var hf: Array = b.get_meta("half"); bt0 = hf[0]; outs = hf[1]; slipped = hf[2]; b.remove_meta("half"); side = 1 if float(outs[0]) >= 1.0 else 0
	var q: AABB = bt0 * b.get_aabb(); bl = absf(q.size.dot(ud.abs()))
	bh = minf(q.size.y, 0.16); var c := q.get_center()
	ru = (c - o).dot(ud) - bl * 0.5; rv = c.y - o.y
	if not b.has_meta("nails"):   # the nails she drove at eight: they stay in the board, and come out of the wall with it
		b.set_meta("nails", true)
		var m := StandardMaterial3D.new(); m.albedo_color = Color(0.30, 0.30, 0.32); m.roughness = 0.45; m.metallic = 0.4
		for sg in [-1.0, 1.0]:
			var mi := MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = 0.0042; cy.bottom_radius = 0.0028; cy.height = 0.095; mi.mesh = cy; mi.material_override = m
			b.add_child(mi); mi.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, nn)), c + ud * sg * (bl * 0.5 - 0.105) - nn * 0.032)
			var hd := MeshInstance3D.new(); var hc := CylinderMesh.new(); hc.top_radius = 0.0062; hc.bottom_radius = 0.0068; hc.height = 0.003; hd.mesh = hc; hd.material_override = m
			b.add_child(hd); hd.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, nn)), c + ud * sg * (bl * 0.5 - 0.105) + nn * (absf(q.size.dot(nn.abs())) * 0.5 + 0.001))
	_go("grab")

func _way() -> String: return WAYS[clampi(WAYS.size() - boards.size() + bi, 0, WAYS.size() - 1)]

func _board(dt: float, d: Vector2):
	match phase:
		"grab":
			if lines_wait: pull = move_toward(pull, 0.0, dt * 3.0); need_release = not auto   # (the key that moved the lines on is not her hands)
			elif slip_t <= 0.0:
				# until she has hold of it, the mouse takes her hands to one end or the other
				if swap > 0.0: swap = maxf(0.0, swap - dt)
				elif not held and outs[side] <= 0.0 and absf(d.x) > 0.004 and outs[1 - side] < 1.0 and side != (1 if d.x > 0.0 else 0): _swap()
				if held and swap <= 0.0: pull = clampf(pull - d.y * 5.0 + absf(d.x) * 1.0, 0.0, 1.0)
				else: pull = move_toward(pull, 0.0, dt * 4.0)
				# the nail holds until she has drawn hard enough, gives a length all at once, and holds again: what it gave has to be drawn
				# anew. While the wind pushes with her it goes sooner, and farther
				var gk := clampf((gust - 0.3) / 0.7, 0.0, 1.0)
				if giving <= 0.0 and held and swap <= 0.0 and pull > {"hard": 0.72, "slip": 0.55}.get(_way(), 0.62) - 0.27 * gk:
					giving = (randf_range(0.10, 0.17) + 0.15 * gk) * (1.6 if float(outs[1 - side]) >= 1.0 else 1.0) * (0.85 if _way() == "hard" else 1.15)
					if _way() == "split" and side == 1 and float(outs[side]) > 0.45: giving = 1.0      # the wood goes at the nail
					if _way() == "loose" and float(outs[1 - side]) >= 1.0: giving = 1.0
					_pitch(Sound.one(st, "creak3", -9.0 + 7.0 * float(outs[side]), P(ru, rv)), 0.85, 1.25)
				# the wood says how hard she draws: a small creak each step of the way up, higher as it goes
				var stp := int(pull * 5.0)
				if held and giving <= 0.0 and stp > strain: _pitch(Sound.one(st, "creak3", -20.0 + 2.0 * stp, P(ru, rv)), 1.15 + 0.13 * stp, 1.2 + 0.13 * stp)
				strain = stp
				if giving > 0.0:
					var v := dt * (0.9 + 5.0 * giving); giving -= v; pull = maxf(0.0, pull - v * 2.2)
					outs[side] = float(outs[side]) + v
					if _way() == "slip" and not slipped and float(outs[side]) > 0.55:   # wet fingers: it is out of her hands, and springs back
						slipped = true; slip_t = 0.22; pull = 0.0; giving = 0.0; need_release = not auto; pt = 0.0; used["boardgrab"] = 0   # (and the words come back: take hold again)
						Sound.one(st, "ch3_thud", -9.0, P(ru, rv)); Sound.one(st, "ch3_blanket", -8.0, P(ru, rv))
				if float(outs[side]) >= 1.0:
					outs[side] = 1.0; pull = 0.0; giving = 0.0; need_release = not auto
					Sound.one(st, "ch3_thud", -10.0, P(ru, rv)); Sound.one(st, "creak4", -4.0 if _way() == "split" else -12.0, P(ru, rv))
					if _way() == "split" and side == 1: _splinter()
					used["boardgrab"] = int(used.get("boardgrab", 0)) + 1
					if float(outs[1 - side]) >= 1.0: _go("off")
					else: _swap(); pt = 0.0
			if slip_t > 0.0: slip_t -= dt; outs[side] = move_toward(float(outs[side]), 0.28, dt * 1.6)
			_board_pose(0.0)
		"off":
			_board_pose(minf(1.0, pt / 1.5))   # (it turns over in her hands: the nails she drove stand up out of its back)
			if pt >= 1.5:
				Sound.one(st, "ch3_thud", -14.0, (boards[bi] as Node3D).global_position)
				bi += 1
				lines_wait = true
				if board_cb.is_valid(): board_cb.call(bi)
				_board_take()
		"done":
			if not lines_wait: _leave()

# her hands let go, come off the board and go over to its other end
func _swap():
	side = 1 - side; swap = SWAP
	for sd in ["l", "r"]: swap_p[sd] = arms[sd].p if arms.has(sd) else Vector3.INF

func _over(sd: String, to: Vector3) -> Vector3:
	if swap <= 0.0 or not swap_p.has(sd) or swap_p[sd] == Vector3.INF: return to
	var q := 1.0 - swap / SWAP
	return (swap_p[sd] as Vector3).lerp(to, smoothstep(0.0, 1.0, q)) + nn * 0.10 * sin(PI * q)

# the wood gives at the nail, not the nail in the wall: a torn end stays there, and chips fly
func _board_light(dt: float):
	if not is_instance_valid(lamp): return
	lamp.shadow_enabled = false; lamp.omni_range = 2.2
	lamp.global_position = bt0.origin + nn * 0.62 - ud * 0.30 - Vector3.UP * 0.42   # (from where the candle stands, on the face of what she holds)
	lamp.light_energy = move_toward(lamp.light_energy, (0.55 if phase == "off" else 0.10 + 0.22 * maxf(float(outs[0]), float(outs[1])) if phase == "grab" else 0.0) * (0.9 + 0.1 * sin(t * 11.0)), dt * 1.6)

func _splinter():
	var nl := MeshInstance3D.new(); var nm := CylinderMesh.new(); nm.top_radius = 0.0065; nm.bottom_radius = 0.0065; nm.height = 0.005; nl.mesh = nm
	var nmt := StandardMaterial3D.new(); nmt.albedo_color = Color(0.05, 0.05, 0.055); nmt.roughness = 0.5; nl.material_override = nmt; st.add_child(nl)
	nl.global_transform = Transform3D(Basis(ud, nn, ud.cross(nn)), bt0.origin + ud * (bl * 0.5 - 0.105 + 0.008) + nn * 0.016)   # the nail, left in the wall
	var b := boards[bi] as MeshInstance3D; var c := bt0.origin + ud * (bl * 0.5 - 0.075)
	var m: Material = b.get_active_material(0)
	for i in 5:   # (the slivers that fly. What the nail kept of the board is gone: small, in the candle, it was read as fingers or a brush)
		var stl := SurfaceTool.new(); stl.begin(Mesh.PRIMITIVE_TRIANGLES)
		var w := randf_range(0.002, 0.005); var ln := randf_range(0.03, 0.08); var th := 0.002
		var tip := w * randf_range(-0.5, 0.5); var tw := w * 0.12
		var q := [Vector3(0, -w, 0), Vector3(0, w, 0), Vector3(-ln, tip + tw, 0), Vector3(-ln, tip - tw, 0)]
		for f in [[q[0], q[1], q[2], th, th, th * 0.4], [q[0], q[2], q[3], th, th * 0.4, th * 0.4], [q[0], q[3], q[3], th, th * 0.4, -th], [q[0], q[3], q[0], th, -th, -th], [q[1], q[1], q[2], th, -th, th * 0.4], [q[2], q[1], q[2], th * 0.4, -th, -th]]:
			for k in 3: stl.set_uv(Vector2((f[k] as Vector3).x * 2.0, (f[k] as Vector3).y * 4.0)); stl.add_vertex((f[k] as Vector3) + Vector3(0, 0, f[k + 3]))
		stl.generate_normals()
		var mi := MeshInstance3D.new(); mi.mesh = stl.commit(); mi.material_override = m; mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; st.add_child(mi)
		var bs := Basis(ud, Vector3.UP, ud.cross(Vector3.UP))
		var from := c + Vector3.UP * randf_range(-0.05, 0.05) + nn * 0.02
		mi.global_transform = Transform3D(bs, from)
		var v := nn * randf_range(0.5, 1.3) + ud * randf_range(-0.5, 0.7) + Vector3.UP * randf_range(0.2, 1.0); var sp := Vector3(randf(), randf(), randf()).normalized()
		var tm := randf_range(0.5, 0.7); var gch := _ground(from + v * tm)
		mi.create_tween().tween_method(func(x: float): mi.global_transform = Transform3D(Basis(sp, x * 14.0) * bs, Vector3((from + v * x).x, maxf(gch + 0.004, from.y + v.y * x - 4.9 * x * x), (from + v * x).z)), 0.0, tm, tm)

var board_gy := INF   # the ground where this board goes down
# each end off the wall by what its nail has given; then the whole board out in her hands, and down
func _board_pose(k: float):
	var b := boards[bi] as Node3D
	var tr := 0.0035 * gust * sin(t * 31.0)
	var a := [0.0, 0.0]
	for i in 2:
		a[i] = 0.105 * float(outs[i]) + ((0.034 * pull + 0.0025 * pull * sin(t * 27.0)) if i == side else 0.0) + (tr if float(outs[i]) < 1.0 else 0.01 * sin(t * 5.0))
	var yaw := atan2(float(a[0]) - float(a[1]), bl)
	var sag := 0.05 * (float(outs[0]) - float(outs[1])) * 0.6
	var c := bt0.origin
	if k <= 0.0 or board_gy == INF: board_gy = _ground(c + nn * 0.14)
	var e := smoothstep(0.0, 1.0, k)
	var tilt := 0.42 * maxf(float(outs[0]), float(outs[1])) * (1.0 - smoothstep(0.0, 0.4, k))   # its upper edge comes to her first: the nails are seen behind it
	var pos := c + nn * (float(a[0]) + float(a[1])) * 0.5 + nn * 0.20 * sin(PI * minf(e, 0.75)) - Vector3.UP * (c.y - board_gy - 0.02) * smoothstep(0.55, 1.0, k) + ud * 0.12 * e * (1 if bi % 2 == 0 else -1)
	b.global_transform = Transform3D(Basis(nn, sag * (1.0 - e) + 0.25 * e) * Basis(Vector3.UP, yaw) * Basis(ud, tilt - 0.62 * smoothstep(0.05, 0.30, k) * (1.0 - smoothstep(0.50, 0.78, k)) + 1.45 * smoothstep(0.50, 0.92, k)) * bt0.basis, pos)

# the ground right under a place: her feet's height, or lower where she stands on a step above it (版363 の採点「外した板とろうそくの皿が宙に浮く」:
# begun from halfway down the outside stair, what she put down hung 58 cm over the earth)
func _ground(at := Vector3.INF) -> float:
	var y := player.global_position.y
	if at == Vector3.INF: return y
	var q := PhysicsRayQueryParameters3D.create(Vector3(at.x, y + 0.25, at.z), Vector3(at.x, y - 3.0, at.z)); q.exclude = [player.get_rid()]
	var hit: Dictionary = player.get_world_3d().direct_space_state.intersect_ray(q)
	return minf(y, float(hit.position.y)) if not hit.is_empty() else y

# ================================================================ her hands
func _mk_arm(sd: String) -> Dictionary:
	var root: Node3D = st._fp_arm("mio", sd, Vector3(0, 0, 1), Vector3.UP, 0.0)
	root.get_parent().remove_child(root); st.add_child(root); root.visible = true
	var sk: Skeleton3D = root.find_children("*", "Skeleton3D", true, false)[0]
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).layers = 1 | st.ARM_LAYER
	var hb := sk.find_bone("hand_" + sd)
	var to := Transform3D(); var nd: Node3D = sk
	while nd != root: to = nd.transform * to; nd = nd.get_parent()
	var CH6: GDScript = load("res://scripts/ch6.gd")   # (not a preload: ch6 comes back here through ch5)
	var sm := ShaderMaterial.new(); var sh := Shader.new(); sh.code = CH6.ARM_SHADER; sm.shader = sh
	for m in root.find_children("*", "MeshInstance3D", true, false):
		var src := (m as MeshInstance3D).mesh.surface_get_material(0) as BaseMaterial3D
		if src:
			sm.set_shader_parameter("tex", src.albedo_texture)
			if src.normal_enabled and src.normal_texture: sm.set_shader_parameter("nrm", src.normal_texture); sm.set_shader_parameter("has_nrm", true)
		var rel := Transform3D(); var n2: Node3D = m
		while n2 != root: rel = n2.transform * rel; n2 = n2.get_parent()
		sm.set_shader_parameter("to_hand", Projection(rel)); sm.set_shader_parameter("from_hand", Projection(rel.affine_inverse()))
		(m as MeshInstance3D).material_override = sm
	sm.set_shader_parameter("cuff", CH6.CUFF_Z); sm.set_shader_parameter("rim", 1.0); sm.set_shader_parameter("skin", 0.62 if kind != "wet" else 0.55)   # (the hands bright, the sleeves dark: both were the tiles' own tone)
	st._fore_whole(root)   # one sleeve from the cuff out of the picture (a second one put on at the elbow showed as a plain pipe with a seam)
	if sd == "r":
		var fl := OmniLight3D.new(); fl.light_cull_mask = st.ARM_LAYER; fl.shadow_enabled = false; fl.light_color = Color(0.9, 0.86, 0.8); fl.light_energy = 0.9 if corner > 0.0 else 0.4; fl.omni_range = 2.0; fl.omni_attenuation = 1.2; fl.light_volumetric_fog_energy = 0.0
		cc.add_child(fl); fl.position = Vector3(-0.25, 0.3, 0.05)
	return {"root": root, "sk": sk, "hb": hb, "sm": sm, "hr": sk.get_bone_pose_rotation(hb), "s": to.basis.orthonormalized(), "sg": 1.0 if sd == "r" else -1.0,
		"axes": root.get_meta("axes"), "fore": range(sk.get_bone_count()).filter(func(i): return sk.get_bone_name(i).begins_with("index")), "p": Vector3.INF, "f": Vector3.UP, "b": nn, "c": 0.3}

# the hand: its wrist, the way the fingers point, the way its back faces, how far closed; the forearm falls away to her elbow
func _arm(sd: String, dt: float, wrist: Vector3, f: Vector3, back: Vector3, curl: float, thumb := -1.0):
	var a: Dictionary = arms[sd]
	var k := 1.0 - exp(-dt * 16.0)
	var sh := cc.global_position + cc.global_basis.x * 0.23 * float(a.sg) - cc.global_basis.y * 0.42 + cc.global_basis.z * 0.05
	if a.p == Vector3.INF: a.p = sh.lerp(wrist, 0.45); a.f = f; a.b = back
	if leaving: wrist = (sh - cc.global_basis.y * 0.30 + cc.global_basis.z * 0.15).lerp(wrist, smoothstep(0.35, 1.0, lean))   # (down and out of the picture before she is upright)
	elif phase == "sealed" and kind == "lay": wrist -= cc.global_basis.y * 0.22   # 2026-12-31 (採点): two wrists stood at the foot of the picture with nothing to do: done, they go down out of it
	a.p = (a.p as Vector3).lerp(wrist, k); a.w = wrist; a.f = (a.f as Vector3).slerp(f.normalized(), k).normalized() if absf((a.f as Vector3).dot(f.normalized())) < 0.98 else f.normalized().lerp(a.f, 1.0 - k).normalized() if (a.f as Vector3).dot(f.normalized()) > 0.0 else f.normalized()
	a.b = (a.b as Vector3).lerp(back.normalized(), k); a.c = lerpf(float(a.c), curl, k)
	var ff: Vector3 = a.f; var bb: Vector3 = ((a.b as Vector3) - ff * (a.b as Vector3).dot(ff)).normalized()
	var hand := Basis(bb.cross(-ff), bb, -ff)
	var e: Vector3 = ((sh - (a.p as Vector3)).normalized() - cc.global_basis.y * 0.35 + cc.global_basis.x * 0.25 * float(a.sg)).normalized()
	# the wrist bends so far and no more
	if (-ff).normalized().dot(e) < -0.995: e = (e + cc.global_basis.x * 0.2).normalized()
	var q := Quaternion((-ff).normalized(), e)
	var ang := q.get_angle()
	if ang > 1.2: e = (-ff).slerp(e, 1.2 / ang).normalized(); q = Quaternion((-ff).normalized(), e)
	var fore := Basis(q) * hand
	var root: Node3D = a.root; root.global_transform = Transform3D(fore, a.p)
	var sk: Skeleton3D = a.sk; var hb: int = a.hb; var s: Basis = a.s
	var rel := fore.inverse() * hand
	var par := sk.get_bone_parent(hb); var pg := sk.get_bone_global_pose(par).basis.orthonormalized() if par >= 0 else Basis()
	sk.set_bone_pose_rotation(hb, (pg.inverse() * s.inverse() * rel * s * pg * Basis(a.hr as Quaternion)).get_rotation_quaternion())
	for x in a.axes:   # [bone, rest, axis, how much of the curl, thumb]
		var am: float = float(a.c) if not bool(x[4]) or thumb < 0.0 else thumb
		if a.has("pinch") and not bool(x[4]): am = 0.40 if a.fore.has(x[0]) else 0.95   # (the forefinger out to the thumb, the other three shut)
		sk.set_bone_pose_rotation(x[0], (x[1] as Quaternion) * Quaternion(x[2], am * float(x[3])))

# the roll is in the hand: where the hand comes after, the roll comes after with it
func _roll_in(sd: String): var a: Dictionary = arms[sd]; roll.global_position += (a.p as Vector3) - (a.w as Vector3)

# the tear: a short hard turn of the wrist, up and off the boards, then down out of the way
var cut_k := 0.0
func _cut_off() -> Vector3: return ud * 0.045 * way * cut_k + vd * 0.05 * sin(PI * minf(cut_k, 1.0)) + nn * 0.05 * cut_k

func _palm(sd: String, dt: float, at: Vector3, press: bool, f: Vector3):
	# flat on the wood: the middle of the palm on the place, a finger's width over it when she only looks for it
	_arm(sd, dt, at - f * 0.075 - (cam_side() * 0.016 if corner > 0.0 and sd == "r" else Vector3.ZERO) + nn * ((0.020 if press else 0.045) + corner + ((0.032 if sd == "l" else 0.012) if corner > 0.0 else 0.0)), (f - nn * (0.10 if press else 0.02)).normalized(), nn, 0.06 if press else 0.22)

func _hands(dt: float):
	if not on: return
	cut_k = smoothstep(0.02, 0.20, pt) if phase == "cut" else 0.0
	var x := cc.global_basis.x; var y := cc.global_basis.y
	var tall := absf(ud.y) > 0.7 and kind != "board"
	var fr := (Vector3.UP * 0.8 - x * 0.45).normalized(); var fl := (Vector3.UP * 0.75 + x * 0.55).normalized()
	if is_instance_valid(roll): roll.visible = phase in ["roll", "pull", "cut"] and not leaving
	match kind:
		"lay", "wet":
			var fw := (-nn * 0.80 - Vector3.UP * 0.50 - x * 0.16).normalized(); var bw := (Vector3.UP * 0.85 - nn * 0.35).normalized()   # by the floor: from above, the fingers at the wood, the wrist clear of the tiles
			var fwl := (-nn * 0.80 - Vector3.UP * 0.50 + x * 0.20).normalized()
			if kind == "wet" and phase in ["roll", "pull", "cut", "press", "wipe"]:
				if phase in ["roll", "pull", "cut"]:
					var c := P(ru, rv, ROLL_R + (0.022 if phase == "roll" else 0.004)) + _cut_off(); c.y = maxf(c.y, player.global_position.y + TW * 0.5 + 0.004)
					roll.global_transform = Transform3D(Basis(ud, nn, ud.cross(nn)), c) * Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, -ru / ROLL_R - 2.4 * cut_k), Vector3.ZERO)
					_arm("r", dt, c - fw * 0.105 + Vector3.UP * 0.045, fw, bw.rotated(fw, -0.9 * cut_k), 0.60, 0.5); _roll_in("r")
				elif phase == "press":   # the flat of the hand, the fingers lying along the strip
					(arms.r.sm as ShaderMaterial).set_shader_parameter("skin", 0.42); (arms.l.sm as ShaderMaterial).set_shader_parameter("skin", 0.34)   # (all of it on the dark strip: half past its end, on the light, it had no fingers)
					var fp := (-x * 0.90 - nn * 0.24 - Vector3.UP * 0.16).normalized()
					_arm("r", dt, P(ru, rv) - fp * 0.150 + nn * (0.046 if held else 0.078) + Vector3.UP * 0.052, fp, (nn * 0.72 + Vector3.UP * 0.62).normalized(), 0.08, 0.25)
				else:   # the sleeve's heel along the wood, the forearm lying behind it
					(arms.r.sm as ShaderMaterial).set_shader_parameter("skin", 0.55)
					var fs := (-x * 0.78 - nn * 0.50 - Vector3.UP * 0.12).normalized()
					_arm("r", dt, P(ru, 0.045) + nn * (0.052 if held else 0.09) + Vector3.UP * 0.03 + x * 0.05, fs, (Vector3.UP * 0.75 + nn * 0.5).normalized(), 0.30, 0.3)
				if phase == "wipe": _palm("l", dt, P(-0.03, 0.27), true, fl)   # open on the door, to lean on
				else: _arm("l", dt, (P(float(cur.u0), float(cur.v0)) if phase in ["pull", "cut", "press"] and cur != null and ru - float(cur.u0) > 0.18 else P(clampf(ru - 0.30, -0.12, L), 0.03) + nn * 0.10) + ud * 0.035 - fwl * 0.135, fwl, bw, 0.14)
			elif phase in ["roll", "pull", "cut"]:
				if corner > 0.0: (arms.r.sm as ShaderMaterial).set_shader_parameter("skin", 0.30)   # (white by the light, it had no fingers)
				var c := P(ru, rv, ROLL_R + (0.022 if phase == "roll" else 0.004)) + _cut_off()
				roll.global_transform = Transform3D(Basis(ud, 0.42 if tall else 0.55) * Basis(ud, nn, ud.cross(nn)), c + nn * 0.010) * Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, -ru / ROLL_R - 2.4 * cut_k), Vector3.ZERO)
				# her right hand round the roll from below, the thumb through it
				# (drawn to the left it is the left hand's, and the right one holds the end: her arms do not cross)
				if way < 0.0 and phase != "roll" and not tall:
					_arm("l", dt, c - fl * 0.082 + nn * 0.046 - x * 0.012, (fl - nn * 0.22).normalized(), (nn - x * 0.35).normalized().rotated(fl, 0.9 * cut_k), 0.72, 0.5); _roll_in("l")
					_palm("r", dt, P(float(cur.u0), float(cur.v0)) - fr * 0.055 + x * 0.012, true, fr); return
				_arm("r", dt, c - fr * 0.082 + nn * 0.046 + x * 0.012, (fr - nn * 0.22).normalized(), (nn + x * 0.35).normalized().rotated(fr, -0.9 * cut_k), 0.72, 0.5); _roll_in("r")
				var st_k := (1.0 - smoothstep(0.24, 0.36, absf(ru - float(cur.u0)))) if tall and phase != "roll" and cur != null else 0.0
				if tall: (arms.l.sm as ShaderMaterial).set_shader_parameter("skin", 0.34 if st_k > 0.0 else 0.62)
				if st_k > 0.0:   # (by the strip's foot, from the leaf's side: from below, her arm came up out of the floor)
					var fd := (x * 0.80 + Vector3.UP * 0.34 - nn * 0.30).normalized(); _arm("l", dt, P(float(cur.u0) + 0.085, float(cur.v0)) - x * 0.022 - fd * 0.125 + nn * (0.034 + corner), fd, (nn * 0.85 + Vector3.UP * 0.35).normalized(), 0.10)
				elif phase != "roll": _palm("l", dt, P((maxf(float(cur.u0) - (0.02 if ru - float(cur.u0) < 0.30 else 0.0), ru - 0.36) if way > 0.0 else minf(float(cur.u0) + (0.02 if float(cur.u0) - ru < 0.30 else 0.0), ru + 0.36)) if tall else float(cur.u0), float(cur.v0)) + ud * way * 0.042 * smoothstep(0.12, 0.24, absf(ru - float(cur.u0))) - fl * 0.055 - x * (lerpf(0.050, -0.004, smoothstep(0.24, 0.36, absf(ru - float(cur.u0)))) if tall else 0.012), true, fl)   # (at the start by the strip's side, on the leaf: under the roll it was out of the picture)
				else: _palm("l", dt, P(ru, rv) - x * 0.16 - Vector3.UP * 0.10, false, fl)
			elif phase in ["press", "wipe"]:
				if corner > 0.0: (arms.r.sm as ShaderMaterial).set_shader_parameter("skin", 0.12)   # (against the light that comes out under it: both white, they were one shape)
				_palm("r", dt, P(ru, rv) + nn * (0.055 * maxf(0.0, _jolt()) + (0.014 * gust * absf(sin(t * 8.0)) if gust_on and open_f > 0.05 else 0.0)), held, fr if not tall else (Vector3.UP * 0.95 - x * 0.12).normalized())
				_palm("l", dt, P(float(cur.u0), float(cur.v0)) - fl * 0.055 - x * 0.012 if phase == "press" and not flapped and not tall and absf(ru - float(cur.u0)) > 0.20 else P(ru, rv) - x * 0.24 - Vector3.UP * (0.13 if not tall else 0.36), false, fl)
			else:   # she takes her hands away and listens
				_arm("r", dt, P(L * 0.5, 0.0) + x * 0.30 - y * 0.30 + nn * 0.16, fr, nn, 0.35); _arm("l", dt, P(L * 0.5, 0.0) - x * 0.30 - y * 0.30 + nn * 0.16, fl, nn, 0.35)
		"peel":
			if phase == "peel":
				# the hand on its edge, the thumb's side to her eye: thumb and forefinger shut on the end (back up, four fingertips stood before a strip that ran behind them)
				var fp := (Vector3.UP * 0.62 - x * 0.62 - nn * 0.30).normalized(); var bp := (x * 0.66 + Vector3.UP * 0.52 + nn * 0.34).normalized()
				_arm("r", dt, loop_h - fp * 0.098 + bp * 0.026, fp, bp, 0.62, 0.62); arms.r["pinch"] = true; (arms.r.sm as ShaderMaterial).set_shader_parameter("skin", 0.42); (arms.r.sm as ShaderMaterial).set_shader_parameter("rim", 1.7)   # (the candle is on her cuff)
			else: _arm("r", dt, P(ru, rv, 0.03) - (fr - nn * 0.10).normalized() * 0.145 + nn * 0.030, (fr - nn * 0.10).normalized(), (nn + Vector3.UP * 0.4).normalized(), 0.10); arms.r.erase("pinch"); (arms.r.sm as ShaderMaterial).set_shader_parameter("skin", 0.48); (arms.r.sm as ShaderMaterial).set_shader_parameter("rim", 1.0)
			if is_instance_valid(hold_l):   # the candle on her left palm, by the seam: its flame goes over as the seam opens
				var hx := (P(ru, rv) - cc.global_position).dot(x)
				var at := cc.global_position + x * clampf(hx - 0.26, -0.35, -0.27) - y * (0.176 + 0.05 * smoothstep(-0.05, -0.25, hx)) - cc.global_basis.z * 0.44
				hold_p = at if hold_p == Vector3.INF else hold_p.lerp(at, 1.0 - exp(-dt * 5.0))
				hold_l.global_transform = Transform3D(Basis(), hold_p)
				var ff := (-nn + x * 0.35).normalized()
				(arms.l.sm as ShaderMaterial).set_shader_parameter("skin", 0.20)   # (under the pale dish, by the flame)
				_arm("l", dt, hold_p - ff * 0.085 - Vector3.UP * 0.022, ff, -Vector3.UP, 0.16, 0.2)
			else: _palm("l", dt, P(clampf(ru - 0.30, -0.05, L), -0.10), phase == "peel", fl)
		"board":
			var b := boards[mini(bi, boards.size() - 1)] as Node3D
			for sd in ["l", "r"]:   # (the candle lights the boards and the hand by it alike: near it the hand goes darker, or it is lost on them)
				if arms[sd].p != Vector3.INF and is_instance_valid(st.candle): (arms[sd].sm as ShaderMaterial).set_shader_parameter("skin", lerpf(0.24, 0.42, smoothstep(0.62, 1.0, (arms[sd].p as Vector3).distance_to((st.candle as Node3D).global_position))) + (0.24 if bi >= 1 else 0.0))
			if phase in ["grab", "off"] and bi < boards.size():   # (while they talk through the window too: her hands stay on the next one)
				var off := (b.global_position - bt0.origin)
				var shk := (ud * sin(t * 43.0) + Vector3.UP * sin(t * 37.0 + 1.0)) * 0.0035 * pull * pull   # (how hard she is drawing)
				for i in 2:
					var sg := -1.0 if i == 0 else 1.0; var sd := "l" if i == 0 else "r"
					# one by the other, the fingers hooked over the board's upper edge (and so while it comes away in her hands): both hands and her weight on the end she pulls
					# (the one at the end the same way, by the end's corner: gone round behind the end it showed no finger, a wedge with no hand)
					var e2: Vector3 = b.global_transform * bt0.affine_inverse() * (bt0.origin + (ud * sg * (bl * 0.5 - 0.062) if i == side else -ud * sg * (bl * 0.5 - 0.215)).lerp(ud * sg * 0.24, smoothstep(0.0, 0.25, pt) if phase == "off" else 0.0) + Vector3.UP * bh * 0.5)
					var f2 := (Vector3.UP * 0.88 - nn * 0.42 - ud * sg * (0.20 if i != side else 0.10)).normalized()
					_arm(sd, dt, _over(sd, e2 - f2 * 0.072 + shk + nn * (0.034 + (0.02 if not held and phase == "grab" else 0.0) + (0.11 * clampf(slip_t / 0.12, 0.0, 1.0) if i == side else 0.0))), f2, (nn * 0.85 + Vector3.UP * 0.35).normalized(), 0.52 if held or phase == "off" else 0.40, 0.3)
			else:
				_arm("r", dt, P(L * 0.5, 0.0) + x * 0.26 - y * 0.40 + nn * 0.22, fr, nn, 0.4); _arm("l", dt, P(L * 0.5, 0.0) - x * 0.26 - y * 0.40 + nn * 0.22, fl, nn, 0.4)

# ================================================================ another's strips on a slit (Makoto's, ch3.gd): the light, and how it goes
# (also the light of a slit no one is at: from before she comes to it, and after she has peeled it)
func other_begin(): lit = false; lean = 0.0; strips = []; cur = null; phase = "roll"; _mk_glow()
func other_tick(dt: float, ph: String):
	phase = ph; gust = 0.55 + 0.35 * sin(t * 1.7); lean = move_toward(lean, 1.0, dt / 1.2); _slit(dt)
func other_show(on_: bool): for g in glow: (g as Node3D).visible = on_
func other_end():
	for g in glow: if is_instance_valid(g): (g as Node).queue_free()
	glow = []; glow_v = []; strips = []; cur = null

# ================================================================ things
# her hands' own shadow on the board they are on (the hand and the wood are one colour in the candle's light)
var shades: Array = []
var off_sh: MeshInstance3D
func _hand_shade():
	if shades.is_empty():
		var sh := Shader.new(); sh.code = """shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;
void fragment() { float d = length((UV - 0.5) * 2.0); ALBEDO = vec3(mix(0.34, 1.0, smoothstep(0.35, 1.0, d))); }"""
		for i in 2:
			var mi := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(0.115, 0.16); mi.mesh = q; var m := ShaderMaterial.new(); m.shader = sh; mi.material_override = m
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; st.add_child(mi); shades.append(mi)
	if kind == "wet":
		var a: Dictionary = arms.r; (shades[1] as Node3D).visible = false; var mi: MeshInstance3D = shades[0]
		mi.visible = phase == "press" and a.p != Vector3.INF and lean > 0.8 and not leaving
		if mi.visible:
			var c: Vector3 = (a.p as Vector3) + (a.f as Vector3) * 0.105; c += nn * (0.014 - (c - o).dot(nn)) - Vector3.UP * 0.004
			mi.global_transform = Transform3D(Basis(ud.normalized() * 3.0, Vector3.UP * 1.1, ud.cross(Vector3.UP)), c)
		return
	# the board in her hands stands off the others: its shadow on them (of one tone, its face was lost and its upper edge alone was a black bar)
	if off_sh == null:
		var os := Shader.new(); os.code = """shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;
uniform float a = 1.0;
void fragment() { vec2 d = abs(UV - 0.5) * 2.0; float e = smoothstep(1.0, 0.86, d.x) * smoothstep(1.0, 0.55, d.y); ALBEDO = vec3(1.0 - 0.66 * e * a); }"""
		off_sh = MeshInstance3D.new(); var oq := QuadMesh.new(); oq.size = Vector2(1, 1); off_sh.mesh = oq; var om := ShaderMaterial.new(); om.shader = os; off_sh.material_override = om
		off_sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; off_sh.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; st.add_child(off_sh)
	off_sh.visible = phase == "off" and bi < boards.size()
	if off_sh.visible:
		var bp: Vector3 = (boards[bi] as Node3D).global_position; bp += nn * ((bt0.origin - bp).dot(nn) + absf((bt0 * (boards[bi] as MeshInstance3D).get_aabb()).size.dot(nn.abs())) * 0.5 + 0.0015)
		(off_sh.material_override as ShaderMaterial).set_shader_parameter("a", smoothstep(0.0, 0.2, pt) * (1.0 - smoothstep(1.0, 1.4, pt)))
		off_sh.global_transform = Transform3D(Basis(nn, 0.25 * smoothstep(0.0, 1.0, pt / 1.5)) * Basis(ud * bl * 1.04, Vector3.UP * bh * 1.9, nn), bp - Vector3.UP * bh * 0.42 + ud * 0.02)
	var ok: bool = (phase == "grab" or phase == "off" and pt < 0.5) and swap <= 0.0 and not leaving and lean > 0.8 and bi < boards.size()
	for i in 2:
		var a: Dictionary = arms["l" if i == 0 else "r"]; var mi: MeshInstance3D = shades[i]; mi.visible = ok and a.p != Vector3.INF and phase == "grab"
		if not mi.visible: continue
		var b := boards[bi] as MeshInstance3D; var th := absf((bt0 * b.get_aabb()).size.dot(nn.abs())) * 0.5
		var tf := b.global_transform * bt0.affine_inverse(); var c: Vector3 = (a.p as Vector3) + (a.f as Vector3) * 0.050 + ud * 0.008 + Vector3.UP * 0.006
		var lc: Vector3 = tf.affine_inverse() * c; var al := (lc - bt0.origin).dot(ud); lc += ud * (clampf(al, -bl * 0.5 + 0.055, bl * 0.5 - 0.055) - al); lc += nn * ((bt0.origin - lc).dot(nn) + th + 0.0015)
		mi.global_transform = tf * Transform3D(Basis(ud, Vector3.UP, ud.cross(Vector3.UP)), lc)

func _mk_roll():
	roll = Node3D.new(); st.add_child(roll)
	var ring := func(r0: float, r1: float, w: float, col: Color, rough: float):
		var stl := SurfaceTool.new(); stl.begin(Mesh.PRIMITIVE_TRIANGLES); stl.set_smooth_group(-1)
		for i in 36:
			var a := TAU * i / 36.0; var b := TAU * (i + 1) / 36.0
			var c := func(r: float, g: float, yy: float) -> Vector3: return Vector3(cos(g) * r, yy, sin(g) * r)
			for q in [[r1, r1, -w, w], [r1, r0, w, w], [r0, r0, w, -w], [r0, r1, -w, -w]]:
				var p0: Vector3 = c.call(q[0], a, q[2]); var p1: Vector3 = c.call(q[0], b, q[2]); var p2: Vector3 = c.call(q[1], b, q[3]); var p3: Vector3 = c.call(q[1], a, q[3])
				for v in [p0, p1, p2, p0, p2, p3]: stl.add_vertex(v)
		stl.generate_normals()
		var mi := MeshInstance3D.new(); mi.mesh = stl.commit(); mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		var m := StandardMaterial3D.new(); m.albedo_color = col; m.roughness = rough; m.cull_mode = BaseMaterial3D.CULL_DISABLED; mi.material_override = m; roll.add_child(mi)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # (her arms cast none: the roll's alone lay on the boards beyond her hand as a loose black square)
	ring.call(0.039, ROLL_R, TW * 0.5, Color(0.185, 0.185, 0.195), 0.7)
	ring.call(0.0335, 0.039, TW * 0.5 + 0.0008, Color(0.74, 0.60, 0.42), 0.9)

# rain that has come in under the door: soaked up the wood, higher here and lower there, no straight edge
const WET_SH := """shader_type spatial;
render_mode blend_mix, depth_draw_never;
uniform float a = 0.62;
uniform vec2 size = vec2(0.8, 0.13);
uniform float open_a[40];   // how far the slit is open, piece by piece: what is shut has no light to shine in the wet
uniform int nb = 0;
uniform bool flip = false;
float n1(float x) { float i = floor(x); float f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(fract(sin(i * 127.1) * 43758.5), fract(sin((i + 1.0) * 127.1) * 43758.5), f); }
void fragment() {
	float x = UV.x * size.x; float y = (1.0 - UV.y);
	float top = 0.42 + 0.38 * n1(x * 9.0) + 0.14 * n1(x * 31.0 + 4.0);
	float e = smoothstep(top, top - 0.22, y) * smoothstep(0.0, 0.10, UV.x) * smoothstep(1.0, 0.90, UV.x);
	// the light from the slit in it: a shine down the grain, broken up, and a drop here and there on its way. Dry, it is gone
	float g = n1(x * 260.0) * 0.6 + n1(x * 90.0 + 3.0) * 0.4;
	float sheen = smoothstep(0.56, 0.86, g) * smoothstep(0.35, 0.75, n1(x * 17.0 + y * 3.0)) * (0.55 + 0.45 * n1(y * 14.0 + x * 40.0));
	float cx = x * 17.0; float id = floor(cx); float r1 = fract(sin(id * 91.7) * 43758.5); float r2 = fract(sin(id * 37.3 + 2.0) * 24634.6);
	float px = abs(fract(cx) - 0.25 - 0.5 * r2) / 17.0;   // metres
	float head = fract(TIME * (0.09 + 0.10 * r2) + r1); float yy = (1.0 - head) * top;
	float dy = (y - yy) * size.y;
	float drop = smoothstep(1.0, 0.4, length(vec2(px / 0.0022, dy / (dy > 0.0 ? 0.008 : 0.003))));
	float tail = smoothstep(0.0016, 0.0004, px) * step(0.0, dy) * smoothstep(0.05, 0.0, dy) * 0.5;
	float shine = clamp(sheen * e * 0.55 + (drop + tail) * step(y, top), 0.0, 1.0) * smoothstep(0.0, 0.10, UV.x) * smoothstep(1.0, 0.90, UV.x) * a / 0.62;
	if (nb > 0) { float ux = clamp(((flip ? 1.0 - UV.x : UV.x) * size.x - 0.05) / (size.x - 0.10), 0.0, 0.999); shine *= mix(0.10, 1.0, open_a[int(ux * float(nb))]); }
	ALBEDO = vec3(0.02, 0.02, 0.025); EMISSION = vec3(0.62, 0.74, 0.95) * shine * 0.9; ROUGHNESS = 0.08; SPECULAR = 0.9; ALPHA = max(a * e, shine * 0.85);
}
"""
func _wet_sheet() -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(L + 0.1, 0.13); mi.mesh = q
	var sh := Shader.new(); sh.code = WET_SH; var m := ShaderMaterial.new(); m.shader = sh; m.set_shader_parameter("a", 0.62); m.set_shader_parameter("size", q.size)
	mi.material_override = m; mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; m.set_shader_parameter("flip", ud.cross(vd).dot(nn) <= 0.0)
	mi.ready.connect(func(): mi.global_transform = Transform3D(Basis(ud, vd, ud.cross(vd)) if ud.cross(vd).dot(nn) > 0.0 else Basis(-ud, vd, -ud.cross(vd)), P(L * 0.5, 0.035, 0.0004)))
	return mi

# the storm's light through the slit
const GLOW_SH := """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
instance uniform vec2 glow = vec2(1.0);   // at its left and its right
instance uniform vec2 ends = vec2(1.0);   // the haze round it goes out toward the ends
instance uniform vec2 cut = vec2(1.0);   // 0 where the boards lie past the window, on the wall
instance uniform vec2 spill = vec2(0.0);   // at its left and its right
instance uniform float open_h = 0.02;   // metres
uniform float tall = 0.24;
uniform float gain = 1.0;
void fragment() {
	float d = abs(UV.y - 0.5) * tall;
	float core = smoothstep(open_h * 0.5, open_h * 0.2, d);
	float hw = max(open_h * 1.2, 0.03); float halo = exp(-d * d * 7.0 / (hw * hw)) * 0.22;
	float wash = exp(-d * d / (0.042 * 0.042)) * 0.75 * mix(spill.x, spill.y, UV.x) * smoothstep(tall * 0.5, tall * 0.35, d);
	ALBEDO = gain * vec3(0.72, 0.80, 1.0) * ((core * 1.5 * mix(cut.x, cut.y, UV.x) + halo * mix(ends.x, ends.y, UV.x)) * mix(glow.x, glow.y, UV.x) + wash);
}
"""
func _mk_glow():
	var nb := maxi(6, int(round(L / BIN))); var seg := L / nb
	var sh := Shader.new(); sh.code = GLOW_SH
	var m := ShaderMaterial.new(); m.shader = sh
	var q := QuadMesh.new(); q.size = Vector2(seg * 1.02, 0.24); spill = PackedFloat32Array()
	glow = []; glow_v = []
	for b in nb:
		var g := MeshInstance3D.new(); g.mesh = q; g.material_override = m
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; st.add_child(g)
		g.global_transform = Transform3D(Basis(ud, vd, ud.cross(vd)), P((b + 0.5) * seg, 0.0, -0.001))
		g.set_instance_shader_parameter("glow", Vector2.ZERO); g.set_instance_shader_parameter("open_h", clampf(h, 0.008, 0.075))
		g.set_instance_shader_parameter("ends", Vector2(clampf(b / 2.0, 0.0, 1.0), clampf((nb - 1 - b) / 2.0, 0.0, 1.0)))
		# 2026-12-27（採点「白い帯が窓枠の外の壁まで伸び、蛍光灯に見える」）: the boards are nailed 6–14 cm past the opening on either side, and behind them there is wall
		if corner <= 0.0 and L > 0.6:
			var cu := func(u: float) -> float: return smoothstep(0.08, 0.17, minf(u, L - u))
			g.set_instance_shader_parameter("cut", Vector2(cu.call(b * seg), cu.call((b + 1) * seg))); g.set_instance_shader_parameter("ends", Vector2(cu.call(b * seg), cu.call((b + 1) * seg)))
		if corner > 0.0: _corner_glow(g, m, seg)
		glow.append(g); glow_v.append(1.0)

# a door's edge is no flat wall: the leaf lies back, the frame stands 5 cm out before it, both facing the room. One flat sheet
# across the corner was behind both. The light lies on each: the whole sheet on the leaf (the frame hides its far half), a half on
# the frame's face
func _corner_glow(g: MeshInstance3D, m: Material, seg: float):
	var face := Vector3(-1, 0, 0); var side := Vector3(0, 0, 1)
	g.global_transform = Transform3D(Basis(ud, side, ud.cross(side)), g.global_position + nn * 0.001 - face * 0.014 - side * 0.010); g.set_instance_shader_parameter("open_h", 0.028)   # (its core lies on the leaf, by the frame)
	var stl := SurfaceTool.new(); stl.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q in [[-1, 0], [1, 0], [1, 1], [-1, 0], [1, 1], [-1, 1]]:
		stl.set_uv(Vector2(0.5 + 0.5 * q[0], 0.5 + 0.5 * q[1])); stl.add_vertex(Vector3(q[0] * seg * 0.51, q[1] * 0.12, 0))
	var c := MeshInstance3D.new(); c.mesh = stl.commit(); c.material_override = m; c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; c.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	g.add_child(c); c.global_position = g.global_position + face * 0.052 + side * 0.012
	c.set_instance_shader_parameter("open_h", 0.002); c.set_instance_shader_parameter("glow", Vector2.ZERO)

func _pitch(p: Node, a: float, b: float):
	if p is AudioStreamPlayer3D: (p as AudioStreamPlayer3D).pitch_scale = randf_range(a, b)

# what was laid, to be laid again at four o'clock
func record() -> Dictionary:
	var out := []
	for s in strips: if not s.get("gone", false): out.append([s.u0, s.v0, s.u1, s.v1])
	return {"s0": o, "s1": o + ud * L, "h": h, "strips": out}

# strips on a wall as they were laid (or, when no one laid them, as she would have): their nodes are st's
func put(s: Dictionary, n: Vector3) -> Array:
	_frame(s, n); strips = []; kind = "put"
	var src: Array = s.get("strips", [])
	if src.is_empty():
		var m := int(ceil((L + 0.02) / SPAN)); var rows := int(ceil(h / (TW * 0.9)))
		for r in rows:
			for i in m: src.append([L * i / m - 0.01, (r - (rows - 1) * 0.5) * TW * 0.85, L * (i + 1) / m + 0.02, (r - (rows - 1) * 0.5) * TW * 0.85 + 0.004 * (1 if i % 2 else -1)])
	for q in src:
		var x := _new_strip(q[0], q[1]); x.u1 = q[2]; x.v1 = q[3]
		var pr := PackedFloat32Array(); pr.resize(maxi(2, int(ceil(_len(x) / STEP))) + 1); pr.fill(1.0); x.press = pr
		strips.append(x); _ribbon(x)
	var out := strips; strips = []
	return out

# ================================================================ the unattended run: a steady hand (--hwslant: the first strip crooked, to see the leak and the second)
var au := 0.0
func _auto(dt: float) -> Vector2:
	need_release = false
	match phase:
		"roll":
			var left := open_places()
			if left.is_empty(): held = true; return Vector2.ZERO
			var u := maxf(0.0, float(left[0]) * L - 0.03); var v := _open_v(float(left[0]) * L)
			var d := Vector2(u - ru, v - rv); held = d.length() < 0.004 and pt > 0.7
			return d.limit_length(dt * 0.7)
		"pull":
			var left := open_places(); var u1 := minf(L + 0.02, float(cur.u0) + SPAN - 0.02); var last := u1
			var v1 := _open_v(minf(u1, L - 0.02))
			if "--hwslant" in OS.get_cmdline_user_args() and laid == 0: v1 = 0.05
			var d := Vector2(last - ru, (v1 - float(cur.v0)) * (ru - float(cur.u0)) / maxf(0.05, last - float(cur.u0)) + float(cur.v0) - rv)
			held = d.length() > 0.006 or pt < 0.3
			return d.limit_length(dt * 0.62)
		"press":
			var pr: PackedFloat32Array = cur.press; var i := 0
			while i < pr.size() and pr[i] >= 1.0: i += 1
			var k := minf(1.0, float(i) / (pr.size() - 1)); held = pt > 0.9
			return (Vector2(lerpf(float(cur.u0), float(cur.u1), k), lerpf(float(cur.v0), float(cur.v1), k)) - Vector2(ru, rv)).limit_length(dt * (0.55 if held else 1.4))
		"wipe":
			held = pt > 0.5
			return Vector2(((0.5 + 0.5 * sin(pt * 3.4 - 1.5)) * L - ru), 0.0).limit_length(dt * 1.4)
		"find":
			held = pt > 0.7
			if strips.is_empty(): return Vector2.ZERO
			var s: Dictionary = strips[-1]; var e := Vector2(float(s.u0), float(s.v0)) + (Vector2(float(s.u1), float(s.v1)) - Vector2(float(s.u0), float(s.v0))).normalized() * float(s.get("f1", _len(s)))
			return (e - Vector2(ru, rv)).limit_length(dt * 1.2)
		"peel":
			held = true
			var dir := Vector2(float(cur.u1) - float(cur.u0), float(cur.v1) - float(cur.v0)).normalized()
			return -dir * end_sg * dt * 0.34
		"grab":
			held = pt > 0.6 and not lines_wait
			return Vector2(0.0, -dt * 0.3)
	return Vector2.ZERO

# where across the slit a strip should go to shut what is open at u
func _open_v(u: float) -> float:
	if kind == "wet": return 0.008
	var lo := 9.0; var hi := -9.0
	for k in 5:
		var v := h * (k / 4.0 - 0.5)
		if not _closed(u, v * 0.96): lo = minf(lo, v); hi = maxf(hi, v)
	if lo > hi: return 0.0
	return (lo + hi) * 0.5 if hi - lo < TW * 0.85 else lo + TW * 0.42
