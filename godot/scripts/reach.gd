## A hand that goes to a thing and stays on it (a door's knob as it swings, a candle held up): a two-bone arm over
## whatever the clip is doing, as a SkeletonModifier3D. 2026-11-17 夜（ユーザー「扉に手をかけて扉を開けるアニメーション」）.
## target: a Node3D (followed every frame) or a fixed Vector3 in world space. w: 0..1 (blend with the clip's own arm).
extends SkeletonModifier3D
var side := "r"                 # "r" | "l"
var target_node: Node3D = null
var target := Vector3.ZERO
var offset := Vector3.ZERO      # added to the target (world), e.g. the palm a little off the knob
var w := 0.0
var soft := 0.0                 # > 0: over how many metres it nears its full length (a straight arm held to a wall)
var hand_at := Vector3.INF      # where the wrist came to be, and which way the forearm points (the bones as read from outside are the clip's own)
var arm_dir := Vector3.UP
var palm_at := Vector3.INF      # the middle of the palm and the way out of it, as the hand was left (for a thing held in it: sitpose.gd's can)
var palm_out := Vector3.ZERO
var pole := Vector3(0.0, -1.0, -0.4)   # where the elbow hangs (world): down and a little back
var palm_up := false
var palm_sign := 1.0            # which way the palm's normal comes out of the knuckles' cross (checked on a still)
var palm_dir := Vector3.UP      # which way the palm faces with palm_up (world): UP, or a wall's side (backdoor.gd)
var close := 0.0                # 0..1: the fingers closed round the thing (a knob)
var thumb := 0.0                # 0..1: the thumb round it too (a can: left alone it stood up, a thumbs-up beside the can)
var open_hand := false          # with flat_dir: the fingers laid open, whatever the clip's hand holds
var curl := 0.0                 # with flat_dir: the fingers of the flat hand bent up round the thing's rim
var flat_dir := Vector3.ZERO    # with palm_up: the fingers point this way (world, level), the hand laid flat under a thing

func _process_modification():
	var sk := get_skeleton()
	if sk == null or w <= 0.001: return
	var ua := sk.find_bone("upperarm_" + side); var la := sk.find_bone("lowerarm_" + side); var ha := sk.find_bone("hand_" + side)
	if ua < 0 or la < 0 or ha < 0: return
	var to_w: Vector3 = target
	if is_instance_valid(target_node):
		to_w = ((target_node as MeshInstance3D).global_transform * (target_node as MeshInstance3D).get_aabb()).get_center() if target_node is MeshInstance3D else target_node.global_position
	to_w += offset
	var inv := sk.global_transform.affine_inverse()
	var t: Vector3 = inv * to_w
	var pl: Vector3 = (inv.basis * pole).normalized()
	var sp := sk.get_bone_global_pose(ua).origin
	var ep := sk.get_bone_global_pose(la).origin
	var hp := sk.get_bone_global_pose(ha).origin
	var l1 := sp.distance_to(ep); var l2 := ep.distance_to(hp)
	var n := t - sp; var d := clampf(n.length(), 0.05, l1 + l2 - 0.005)
	if soft > 0.0:   # near its full length an arm's elbow goes in and out by centimetres for a breath's millimetres: it nears it slowly instead
		var d0 := l1 + l2 - 0.004 - soft
		if n.length() > d0: d = d0 + soft * (1.0 - exp(-(n.length() - d0) / soft))
	n = n.normalized()
	var a := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var pp := (pl - n * pl.dot(n))
	if pp.length() < 0.01: pp = Vector3(0, -1, 0) - n * n.y
	pp = pp.normalized()
	var elbow := sp + n * a + pp * sqrt(maxf(l1 * l1 - a * a, 0.0))
	var g1 := sk.get_bone_global_pose(ua)
	var q1 := Quaternion((ep - sp).normalized(), (elbow - sp).normalized())
	sk.set_bone_global_pose(ua, Transform3D(Basis(Quaternion().slerp(q1, w)) * g1.basis, g1.origin))
	var g2 := sk.get_bone_global_pose(la)
	var hp2 := sk.get_bone_global_pose(ha).origin
	var q2 := Quaternion((hp2 - g2.origin).normalized(), (sp + n * d - g2.origin).normalized())
	sk.set_bone_global_pose(la, Transform3D(Basis(Quaternion().slerp(q2, w)) * g2.basis, g2.origin))
	var gn := sk.get_bone_global_pose(ha); hand_at = sk.global_transform * gn.origin; arm_dir = (sk.global_basis * (gn.origin - sk.get_bone_global_pose(la).origin)).normalized()
	# 2026-11-28（ユーザー試作298 #26「真琴の右手は下からお皿を支えて」）: palm_up turns the hand about the forearm so the palm faces
	# up (the palm's normal from the knuckles: index and pinky roots across, the middle finger's root along)
	if palm_up:
		var i1 := sk.find_bone("index_01_" + side); var p1 := sk.find_bone("pinky_01_" + side); var m1 := sk.find_bone("middle_01_" + side)
		if i1 < 0 or p1 < 0 or m1 < 0: return
		var gh := sk.get_bone_global_pose(ha)
		var across := sk.get_bone_global_pose(i1).origin - sk.get_bone_global_pose(p1).origin
		var along := sk.get_bone_global_pose(m1).origin - gh.origin
		var nrm := along.cross(across).normalized() * (1.0 if side == "r" else -1.0) * palm_sign
		var axis := along.normalized()
		var up_l: Vector3 = (inv.basis * palm_dir).normalized()
		# 試作304（#22「ロウソクの皿を掌で支える」）: the twist alone left a hand that hung from the wrist palm down; with flat_dir
		# the whole hand turns, its fingers level along flat_dir and the palm up, so the saucer sits on it
		if flat_dir != Vector3.ZERO:
			var fd: Vector3 = (inv.basis * flat_dir); fd = (fd - up_l * fd.dot(up_l)).normalized()
			var n0 := (nrm - axis * nrm.dot(axis)).normalized()
			var cur := Basis(axis, n0, axis.cross(n0)).orthonormalized()
			var des := Basis(fd, up_l, fd.cross(up_l)).orthonormalized()
			var rq := Quaternion().slerp(Quaternion(des * cur.inverse()), w)
			sk.set_bone_global_pose(ha, Transform3D(Basis(rq) * gh.basis, gh.origin))
			_roll_forearm(sk, la, ha)
			if open_hand:   # (the clip's hand may be round something: its fingers go back to lying open)
				for f in ["thumb", "index", "middle", "ring", "pinky"]:
					for j in 3:
						var fb := sk.find_bone("%s_0%d_%s" % [f, j + 1, side])
						if fb >= 0: sk.set_bone_pose_rotation(fb, sk.get_bone_pose_rotation(fb).slerp(sk.get_bone_rest(fb).basis.get_rotation_quaternion(), w))
			if curl > 0.0: _fingers(sk, ha, curl)
			return
		var a0 := nrm - axis * nrm.dot(axis); var a1 := up_l - axis * up_l.dot(axis)
		if a0.length() < 0.01 or a1.length() < 0.01: return
		var ang := a0.normalized().signed_angle_to(a1.normalized(), axis) * w
		sk.set_bone_global_pose(ha, Transform3D(Basis(axis, ang) * gh.basis, gh.origin))
		_roll_forearm(sk, la, ha)
	if close > 0.0: _fingers(sk, ha, close)

func _fingers(sk: Skeleton3D, ha: int, amt: float):
	var i2 := sk.find_bone("index_01_" + side); var p2 := sk.find_bone("pinky_01_" + side); var m2 := sk.find_bone("middle_01_" + side)
	if i2 < 0 or p2 < 0 or m2 < 0: return
	var ac := (sk.get_bone_global_pose(i2).origin - sk.get_bone_global_pose(p2).origin).normalized()
	var al := (sk.get_bone_global_pose(m2).origin - sk.get_bone_global_pose(ha).origin).normalized()
	var pn := al.cross(ac).normalized() * (1.0 if side == "r" else -1.0) * palm_sign   # out of the palm
	var sg := signf((Basis(ac, 0.3) * al).dot(pn))
	palm_at = sk.global_transform * ((sk.get_bone_global_pose(m2).origin + sk.get_bone_global_pose(ha).origin) * 0.5); palm_out = (sk.global_basis * pn).normalized()
	for f in ["index", "middle", "ring", "pinky"]:
		for j in 3:
			var b := sk.find_bone("%s_0%d_%s" % [f, j + 1, side])
			if b < 0: continue
			var g3 := sk.get_bone_global_pose(b)
			sk.set_bone_global_pose(b, Transform3D(Basis(ac, sg * [0.55, 0.8, 0.45][j] * amt * w) * g3.basis, g3.origin))
	if thumb > 0.0:
		var t1 := sk.find_bone("thumb_01_" + side); var t3 := sk.find_bone("thumb_03_" + side)
		if t1 >= 0 and t3 >= 0:
			var g1 := sk.get_bone_global_pose(t1)
			var td := (sk.get_bone_global_pose(t3).origin - g1.origin).normalized()
			var want := (-pn + al * 0.6 - ac * 0.35).normalized()   # out over the palm and on, round the far side of what it holds
			var ax := td.cross(want)
			if ax.length() > 0.001:
				var q := Basis(ax.normalized(), td.angle_to(want) * thumb * w)
				# the whole thumb turns at its root; the children follow by setting each one's pose about the root
				for tb in ["thumb_01_", "thumb_02_", "thumb_03_"]:
					var b2 := sk.find_bone(tb + side)
					if b2 < 0: continue
					var gb := sk.get_bone_global_pose(b2)
					sk.set_bone_global_pose(b2, Transform3D(q * gb.basis, g1.origin + q * (gb.origin - g1.origin)))

# 2026-12-26（ユーザー「大河の腕の人体構造的な不自然さ」）: the turn of the palm is made by the whole forearm, not at the wrist.
# The hand alone was turned here, so the skin wrung into a thin tube in the last centimetres. lowerarm_twist (its weight grows
# from the elbow to the wrist, blender add_forearm_twist) now takes the hand's roll about the forearm.
func _roll_forearm(sk: Skeleton3D, la: int, ha: int):
	var tw := sk.find_bone("lowerarm_twist_" + side)
	if tw < 0 or "--rollwrist" in OS.get_cmdline_user_args(): return   # (check only: as it was)
	var ax := sk.get_bone_rest(ha).origin.normalized()   # the forearm's length, in its own space
	var ro := _roll_of(sk, ha, ax)
	# 2026-12-27（採点 90点2回目「ろうそくを持つ真琴の手首がねじれて見える」）: past a quarter turn one bone cannot carry it: half way
	# down, the sleeve wrung to nothing. An arm turns from the shoulder: the upper arm takes a third, the elbow another
	# 2026-12-29（ユーザー、版381「大河、肘がピクピク動く」）: the share came all at once past 1.2, and his arm breathed back and forth over that
	# line: the elbow jumped each time. It comes in gradually
	var rk := smoothstep(0.85, 1.65, absf(ro))
	if rk > 0.0 and not "--roll1" in OS.get_cmdline_user_args():
		var ua := sk.find_bone("upperarm_" + side)
		var gh := sk.get_bone_global_pose(ha); var gl := sk.get_bone_global_pose(la); var gu := sk.get_bone_global_pose(ua)
		var al := (gh.origin - gl.origin).normalized(); var au := (gl.origin - gu.origin).normalized()
		sk.set_bone_global_pose(ua, Transform3D(Basis(au, ro * 0.33 * rk) * gu.basis, gu.origin))
		sk.set_bone_global_pose(la, Transform3D(Basis(al, ro * 0.66 * rk) * gl.basis, gl.origin))
		sk.set_bone_global_pose(ha, gh)
	if "--rolldbg" in OS.get_cmdline_user_args(): print("ROLL %s %.0f -> %.0f" % [side, rad_to_deg(ro), rad_to_deg(_roll_of(sk, ha, ax))])
	var roll := _roll_of(sk, ha, ax)
	var r0 := sk.get_bone_rest(tw).basis.get_rotation_quaternion()
	sk.set_bone_pose_rotation(tw, sk.get_bone_pose_rotation(tw).slerp(Quaternion(ax, roll) * r0, w))

func _roll_of(sk: Skeleton3D, ha: int, ax: Vector3) -> float:
	var q := (sk.get_bone_pose_rotation(ha) * sk.get_bone_rest(ha).basis.get_rotation_quaternion().inverse()).normalized()
	var v := Vector3(q.x, q.y, q.z)
	return wrapf(2.0 * atan2(v.dot(ax), q.w), -PI, PI)
