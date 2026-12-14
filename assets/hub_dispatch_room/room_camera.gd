extends Node3D

const CAMERA_OFFSET := Vector3(0.0, 1.10, 6.72)
const BASE_FOCUS := Vector3(0.0, 1.72, -0.28)

@onready var player: CharacterBody3D = $Player
@onready var camera: Camera3D = $Camera

var focus: Vector3


func _ready() -> void:
	get_viewport().msaa_3d = Viewport.MSAA_2X
	if not $StreetDoor.place_arriving_player():
		player.set("facing", "left")
	focus = _target()
	_place()


func _process(delta: float) -> void:
	focus = focus.lerp(_target(), 1.0 - exp(-4.5 * delta))
	_place()


func _target() -> Vector3:
	return BASE_FOCUS + Vector3(clampf(player.position.x * 0.37, -1.18, 1.16),
		0.0, clampf(player.position.z * 0.16, -0.45, 0.43))


func _place() -> void:
	camera.position = focus + CAMERA_OFFSET
	camera.look_at(focus)
