class_name BloodSystem
extends Node2D
## Pooled blood/spark particles plus persistent blood splat decals.

const MAX_SPLATS := 96

var _pool: Array[GPUParticles2D] = []
var _sparks: Array[GPUParticles2D] = []
var _idx := 0
var _sidx := 0
var _splats: Array[Sprite2D] = []
var _splat_idx := 0
var _splat_tex: Texture2D
var _drop_tex: Texture2D
var _spray_cd := 0.0


func _process(delta: float) -> void:
	_spray_cd = maxf(0.0, _spray_cd - delta)


func _ready() -> void:
	_splat_tex = load("res://art/ui/blood_splat.svg")
	_drop_tex = load("res://art/ui/blood_drop.svg")
	for i in 6:
		_pool.append(_make_particles(true))
	for i in 3:
		_sparks.append(_make_particles(false))
	# Reuse a fixed set of splat sprites instead of allocating/freeing nodes on
	# every hit. This keeps draw calls and memory stable during heavy gore.
	for i in MAX_SPLATS:
		var s := Sprite2D.new()
		s.texture = _splat_tex
		s.visible = false
		s.z_index = 2
		add_child(s)
		_splats.append(s)
	_prewarm.call_deferred()


func _make_particles(is_blood: bool) -> GPUParticles2D:
	var p := GPUParticles2D.new()
	p.amount = 16 if is_blood else 20
	p.lifetime = 1.15 if is_blood else 0.7
	p.one_shot = true
	p.explosiveness = 0.95
	p.fixed_fps = 30
	p.interpolate = true
	p.texture = _drop_tex
	p.emitting = false
	p.z_index = 8
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3(0, -1, 0)
	m.spread = 78.0
	m.initial_velocity_min = 120.0
	m.initial_velocity_max = 500.0
	m.gravity = Vector3(0, 1150, 0)
	m.scale_min = 0.5
	m.scale_max = 1.5
	m.color = Color(0.55, 0.06, 0.06) if is_blood else Color(1.0, 0.55, 0.18)
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = 7.0
	p.process_material = m
	add_child(p)
	return p


func spray(pos: Vector2, dir: Vector2, strength := 1.0, force := false) -> void:
	if not Global.data.gore or (_spray_cd > 0.0 and not force):
		return
	_spray_cd = 0.08
	var p := _pool[_idx % _pool.size()]
	_idx += 1
	p.global_position = pos
	var m := p.process_material as ParticleProcessMaterial
	m.direction = Vector3(dir.x, dir.y, 0)
	m.initial_velocity_min = 90.0 * strength
	m.initial_velocity_max = 520.0 * strength
	p.restart()
	p.emitting = true


func add_splat(pos: Vector2) -> void:
	if not Global.data.gore:
		return
	var s: Sprite2D = _splats[_splat_idx % _splats.size()]
	_splat_idx += 1
	s.global_position = pos + Vector2(randf_range(-7, 7), randf_range(-7, 7))
	s.rotation = randf() * TAU
	s.scale = Vector2.ONE * randf_range(0.25, 0.8)
	s.modulate = Color(1, 1, 1, randf_range(0.5, 0.92))
	s.visible = true


func _prewarm() -> void:
	# Compile the particle shaders during level load so the first hit doesn't
	# stall a frame mid-game.
	await get_tree().process_frame
	var cam := get_viewport().get_camera_2d()
	var at := cam.get_screen_center_position() if cam != null else Vector2.ZERO
	var warm: Array[GPUParticles2D] = []
	if not _pool.is_empty():
		warm.append(_pool[0])
	if not _sparks.is_empty():
		warm.append(_sparks[0])
	for p in warm:
		p.global_position = at
		p.modulate.a = 0.0
		p.emitting = true
	await get_tree().process_frame
	await get_tree().process_frame
	for p in warm:
		p.emitting = false
		p.modulate.a = 1.0


func explode(pos: Vector2) -> void:
	var p := _sparks[_sidx % _sparks.size()]
	_sidx += 1
	p.global_position = pos
	var m := p.process_material as ParticleProcessMaterial
	m.initial_velocity_min = 220.0
	m.initial_velocity_max = 950.0
	p.restart()
	p.emitting = true


func clear() -> void:
	for s in _splats:
		s.visible = false
	_splat_idx = 0


func visible_splats() -> int:
	var n := 0
	for s in _splats:
		if s.visible:
			n += 1
	return n


func active_particles() -> int:
	var n := 0
	for p in _pool:
		if p.emitting:
			n += 1
	for p in _sparks:
		if p.emitting:
			n += 1
	return n
