class_name Palette
## The ramps that `platelet palette` writes: six colors each, dark to light.

const STEPS := 6
static var names: PackedStringArray
static var colors: PackedColorArray


static func read(path: String) -> void:
	var ramps: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path)).ramps
	names = PackedStringArray(ramps.keys())
	colors.clear()
	for name in names:
		for c in ramps[name]:
			colors.append(Color.html(c))


static func ramp(name: String) -> int:
	var i := names.find(name)
	assert(i >= 0, "The style has no ramp '%s'" % name)
	return i
