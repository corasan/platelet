extends Node
## Measures how much thin and detailed things shimmer while they move slowly.
##   godot --fixed-fps 25 res://tools/shimmer.tscn -- test=turn with=block,wire,hold,grid
## `test` is pan (the camera slides past the station), turn (the ship turns on the spot), drift (the ship slides)
## or deep (a camera with perspective circles the station). `with` names the cures, and none is the simple way.
## With out=NAME it also saves the frames and a map of where it flickered.

const FRAMES := 50
const WARM_UP := 3
var _ask := { test = "turn", with = "block,wire,hold,grid", out = "" }
var _space := Space.new()
var _frame := 0
var _last: Array[Dictionary]
var _shining := {}
var _flips := 0
var _changes := 0
var _shown := 0
var _map := PackedInt32Array()


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		_ask[a.get_slice("=", 0)] = a.get_slice("=", 1)
	add_child(_space)
	_space._help.hide()
	_space.set_process(false)
	Engine.time_scale = 0.4  # for the parts of the station, so that nothing moves more than a quarter of a pixel in a frame
	var cures: PackedStringArray = _ask.with.split(",")
	_space.set_look(Space.Look.STILL if "block" in cures else Space.Look.SIMPLE)
	_space.grid = "grid" in cures
	_space._effect.flags &= ~(Pixelate.SKY | Pixelate.HALO | Pixelate.HOLD)
	if "hold" in cures:
		_space._effect.flags |= Pixelate.HOLD
	RenderingServer.global_shader_parameter_set("least_wire", 1.05 if "wire" in cures else 0.0)
	_space._planet.hide()
	# An engine flickers on purpose.
	_space._ship._light.hide()
	for plume in _space._ship._plumes:
		plume.hide()
	for name in ["plasma", "fire", "lamp", "alarm"]:
		for i in 6:
			_shining[Palette.colors[Palette.ramp(name) * 6 + i].to_rgba32() >> 8] = true
	_map.resize(Space.SMALL.x * Space.SMALL.y)
	RenderingServer.frame_post_draw.connect(_take)


func _process(delta: float) -> void:
	_space.time += delta
	var t := _frame / 25.0
	var ship := _space._ship
	_space._place = Vector3(0, 0, 400)
	_space.view = Space.View.FLAT
	match _ask.test:
		"pan":
			_space.high = 36.0
			_space._eye = Space.ground(Vector3(t * 0.5, t * 0.3, 0))
		"turn":
			_space.high = 15.0
			_space._ahead = Vector3.ZERO
			ship.heading = Basis(Vector3.UP, 0.4 + t * 0.07) * Basis(Vector3.RIGHT, 0.05 * sin(t * 1.5))
		"drift":
			_space.high = 15.0
			_space._eye = _space._place
			_space._place += Space.ground(Vector3(t * 0.24, t * 0.16, 0))
			ship.heading = Basis(Vector3.UP, 1.0)
		"deep":
			_space.view = Space.View.DEEP
			_space._camera.projection = Camera3D.PROJECTION_PERSPECTIVE
			_space._camera.fov = 48.0
			_space._camera.position = Vector3(sin(t * 0.02), 0.42, cos(t * 0.02)) * 34.0
			_space._camera.look_at(Vector3.ZERO)
	_space.present()


func _take() -> void:
	_frame += 1
	if _frame <= WARM_UP:
		return
	var picture := _space._screen.get_texture().get_image()
	picture.resize(Space.SMALL.x, Space.SMALL.y, Image.INTERPOLATE_NEAREST)
	picture.convert(Image.FORMAT_RGB8)
	if _ask.out:
		picture.save_png("%s_%04d.png" % [_ask.out, _frame - WARM_UP])
	var seen := _space._camera.position * _space._camera.basis * Space.SHOWN.y / _space.high
	_count({ data = picture.get_data(), at = Vector2i(roundi(seen.x), roundi(-seen.y)) if _space.grid and _space.view == Space.View.FLAT else Vector2i.ZERO })
	if _frame < FRAMES + WARM_UP:
		return
	RenderingServer.frame_post_draw.disconnect(_take)
	print("%s with %s: %.2f of 1000 pixels flicker in each frame, %.0f change" % [_ask.test, _ask.with, 1000.0 * _flips / _shown, 1000.0 * _changes / _shown])
	if _ask.out:
		var map := Image.create_empty(Space.SMALL.x, Space.SMALL.y, false, Image.FORMAT_RGB8)
		for i in _map.size():
			map.set_pixel(i % Space.SMALL.x, i / Space.SMALL.x, Color(_map[i] / 8.0, 0, 0))
		map.save_png(_ask.out + "_map.png")
	get_tree().quit()


## A flicker is a pixel that changes and gets its old color back within three frames. Things here move by about
## a quarter of a pixel in a frame, so even a thin bar that passes by stays longer than that. Lights are left
## out, because they flicker on purpose. When the camera moves by whole pixels, the pictures are laid over each
## other again first, as the eye does.
func _count(now: Dictionary) -> void:
	_last.append(now)
	if _last.size() < 5:
		return
	var wide := Space.SMALL.x
	var empty := Palette.colors[Palette.ramp("void") * 6].to_rgba32() >> 8
	var rows: Array[PackedByteArray] = []
	var moved: Array[int] = []
	for k in 5:
		rows.append(_last[k].data)
		var by: Vector2i = _last[0].at - _last[k].at
		moved.append((by.y * wide + by.x) * 3)
	for y in range(6, Space.SMALL.y - 6):
		for x in range(6, wide - 6):
			var i := (y * wide + x) * 3
			var old := _color(rows[0], i)
			var new := _color(rows[1], i + moved[1])
			if new != empty:
				_shown += 1
			if old != new:
				_changes += 1
			if old == new or _shining.has(old) or _shining.has(new):
				continue
			for k in [2, 3, 4]:
				if _color(rows[k], i + moved[k]) == old:
					_flips += 1
					_map[i / 3] += 1
					break
	_last.remove_at(0)


func _color(row: PackedByteArray, i: int) -> int:
	return row[i] << 16 | row[i + 1] << 8 | row[i + 2]
