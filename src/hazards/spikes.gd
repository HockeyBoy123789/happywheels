class_name Spikes
extends Area2D
## Row of static spikes. Kills anything that touches it.

var cfg: Dictionary = {}


func _ready() -> void:
	var x := float(cfg.get("x", 0))
	var y := float(cfg.get("y", 0))
	var w := float(cfg.get("w", 128))
	var h := float(cfg.get("h", 48))
	global_position = Vector2(x, y)
	rotation = deg_to_rad(float(cfg.get("rot", 0)))
	collision_layer = 0
	collision_mask = 2 | 4
	monitoring = true
	var shape := RectangleShape2D.new()
	shape.size = Vector2(w, h * 0.75)
	var cs := CollisionShape2D.new()
	cs.shape = shape
	cs.position = Vector2(w * 0.5, -h * 0.36)
	add_child(cs)
	var tex: Texture2D = load("res://art/hazards/spikes.svg")
	var count := int(ceil(w / 64.0))
	for i in count:
		var s := Sprite2D.new()
		s.texture = tex
		s.centered = false
		var tw := minf(64.0, w - i * 64.0)
		s.scale = Vector2(tw / 64.0, h / 48.0)
		s.position = Vector2(i * 64.0, -h)
		s.z_index = 4
		add_child(s)
	body_entered.connect(_on_body)


func _on_body(body: Node) -> void:
	if body is Limb:
		body.rider.call_deferred("instant_death", body, body.global_position, "impaled")
	elif body is RigidBody2D and body.is_in_group("vehicle_chassis"):
		var v = body.get_meta("vehicle")
		if v != null:
			v.kill_rider("impaled")
