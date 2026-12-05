class_name UIKit
extends RefCounted
## Small helpers for building the UI in code (keeps .tscn files tiny).


static func label(text: String, size := 20, color := Global.COLORS.paper, font: Font = null) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_font_override("font", font if font != null else Global.font_ui)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", maxi(0, size / 10))
	return l


static func title(text: String, size := 64, color := Global.COLORS.paper) -> Label:
	var l := label(text, size, color, Global.font_title)
	l.add_theme_constant_override("outline_size", maxi(2, size / 12))
	l.add_theme_color_override("font_outline_color", Global.COLORS.ink)
	return l


static func button(text: String, size := 24, min_width := 260.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_width, 56)
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_font_override("font", Global.font_ui)
	b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(func(): Global.play_sfx("click", -9.0, randf_range(0.95, 1.05)))
	return b


static func panel(fill := Color(0.09, 0.10, 0.12, 0.92), border := Color("0e0f12"), radius := 10, border_w := 3) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 18
	sb.content_margin_bottom = 18
	p.add_theme_stylebox_override("panel", sb)
	return p


static func hsep(h := 10.0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	return c


static func vbox(sep := 10) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v


static func hbox(sep := 10) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h


static func center(node: Control) -> CenterContainer:
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.add_child(node)
	return c


static func spacer() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return c
