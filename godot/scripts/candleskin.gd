## 2026-12-31（ユーザー、応募の場面写真 6C を見て「これ真琴の顔が白いままだね」）: by her candle Makoto's face is orange in the picture that is printed,
## and came out as bare paper with blue dots. The print chooses the ink of a place from a copy of the frame blurred over 30 px
## (riso2.gdshader coverage_night cw), and at two metres that is more hair, sweater and wall than face. Here the print is told where
## her face is, and there it chooses from the skin itself. --face0: without (check only)
extends Node
var main: Node3D
var who := "makoto"
var sk: Skeleton3D
var had := false
var seen := 0.0
var cam0: Camera3D
const HALF := 0.16   # from the hair on her brow to the collar
# warm: in a room with one flame her skin takes the warm ink. Where a phone or a car's lamps are on her too (4時, 第8章) half a face
# went orange: there it is only held under bare paper
var warm := true
static func put(m: Node3D, w := "makoto", wm := true):
	if "--face0" in OS.get_cmdline_user_args() or m.get("riso") == null or m.has_node("candleskin"): return
	var n = load("res://scripts/candleskin.gd").new(); n.name = "candleskin"; n.main = m; n.who = w; n.warm = wm; m.riso.set_shader_parameter("face_warm", 1.0 if wm else 0.0); m.add_child(n)

func _enter_tree(): RenderingServer.frame_pre_draw.connect(_lay)
func _exit_tree(): RenderingServer.frame_pre_draw.disconnect(_lay)

func _lay():   # just before the frame is drawn: where the camera and her bones are in this very frame
	var out := Vector4.ZERO
	var cam := get_viewport().get_camera_3d()
	if not is_instance_valid(sk):
		var nd = main.S.get(who + "_node")
		var l: Array = (nd as Node).find_children("*", "Skeleton3D", true, false) if is_instance_valid(nd) else []
		sk = l[0] if not l.is_empty() else null
	if cam and sk and sk.is_visible_in_tree():
		var bi := sk.find_bone("head"); var ps := sk.global_transform * sk.get_bone_global_pose(bi)
		var turn := ps.basis.orthonormalized() * sk.get_bone_global_rest(bi).basis.orthonormalized().inverse()   # how her head is held (z: the way she faces)
		var at := ps.origin + turn * Vector3(0.0, -0.018, -0.045)
		if not cam.is_position_behind(at):
			var vp := get_viewport().get_visible_rect().size; var c := cam.unproject_position(at)
			out = Vector4(c.x / vp.x, c.y / vp.y, cam.unproject_position(at + cam.global_basis.y * HALF).distance_to(c) / vp.y, 1.0)
			# behind a wall her face would warm the wall before it: not from there
			var q := PhysicsRayQueryParameters3D.create(cam.global_position, at); q.hit_from_inside = false
			if main.get("player") is CollisionObject3D: q.exclude = [(main.get("player") as CollisionObject3D).get_rid()]
			var h := cam.get_world_3d().direct_space_state.intersect_ray(q)
			var clear: bool = h.is_empty() or (h.position as Vector3).distance_to(at) < 0.35
			if "--facedbg" in OS.get_cmdline_user_args(): print("FACE %s %s" % [clear, "" if h.is_empty() else str(h.collider.get_path())])
			if cam != cam0: cam0 = cam; seen = 1.0 if clear else 0.0   # (a cut)
			seen = move_toward(seen, 1.0 if clear else 0.0, 0.12); out.w = seen
	if out.w > 0.0 or had: main.riso.set_shader_parameter("face_at", out)
	had = out.w > 0.0
