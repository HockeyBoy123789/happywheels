class_name FinishGate
extends Area2D
## Checkered finish arch. The rider's torso must cross it.

signal reached

var cfg: Dictionary = {}
var _done := false


func _ready() -> void:
	global_position = Vector2(float(cfg.get("x", 0)), float(cfg.get("y", 0)))
	collision_layer = 0
	collision_mask = 4
	monitoring = true
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(190, 300)
	cs.shape = rect
	cs.position = Vector2(0, -150)
	add_child(cs)
	var spr := Sprite2D.new()
	spr.texture = load("res://art/hazards/finish.svg")
	spr.centered = false
	spr.position = Vector2(-150, -300)
	spr.z_index = 3
	add_child(spr)
	body_entered.connect(_on_body)


func _on_body(body: Node) -> void:
	if _done:
		return
	if body is Limb and (body.bone_name == "torso" or body.bone_name == "head"):
		_done = true
		reached.emit()
