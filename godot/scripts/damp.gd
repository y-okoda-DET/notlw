## 試作313 #17・#21（ユーザー「真琴のモーション量1/5に」「まだ頭が動きに応じて歪んでいるように見える」）: over whatever clip she
## plays, each bone keeps to a slow average of its own turning, and only a fifth of the clip's movement about that average is
## let through. Her pose is the clip's (a kneel stays a kneel), the sway and the nodding are a fifth. While she walks, the clip
## goes through as it is (main.walkers), and the average follows it. A SkeletonModifier3D, as calm.gd.
extends SkeletonModifier3D
var amount := 0.2        # what of the movement about the average goes through
var tau := 1.6           # seconds: how slowly the average follows (a new pose is reached in about three of these)
var who := "makoto"
var avg := {}            # bone index -> Quaternion
var last_ms := 0
var main: Node = null
var ap: AnimationPlayer = null

func _process_modification():
	var sk := get_skeleton()
	if sk == null: return
	var now := Time.get_ticks_msec()
	var dt := clampf(float(now - last_ms) / 1000.0, 0.0, 0.25) if last_ms > 0 else 0.0
	last_ms = now
	var walking: bool = main != null and ("walkers" in main) and (main.walkers as Dictionary).has(who)
	# 2026-12-23: getting down on her knee and up again goes through as it is too. Only turnings are averaged, the hips' place is
	# not: they sank at once and the legs folded over the next ten seconds, her shins through the floor meanwhile
	if ap == null and main != null and main.S.has(who + "_node"): ap = main.S[who + "_node"].find_children("*", "AnimationPlayer", true, false)[0]
	if ap and String(ap.assigned_animation).get_file() in ["kneel", "kneel_up", "crouch"]: walking = true
	var a := 1.0 - exp(-dt / tau) if dt > 0.0 else 1.0
	for i in sk.get_bone_count():
		var cur: Quaternion = sk.get_bone_pose_rotation(i)
		if not avg.has(i) or walking or dt <= 0.0: avg[i] = cur; continue
		var m: Quaternion = (avg[i] as Quaternion).slerp(cur, a)
		avg[i] = m
		sk.set_bone_pose_rotation(i, m.slerp(cur, amount))
	if ap and String(ap.assigned_animation).get_file() in ["kneel", "kneel_up"]: _soles(sk)

# on her knee the clip leaves her soles 5-7 cm over the boards (its own legs were longer): the ankles come down as the hips do
const LEG := preload("res://scripts/stairfeet.gd")
func _soles(sk: Skeleton3D):
	var h: float = sk.get_bone_global_pose(sk.find_bone("pelvis")).origin.y / maxf(sk.get_bone_global_rest(sk.find_bone("pelvis")).origin.y, 0.01)
	var k := clampf((0.82 - h) / 0.2, 0.0, 1.0)
	if k <= 0.0: return
	for e in [["l", 0.065], ["r", 0.05]]:
		var a := sk.find_bone("thigh_" + e[0]); var b := sk.find_bone("calf_" + e[0]); var c := sk.find_bone("foot_" + e[0])
		var fb := sk.get_bone_global_pose(c).basis; var hip := sk.get_bone_global_pose(a).origin
		LEG.bend(sk, a, b, c, sk.get_bone_global_pose(c).origin + Vector3.DOWN * float(e[1]) * k, sk.get_bone_global_pose(b).origin - hip)
		sk.set_bone_global_pose(c, Transform3D(fb, sk.get_bone_global_pose(c).origin))
