extends Node
## Renders gameplay scenarios for review.
## Godot --path . res://tests/scenario.tscn -- death|win|high|eject

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var mode := str(args[0]) if args.size() > 0 else "death"
	var lid := int(args[1]) if args.size() > 1 else 1
	var g: Node = load("res://scenes/game.tscn").instantiate()
	g.level_id = lid
	add_child(g)
	for i in 12:
		await get_tree().process_frame

	match mode:
		"win":
			g._on_finish()
		"idle":
			for i in 20:
				await get_tree().process_frame
		"ride":
			Input.action_press("throttle")
			for i in 150:
				await get_tree().physics_frame
			Input.action_release("throttle")
			for i in 12:
				await get_tree().process_frame
		"high":
			var offset := Vector2(0, -800)
			g._player.chassis.global_position += offset
			g._player.chassis.linear_velocity = Vector2.ZERO
			for part in g._player.rider.parts.values():
				part.global_position += offset
				part.linear_velocity = Vector2.ZERO
			for i in 24:
				await get_tree().process_frame
			print("HIGH player_y=%.0f cam_y=%.0f zoom=%.2f ground_y=%.0f" % [
				g._player.chassis.global_position.y,
				g._camera.global_position.y,
				g._camera.zoom.y,
				g._camera.ground_y
			])
		"eject":
			Input.action_press("throttle")
			for i in 150:
				await get_tree().physics_frame
			Input.action_release("throttle")
			g._player.eject_rider()
			for i in 30:
				await get_tree().process_frame
		_:
			g._player.kill_rider("tested gravity")
			for i in 50:
				await get_tree().process_frame

	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var out := "res://tests/out/scenario_%s_%d.png" % [mode, lid]
	img.save_png(out)
	print("saved " + out)
	get_tree().quit(0)
