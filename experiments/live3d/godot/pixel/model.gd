class_name PixelModel
## Loads a model from Blender and gives its parts the materials that their names ask for: "hull", "coal-wire", "lamp-glow".

const SHINE := {"glass": 4.5, "gold": 2.4, "solar": 2.2, "plate": 0.6, "hull": 0.4}
const HALO := {"plasma": 1.5, "fire": 1.4, "alarm": 1.0, "lamp": 0.25}
static var _made := {}


static func load_model(name: String) -> Node3D:
	var root: Node3D = load("res://models/%s.glb" % name).instantiate()
	var skin: Texture2D = load("res://models/%s.png" % name)
	for mesh: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.mesh.get_surface_count():
			mesh.set_surface_override_material(i, material(mesh.mesh.surface_get_material(i).resource_name, skin))
	return root


static func material(name: String, skin: Texture2D = null) -> ShaderMaterial:
	var key := [name, skin]
	if _made.has(key):
		return _made[key]
	var m := ShaderMaterial.new()
	var ramp := name.get_slice("-", 0)
	var kind := name.get_slice("-", 1) if "-" in name else "paint"
	m.shader = load("res://pixel/%s.gdshader" % kind)
	m.set_shader_parameter("ramp", Palette.ramp(ramp))
	match kind:
		"paint":
			m.set_shader_parameter("shine", SHINE.get(ramp, 0.0))
			m.set_shader_parameter("skin", skin)
			m.set_shader_parameter("has_skin", skin != null)
		"glow":
			m.set_shader_parameter("halo", HALO.get(ramp, 1.0))
			m.set_shader_parameter("blink", 1.6 if ramp == "alarm" else 0.0)
	_made[key] = m
	return m
