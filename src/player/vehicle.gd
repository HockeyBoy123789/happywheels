class_name Vehicle
extends Node2D
## Single-rigid-body vehicle (two wheel colliders) + a fully articulated ragdoll rider.

signal died(reason: String)
signal ejected

const MAX_SPEED := 950.0
const MAX_REVERSE := 320.0
const ENGINE_FORCE := 52000.0
const LEAN_RATE := 2.0
const LEAN_GAIN := 6000000.0
const LEAN_ASSIST := 7000000.0
const LEAN_MAX := 24000000.0
const RIGHTING_TORQUE := 18000000.0
const RIGHTING_DAMP := 1500000.0
const MAX_RIGHTING := 30000000.0

var SPECS := {
	"bmx": {
		"chassis_offset": Vector2(0, -58),
		"mass": 85.0,
		"com": Vector2(0, 16),
		"frame": "bmx_frame",
		"frame_size": Vector2(108, 26),
		"frame_pos": Vector2(0, 0),
		"wheels": [
			{"pos": Vector2(-58, 32), "r": 26.0},
			{"pos": Vector2(58, 32), "r": 26.0},
		],
		"pose": {
			"hip": Vector2(-18, -34),
			"neck": Vector2(-14, -88),
			"head": Vector2(-12, -106),
			"shoulder_l": Vector2(-32, -78),
			"shoulder_r": Vector2(0, -78),
			"elbow_l": Vector2(-8, -58),
			"elbow_r": Vector2(20, -60),
			"hand_l": Vector2(34, -44),
			"hand_r": Vector2(44, -42),
			"hip_l": Vector2(-22, -34),
			"hip_r": Vector2(-12, -34),
			"knee_l": Vector2(-34, -10),
			"knee_r": Vector2(16, -12),
			"foot_l": Vector2(-24, 10),
			"foot_r": Vector2(8, 12),
		},
	},
	"wheelchair": {
		"chassis_offset": Vector2(0, -52),
		"mass": 95.0,
		"com": Vector2(0, 12),
		"frame": "wheelchair_frame",
		"frame_size": Vector2(84, 34),
		"frame_pos": Vector2(0, 0),
		"wheels": [
			{"pos": Vector2(-38, 18), "r": 34.0},
			{"pos": Vector2(46, 40), "r": 12.0},
		],
		"pose": {
			"hip": Vector2(-10, -24),
			"neck": Vector2(-10, -78),
			"head": Vector2(-10, -96),
			"shoulder_l": Vector2(-28, -68),
			"shoulder_r": Vector2(8, -68),
			"elbow_l": Vector2(-16, -48),
			"elbow_r": Vector2(16, -50),
			"hand_l": Vector2(-2, -30),
			"hand_r": Vector2(26, -32),
			"hip_l": Vector2(-16, -24),
			"hip_r": Vector2(-4, -24),
			"knee_l": Vector2(26, -8),
			"knee_r": Vector2(-26, -4),
			"foot_l": Vector2(34, 12),
			"foot_r": Vector2(-30, 14),
		},
	},
}

var vehicle_type := "bmx"
var spawn_pos := Vector2.ZERO
var blood: Node = null
var chassis: RigidBody2D
var rider: Rider
var wheels: Array[Sprite2D] = []
var wheel_radii: Array[float] = []
var wheel_angles: Array[float] = [0.0, 0.0]
var alive := true
var dead := false
var control_enabled := true
var on_ground := false
var engine_player: AudioStreamPlayer2D = null
var _speed := 0.0
var _audio_tick := 0.0


func setup(kind: String, pos: Vector2) -> void:
	vehicle_type = kind
	spawn_pos = pos


func _ready() -> void:
	var spec: Dictionary = SPECS.get(vehicle_type, SPECS["bmx"])
	chassis = RigidBody2D.new()
	chassis.name = "Chassis"
	chassis.position = spawn_pos + spec.chassis_offset
	chassis.mass = float(spec.mass)
	chassis.gravity_scale = 1.0
	chassis.linear_damp = 0.04
	chassis.angular_damp = 0.7
	chassis.center_of_mass_mode = RigidBody2D.CENTER_OF_MASS_MODE_CUSTOM
	chassis.center_of_mass = spec.com
	chassis.collision_layer = 2
	chassis.collision_mask = 1 | 8
	chassis.continuous_cd = RigidBody2D.CCD_MODE_CAST_SHAPE
	chassis.contact_monitor = true
	chassis.max_contacts_reported = 4
	chassis.can_sleep = false
	var pm := PhysicsMaterial.new()
	pm.friction = 0.0
	pm.bounce = 0.0
	chassis.physics_material_override = pm
	chassis.add_to_group("damageable")
	chassis.add_to_group("vehicle_chassis")
	chassis.set_meta("vehicle", self)
	add_child(chassis)

	# wheel + frame colliders
	for w in spec.wheels:
		var cs := CollisionShape2D.new()
		var circle := CircleShape2D.new()
		circle.radius = float(w.r)
		cs.shape = circle
		cs.position = w.pos
		chassis.add_child(cs)
	var fr := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = spec.frame_size
	fr.shape = rect
	fr.position = spec.frame_pos
	chassis.add_child(fr)

	# frame sprite
	var fs := Sprite2D.new()
	fs.texture = load("res://art/vehicles/%s.svg" % spec.frame)
	fs.z_index = 5
	chassis.add_child(fs)

	# wheel sprites
	for w in spec.wheels:
		var tex: Texture2D = load("res://art/vehicles/wheel.svg")
		var s := Sprite2D.new()
		s.texture = tex
		s.position = w.pos
		s.scale = Vector2.ONE * (float(w.r) * 2.0 / float(tex.get_width()))
		s.z_index = 4
		chassis.add_child(s)
		wheels.append(s)
		wheel_radii.append(float(w.r))

	# rider ragdoll
	rider = Rider.new()
	rider.blood = blood
	add_child(rider)
	rider.build(spec.pose, chassis)
	rider.died.connect(_on_rider_died)

	# engine loop
	engine_player = AudioStreamPlayer2D.new()
	var stream := Global.get_stream("engine")
	if stream != null:
		engine_player.stream = stream
		engine_player.volume_db = -20.0
		engine_player.max_distance = 2500.0
		chassis.add_child(engine_player)
		engine_player.finished.connect(_loop_engine)
		engine_player.play()


func _loop_engine() -> void:
	if alive and engine_player != null:
		engine_player.play()


func _physics_process(delta: float) -> void:
	if chassis == null:
		return
	_update_ground()
	var throttle_in := Input.get_axis("brake", "throttle") if control_enabled else 0.0
	var lean_in := Input.get_axis("lean_back", "lean_forward") if control_enabled else 0.0
	var forward := Vector2.RIGHT.rotated(chassis.rotation)
	var vel := chassis.linear_velocity
	_speed = vel.dot(forward)

	if alive and control_enabled:
		if on_ground:
			if throttle_in > 0.1 and _speed < MAX_SPEED:
				chassis.apply_central_force(forward * ENGINE_FORCE * throttle_in)
			elif throttle_in < -0.1 and _speed > -MAX_REVERSE:
				chassis.apply_central_force(forward * ENGINE_FORCE * throttle_in * 0.85)
			if absf(lean_in) > 0.1:
				_apply_lean(lean_in, 1.0)
			else:
				var ang := wrapf(chassis.rotation, -PI, PI)
				var corr := -ang * RIGHTING_TORQUE - chassis.angular_velocity * RIGHTING_DAMP
				chassis.apply_torque(clampf(corr, -MAX_RIGHTING, MAX_RIGHTING))
		else:
			if throttle_in > 0.1:
				chassis.apply_central_force(forward * ENGINE_FORCE * 0.35 * throttle_in)
			if absf(lean_in) > 0.1:
				_apply_lean(lean_in, 0.7)

	# spinning wheels
	for i in wheels.size():
		wheel_angles[i] += _speed / wheel_radii[i] * delta
		wheels[i].rotation = wheel_angles[i]

	if engine_player != null:
		_audio_tick += delta
		if _audio_tick >= 0.08:
			_audio_tick = 0.0
			engine_player.pitch_scale = clampf(0.65 + absf(_speed) / 850.0, 0.65, 2.1)
			engine_player.volume_db = -24.0 + clampf(absf(_speed) / 900.0, 0.0, 1.0) * 12.0


func _apply_lean(lean_in: float, scale: float) -> void:
	# Drive toward a target angular velocity instead of a raw constant torque.
	# This makes both directions responsive without instantly flipping the bike.
	var target_av := lean_in * LEAN_RATE * scale
	var t := (target_av - chassis.angular_velocity) * LEAN_GAIN
	# Forward lean has to lift the rear wheel against the front contact, so give
	# it a feed-forward shove; otherwise it feels dead compared with wheelies.
	if lean_in > 0.0:
		t += lean_in * LEAN_ASSIST
	chassis.apply_torque(clampf(t, -LEAN_MAX, LEAN_MAX))


func _update_ground() -> void:
	var space := get_world_2d().direct_space_state
	var from := chassis.global_position + Vector2(0, 18)
	var to := chassis.global_position + Vector2(0, 112)
	var q := PhysicsRayQueryParameters2D.create(from, to, 1)
	q.exclude = [chassis.get_rid()]
	var hit := space.intersect_ray(q)
	on_ground = not hit.is_empty()


func eject_rider() -> void:
	if not alive or rider == null:
		return
	control_enabled = false
	rider.eject()
	Global.play_sfx("whoosh", -6.0, 1.0)
	emit_signal("ejected")


func kill_rider(reason: String) -> void:
	if rider == null or not rider.alive:
		return
	var torso: Node2D = rider.get_torso()
	var pos := torso.global_position if torso != null else chassis.global_position
	rider.instant_death(torso, pos, reason)


func _on_rider_died(reason: String) -> void:
	if dead:
		return
	dead = true
	alive = false
	control_enabled = false
	Global.play_sfx("crash", -2.0, randf_range(0.85, 1.05))
	emit_signal("died", reason)


func _exit_tree() -> void:
	if engine_player != null:
		engine_player.stop()
