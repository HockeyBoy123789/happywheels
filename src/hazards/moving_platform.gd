class_name MovingPlatform
extends AnimatableBody2D
## Kinematic platform that ferries the player across gaps.

var cfg: Dictionary = {}
var _base := Vector2.ZERO
var _axis := "x"
var _dist := 300.0
var _speed := 1.0
var _phase := 0.0
var _t := 0.0


func _ready() -> void:
	_base = Vector2(float(cfg.get("x", 0)), float(cfg.get("y", 0)))
	global_position = _base
	var w := float(cfg.get("w", 220))
	_axis = str(cfg.get("axis", "x"))
	_dist = float(cfg.get("dist", 300))
	_speed = float(cfg.get("speed", 1.0))
	_phase = float(cfg.get("phase", 0.0))
	sync_to_physics = true
	collision_layer = 1
	collision_mask = 0
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(w, 38)
	cs.shape = rect
	add_child(cs)
	var spr := Sprite2D.new()
	spr.texture = load("res://art/hazards/platform.svg")
	spr.scale = Vector2(w / 240.0, 1.0)
	spr.z_index = 3
	add_child(spr)


func _physics_process(delta: float) -> void:
	_t += delta
	var off := sin(_t * _speed + _phase) * _dist * 0.5
	if _axis == "y":
		position = _base + Vector2(0, off)
	else:
		position = _base + Vector2(off, 0)
