extends CanvasLayer

const PIXELS_PER_UNIT := 64.0
const DEPTH_SCALE := PIXELS_PER_UNIT * 0.7071067812

@onready var target_view: SubViewport = $Stage
@onready var render_camera: Camera3D = $Stage/Set/Camera
@onready var camera_offset := render_camera.position
@onready var camera_2d: Camera2D = $"../Player/Camera2D"


func _ready() -> void:
	$Image.texture = target_view.get_texture()


func _process(_delta: float) -> void:
	render_camera.position = floor_position(camera_2d.get_screen_center_position()) + camera_offset
	_update_scene()


func _update_scene() -> void:
	pass


func floor_position(point: Vector2) -> Vector3:
	return Vector3((point.x - 480.0) / PIXELS_PER_UNIT, 0.0, (point.y - 270.0) / DEPTH_SCALE)


func project_control(control: Control, world_position: Vector3) -> void:
	var top_left := camera_2d.get_screen_center_position() - Vector2(target_view.size) * 0.5
	control.position = top_left + render_camera.unproject_position(world_position) - control.size * 0.5
