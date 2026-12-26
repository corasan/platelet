class_name Space
extends Node
## The demo. It flies by itself until you take over with the arrow keys. All keys are in HELP.

const SHOWN := Vector2i(480, 270)
const BORDER := 2          # more pixels on every side, so that the picture can slide by a part of a pixel
const SMALL := SHOWN + Vector2i.ONE * 2 * BORDER
const SUN := Vector3(-0.6, 0.95, 0.55)
const CRUISE := 3.4        # you fly at this height, just above the ring
const TILT := 32.0         # the flat camera looks down by this much
const HELP := "1 plain 3D   2 pixels, the simple way   3 pixels that hold still      arrows fly   space shoot   C camera   L lines   T tour   H hide this"

enum Look { PLAIN, SIMPLE, STILL }
enum View { FLAT, DEEP }

## The tour. Places are (right, towards the camera, up) from the middle of the station, one every 1.5 seconds.
const SHOTS := [
	{ long = 6.0, view = View.FLAT, high = 36.0, eye = Vector3(3, 1, 1),
		path = [Vector3(-40, 15, 4), Vector3(-22, 20, 2), Vector3(-5, 23, 1), Vector3(12, 19, 2), Vector3(27, 7, 6), Vector3(36, -8, 9), Vector3(40, -22, 11)] },
	{ long = 6.0, view = View.FLAT, high = 15.0, follow = Vector3(-3, 1, -1.5),
		path = [Vector3(40, -4, 7), Vector3(29, 3, 7), Vector3(17, 9, 6.5), Vector3(5, 13, 6), Vector3(-7, 13, 5), Vector3(-18, 8, 5), Vector3(-28, 0, 6)] },
	{ long = 5.5, view = View.FLAT, high = 20.0, eye = Vector3(-17, 12, 0), pod = Vector3(-24, 9, 1), fire = 0.9,
		path = [Vector3(10, 17, 3), Vector3(-3, 15.5, 3), Vector3(-13, 17, 4), Vector3(-24, 20, 5), Vector3(-37, 17, 5), Vector3(-50, 8, 5)] },
	{ long = 6.5, view = View.DEEP, circle = 17.5 },
]

var look := Look.STILL
var view := View.FLAT
var high := 36.0           # metres from the lower to the upper border of the flat camera
var grid := true           # things move in whole pixels
var touring := true
var time := 0.0

var _screen := SubViewport.new()
var _effect: Pixelate
var _camera := Camera3D.new()
var _show := TextureRect.new()
var _frame := Control.new()
var _help := Label.new()
var _world := Node3D.new()
var _planet := MeshInstance3D.new()
var _ship: Ship
var _station: Station
var _pods: Array[Pod]
var _bolts: Array[Dictionary]
var _shot := -1
var _shot_time := 0.0
var _shots_fired := 0
var _place := Vector3(0, 3, 22)     # the true place of the ship. What you see is moved to the grid of pixels
var _speed := Vector3.ZERO
var _heading := PI / 2
var _lean := 0.0
var _reload := 0.0
var _eye := Vector3.ZERO
var _ahead := Vector3.INF     # from the ship to the middle of the picture. Without it the camera looks at _eye
var slide := Vector2.ZERO   # in pixels


func _ready() -> void:
	Palette.read("res://pixel/palette.json")
	_effect = Pixelate.new()
	_effect.small = SMALL
	add_child(_screen)
	_screen.add_child(_world)
	_screen.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_show.texture = _screen.get_texture()
	_show.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_show.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_show.size = SMALL * 4
	_frame.size = SHOWN * 4
	_frame.clip_contents = true
	_frame.add_child(_show)
	add_child(_frame)
	_help.text = HELP
	_help.position = Vector2(24, 1030)
	_help.modulate = Color(1, 1, 1, 0.6)
	add_child(_help)

	_camera.environment = Environment.new()
	_camera.environment.background_mode = Environment.BG_COLOR
	_camera.environment.background_color = Color.BLACK
	_camera.compositor = Compositor.new()
	_camera.compositor.compositor_effects = [_effect]
	_camera.near = 0.5
	_camera.far = 1500.0
	_world.add_child(_camera)

	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 90.0
	_world.add_child(sun)
	sun.look_at_from_position(SUN, Vector3.ZERO)

	var ball := SphereMesh.new()
	ball.radius = 100.0
	ball.height = 200.0
	ball.radial_segments = 96
	ball.rings = 64
	_planet.mesh = ball
	_planet.material_override = ShaderMaterial.new()
	_planet.material_override.shader = preload("res://game/planet.gdshader")
	_planet.material_override.set_shader_parameter("ramp", Palette.ramp("dusk"))
	_world.add_child(_planet)

	_station = Station.new()
	_world.add_child(_station)
	_ship = Ship.new()
	_world.add_child(_ship)
	set_look(look)


func set_look(to: Look) -> void:
	look = to
	_effect.block = 1 if look == Look.SIMPLE else 4
	_screen.size = SMALL * _effect.block
	_effect.flags = Pixelate.LINES | Pixelate.SKY | Pixelate.HALO | Pixelate.TINT
	if look == Look.STILL:
		_effect.flags |= Pixelate.HOLD
	if look == Look.PLAIN:
		_effect.flags |= Pixelate.SMOOTH
	grid = look == Look.STILL
	RenderingServer.global_shader_parameter_set("pixels_high", float(SMALL.y))
	RenderingServer.global_shader_parameter_set("least_wire", 1.05 if look == Look.STILL else 0.0)


# ------------------------------------------------------------------ the grid of pixels

func _flat_basis() -> Basis:
	return Basis(Vector3.UP, deg_to_rad(28.0)) * Basis(Vector3.RIGHT, deg_to_rad(-TILT))


## From (right, towards the camera, up) to a place in the world.
static func ground(p: Vector3) -> Vector3:
	return Basis(Vector3.UP, deg_to_rad(28.0)) * Vector3(p.x, p.z, p.y)


# ------------------------------------------------------------------ every frame

func _process(delta: float) -> void:
	time += delta
	if touring:
		_tour(delta)
	else:
		_steer(delta)
	_move_bolts(delta)
	present()


## Puts the camera and the ship where this frame wants them.
func present() -> void:
	RenderingServer.global_shader_parameter_set("clock", time)
	PixelGrid.on = grid and view == View.FLAT
	PixelGrid.frame = _flat_basis()
	PixelGrid.pixel = high / SHOWN.y
	_ship.present(_place)
	if _ahead.is_finite():
		# Both are on the grid, so the ship stands still in the picture. If the camera were rounded by itself, the
		# ship would jump to and fro by a pixel.
		_eye = _ship.position + PixelGrid.place(_ahead)
	if view == View.FLAT:
		_look_flat()
	_planet.position = _camera.position + _planet_place()   # so far away that it never moves in the picture
	_planet.basis = (_camera.basis if view == View.FLAT else Basis()) * Basis(Vector3.BACK, 0.4) * Basis.from_scale(_planet.scale)
	_hang_sky()
	# A camera that slides moves in whole pixels, and the finished picture is pushed by the rest.
	slide = Vector2.ZERO
	if view == View.FLAT and grid:
		var rest := _flat_basis().inverse() * (_eye - PixelGrid.place(_eye)) * SHOWN.y / high
		slide = Vector2(-rest.x, rest.y)
	_show.position = ((slide - Vector2.ONE * BORDER) * 4.0).round()


func _planet_place() -> Vector3:
	if view == View.DEEP:
		return Vector3(-250, -90, -330)
	return _flat_basis() * Vector3(high * 0.62, -high * 0.5, -600.0)


func _look_flat() -> void:
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = high * SMALL.y / SHOWN.y
	_camera.basis = _flat_basis()
	_camera.position = PixelGrid.place(_eye) + _camera.basis.z * 45.0
	_planet.scale = Vector3.ONE * high / 230.0


func _hang_sky() -> void:
	var seen := _camera.basis.inverse() * _camera.position
	if view == View.FLAT:
		_effect.sky = Vector2(seen.x, -seen.y) * SHOWN.y / high * 0.35
		_effect.gas = Vector2.ZERO
	else:
		_planet.scale = Vector3.ONE
		var each := SMALL.y / (2.0 * tan(deg_to_rad(_camera.fov) / 2.0))
		var turn := _camera.rotation
		_effect.sky = Vector2(-turn.y, -turn.x) * each * 2.0
		_effect.gas = _effect.sky * 0.5


func _tour(delta: float) -> void:
	_shot_time += delta
	if _shot < 0 or _shot_time >= SHOTS[_shot].long:
		_shot = (_shot + 1) % SHOTS.size()
		_shot_time = 0.0
		_shots_fired = 0
		_clear()
		if SHOTS[_shot].has("pod"):
			_add_pod(ground(SHOTS[_shot].pod))
	var shot: Dictionary = SHOTS[_shot]
	view = shot.view
	high = shot.get("high", high)
	var at := func(t: float) -> Vector3: return _on_path(shot, t)
	_place = at.call(_shot_time)
	const E := 0.05
	var way: Vector3 = (at.call(_shot_time + E) - at.call(_shot_time - E)) / (2 * E)
	var pull: Vector3 = (at.call(_shot_time + E * 4) + at.call(_shot_time - E * 4) - 2 * _place) / (E * E * 16)
	var aside := pull.dot(way.normalized().cross(Vector3.UP))
	_lean = lerpf(_lean, clampf(-aside * 0.11, -0.9, 0.9), 1.0 - exp(-delta * 5.0))
	_ship.fly(way, _lean)
	_ship.steer = clampf(-_lean, -1.0, 1.0)
	_ship.throttle = 0.75 + 0.25 * sin(_shot_time * 1.3)
	_ship.fold = smoothstep(0.4, 1.6, _shot_time) * smoothstep(4.6, 3.4, _shot_time) if _shot == 1 else 0.0
	_ship.target = _pods[0].position if _pods.size() else _place + ground(Vector3(sin(time) * 20, 20, 4 + cos(time) * 6))
	if shot.has("fire") and _shot_time > shot.fire + _shots_fired * 0.14 and _shots_fired < 5:
		_shoot()
	if view == View.FLAT:
		_ahead = ground(shot.follow) if shot.has("follow") else Vector3.INF
		_eye = ground(shot.get("eye", Vector3.ZERO) + Vector3(_shot_time * 0.5, 0, 0))
	else:
		_chase(way)


func _on_path(shot: Dictionary, t: float) -> Vector3:
	if shot.has("circle"):
		var a := 2.4 + t * 0.42
		var r: float = shot.circle
		return Vector3(cos(a) * r, 3.6 + sin(t * 1.1) * 1.4, -sin(a) * r)
	var path: Array = shot.path
	var i := clampi(int(floorf(t / 1.5)), 0, path.size() - 2)
	var p := func(k: int) -> Vector3:
		if k < 0:
			return 2 * path[0] - path[1]
		return path[k] if k < path.size() else 2 * path[-1] - path[-2]
	var a: Vector3 = p.call(i)
	var b: Vector3 = p.call(i + 1)
	return ground(a.cubic_interpolate(b, p.call(i - 1), p.call(i + 2), t / 1.5 - i))


func _chase(way: Vector3) -> void:
	_camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	_camera.fov = 48.0
	var out := Vector3(_place.x, 0, _place.z).normalized()
	_camera.position = _place - way.normalized() * 9.0 + out * 11.0 + Vector3.UP * 5.0
	_camera.look_at(_place * 0.62 + way.normalized() * 7.0 + Vector3.UP * 0.8)


func _steer(delta: float) -> void:
	var turn := Input.get_axis("ui_right", "ui_left")
	var push := Input.get_axis("ui_down", "ui_up")
	_heading += turn * delta * 2.1
	var way := Vector3(-sin(_heading), 0, -cos(_heading))
	_speed += way * push * 16.0 * delta
	_speed *= exp(-0.7 * delta)
	_place += _speed * delta
	# Around the core things swing about, so the ship is pushed out of there.
	var from_core := Vector3(_place.x, 0, _place.z)
	if from_core.length() < 12.0:
		_place = from_core.normalized() * 12.0 + Vector3.UP * CRUISE
	_lean = lerpf(_lean, turn * 0.7, 1.0 - exp(-delta * 5.0))
	_ship.fly(way, _lean)
	_ship.steer = turn
	_ship.throttle = maxf(push, 0.12)
	_ship.fold = 0.0
	_reload -= delta
	while _pods.size() < 3:
		_add_pod(Vector3(randf_range(-34, 34), CRUISE, randf_range(16, 34) * [-1, 1].pick_random()))
	var near := _pods.duplicate()
	near.sort_custom(func(a: Pod, b: Pod) -> bool: return a.position.distance_to(_place) < b.position.distance_to(_place))
	_ship.target = near[0].position
	if Input.is_action_pressed("ui_accept") and _reload <= 0.0:
		_reload = 0.14
		_shoot()
	if view == View.FLAT:
		_ahead = _ahead.lerp(way * 4.0, 1.0 - exp(-delta * 3.0))
	else:
		_camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		_camera.fov = 48.0
		_camera.position = _camera.position.lerp(_place - way * 15.0 + Vector3.UP * 6.0, 1.0 - exp(-delta * 5.0))
		_camera.look_at(_place + way * 8.0)


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	match event.keycode:
		KEY_1, KEY_2, KEY_3:
			set_look(event.keycode - KEY_1)
		KEY_C:
			view = View.DEEP if view == View.FLAT else View.FLAT
			_take_over()
		KEY_L:
			_effect.flags ^= Pixelate.LINES
		KEY_H:
			_help.visible = not _help.visible
		KEY_T:
			touring = true
			_shot = -1
		KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_SPACE:
			_take_over()


func _take_over() -> void:
	if not touring:
		return
	touring = false
	high = 22.0
	var way := -_ship.basis.z
	_heading = atan2(-way.x, -way.z)
	_place.y = CRUISE
	_place = _place.limit_length(50.0)
	_ahead = Vector3.ZERO
	_speed = Vector3(way.x, 0, way.z) * 6.0


# ------------------------------------------------------------------ shooting

func _clear() -> void:
	for pod in _pods:
		pod.queue_free()
	for bolt in _bolts:
		bolt.node.queue_free()
	_pods.clear()
	_bolts.clear()
	for old in _world.get_children().filter(func(n: Node) -> bool: return n is Pod):
		old.queue_free()


func _add_pod(place: Vector3) -> void:
	var pod := Pod.new()
	_pods.append(pod)
	_world.add_child(pod)
	pod.position = PixelGrid.place(place)


func _shoot() -> void:
	var from := _ship.muzzle(_shots_fired)
	_shots_fired += 1
	var node := MeshInstance3D.new()
	node.mesh = BoxMesh.new()
	node.mesh.size = Vector3(0.16, 0.16, 1.9)
	node.material_override = PixelModel.material("alarm-bolt")
	_world.add_child(node)
	var way := (_ship.target - from).normalized()
	node.look_at_from_position(from, from + way)
	_bolts.append({ node = node, way = way * 34.0, left = 2.0 })


func _move_bolts(delta: float) -> void:
	for bolt in _bolts.duplicate():
		bolt.node.position += bolt.way * delta
		bolt.left -= delta
		var hit := false
		for pod in _pods.duplicate():
			if pod.position.distance_to(bolt.node.position) < 1.6:
				pod.burst(bolt.node.position)
				_pods.erase(pod)
				hit = true
		if hit or bolt.left < 0.0:
			bolt.node.queue_free()
			_bolts.erase(bolt)
