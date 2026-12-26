class_name Pod
extends Node3D
## A fuel pod. After `burst` its shells fly apart around an explosion.

const LIFE := 4.0
var broken := false
var _age := 0.0
var _pieces: Array[Dictionary]
var _puffs: Array[Dictionary]
var _sparks: MultiMeshInstance3D
var _spark_ways: Array[Vector3]
var _wave: MeshInstance3D
var _light: OmniLight3D
var _spin := Vector3(0.21, 0.35, 0.1)
var _model := PixelModel.load_model("pod")


func _init() -> void:
	add_child(_model)


func burst(from: Vector3) -> void:
	if broken:
		return
	broken = true
	var random := RandomNumberGenerator.new()
	random.seed = 5
	var push := (global_position - from).normalized() * 1.6
	for part: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		var out := part.global_transform.origin - global_position
		if part.name == "Pod":
			out = Vector3.ZERO
		_pieces.append({
			node = part,
			way = out.normalized() * random.randf_range(2.2, 5.5) + push + _some(random) * 1.2,
			spin = _some(random).normalized() * random.randf_range(1.5, 5.0),
		})
		var place := part.global_transform
		part.get_parent().remove_child.call_deferred(part)
		add_child.call_deferred(part)
		part.set_deferred("global_transform", place)

	var ball := SphereMesh.new()
	ball.radial_segments = 40
	ball.rings = 24
	var material := ShaderMaterial.new()
	material.shader = preload("res://game/puff.gdshader")
	for name in ["fire", "ember"]:
		material.set_shader_parameter(name, Palette.ramp(name))
	material.set_shader_parameter("smoke", Palette.ramp("coal"))
	material.set_shader_parameter("sun", Space.SUN)
	for i in 16:
		var puff := MeshInstance3D.new()
		puff.mesh = ball
		puff.material_override = material
		puff.set_instance_shader_parameter("seed", random.randf() * 9.0)
		puff.scale = Vector3.ONE * 0.01
		add_child(puff)
		var core := i < 5
		_puffs.append({
			node = puff,
			way = _some(random).normalized() * (1.9 if core else random.randf_range(3.0, 7.5)) + push,
			size = random.randf_range(3.6, 4.8) if core else random.randf_range(1.2, 2.8),
			late = 0.0 if core else random.randf_range(0.0, 0.25),
			life = random.randf_range(1.7, 2.6) if core else random.randf_range(0.9, 1.9),
		})

	var streak := BoxMesh.new()
	streak.size = Vector3(1, 1, 1)
	_sparks = MultiMeshInstance3D.new()
	_sparks.multimesh = MultiMesh.new()
	_sparks.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_sparks.multimesh.mesh = streak
	_sparks.multimesh.instance_count = 46
	_sparks.material_override = PixelModel.material("fire-glow")
	_sparks.custom_aabb = AABB(-Vector3.ONE * 60, Vector3.ONE * 120)
	add_child(_sparks)
	for i in 46:
		_spark_ways.append(_some(random).normalized() * random.randf_range(7.0, 24.0) + push)

	var plane := QuadMesh.new()
	plane.size = Vector2(26, 26)
	_wave = MeshInstance3D.new()
	_wave.mesh = plane
	_wave.material_override = ShaderMaterial.new()
	_wave.material_override.shader = preload("res://game/wave.gdshader")
	_wave.material_override.set_shader_parameter("ramp", Palette.ramp("ember"))
	add_child(_wave)
	_wave.global_basis = Basis.looking_at(Vector3(0.25, 1, 0.15).normalized(), Vector3.RIGHT)

	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.55, 0.12)
	_light.omni_range = 26.0
	_light.omni_attenuation = 0.7
	add_child(_light)
	_grow()


func _some(random: RandomNumberGenerator) -> Vector3:
	return Vector3(random.randfn(), random.randfn(), random.randfn())


func _process(delta: float) -> void:
	if not broken:
		_model.rotation += _spin * delta
		return
	_age += delta
	if _age > LIFE:
		queue_free()
		return
	for piece in _pieces:
		piece.node.position += piece.way * delta
		piece.node.rotate(piece.spin.normalized(), piece.spin.length() * delta)
		piece.node.scale = Vector3.ONE * smoothstep(LIFE, LIFE - 0.8, _age)
	_grow()


func _grow() -> void:
	for puff in _puffs:
		var t := clampf((_age - puff.late) / puff.life, 0.0, 1.0)
		var node: MeshInstance3D = puff.node
		node.visible = t < 1.0 and _age >= puff.late
		node.position = puff.way * (1.0 - exp(-2.2 * t * puff.life)) / 2.2
		node.scale = Vector3.ONE * maxf(puff.size * (0.35 + 0.65 * (1.0 - pow(1.0 - t, 4.0))), 0.01)
		node.set_instance_shader_parameter("age", t)
	for i in _spark_ways.size():
		var way := _spark_ways[i]
		var fade := 1.0 - _age / (0.7 + 0.9 * fmod(i * 0.618, 1.0))
		var at := way * (1.0 - exp(-1.7 * _age)) / 1.7
		var long := maxf(way.length() * exp(-1.7 * _age) * 0.09, 0.1)
		var frame := Basis.looking_at(way).scaled_local(Vector3(0.11, 0.11, long) if fade > 0.0 else Vector3.ZERO)
		_sparks.multimesh.set_instance_transform(i, Transform3D(frame, at))
	_wave.visible = _age < 0.9
	_wave.set_instance_shader_parameter("age", clampf(_age / 0.9, 0.0, 1.0))
	_light.light_energy = 9.0 * exp(-_age * 2.6) * (0.85 + 0.15 * sin(floorf(_age * 15.0) * 2.4))
