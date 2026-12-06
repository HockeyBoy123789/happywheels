class_name Rider
extends Node2D
## Ragdoll rider built from 11 separate bodies joined by breakable pin joints.

signal died(reason: String)

const BONES := [
	{"name": "torso", "parent": "chassis", "joint": "hip", "b": "neck",
		"width": 38.0, "tex": "torso", "mass": 14.0, "threshold": 17000.0},
	{"name": "head", "parent": "torso", "joint": "neck", "pos": "head",
		"width": 30.0, "tex": "head", "mass": 5.0, "threshold": 12000.0, "lethal": 17000.0},
	{"name": "upper_arm_l", "parent": "torso", "joint": "shoulder_l", "b": "elbow_l",
		"width": 14.0, "tex": "upper_arm", "mass": 2.2, "threshold": 7000.0},
	{"name": "forearm_l", "parent": "upper_arm_l", "joint": "elbow_l", "b": "hand_l",
		"width": 13.0, "tex": "forearm", "mass": 1.8, "threshold": 5000.0, "hand": "hand_l"},
	{"name": "upper_arm_r", "parent": "torso", "joint": "shoulder_r", "b": "elbow_r",
		"width": 14.0, "tex": "upper_arm", "mass": 2.2, "threshold": 7000.0},
	{"name": "forearm_r", "parent": "upper_arm_r", "joint": "elbow_r", "b": "hand_r",
		"width": 13.0, "tex": "forearm", "mass": 1.8, "threshold": 5000.0, "hand": "hand_r"},
	{"name": "thigh_l", "parent": "torso", "joint": "hip_l", "b": "knee_l",
		"width": 17.0, "tex": "thigh", "mass": 3.5, "threshold": 9000.0},
	{"name": "shin_l", "parent": "thigh_l", "joint": "knee_l", "b": "foot_l",
		"width": 15.0, "tex": "shin", "mass": 3.0, "threshold": 6500.0},
	{"name": "thigh_r", "parent": "torso", "joint": "hip_r", "b": "knee_r",
		"width": 17.0, "tex": "thigh", "mass": 3.5, "threshold": 9000.0},
	{"name": "shin_r", "parent": "thigh_r", "joint": "knee_r", "b": "foot_r",
		"width": 15.0, "tex": "shin", "mass": 3.0, "threshold": 6500.0},
]

## Angular PD "muscles" that hold the riding pose. k = stiffness, d = damping,
## max = torque cap. They switch off when the rider is ejected or dies, so the
## body goes limp exactly when it should.
const MUSCLE := {
	"torso": {"k": 2000000.0, "d": 160000.0, "max": 1200000.0},
	"head": {"k": 200000.0, "d": 15000.0, "max": 200000.0},
	"upper_arm_l": {"k": 60000.0, "d": 5000.0, "max": 80000.0},
	"forearm_l": {"k": 50000.0, "d": 4000.0, "max": 60000.0},
	"upper_arm_r": {"k": 60000.0, "d": 5000.0, "max": 80000.0},
	"forearm_r": {"k": 50000.0, "d": 4000.0, "max": 60000.0},
	"thigh_l": {"k": 200000.0, "d": 15000.0, "max": 250000.0},
	"shin_l": {"k": 80000.0, "d": 6000.0, "max": 100000.0},
	"thigh_r": {"k": 200000.0, "d": 15000.0, "max": 250000.0},
	"shin_r": {"k": 80000.0, "d": 6000.0, "max": 100000.0},
}

var chassis: RigidBody2D
var blood: Node = null
var parts: Dictionary = {}
var alive := true
var dead := false
var ejected := false
var death_reason := ""
var _rest_rel: Dictionary = {}
var _stun := 0.0


func _ready() -> void:
	add_to_group("rider")


func build(pose: Dictionary, chassis_body: RigidBody2D) -> void:
	chassis = chassis_body
	var origin := chassis.global_position
	# pass 1: bodies
	for bone in BONES:
		var name: String = bone.name
		var joint_local: Vector2 = pose[bone.joint]
		var a := origin + joint_local
		var b: Vector2 = origin + pose.get(bone.get("b", bone.joint), bone.joint)
		var is_head: bool = bone.get("pos", "") != ""
		var body := Limb.new()
		body.rider = self
		body.bone_name = name
		body.is_head = name == "head"
		body.break_threshold = float(bone.threshold)
		body.lethal_threshold = float(bone.get("lethal", 1e20))
		body.mass = float(bone.mass)
		body.collision_layer = 4
		body.collision_mask = 1 | 8
		body.gravity_scale = 1.0
		body.add_to_group("damageable")
		if is_head:
			body.global_position = origin + pose[bone.pos]
			body.rotation = 0.0
		else:
			body.global_position = (a + b) * 0.5
			body.rotation = (b - a).angle() - PI * 0.5
		# collision
		var shape: Shape2D
		if is_head:
			var circle := CircleShape2D.new()
			circle.radius = float(bone.width) * 0.5
			shape = circle
		else:
			var cap := CapsuleShape2D.new()
			cap.radius = maxf(4.0, float(bone.width) * 0.42)
			cap.height = maxf((b - a).length(), cap.radius * 2.1)
			shape = cap
		var cs := CollisionShape2D.new()
		cs.shape = shape
		body.add_child(cs)
		# sprite
		var tex: Texture2D = load("res://art/rider/%s.svg" % bone.tex)
		var spr := Sprite2D.new()
		spr.texture = tex
		if is_head:
			spr.scale = Vector2.ONE * (float(bone.width) / float(tex.get_width()))
		else:
			spr.scale = Vector2(
				float(bone.width) / float(tex.get_width()),
				(b - a).length() / float(tex.get_height())
			)
		spr.z_index = 7
		body.add_child(spr)
		parts[name] = body
		add_child(body)
	# pass 1.5: remember the pose each muscle should hold, relative to its parent
	for bone in BONES:
		var body: Limb = parts[bone.name]
		var parent_body: Node2D = chassis
		if bone.parent != "chassis":
			parent_body = parts[bone.parent]
		_rest_rel[bone.name] = body.rotation - parent_body.rotation
	# pass 2: joints
	for bone in BONES:
		var body: Limb = parts[bone.name]
		var parent_body: RigidBody2D = chassis
		if bone.parent != "chassis":
			parent_body = parts[bone.parent]
		var world_pos: Vector2 = origin + pose[bone.joint]
		var j := PinJoint2D.new()
		add_child(j)
		j.global_position = world_pos
		j.node_a = parent_body.get_path()
		j.node_b = body.get_path()
		j.softness = 0.04
		body.joints.append(j)
		if bone.has("hand"):
			var hj := PinJoint2D.new()
			add_child(hj)
			hj.global_position = origin + pose[bone.hand]
			hj.node_a = chassis.get_path()
			hj.node_b = body.get_path()
			hj.softness = 0.16
			body.joints.append(hj)


func _physics_process(delta: float) -> void:
	if not alive:
		return
	var torso: Limb = parts.get("torso")
	if torso != null and torso.global_position.y > 1800.0:
		die("fell out of the world")
		return
	if not ejected:
		_apply_muscles(delta)


func _apply_muscles(delta: float) -> void:
	_stun = maxf(0.0, _stun - delta)
	# A big hit briefly makes the body go slack, then the muscles re-engage.
	var scale := 1.0 if _stun <= 0.0 else lerpf(0.0, 1.0, 1.0 - clampf(_stun / 0.45, 0.0, 1.0))
	for bone in BONES:
		var body: Limb = parts.get(bone.name)
		if body == null or body.broken:
			continue
		var parent: RigidBody2D = chassis
		if bone.parent != "chassis":
			parent = parts.get(bone.parent) as RigidBody2D
		if parent == null:
			continue
		var m: Dictionary = MUSCLE.get(bone.name, {})
		if m.is_empty():
			continue
		var rel := body.rotation - parent.rotation
		var target: float = float(_rest_rel.get(bone.name, rel))
		var err := wrapf(target - rel, -PI, PI)
		var rel_vel := body.angular_velocity - parent.angular_velocity
		var torque := clampf(float(m.k) * err - float(m.d) * rel_vel, -float(m.max), float(m.max))
		body.apply_torque(torque * scale)


func report_impact(_part: Node, pos: Vector2, impulse: float) -> void:
	if not alive:
		return
	if blood != null and Global.data.gore:
		blood.spray(pos, Vector2.UP, clampf(impulse / 9000.0, 0.12, 1.1))
	if impulse > 6500.0:
		_stun = maxf(_stun, clampf(impulse / 26000.0, 0.12, 0.45))


func break_part(part: Node, pos: Vector2, impulse: float) -> void:
	if not alive:
		return
	part.broken = true
	for j in part.joints:
		if is_instance_valid(j):
			j.queue_free()
	part.joints.clear()
	if blood != null:
		blood.spray(pos, Vector2.UP, clampf(impulse / 9000.0, 0.4, 1.7), true)
		blood.add_splat(pos)
	Global.play_sfx("splat", -3.0, randf_range(0.85, 1.15))
	if part.is_head:
		die("decapitated")
	elif part.bone_name == "torso":
		die("separated from the bike")


func instant_death(part: Node, pos: Vector2, reason: String) -> void:
	if not alive:
		return
	if part != null and part is Limb:
		part.broken = true
		for j in part.joints:
			if is_instance_valid(j):
				j.queue_free()
		part.joints.clear()
	if blood != null:
		blood.spray(pos, Vector2.UP, 2.0, true)
		for i in 7:
			blood.add_splat(pos + Vector2(randf_range(-70, 70), randf_range(-50, 50)))
	die(reason)


func die(reason: String) -> void:
	if dead:
		return
	dead = true
	alive = false
	death_reason = reason
	# pop the head off for the money shot
	var head: Limb = parts.get("head")
	if head != null and not head.broken:
		head.broken = true
		for j in head.joints:
			if is_instance_valid(j):
				j.queue_free()
		head.joints.clear()
	if blood != null:
		var hp := head.global_position if head != null else global_position
		blood.spray(hp, Vector2.UP, 2.0, true)
		for i in 8:
			blood.add_splat(hp + Vector2(randf_range(-90, 90), randf_range(-60, 60)))
	emit_signal("died", reason)


func eject() -> void:
	if not alive:
		return
	ejected = true
	# Only detach the rider from the vehicle. The rider's own joints stay intact
	# so ejecting doesn't instantly dismember them.
	for part in parts.values():
		var keep: Array[Joint2D] = []
		for j in part.joints:
			if not is_instance_valid(j):
				continue
			if j.node_a == chassis.get_path() or j.node_b == chassis.get_path():
				j.queue_free()
			else:
				keep.append(j)
		part.joints = keep
	var torso: Limb = parts.get("torso")
	if torso != null:
		# A firm but non-dismembering launch: the rider leaves the bike as one
		# articulated body and only breaks up if the landing really deserves it.
		torso.apply_central_impulse(Vector2(0.35, -1.0).normalized() * 9000.0)


func get_torso() -> Node2D:
	return parts.get("torso")


func get_head() -> Node2D:
	return parts.get("head")
