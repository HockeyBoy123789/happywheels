class_name LevelBackground
extends ParallaxBackground
## Three-layer parallax backdrop using the theme's generated SVG art.

const WIDTH := 4096.0


func build(theme: String) -> void:
	scroll_ignore_camera_zoom = true
	var layers := [
		{"name": "%s_sky" % theme, "scale": 0.02},
		{"name": "%s_far" % theme, "scale": 0.16},
		{"name": "%s_mid" % theme, "scale": 0.34},
	]
	for def in layers:
		var layer := ParallaxLayer.new()
		layer.motion_scale = Vector2(float(def.scale), 1.0)
		layer.motion_mirroring = Vector2(WIDTH, 0)
		var spr := Sprite2D.new()
		var path := "res://art/backgrounds/%s.svg" % def.name
		if ResourceLoader.exists(path):
			spr.texture = load(path)
		spr.centered = false
		spr.position = Vector2.ZERO
		layer.add_child(spr)
		add_child(layer)
