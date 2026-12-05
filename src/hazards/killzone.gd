class_name Killzone
extends Area2D
## Invisible death volume (pits, acid, off-screen falls).

var cfg: Dictionary = {}


func _ready() -> void:
	global_position = Vector2(float(cfg.get("x", 0)), float(cfg.get("y", 0)))
	var w := float(cfg.get("w", 400))
	var h := float(cfg.get("h", 400))
	collision_layer = 0
	collision_mask = 2 | 4
	monitoring = true
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(w, h)
	cs.shape = rect
	add_child(cs)
	body_entered.connect(_on_body)


func _on_body(body: Node) -> void:
	if body is Limb:
		body.rider.call_deferred("instant_death", body, body.global_position, "fell into the pit")
	elif body is RigidBody2D and body.is_in_group("vehicle_chassis"):
		var v = body.get_meta("vehicle")
		if v != null:
			v.kill_rider("fell into the pit")
