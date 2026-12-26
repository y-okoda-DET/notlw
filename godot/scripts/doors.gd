## 段階2 家まるごと: the doors open and close (試作90, ユーザー「扉、開くと嬉しいけど、難しいかな？（開けられないところは
## 開けられないと出ればOK」). Each hinged leaf (door_*, door2_*: kept out of the joined, lightmapped mesh) gets its own
## collision that turns with it; E on a door within reach swings it shut or open. Doors that will not open say so, in
## the same small serif line at the bottom left that names what you look at in the story scenes.
extends Node
const Type = preload("res://scripts/type.gd")
const Sound = preload("res://scripts/sound.gd")

const REACH := 1.9
const SWING := 0.7          # seconds
var main
var cam: Camera3D           # the player's; looked up each frame (the body is made anew for shots)
var doors := {}             # leaf MeshInstance3D -> {pivot, open (rad), closed (rad), is_open, locked}
var label: Label
var say_until := 0.0
var t := 0.0

func setup(m):
	main = m
	# 2026-11-14（ユーザー「この光源はなに？」、地下の階段から見上げた地下の扉のノブ）：黒い丸いノブが、刷りで小さな灯りに見えた。
	# ノブは真鍮の色に（どの扉も同じ）
	var brass := StandardMaterial3D.new(); brass.albedo_color = Color(0.62, 0.50, 0.30); brass.metallic = 0.7; brass.roughness = 0.4
	for k in main.S.env_node.find_children("door_*knob*", "MeshInstance3D", true, false): (k as MeshInstance3D).material_override = brass
	var font: Font = Type.say()
	var layer := CanvasLayer.new(); layer.layer = 13; add_child(layer)
	label = Label.new(); label.add_theme_font_override("font", font)
	var u: float = main.get_viewport().get_visible_rect().size.y / 1080.0
	label.add_theme_font_size_override("font_size", int(26 * u))
	label.add_theme_color_override("font_color", Color(0.96, 0.93, 0.86))
	Type.soft(label, u)
	label.position = Vector2(60 * u, main.get_viewport().get_visible_rect().size.y - 150 * u)
	layer.add_child(label)
	var ST: Dictionary = main.ST
	for mi in main.S.env_node.find_children("door*", "MeshInstance3D", true, false):
		var nm := String(mi.name)
		if not (nm.begins_with("door_") or nm.begins_with("door2_")) or nm.contains("knob") or nm.contains("glass"): continue
		var piv := mi.get_parent() as Node3D
		if piv == null or not String(piv.name).contains("pivot"): continue
		if doors.values().any(func(d): return d.pivot == piv): continue
		var key := nm.get_slice(".", 0)
		# the leaf's own collision, a child of the leaf so it turns with it
		var aabb: AABB = mi.get_aabb()
		var sb := StaticBody3D.new(); var cs := CollisionShape3D.new(); var bx := BoxShape3D.new()
		bx.size = aabb.size; cs.shape = bx; cs.position = aabb.get_center(); sb.add_child(cs); mi.add_child(sb)
		sb.set_meta("door", mi)
		var cur := piv.rotation.y
		var locked := ""
		if key == "door_front" and ST.get("boards", false): locked = "開かない。"   # 試作281（ユーザー「開かない、外から誰かが押さえているは変。トル」）
		elif key == "door_back" and ST.get("boards", false): locked = "開かない。"   # 2026-11-16（docs/資料/夏希をゾンビに見せる証拠_2026-11-16.md）: 3:30 she comes in by this door
		elif key == "door_barred" and absf(cur) < 0.3: locked = "開かない。"   # shut from 0:00 (Taiga behind it); open before
		elif key == "door_study": locked = "鍵がかかっていて、開かない。"   # 2026-11-27（ユーザー赤字 #4）: the owner's study, kept locked (it was a fusuma)
		var rest := 0.0
		# 2026-11-28（ユーザー試作298 #29「扉が開かない設定なのに、中が丸見え」、2時の廊下）: the plans left the study's door open at
		# some hours. It is locked all night: shut whatever the plans say
		if key == "door_study" and absf(cur) > 0.01: piv.rotation.y = 0.0; cur = 0.0
		# 2026-11-29（ユーザー、試作300 #22「前も指摘したけど、ここの部屋の中が見える」、4時半の階段の下から）: shut, it still showed
		# the room. The leaf was there (its collision, ［扉｜Ｅ］; a red override did not show either): it stands in the wall's
		# thickness, and the wall's occluder (baked when that wall was a fusuma's, whole) hid it. A leaf is never culled by occluders
		mi.ignore_occlusion_culling = true
		# 試作315 #11（ユーザー「扉の張り紙が消えることがある」、23時の地下の扉）: the notice on the cellar door (cellar_note, under the
		# leaf's pivot) stood in the same wall thickness and the wall's occluder hid it from some places. All the leaf's parts too
		for part in piv.find_children("*", "GeometryInstance3D", true, false): (part as GeometryInstance3D).ignore_occlusion_culling = true
		if piv == main.door_pivot: rest = float(main.S.get("door_rot", 0.0)) - deg_to_rad(float(ST.get("front", 0)))
		doors[mi] = {"pivot": piv, "rest": rest, "open": cur, "is_open": absf(cur - rest) > 0.3, "locked": locked, "key": key, "box": bx, "body": sb}
		# 試作97 (ユーザー「半開きみたいになっているのが変に感じた」): a door left ajar in the plans stood half open all night,
		# and the story's open_key left it so. An open door here is open all the way (the front door keeps its dusk angle)
		if doors[mi].is_open and piv != main.door_pivot and key != "door_barred":
			doors[mi].open = rest + signf(cur - rest) * deg_to_rad(92.0)
			# the cellar door: opened all the way the plans' way, its leaf lay over the stairwell (ユーザー「上るとき、ここに
			# 板があるのは変」) and turned its 発電機 notice to the wall. It opens into the hall, and at dusk it is shut
			if key == "door_cellar":
				doors[mi].open = _hall_side(mi, doors[mi])   # (rest - the plans' way still left it over the stair: 試作121)
				if main.TIME == "dusk": doors[mi].is_open = false
			# 試作313 #14（ユーザー「ここの扉、この時点では閉じている状態にする」、20時の廊下から）: the plans left the pantry open at
			# 20時; no one has been in it yet. Shut (it opens to E as any door)
			if key == "door_pantry" and main.TIME == "t20": doors[mi].is_open = false
			piv.rotation.y = doors[mi].open if doors[mi].is_open else rest
	for nm in main.S.env_node.find_children("cellar_note*", "GeometryInstance3D", true, false):
		(nm as GeometryInstance3D).ignore_occlusion_culling = true   # 試作315 #11
		# 2026-12-06（#11 の撮り直し）: it still went at 0時: lit by her own candle only, it went as dark as the leaf when her hands took
		# the tape and the candle was put by. White paper keeps a little of the hall's dark: a faint glow of its own print
		var mi3 := nm as MeshInstance3D
		if mi3 and mi3.mesh:
			for si in mi3.mesh.get_surface_count():
				var sm := (mi3.get_active_material(si) as StandardMaterial3D)
				if sm == null: continue
				sm = sm.duplicate(); sm.emission_enabled = true; sm.emission_texture = sm.albedo_texture
				sm.emission = Color(1, 1, 1); sm.emission_energy_multiplier = 0.012
				mi3.set_surface_override_material(si, sm)
	# a shut door opens to the side where the swept leaf meets the least (walls, furniture): the plans give no side
	await get_tree().physics_frame
	for mi in doors:
		var d: Dictionary = doors[mi]
		if d.is_open: continue
		if d.pivot == main.door_pivot: d.open = d.rest + deg_to_rad(105.0); continue   # as it stands at dusk
		# 2026-11-14（ユーザー「1階から地下を見下ろすと、下りの階段が見えない。謎の板」）: shut at 20:00, the cellar door chose the
		# stairwell's side (nothing there for the leaf to meet) and hung over the stair when Taiga opened it. It opens into the hall
		# (plan +y of its wall at 5.6, Godot +z)
		if d.key == "door_cellar": d.open = _hall_side(mi, d); continue
		var best := 0.0; var fewest := 1 << 30
		for a in [deg_to_rad(92.0), deg_to_rad(-92.0)]:
			var hits := 0
			for f in [0.35, 0.7, 1.0]:
				hits += _hits_at(mi, d, d.rest + a * f)
			if hits < fewest: fewest = hits; best = a
		d.open = d.rest + best
	if "--doorlist" in OS.get_cmdline_user_args():   # check only
		for mi in doors:
			var c: Vector3 = mi.global_transform * mi.get_aabb().get_center(); var w := _doorway(mi)
			print("DOORLIST %s hinge=(%.2f,%.2f) leaf=(%.2f,%.2f) way=(%.2f,%.2f) open=%s" % [doors[mi].key, doors[mi].pivot.global_position.x + 4.8, doors[mi].pivot.global_position.z + 6.3, c.x + 4.8, c.z + 6.3, w.x + 4.8, w.z + 6.3, doors[mi].is_open])

# the cellar door's open angle on the hall's side of its wall (plan +y of 5.6, Godot +z): its leaf's middle there
func _hall_side(mi: MeshInstance3D, d: Dictionary) -> float:
	var piv: Node3D = d.pivot; var keep := piv.rotation.y; var pick: float = d.rest + deg_to_rad(92.0)
	var wall_z: float = piv.global_position.z
	for a2 in [deg_to_rad(92.0), deg_to_rad(-92.0)]:
		piv.rotation.y = d.rest + a2
		var c: Vector3 = mi.global_transform * mi.get_aabb().get_center()
		if c.z > wall_z + 0.2: pick = d.rest + a2
	piv.rotation.y = keep
	# 試作232（ユーザー「柱が扉を突き抜けている」、20時）: at 92° the leaf lay along the kitchen wall and the kitchen door's
	# jamb came through it. It stops at 68°, clear of the wall
	return d.rest + (pick - d.rest) * 68.0 / 92.0

func _hits_at(mi: MeshInstance3D, d: Dictionary, ang: float) -> int:
	var piv: Node3D = d.pivot
	var keep := piv.rotation.y
	piv.rotation.y = ang
	var q := PhysicsShapeQueryParameters3D.new()
	var bx := BoxShape3D.new(); var sz: Vector3 = (d.box as BoxShape3D).size; bx.size = Vector3(maxf(sz.x - 0.12, 0.01), maxf(sz.y - 0.12, 0.01), maxf(sz.z - 0.12, 0.01))
	q.shape = bx
	q.transform = mi.global_transform * Transform3D(Basis(), mi.get_aabb().get_center())
	q.exclude = [(d.body as StaticBody3D).get_rid()]
	var n: int = main.get_world_3d().direct_space_state.intersect_shape(q, 8).size()
	piv.rotation.y = keep
	return n

# 試作281: the ray from the eye, looking down, met the top of her own body first (ch8.gd _cel_look, the same)
# 2026-12-23（ユーザー、試作349「扉の張り紙を選ぶと、扉が開くのをやめたい」）: E on the cellar door's notice read it and swung
# the door as well (both took the key). Looking at the notice, the door is not what she is looking at
func _on_note() -> bool:
	if main == null or main.S.get("env_node") == null: return false
	var st = main.story if "story" in main else null
	if st == null or not ("items" in st) or not (st.items is Dictionary) or not (st.items as Dictionary).has("note"): return false
	return "focus" in st and String(st.focus) == "note"   # (also while its line is up: the story has the key first)

func _me() -> Array:
	var pl = main.player if main else null
	return [(pl as CollisionObject3D).get_rid()] if pl is CollisionObject3D else []

func _looked() -> MeshInstance3D:
	var from := cam.global_position
	var to := from - cam.global_basis.z * REACH
	var q := PhysicsRayQueryParameters3D.create(from, to); q.exclude = _me()
	var hit := cam.get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or not hit.collider.has_meta("door"): return null
	# 試作127（ユーザー「扉を選択するとnullとだけ出る」、第3章の玄関）: a chapter that takes a door for itself (ch3: the front
	# door) drops it from the list, but its body still carried the meta: E on it read a missing entry
	var m = hit.collider.get_meta("door")
	# 試作285（ユーザー 282「この場面で扉は選択できないように」、23時の扉）: door.gd keeps the front door to itself (the lock only)
	if doors.has(m) and doors[m].key == "door_front" and String(main.get("play")) == "door": return null
	if doors.has(m) and doors[m].key == "door_cellar" and _on_note(): return null
	return m if doors.has(m) else null

# 試作277（ユーザー「扉一回選択したら、左下、消す」）：一度動かした扉には、もう案内を出さない
var used := {}
# 試作277（ユーザー「ここの扉、選択できるように。開かない。みたいなテキストを出す」）：書斎のふすま（開かない）
func _fusuma() -> bool:
	var from := cam.global_position
	var q := PhysicsRayQueryParameters3D.create(from, from - cam.global_basis.z * REACH); q.exclude = _me()
	var hit := cam.get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty(): return false
	var c: Node = hit.collider
	return String(c.name).to_lower().contains("fusuma") or (c.get_parent() != null and String(c.get_parent().name).to_lower().contains("fusuma"))

# 2026-12-01（ユーザー、試作303「扉を開いて出ていくように」「ここも扉がしまったまま人が出ていく」、21時の玄関・1時の廊下）:
# people walked through shut doors. A door on someone's way (main.walk_to: the segment they are on passes its doorway) opens
# before them, and one they opened shuts again once they are well past it
var npc_open := {}          # leaf -> its lock as it was: opened for someone on their way
func _doorway(mi: MeshInstance3D) -> Vector3:
	var d: Dictionary = doors[mi]; var piv: Node3D = d.pivot
	var c_l: Vector3 = mi.transform * mi.get_aabb().get_center()
	var par: Node3D = piv.get_parent() as Node3D
	var xf := Transform3D(Basis(Vector3.UP, float(d.rest)), piv.position)
	return (par.global_transform if par else Transform3D()) * (xf * c_l)

func _npc_doors():
	if main == null or not ("walkers" in main): return
	var near := {}
	for k in main.walkers.keys():
		var w: Dictionary = main.walkers[k]
		if not main.S.has(k + "_node") or (w.pts as Array).is_empty(): continue   # (main.turn_person: turning where they stand)
		var p: Vector3 = w.get("pos", (main._rig_of(k) as Node3D).global_position)
		var to: Vector3 = w.pts[mini(int(w.i), w.pts.size() - 1)]
		for mi in doors:
			# 試作333 の感想（22時、夏希が玄関から出る）: a door a scene swings by hand itself (story.gd _front_open_by) is left to it:
			# here it was forced open again under her hand and then shut at once behind her, a snap
			if main.has_meta("door_by_hand") and String(doors[mi].key) == String(main.get_meta("door_by_hand")): continue
			var m := _doorway(mi)
			if absf(m.y - 1.0 - p.y) > 1.4: continue
			var a := Vector2(p.x, p.z); var b := Vector2(to.x, to.z); var c := Vector2(m.x, m.z)
			var ab := b - a; var tt := clampf((c - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
			var dist := (a + ab * tt).distance_to(c)
			# (through it: the doorway lies along the way, not at its end: someone who stops at a door to open it by hand is left to)
			if dist < 0.5 and tt > 0.05 and tt < 0.95 and a.distance_to(c) < 1.8:
				near[mi] = true
				if not doors[mi].is_open:
					npc_open[mi] = String(doors[mi].locked)   # (the lock comes back when it shuts)
					open_force(String(doors[mi].key), 0.6); Sound.one(self, "door_open", -12.0, m)
	for mi in npc_open.keys():
		if not doors.has(mi): npc_open.erase(mi); continue   # (試作339: 第5章 takes the cellar door out of the list while it stood opened for Makoto)
		if near.has(mi) or not doors[mi].is_open: continue
		var m := _doorway(mi); var clear := true
		for k in main.CHARS:
			if main.S.has(k + "_node") and (main.S[k + "_node"] as Node3D).is_visible_in_tree() and Vector2(m.x, m.z).distance_to(Vector2((main._rig_of(k) as Node3D).global_position.x, (main._rig_of(k) as Node3D).global_position.z)) < 1.6: clear = false
		if clear:
			var s: Dictionary = doors[mi]; s.is_open = false; s.locked = String(npc_open[mi]); npc_open.erase(mi)
			create_tween().tween_property(s.pivot, "rotation:y", s.rest, SWING).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			get_tree().create_timer(SWING * 0.75).timeout.connect(func(): Sound.one(self, "door_close", -12.0, m))

func _process(dt):
	t += dt
	_npc_doors()
	cam = main.player.get_node_or_null("Head/Camera") if main.player else null
	if cam == null: return
	var d := _looked()
	if t < say_until: return
	# 試作282（ユーザー「扉は選択できるけど、開かないという具合に」、4時の地下の扉）: a door that will not open keeps its prompt
	var vc := get_viewport().get_camera_3d()
	if vc and vc.name == &"hands_eye": label.text = ""; return   # (both her hands are at a tape: handwork.gd)
	# 2026-12-27（採点 90点2回目「［E 扉］が用の無い所で残る」）: not while someone is speaking or she is choosing an answer, and never beside
	# another of the chapter's own notes (［地下の扉］)
	if not "--doornote" in OS.get_cmdline_user_args() and _said_over(): label.text = ""; return
	label.text = "［Ｅ　扉］" if d and (not used.has(d) or String(doors[d].locked) != "") else ("［Ｅ　ふすま］" if d == null and _fusuma() else "")

func _said_over() -> bool:
	var st = main.story if main and "story" in main else null
	if st == null or not is_instance_valid(st): return false
	if "note_lb" in st and is_instance_valid(st.note_lb) and st.note_lb.text != "": return true
	return "mode" in st and "TALK" in st and st.mode == st.TALK

func _unhandled_input(e):
	var press: bool = (e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_E)
	if not press: return
	if cam == null: return
	var d := _looked()
	# (the same press that sends her talk on, 第1章・20時, also swung a door she happened to face)
	var st0 = main.story if main and "story" in main else null
	if st0 != null and st0.get_script() == load("res://scripts/story.gd") and st0.mode == st0.TALK: return
	if d == null:
		if _fusuma():
			get_viewport().set_input_as_handled()
			Sound.one(self, "ch3_rattle", -16.0, cam.global_position - cam.global_basis.z * 0.8)
			label.text = "［開かない］"; say_until = t + 2.2
		return
	get_viewport().set_input_as_handled()
	used[d] = true
	toggle(d)

func toggle(d: MeshInstance3D):
	if not doors.has(d): return
	var s: Dictionary = doors[d]
	# 試作125: at 22:00 Taiga asks Mio to lock the front door (ch2_21.gd); E on it is her locking it
	if s.key == "door_front" and main.has_meta("front_lock") and (main.get_meta("front_lock") as Callable).is_valid():
		var cb: Callable = main.get_meta("front_lock"); main.remove_meta("front_lock"); cb.call(); return
	if s.key == "door_front" and main.has_meta("front_locked"): Sound.one(self, "ch3_rattle", -12.0, (d as Node3D).global_position); return   # locked at 22時 (ch2_21.gd)
	if s.locked != "":
		# 2026-11-17 夜（ユーザー「左下の開かない、トル」）: the back door says nothing; it only rattles in its frame (it is not locked: 3:30)
		# 2026-12-05（ユーザー、2階の案と一緒に）: once her tape is on its edges (0時半, g5) it is not that it will not open: she
		# will not tear the tape she put on herself. Before that it still only rattles
		if s.key == "door_back":
			var st = main.story if "story" in main else null
			var taped: bool = st != null and "seal_order" in st and (st.seal_order as Array).has("g5")
			if taped:
				Sound.one(self, "ch3_tape", -20.0, (d as Node3D).global_position)
				# her own words, at the top left (what she remembers: 2026-11-20 語りの決まり), not under the door
				if st.has_method("_say_tes"): st._say_tes("勝手口は、開けませんでした。自分で貼ったテープを、はがしたくなかったんです。")
				else: label.text = "自分で貼ったテープを、はがしたくなかった。"; say_until = t + 2.6
				return
			Sound.one(self, "ch3_rattle", -12.0, (d as Node3D).global_position); return
		Sound.one(self, "ch3_rattle", -14.0, (d as Node3D).global_position)
		label.text = s.locked; say_until = t + 2.2; return
	s.is_open = not s.is_open
	var to: float = s.open if s.is_open else s.rest
	# 試作127（新しい音）: a wooden door opening, and shutting with its latch
	if s.is_open: Sound.one(self, "door_open", -12.0, (d as Node3D).global_position)
	else: get_tree().create_timer(SWING * 0.75).timeout.connect(func(): Sound.one(self, "door_close", -10.0, (d as Node3D).global_position))
	create_tween().tween_property(s.pivot, "rotation:y", to, SWING).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if s.pivot == main.door_pivot: main.S["door_rot"] = to

# 試作92: someone else opens a door on their way (Taiga to the cellar): open it if it is shut, never say "locked"
func open_key(key: String):
	for d in doors:
		var s: Dictionary = doors[d]
		if s.key == key and not s.is_open and s.locked == "": toggle(d)

# 試作313 #14: someone shuts a door behind them (Taiga up from the cellar, before he goes out by the back door)
func close_key(key: String):
	for d in doors:
		var s: Dictionary = doors[d]
		if s.key == key and s.is_open: toggle(d)

# 2026-11-17（第4章は勝手口から）: the story opens a door whatever it says to the player (the back door is "locked" for her
# once the boards are up: at 3:30 someone comes in by it). secs: how long it takes to swing
func open_force(key: String, secs := SWING):
	for d in doors:
		var s: Dictionary = doors[d]
		if s.key != key or s.is_open: continue
		s.locked = ""; s.is_open = true
		if secs <= 0.05: s.pivot.rotation.y = s.open
		else: create_tween().tween_property(s.pivot, "rotation:y", s.open, secs).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
