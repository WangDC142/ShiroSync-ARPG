extends Node3D

const VIEW_OFFSET := Vector3(0.0, 1.19, 7.02)

@onready var camera: Camera3D = $Camera
@onready var player: CharacterBody3D = $Player
@onready var route_map: Control = $Interface/RouteMap
@onready var map_hint: Label = $Interface/MapHint

var camera_depth: float


func _ready() -> void:
	get_viewport().msaa_3d = Viewport.MSAA_2X
	$DispatchDoor.place_arriving_player()
	camera_depth = player.global_position.z - 0.23
	_place_camera()


func _process(delta: float) -> void:
	camera_depth = lerpf(camera_depth, player.global_position.z - 0.23, 1.0 - exp(-5.7 * delta))
	_place_camera()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	if event.physical_keycode == KEY_M:
		route_map.visible = not route_map.visible
		map_hint.visible = not route_map.visible
		get_viewport().set_input_as_handled()
	elif event.physical_keycode == KEY_ESCAPE and route_map.visible:
		route_map.hide()
		map_hint.show()
		get_viewport().set_input_as_handled()


func _place_camera() -> void:
	var focus := Vector3(player.global_position.x, 1.64, camera_depth)
	camera.global_position = focus + VIEW_OFFSET
	camera.look_at(focus)
