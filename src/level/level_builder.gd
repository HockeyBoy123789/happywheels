class_name LevelBuilder
extends Node2D
## Turns a JSON level description into collision, terrain visuals, hazards and props.

signal finished

const BOTTOM := 1600.0

var level_data: Dictionary = {}
var width := 8000.0
var spawn := Vector2(180, 620)
var finish_pos := Vector2(7000, 620)
var _materials: Dictionary = {}

const TOP_COLORS := {
	"asphalt": Color("8a929c"),
	"dirt": Color("b08a63"),
	"concrete": Color("c2c6ca"),
	"sewer": Color("9db08a"),
	"metal": Color("b0bcc8"),
	"wood": Color("cfa273"),
}


func build(data: Dictionary) -> Dictionary:
	level_data = data
	spawn = _v(data.get("spawn", [180, 620]))
	finish_pos = _v(data.get("finish", [7000, 620]))
	width = finish_pos.x + 700.0
	for g in data.get("grounds", []):
		for p in g:
			width = maxf(width, float(p[0]) + 500.0)
	for p in data.get("platforms", []):
		var pts: Array = p.get("points", p.get("poly", []))
		for q in pts:
			width = maxf(width, float(q[0]) + 500.0)

	for g in data.get("grounds", []):
		_build_ground(g)
	for p in data.get("platforms", []):
		var pts: Array = p.get("points", p.get("poly", []))
		_build_poly(_vecs(pts), str(p.get("mat", data.get("ground_mat", "concrete"))), false)
	for liquid in data.get("liquids", []):
		_build_liquid(liquid)
	for h in data.get("hazards", []):
		_add_hazard(h)
	for s in data.get("signs", []):
		_add_sign(s)

	var fg := FinishGate.new()
	fg.cfg = {"x": finish_pos.x, "y": finish_pos.y}
	add_child(fg)
	fg.reached.connect(_on_finish)

	var kz := Killzone.new()
	kz.cfg = {"x": width * 0.5, "y": 1750.0, "w": width + 2000.0, "h": 500.0}
	add_child(kz)

	return {"spawn": spawn, "width": width, "finish": finish_pos}


func _build_ground(points_arr: Array) -> void:
	var pts := _vecs(points_arr)
	if pts.size() < 2:
		return
	# Add a short landing ramp to the left edge of main ground sections. Without
	# it a bike that just clears a gap can catch its rear wheel on the vertical
	# lip and get stuck there, which feels like the game cheating.
	if pts[0].y < 900.0:
		pts.insert(0, Vector2(pts[0].x - 64.0, pts[0].y + 30.0))
	# If a main section ends on an upward ramp, give it a short flat launch lip.
	# Otherwise the bike's frame can snag on the take-off edge and balance there.
	var n := pts.size()
	if n >= 2 and pts[n - 1].y < pts[n - 2].y - 4.0:
		pts.append(Vector2(pts[n - 1].x + 70.0, pts[n - 1].y))
	var poly := pts.duplicate()
	poly.append(Vector2(pts[pts.size() - 1].x, BOTTOM))
	poly.append(Vector2(pts[0].x, BOTTOM))
	_build_poly(poly, str(level_data.get("ground_mat", "asphalt")), true)


func _build_poly(pts: Array[Vector2], mat: String, _is_ground: bool) -> void:
	if pts.size() < 3:
		return
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	var col := CollisionPolygon2D.new()
	col.polygon = PackedVector2Array(pts)
	body.add_child(col)

	var poly := Polygon2D.new()
	poly.polygon = PackedVector2Array(pts)
	poly.uv = PackedVector2Array(pts)
	poly.color = Color.WHITE
	poly.material = _mat(mat)
	poly.z_index = 0
	add_child(poly)

	var line := Line2D.new()
	var lp := pts.duplicate()
	lp.append(pts[0])
	line.points = PackedVector2Array(lp)
	line.width = 4.0
	line.default_color = Color("121419")
	line.joint_mode = Line2D.LINE_JOINT_ROUND
	line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	line.end_cap_mode = Line2D.LINE_CAP_ROUND
	line.z_index = 1
	add_child(line)

	var area := _signed_area(pts)
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		var d := b - a
		if d.length() < 1.0:
			continue
		var n := Vector2(d.y, -d.x).normalized()
		if area < 0.0:
			n = -n
		if n.y < -0.55:
			var tl := Line2D.new()
			tl.points = PackedVector2Array([a, b])
			tl.width = 9.0
			tl.default_color = TOP_COLORS.get(mat, Color("6b7078"))
			tl.z_index = 2
			add_child(tl)


func _build_liquid(cfg: Dictionary) -> void:
	var x := float(cfg.get("x", 0))
	var y := float(cfg.get("y", 0))
	var w := float(cfg.get("w", 400))
	var h := float(cfg.get("h", 300))
	var color := Color(str(cfg.get("color", "3f7a34")))
	color.a = float(cfg.get("alpha", 0.62))
	var poly := Polygon2D.new()
	poly.polygon = PackedVector2Array([
		Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h)
	])
	poly.color = color
	poly.z_index = 1
	add_child(poly)
	var surf := Line2D.new()
	surf.points = PackedVector2Array([Vector2(x, y), Vector2(x + w, y)])
	surf.width = 6.0
	surf.default_color = color.lightened(0.35)
	surf.z_index = 2
	add_child(surf)
	var kz := Killzone.new()
	kz.cfg = {"x": x + w * 0.5, "y": y + h * 0.5, "w": w, "h": h}
	add_child(kz)


func _add_hazard(h: Dictionary) -> void:
	var t := str(h.get("type", ""))
	var n: Node = null
	match t:
		"spikes": n = Spikes.new()
		"saw": n = Saw.new()
		"crusher": n = Crusher.new()
		"cannon": n = Cannon.new()
		"mine": n = Mine.new()
		"crate": n = Crate.new()
		"barrel": n = Barrel.new()
		"platform": n = MovingPlatform.new()
		_:
			push_warning("Unknown hazard type: " + t)
			return
	n.cfg = h
	add_child(n)


func _add_sign(s: Dictionary) -> void:
	var l := UIKit.label(str(s.get("text", "")), int(s.get("size", 26)), Color("e9e3d5"))
	l.position = _v(s.get("pos", [0, 0]))
	l.z_index = 3
	l.add_theme_constant_override("outline_size", 8)
	add_child(l)


func _mat(mat: String) -> ShaderMaterial:
	if _materials.has(mat):
		return _materials[mat]
	var m := ShaderMaterial.new()
	m.shader = load("res://src/level/terrain.gdshader")
	var path := "res://art/terrain/%s.svg" % mat
	if ResourceLoader.exists(path):
		m.set_shader_parameter("tex", load(path))
	else:
		m.set_shader_parameter("tex", load("res://art/terrain/concrete.svg"))
	m.set_shader_parameter("tile_scale", 256.0)
	m.set_shader_parameter("tint", Color(1, 1, 1))
	_materials[mat] = m
	return m


func _signed_area(pts: Array[Vector2]) -> float:
	var a := 0.0
	for i in pts.size():
		var p := pts[i]
		var q := pts[(i + 1) % pts.size()]
		a += p.x * q.y - q.x * p.y
	return a * 0.5


func _vecs(arr: Array) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for p in arr:
		out.append(_v(p))
	return out


func _v(p: Variant) -> Vector2:
	if p is Vector2:
		return p
	if p is Array and p.size() >= 2:
		return Vector2(float(p[0]), float(p[1]))
	return Vector2.ZERO


func _on_finish() -> void:
	finished.emit()
