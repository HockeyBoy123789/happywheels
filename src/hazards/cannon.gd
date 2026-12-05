class_name Cannon
extends Node2D
## Wall cannon that fires cannonballs at the player when in range.

var cfg: Dictionary = {}
var _cooldown := 2.6
var _timer := 0.0
var _power := 1150.0
var _angle := 0.0
var _range := 1700.0
var _sprite: Sprite2D


func _ready() -> void:
	global_position = Vector2(float(cfg.get("x", 0)), float(cfg.get("y", 0)))
	_angle = deg_to_rad(float(cfg.get("angle", 180)))
	rotation = _angle
	_cooldown = float(cfg.get("interval", 2.6))
	_power = float(cfg.get("power", 1150))
	_range = float(cfg.get("range", 1700))
	_timer = randf_range(0.4, _cooldown)
	_sprite = Sprite2D.new()
	_sprite.texture = load("res://art/hazards/cannon.svg")
	_sprite.z_index = 4
	add_child(_sprite)


func _physics_process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	var chassis := get_tree().get_first_node_in_group("vehicle_chassis") as Node2D
	if chassis != null and global_position.distance_to(chassis.global_position) < _range:
		_fire()
		_timer = _cooldown
	else:
		_timer = 0.35


func _fire() -> void:
	var ball := Cannonball.new()
	ball.power = _power
	get_parent().add_child(ball)
	ball.global_position = global_position + Vector2(58, -8).rotated(_angle)
	ball.linear_velocity = Vector2.RIGHT.rotated(_angle) * _power
	Global.play_sfx("cannon", -4.0, randf_range(0.9, 1.05))
	var g = get_tree().get_first_node_in_group("game")
	if g != null and g.has_method("shake"):
		g.shake(0.18)
