extends Node
## Renders each level (and the main menu) to PNG for visual review.
## Run: Godot --path . res://tests/shots.tscn

const OUT_DIR := "res://tests/out"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	await get_tree().process_frame
	await _shot_main_menu()
	for id in range(1, Global.LEVELS.size() + 1):
		await _shot_level(id)
	get_tree().quit(0)


func _shot_main_menu() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate()
	add_child(m)
	for i in 8:
		await get_tree().process_frame
	await _save("menu")
	m.queue_free()
	await get_tree().process_frame


func _shot_level(id: int) -> void:
	var g: Node = load("res://scenes/game.tscn").instantiate()
	g.level_id = id
	add_child(g)
	for i in 10:
		await get_tree().process_frame
	# let the vehicle settle & the camera frame the scene
	for i in 90:
		await get_tree().physics_frame
	await _save("level_%02d" % id)
	g.queue_free()
	await get_tree().process_frame


func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := "%s/%s.png" % [OUT_DIR, name]
	var err := img.save_png(path)
	print("shot %s -> %s (%dx%d)" % [name, path, img.get_width(), img.get_height()])
	if err != OK:
		printerr("failed to save ", path)
