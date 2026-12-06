extends Node
## Headless smoke test: builds every level, drives the vehicle, reports failures.
## Run: Godot --headless --path . res://tests/smoke.tscn

var failures: Array[String] = []


func _ready() -> void:
	await get_tree().process_frame
	for id in range(1, Global.LEVELS.size() + 1):
		await _test_level(id)
	Input.action_release("throttle")
	if failures.is_empty():
		print("SMOKE OK — all %d levels built and simulated" % Global.LEVELS.size())
		get_tree().quit(0)
	else:
		for f in failures:
			printerr("SMOKE FAIL: " + f)
		get_tree().quit(1)


func _test_level(id: int) -> void:
	var g: Node = load("res://scenes/game.tscn").instantiate()
	g.level_id = id
	add_child(g)
	await get_tree().process_frame
	await get_tree().physics_frame

	if g._player == null:
		failures.append("level %d has no player" % id)
		g.queue_free()
		return
	if g._builder == null or g.level_info.is_empty():
		failures.append("level %d failed to build" % id)
		g.queue_free()
		return

	var chassis: RigidBody2D = g._player.chassis
	var start_x := chassis.global_position.x
	var start_y := chassis.global_position.y
	var rider: Node = g._player.rider
	var part_count: int = rider.parts.size()
	if part_count < 9:
		failures.append("level %d rider has %d parts" % [id, part_count])

	Input.action_press("throttle")
	var frames := 0
	while frames < 240 and not g._player.dead:
		await get_tree().physics_frame
		frames += 1
	Input.action_release("throttle")

	var dx := chassis.global_position.x - start_x
	if not g._player.dead and dx < 40.0:
		failures.append("level %d vehicle barely moved (dx=%.1f)" % [id, dx])
	if chassis.global_position.y > start_y + 900.0:
		failures.append("level %d vehicle fell out of the world" % id)

	# Ejecting should detach the rider from the vehicle without dismembering them.
	if id == 1 and not g._player.dead:
		var before_parts: int = rider.parts.size()
		g._player.eject_rider()
		for i in 4:
			await get_tree().physics_frame
		var broken := 0
		for part in rider.parts.values():
			if part.broken:
				broken += 1
		if rider.parts.size() != before_parts or broken > 0:
			failures.append("eject dismembered rider (%d parts, %d broken)" % [rider.parts.size(), broken])

	print("  level %d '%s' ok — dx=%.0f  state=%s  parts=%d" % [
		id, Global.LEVELS[id - 1].name, dx, g.state, part_count
	])
	g.queue_free()
	await get_tree().process_frame
	await get_tree().physics_frame
