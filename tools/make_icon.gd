extends SceneTree
## Renders art/ui/icon.svg to a 1024×1024 PNG for macOS .icns generation.
## Usage: Godot --headless --path . --script tools/make_icon.gd

func _init() -> void:
	var svg := FileAccess.get_file_as_string("res://art/ui/icon.svg")
	var img := Image.new()
	var err := img.load_svg_from_string(svg, 8.0)
	if err != OK:
		printerr("failed to rasterize icon: ", err)
		quit(1)
		return
	img.save_png("res://build/icon_1024.png")
	print("wrote build/icon_1024.png (%dx%d)" % [img.get_width(), img.get_height()])
	quit(0)
