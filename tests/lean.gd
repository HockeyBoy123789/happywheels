extends Node
## Prints chassis rotation while leaning, to verify the lean controls.

func _ready() -> void:
	var g: Node = load("res://scenes/game.tscn").instantiate()
	g.level_id = 1
	add_child(g)
	for i in 30:
		await get_tree().physics_frame
	var chassis: RigidBody2D = g._player.chassis
	Input.action_press("throttle")
	for i in 90:
		await get_tree().physics_frame
	print("LEAN rest rot=%.3f pos=%s" % [chassis.rotation, str(chassis.global_position)])

	Input.action_press("lean_forward")
	for i in 60:
		await get_tree().physics_frame
		if i % 15 == 0:
			print("LEAN f i=%d axis=%.1f ctrl=%s ground=%s av=%.2f rot=%.3f" % [
				i, Input.get_axis("lean_back", "lean_forward"),
				str(g._player.control_enabled), str(g._player.on_ground),
				chassis.angular_velocity, chassis.rotation,
			])
	print("LEAN forward rot=%.3f" % chassis.rotation)
	Input.action_release("lean_forward")

	Input.action_press("lean_back")
	for i in range(90, 0, -1):
		await get_tree().physics_frame
		if i % 20 == 0:
			print("LEAN b i=%d axis=%.1f av=%.2f rot=%.3f" % [
				i, Input.get_axis("lean_back", "lean_forward"),
				chassis.angular_velocity, chassis.rotation,
			])
	print("LEAN back rot=%.3f" % chassis.rotation)
	Input.action_release("lean_back")
	Input.action_release("throttle")
	get_tree().quit(0)
