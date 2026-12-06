extends Node
## Renders the level-select screen for layout review.
## Godot --path . --resolution 1280x720 res://tests/menu_shot.tscn

func _ready() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	for i in 4:
		await get_tree().process_frame
	main.show_levels()
	for i in 8:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://tests/out/level_select.png")
	print("saved level_select.png")
	get_tree().quit(0)
