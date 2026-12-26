extends Node
## Saves frames of the tour, twice as large as their pixels.
##   godot --fixed-fps 25 res://tools/film.tscn -- out=/tmp/film from=0 long=24 look=3
## Every value of ASK can be set in this way.

const ASK := { out = "", from = 0.0, long = 24.0, look = 3, every = 1 }
var _ask := ASK.duplicate()
var _space := Space.new()
var _frame := 0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var name := a.get_slice("=", 0)
		assert(name in _ask, "There is no '%s'" % name)
		_ask[name] = type_convert(a.get_slice("=", 1), typeof(_ask[name]))
	_space.look = _ask.look - 1
	add_child(_space)
	_space._help.hide()
	RenderingServer.frame_post_draw.connect(_take)


func _take() -> void:
	# Frames before the wanted ones are skipped quickly, but the things in the scene still have to move.
	var wanted: bool = _space.time >= _ask.from - 0.3
	_space._screen.render_target_update_mode = SubViewport.UPDATE_ALWAYS if wanted else SubViewport.UPDATE_DISABLED
	if _space.time < _ask.from:
		return
	if _space.time > _ask.from + _ask.long:
		RenderingServer.frame_post_draw.disconnect(_take)
		get_tree().quit()
		return
	if _frame % _ask.every == 0:
		var picture := _space._screen.get_texture().get_image()
		if _space.look != Space.Look.PLAIN:
			picture.resize(Space.SMALL.x, Space.SMALL.y, Image.INTERPOLATE_NEAREST)
			picture.resize(Space.SMALL.x * 2, Space.SMALL.y * 2, Image.INTERPOLATE_NEAREST)
		else:
			picture.resize(Space.SMALL.x * 2, Space.SMALL.y * 2, Image.INTERPOLATE_BILINEAR)
		picture = picture.get_region(Rect2i(Vector2i((Vector2.ONE * Space.BORDER - _space.slide) * 2.0 + Vector2(0.5, 0.5)), Space.SHOWN * 2))
		picture.convert(Image.FORMAT_RGB8)
		picture.save_png("%s_%04d.png" % [_ask.out, _frame / _ask.every])
	_frame += 1
