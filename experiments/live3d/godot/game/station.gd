class_name Station
extends Node3D
## The station. Everything on it moves at its own pace.

var _model := PixelModel.load_model("station")
var _time := 0.0
@onready var _ring: Node3D = _model.find_child("Ring")
@onready var _dish_yaw: Node3D = _model.find_child("DishYaw")
@onready var _dish: Node3D = _model.find_child("Dish")
@onready var _arm: Node3D = _model.find_child("Arm")
@onready var _elbow: Node3D = _model.find_child("Elbow")
@onready var _solar: Array[Node3D] = [_model.find_child("SolarL"), _model.find_child("SolarR")]
@onready var _arm_start := _arm.rotation.y
@onready var _dish_start := _dish_yaw.rotation.y


func _init() -> void:
	add_child(_model)


func _process(delta: float) -> void:
	_time += delta
	_ring.rotation.y = PixelGrid.angle(_time * 0.11, 11.0)
	for wing in _solar:
		wing.rotation.x = PixelGrid.angle(-0.22 + 0.16 * sin(_time * 0.21), 6.4)
	_dish_yaw.rotation.y = PixelGrid.angle(_dish_start + sin(_time * 0.3) * 0.8, 5.0)
	_dish.rotation.z = PixelGrid.angle(sin(_time * 0.43) * 0.35, 2.4)
	_arm.rotation.y = PixelGrid.angle(_arm_start + sin(_time * 0.25) * 0.9, 8.0)
	_elbow.rotation.z = PixelGrid.angle(-0.2 + sin(_time * 0.4) * 0.4, 3.4)
