class_name Cannonball
extends RigidBody2D
## Heavy iron ball fired by cannons.

var power := 1100.0
var _age := 0.0
var _hit := false


func _ready() -> void:
	mass = 11.0
	gravity_scale = 1.0
	collision_layer = 8
	collision_mask = 1 | 2 | 4
	continuous_cd = RigidBody2D.CCD_MODE_CAST_SHAPE
	contact_monitor = true
	max_contacts_reported = 4
	var cs := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 13.0
	cs.shape = circle
	add_child(cs)
	var spr := Sprite2D.new()
	spr.texture = load("res://art/hazards/cannonball.svg")
	spr.z_index = 7
	add_child(spr)
	var area := Area2D.new()
	area.collision_layer = 0
	area.collision_mask = 2 | 4
	area.monitoring = true
	var acs := CollisionShape2D.new()
	var ac := CircleShape2D.new()
	ac.radius = 15.0
	acs.shape = ac
	area.add_child(acs)
	add_child(area)
	area.body_entered.connect(_on_hit)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age > 8.0:
		queue_free()


func _on_hit(body: Node) -> void:
	if _hit:
		return
	if body is Limb:
		_hit = true
		body.rider.call_deferred("instant_death", body, body.global_position, "cannonball")
		queue_free()
	elif body is RigidBody2D and body.is_in_group("vehicle_chassis"):
		_hit = true
		var v = body.get_meta("vehicle")
		if v != null:
			v.kill_rider("cannonball")
		queue_free()
