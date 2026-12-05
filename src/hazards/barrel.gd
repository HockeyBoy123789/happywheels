class_name Barrel
extends RigidBody2D
## Explosive barrel. Detonates on a hard impact.

var cfg: Dictionary = {}
var _boom := false


func _ready() -> void:
	global_position = Vector2(float(cfg.get("x", 0)), float(cfg.get("y", 0)))
	mass = 26.0
	gravity_scale = 1.0
	collision_layer = 8
	collision_mask = 1 | 2 | 4
	continuous_cd = RigidBody2D.CCD_MODE_CAST_SHAPE
	contact_monitor = true
	max_contacts_reported = 6
	angular_damp = 0.5
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(52, 74)
	cs.shape = rect
	add_child(cs)
	var spr := Sprite2D.new()
	spr.texture = load("res://art/hazards/barrel.svg")
	spr.z_index = 6
	add_child(spr)


func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	if _boom:
		return
	var count := state.get_contact_count()
	for i in count:
		if state.get_contact_impulse(i).length() > 5500.0:
			_boom = true
			call_deferred("explode")
			return


func explode() -> void:
	if not _boom:
		_boom = true
	var pos := global_position
	var blast := 270.0
	var blood = get_tree().get_first_node_in_group("blood")
	if blood != null:
		blood.explode(pos)
		blood.spray(pos, Vector2.UP, 1.3)
	Global.play_sfx("explosion", -3.0, randf_range(0.9, 1.1))
	for b in get_tree().get_nodes_in_group("damageable"):
		if b is RigidBody2D and is_instance_valid(b):
			var d: Vector2 = b.global_position - pos
			if d.length() < blast:
				var f := 1.0 - d.length() / blast
				b.apply_central_impulse(d.normalized() * 8500.0 * f + Vector2.UP * 3000.0 * f)
	var rider = get_tree().get_first_node_in_group("rider")
	if rider != null and rider.alive:
		var torso = rider.get_torso()
		if torso != null and torso.global_position.distance_to(pos) < blast:
			rider.instant_death(torso, pos, "blown apart")
	var g = get_tree().get_first_node_in_group("game")
	if g != null and g.has_method("shake"):
		g.shake(0.9)
	queue_free()
