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

func _process_modification():
	var sk := get_skeleton()
	if sk == null: return
	var now := Time.get_ticks_msec()
	var dt := clampf(float(now - last_ms) / 1000.0, 0.0, 0.25) if last_ms > 0 else 0.0
	last_ms = now
	var walking: bool = main != null and ("walkers" in main) and (main.walkers as Dictionary).has(who)
	var a := 1.0 - exp(-dt / tau) if dt > 0.0 else 1.0
	for i in sk.get_bone_count():
		var cur: Quaternion = sk.get_bone_pose_rotation(i)
		if not avg.has(i) or walking or dt <= 0.0: avg[i] = cur; continue
		var m: Quaternion = (avg[i] as Quaternion).slerp(cur, a)
		avg[i] = m
		sk.set_bone_pose_rotation(i, m.slerp(cur, amount))
