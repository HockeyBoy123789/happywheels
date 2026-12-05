class_name Crusher
extends Node2D
## Piston crusher: rises slowly, pauses, then slams down.

var cfg: Dictionary = {}
var _body: AnimatableBody2D
var _travel := 180.0
var _cycle := 3.2
var _phase := 0.0
var _prev := 0.0
var _area: Area2D


func _ready() -> void:
	global_position = Vector2(float(cfg.get("x", 0)), float(cfg.get("y", 0)))
	var w := float(cfg.get("w", 160))
	var h := float(cfg.get("h", 220))
	_travel = float(cfg.get("travel", 180))
	_cycle = float(cfg.get("cycle", 3.2))
	_phase = float(cfg.get("phase", 0.0))
	_body = AnimatableBody2D.new()
	_body.sync_to_physics = true
	_body.collision_layer = 1
	_body.collision_mask = 0
	add_child(_body)
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(w, h)
	cs.shape = rect
	_body.add_child(cs)
	var spr := Sprite2D.new()
	spr.texture = load("res://art/hazards/crusher.svg")
	spr.scale = Vector2(w / 180.0, h / 220.0)
	spr.z_index = 5
	_body.add_child(spr)
	_area = Area2D.new()
	_area.collision_layer = 0
	_area.collision_mask = 2 | 4
	_area.monitoring = true
	var dcs := CollisionShape2D.new()
	var drect := RectangleShape2D.new()
	drect.size = Vector2(w * 0.92, h * 0.62)
	dcs.shape = drect
	dcs.position = Vector2(0, h * 0.18)
	_area.add_child(dcs)
	_body.add_child(_area)
	_area.body_entered.connect(_on_body)


func _physics_process(delta: float) -> void:
	_prev = _phase
	_phase = fmod(_phase + delta / _cycle, 1.0)
	var off := 0.0
	if _phase < 0.4:
		off = -_travel * (_phase / 0.4)
	elif _phase < 0.56:
		off = -_travel
	elif _phase < 0.66:
		off = -_travel * (1.0 - (_phase - 0.56) / 0.10)
	else:
		off = 0.0
	_body.position.y = off
	if _prev < 0.66 and _phase >= 0.66:
		_shake(0.55)


func _on_body(body: Node) -> void:
	if body is Limb:
		body.rider.call_deferred("instant_death", body, body.global_position, "flattened")
	elif body is RigidBody2D and body.is_in_group("vehicle_chassis"):
		var v = body.get_meta("vehicle")
		if v != null:
			v.kill_rider("flattened")


func _shake(amount: float) -> void:
	var g = get_tree().get_first_node_in_group("game")
	if g != null and g.has_method("shake"):
		g.shake(amount)
