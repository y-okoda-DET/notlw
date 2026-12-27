## 2026-12-26（ユーザー「首元がズレてるね」、23時の大河）: the head bone of these five stands at the face's side of the skull, 4 to 8 cm in
## front of the neck. A head turned about it carried its own nape and jaw off sideways (2 cm at 16°), and the neck stood beside
## the head like a post, with a step in the skin under the jaw. Whatever has turned the head this frame (a clip, headrest,
## backdoor, a look), this comes last and puts it where it would be had it turned about the middle of the neck.
## Put on everyone by main.gd _load_scene. --skull0: as it was (check only)
extends SkeletonModifier3D
const BACK := {"natsuki": 0.075, "taiga": 0.085, "kiryu": 0.065, "makoto": 0.11, "mio": 0.075}   # m, the neck's middle behind the head bone (measured on the meshes)
const DOWN := 0.03
const TO_NECK := 0.85
var v := Vector3.ZERO     # from the pivot to the head bone, in the neck bone's space at rest
var hb := -1
var nb := -1
var q0 := Quaternion()

static func put_on(who: String, inst: Node):
	if not BACK.has(who) or "--skull0" in OS.get_cmdline_user_args(): return
	for sk: Skeleton3D in inst.find_children("*", "Skeleton3D", true, false):
		var h := sk.find_bone("head"); var n := sk.find_bone("neck_01")
		if h < 0 or n < 0 or sk.has_node("skull"): continue
		var m = load("res://scripts/skull.gd").new(); m.name = "skull"
		var gn := sk.get_bone_global_rest(n); var fw := sk.get_bone_global_rest(h).origin - gn.origin; fw.y = 0.0
		m.v = gn.basis.orthonormalized().inverse() * (fw.normalized() * float(BACK[who]) + Vector3.UP * DOWN)
		m.hb = h; m.nb = n; m.q0 = sk.get_bone_rest(h).basis.get_rotation_quaternion()
		sk.add_child(m)
		# always the last of the modifiers, whoever is added after it
		sk.child_entered_tree.connect(func(c: Node):
			if c != m and c is SkeletonModifier3D: sk.move_child.call_deferred(m, -1))

func _process_modification():
	var sk := get_skeleton()
	if sk == null or hb < 0: return
	var q := sk.get_bone_pose_rotation(hb); var r := (q * q0.inverse()).normalized()
	# most of the turn goes to the neck, the head's own direction kept: the rim where the body's neck meets the jaw moves with
	# the neck, and a head turned on its own left it standing off as a step
	var s := Quaternion().slerp(r, TO_NECK)
	sk.set_bone_pose_rotation(nb, sk.get_bone_pose_rotation(nb) * s)
	sk.set_bone_pose_rotation(hb, s.inverse() * q)
	r = (s.inverse() * r).normalized()
	sk.set_bone_pose_position(hb, sk.get_bone_pose_position(hb) + r * v - v)
