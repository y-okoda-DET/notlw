## 2026-12-21（ユーザー、試作338「違和感を覚えているところは人間が人間らしい動きやかたちになっていないことがほとんど」）:
## standing through a talk, or waiting for Mio while she goes upstairs, they held one pose for half a minute to three minutes
## (0時半・1時 Makoto with the candle, 1時 Kiryu on the landing, 第1章 the four in the hall): a statue. Under whatever they play,
## a person breathes, lets their weight drift, and moves their head a little; whoever is talking nods and turns with the words.
## Small on purpose: the clip's pose stays (a candle stays held, a kneel a kneel), and Makoto's motion was cut to a fifth at
## the user's word (試作313, damp.gd), so for her this is the less. Nothing here moves the hips or the feet (they stay planted).
## While someone walks, lies, or is carried, it lets the clip through untouched. A SkeletonModifier3D, as calm.gd.
extends SkeletonModifier3D
var who := ""
var main: Node = null
var amount := 1.0        # makoto: 0.6
var t := 0.0
var ph := 0.0            # each one breathes and sways on their own beat
var talk := 0.0          # eased 0..1 while their mouth moves
var on := 0.0            # eased 0..1: standing (not walking, not lying)
var ids := {}
var ax_up := Vector3.UP
var ax_fwd := Vector3.BACK
var ax_left := Vector3.RIGHT
var hang := 0.0          # eased 0..1: walking with the free hand on the hip (the walk's arms are the 20時 pose's: see _hang_arm)

func _ready():
	ph = float(abs(hash(who)) % 1000) / 1000.0 * TAU

func _bone(sk: Skeleton3D, n: String) -> int:
	if not ids.has(n): ids[n] = sk.find_bone(n)
	return ids[n]

func _turn(sk: Skeleton3D, n: String, pitch: float, yaw: float, roll: float):
	var i := _bone(sk, n)
	if i < 0: return
	# about the body's own axes as it stands (up, its left, its forward, in the skeleton's frame), as Look turns its chain
	var g := sk.get_bone_global_pose(i)
	var b := Basis(ax_up, yaw) * Basis(ax_left, pitch) * Basis(ax_fwd, roll)
	sk.set_bone_global_pose(i, Transform3D(b * g.basis, g.origin))

func _process_modification():
	var sk := get_skeleton()
	if sk == null: return
	var dt := get_process_delta_time()
	t += dt
	var standing := true
	if main != null:
		if ("walkers" in main) and (main.walkers as Dictionary).has(who): standing = false
		if ("carried" in main) and (main.carried as Dictionary).has(who) and is_instance_valid(main.carried[who]) and (main.carried[who] as Node3D).visible: standing = false
	# lying (第4章〜序章 Natsuki), or a rig turned off upright: leave it
	var rig := sk.get_parent() as Node3D
	if rig and rig.global_basis.y.normalized().y < 0.8: standing = false
	on = move_toward(on, 1.0 if standing else 0.0, dt * 0.8)
	if rig:
		var inv := sk.global_basis.inverse()
		ax_up = (inv * Vector3.UP).normalized()
		var f := inv * rig.global_basis.z
		f = (f - ax_up * f.dot(ax_up)).normalized()
		if f.length() > 0.5: ax_fwd = f
		ax_left = ax_up.cross(ax_fwd).normalized()
	var walking: bool = main != null and ("walkers" in main) and (main.walkers as Dictionary).has(who)
	if rig and rig.global_basis.y.normalized().y >= 0.8 and not "--nohang" in OS.get_cmdline_user_args(): _hang_arm(sk, rig, walking, dt)
	var speaking: bool = main != null and ("talk_now" in main) and String(main.talk_now) == who
	talk = move_toward(talk, 1.0 if speaking else 0.0, dt * 2.5)
	if on <= 0.001: return
	var a := amount * on * (on * (3.0 - 2.0 * on))
	var s := t + ph * 3.0
	# breath: about 4 s in and out, in the chest and the shoulders' line
	var br := sin(s * TAU / 4.2) * 0.5 + 0.5
	# the weight drifting from one foot toward the other and back, and the trunk with it (slow, never in step with the breath)
	var sw := sin(s * 0.53 + ph) * 0.6 + sin(s * 0.21 + ph * 2.0) * 0.4
	var tw := sin(s * 0.37 + ph * 1.7) * 0.6 + sin(s * 0.17) * 0.4
	# the head: a slow drift, and with the words small nods and turns (a few a second, uneven)
	var hd := sin(s * 0.29 + ph) * 0.6 + sin(s * 0.11 + ph * 0.5) * 0.4
	var hp := sin(s * 0.23 + 1.0 + ph) * 0.5
	var nod := (sin(s * 9.1) * 0.6 + sin(s * 5.3 + 1.1) * 0.4) * (0.5 + 0.5 * sin(s * 1.3 + ph))
	var nyw := sin(s * 2.1 + ph) * 0.7 + sin(s * 0.9) * 0.3
	_turn(sk, "spine_01", 0.0, tw * 0.012 * a, sw * 0.016 * a)
	_turn(sk, "spine_02", br * 0.010 * a, 0.0, -sw * 0.006 * a)
	_turn(sk, "spine_03", br * 0.012 * a + talk * 0.02 * a, 0.0, 0.0)
	_turn(sk, "neck_01", hp * 0.02 * a + nod * 0.025 * talk * a, hd * 0.035 * a + nyw * 0.03 * talk * a, 0.0)
	_turn(sk, "head", hp * 0.015 * a + nod * 0.03 * talk * a, hd * 0.03 * a + nyw * 0.025 * talk * a, sw * 0.01 * a)

# 2026-12-21（ユーザー、試作338「歩き方が不自然…モーションが変」; 第5章 619・626・702 Makoto walks to the kitchen and the cellar
# with her phone's light up and her left fist on her hip the whole way）: the walk takes its arms from the 20時 pose (export_walk.py),
# and hers has that hand on her hip. A person searching a dark house lets the free arm hang and swing against the legs. Only
# when the hand is at the hip (a candle, a box or a camera held is left as it is), only while walking
func _hang_arm(sk: Skeleton3D, rig: Node3D, walking: bool, dt: float):
	var iu := _bone(sk, "upperarm_l"); var il := _bone(sk, "lowerarm_l"); var ih := _bone(sk, "hand_l"); var ip := _bone(sk, "pelvis")
	if iu < 0 or il < 0 or ih < 0 or ip < 0: return
	var hand := sk.get_bone_global_pose(ih).origin; var pel := sk.get_bone_global_pose(ip).origin
	var rel := hand - pel
	var at_hip: bool = absf(rel.dot(ax_up)) < 0.18 and (rel - ax_up * rel.dot(ax_up)).length() < 0.26
	hang = move_toward(hang, 1.0 if (walking and at_hip) else 0.0, dt * 3.0)
	if hang <= 0.001: return
	var ifr := _bone(sk, "foot_r"); var ifl := _bone(sk, "foot_l")
	var sw := 0.0
	if ifr >= 0 and ifl >= 0:   # the left arm forward as the right foot is
		sw = clampf((sk.get_bone_global_pose(ifr).origin - sk.get_bone_global_pose(ifl).origin).dot(ax_fwd) / 0.35, -1.0, 1.0)
	var e := hang * hang * (3.0 - 2.0 * hang)
	var down := -ax_up
	var up_dir := (Basis(ax_left, -0.28 * sw) * (down + ax_left * 0.10)).normalized()
	var lo_dir := (Basis(ax_left, -0.28 * sw - 0.22) * (down + ax_left * 0.06)).normalized()
	_aim(sk, iu, il, up_dir, e)
	_aim(sk, il, ih, lo_dir, e)

func _aim(sk: Skeleton3D, i: int, c: int, dir: Vector3, w: float):
	var g := sk.get_bone_global_pose(i)
	var cur := sk.get_bone_global_pose(c).origin - g.origin
	if cur.length() < 0.001: return
	var q := Quaternion(cur.normalized(), dir.normalized())
	q = Quaternion.IDENTITY.slerp(q, w)
	sk.set_bone_global_pose(i, Transform3D(Basis(q) * g.basis, g.origin))
