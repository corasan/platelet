class_name Ship
extends Node3D
## The gunship: engines that swivel, wings that fold, a turret that follows a target.

var throttle := 0.6
var steer := 0.0          # -1 to 1, swivels the engines
var fold := 0.0           # 0 spread, 1 folded up
var target := Vector3.INF
var heading := Basis()    # the true one. What you see turns in steps of whole pixels

var _wings: Array[Node3D]
var _engines: Array[Node3D]
var _plumes: Array[MeshInstance3D]
var _light := OmniLight3D.new()
var _turret: Node3D
var _guns: Node3D
var _dish: Node3D
var _dish_turn := 0.0


func _init() -> void:
	var model := PixelModel.load_model("ship")
	add_child(model)
	for side in ["L", "R"]:
		_wings.append(model.find_child("Wing" + side))
		var engine: Node3D = model.find_child("Engine" + side)
		_engines.append(engine)
		_plumes.append(_plume(engine, 0.36, 3.6))
	_turret = model.find_child("Turret")
	_guns = model.find_child("Guns")
	_dish = model.find_child("Dish")
	# The engines light the tail. It is a cold light, so the shader paints it with the ramp `frost`.
	_light.light_color = Color(0.1, 0.6, 1.0)
	_light.omni_range = 3.6
	_light.position = Vector3(0, 0.7, 5.0)
	add_child(_light)


func _plume(engine: Node3D, radius: float, length: float) -> MeshInstance3D:
	var cone := CylinderMesh.new()
	cone.top_radius = radius
	cone.bottom_radius = 0.02
	cone.height = 1.0
	cone.radial_segments = 12
	cone.rings = 14
	cone.cap_top = false
	var out := MeshInstance3D.new()
	out.mesh = cone
	out.material_override = ShaderMaterial.new()
	out.material_override.shader = preload("res://game/plume.gdshader")
	out.material_override.set_shader_parameter("ramp", Palette.ramp("plasma"))
	out.set_instance_shader_parameter("seed", float(engine.get_index()))
	out.rotation.x = -PI / 2
	out.scale = Vector3(1, length, 1)
	out.position.z = 0.36 + length / 2
	engine.add_child(out)
	return out


func _process(delta: float) -> void:
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		_wings[i].rotation.z = side * lerpf(-0.06, 0.62, fold)
		_engines[i].rotation.y = -steer * 0.3
		_engines[i].rotation.x = side * steer * 0.16
		_plumes[i].set_instance_shader_parameter("power", 0.25 + throttle * 0.85)
	_light.light_energy = 0.3 + throttle * 0.6
	_dish_turn += delta * 1.8
	_dish.rotation.y = PixelGrid.angle(_dish_turn, 0.35)
	if target.is_finite():
		var to := _turret.get_parent_node_3d().global_transform.affine_inverse() * target - _turret.position
		_turret.rotation.y = lerp_angle(_turret.rotation.y, atan2(-to.x, -to.z), 1.0 - exp(-delta * 6.0))
		_guns.rotation.x = clampf(atan2(to.y, Vector2(to.x, to.z).length()), 0.0, 0.7)


func muzzle(i: int) -> Vector3:
	return _guns.global_transform * Vector3(-0.32 if i % 2 else 0.32, 0, -1.4)


## Points the ship along `way` and leans it into its turn.
func fly(way: Vector3, lean: float) -> void:
	heading = Basis.looking_at(way, Vector3.UP) * Basis(Vector3.BACK, lean)


func present(place: Vector3) -> void:
	position = PixelGrid.slide(position, place)
	basis = PixelGrid.turn(basis, heading, 5.5)
