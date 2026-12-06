class_name Crate
extends RigidBody2D
## Heavy crate that drops when the player gets close.

var cfg: Dictionary = {}
var _armed := false
var _area: Area2D


func _ready() -> void:
	global_position = Vector2(float(cfg.get("x", 0)), float(cfg.get("y", 0)))
	mass = float(cfg.get("mass", 26))
	gravity_scale = 1.0
	collision_layer = 8
	collision_mask = 1 | 2 | 4
	continuous_cd = RigidBody2D.CCD_MODE_CAST_SHAPE
	freeze_mode = RigidBody2D.FREEZE_MODE_STATIC
	freeze = true
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(70, 70)
	cs.shape = rect
	add_child(cs)
	var spr := Sprite2D.new()
	spr.texture = load("res://art/hazards/crate.svg")
	spr.z_index = 6
	add_child(spr)
	_area = Area2D.new()
	_area.collision_layer = 0
	_area.collision_mask = 2 | 4
	_area.monitoring = true
	var acs := CollisionShape2D.new()
	var arect := RectangleShape2D.new()
	arect.size = Vector2(66, 66)
	acs.shape = arect
	_area.add_child(acs)
	add_child(_area)
	_area.body_entered.connect(_on_touch)


func _physics_process(_delta: float) -> void:
	if _armed:
		return
	var chassis := get_tree().get_first_node_in_group("vehicle_chassis") as Node2D
	if chassis != null and global_position.distance_to(chassis.global_position) < 430.0:
		_armed = true
		freeze = false
		angular_velocity = randf_range(-1.2, 1.2)


func _on_touch(body: Node) -> void:
	# A crate resting against a foot, or one the player nudges along the road,
	# should not be an instant loss. Only a crate that is genuinely falling
	# onto the rider is lethal; otherwise it just shoves them around.
	var falling := linear_velocity.y > 240.0 and linear_velocity.length() > 280.0
	if body is Limb:
		if falling:
			body.rider.call_deferred("instant_death", body, body.global_position, "crushed by a crate")
		elif body is RigidBody2D:
			var shove := Vector2(linear_velocity.x * 0.35, minf(linear_velocity.y, 0.0) * 0.2)
			body.apply_central_impulse(shove * body.mass * 1.5)
	elif body is RigidBody2D and body.is_in_group("vehicle_chassis"):
		# Bumping a crate is a speed obstacle, not a death sentence.
		if falling and linear_velocity.length() > 420.0:
			Global.play_sfx("crash", -12.0, randf_range(1.3, 1.6))
