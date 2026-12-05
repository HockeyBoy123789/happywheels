class_name Mine
extends Area2D
## Proximity mine: detonates on contact, throws bodies and kills the rider.

var cfg: Dictionary = {}
var _blast := 280.0
var _boom := false


func _ready() -> void:
	global_position = Vector2(float(cfg.get("x", 0)), float(cfg.get("y", 0)))
	_blast = float(cfg.get("blast", 280))
	collision_layer = 0
	collision_mask = 2 | 4
	monitoring = true
	var cs := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 26.0
	cs.shape = circle
	add_child(cs)
	var spr := Sprite2D.new()
	spr.texture = load("res://art/hazards/mine.svg")
	spr.z_index = 4
	add_child(spr)
	body_entered.connect(_on_body)


func _on_body(_body: Node) -> void:
	explode()


func explode() -> void:
	if _boom:
		return
	_boom = true
	var pos := global_position
	var blood = get_tree().get_first_node_in_group("blood")
	if blood != null:
		blood.explode(pos)
		blood.spray(pos, Vector2.UP, 1.4)
	Global.play_sfx("explosion", -2.0, randf_range(0.9, 1.05))
	for b in get_tree().get_nodes_in_group("damageable"):
		if b is RigidBody2D and is_instance_valid(b):
			var d: Vector2 = b.global_position - pos
			if d.length() < _blast:
				var f := 1.0 - d.length() / _blast
				b.apply_central_impulse(d.normalized() * 9000.0 * f + Vector2.UP * 3200.0 * f)
	var rider = get_tree().get_first_node_in_group("rider")
	if rider != null and rider.alive:
		var torso = rider.get_torso()
		if torso != null and torso.global_position.distance_to(pos) < _blast:
			rider.instant_death(torso, pos, "blown apart")
	var g = get_tree().get_first_node_in_group("game")
	if g != null and g.has_method("shake"):
		g.shake(1.0)
	queue_free()
