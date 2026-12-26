class_name Pixelate
extends CompositorEffect
## Runs pixelate.glsl after the 3D scene is drawn and before the picture is shown.
##
## The scene is drawn `block` times as wide and as high as the small picture. This effect makes one pixel of
## every block and writes it back over the whole block, so the picture can be shown without any filter.

const LINES := 1
const HOLD := 2
const SKY := 4
const HALO := 8
const TINT := 16
const SMOOTH := 32
const RAMPS := 32
const RGBA16 := RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT
const RGBA32 := RenderingDevice.DATA_FORMAT_R32G32B32A32_SFLOAT

var small := Vector2i(480, 270)
var block := 4
var flags := LINES | HOLD | SKY | HALO | TINT
var sky := Vector2.ZERO
var gas := Vector2.ZERO
var line := 1.0
var hold := 0.32
var calm := 0.25

var _rd: RenderingDevice
var _shader: RID
var _pipeline: RID
var _settings: RID
var _sampler: RID
var _odd := false
var _colors: PackedFloat32Array
var _ramps: PackedInt32Array


func _init() -> void:
	effect_callback_type = EFFECT_CALLBACK_TYPE_POST_TRANSPARENT
	needs_motion_vectors = true
	needs_normal_roughness = true
	_read_palette()
	RenderingServer.call_on_render_thread(_start)


func _read_palette() -> void:
	const KINDS := {"fire": 1, "lamp": 1, "plasma": 2, "alarm": 3, "dusk": 4}  # see `colors` in pixelate.glsl
	_colors.resize(RAMPS * Palette.STEPS * 4)
	for i in Palette.colors.size():
		var c := Palette.colors[i].srgb_to_linear()
		var kind: int = KINDS.get(Palette.names[i / Palette.STEPS], 0)
		for k in 4:
			_colors[i * 4 + k] = [c.r, c.g, c.b, float(kind)][k]
	for name in ["void", "hull", "ember", "frost", "ember", "frost", "alarm", "void"]:
		_ramps.append(Palette.ramp(name))


func _start() -> void:
	_rd = RenderingServer.get_rendering_device()
	var file: RDShaderFile = load("res://pixel/pixelate.glsl")
	_shader = _rd.shader_create_from_spirv(file.get_spirv())
	_pipeline = _rd.compute_pipeline_create(_shader)
	_settings = _rd.uniform_buffer_create(_pack(Projection()).size())
	_sampler = _rd.sampler_create(RDSamplerState.new())


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _rd:
		for rid in [_shader, _settings, _sampler]:  # the pipeline goes with its shader
			if rid.is_valid():
				_rd.free_rid(rid)


func _pack(unproject: Projection) -> PackedByteArray:
	var f := PackedFloat32Array()
	for column in 4:
		for row in 4:
			f.append(unproject[column][row])
	var out := f.to_byte_array()
	out.append_array(PackedInt32Array([small.x, small.y, block, flags]).to_byte_array())
	out.append_array(PackedFloat32Array([sky.x, sky.y, gas.x, gas.y, calm, 0.0, line, hold]).to_byte_array())
	out.append_array(_ramps.to_byte_array())
	out.append_array(_colors.to_byte_array())
	return out


func _image(kind: int, binding: int, texture: RID) -> RDUniform:
	var u := RDUniform.new()
	u.uniform_type = kind as RenderingDevice.UniformType
	u.binding = binding
	if kind == RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE:
		u.add_id(_sampler)
	u.add_id(texture)
	return u


func _render_callback(_type: int, data: RenderData) -> void:
	var buffers := data.get_render_scene_buffers() as RenderSceneBuffersRD
	if not _rd or not buffers or buffers.get_internal_size() != small * block:
		return
	const OWN := &"pixelate"
	const USE := RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT
	var own := {}
	for name in ["votes", "normals", "moves", "state_a", "state_b", "halo_a", "halo_b"]:
		own[name] = buffers.create_texture(OWN, name, RGBA32 if name in ["votes", "state_a", "state_b"] else RGBA16, USE,
				RenderingDevice.TEXTURE_SAMPLES_1, small, 1, 1, true, false)

	var projection := data.get_render_scene_data().get_cam_projection()
	var settings := _pack((Projection.create_depth_correction(true) * projection).inverse())
	_rd.buffer_update(_settings, 0, settings.size(), settings)
	_odd = not _odd
	const IMAGE := RenderingDevice.UNIFORM_TYPE_IMAGE
	const TEXTURE := RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE
	var set_ := UniformSetCacheRD.get_cache(_shader, 0, [
		_image(RenderingDevice.UNIFORM_TYPE_UNIFORM_BUFFER, 0, _settings),
		_image(IMAGE, 1, buffers.get_color_layer(0)),
		_image(TEXTURE, 2, buffers.get_depth_layer(0)),
		_image(TEXTURE, 3, buffers.get_texture(&"forward_clustered", &"normal_roughness")),
		_image(TEXTURE, 4, buffers.get_velocity_layer(0)),
		_image(IMAGE, 5, own.votes),
		_image(IMAGE, 6, own.normals),
		_image(IMAGE, 7, own.moves),
		_image(IMAGE, 8, own.state_a if _odd else own.state_b),
		_image(IMAGE, 9, own.state_b if _odd else own.state_a),
		_image(IMAGE, 10, own.halo_a),
		_image(IMAGE, 11, own.halo_b),
	])
	var list := _rd.compute_list_begin()
	_rd.compute_list_bind_compute_pipeline(list, _pipeline)
	_rd.compute_list_bind_uniform_set(list, set_, 0)
	for step in [[0, 0], [1, 0], [2, 0], [2, 1], [3, 0]]:
		var push := PackedInt32Array([step[0], step[1], 0, 0]).to_byte_array()
		_rd.compute_list_set_push_constant(list, push, push.size())
		_rd.compute_list_dispatch(list, ceili(small.x / 8.0), ceili(small.y / 8.0), 1)
		_rd.compute_list_add_barrier(list)
	_rd.compute_list_end()
