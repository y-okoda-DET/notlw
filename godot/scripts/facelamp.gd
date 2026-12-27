## 戸口の警察官の顔に、弱い光を1つ（2026-12-27、採点 4「警察官の顔に目鼻が無い」）。車の前照灯が後ろにあり、顔は一色の暗い面に刷られていた。
## 玄関から返る光のつもりで、顔の斜め前の低い所から頭だけに当てる（ほかの物は明るくしない）。序章と第6章で同じ物。--faceold: 入れる前
## 2026-12-27（ユーザー「もう少し暗めにした方が雰囲気出る。真っ暗じゃないけど、顔がはっきりわからない程度に」）: 0.5 → 0.17
extends RefCounted
const LAYER := 1 << 16
static func put_on(who: Node3D, head: Node, at := Vector3(0.34, 1.50, 0.62), e := 0.17):
	if "--faceold" in OS.get_cmdline_user_args() or who.has_node("facelamp"): return
	if head is GeometryInstance3D: (head as GeometryInstance3D).layers |= LAYER
	for gi in head.find_children("*", "GeometryInstance3D", true, false): (gi as GeometryInstance3D).layers |= LAYER
	var l := OmniLight3D.new(); l.name = "facelamp"; l.light_color = Color(1.0, 0.9, 0.76); l.light_energy = e; l.omni_range = 1.4; l.omni_attenuation = 1.0
	l.light_specular = 0.0; l.light_volumetric_fog_energy = 0.0; l.shadow_enabled = false; l.light_cull_mask = LAYER; l.set_meta("own_shadow", true)
	who.add_child(l); l.position = at
