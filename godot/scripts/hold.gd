## Things held (2026-12-23、ユーザー、試作349「大河の箱や夏希の養生テープの持ち方など、前からある形の不自然さ」、夕方).
## BOX: the box carried from under, a palm flat under each lower edge at its front corners, the fingers going in below it, the elbows
## bent at the ribs (before: both hands lay on its top edge, open, holding nothing). ROLL: the roll of tape gripped by its rim, as
## one carries it about: the band across the palm, the four fingers through the hole and round it, the thumb over it, the wrist
## straight (before: it hung on the back of an open hand). --oldhold: as they were
extends SkeletonModifier3D
var kind := "box"
var thing: Node3D
var half := Vector3(0.25, 0.10, 0.15)     # the box: half its width (across him), height, depth
var side_w := 1.0
var w := 1.0

const LIFT := 0.13     # the box at the belly, not at the hips: the arms were too straight to have their hands under it

var set_at := Vector3.INF     # its own place under the chest's bone, before the lift

# the thumb's root turned so it points along `d` (skeleton's frame), its last joint a little further
func _thumb(sk: Skeleton3D, side: String, d: Vector3, bend: float, ax: Vector3):
	var a := sk.find_bone("thumb_01_" + side); var b := sk.find_bone("thumb_02_" + side); var c := sk.find_bone("thumb_03_" + side)
	var g := sk.get_bone_global_pose(a)
	var now := (sk.get_bone_global_pose(c).origin - g.origin).normalized()
	sk.set_bone_global_pose(a, Transform3D(Basis(Quaternion(now, d.normalized())) * g.basis, g.origin))
	for q in [b, c]:
		var h := sk.get_bone_global_pose(q)
		sk.set_bone_global_pose(q, Transform3D(Basis(ax.normalized(), deg_to_rad(bend)) * h.basis, h.origin))

func _two(sk: Skeleton3D, side: String, t: Vector3, pole: Vector3):
	var ua := sk.find_bone("upperarm_" + side); var la := sk.find_bone("lowerarm_" + side); var ha := sk.find_bone("hand_" + side)
	var sp := sk.get_bone_global_pose(ua).origin; var ep := sk.get_bone_global_pose(la).origin; var hp := sk.get_bone_global_pose(ha).origin
	var l1 := sp.distance_to(ep); var l2 := ep.distance_to(hp)
	var n := t - sp; var d := clampf(n.length(), 0.05, l1 + l2 - 0.004); n = n.normalized()
	var a := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var pp := (pole - n * pole.dot(n)).normalized()
	var elbow := sp + n * a + pp * sqrt(maxf(l1 * l1 - a * a, 0.0))
	var g1 := sk.get_bone_global_pose(ua)
	sk.set_bone_global_pose(ua, Transform3D(Basis(Quaternion((ep - sp).normalized(), (elbow - sp).normalized())) * g1.basis, g1.origin))
	var g2 := sk.get_bone_global_pose(la)
	sk.set_bone_global_pose(la, Transform3D(Basis(Quaternion((sk.get_bone_global_pose(ha).origin - g2.origin).normalized(), (sp + n * d - g2.origin).normalized())) * g2.basis, g2.origin))

# the hand turned so its fingers go along `f` and its palm faces `p` (both in the skeleton's frame)
func _hand(sk: Skeleton3D, side: String, f: Vector3, p: Vector3):
	var hb := sk.find_bone("hand_" + side); var gh := sk.get_bone_global_pose(hb)
	var i1 := sk.get_bone_global_pose(sk.find_bone("index_01_" + side)).origin; var p1 := sk.get_bone_global_pose(sk.find_bone("pinky_01_" + side)).origin
	var m1 := sk.get_bone_global_pose(sk.find_bone("middle_01_" + side)).origin
	var fd := (m1 - gh.origin).normalized(); var ac := (i1 - p1); ac = (ac - fd * ac.dot(fd)).normalized()
	var pn := fd.cross(ac).normalized() * (1.0 if side == "l" else -1.0)     # out of the palm
	f = f.normalized(); p = (p - f * p.dot(f)).normalized()
	var from := Basis(fd, pn, fd.cross(pn)); var to := Basis(f, p, f.cross(p))
	var q := (to * from.inverse()).orthonormalized()
	sk.set_bone_global_pose(hb, Transform3D(q * gh.basis, gh.origin))

# each finger's joints bent toward the palm by these angles (deg)
var spread := 0.5
func _curl(sk: Skeleton3D, side: String, deg: Array, thumb: Array, p: Vector3, f: Vector3):
	# absolute: each joint's bone laid at this many degrees from the hand's line toward the palm, whatever the clip had it at
	var ax := f.cross(p).normalized()     # turning f toward p
	for fi in ["index", "middle", "ring", "pinky"]:
		var tot := 0.0
		for j in 2:
			var b := sk.find_bone("%s_0%d_%s" % [fi, j + 1, side]); var c := sk.find_bone("%s_0%d_%s" % [fi, j + 2, side])
			if b < 0 or c < 0: continue
			tot += float(deg[j])
			var g := sk.get_bone_global_pose(b)
			var now := (sk.get_bone_global_pose(c).origin - g.origin).normalized()
			var side_way := ax * now.dot(ax) * spread     # the fingers' own spread kept, by half
			var to := (f.rotated(ax, deg_to_rad(tot)) + side_way).normalized()
			sk.set_bone_global_pose(b, Transform3D(Basis(Quaternion(now, to)) * g.basis, g.origin))
		var t := sk.find_bone("%s_03_%s" % [fi, side])
		if t >= 0:
			var g := sk.get_bone_pose_rotation(t); var gg := sk.get_bone_global_pose(t)
			if g.get_angle() < deg_to_rad(float(deg[2])): sk.set_bone_global_pose(t, Transform3D(Basis(ax, deg_to_rad(float(deg[2])) - g.get_angle()) * gg.basis, gg.origin))
	for j in thumb.size():
		var b := sk.find_bone("thumb_0%d_%s" % [j + 1, side])
		if b < 0: continue
		var g := sk.get_bone_global_pose(b)
		sk.set_bone_global_pose(b, Transform3D(Basis((thumb[j][0] as Vector3).normalized(), deg_to_rad(float(thumb[j][1]))) * g.basis, g.origin))

func _process_modification():
	var sk := get_skeleton()
	if sk == null or not is_instance_valid(thing) or not thing.is_visible_in_tree(): return
	var inv := sk.global_transform.affine_inverse()
	if kind == "box": _box(sk, inv)
	else: _roll(sk, inv)

func _box(sk: Skeleton3D, inv: Transform3D):
	if set_at == Vector3.INF: set_at = thing.position
	thing.position = set_at + (thing.get_parent() as Node3D).global_basis.inverse() * (Vector3.UP * LIFT)
	var ch := sk.get_bone_global_pose(sk.find_bone("spine_03"))
	var bb := (thing as MeshInstance3D).get_aabb(); var xf := inv * thing.global_transform
	var c: Vector3 = xf * bb.get_center()
	var up := (inv.basis * Vector3.UP).normalized()
	var fwd := c - ch.origin; fwd = (fwd - up * fwd.dot(up)).normalized(); var lat := up.cross(fwd).normalized()     # his left
	# the box's half sizes along his own ways
	var ex := [xf.basis.x * bb.size.x * 0.5, xf.basis.y * bb.size.y * 0.5, xf.basis.z * bb.size.z * 0.5]
	var hx := 0.0; var hy := 0.0; var hz := 0.0
	for e in ex: hx += absf((e as Vector3).dot(lat)); hy += absf((e as Vector3).dot(up)); hz += absf((e as Vector3).dot(fwd))
	for s in ["l", "r"]:
		var sg := 1.0 if s == "l" else -1.0
		# the wrist just outside and below the side's lower edge, a little behind the middle; the fingers forward and in, under it
		var wr := c + lat * sg * (hx + 0.005) - up * (hy + 0.036) - fwd * hz * 0.45
		_two(sk, s, wr, lat * sg * 0.45 - up * 1.0 - fwd * 0.55)
		var f := (fwd * 0.55 - lat * sg * 0.83 + up * 0.10).normalized()
		_hand(sk, s, f, up)
		_curl(sk, s, [4.0, 6.0, 5.0], [[f, sg * 35.0]], up, f)

func _roll(sk: Skeleton3D, inv: Transform3D):
	var hb := sk.find_bone("hand_r"); var lb := sk.find_bone("lowerarm_r")
	var up := (inv.basis * Vector3.UP).normalized()
	var pel := sk.get_bone_global_pose(sk.find_bone("pelvis")).origin
	var gh := sk.get_bone_global_pose(hb)
	var f := (gh.origin - sk.get_bone_global_pose(lb).origin).normalized()
	f = (f * 0.8 - up * 0.35).normalized()
	var p := pel - gh.origin; p = (p - up * p.dot(up)); p = (p - f * p.dot(f)).normalized()     # the palm to her thigh
	_hand(sk, "r", f, p)
	var k := Vector3.ZERO
	for fi in ["index", "middle", "ring", "pinky"]: k += sk.get_bone_global_pose(sk.find_bone(fi + "_01_r")).origin * 0.25
	var ac := (sk.get_bone_global_pose(sk.find_bone("index_01_r")).origin - sk.get_bone_global_pose(sk.find_bone("pinky_01_r")).origin).normalized()
	# hung on the hooked fingers: they go through the hole, the band (5 cm wide, 1.8 cm through) lies on them against the palm's heel
	var bar := k - f * 0.018 + p * 0.047
	var mid := bar + f * 0.049
	_curl(sk, "r", [78.0, 14.0, 40.0], [], p, f)
	_thumb(sk, "r", p * 0.7 + f * 0.55 + ac * 0.3, 14.0, f.cross(p))
	var bb := (thing as MeshInstance3D).get_aabb()
	# the roll's own axis is its short side (Blender's z: Godot's y)
	var axl := 1 if bb.size.y < bb.size.x * 0.9 else (2 if bb.size.z < bb.size.x * 0.9 else 0)
	var bs := Basis()
	var a3 := ac; var b3 := f; var c3 := p     # the ring lies in (ac, f), its axis p
	b3 = (f - c3 * f.dot(c3)).normalized(); a3 = b3.cross(c3)
	if axl == 1: bs = Basis(a3, c3, a3.cross(c3))
	elif axl == 2: bs = Basis(a3, b3, c3)
	else: bs = Basis(c3, a3, c3.cross(a3))
	var sc := thing.global_basis.get_scale()
	var g := sk.global_transform * Transform3D(bs, mid)
	thing.global_transform = Transform3D((g.basis.orthonormalized() * Basis.from_scale(sc)), g.origin - (g.basis.orthonormalized() * Basis.from_scale(sc)) * bb.get_center())
