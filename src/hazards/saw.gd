class_name Saw
extends Area2D
## Spinning saw blade. Can oscillate horizontally or vertically.

var cfg: Dictionary = {}
var _sprite: Sprite2D
var _base := Vector2.ZERO
var _t := 0.0
var _spin := 2.6
var _axis := ""
var _dist := 0.0
var _osc := 0.0
var _phase := 0.0


func _ready() -> void:
	_base = Vector2(float(cfg.get("x", 0)), float(cfg.get("y", 0)))
	global_position = _base
	_spin = float(cfg.get("speed", 2.6))
	_axis = str(cfg.get("axis", ""))
	_dist = float(cfg.get("dist", 0))
	_osc = float(cfg.get("osc_speed", 1.0))
	_phase = float(cfg.get("phase", 0))
	var r := float(cfg.get("r", 60))
	collision_layer = 0
	collision_mask = 2 | 4
	monitoring = true
	var shape := CircleShape2D.new()
	shape.radius = r * 0.86
	var cs := CollisionShape2D.new()
	cs.shape = shape
	add_child(cs)
	_sprite = Sprite2D.new()
	_sprite.texture = load("res://art/hazards/saw.svg")
	_sprite.scale = Vector2.ONE * (r * 2.0 / 140.0)
	_sprite.z_index = 4
	add_child(_sprite)
	body_entered.connect(_on_body)


func _physics_process(delta: float) -> void:
	_sprite.rotation += _spin * delta
	_t += delta
	if _axis != "" and _dist > 0.0:
		var off := sin(_t * _osc + _phase) * _dist * 0.5
		if _axis == "x":
			global_position = _base + Vector2(off, 0)
		else:
			global_position = _base + Vector2(0, off)


func _on_body(body: Node) -> void:
	if body is Limb:
		body.rider.call_deferred("instant_death", body, body.global_position, "shredded")
	elif body is RigidBody2D and body.is_in_group("vehicle_chassis"):
		var v = body.get_meta("vehicle")
		if v != null:
			v.kill_rider("shredded")
