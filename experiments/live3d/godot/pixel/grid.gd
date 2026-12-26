class_name PixelGrid
## Moves and turns things in steps that fit the pixels of the small picture. Only for a camera without
## perspective: there, a thing that slides by whole pixels keeps every pixel that it has.

static var on := false
static var frame := Basis()        # right, up and towards the viewer of the camera
static var pixel := 0.1            # metres


static func place(p: Vector3) -> Vector3:
	if not on:
		return p
	var seen := frame.inverse() * p
	return frame * Vector3(snappedf(seen.x, pixel), snappedf(seen.y, pixel), seen.z)


## For things that move by themselves. They wait until they are a whole pixel behind, and then go sideways and
## upwards at once. Rounding both by themselves would make a slanted line jump to and fro.
static func slide(shown: Vector3, wanted: Vector3) -> Vector3:
	var by := frame.inverse() * (wanted - shown)
	return shown if on and Vector2(by.x, by.y).length() < pixel else place(wanted)


## What a turn can't show in less than two pixels at the rim, it leaves out. A slow turn then looks like drawn
## frames, and every step redraws the whole thing at once instead of a few pixels here and there.
static func angle(a: float, radius: float) -> float:
	return snappedf(a, 2.0 * pixel / radius) if on else a


static func turn(shown: Basis, wanted: Basis, radius: float) -> Basis:
	var by := shown.get_rotation_quaternion().angle_to(wanted.get_rotation_quaternion())
	return shown if on and by < 2.0 * pixel / radius else wanted
