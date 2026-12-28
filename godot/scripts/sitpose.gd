## 2026-12-28（「人物の作りを背景の画に追いつかせる」。380 のレビュー「膝に手を置いて座っていて、飲んでいるように見えない」）:
## the two on the sofa at last summer's party, sat as the user's photos sit (docs/参考写真/芝居_2026-12-28/飲み会/):
##   lean (Kiryu, photo 1): back in the sofa, the arm on the sofa's end laid along it, a can in the other hand on his lap; he drinks
##     now and then (photo 3: the can to the mouth, the other hand stays)
##   fore (Taiga, photo 2): forward, forearms on his thighs, the can in both hands between the knees
## Over the sitting clip: bend.gd for the back, reach.gd for the arms (both put here), this node for the legs (knees apart; Kiryu's
## feet out in front). Off with off() (Taiga gets up to point). --sit0: as it was (check only)
extends SkeletonModifier3D
var spread := 0.0      # each thigh out to its own side (rad)
var reach_out := 0.0   # the lower legs out in front (rad)
var mode := ""
var bend: Node; var arm_l: Node; var arm_r: Node
var can: Node3D; var can_side := "r"; var outer := "l"
var drinking := 0.0    # 0..1 (the can at the mouth)
var laughing := 0.0    # 0..1: up out of the pose a little, the shoulders going (the clip's own sit_laugh bends over on top of the pose)
var _on := true
const CAN_IN := 0.034   # m: the can's centre out of the palm (radius 0.032)
var _rest := {}        # what the targets are, in the rig's own space, once measured

static func put_on(sk: Skeleton3D, how: String, other: Node3D, can_mat: Material, holder: Node) -> Node:
	if "--sit0" in OS.get_cmdline_user_args(): return null
	var b: Node = load("res://scripts/bend.gd").new(); b.name = "sit_bend"; sk.add_child(b)
	var me = load("res://scripts/sitpose.gd").new(); me.name = "sitpose"; me.mode = how; me.bend = b; sk.add_child(me)
	for s in ["l", "r"]:
		var r: Node = load("res://scripts/reach.gd").new(); r.name = "sit_arm_" + s; r.side = s; r.w = 0.0; sk.add_child(r)
		if s == "l": me.arm_l = r
		else: me.arm_r = r
	# the end of the sofa is on the side away from the other one
	var loc := sk.global_transform.affine_inverse() * other.global_position
	me.outer = "l" if loc.x < 0.0 else "r"   # (+x is his left)
	me.can_side = "r" if me.outer == "l" else "l"
	if how == "fore": me.can_side = "r"
	var cm := CylinderMesh.new(); cm.top_radius = 0.031; cm.bottom_radius = 0.033; cm.height = 0.122; cm.radial_segments = 20
	var mi := MeshInstance3D.new(); mi.mesh = cm; mi.material_override = can_mat; mi.name = "sit_can"; mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	# not a plain cylinder: the shoulder narrowing to the lid, the lid's silver rim, a pale band round the middle
	var metal := StandardMaterial3D.new(); metal.albedo_color = Color(0.72, 0.73, 0.75); metal.metallic = 0.8; metal.roughness = 0.35
	var band := StandardMaterial3D.new(); band.albedo_color = Color(0.86, 0.84, 0.78); band.roughness = 0.6
	for part in [[0.031, 0.027, 0.012, 0.067, can_mat], [0.026, 0.026, 0.004, 0.075, metal], [0.0315, 0.0335, 0.006, -0.064, metal], [0.0322, 0.0332, 0.03, 0.005, band]]:
		var pm := CylinderMesh.new(); pm.top_radius = part[1]; pm.bottom_radius = part[0]; pm.height = part[2]; pm.radial_segments = 20
		var pi := MeshInstance3D.new(); pi.mesh = pm; pi.material_override = part[4]; pi.position.y = part[3]; pi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		mi.add_child(pi)
	holder.add_child(mi)
	me.can = mi
	me._start.call_deferred()
	return me

func _start():
	# a few frames for the clip to sit him: then measure where his hips, knees and head are, and put the hands
	for i in 6: await get_tree().process_frame
	var sk := get_skeleton()
	if sk == null: return
	var g := func(n: String) -> Vector3: return sk.get_bone_global_pose(sk.find_bone(n)).origin   # skeleton space
	var pel: Vector3 = g.call("pelvis"); var kl: Vector3 = g.call("calf_l"); var kr: Vector3 = g.call("calf_r")
	var fw := ((kl + kr) * 0.5 - pel); fw.y = 0.0; fw = fw.normalized()
	var up := Vector3.UP; var lf := up.cross(fw).normalized()   # his left
	_rest = {"pel": pel, "kl": kl, "kr": kr, "fw": fw, "lf": lf}
	if mode == "lean":
		spread = 0.10; reach_out = 0.20; bend.pitch = -0.10
		var o: Node = arm_l if outer == "l" else arm_r; var c: Node = arm_r if outer == "l" else arm_l
		var so := 1.0 if outer == "l" else -1.0
		# photo 3: the other hand laid on the outer knee, palm down, loose
		var ko: Vector3 = kl if outer == "l" else kr
		o.target = sk.global_transform * (ko + lf * so * 0.03 + up * 0.07 - fw * 0.06); o.pole = sk.global_basis * (lf * so * 0.8 + up * -0.2 - fw * 0.4)
		o.palm_up = true; o.palm_dir = Vector3.DOWN; o.close = 0.3; o.palm_sign = -1.0
		# the can on his lap, a little to the inside, held upright
		c.target = sk.global_transform * (pel - lf * so * 0.04 + up * 0.27 + fw * 0.22)   # photo 1: at his belly, not down on his lap
		c.pole = sk.global_basis * (-lf * so * 0.5 + up * -0.6 - fw * 0.3)   # the elbow down, out and back
		c.palm_up = true; c.palm_dir = sk.global_basis * (lf * so); c.close = 0.7; c.thumb = 0.8; c.palm_sign = -1.0   # round a 6.6 cm can (0.95 made a fist beside it)
		_rest["can_at"] = c.target
	else:
		spread = 0.17; reach_out = 0.0; bend.pitch = 0.55
		var mid := (kl + kr) * 0.5
		for s in ["l", "r"]:
			var a: Node = arm_l if s == "l" else arm_r; var ss := 1.0 if s == "l" else -1.0
			# the forearms on the thighs, the hands round the can between the knees
			a.target = sk.global_transform * (mid + lf * ss * 0.045 + up * 0.05 + fw * 0.02); a.pole = sk.global_basis * (lf * ss * 0.7 + up * -0.5 - fw * 0.2)
			a.palm_up = true; a.palm_dir = sk.global_basis * (-lf * ss); a.close = 0.6; a.palm_sign = -1.0
		_rest["can_at"] = sk.global_transform * (mid + up * 0.05 + fw * 0.06)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(arm_l, "w", 1.0, 0.4); tw.tween_property(arm_r, "w", 1.0, 0.4)

func off(sec := 0.3):
	_on = false
	var tw := create_tween().set_parallel(true)
	tw.tween_property(arm_l, "w", 0.0, sec); tw.tween_property(arm_r, "w", 0.0, sec)
	tw.tween_property(self, "spread", 0.0, sec); tw.tween_property(self, "reach_out", 0.0, sec); tw.tween_property(bend, "pitch", 0.0, sec)
	if can: can.visible = false

func back_on():
	_on = true
	if can: can.visible = true
	_start()

# photo 3: the can to his mouth and down again (Kiryu)
func drink():
	if mode != "lean" or _rest.is_empty(): return
	var tw := create_tween()
	tw.tween_property(self, "drinking", 1.0, 0.9).set_trans(Tween.TRANS_SINE)
	tw.tween_interval(1.1)
	tw.tween_property(self, "drinking", 0.0, 0.9).set_trans(Tween.TRANS_SINE)

# a chuckle, in place of the clip's sit_laugh (which bends the body over on top of the pose: Taiga's face went into his knees)
func laugh(sec := 2.4):
	if _rest.is_empty() or not _on: return
	var tw := create_tween()
	tw.tween_property(self, "laughing", 1.0, 0.25)
	tw.tween_interval(sec)
	tw.tween_property(self, "laughing", 0.0, 0.5)

func _process(_dt):
	var sk := get_skeleton()
	if sk == null or _rest.is_empty(): return
	var lo := laughing * (-0.10 + 0.035 * sin(Time.get_ticks_msec() * 0.016))
	if mode == "fore" and _on: bend.pitch = 0.55 + lo
	var c: Node = arm_r if can_side == "r" else arm_l
	if mode == "lean":
		var hd := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("head")).origin
		var fw: Vector3 = sk.global_basis * (_rest.fw as Vector3)
		var mouth := hd + fw * 0.13 + Vector3.DOWN * 0.07
		c.target = (_rest.can_at as Vector3).lerp(mouth, drinking)
		if _on: bend.pitch = lerpf(-0.10, -0.18, drinking) + lo
	if can and can.visible:   # (where reach.gd put the hand: the bones as read here are the clip's own)
		if mode == "fore":
			if arm_l.hand_at == Vector3.INF or arm_r.hand_at == Vector3.INF: return
			var ad: Vector3 = (arm_l.arm_dir + arm_r.arm_dir).normalized()
			can.global_position = (arm_l.hand_at as Vector3).lerp(arm_r.hand_at, 0.5) + ad * 0.07 + Vector3.UP * 0.01
			can.global_basis = Basis()
		else:
			if c.palm_at == Vector3.INF: return
			var lfw: Vector3 = sk.global_basis * (_rest.lf as Vector3)
			# in the palm: its middle, a can's radius out of it, so the closed fingers go round the far side (beside the fist, it was not held)
			can.global_position = (c.palm_at as Vector3) + (c.palm_out as Vector3) * CAN_IN
			# upright, tipping as it goes up to the mouth
			can.global_basis = Basis(lfw.normalized(), (-1.0 if can_side == "l" else 1.0) * 1.35 * drinking)
	if "--sitdbg" in OS.get_cmdline_user_args() and Engine.get_process_frames() % 48 == 0:
		print("SITDBG %s outer=%s can=%s target_l=%s hand_l=%s target_r=%s hand_r=%s can=%s" % [mode, outer, can_side, arm_l.target, arm_l.hand_at, arm_r.target, arm_r.hand_at, can.global_position if can else Vector3.ZERO])

func _process_modification():
	var sk := get_skeleton()
	if sk == null or (absf(spread) < 0.001 and absf(reach_out) < 0.001) or _rest.is_empty(): return
	var fw: Vector3 = _rest.fw; var lf: Vector3 = _rest.lf
	for s in ["l", "r"]:
		var ss := 1.0 if s == "l" else -1.0
		var th := sk.find_bone("thigh_" + s); var ca := sk.find_bone("calf_" + s)
		if th < 0 or ca < 0: continue
		var p := sk.get_bone_global_pose(th)
		# out to his side: the sitting thigh points forward, so it turns about the upright through the hip
		sk.set_bone_global_pose(th, Transform3D(Basis(Vector3.UP, ss * spread) * p.basis, p.origin))
		if reach_out > 0.0:
			var q := sk.get_bone_global_pose(ca)
			sk.set_bone_global_pose(ca, Transform3D(Basis(lf, -reach_out) * q.basis, q.origin))
