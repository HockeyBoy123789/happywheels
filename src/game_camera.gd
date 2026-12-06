class_name GameCamera
extends Camera2D
## Speed-aware follow camera with trauma-based screen shake.

var target: Node2D = null
var trauma := 0.0
var ground_y := 620.0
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
		var tp := target.global_position
		# Normally follow the rider. When they fly high above the ground, ease the
		# camera toward the midpoint and zoom out so the level stays in frame
		# instead of showing nothing but sky. A small deadzone keeps ordinary
		# bumps and jumps feeling direct.
		var above := maxf(0.0, ground_y - tp.y - 120.0)
		var blend := clampf(above / 420.0, 0.0, 1.0) * 0.85
		var base_y := tp.y - 70.0 + look.y * 0.2
		var mid_y := (tp.y + ground_y) * 0.5 - 40.0
		var desired := Vector2(tp.x + look.x, lerpf(base_y, mid_y, blend))
		# Never let a high jump leave the rider off the top of the screen while
		# the zoom is still easing out.
		var half_h := 360.0 / maxf(zoom.y, 0.01)
		desired.y = clampf(desired.y, tp.y - half_h * 0.72, tp.y + half_h * 0.72)
		var k := 1.0 - exp(-6.5 * delta)
		global_position = global_position.lerp(desired, k)
		var spd := vel.length()
		var speed_zoom := clampf(1.0 + spd / 5200.0, 1.0, 1.07)
		var height_zoom := clampf(720.0 / (720.0 + above * 1.1), 0.58, 1.0)
		_zoom_target = minf(speed_zoom, height_zoom)
	else:
		_zoom_target = 1.0
	zoom = zoom.lerp(Vector2.ONE * _zoom_target, 1.0 - exp(-5.0 * delta))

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
