## 2027-01-02（ユーザー「1,3,9,12,17,21,30をなおして」、人物の体の一覧）: hands that hold or push a thing, and arms that bend the way a
## person's do. Runs after everything that has moved the arm (the clip, reach.gd, armout.gd).
## kind: "cam" (Kiryu's camera in both hands: the right round its side, the left under the lens), "board" (Taiga's end of a board),
## "door" (Taiga pushing: the palms at shoulder height, the elbows bent), "arms" (only 2. below).
## 1. the wrists and the palms are put where that hold has them (hold.gd's own two-bone arm and hand).
## 2. the upper arm is turned about itself so that its elbow folds the way the forearm lies, and the hand's turn is made down the
##    forearm (lowerarm_twist), not by the forearm turning as one stick.
extends "res://scripts/hold.gd"
var amount := 1.0
var sides := ["l", "r"]
var hand := 1.0                     # the hands' size
var cam: Node3D                     # "cam": its middle; fw: the way the lens looks
var fw := Vector3.BACK
var board := {}                     # "board": tf, len, w, sp, out (boarding.gd)
var wood := 1e9                     # "door": the wood's face (world z)
var top_r := true                   # the right hand on the upper edge
var poles := {}                     # "arms": side -> where its elbow hangs (out from the body, up, forward), the hand staying as it is
var spin := {"l": 1.0, "r": 1.0}    # how much of 2. each arm takes

func _spec(sk: Skeleton3D, s: String) -> Dictionary:
	var sg := 1.0 if s == "l" else -1.0; var X := sk.global_transform; var up := Vector3.UP
	var front := X.basis.z; front.y = 0.0; front = front.normalized(); var lat := up.cross(front)     # his left
	match kind:
		"cam":
			if not is_instance_valid(cam): return {}
			var c := cam.global_position; var lt := up.cross(fw)
			if s == "r": return {"wr": c - lt * 0.088 - fw * 0.095 - up * 0.055, "f": fw * 0.72 + up * 0.62 + lt * 0.12, "p": lt - up * 0.15, "pole": -up - lt * 0.45 - fw * 0.25, "curl": [26.0, 34.0, 22.0], "th": fw * 0.35 + up * 0.55 + lt * 0.75}
			return {"wr": c + lt * 0.066 - up * 0.092 - fw * 0.020, "f": fw * 0.80 - lt * 0.50 + up * 0.06, "p": up - lt * 0.45, "pole": -up + lt * 0.40 - fw * 0.2, "curl": [14.0, 24.0, 16.0], "th": fw * 0.80 + lt * 0.75 + up * 0.12}
		"board":
			if board.is_empty(): return {}
			var tf: Transform3D = board.tf; var o: Vector3 = board.out; var u: Vector3 = tf.basis.x.normalized() * float(board.sp); var v := tf.basis.y.normalized(); var bw: float = board.w
			var end: Vector3 = tf.origin + u * (float(board.len) * 0.5 - 0.09)
			# he stands at its end: both forearms come along it, one palm over the upper edge, the other under the lower one, the fingers round on the far face
			var al := -u * 0.82 - o * 0.50
			# (2027-01-02, ユーザー「ここが変」: laid on the edge from above, its forearm level, the wrist broke at a right angle.) The elbow hangs at his side, the forearm rises along the near face, and the fingers go up and over the edge: the wrist runs straight on
			if (s == "r") == top_r: return {"wr": end - u * 0.05 + v * (bw * 0.5 - 0.055) + o * 0.032, "f": v * 0.90 - u * 0.42, "p": -o, "pole": -up + lat * sg * 0.40 - front * 0.45, "curl": [22.0, 78.0, 42.0], "th": -u * 0.85 + v * 0.35 + o * 0.12}
			return {"wr": end + u * 0.05 - v * (bw * 0.5 + 0.026) + o * 0.040, "f": al, "p": v, "pole": lat * sg - up * 0.55 + front * 0.35, "curl": [30.0, 44.0, 26.0], "th": -u * 0.5 + o * 0.45 + v * 0.75}
		"door":
			var h := X * sk.get_bone_global_pose(sk.find_bone("hand_" + s)).origin; var c := X * sk.get_bone_global_pose(sk.find_bone("upperarm_" + s)).origin
			var wr := Vector3(h.x, h.y, h.z) + front * 0.035; wr.y = c.y + 0.085 + (0.015 if s == "r" else 0.0)
			if wood < 1e8: wr.z = wood + 0.054
			wr += lat * ((c + lat * sg * 0.10 - wr).dot(lat))
			return {"wr": wr, "f": up + lat * sg * 0.14 - front * 0.10, "p": front + up * 0.10, "pole": -up + lat * sg * 0.55, "curl": [3.0, 5.0, 4.0], "th": up * 0.75 - lat * sg * 0.65}
	return {}

func _process_modification():
	var sk := get_skeleton()
	if sk == null or amount <= 0.001 or not sk.is_visible_in_tree(): return
	var was := {}
	if amount < 0.999:
		for b in sk.get_bone_count(): was[b] = [sk.get_bone_pose_position(b), sk.get_bone_pose_rotation(b)]
	var inv := sk.global_transform.affine_inverse()
	for s in sides:
		var e := _spec(sk, s)
		if not e.is_empty():
			var ch := sk.find_bone("spine_03")
			_two(sk, s, inv * (e.wr as Vector3), (inv.basis * (e.pole as Vector3)).normalized())
			var f := (inv.basis * (e.f as Vector3)).normalized(); var p := (inv.basis * (e.p as Vector3)).normalized(); p = (p - f * p.dot(f)).normalized()
			_hand(sk, s, f, p); _curl(sk, s, e.curl, [], p, f)
			if e.has("th"): _thumb(sk, s, (inv.basis * (e.th as Vector3)).normalized(), 12.0, f.cross(p))
		elif poles.has(s):
			var hi := sk.find_bone("hand_" + s); var g := sk.get_bone_global_pose(hi); var b := sk.global_basis.orthonormalized(); var q: Vector3 = poles[s]
			_two(sk, s, g.origin, (inv.basis * (b.x * q.x * (1.0 if s == "l" else -1.0) + Vector3.UP * q.y + b.z * q.z)).normalized())
			sk.set_bone_global_pose(hi, Transform3D(g.basis, sk.get_bone_global_pose(hi).origin))
		unroll(sk, s, float(spin[s]))
		if hand != 1.0: sk.set_bone_pose_scale(sk.find_bone("hand_" + s), Vector3.ONE * lerpf(1.0, hand, amount))
	for b in was: sk.set_bone_pose_position(b, (was[b][0] as Vector3).lerp(sk.get_bone_pose_position(b), amount)); sk.set_bone_pose_rotation(b, (was[b][1] as Quaternion).slerp(sk.get_bone_pose_rotation(b), amount))

static func _tw(q: Quaternion, ax: Vector3) -> float: return wrapf(2.0 * atan2(Vector3(q.x, q.y, q.z).dot(ax), q.w), -PI, PI)
static func _from_rest(sk: Skeleton3D, b: int) -> Quaternion: return (sk.get_bone_global_pose(b).basis.orthonormalized() * sk.get_bone_global_rest(b).basis.orthonormalized().inverse()).get_rotation_quaternion()

static func unroll(sk: Skeleton3D, s: String, k := 1.0):
	var ua := sk.find_bone("upperarm_" + s); var la := sk.find_bone("lowerarm_" + s); var ha := sk.find_bone("hand_" + s); var tb := sk.find_bone("lowerarm_twist_" + s)
	if ua < 0 or la < 0 or ha < 0 or k <= 0.0: return
	var A := sk.get_bone_global_pose(ua); var B := sk.get_bone_global_pose(la); var C := sk.get_bone_global_pose(ha)
	var u := (B.origin - A.origin).normalized(); var f := (C.origin - B.origin).normalized(); var fl := f - u * f.dot(u)
	var rf := (sk.get_bone_global_rest(ha).origin - sk.get_bone_global_rest(la).origin).normalized()
	var fr := _from_rest(sk, ua) * Vector3.BACK; fr -= u * fr.dot(u)
	if fl.length() > 0.10 and fr.length() > 0.05:
		A.basis = Basis(u, k * fr.normalized().signed_angle_to(fl.normalized(), u) * smoothstep(0.10, 0.40, fl.length())) * A.basis
		sk.set_bone_global_pose(ua, A)
	sk.set_bone_global_pose(la, B)
	# the forearm: as the elbow folds it, and a fifth of the hand's turn
	var t3 := _tw(_from_rest(sk, ua).inverse() * _from_rest(sk, la), rf); var t4 := _tw(_from_rest(sk, la).inverse() * _from_rest(sk, ha), rf)
	B.basis = Basis(f, k * (-t3 + 0.2 * wrapf(t3 + t4, -PI, PI))) * B.basis
	sk.set_bone_global_pose(la, B); sk.set_bone_global_pose(ha, C)
	if tb >= 0:
		sk.set_bone_pose_rotation(tb, sk.get_bone_rest(tb).basis.get_rotation_quaternion())
		var g := sk.get_bone_global_pose(tb)
		sk.set_bone_global_pose(tb, Transform3D(Basis(f, 0.85 * _tw(_from_rest(sk, la).inverse() * _from_rest(sk, ha), rf)) * g.basis, g.origin))

## Makoto asleep on her left side (ch3.gd _mk_sleeper3, #21): the head on the pillow in line with her back, a little bowed, the lower hand
## in under the pillow, the upper arm let down before her and its hand out on the pillow at `tw` (world), the phone's place. `pil` the pillow's top (y)
func sleep(sk: Skeleton3D, rig: Node3D, tw: Vector3, pil: float, mat: float):
	sk.force_update_all_bone_transforms()
	# her hip let down on the mattress, turning about the shoulder she lies on (it stood 10 cm off it)
	var W := func(n: String) -> Vector3: return sk.global_transform * sk.get_bone_global_pose(sk.find_bone(n)).origin
	var so: Vector3 = W.call("upperarm_l"); var ho: Vector3 = W.call("thigh_l")
	var dn := clampf(asin(clampf((ho.y - mat - 0.10) / maxf(absf(ho.x - so.x), 0.2), -0.3, 0.5)), -0.3, 0.5); var tb := Basis(Vector3.BACK, dn)
	rig.global_transform = Transform3D(tb, so - tb * so) * rig.global_transform; sk.force_update_all_bone_transforms()
	var inv := sk.global_transform.affine_inverse(); var iq := inv.basis.orthonormalized().get_rotation_quaternion()
	var nb := sk.find_bone("neck_01"); var hb := sk.find_bone("head"); var cb := sk.find_bone("spine_03")
	var hz := 0.58
	for ar in OS.get_cmdline_user_args(): if ar.begins_with("--slz="): hz = float(ar.substr(6))
	var up := Vector3(sqrt(maxf(0.97 - hz * hz, 0.01)), 0.03, hz).normalized(); var fr := Vector3(-0.16 - hz * 0.9, -0.10, 1.0); fr = (fr - up * fr.dot(up)).normalized()
	var ht := iq * Basis(up.cross(fr), up, fr).get_rotation_quaternion(); var cq := _from_rest(sk, cb)
	for it in 6:   # the neck halfway between chest and head, tipped till the head lies on the pillow
		var nq := cq.slerp(ht, 0.55)
		_set_from_rest(sk, nb, nq); _set_from_rest(sk, hb, ht)
		var hw: Vector3 = sk.global_transform * sk.get_bone_global_pose(hb).origin; var e := pil + 0.088 - hw.y
		if absf(e) < 0.004: break
		var ax := (inv.basis * Vector3.BACK).normalized(); var a := clampf(e / 0.11, -0.35, 0.35)
		cq = Quaternion(ax, a) * cq; ht = Quaternion(ax, a * 0.15) * ht
	var sl: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("upperarm_l")).origin
	_two(sk, "l", inv * (sl + Vector3(0.20, -0.02, 0.17)), (inv.basis * Vector3(-0.75, 0.0, 0.65)).normalized())
	_hand(sk, "l", (inv.basis * Vector3(0.97, -0.05, -0.22)).normalized(), (inv.basis * Vector3(0.0, 1.0, -0.15)).normalized())
	_two(sk, "r", inv * tw, (inv.basis * Vector3(-0.30, -0.90, 0.35)).normalized())
	var f := (inv.basis * Vector3(0.93, 0.0, -0.36)).normalized(); var p := (inv.basis * Vector3.DOWN).normalized()
	_hand(sk, "r", f, p); _curl(sk, "r", [6.0, 9.0, 6.0], [], p, f)
	for s in ["l", "r"]: unroll(sk, s, 1.0)
	sk.force_update_all_bone_transforms()
static func _set_from_rest(sk: Skeleton3D, b: int, q: Quaternion):
	var g := sk.get_bone_global_pose(b); var sc := g.basis.get_scale()
	sk.set_bone_global_pose(b, Transform3D(Basis(q * sk.get_bone_global_rest(b).basis.orthonormalized().get_rotation_quaternion()) * Basis.from_scale(sc), g.origin))
