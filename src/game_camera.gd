class_name GameCamera
extends Camera2D
## Speed-aware follow camera with trauma-based screen shake.

var target: Node2D = null
var trauma := 0.0
var _zoom_target := 1.0


func _ready() -> void:
	make_current()
	position_smoothing_enabled = false


func _process(delta: float) -> void:
	if target != null and is_instance_valid(target):
		var vel := Vector2.ZERO
		if target is RigidBody2D:
			vel = target.linear_velocity
		var look := vel * 0.26
		look.y = clampf(look.y, -70.0, 70.0)
		var desired := target.global_position + Vector2(look.x, -70.0 + look.y * 0.2)
		var k := 1.0 - exp(-6.5 * delta)
		global_position = global_position.lerp(desired, k)
		var spd := vel.length()
		_zoom_target = clampf(1.0 + spd / 5200.0, 1.0, 1.07)
	else:
		_zoom_target = 1.0
	zoom = zoom.lerp(Vector2.ONE * _zoom_target, 1.0 - exp(-3.0 * delta))

	trauma = maxf(0.0, trauma - delta * 1.8)
	if trauma > 0.001:
		var s := trauma * trauma
		offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 24.0 * s
	else:
		offset = Vector2.ZERO


func add_trauma(amount: float) -> void:
	if not Global.data.shake:
		return
	trauma = clampf(trauma + amount, 0.0, 1.0)


func snap_to_target() -> void:
	if target != null and is_instance_valid(target):
		global_position = target.global_position + Vector2(0, -70)
