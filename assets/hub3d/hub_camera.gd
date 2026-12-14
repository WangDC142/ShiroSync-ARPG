extends Node3D

const OFFSET := Vector3(8.1, 27.5, 38.0)
const OVERVIEW_FOV := 37.5

@onready var player: CharacterBody3D = $Player
@onready var camera: Camera3D = $Camera
@onready var overview: Marker3D = $CameraTargets/Overview
@onready var station: Marker3D = $CameraTargets/Station
@onready var dispatch: Marker3D = $CameraTargets/Dispatch
@onready var canopy: Node3D = $NetworkDispatch/EntranceCanopy

var focus: Vector3
var cutaway := 0.0
var advanced_renderer := false


func _ready() -> void:
	focus = overview.position
	get_viewport().msaa_3d = Viewport.MSAA_2X
	advanced_renderer = RenderingServer.get_current_rendering_method() == &"forward_plus"
	if advanced_renderer:
		camera.attributes = load("res://assets/hub3d/hub_optics.tres")
	_place_camera()


func _process(delta: float) -> void:
	var p := player.position
	var x := clampf(p.x * 0.20, -4.5, 4.5)
	var z := clampf((p.z - 8.0) * 0.13, -2.2, 1.5)
	var target := overview.position + Vector3(x, 0, z)
	var field_of_view := OVERVIEW_FOV
	var in_lobby := p.x > 2.8 and p.x < 16.0 and p.z < -9.1 and p.z > -17.4

	if p.y > 2.3 and p.x < -6.0 and p.z < -6.0:
		var weight := smoothstep(2.3, 3.35, p.y)
		var anchor := station.position + Vector3((p.x + 13.8) * 0.40, 0, 0)
		target = target.lerp(anchor, weight)
		field_of_view = lerpf(OVERVIEW_FOV, 29.0, weight)
	elif p.x > 3.0 and p.x < 15.8 and p.z < -8.6:
		var weight := 1.0 - smoothstep(-12.3, -8.6, p.z)
		target = target.lerp(dispatch.position, weight)
		field_of_view = lerpf(OVERVIEW_FOV, 30.0, weight)

	var blend := 1.0 - exp(-2.7 * delta)
	focus = focus.lerp(target, blend)
	_update_canopy(in_lobby, delta)
	camera.fov = lerpf(camera.fov, field_of_view, blend)
	_place_camera()


func _place_camera() -> void:
	camera.position = focus + OFFSET
	camera.look_at(focus)



func _update_canopy(in_lobby: bool, delta: float) -> void:
	if not advanced_renderer:
		canopy.visible = not in_lobby
		return
	# Keep the hero visible through the entrance roof without hiding its supports.
	var next := move_toward(cutaway, 0.92 if in_lobby else 0.0, 3.1 * delta)
	if is_equal_approx(cutaway, next):
		return
	cutaway = next
	for piece: GeometryInstance3D in canopy.get_children():
		piece.transparency = cutaway
